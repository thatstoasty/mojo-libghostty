"""OSC (Operating System Command) sequence parsing."""

from std.ffi import c_size_t

from ghoul.allocator import CustomAllocator, _handle
from ghoul._ptr import _void
from ghoul.ghostty.osc import (
    ghostty_osc_command_data,
    ghostty_osc_command_type,
    ghostty_osc_end,
    ghostty_osc_free,
    ghostty_osc_new,
    ghostty_osc_next,
    ghostty_osc_reset,
    ghostty_osc_set,
)
from ghoul.ghostty.types import _check
from ghoul.ghostty.types import (
    GHOSTTY_NO_VALUE,
    GHOSTTY_OSC_COMMAND_CHANGE_WINDOW_TITLE,
    GHOSTTY_OSC_COMMAND_UNKNOWN,
    GHOSTTY_OSC_DATA_CHANGE_WINDOW_TITLE_STR,
    GHOSTTY_OSC_DATA_UNKNOWN_CONTENT,
    GHOSTTY_OSC_DATA_UNKNOWN_TERMINATOR,
    GHOSTTY_OSC_DATA_UNKNOWN_TRUNCATED,
    GHOSTTY_OSC_OPT_UNKNOWN_MAX_BYTES,
    GhosttyOscCommand,
    GhosttyOscCommandType,
    GhosttyOscParser,
    GhosttyOscTerminator,
    GhosttyExternalString,
)

comptime OSC_TERMINATOR_NONE: UInt8 = 0
"""No terminator was seen."""
comptime OSC_TERMINATOR_BEL: UInt8 = 0x07
"""The sequence was terminated by BEL."""
comptime OSC_TERMINATOR_ST: UInt8 = 0x5C
"""The sequence was terminated by ST (the backslash of `ESC \\`)."""


@fieldwise_init
struct UnknownOsc(Copyable, Movable):
    """An OSC sequence whose number the parser does not implement, from `OscCommand.unknown`."""

    var content: List[UInt8]
    """The bytes between `ESC ]` and the terminator, number included, up to the parser's limit."""
    var truncated: Bool
    """Whether the sequence was longer than the limit, so `content` holds only its start."""
    var terminator: GhosttyOscTerminator
    """How it ended: `GHOSTTY_OSC_TERMINATOR_ST` or `GHOSTTY_OSC_TERMINATOR_BEL`."""

    def text(self) -> String:
        """Get the content as text, replacing bytes that are not UTF-8.

        Returns:
            The content.
        """
        return String(from_utf8_lossy=Span(self.content))


@fieldwise_init
struct OscCommand[origin: Origin](Copyable, Movable):
    """A parsed OSC command.

    The command is owned by the `OscParser` that produced it. It holds a
    `Pointer` back to that parser so the parser cannot be destroyed while the
    command is still live -- without this, Mojo's eager destruction would free
    the parser as soon as `finish` returned, invalidating the command.

    The command is still invalidated by the next *mutating* call on the parser,
    so copy out anything you need (for example with `window_title`) before
    feeding more bytes.

    Parameters:
        origin: The origin of the `OscParser` that produced this command.
    """

    var _parser: Pointer[OscParser, Self.origin]
    """Keeps the producing parser alive for as long as this command exists."""
    var _ptr: GhosttyOscCommand
    """The underlying command handle, borrowed from the parser."""

    def unsafe_ptr(self) -> Pointer[NoneType, Self.origin]:
        """Get the handle to pass to raw calls.

        The pointer carries the origin of the parser, so it stays alive until
        the call returns.

        Returns:
            The handle.
        """
        return self._ptr.unsafe_mut_cast[Self.origin.mut]().unsafe_origin_cast[Self.origin]()

    def type(self) -> GhosttyOscCommandType:
        """Get the type of this command.

        Returns:
            One of the `GHOSTTY_OSC_COMMAND_*` constants.
        """
        return ghostty_osc_command_type(self._ptr)

    def window_title(self) raises -> Optional[String]:
        """Get the window title, if this is a change-window-title command.

        Returns:
            An owned copy of the title, or `None` if this command carries no title.

        Raises:
            Error: If the title data could not be extracted.
        """
        if self.type() != GHOSTTY_OSC_COMMAND_CHANGE_WINDOW_TITLE:
            return None

        # The library fills in a `GhosttyString` pointing at memory the parser
        # owns. The bytes are not null-terminated, and they are only valid until
        # the next call on the parser, so they are copied out immediately.
        var title = GhosttyExternalString.empty()
        var code = ghostty_osc_command_data(
            self._ptr,
            GHOSTTY_OSC_DATA_CHANGE_WINDOW_TITLE_STR,
            _void(title),
        )
        if code == GHOSTTY_NO_VALUE:
            return None
        _check(code, "ghostty_osc_command_data")
        return title.to_string()

    def unknown(self) raises -> Optional[UnknownOsc]:
        """Get the raw sequence, if this is an OSC number the parser does not implement.

        Such commands are only produced after `OscParser.set_unknown_max_bytes`
        sets a nonzero limit.

        Returns:
            A copy of the sequence, or `None` for any other command.

        Raises:
            Error: If the data could not be read.
        """
        if self.type() != GHOSTTY_OSC_COMMAND_UNKNOWN:
            return None
        var content = GhosttyExternalString.empty()
        _check(
            ghostty_osc_command_data(self._ptr, GHOSTTY_OSC_DATA_UNKNOWN_CONTENT, _void(content)),
            "ghostty_osc_command_data",
        )
        var truncated = UInt8(0)
        _check(
            ghostty_osc_command_data(self._ptr, GHOSTTY_OSC_DATA_UNKNOWN_TRUNCATED, _void(truncated)),
            "ghostty_osc_command_data",
        )
        var terminator = GhosttyOscTerminator(0)
        _check(
            ghostty_osc_command_data(self._ptr, GHOSTTY_OSC_DATA_UNKNOWN_TERMINATOR, _void(terminator)),
            "ghostty_osc_command_data",
        )
        var bytes = List[UInt8]()
        var raw = content
        if raw.len > 0:
            bytes.extend(Span(unsafe_ptr=raw.ptr, length=Int(raw.len)))
        return UnknownOsc(bytes^, truncated != 0, terminator)


struct OscParser(Movable):
    """An incremental parser for OSC sequences.

    Feed the bytes *between* the `ESC ]` introducer and the terminator, then
    call `finish` to get the parsed command.

    ```mojo
    from ghoul import OscParser, OSC_TERMINATOR_BEL

    def main() raises:
        var parser = OscParser()
        parser.feed("0;hello")
        var command = parser.finish(OSC_TERMINATOR_BEL)
        if command:
            print(command.value().window_title().value())
    ```
    """

    var _ptr: GhosttyOscParser
    """The underlying parser handle."""
    var _allocator: Optional[CustomAllocator]
    """The allocator this object and what it creates use, or None for the library's default. Holding it keeps it alive."""

    def __init__(out self, *, var allocator: Optional[CustomAllocator] = None) raises:
        """Create a new OSC parser.

        Args:
            allocator: The allocator for this object and what it creates, or None for the library's default.

        Raises:
            Error: If the parser could not be created.
        """
        self._ptr = ghostty_osc_new(_handle(allocator))
        self._allocator = allocator^

    def __deinit__(deinit self):
        """Free the parser."""
        ghostty_osc_free(self.unsafe_ptr())

    def unsafe_ptr[self_origin: Origin, //](ref[self_origin] self) -> Pointer[NoneType, self_origin]:
        """Get the handle to pass to raw calls.

        The pointer carries the origin of this object, so it and everything it
        holds stay alive until the call returns.

        Parameters:
            self_origin: The origin of this object.

        Returns:
            The handle.
        """
        return self._ptr.unsafe_mut_cast[self_origin.mut]().unsafe_origin_cast[self_origin]()

    def set_unknown_max_bytes(mut self, max_bytes: Int) raises:
        """Report OSC numbers the parser does not implement, keeping up to `max_bytes` of each.

        With a limit of 0, the default, such sequences are discarded and
        `finish` returns `None`. Otherwise `finish` returns a command of type
        `GHOSTTY_OSC_COMMAND_UNKNOWN`; read it with `OscCommand.unknown`.
        Limits up to 2048 bytes never allocate. The setting survives `reset`.

        ```mojo
        from ghoul import OscParser, OSC_TERMINATOR_BEL

        def main() raises:
            var parser = OscParser()
            parser.set_unknown_max_bytes(1024)
            parser.feed("7400;status=busy")
            var command = parser.finish(OSC_TERMINATOR_BEL)
            print(command.value().unknown().value().text())  # 7400;status=busy
        ```

        Args:
            max_bytes: The most bytes to keep from each sequence.

        Raises:
            Error: If `max_bytes` is negative, or the library rejected the option.
        """
        if max_bytes < 0:
            raise Error(t"max_bytes must not be negative, got {max_bytes}")
        var value = c_size_t(max_bytes)
        var code = ghostty_osc_set(
            self.unsafe_ptr(),
            GHOSTTY_OSC_OPT_UNKNOWN_MAX_BYTES,
            Optional(_void(value)),
        )
        _check(code, "ghostty_osc_set")

    def reset(mut self):
        """Reset the parser to its initial state, discarding any partial sequence."""
        ghostty_osc_reset(self.unsafe_ptr())

    def feed_byte(mut self, byte: UInt8):
        """Feed a single byte to the parser.

        Args:
            byte: The byte to feed.
        """
        ghostty_osc_next(self.unsafe_ptr(), byte)

    def feed(mut self, data: StringSpan):
        """Feed a run of bytes to the parser.

        Args:
            data: The bytes to feed.
        """
        for byte in data.as_bytes():
            ghostty_osc_next(self.unsafe_ptr(), byte)

    def finish[
        origin: Origin, //
    ](ref[origin] self, terminator: UInt8 = OSC_TERMINATOR_NONE) -> Optional[OscCommand[origin]]:
        """Finalize the sequence and return the parsed command.

        Parameters:
            origin: The origin of this parser, inferred at the call site.

        Args:
            terminator: The byte that terminated the sequence. One of the
                `OSC_TERMINATOR_*` constants.

        Returns:
            The parsed command, or `None` if the input was not a valid OSC
            sequence.

            `ghostty_osc_end` returns NULL for input it cannot parse (an empty
            sequence, an unknown command number, arbitrary text) or for a
            cancelled sequence. Every such case is folded into `None` here,
            so callers do not need to distinguish a NULL command from one
            tagged `GHOSTTY_OSC_COMMAND_INVALID`.
        """
        # `_ptr`, not `unsafe_ptr()`: C changes the parser, but `self` may be borrowed immutably.
        var command = ghostty_osc_end(self._ptr, terminator)
        if not command:
            return None
        return OscCommand[origin](Pointer(to=self), command.value())
