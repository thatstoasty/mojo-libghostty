"""C types and constants for the `libghostty-vt` system interface (`ghostty/vt/sys.h`).

These are process-global hooks for what the library cannot do itself:
decoding PNG images, delivering log messages and drawing secure random bytes.
"""

from std.ffi import c_int, c_size_t

from libghostty_mojo.c.types import GhosttyAllocator, ImmutExternalPointer, MutExternalPointer

comptime GhosttySysOption = c_int
"""Type alias for the system option enumeration."""
comptime GhosttySysLogLevel = c_int
"""Type alias for the log level enumeration."""

comptime GHOSTTY_SYS_LOG_LEVEL_ERROR = 0
"""An error."""
comptime GHOSTTY_SYS_LOG_LEVEL_WARNING = 1
"""A warning."""
comptime GHOSTTY_SYS_LOG_LEVEL_INFO = 2
"""Information."""
comptime GHOSTTY_SYS_LOG_LEVEL_DEBUG = 3
"""Debugging detail. Release builds of the library never emit it."""

comptime GHOSTTY_SYS_OPT_INVALID = 0
"""Not a real option. `ghostty_sys_set` returns `GHOSTTY_INVALID_VALUE` for it."""
comptime GHOSTTY_SYS_OPT_USERDATA = 1
"""Set the userdata pointer passed to all sys callbacks. Input type: `void*`."""
comptime GHOSTTY_SYS_OPT_DECODE_PNG = 2
"""Set the PNG decode function; NULL rejects PNG images. Input type: `GhosttySysDecodePngFn`."""
comptime GHOSTTY_SYS_OPT_LOG = 3
"""Set the log callback; NULL discards log messages. Input type: `GhosttySysLogFn`."""
comptime GHOSTTY_SYS_OPT_RANDOM_SECURE = 4
"""Override the secure random source; NULL restores the platform's. Input type: `GhosttySysRandomSecureFn`."""


@fieldwise_init
struct GhosttySysImage(ImplicitlyCopyable):
    """A decoded image a PNG decoder fills in. Mirrors the C `GhosttySysImage` (24 bytes).

    The library zeroes it before calling the decoder.
    """

    var width: UInt32
    """Width in pixels."""
    var height: UInt32
    """Height in pixels."""
    var data: Optional[MutExternalPointer[UInt8]]
    """The RGBA pixels, allocated with the allocator the decoder was given."""
    var data_len: c_size_t
    """Length of `data` in bytes: exactly what was allocated."""


comptime GhosttySysLogFn = def(
    Optional[MutExternalPointer[NoneType]],
    GhosttySysLogLevel,
    Optional[ImmutExternalPointer[UInt8]],
    c_size_t,
    Optional[ImmutExternalPointer[UInt8]],
    c_size_t,
) abi("C") thin -> NoneType
"""Log callback: userdata, level, scope bytes and length, message bytes and length."""

comptime GhosttySysDecodePngFn = def(
    Optional[MutExternalPointer[NoneType]],
    Optional[GhosttyAllocator],
    Optional[ImmutExternalPointer[UInt8]],
    c_size_t,
    MutExternalPointer[GhosttySysImage],
) abi("C") thin -> UInt8
"""PNG decode callback: userdata, allocator, PNG bytes and length, the image to fill. Returns a C bool."""

comptime GhosttySysRandomSecureFn = def(
    Optional[MutExternalPointer[NoneType]], Optional[MutExternalPointer[UInt8]], c_size_t
) abi("C") thin -> UInt8
"""Secure random callback: userdata, buffer and length to fill. Returns a C bool."""
