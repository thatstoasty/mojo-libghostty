"""Physical key codes from the `libghostty-vt` `GhosttyKey` enumeration.

Generated from `include/ghostty/vt/key/event.h`. The C enum assigns no
explicit values past 0, so these are sequential.
"""

from std.ffi import c_size_t
from libghostty_mojo.ghostty.api import ghostty
from libghostty_mojo.ghostty.terminal import GhosttyTerminal
from libghostty_mojo.ghostty.types import (
    GhosttyAllocator,
    GhosttyKey,
    GhosttyKeyAction,
    GhosttyKeyEncoder,
    GhosttyKeyEncoderOption,
    GhosttyKeyEvent,
    GhosttyMods,
    GhosttyResult,
    GhosttyExternalString,
    GhosttyString,
    ImmutExternalPointer,
    MutExternalPointer,
    _check,
)

comptime GHOSTTY_KEY_UNIDENTIFIED: GhosttyKey = 0
"""The Unidentified key."""
comptime GHOSTTY_KEY_BACKQUOTE: GhosttyKey = 1
"""The Backquote key."""
comptime GHOSTTY_KEY_BACKSLASH: GhosttyKey = 2
"""The Backslash key."""
comptime GHOSTTY_KEY_BRACKET_LEFT: GhosttyKey = 3
"""The Bracket Left key."""
comptime GHOSTTY_KEY_BRACKET_RIGHT: GhosttyKey = 4
"""The Bracket Right key."""
comptime GHOSTTY_KEY_COMMA: GhosttyKey = 5
"""The Comma key."""
comptime GHOSTTY_KEY_DIGIT_0: GhosttyKey = 6
"""The Digit 0 key."""
comptime GHOSTTY_KEY_DIGIT_1: GhosttyKey = 7
"""The Digit 1 key."""
comptime GHOSTTY_KEY_DIGIT_2: GhosttyKey = 8
"""The Digit 2 key."""
comptime GHOSTTY_KEY_DIGIT_3: GhosttyKey = 9
"""The Digit 3 key."""
comptime GHOSTTY_KEY_DIGIT_4: GhosttyKey = 10
"""The Digit 4 key."""
comptime GHOSTTY_KEY_DIGIT_5: GhosttyKey = 11
"""The Digit 5 key."""
comptime GHOSTTY_KEY_DIGIT_6: GhosttyKey = 12
"""The Digit 6 key."""
comptime GHOSTTY_KEY_DIGIT_7: GhosttyKey = 13
"""The Digit 7 key."""
comptime GHOSTTY_KEY_DIGIT_8: GhosttyKey = 14
"""The Digit 8 key."""
comptime GHOSTTY_KEY_DIGIT_9: GhosttyKey = 15
"""The Digit 9 key."""
comptime GHOSTTY_KEY_EQUAL: GhosttyKey = 16
"""The Equal key."""
comptime GHOSTTY_KEY_INTL_BACKSLASH: GhosttyKey = 17
"""The Intl Backslash key."""
comptime GHOSTTY_KEY_INTL_RO: GhosttyKey = 18
"""The Intl Ro key."""
comptime GHOSTTY_KEY_INTL_YEN: GhosttyKey = 19
"""The Intl Yen key."""
comptime GHOSTTY_KEY_A: GhosttyKey = 20
"""The A key."""
comptime GHOSTTY_KEY_B: GhosttyKey = 21
"""The B key."""
comptime GHOSTTY_KEY_C: GhosttyKey = 22
"""The C key."""
comptime GHOSTTY_KEY_D: GhosttyKey = 23
"""The D key."""
comptime GHOSTTY_KEY_E: GhosttyKey = 24
"""The E key."""
comptime GHOSTTY_KEY_F: GhosttyKey = 25
"""The F key."""
comptime GHOSTTY_KEY_G: GhosttyKey = 26
"""The G key."""
comptime GHOSTTY_KEY_H: GhosttyKey = 27
"""The H key."""
comptime GHOSTTY_KEY_I: GhosttyKey = 28
"""The I key."""
comptime GHOSTTY_KEY_J: GhosttyKey = 29
"""The J key."""
comptime GHOSTTY_KEY_K: GhosttyKey = 30
"""The K key."""
comptime GHOSTTY_KEY_L: GhosttyKey = 31
"""The L key."""
comptime GHOSTTY_KEY_M: GhosttyKey = 32
"""The M key."""
comptime GHOSTTY_KEY_N: GhosttyKey = 33
"""The N key."""
comptime GHOSTTY_KEY_O: GhosttyKey = 34
"""The O key."""
comptime GHOSTTY_KEY_P: GhosttyKey = 35
"""The P key."""
comptime GHOSTTY_KEY_Q: GhosttyKey = 36
"""The Q key."""
comptime GHOSTTY_KEY_R: GhosttyKey = 37
"""The R key."""
comptime GHOSTTY_KEY_S: GhosttyKey = 38
"""The S key."""
comptime GHOSTTY_KEY_T: GhosttyKey = 39
"""The T key."""
comptime GHOSTTY_KEY_U: GhosttyKey = 40
"""The U key."""
comptime GHOSTTY_KEY_V: GhosttyKey = 41
"""The V key."""
comptime GHOSTTY_KEY_W: GhosttyKey = 42
"""The W key."""
comptime GHOSTTY_KEY_X: GhosttyKey = 43
"""The X key."""
comptime GHOSTTY_KEY_Y: GhosttyKey = 44
"""The Y key."""
comptime GHOSTTY_KEY_Z: GhosttyKey = 45
"""The Z key."""
comptime GHOSTTY_KEY_MINUS: GhosttyKey = 46
"""The Minus key."""
comptime GHOSTTY_KEY_PERIOD: GhosttyKey = 47
"""The Period key."""
comptime GHOSTTY_KEY_QUOTE: GhosttyKey = 48
"""The Quote key."""
comptime GHOSTTY_KEY_SEMICOLON: GhosttyKey = 49
"""The Semicolon key."""
comptime GHOSTTY_KEY_SLASH: GhosttyKey = 50
"""The Slash key."""
comptime GHOSTTY_KEY_ALT_LEFT: GhosttyKey = 51
"""The Alt Left key."""
comptime GHOSTTY_KEY_ALT_RIGHT: GhosttyKey = 52
"""The Alt Right key."""
comptime GHOSTTY_KEY_BACKSPACE: GhosttyKey = 53
"""The Backspace key."""
comptime GHOSTTY_KEY_CAPS_LOCK: GhosttyKey = 54
"""The Caps Lock key."""
comptime GHOSTTY_KEY_CONTEXT_MENU: GhosttyKey = 55
"""The Context Menu key."""
comptime GHOSTTY_KEY_CONTROL_LEFT: GhosttyKey = 56
"""The Control Left key."""
comptime GHOSTTY_KEY_CONTROL_RIGHT: GhosttyKey = 57
"""The Control Right key."""
comptime GHOSTTY_KEY_ENTER: GhosttyKey = 58
"""The Enter key."""
comptime GHOSTTY_KEY_META_LEFT: GhosttyKey = 59
"""The Meta Left key."""
comptime GHOSTTY_KEY_META_RIGHT: GhosttyKey = 60
"""The Meta Right key."""
comptime GHOSTTY_KEY_SHIFT_LEFT: GhosttyKey = 61
"""The Shift Left key."""
comptime GHOSTTY_KEY_SHIFT_RIGHT: GhosttyKey = 62
"""The Shift Right key."""
comptime GHOSTTY_KEY_SPACE: GhosttyKey = 63
"""The Space key."""
comptime GHOSTTY_KEY_TAB: GhosttyKey = 64
"""The Tab key."""
comptime GHOSTTY_KEY_CONVERT: GhosttyKey = 65
"""The Convert key."""
comptime GHOSTTY_KEY_KANA_MODE: GhosttyKey = 66
"""The Kana Mode key."""
comptime GHOSTTY_KEY_NON_CONVERT: GhosttyKey = 67
"""The Non Convert key."""
comptime GHOSTTY_KEY_DELETE: GhosttyKey = 68
"""The Delete key."""
comptime GHOSTTY_KEY_END: GhosttyKey = 69
"""The End key."""
comptime GHOSTTY_KEY_HELP: GhosttyKey = 70
"""The Help key."""
comptime GHOSTTY_KEY_HOME: GhosttyKey = 71
"""The Home key."""
comptime GHOSTTY_KEY_INSERT: GhosttyKey = 72
"""The Insert key."""
comptime GHOSTTY_KEY_PAGE_DOWN: GhosttyKey = 73
"""The Page Down key."""
comptime GHOSTTY_KEY_PAGE_UP: GhosttyKey = 74
"""The Page Up key."""
comptime GHOSTTY_KEY_ARROW_DOWN: GhosttyKey = 75
"""The Arrow Down key."""
comptime GHOSTTY_KEY_ARROW_LEFT: GhosttyKey = 76
"""The Arrow Left key."""
comptime GHOSTTY_KEY_ARROW_RIGHT: GhosttyKey = 77
"""The Arrow Right key."""
comptime GHOSTTY_KEY_ARROW_UP: GhosttyKey = 78
"""The Arrow Up key."""
comptime GHOSTTY_KEY_NUM_LOCK: GhosttyKey = 79
"""The Num Lock key."""
comptime GHOSTTY_KEY_NUMPAD_0: GhosttyKey = 80
"""The Numpad 0 key."""
comptime GHOSTTY_KEY_NUMPAD_1: GhosttyKey = 81
"""The Numpad 1 key."""
comptime GHOSTTY_KEY_NUMPAD_2: GhosttyKey = 82
"""The Numpad 2 key."""
comptime GHOSTTY_KEY_NUMPAD_3: GhosttyKey = 83
"""The Numpad 3 key."""
comptime GHOSTTY_KEY_NUMPAD_4: GhosttyKey = 84
"""The Numpad 4 key."""
comptime GHOSTTY_KEY_NUMPAD_5: GhosttyKey = 85
"""The Numpad 5 key."""
comptime GHOSTTY_KEY_NUMPAD_6: GhosttyKey = 86
"""The Numpad 6 key."""
comptime GHOSTTY_KEY_NUMPAD_7: GhosttyKey = 87
"""The Numpad 7 key."""
comptime GHOSTTY_KEY_NUMPAD_8: GhosttyKey = 88
"""The Numpad 8 key."""
comptime GHOSTTY_KEY_NUMPAD_9: GhosttyKey = 89
"""The Numpad 9 key."""
comptime GHOSTTY_KEY_NUMPAD_ADD: GhosttyKey = 90
"""The Numpad Add key."""
comptime GHOSTTY_KEY_NUMPAD_BACKSPACE: GhosttyKey = 91
"""The Numpad Backspace key."""
comptime GHOSTTY_KEY_NUMPAD_CLEAR: GhosttyKey = 92
"""The Numpad Clear key."""
comptime GHOSTTY_KEY_NUMPAD_CLEAR_ENTRY: GhosttyKey = 93
"""The Numpad Clear Entry key."""
comptime GHOSTTY_KEY_NUMPAD_COMMA: GhosttyKey = 94
"""The Numpad Comma key."""
comptime GHOSTTY_KEY_NUMPAD_DECIMAL: GhosttyKey = 95
"""The Numpad Decimal key."""
comptime GHOSTTY_KEY_NUMPAD_DIVIDE: GhosttyKey = 96
"""The Numpad Divide key."""
comptime GHOSTTY_KEY_NUMPAD_ENTER: GhosttyKey = 97
"""The Numpad Enter key."""
comptime GHOSTTY_KEY_NUMPAD_EQUAL: GhosttyKey = 98
"""The Numpad Equal key."""
comptime GHOSTTY_KEY_NUMPAD_MEMORY_ADD: GhosttyKey = 99
"""The Numpad Memory Add key."""
comptime GHOSTTY_KEY_NUMPAD_MEMORY_CLEAR: GhosttyKey = 100
"""The Numpad Memory Clear key."""
comptime GHOSTTY_KEY_NUMPAD_MEMORY_RECALL: GhosttyKey = 101
"""The Numpad Memory Recall key."""
comptime GHOSTTY_KEY_NUMPAD_MEMORY_STORE: GhosttyKey = 102
"""The Numpad Memory Store key."""
comptime GHOSTTY_KEY_NUMPAD_MEMORY_SUBTRACT: GhosttyKey = 103
"""The Numpad Memory Subtract key."""
comptime GHOSTTY_KEY_NUMPAD_MULTIPLY: GhosttyKey = 104
"""The Numpad Multiply key."""
comptime GHOSTTY_KEY_NUMPAD_PAREN_LEFT: GhosttyKey = 105
"""The Numpad Paren Left key."""
comptime GHOSTTY_KEY_NUMPAD_PAREN_RIGHT: GhosttyKey = 106
"""The Numpad Paren Right key."""
comptime GHOSTTY_KEY_NUMPAD_SUBTRACT: GhosttyKey = 107
"""The Numpad Subtract key."""
comptime GHOSTTY_KEY_NUMPAD_SEPARATOR: GhosttyKey = 108
"""The Numpad Separator key."""
comptime GHOSTTY_KEY_NUMPAD_UP: GhosttyKey = 109
"""The Numpad Up key."""
comptime GHOSTTY_KEY_NUMPAD_DOWN: GhosttyKey = 110
"""The Numpad Down key."""
comptime GHOSTTY_KEY_NUMPAD_RIGHT: GhosttyKey = 111
"""The Numpad Right key."""
comptime GHOSTTY_KEY_NUMPAD_LEFT: GhosttyKey = 112
"""The Numpad Left key."""
comptime GHOSTTY_KEY_NUMPAD_BEGIN: GhosttyKey = 113
"""The Numpad Begin key."""
comptime GHOSTTY_KEY_NUMPAD_HOME: GhosttyKey = 114
"""The Numpad Home key."""
comptime GHOSTTY_KEY_NUMPAD_END: GhosttyKey = 115
"""The Numpad End key."""
comptime GHOSTTY_KEY_NUMPAD_INSERT: GhosttyKey = 116
"""The Numpad Insert key."""
comptime GHOSTTY_KEY_NUMPAD_DELETE: GhosttyKey = 117
"""The Numpad Delete key."""
comptime GHOSTTY_KEY_NUMPAD_PAGE_UP: GhosttyKey = 118
"""The Numpad Page Up key."""
comptime GHOSTTY_KEY_NUMPAD_PAGE_DOWN: GhosttyKey = 119
"""The Numpad Page Down key."""
comptime GHOSTTY_KEY_ESCAPE: GhosttyKey = 120
"""The Escape key."""
comptime GHOSTTY_KEY_F1: GhosttyKey = 121
"""The F1 key."""
comptime GHOSTTY_KEY_F2: GhosttyKey = 122
"""The F2 key."""
comptime GHOSTTY_KEY_F3: GhosttyKey = 123
"""The F3 key."""
comptime GHOSTTY_KEY_F4: GhosttyKey = 124
"""The F4 key."""
comptime GHOSTTY_KEY_F5: GhosttyKey = 125
"""The F5 key."""
comptime GHOSTTY_KEY_F6: GhosttyKey = 126
"""The F6 key."""
comptime GHOSTTY_KEY_F7: GhosttyKey = 127
"""The F7 key."""
comptime GHOSTTY_KEY_F8: GhosttyKey = 128
"""The F8 key."""
comptime GHOSTTY_KEY_F9: GhosttyKey = 129
"""The F9 key."""
comptime GHOSTTY_KEY_F10: GhosttyKey = 130
"""The F10 key."""
comptime GHOSTTY_KEY_F11: GhosttyKey = 131
"""The F11 key."""
comptime GHOSTTY_KEY_F12: GhosttyKey = 132
"""The F12 key."""
comptime GHOSTTY_KEY_F13: GhosttyKey = 133
"""The F13 key."""
comptime GHOSTTY_KEY_F14: GhosttyKey = 134
"""The F14 key."""
comptime GHOSTTY_KEY_F15: GhosttyKey = 135
"""The F15 key."""
comptime GHOSTTY_KEY_F16: GhosttyKey = 136
"""The F16 key."""
comptime GHOSTTY_KEY_F17: GhosttyKey = 137
"""The F17 key."""
comptime GHOSTTY_KEY_F18: GhosttyKey = 138
"""The F18 key."""
comptime GHOSTTY_KEY_F19: GhosttyKey = 139
"""The F19 key."""
comptime GHOSTTY_KEY_F20: GhosttyKey = 140
"""The F20 key."""
comptime GHOSTTY_KEY_F21: GhosttyKey = 141
"""The F21 key."""
comptime GHOSTTY_KEY_F22: GhosttyKey = 142
"""The F22 key."""
comptime GHOSTTY_KEY_F23: GhosttyKey = 143
"""The F23 key."""
comptime GHOSTTY_KEY_F24: GhosttyKey = 144
"""The F24 key."""
comptime GHOSTTY_KEY_F25: GhosttyKey = 145
"""The F25 key."""
comptime GHOSTTY_KEY_FN: GhosttyKey = 146
"""The Fn key."""
comptime GHOSTTY_KEY_FN_LOCK: GhosttyKey = 147
"""The Fn Lock key."""
comptime GHOSTTY_KEY_PRINT_SCREEN: GhosttyKey = 148
"""The Print Screen key."""
comptime GHOSTTY_KEY_SCROLL_LOCK: GhosttyKey = 149
"""The Scroll Lock key."""
comptime GHOSTTY_KEY_PAUSE: GhosttyKey = 150
"""The Pause key."""
comptime GHOSTTY_KEY_BROWSER_BACK: GhosttyKey = 151
"""The Browser Back key."""
comptime GHOSTTY_KEY_BROWSER_FAVORITES: GhosttyKey = 152
"""The Browser Favorites key."""
comptime GHOSTTY_KEY_BROWSER_FORWARD: GhosttyKey = 153
"""The Browser Forward key."""
comptime GHOSTTY_KEY_BROWSER_HOME: GhosttyKey = 154
"""The Browser Home key."""
comptime GHOSTTY_KEY_BROWSER_REFRESH: GhosttyKey = 155
"""The Browser Refresh key."""
comptime GHOSTTY_KEY_BROWSER_SEARCH: GhosttyKey = 156
"""The Browser Search key."""
comptime GHOSTTY_KEY_BROWSER_STOP: GhosttyKey = 157
"""The Browser Stop key."""
comptime GHOSTTY_KEY_EJECT: GhosttyKey = 158
"""The Eject key."""
comptime GHOSTTY_KEY_LAUNCH_APP_1: GhosttyKey = 159
"""The Launch App 1 key."""
comptime GHOSTTY_KEY_LAUNCH_APP_2: GhosttyKey = 160
"""The Launch App 2 key."""
comptime GHOSTTY_KEY_LAUNCH_MAIL: GhosttyKey = 161
"""The Launch Mail key."""
comptime GHOSTTY_KEY_MEDIA_PLAY_PAUSE: GhosttyKey = 162
"""The Media Play Pause key."""
comptime GHOSTTY_KEY_MEDIA_SELECT: GhosttyKey = 163
"""The Media Select key."""
comptime GHOSTTY_KEY_MEDIA_STOP: GhosttyKey = 164
"""The Media Stop key."""
comptime GHOSTTY_KEY_MEDIA_TRACK_NEXT: GhosttyKey = 165
"""The Media Track Next key."""
comptime GHOSTTY_KEY_MEDIA_TRACK_PREVIOUS: GhosttyKey = 166
"""The Media Track Previous key."""
comptime GHOSTTY_KEY_POWER: GhosttyKey = 167
"""The Power key."""
comptime GHOSTTY_KEY_SLEEP: GhosttyKey = 168
"""The Sleep key."""
comptime GHOSTTY_KEY_AUDIO_VOLUME_DOWN: GhosttyKey = 169
"""The Audio Volume Down key."""
comptime GHOSTTY_KEY_AUDIO_VOLUME_MUTE: GhosttyKey = 170
"""The Audio Volume Mute key."""
comptime GHOSTTY_KEY_AUDIO_VOLUME_UP: GhosttyKey = 171
"""The Audio Volume Up key."""
comptime GHOSTTY_KEY_WAKE_UP: GhosttyKey = 172
"""The Wake Up key."""
comptime GHOSTTY_KEY_COPY: GhosttyKey = 173
"""The Copy key."""
comptime GHOSTTY_KEY_CUT: GhosttyKey = 174
"""The Cut key."""
comptime GHOSTTY_KEY_PASTE: GhosttyKey = 175
"""The Paste key."""


def ghostty_key_event_new(allocator: Optional[GhosttyAllocator] = None) raises -> GhosttyKeyEvent:
    """Create a new key event using the given or default allocator.

    Args:
        allocator: The allocator, or None for the library's default.

    Returns:
        The new event. The caller owns it and must free it with `ghostty_key_event_free`.

    Raises:
        Error: If the event could not be created.
    """
    var handle: Optional[GhosttyKeyEvent] = None
    var code = ghostty()._fn_ghostty_key_event_new(allocator, Pointer(to=handle))
    _check(code, "ghostty_key_event_new")
    if not handle:
        raise Error("ghostty_key_event_new succeeded but returned NULL")
    return handle.value()


def ghostty_key_event_free(event: MutPointer[NoneType, _]):
    """Free a key event.

    Args:
        event: The event to free.
    """
    ghostty()._fn_ghostty_key_event_free(event)


def ghostty_key_event_set_action(event: MutPointer[NoneType, _], action: GhosttyKeyAction):
    """Set the action of a key event.

    Args:
        event: The event to modify.
        action: One of the `GHOSTTY_KEY_ACTION_*` constants.
    """
    ghostty()._fn_ghostty_key_event_set_action(event, action)


def ghostty_key_event_get_action(event: ImmPointer[NoneType, _]) -> GhosttyKeyAction:
    """Get the action of a key event.

    Args:
        event: The event to inspect.

    Returns:
        One of the `GHOSTTY_KEY_ACTION_*` constants.
    """
    return ghostty()._fn_ghostty_key_event_get_action(event)


def ghostty_key_event_set_key(event: MutPointer[NoneType, _], key: GhosttyKey):
    """Set the physical key of a key event.

    Args:
        event: The event to modify.
        key: One of the `GHOSTTY_KEY_*` constants.
    """
    ghostty()._fn_ghostty_key_event_set_key(event, key)


def ghostty_key_event_get_key(event: ImmPointer[NoneType, _]) -> GhosttyKey:
    """Get the physical key of a key event.

    Args:
        event: The event to inspect.

    Returns:
        One of the `GHOSTTY_KEY_*` constants.
    """
    return ghostty()._fn_ghostty_key_event_get_key(event)


def ghostty_key_event_set_mods(event: MutPointer[NoneType, _], mods: GhosttyMods):
    """Set the modifiers held during a key event.

    Args:
        event: The event to modify.
        mods: A bitmask of `GHOSTTY_MODS_*` constants.
    """
    ghostty()._fn_ghostty_key_event_set_mods(event, mods)


def ghostty_key_event_get_mods(event: ImmPointer[NoneType, _]) -> GhosttyMods:
    """Get the modifiers held during a key event.

    Args:
        event: The event to inspect.

    Returns:
        A bitmask of `GHOSTTY_MODS_*` constants.
    """
    return ghostty()._fn_ghostty_key_event_get_mods(event)


def ghostty_key_event_set_consumed_mods(event: MutPointer[NoneType, _], mods: GhosttyMods):
    """Set the modifiers consumed while translating a key event.

    Args:
        event: The event to modify.
        mods: A bitmask of `GHOSTTY_MODS_*` constants.
    """
    ghostty()._fn_ghostty_key_event_set_consumed_mods(event, mods)


def ghostty_key_event_get_consumed_mods(event: ImmPointer[NoneType, _]) -> GhosttyMods:
    """Get the modifiers consumed while translating a key event.

    Args:
        event: The event to inspect.

    Returns:
        A bitmask of `GHOSTTY_MODS_*` constants.
    """
    return ghostty()._fn_ghostty_key_event_get_consumed_mods(event)


def ghostty_key_event_set_composing(event: MutPointer[NoneType, _], composing: Bool):
    """Set whether a key event occurred during IME composition.

    Args:
        event: The event to modify.
        composing: True if the event occurred while composing.
    """
    ghostty()._fn_ghostty_key_event_set_composing(event, UInt8(1) if composing else UInt8(0))


def ghostty_key_event_get_composing(event: ImmPointer[NoneType, _]) -> Bool:
    """Get whether a key event occurred during IME composition.

    Args:
        event: The event to inspect.

    Returns:
        True if the event occurred while composing.
    """
    return ghostty()._fn_ghostty_key_event_get_composing(event) != 0


def ghostty_key_event_set_utf8(event: MutPointer[NoneType, _], utf8: GhosttyString[_]) -> GhosttyResult:
    """Set the UTF-8 text associated with a key event.

    The caller must keep the referenced bytes alive for as long as the event
    uses them; `libghostty-vt` does not copy them. An empty string clears
    the text.

    Args:
        event: The event to modify.
        utf8: The UTF-8 bytes. They do not need to be null-terminated.

    Returns:
        The result code.
    """
    return ghostty()._fn_ghostty_key_event_set_utf8(event, utf8)


def ghostty_key_event_get_utf8(event: ImmPointer[NoneType, _]) -> GhosttyExternalString:
    """Get the UTF-8 text associated with a key event.

    Args:
        event: The event to inspect.

    Returns:
        The bytes, borrowed from the event: the same ones passed to
        `ghostty_key_event_set_utf8`. Zero-length if no text is set.
    """
    return ghostty()._fn_ghostty_key_event_get_utf8(event)


def ghostty_key_event_set_unshifted_codepoint(event: MutPointer[NoneType, _], codepoint: UInt32):
    """Set the unshifted Unicode codepoint of a key event.

    Args:
        event: The event to modify.
        codepoint: The codepoint the key would produce without modifiers.
    """
    ghostty()._fn_ghostty_key_event_set_unshifted_codepoint(event, codepoint)


def ghostty_key_event_get_unshifted_codepoint(event: ImmPointer[NoneType, _]) -> UInt32:
    """Get the unshifted Unicode codepoint of a key event.

    Args:
        event: The event to inspect.

    Returns:
        The codepoint the key would produce without modifiers.
    """
    return ghostty()._fn_ghostty_key_event_get_unshifted_codepoint(event)


def ghostty_key_encoder_new(allocator: Optional[GhosttyAllocator] = None) raises -> GhosttyKeyEncoder:
    """Create a new key encoder using the given or default allocator.

    Args:
        allocator: The allocator, or None for the library's default.

    Returns:
        The new encoder. The caller owns it and must free it with `ghostty_key_encoder_free`.

    Raises:
        Error: If the encoder could not be created.
    """
    var handle: Optional[GhosttyKeyEncoder] = None
    var code = ghostty()._fn_ghostty_key_encoder_new(allocator, Pointer(to=handle))
    _check(code, "ghostty_key_encoder_new")
    if not handle:
        raise Error("ghostty_key_encoder_new succeeded but returned NULL")
    return handle.value()


def ghostty_key_encoder_free(encoder: MutPointer[NoneType, _]):
    """Free a key encoder.

    Args:
        encoder: The encoder to free.
    """
    ghostty()._fn_ghostty_key_encoder_free(encoder)


def ghostty_key_encoder_set(
    encoder: MutPointer[NoneType, _],
    option: GhosttyKeyEncoderOption,
    value: Optional[ImmPointer[NoneType, _]],
) -> GhosttyResult:
    """Set an encoder option.

    Args:
        encoder: The encoder to modify.
        option: One of the `GHOSTTY_KEY_ENCODER_OPT_*` constants.
        value: Pointer to the option value, whose pointee type depends on
            `option`, or `None` to reset the option to its default.

    Returns:
        The result code. `GHOSTTY_INVALID_VALUE` for `GHOSTTY_KEY_ENCODER_OPT_INVALID`
        or a bad value, `GHOSTTY_UNSUPPORTED` for an option newer than the library.
    """
    return ghostty()._fn_ghostty_key_encoder_set(encoder, option, value)


def ghostty_key_encoder_encode(
    encoder: ImmPointer[NoneType, _],
    event: ImmPointer[NoneType, _],
    out_buf: MutPointer[UInt8, _],
    out_buf_size: c_size_t,
    out_len: MutPointer[c_size_t, _],
) -> GhosttyResult:
    """Encode a key event into a terminal escape sequence.

    Args:
        encoder: The encoder to use.
        event: The event to encode.
        out_buf: The destination buffer.
        out_buf_size: The capacity of `out_buf`.
        out_len: Receives the number of bytes written, or the required size if the buffer is too small.

    Returns:
        The result code. `GHOSTTY_OUT_OF_SPACE` means `out_buf` was too small.
    """
    return ghostty()._fn_ghostty_key_encoder_encode(encoder, event, out_buf, out_buf_size, out_len)


def ghostty_key_encoder_set_from_terminal(
    encoder: MutPointer[NoneType, _],
    terminal: ImmPointer[NoneType, _],
) -> GhosttyResult:
    """Set a key encoder's options from a terminal's current modes and Kitty keyboard flags.

    Args:
        encoder: The encoder.
        terminal: The terminal.

    Returns:
        The result code.
    """
    return ghostty()._fn_ghostty_key_encoder_set_from_terminal(encoder, terminal)
