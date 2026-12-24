"""Terminal mode identifiers (GhosttyMode), generated from `ghostty/vt/modes.h`.

A `GhosttyMode` packs a mode number (bits 0-14) and an ANSI flag (bit 15) into
16 bits. ANSI modes are set with `CSI Pn h`; DEC private modes with `CSI ? Pn h`.
"""

comptime GhosttyMode = UInt16
"""A terminal mode number and its ANSI flag, packed into 16 bits."""


@always_inline
def ghostty_mode_new(value: UInt16, ansi: Bool) -> GhosttyMode:
    """Pack a mode number and ANSI flag. Mirrors the inline C helper of the same name.

    Args:
        value: The numeric mode value (0-32767).
        ansi: True for an ANSI mode, False for a DEC private mode.

    Returns:
        The packed mode.
    """
    return (value & 0x7FFF) | (UInt16(1) << 15 if ansi else UInt16(0))


@always_inline
def ghostty_mode_value(mode: GhosttyMode) -> UInt16:
    """Extract the numeric mode value.

    Args:
        mode: The packed mode.

    Returns:
        The mode value (0-32767).
    """
    return mode & 0x7FFF


@always_inline
def ghostty_mode_ansi(mode: GhosttyMode) -> Bool:
    """Check whether a mode is an ANSI mode rather than a DEC private mode.

    Args:
        mode: The packed mode.

    Returns:
        True for an ANSI mode.
    """
    return (mode >> 15) != 0


comptime GHOSTTY_MODE_DISABLE_KEYBOARD: GhosttyMode = 32770
"""Keyboard action (disable keyboard) (ANSI mode 2)."""
comptime GHOSTTY_MODE_INSERT: GhosttyMode = 32772
"""Insert mode (ANSI mode 4)."""
comptime GHOSTTY_MODE_SEND_RECEIVE_MODE: GhosttyMode = 32780
"""Send/receive mode (ANSI mode 12)."""
comptime GHOSTTY_MODE_LINEFEED: GhosttyMode = 32788
"""Linefeed/new line mode (ANSI mode 20)."""
comptime GHOSTTY_MODE_CURSOR_KEYS: GhosttyMode = 1
"""Cursor keys (DEC private mode 1)."""
comptime GHOSTTY_MODE_132_COLUMN: GhosttyMode = 3
"""132/80 column mode (DEC private mode 3)."""
comptime GHOSTTY_MODE_SLOW_SCROLL: GhosttyMode = 4
"""Slow scroll (DEC private mode 4)."""
comptime GHOSTTY_MODE_REVERSE_COLORS: GhosttyMode = 5
"""Reverse video (DEC private mode 5)."""
comptime GHOSTTY_MODE_ORIGIN: GhosttyMode = 6
"""Origin mode (DEC private mode 6)."""
comptime GHOSTTY_MODE_WRAPAROUND: GhosttyMode = 7
"""Auto-wrap mode (DEC private mode 7)."""
comptime GHOSTTY_MODE_AUTOREPEAT: GhosttyMode = 8
"""Auto-repeat keys (DEC private mode 8)."""
comptime GHOSTTY_MODE_MOUSE_EVENT_X10: GhosttyMode = 9
"""X10 mouse reporting (DEC private mode 9)."""
comptime GHOSTTY_MODE_CURSOR_BLINKING: GhosttyMode = 12
"""Cursor blink (DEC private mode 12)."""
comptime GHOSTTY_MODE_CURSOR_VISIBLE: GhosttyMode = 25
"""Cursor visible (DECTCEM) (DEC private mode 25)."""
comptime GHOSTTY_MODE_ENABLE_MODE_3: GhosttyMode = 40
"""Allow 132 column mode (DEC private mode 40)."""
comptime GHOSTTY_MODE_REVERSE_WRAP: GhosttyMode = 45
"""Reverse wrap (DEC private mode 45)."""
comptime GHOSTTY_MODE_ALT_SCREEN_LEGACY: GhosttyMode = 47
"""Alternate screen (legacy) (DEC private mode 47)."""
comptime GHOSTTY_MODE_KEYPAD_KEYS: GhosttyMode = 66
"""Application keypad (DEC private mode 66)."""
comptime GHOSTTY_MODE_BACKARROW_KEY_MODE: GhosttyMode = 67
"""Backarrow key mode (DECBKM) (DEC private mode 67)."""
comptime GHOSTTY_MODE_ENABLE_LEFT_AND_RIGHT_MARGIN: GhosttyMode = 69
"""Left/right margin mode (DEC private mode 69)."""
comptime GHOSTTY_MODE_MOUSE_EVENT_NORMAL: GhosttyMode = 1000
"""Normal mouse tracking (DEC private mode 1000)."""
comptime GHOSTTY_MODE_MOUSE_EVENT_BUTTON: GhosttyMode = 1002
"""Button-event mouse tracking (DEC private mode 1002)."""
comptime GHOSTTY_MODE_MOUSE_EVENT_ANY: GhosttyMode = 1003
"""Any-event mouse tracking (DEC private mode 1003)."""
comptime GHOSTTY_MODE_FOCUS_EVENT: GhosttyMode = 1004
"""Focus in/out events (DEC private mode 1004)."""
comptime GHOSTTY_MODE_MOUSE_FORMAT_UTF8: GhosttyMode = 1005
"""UTF-8 mouse format (DEC private mode 1005)."""
comptime GHOSTTY_MODE_MOUSE_FORMAT_SGR: GhosttyMode = 1006
"""SGR mouse format (DEC private mode 1006)."""
comptime GHOSTTY_MODE_MOUSE_ALTERNATE_SCROLL: GhosttyMode = 1007
"""Alternate scroll mode (DEC private mode 1007)."""
comptime GHOSTTY_MODE_MOUSE_FORMAT_URXVT: GhosttyMode = 1015
"""URxvt mouse format (DEC private mode 1015)."""
comptime GHOSTTY_MODE_MOUSE_FORMAT_SGR_PIXELS: GhosttyMode = 1016
"""SGR-Pixels mouse format (DEC private mode 1016)."""
comptime GHOSTTY_MODE_IGNORE_KEYPAD_WITH_NUMLOCK: GhosttyMode = 1035
"""Ignore keypad with NumLock (DEC private mode 1035)."""
comptime GHOSTTY_MODE_ALT_ESC_PREFIX: GhosttyMode = 1036
"""Alt key sends ESC prefix (DEC private mode 1036)."""
comptime GHOSTTY_MODE_ALT_SENDS_ESCAPE: GhosttyMode = 1039
"""Alt sends escape (DEC private mode 1039)."""
comptime GHOSTTY_MODE_REVERSE_WRAP_EXTENDED: GhosttyMode = 1045
"""Extended reverse wrap (DEC private mode 1045)."""
comptime GHOSTTY_MODE_ALT_SCREEN: GhosttyMode = 1047
"""Alternate screen (DEC private mode 1047)."""
comptime GHOSTTY_MODE_SAVE_CURSOR: GhosttyMode = 1048
"""Save cursor (DECSC) (DEC private mode 1048)."""
comptime GHOSTTY_MODE_ALT_SCREEN_SAVE_CURSOR_CLEAR_ENTER: GhosttyMode = 1049
"""Alt screen + save cursor + clear (DEC private mode 1049)."""
comptime GHOSTTY_MODE_BRACKETED_PASTE: GhosttyMode = 2004
"""Bracketed paste mode (DEC private mode 2004)."""
comptime GHOSTTY_MODE_SYNCHRONIZED_OUTPUT: GhosttyMode = 2026
"""Synchronized output (DEC private mode 2026)."""
comptime GHOSTTY_MODE_GRAPHEME_CLUSTER: GhosttyMode = 2027
"""Grapheme cluster mode (DEC private mode 2027)."""
comptime GHOSTTY_MODE_REPORT_COLOR_SCHEME: GhosttyMode = 2031
"""Report color scheme (DEC private mode 2031)."""
comptime GHOSTTY_MODE_REPORT_VISIBILITY: GhosttyMode = 2033
"""Report terminal visibility (DEC private mode 2033)."""
comptime GHOSTTY_MODE_IN_BAND_SIZE_REPORTS: GhosttyMode = 2048
"""In-band size reports (DEC private mode 2048)."""
comptime GHOSTTY_MODE_KITTY_PASTE_EVENTS: GhosttyMode = 5522
"""Kitty clipboard protocol paste events (DEC private mode 5522)."""
comptime GHOSTTY_MODE_WIN32_INPUT: GhosttyMode = 9001
"""Win32 input mode (DEC private mode 9001)."""
