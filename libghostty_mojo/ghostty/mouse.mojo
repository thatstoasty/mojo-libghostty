"""C types and constants for the `libghostty-vt` mouse event and mouse encoder APIs.

The enum constants are generated from `ghostty/vt/mouse/event.h` and
`ghostty/vt/mouse/encoder.h` (libghostty-vt 1.1.0).
"""

from std.ffi import c_int, c_size_t
from libghostty_mojo.ghostty.api import ghostty
from libghostty_mojo.ghostty.terminal import GhosttyTerminal
from libghostty_mojo.ghostty.types import (
    GhosttyAllocator,
    GhosttyMods,
    GhosttyResult,
    ImmutExternalPointer,
    MutExternalPointer,
    _check,
)

comptime GhosttyMouseEvent = MutExternalPointer[NoneType]
"""Opaque handle to a mouse event."""
comptime GhosttyMouseEncoder = MutExternalPointer[NoneType]
"""Opaque handle to a mouse encoder."""

comptime GhosttyMouseAction = c_int
"""Type alias for the mouse action enumeration."""
comptime GhosttyMouseButton = c_int
"""Type alias for the mouse button enumeration."""
comptime GhosttyMouseTrackingMode = c_int
"""Type alias for the mouse tracking mode enumeration."""
comptime GhosttyMouseFormat = c_int
"""Type alias for the mouse output format enumeration."""
comptime GhosttyMouseEncoderOption = c_int
"""Type alias for the mouse encoder option enumeration."""


@fieldwise_init
struct GhosttyMousePosition(Equatable, TrivialRegisterPassable, Writable):
    """A mouse position in surface-space pixels. Mirrors the C `GhosttyMousePosition`."""

    var x: Float32
    """X position in pixels from the left edge of the surface."""
    var y: Float32
    """Y position in pixels from the top edge of the surface."""


@fieldwise_init
struct GhosttyMouseEncoderSize(TrivialRegisterPassable):
    """Rendered terminal geometry. Mirrors the sized C struct `GhosttyMouseEncoderSize` (40 bytes).

    The encoder uses it to turn surface pixel positions into cell coordinates.
    Build one with `of`, which fills in `size` as `GHOSTTY_INIT_SIZED` does.
    """

    var size: c_size_t
    """Size of this struct in bytes: always 40."""
    var screen_width: UInt32
    """Full screen width in pixels."""
    var screen_height: UInt32
    """Full screen height in pixels."""
    var cell_width: UInt32
    """Cell width in pixels. Must be non-zero."""
    var cell_height: UInt32
    """Cell height in pixels. Must be non-zero."""
    var padding_top: UInt32
    """Top padding in pixels."""
    var padding_bottom: UInt32
    """Bottom padding in pixels."""
    var padding_right: UInt32
    """Right padding in pixels."""
    var padding_left: UInt32
    """Left padding in pixels."""

    @staticmethod
    def of(
        screen_width: UInt32,
        screen_height: UInt32,
        cell_width: UInt32,
        cell_height: UInt32,
        padding_top: UInt32 = 0,
        padding_bottom: UInt32 = 0,
        padding_right: UInt32 = 0,
        padding_left: UInt32 = 0,
    ) -> Self:
        """Build a size with `size` set.

        Args:
            screen_width: Full screen width in pixels.
            screen_height: Full screen height in pixels.
            cell_width: Cell width in pixels. Must be non-zero.
            cell_height: Cell height in pixels. Must be non-zero.
            padding_top: Top padding in pixels.
            padding_bottom: Bottom padding in pixels.
            padding_right: Right padding in pixels.
            padding_left: Left padding in pixels.

        Returns:
            The size, ready to pass as `GHOSTTY_MOUSE_ENCODER_OPT_SIZE`.
        """
        return Self(
            40,
            screen_width,
            screen_height,
            cell_width,
            cell_height,
            padding_top,
            padding_bottom,
            padding_right,
            padding_left,
        )


# GhosttyMouseAction.
comptime GHOSTTY_MOUSE_ACTION_PRESS = 0
"""Mouse button was pressed."""
comptime GHOSTTY_MOUSE_ACTION_RELEASE = 1
"""Mouse button was released."""
comptime GHOSTTY_MOUSE_ACTION_MOTION = 2
"""Mouse moved."""

# GhosttyMouseButton.
comptime GHOSTTY_MOUSE_BUTTON_UNKNOWN = 0
"""A button the library does not have a name for."""
comptime GHOSTTY_MOUSE_BUTTON_LEFT = 1
"""The left (primary) button."""
comptime GHOSTTY_MOUSE_BUTTON_RIGHT = 2
"""The right (secondary) button."""
comptime GHOSTTY_MOUSE_BUTTON_MIDDLE = 3
"""The middle button, often the scroll wheel click."""
comptime GHOSTTY_MOUSE_BUTTON_FOUR = 4
"""Button 4: scroll wheel up."""
comptime GHOSTTY_MOUSE_BUTTON_FIVE = 5
"""Button 5: scroll wheel down."""
comptime GHOSTTY_MOUSE_BUTTON_SIX = 6
"""Button 6: scroll wheel left."""
comptime GHOSTTY_MOUSE_BUTTON_SEVEN = 7
"""Button 7: scroll wheel right."""
comptime GHOSTTY_MOUSE_BUTTON_EIGHT = 8
"""Button 8, often the back button."""
comptime GHOSTTY_MOUSE_BUTTON_NINE = 9
"""Button 9, often the forward button."""
comptime GHOSTTY_MOUSE_BUTTON_TEN = 10
"""Button 10."""
comptime GHOSTTY_MOUSE_BUTTON_ELEVEN = 11
"""Button 11."""

# GhosttyMouseTrackingMode.
comptime GHOSTTY_MOUSE_TRACKING_NONE = 0
"""Mouse reporting disabled."""
comptime GHOSTTY_MOUSE_TRACKING_X10 = 1
"""X10 mouse mode."""
comptime GHOSTTY_MOUSE_TRACKING_NORMAL = 2
"""Normal mouse mode (button press/release only)."""
comptime GHOSTTY_MOUSE_TRACKING_BUTTON = 3
"""Button-event tracking mode."""
comptime GHOSTTY_MOUSE_TRACKING_ANY = 4
"""Any-event tracking mode."""

# GhosttyMouseFormat.
comptime GHOSTTY_MOUSE_FORMAT_X10 = 0
"""X10 format: `CSI M` plus three bytes. Coordinates past 223 cannot be reported."""
comptime GHOSTTY_MOUSE_FORMAT_UTF8 = 1
"""UTF-8 extended format (mode 1005): like X10 with coordinates encoded as UTF-8."""
comptime GHOSTTY_MOUSE_FORMAT_SGR = 2
"""SGR format (mode 1006): `CSI < b ; x ; y M` or `m`. The usual modern choice."""
comptime GHOSTTY_MOUSE_FORMAT_URXVT = 3
"""The urxvt format (mode 1015): `CSI b ; x ; y M`."""
comptime GHOSTTY_MOUSE_FORMAT_SGR_PIXELS = 4
"""SGR-Pixels format (mode 1016): SGR with pixel rather than cell coordinates."""

# GhosttyMouseEncoderOption.
comptime GHOSTTY_MOUSE_ENCODER_OPT_INVALID = 0
"""Not a real option. ghostty_mouse_encoder_set() returns GHOSTTY_INVALID_VALUE for it."""
comptime GHOSTTY_MOUSE_ENCODER_OPT_EVENT = 1
"""Mouse tracking mode (value: GhosttyMouseTrackingMode, default: GHOSTTY_MOUSE_TRACKING_NONE)."""
comptime GHOSTTY_MOUSE_ENCODER_OPT_FORMAT = 2
"""Mouse output format (value: GhosttyMouseFormat, default: GHOSTTY_MOUSE_FORMAT_X10)."""
comptime GHOSTTY_MOUSE_ENCODER_OPT_SIZE = 3
"""Renderer size context (value: GhosttyMouseEncoderSize, default: a 1x1 pixel screen with 1x1 pixel cells and no padding)."""
comptime GHOSTTY_MOUSE_ENCODER_OPT_ANY_BUTTON_PRESSED = 4
"""Whether any mouse button is currently pressed (value: bool, default: false)."""
comptime GHOSTTY_MOUSE_ENCODER_OPT_TRACK_LAST_CELL = 5
"""Whether to skip motion events that stay in the same cell (value: bool, default: false)."""


def ghostty_mouse_event_new(allocator: Optional[GhosttyAllocator] = None) raises -> GhosttyMouseEvent:
    """Create a mouse event using the given or default allocator.

    Args:
        allocator: The allocator, or None for the library's default.

    Returns:
        The new handle. The caller owns it and must free it with `ghostty_mouse_event_free`.

    Raises:
        Error: If it could not be created.
    """
    var handle: Optional[GhosttyMouseEvent] = None
    var code = ghostty()._fn_ghostty_mouse_event_new(allocator, Pointer(to=handle))
    _check(code, "ghostty_mouse_event_new")
    if not handle:
        raise Error("ghostty_mouse_event_new succeeded but returned NULL")
    return handle.value()


def ghostty_mouse_encoder_new(allocator: Optional[GhosttyAllocator] = None) raises -> GhosttyMouseEncoder:
    """Create a mouse encoder using the given or default allocator.

    Args:
        allocator: The allocator, or None for the library's default.

    Returns:
        The new handle. The caller owns it and must free it with `ghostty_mouse_encoder_free`.

    Raises:
        Error: If it could not be created.
    """
    var handle: Optional[GhosttyMouseEncoder] = None
    var code = ghostty()._fn_ghostty_mouse_encoder_new(allocator, Pointer(to=handle))
    _check(code, "ghostty_mouse_encoder_new")
    if not handle:
        raise Error("ghostty_mouse_encoder_new succeeded but returned NULL")
    return handle.value()


def ghostty_mouse_event_free(event: MutPointer[NoneType, _]):
    """Free a mouse event.

    Args:
        event: The event to free.
    """
    ghostty()._fn_ghostty_mouse_event_free(event)


def ghostty_mouse_event_set_action(event: MutPointer[NoneType, _], action: GhosttyMouseAction) -> GhosttyResult:
    """Set the event action.

    Args:
        event: The event.
        action: One of the `GHOSTTY_MOUSE_ACTION_*` constants.

    Returns:
        The result code.
    """
    return ghostty()._fn_ghostty_mouse_event_set_action(event, action)


def ghostty_mouse_event_get_action(event: ImmPointer[NoneType, _]) -> GhosttyMouseAction:
    """Get the event action.

    Args:
        event: The event.

    Returns:
        One of the `GHOSTTY_MOUSE_ACTION_*` constants.
    """
    return ghostty()._fn_ghostty_mouse_event_get_action(event)


def ghostty_mouse_event_set_button(event: MutPointer[NoneType, _], button: GhosttyMouseButton) -> GhosttyResult:
    """Set the event button.

    Args:
        event: The event.
        button: One of the `GHOSTTY_MOUSE_BUTTON_*` constants.

    Returns:
        The result code.
    """
    return ghostty()._fn_ghostty_mouse_event_set_button(event, button)


def ghostty_mouse_event_clear_button(event: MutPointer[NoneType, _]) -> GhosttyResult:
    """Set the event button to none, as for motion with no button held.

    Args:
        event: The event.

    Returns:
        The result code.
    """
    return ghostty()._fn_ghostty_mouse_event_clear_button(event)


def ghostty_mouse_event_get_button(
    event: ImmPointer[NoneType, _],
    out_button: MutPointer[GhosttyMouseButton, _],
) -> GhosttyResult:
    """Get the event button.

    Args:
        event: The event.
        out_button: Receives the button, written only on success.

    Returns:
        The result code: `GHOSTTY_NO_VALUE` if the event has no button.
    """
    return ghostty()._fn_ghostty_mouse_event_get_button(event, out_button)


def ghostty_mouse_event_set_mods(event: MutPointer[NoneType, _], mods: GhosttyMods) -> GhosttyResult:
    """Set the modifiers held during the event.

    Args:
        event: The event.
        mods: A bitmask of `GHOSTTY_MODS_*` values.

    Returns:
        The result code.
    """
    return ghostty()._fn_ghostty_mouse_event_set_mods(event, mods)


def ghostty_mouse_event_get_mods(event: ImmPointer[NoneType, _]) -> GhosttyMods:
    """Get the modifiers held during the event.

    Args:
        event: The event.

    Returns:
        A bitmask of `GHOSTTY_MODS_*` values.
    """
    return ghostty()._fn_ghostty_mouse_event_get_mods(event)


def ghostty_mouse_event_set_position(event: MutPointer[NoneType, _], position: GhosttyMousePosition) -> GhosttyResult:
    """Set the event position.

    Args:
        event: The event.
        position: The position in surface pixels.

    Returns:
        The result code.
    """
    return ghostty()._fn_ghostty_mouse_event_set_position(event, position)


def ghostty_mouse_event_get_position(event: ImmPointer[NoneType, _]) -> GhosttyMousePosition:
    """Get the event position.

    Args:
        event: The event.

    Returns:
        The position in surface pixels.
    """
    return ghostty()._fn_ghostty_mouse_event_get_position(event)


def ghostty_mouse_encoder_free(encoder: MutPointer[NoneType, _]):
    """Free a mouse encoder.

    Args:
        encoder: The encoder to free.
    """
    ghostty()._fn_ghostty_mouse_encoder_free(encoder)


def ghostty_mouse_encoder_set(
    encoder: MutPointer[NoneType, _],
    option: GhosttyMouseEncoderOption,
    value: Optional[ImmPointer[NoneType, _]],
) -> GhosttyResult:
    """Set a mouse encoder option.

    Args:
        encoder: The encoder.
        option: One of the `GHOSTTY_MOUSE_ENCODER_OPT_*` constants.
        value: Pointer to the value, or `None` to reset the option to its default.

    Returns:
        The result code.
    """
    return ghostty()._fn_ghostty_mouse_encoder_set(encoder, option, value)


def ghostty_mouse_encoder_set_from_terminal(
    encoder: MutPointer[NoneType, _],
    terminal: ImmPointer[NoneType, _],
) -> GhosttyResult:
    """Set the tracking mode and format from a terminal's current modes.

    Args:
        encoder: The encoder.
        terminal: The terminal to copy the tracking mode and format from.

    Returns:
        The result code.
    """
    return ghostty()._fn_ghostty_mouse_encoder_set_from_terminal(encoder, terminal)


def ghostty_mouse_encoder_reset(encoder: MutPointer[NoneType, _]) -> GhosttyResult:
    """Forget the last tracked cell used to skip repeated motion.

    Args:
        encoder: The encoder.

    Returns:
        The result code.
    """
    return ghostty()._fn_ghostty_mouse_encoder_reset(encoder)


def ghostty_mouse_encoder_encode(
    encoder: ImmPointer[NoneType, _],
    event: ImmPointer[NoneType, _],
    buf: MutPointer[UInt8, _],
    buf_len: c_size_t,
    out_written: MutPointer[c_size_t, _],
) -> GhosttyResult:
    """Encode a mouse event into a terminal escape sequence.

    Args:
        encoder: The encoder.
        event: The event to encode.
        buf: The buffer to write into.
        buf_len: The size of `buf` in bytes.
        out_written: Receives the bytes written, or the size needed if the result is `GHOSTTY_OUT_OF_SPACE`.

    Returns:
        The result code. Events that produce no output succeed with zero bytes written.
    """
    return ghostty()._fn_ghostty_mouse_encoder_encode(encoder, event, buf, buf_len, out_written)
