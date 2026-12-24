"""Process-wide hooks: PNG decoding, log messages and the secure random source.

These replace parts of what `libghostty-vt` does by itself, for every
terminal in the process. Set them at startup, before other threads use the
library: changing a hook while another thread uses the library is not safe.

```mojo
from libghostty_mojo import KittyGraphics, Terminal, enable_png_decoding

enable_png_decoding()
var term = Terminal(cols=20, rows=5)
term.resize(20, 5, cell_width_px=10, cell_height_px=20)
# A 1x1 PNG with one opaque blue pixel.
term.write(
    "\\x1b_Ga=t,f=100,i=1,q=2;iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGNgYPgPAAEDAQAIicLsAAAAAElFTkSuQmCC\\x1b\\\\"
)
var image = KittyGraphics(term).image(1).value()
print(image.width(), image.pixels().value())  # 1 [0, 0, 255, 255]
```
"""

from std.ffi import c_size_t

from libghostty_mojo.ghostty.sys import ghostty_alloc, ghostty_sys_log_stderr, ghostty_sys_set
from libghostty_mojo.ghostty.sys import (
    GHOSTTY_SYS_LOG_LEVEL_DEBUG,
    GHOSTTY_SYS_LOG_LEVEL_ERROR,
    GHOSTTY_SYS_LOG_LEVEL_INFO,
    GHOSTTY_SYS_LOG_LEVEL_WARNING,
    GHOSTTY_SYS_OPT_DECODE_PNG,
    GHOSTTY_SYS_OPT_LOG,
    GHOSTTY_SYS_OPT_RANDOM_SECURE,
    GhosttySysDecodePngFn,
    GhosttySysImage,
    GhosttySysLogFn,
    GhosttySysLogLevel,
    GhosttySysOption,
    GhosttySysRandomSecureFn,
)
from libghostty_mojo.ghostty.types import (
    GHOSTTY_SUCCESS,
    GhosttyAllocator,
    ImmutExternalPointer,
    MutExternalPointer,
)
from libghostty_mojo.effects import _fn_ptr
from libghostty_mojo.png import decode_png


@fieldwise_init
struct LogLevel(Equatable, ImplicitlyCopyable, Writable):
    """How severe a log message is."""

    var value: GhosttySysLogLevel
    """The C `GhosttySysLogLevel` value."""

    comptime ERROR = Self(GHOSTTY_SYS_LOG_LEVEL_ERROR)
    """An error."""
    comptime WARNING = Self(GHOSTTY_SYS_LOG_LEVEL_WARNING)
    """A warning."""
    comptime INFO = Self(GHOSTTY_SYS_LOG_LEVEL_INFO)
    """Information."""
    comptime DEBUG = Self(GHOSTTY_SYS_LOG_LEVEL_DEBUG)
    """Debugging detail. Release builds of the library never emit it."""

    def write_to(self, mut writer: Some[Writer]):
        """Write the level's name, such as `warning`.

        Args:
            writer: The writer.
        """
        if self == Self.ERROR:
            writer.write("error")
        elif self == Self.WARNING:
            writer.write("warning")
        elif self == Self.INFO:
            writer.write("info")
        elif self == Self.DEBUG:
            writer.write("debug")
        else:
            writer.write("level ", self.value)


trait LogHandler:
    """Receives the library's log messages. Install it with `set_log_handler`.

    The library may log from any thread that uses it, so `log` must be safe
    to call from several threads at once.
    """

    @staticmethod
    def log(level: LogLevel, scope: StringSpan, message: StringSpan):
        """Handle one log message.

        Args:
            level: How severe it is.
            scope: The part of the library it came from, such as `kitty`; empty when unscoped.
            message: The message, without a trailing newline.
        """
        ...


trait SecureRandom:
    """A source of cryptographically secure random bytes. Install it with `set_secure_random`.

    The library uses these bytes for secrets, such as the one-time passwords
    of Kitty paste events, so a predictable source is a security hole.
    """

    @staticmethod
    def fill(buffer: Span[mut=True, UInt8, MutUntrackedOrigin]) -> Bool:
        """Fill `buffer` with random bytes.

        Args:
            buffer: The bytes to fill.

        Returns:
            True if `buffer` was filled; False if no entropy is available, which fails the operation that needed it.
        """
        ...


def _set(option: GhosttySysOption, value: Optional[ImmutExternalPointer[NoneType]]) raises:
    """Set a system hook.

    Args:
        option: The option.
        value: The function, or None to clear it.

    Raises:
        Error: If this library does not support the option.
    """
    var result = ghostty_sys_set(option, value)
    if result != GHOSTTY_SUCCESS:
        raise Error(t"libghostty-vt does not support system option {option} (result {result})")


def _decode_png(
    userdata: Optional[MutExternalPointer[NoneType]],
    allocator: Optional[GhosttyAllocator],
    data: Optional[ImmutExternalPointer[UInt8]],
    length: c_size_t,
    image: MutExternalPointer[GhosttySysImage],
) abi("C") -> UInt8:
    """C callback that decodes a PNG with `decode_png` into memory from the library's allocator.

    Args:
        userdata: Unused.
        allocator: The allocator for the pixels.
        data: The PNG bytes.
        length: How many there are.
        image: Receives the size and pixels.

    Returns:
        1 if the image was decoded, 0 if it was rejected.
    """
    if not data or length == 0:
        return 0
    try:
        var decoded = decode_png(Span(unsafe_ptr=data.value(), length=Int(length)))
        var size = len(decoded.rgba)
        var pixels = ghostty_alloc(allocator, c_size_t(size))
        if not pixels:
            return 0
        var dest = pixels.value()
        for i in range(size):
            dest[unsafe_offset=i] = decoded.rgba[i]
        image[] = GhosttySysImage(UInt32(decoded.width), UInt32(decoded.height), pixels, c_size_t(size))
        return 1
    except:
        return 0


def enable_png_decoding() raises:
    """Decode PNG images with `libghostty_mojo.png.decode_png`, so Kitty graphics accepts them.

    Without a decoder the library rejects PNG images. The decoder needs zlib
    at run time; see `libghostty_mojo.png`.

    Raises:
        Error: If the library does not support PNG decoding hooks.
    """
    var decode: GhosttySysDecodePngFn = _decode_png
    _set(GHOSTTY_SYS_OPT_DECODE_PNG, _fn_ptr(decode))


def disable_png_decoding() raises:
    """Remove the PNG decoder, so the library rejects PNG images again.

    Raises:
        Error: If the library does not support PNG decoding hooks.
    """
    _set(GHOSTTY_SYS_OPT_DECODE_PNG, None)


def _on_log[
    H: LogHandler
](
    userdata: Optional[MutExternalPointer[NoneType]],
    level: GhosttySysLogLevel,
    scope: Optional[ImmutExternalPointer[UInt8]],
    scope_length: c_size_t,
    message: Optional[ImmutExternalPointer[UInt8]],
    message_length: c_size_t,
) abi("C"):
    """C callback that forwards a log message to `H.log`.

    Parameters:
        H: The handler.

    Args:
        userdata: Unused.
        level: The level.
        scope: The scope's bytes.
        scope_length: How many there are; 0 when unscoped.
        message: The message's bytes.
        message_length: How many there are.
    """
    var scope_text = StringSpan[ImmUntrackedOrigin]()
    if scope and scope_length > 0:
        scope_text = StringSpan(unsafe_from_utf8=Span(unsafe_ptr=scope.value(), length=Int(scope_length)))
    var message_text = StringSpan[ImmUntrackedOrigin]()
    if message and message_length > 0:
        message_text = StringSpan(unsafe_from_utf8=Span(unsafe_ptr=message.value(), length=Int(message_length)))
    H.log(LogLevel(level), scope_text, message_text)


def set_log_handler[H: LogHandler]() raises:
    """Send the library's log messages to `H.log`.

    Which levels arrive depends on how the library was built: release
    builds send info and above, debug builds everything.

    Parameters:
        H: The handler.

    Raises:
        Error: If the library does not support log hooks.
    """
    var log: GhosttySysLogFn = _on_log[H]
    _set(GHOSTTY_SYS_OPT_LOG, _fn_ptr(log))


def log_to_stderr() raises:
    """Write the library's log messages to stderr, as `[level](scope): message`.

    Raises:
        Error: If the library does not support log hooks.
    """
    _set(GHOSTTY_SYS_OPT_LOG, _fn_ptr(ghostty_sys_log_stderr()))


def disable_logging() raises:
    """Discard the library's log messages again, which is the default.

    Raises:
        Error: If the library does not support log hooks.
    """
    _set(GHOSTTY_SYS_OPT_LOG, None)


def _on_random[
    R: SecureRandom
](userdata: Optional[MutExternalPointer[NoneType]], buffer: Optional[MutExternalPointer[UInt8]], length: c_size_t) abi(
    "C"
) -> UInt8:
    """C callback that fills a buffer with `R.fill`.

    Parameters:
        R: The random source.

    Args:
        userdata: Unused.
        buffer: The bytes to fill.
        length: How many there are.

    Returns:
        1 if the buffer was filled, otherwise 0.
    """
    if length == 0:
        return 1
    if not buffer:
        return 0
    return 1 if R.fill(Span(unsafe_ptr=buffer.value(), length=Int(length))) else 0


def set_secure_random[R: SecureRandom]() raises:
    """Draw the library's secure random bytes from `R.fill` instead of the platform.

    Parameters:
        R: The random source.

    Raises:
        Error: If the library does not support random hooks.
    """
    var fill: GhosttySysRandomSecureFn = _on_random[R]
    _set(GHOSTTY_SYS_OPT_RANDOM_SECURE, _fn_ptr(fill))


def reset_secure_random() raises:
    """Draw secure random bytes from the platform again, which is the default.

    Raises:
        Error: If the library does not support random hooks.
    """
    _set(GHOSTTY_SYS_OPT_RANDOM_SECURE, None)
