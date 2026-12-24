"""Mouse events and encoding them into the escape sequences a terminal program expects."""

from std.ffi import c_size_t

from libghostty_mojo.allocator import CustomAllocator, _handle
from libghostty_mojo._ptr import _void
from libghostty_mojo.ghostty.mouse import (
    ghostty_mouse_encoder_encode,
    ghostty_mouse_encoder_free,
    ghostty_mouse_encoder_new,
    ghostty_mouse_encoder_reset,
    ghostty_mouse_encoder_set,
    ghostty_mouse_encoder_set_from_terminal,
    ghostty_mouse_event_clear_button,
    ghostty_mouse_event_free,
    ghostty_mouse_event_get_action,
    ghostty_mouse_event_get_button,
    ghostty_mouse_event_get_mods,
    ghostty_mouse_event_get_position,
    ghostty_mouse_event_new,
    ghostty_mouse_event_set_action,
    ghostty_mouse_event_set_button,
    ghostty_mouse_event_set_mods,
    ghostty_mouse_event_set_position,
)
from libghostty_mojo.ghostty.types import _NULL
from libghostty_mojo.ghostty.types import _check
from libghostty_mojo.ghostty.mouse import (
    GHOSTTY_MOUSE_ACTION_PRESS,
    GHOSTTY_MOUSE_ENCODER_OPT_ANY_BUTTON_PRESSED,
    GHOSTTY_MOUSE_ENCODER_OPT_EVENT,
    GHOSTTY_MOUSE_ENCODER_OPT_FORMAT,
    GHOSTTY_MOUSE_ENCODER_OPT_SIZE,
    GHOSTTY_MOUSE_ENCODER_OPT_TRACK_LAST_CELL,
    GhosttyMouseAction,
    GhosttyMouseButton,
    GhosttyMouseEncoder,
    GhosttyMouseEncoderOption,
    GhosttyMouseEncoderSize,
    GhosttyMouseEvent,
    GhosttyMouseFormat,
    GhosttyMousePosition,
    GhosttyMouseTrackingMode,
)
from libghostty_mojo.ghostty.types import GHOSTTY_NO_VALUE, GHOSTTY_OUT_OF_SPACE, GhosttyMods
from libghostty_mojo.terminal import Terminal

comptime _ENCODE_INITIAL_CAPACITY = 128
"""Starting buffer size for `MouseEncoder.encode`. The header says 128 bytes fits typical events."""


struct MouseEvent(Movable):
    """A mouse press, release or motion at a position in surface pixels.

    ```mojo
    from libghostty_mojo import MouseEvent
    from libghostty_mojo.ghostty.mouse import GHOSTTY_MOUSE_BUTTON_LEFT

    def main() raises:
        var event = MouseEvent()
        event.set_button(GHOSTTY_MOUSE_BUTTON_LEFT)
        event.set_position(12.0, 40.0)
    ```
    """

    var _ptr: GhosttyMouseEvent
    """The underlying event handle."""
    var _allocator: Optional[CustomAllocator]
    """The allocator this object and what it creates use, or None for the library's default. Holding it keeps it alive."""

    def __init__(out self, *, var allocator: Optional[CustomAllocator] = None) raises:
        """Create a press event with no button at (0, 0).

        Args:
            allocator: The allocator for this object and what it creates, or None for the library's default.

        Raises:
            Error: If the event could not be created.
        """
        self._ptr = ghostty_mouse_event_new(_handle(allocator))
        self._allocator = allocator^
        _check(ghostty_mouse_event_set_action(self._ptr, GHOSTTY_MOUSE_ACTION_PRESS), "set_action")

    def __deinit__(deinit self):
        """Free the event."""
        ghostty_mouse_event_free(self.unsafe_ptr())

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

    def set_action(mut self, action: GhosttyMouseAction) raises:
        """Set whether this is a press, release or motion.

        Args:
            action: One of the `GHOSTTY_MOUSE_ACTION_*` constants.

        Raises:
            Error: If the action is unknown.
        """
        _check(ghostty_mouse_event_set_action(self.unsafe_ptr(), action), "ghostty_mouse_event_set_action")

    def action(self) -> GhosttyMouseAction:
        """Get whether this is a press, release or motion.

        Returns:
            One of the `GHOSTTY_MOUSE_ACTION_*` constants.
        """
        return ghostty_mouse_event_get_action(self.unsafe_ptr())

    def set_button(mut self, button: GhosttyMouseButton) raises:
        """Set the button.

        Args:
            button: One of the `GHOSTTY_MOUSE_BUTTON_*` constants.

        Raises:
            Error: If the button is unknown.
        """
        _check(ghostty_mouse_event_set_button(self.unsafe_ptr(), button), "ghostty_mouse_event_set_button")

    def clear_button(mut self) raises:
        """Set the button to none, as for motion with no button held. New events have no button.

        Raises:
            Error: If the library rejected the call.
        """
        _check(ghostty_mouse_event_clear_button(self.unsafe_ptr()), "ghostty_mouse_event_clear_button")

    def button(self) raises -> Optional[GhosttyMouseButton]:
        """Get the button.

        Returns:
            One of the `GHOSTTY_MOUSE_BUTTON_*` constants, or `None` if the event has no button.

        Raises:
            Error: If the button could not be read.
        """
        var button = GhosttyMouseButton(0)
        var code = ghostty_mouse_event_get_button(self.unsafe_ptr(), Pointer(to=button))
        if code == GHOSTTY_NO_VALUE:
            return None
        _check(code, "ghostty_mouse_event_get_button")
        return button

    def set_mods(mut self, mods: GhosttyMods) raises:
        """Set the keyboard modifiers held during the event.

        Args:
            mods: A bitmask of `GHOSTTY_MODS_*` values.

        Raises:
            Error: If the library rejected the value.
        """
        _check(ghostty_mouse_event_set_mods(self.unsafe_ptr(), mods), "ghostty_mouse_event_set_mods")

    def mods(self) -> GhosttyMods:
        """Get the keyboard modifiers held during the event.

        Returns:
            A bitmask of `GHOSTTY_MODS_*` values.
        """
        return ghostty_mouse_event_get_mods(self.unsafe_ptr())

    def set_position(mut self, x: Float32, y: Float32) raises:
        """Set the position in surface pixels, with (0, 0) at the top-left of the surface.

        Args:
            x: Pixels from the left edge.
            y: Pixels from the top edge.

        Raises:
            Error: If the library rejected the value.
        """
        _check(
            ghostty_mouse_event_set_position(self.unsafe_ptr(), GhosttyMousePosition(x, y)),
            "ghostty_mouse_event_set_position",
        )

    def position(self) -> GhosttyMousePosition:
        """Get the position in surface pixels.

        Returns:
            The position.
        """
        return ghostty_mouse_event_get_position(self.unsafe_ptr())


struct MouseEncoder(Movable):
    """Encodes mouse events into the escape sequences a terminal program expects.

    A new encoder has tracking turned off, so it encodes nothing until you set
    a tracking mode, either directly or from a terminal's modes with
    `set_from_terminal`. Set the size so pixel positions map to the right cells.

    ```mojo
    from libghostty_mojo import MouseEncoder, MouseEvent
    from libghostty_mojo.ghostty.mouse import (
        GHOSTTY_MOUSE_BUTTON_LEFT,
        GHOSTTY_MOUSE_FORMAT_SGR,
        GHOSTTY_MOUSE_TRACKING_NORMAL,
        GhosttyMouseEncoderSize,
    )

    def main() raises:
        var encoder = MouseEncoder()
        encoder.set_tracking_mode(GHOSTTY_MOUSE_TRACKING_NORMAL)
        encoder.set_format(GHOSTTY_MOUSE_FORMAT_SGR)
        encoder.set_size(GhosttyMouseEncoderSize.of(800, 600, cell_width=10, cell_height=20))

        var event = MouseEvent()
        event.set_button(GHOSTTY_MOUSE_BUTTON_LEFT)
        event.set_position(12.5, 40.0)
        print(repr(encoder.encode(event)))  # '\\x1b[<0;2;3M'
    ```
    """

    var _ptr: GhosttyMouseEncoder
    """The underlying encoder handle."""
    var _allocator: Optional[CustomAllocator]
    """The allocator this object and what it creates use, or None for the library's default. Holding it keeps it alive."""

    def __init__(out self, *, var allocator: Optional[CustomAllocator] = None) raises:
        """Create an encoder with tracking off, X10 format and a 1x1 pixel size.

        Args:
            allocator: The allocator for this object and what it creates, or None for the library's default.

        Raises:
            Error: If the encoder could not be created.
        """
        self._ptr = ghostty_mouse_encoder_new(_handle(allocator))
        self._allocator = allocator^

    def __deinit__(deinit self):
        """Free the encoder."""
        ghostty_mouse_encoder_free(self.unsafe_ptr())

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

    def _set[T: TrivialRegisterPassable](mut self, option: GhosttyMouseEncoderOption, value: T) raises:
        """Set an option, passing `value` to C by pointer.

        Parameters:
            T: The C value type documented for `option`.

        Args:
            option: One of the `GHOSTTY_MOUSE_ENCODER_OPT_*` constants.
            value: The value.

        Raises:
            Error: If the library rejected the option or value.
        """
        var slot = value
        var code = ghostty_mouse_encoder_set(
            self.unsafe_ptr(),
            option,
            Optional(_void(slot)),
        )
        _check(code, "ghostty_mouse_encoder_set")

    def reset_option(mut self, option: GhosttyMouseEncoderOption) raises:
        """Reset an option to the default a new encoder starts with.

        Args:
            option: One of the `GHOSTTY_MOUSE_ENCODER_OPT_*` constants.

        Raises:
            Error: If the option is unknown.
        """
        _check(ghostty_mouse_encoder_set(self.unsafe_ptr(), option, _NULL), "ghostty_mouse_encoder_set")

    def set_tracking_mode(mut self, mode: GhosttyMouseTrackingMode) raises:
        """Set which events are reported. The default, `NONE`, reports nothing.

        Args:
            mode: One of the `GHOSTTY_MOUSE_TRACKING_*` constants.

        Raises:
            Error: If the mode is unknown.
        """
        self._set(GHOSTTY_MOUSE_ENCODER_OPT_EVENT, mode)

    def set_format(mut self, format: GhosttyMouseFormat) raises:
        """Set the output format. The default is X10.

        Args:
            format: One of the `GHOSTTY_MOUSE_FORMAT_*` constants.

        Raises:
            Error: If the format is unknown.
        """
        self._set(GHOSTTY_MOUSE_ENCODER_OPT_FORMAT, format)

    def set_size(mut self, size: GhosttyMouseEncoderSize) raises:
        """Set the rendered geometry used to turn pixel positions into cells.

        Setting the size it already has does nothing, so it is fine to set it
        before every event.

        Args:
            size: The geometry, built with `GhosttyMouseEncoderSize.of`.

        Raises:
            Error: If the size is too small or has a zero cell dimension.
        """
        self._set(GHOSTTY_MOUSE_ENCODER_OPT_SIZE, size)

    def set_any_button_pressed(mut self, value: Bool) raises:
        """Set whether any mouse button is currently held, for button-event tracking.

        Args:
            value: True while a button is held.

        Raises:
            Error: If the library rejected the value.
        """
        self._set(GHOSTTY_MOUSE_ENCODER_OPT_ANY_BUTTON_PRESSED, UInt8(1) if value else UInt8(0))

    def set_track_last_cell(mut self, value: Bool) raises:
        """Set whether motion that stays in the same cell is skipped, as xterm and Ghostty do.

        Args:
            value: True to report motion only when the pointer changes cell.

        Raises:
            Error: If the library rejected the value.
        """
        self._set(GHOSTTY_MOUSE_ENCODER_OPT_TRACK_LAST_CELL, UInt8(1) if value else UInt8(0))

    def set_from_terminal(mut self, terminal: Terminal) raises:
        """Set the tracking mode and format from the modes a program enabled in a terminal.

        The size and button state are left alone. It is fine to call this before every event.

        Args:
            terminal: The terminal to read.

        Raises:
            Error: If the library rejected the call.
        """
        _check(
            ghostty_mouse_encoder_set_from_terminal(self.unsafe_ptr(), terminal.unsafe_ptr()),
            "ghostty_mouse_encoder_set_from_terminal",
        )

    def reset(mut self) raises:
        """Forget the last cell remembered for skipping repeated motion.

        Raises:
            Error: If the library rejected the call.
        """
        _check(ghostty_mouse_encoder_reset(self.unsafe_ptr()), "ghostty_mouse_encoder_reset")

    def encode(mut self, event: MouseEvent) raises -> String:
        """Encode a mouse event into the bytes a terminal would send.

        Args:
            event: The event to encode.

        Returns:
            The encoded sequence, empty when the current mode does not report the event.

        Raises:
            Error: If encoding failed for any reason other than a short buffer.
        """
        var buf = List[UInt8](length=_ENCODE_INITIAL_CAPACITY, fill=0)
        while True:
            var written = c_size_t(0)
            var code = ghostty_mouse_encoder_encode(
                self.unsafe_ptr(),
                event.unsafe_ptr(),
                buf.unsafe_ptr(),
                c_size_t(len(buf)),
                Pointer(to=written),
            )
            if code == GHOSTTY_OUT_OF_SPACE and Int(written) > len(buf):
                buf = List[UInt8](length=Int(written), fill=0)
                continue
            _check(code, "ghostty_mouse_encoder_encode")
            return String(unsafe_from_utf8=Span(buf)[0 : Int(written)])
