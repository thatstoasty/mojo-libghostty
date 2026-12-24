"""Key events and terminal key encoding."""

from std.ffi import c_size_t

from libghostty_mojo.allocator import CustomAllocator, _handle
from libghostty_mojo._ptr import _void
from libghostty_mojo.ghostty.keys import (
    ghostty_key_encoder_encode,
    ghostty_key_encoder_free,
    ghostty_key_encoder_new,
    ghostty_key_encoder_set,
    ghostty_key_encoder_set_from_terminal,
    ghostty_key_event_free,
    ghostty_key_event_get_action,
    ghostty_key_event_get_composing,
    ghostty_key_event_get_consumed_mods,
    ghostty_key_event_get_key,
    ghostty_key_event_get_mods,
    ghostty_key_event_get_unshifted_codepoint,
    ghostty_key_event_get_utf8,
    ghostty_key_event_new,
    ghostty_key_event_set_action,
    ghostty_key_event_set_composing,
    ghostty_key_event_set_consumed_mods,
    ghostty_key_event_set_key,
    ghostty_key_event_set_mods,
    ghostty_key_event_set_unshifted_codepoint,
    ghostty_key_event_set_utf8,
)
from libghostty_mojo.ghostty.types import _NULL
from libghostty_mojo.ghostty.types import _c_str, _check
from libghostty_mojo.ghostty.keys import GHOSTTY_KEY_UNIDENTIFIED
from libghostty_mojo.terminal import Terminal
from libghostty_mojo.ghostty.types import (
    GHOSTTY_KEY_ACTION_PRESS,
    GHOSTTY_KEY_ENCODER_OPT_ALT_ESC_PREFIX,
    GHOSTTY_KEY_ENCODER_OPT_BACKARROW_KEY_MODE,
    GHOSTTY_KEY_ENCODER_OPT_CURSOR_KEY_APPLICATION,
    GHOSTTY_KEY_ENCODER_OPT_IGNORE_KEYPAD_WITH_NUMLOCK,
    GHOSTTY_KEY_ENCODER_OPT_KEYPAD_KEY_APPLICATION,
    GHOSTTY_KEY_ENCODER_OPT_KITTY_FLAGS,
    GHOSTTY_KEY_ENCODER_OPT_MACOS_OPTION_AS_ALT,
    GHOSTTY_KEY_ENCODER_OPT_MODIFY_OTHER_KEYS_STATE_2,
    GHOSTTY_KEY_ENCODER_OPT_WIN32_INPUT,
    GHOSTTY_OUT_OF_SPACE,
    GHOSTTY_SUCCESS,
    GhosttyKey,
    GhosttyKeyAction,
    GhosttyKeyEncoder,
    GhosttyKeyEncoderOption,
    GhosttyKeyEvent,
    GhosttyKittyKeyFlags,
    GhosttyMods,
    GhosttyOptionAsAlt,
)

comptime _ENCODE_INITIAL_CAPACITY = 128
"""Starting size of the encode buffer. Grown on demand if a sequence is longer."""


# TODO(win32): bind `ghostty_key_event_set_win32`/`_get_win32` and the
# `GhosttyKeyEventWin32` struct (virtual key code, scan code, UTF-16 unit and
# control key state) once Mojo can target Windows. Without them, keys encoded
# with `KeyEncoder.set_win32_input(True)` carry no Windows key details. See
# the "Not bound yet" note in README.md.
struct KeyEvent(Movable):
    """A single key press, release or repeat.

    ```mojo
    from libghostty_mojo import KeyEvent
    from libghostty_mojo.ghostty.keys import GHOSTTY_KEY_ENTER
    from libghostty_mojo.ghostty.types import GHOSTTY_MODS_CTRL

    def main() raises:
        var event = KeyEvent()
        event.set_key(GHOSTTY_KEY_ENTER)
        event.set_mods(GHOSTTY_MODS_CTRL)
    ```
    """

    var _ptr: GhosttyKeyEvent
    """The underlying event handle."""
    var _allocator: Optional[CustomAllocator]
    """The allocator this object and what it creates use, or None for the library's default. Holding it keeps it alive."""
    var _utf8: String
    """Owned copy of the UTF-8 text. `libghostty-vt` borrows it rather than copying."""

    def __init__(out self, *, var allocator: Optional[CustomAllocator] = None) raises:
        """Create a new key event, defaulting to a press of an unidentified key.

        Args:
            allocator: The allocator for this object and what it creates, or None for the library's default.

        Raises:
            Error: If the event could not be created.
        """
        self._ptr = ghostty_key_event_new(_handle(allocator))
        self._allocator = allocator^
        self._utf8 = String()
        ghostty_key_event_set_action(self._ptr, GHOSTTY_KEY_ACTION_PRESS)
        ghostty_key_event_set_key(self._ptr, GHOSTTY_KEY_UNIDENTIFIED)

    def __deinit__(deinit self):
        """Free the event."""
        ghostty_key_event_free(self.unsafe_ptr())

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

    def set_action(mut self, action: GhosttyKeyAction):
        """Set whether this is a press, release or repeat.

        Args:
            action: One of the `GHOSTTY_KEY_ACTION_*` constants.
        """
        ghostty_key_event_set_action(self.unsafe_ptr(), action)

    def action(self) -> GhosttyKeyAction:
        """Get whether this is a press, release or repeat.

        Returns:
            One of the `GHOSTTY_KEY_ACTION_*` constants.
        """
        return ghostty_key_event_get_action(self.unsafe_ptr())

    def set_key(mut self, key: GhosttyKey):
        """Set the physical key.

        Args:
            key: One of the `GHOSTTY_KEY_*` constants from `libghostty_mojo.ghostty.keys`.
        """
        ghostty_key_event_set_key(self.unsafe_ptr(), key)

    def key(self) -> GhosttyKey:
        """Get the physical key.

        Returns:
            One of the `GHOSTTY_KEY_*` constants from `libghostty_mojo.ghostty.keys`.
        """
        return ghostty_key_event_get_key(self.unsafe_ptr())

    def set_mods(mut self, mods: GhosttyMods):
        """Set the modifiers held during this event.

        Args:
            mods: A bitmask of `GHOSTTY_MODS_*` constants.
        """
        ghostty_key_event_set_mods(self.unsafe_ptr(), mods)

    def mods(self) -> GhosttyMods:
        """Get the modifiers held during this event.

        Returns:
            A bitmask of `GHOSTTY_MODS_*` constants.
        """
        return ghostty_key_event_get_mods(self.unsafe_ptr())

    def set_consumed_mods(mut self, mods: GhosttyMods):
        """Set the modifiers consumed while translating this event to text.

        Args:
            mods: A bitmask of `GHOSTTY_MODS_*` constants.
        """
        ghostty_key_event_set_consumed_mods(self.unsafe_ptr(), mods)

    def consumed_mods(self) -> GhosttyMods:
        """Get the modifiers consumed while translating this event to text.

        Returns:
            A bitmask of `GHOSTTY_MODS_*` constants.
        """
        return ghostty_key_event_get_consumed_mods(self.unsafe_ptr())

    def set_composing(mut self, composing: Bool):
        """Set whether this event occurred during IME composition.

        Args:
            composing: True if the event occurred while composing.
        """
        ghostty_key_event_set_composing(self.unsafe_ptr(), composing)

    def composing(self) -> Bool:
        """Get whether this event occurred during IME composition.

        Returns:
            True if the event occurred while composing.
        """
        return ghostty_key_event_get_composing(self.unsafe_ptr())

    def set_unshifted_codepoint(mut self, codepoint: UInt32):
        """Set the codepoint this key would produce with no modifiers applied.

        Args:
            codepoint: The unshifted Unicode codepoint.
        """
        ghostty_key_event_set_unshifted_codepoint(self.unsafe_ptr(), codepoint)

    def unshifted_codepoint(self) -> UInt32:
        """Get the codepoint this key would produce with no modifiers applied.

        Returns:
            The unshifted Unicode codepoint.
        """
        return ghostty_key_event_get_unshifted_codepoint(self.unsafe_ptr())

    def set_utf8(mut self, var text: String) raises:
        """Set the text this key press produces. An empty string clears it.

        `libghostty-vt` borrows the bytes rather than copying them, so the event
        holds onto `text` for as long as it is set.

        Args:
            text: The UTF-8 text.

        Raises:
            Error: If the library rejected the text.
        """
        self._utf8 = text^
        # The library keeps this pointer, so it stays valid through `_utf8`, not an origin.
        var utf8 = _c_str(self._utf8).untracked()
        _check(ghostty_key_event_set_utf8(self.unsafe_ptr(), utf8), "ghostty_key_event_set_utf8")

    def utf8(self) -> String:
        """Get the text this key press produces.

        Returns:
            An owned copy of the text, empty if none is set.
        """
        return ghostty_key_event_get_utf8(self.unsafe_ptr()).to_string()


struct KeyEncoder(Movable):
    """Encodes key events into terminal escape sequences.

    ```mojo
    from libghostty_mojo import KeyEncoder, KeyEvent
    from libghostty_mojo.ghostty.keys import GHOSTTY_KEY_ARROW_UP

    def main() raises:
        var event = KeyEvent()
        event.set_key(GHOSTTY_KEY_ARROW_UP)

        var encoder = KeyEncoder()
        print(repr(encoder.encode(event)))
    ```
    """

    var _ptr: GhosttyKeyEncoder
    """The underlying encoder handle."""
    var _allocator: Optional[CustomAllocator]
    """The allocator this object and what it creates use, or None for the library's default. Holding it keeps it alive."""

    def __init__(out self, *, var allocator: Optional[CustomAllocator] = None) raises:
        """Create a new key encoder with default options.

        Args:
            allocator: The allocator for this object and what it creates, or None for the library's default.

        Raises:
            Error: If the encoder could not be created.
        """
        self._ptr = ghostty_key_encoder_new(_handle(allocator))
        self._allocator = allocator^

    def __deinit__(deinit self):
        """Free the encoder."""
        ghostty_key_encoder_free(self.unsafe_ptr())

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

    def _set[T: TrivialRegisterPassable](mut self, option: GhosttyKeyEncoderOption, value: T) raises:
        """Set an encoder option, passing `value` to C by pointer.

        Parameters:
            T: The C type of the option value, such as `UInt8` for `bool`.

        Args:
            option: One of the `GHOSTTY_KEY_ENCODER_OPT_*` constants.
            value: The option value.

        Raises:
            Error: If the library rejected the option or value.
        """
        var slot = value
        var code = ghostty_key_encoder_set(
            self.unsafe_ptr(),
            option,
            Optional(_void(slot)),
        )
        _check(code, "ghostty_key_encoder_set")

    def _set_bool(mut self, option: GhosttyKeyEncoderOption, value: Bool) raises:
        """Set an option whose C value is a `bool`.

        Args:
            option: One of the `GHOSTTY_KEY_ENCODER_OPT_*` constants.
            value: The option value.

        Raises:
            Error: If the library rejected the option or value.
        """
        self._set(option, UInt8(1) if value else UInt8(0))

    def reset_option(mut self, option: GhosttyKeyEncoderOption) raises:
        """Reset an option to its default value.

        Args:
            option: One of the `GHOSTTY_KEY_ENCODER_OPT_*` constants.

        Raises:
            Error: If the library rejected the option.
        """
        _check(ghostty_key_encoder_set(self.unsafe_ptr(), option, _NULL), "ghostty_key_encoder_set")

    def set_cursor_key_application(mut self, value: Bool) raises:
        """Set whether cursor keys are in application mode.

        Args:
            value: True to enable application mode.

        Raises:
            Error: If the library rejected the value.
        """
        self._set_bool(GHOSTTY_KEY_ENCODER_OPT_CURSOR_KEY_APPLICATION, value)

    def set_keypad_key_application(mut self, value: Bool) raises:
        """Set whether keypad keys are in application mode.

        Args:
            value: True to enable application mode.

        Raises:
            Error: If the library rejected the value.
        """
        self._set_bool(GHOSTTY_KEY_ENCODER_OPT_KEYPAD_KEY_APPLICATION, value)

    def set_ignore_keypad_with_numlock(mut self, value: Bool) raises:
        """Set whether keypad application mode is ignored while num lock is on.

        Args:
            value: True to ignore application mode while num lock is on.

        Raises:
            Error: If the library rejected the value.
        """
        self._set_bool(GHOSTTY_KEY_ENCODER_OPT_IGNORE_KEYPAD_WITH_NUMLOCK, value)

    def set_alt_esc_prefix(mut self, value: Bool) raises:
        """Set whether alt-modified keys are prefixed with ESC.

        Args:
            value: True to emit an ESC prefix.

        Raises:
            Error: If the library rejected the value.
        """
        self._set_bool(GHOSTTY_KEY_ENCODER_OPT_ALT_ESC_PREFIX, value)

    def set_modify_other_keys_state_2(mut self, value: Bool) raises:
        """Set whether xterm `modifyOtherKeys` state 2 is active.

        Args:
            value: True to enable state 2.

        Raises:
            Error: If the library rejected the value.
        """
        self._set_bool(GHOSTTY_KEY_ENCODER_OPT_MODIFY_OTHER_KEYS_STATE_2, value)

    def set_kitty_flags(mut self, flags: GhosttyKittyKeyFlags) raises:
        """Set the active Kitty keyboard protocol flags.

        Args:
            flags: A bitmask of `GHOSTTY_KITTY_KEY_*` constants.

        Raises:
            Error: If the library rejected the value.
        """
        self._set(GHOSTTY_KEY_ENCODER_OPT_KITTY_FLAGS, flags)

    def set_macos_option_as_alt(mut self, value: GhosttyOptionAsAlt) raises:
        """Set how the macOS option key maps to alt.

        Args:
            value: One of the `GHOSTTY_OPTION_AS_ALT_*` constants.

        Raises:
            Error: If the library rejected the value.
        """
        self._set(GHOSTTY_KEY_ENCODER_OPT_MACOS_OPTION_AS_ALT, value)

    def set_backarrow_key_mode(mut self, value: Bool) raises:
        """Set which byte backspace sends.

        Args:
            value: False (the default) sends 0x7f, True sends 0x08.

        Raises:
            Error: If the library rejected the value.
        """
        self._set_bool(GHOSTTY_KEY_ENCODER_OPT_BACKARROW_KEY_MODE, value)

    def set_win32_input(mut self, value: Bool) raises:
        """Set whether every key is encoded as a win32-input-mode record.

        Nonzero Kitty keyboard flags take precedence over this option.

        Args:
            value: True to enable win32-input-mode.

        Raises:
            Error: If the library rejected the value.
        """
        self._set_bool(GHOSTTY_KEY_ENCODER_OPT_WIN32_INPUT, value)

    def set_from_terminal(mut self, terminal: Terminal) raises:
        """Set the encoder's options from the modes a program enabled in a terminal.

        This covers cursor and keypad application modes, the Kitty keyboard
        flags, modifyOtherKeys and the other mode-driven options. It resets the
        macOS option-as-alt and win32-input options, so set those again
        afterwards if you use them. It is fine to call this before every event.

        Args:
            terminal: The terminal to read.

        Raises:
            Error: If the library rejected the call.
        """
        _check(
            ghostty_key_encoder_set_from_terminal(self.unsafe_ptr(), terminal.unsafe_ptr()),
            "ghostty_key_encoder_set_from_terminal",
        )

    def encode(self, event: KeyEvent) raises -> String:
        """Encode a key event into the bytes a terminal would send.

        Args:
            event: The event to encode.

        Returns:
            The encoded sequence, which is empty when the key produces no output.

        Raises:
            Error: If encoding failed for any reason other than a short buffer.
        """
        var buf = List[UInt8](length=_ENCODE_INITIAL_CAPACITY, fill=0)
        while True:
            var written = c_size_t(0)
            var code = ghostty_key_encoder_encode(
                self.unsafe_ptr(),
                event.unsafe_ptr(),
                buf.unsafe_ptr(),
                c_size_t(len(buf)),
                Pointer(to=written),
            )

            # A too-small buffer is reported as OUT_OF_SPACE, with `written` set
            # to the size actually required. Grow and retry.
            if code == GHOSTTY_OUT_OF_SPACE and Int(written) > len(buf):
                buf = List[UInt8](length=Int(written), fill=0)
                continue

            _check(code, "ghostty_key_encoder_encode")
            return String(unsafe_from_utf8=Span(buf)[0 : Int(written)])
