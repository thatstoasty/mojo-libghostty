"""C types and constants for the `libghostty-vt` terminal and formatter APIs.

The enum constants are generated from `ghostty/vt/terminal.h`,
`ghostty/vt/formatter.h` and `ghostty/vt/types.h` (libghostty-vt 1.1.0), with
each docstring taken from the first sentence of the header's comment. Options
and data keys note the C type their value pointer must point to.
"""

from std.ffi import c_int, c_size_t

from libghostty_mojo.c.types import MutExternalPointer

comptime GhosttyTerminal = MutExternalPointer[NoneType]
"""Opaque handle for a terminal instance."""
comptime GhosttyFormatter = MutExternalPointer[NoneType]
"""Opaque handle for a formatter."""

comptime GhosttyTerminalOption = c_int
"""Type alias for the terminal option enumeration."""
comptime GhosttyTerminalData = c_int
"""Type alias for the terminal data key enumeration."""
comptime GhosttyTerminalScreen = c_int
"""Type alias for the active screen enumeration."""
comptime GhosttyTerminalScrollViewportTag = c_int
"""Type alias for the viewport scroll behavior enumeration."""
comptime GhosttyTerminalCompressionMode = c_int
"""Type alias for the scrollback compression mode enumeration."""
comptime GhosttyTerminalCompressionResult = c_int
"""Type alias for the scrollback compression result enumeration."""
comptime GhosttyFormatterOption = c_int
"""Type alias for the formatter option enumeration."""
comptime GhosttyFormatterFormat = c_int
"""Type alias for the formatter output format enumeration."""
comptime GhosttyFormatterExtras = UInt32
"""Bitmask of `GHOSTTY_FORMATTER_EXTRA_*` values: terminal state to add to VT output."""


@fieldwise_init
struct GhosttyTerminalScrollbar(TrivialRegisterPassable, Writable):
    """Scrollbar state for the terminal viewport. Mirrors the C `GhosttyTerminalScrollbar`.

    All three values are in rows, in the same row space as
    `GHOSTTY_TERMINAL_SCROLL_VIEWPORT_ROW`.
    """

    var total: UInt64
    """Total number of rows: scrollback plus the active area."""
    var offset: UInt64
    """Row offset of the top of the viewport from the top of the scrollable area."""
    var len: UInt64
    """Number of rows the viewport shows."""


@fieldwise_init
struct GhosttyTerminalScrollViewport(TrivialRegisterPassable):
    """How to scroll the viewport. Mirrors the C `GhosttyTerminalScrollViewport` tagged union.

    The C struct is 24 bytes: a 4-byte tag, 4 bytes of padding, then a 16-byte
    union whose first 8 bytes hold `delta`, `row` or `delta_prompt`.
    """

    var tag: GhosttyTerminalScrollViewportTag
    """One of the `GHOSTTY_TERMINAL_SCROLL_VIEWPORT_*` constants."""
    var _tag_padding: c_int
    """Explicit padding so `value` lands at offset 8, matching the C layout."""
    var value: Int64
    """The `delta`, `row` or `delta_prompt` field, depending on `tag`."""
    var _value_padding: UInt64
    """The rest of the 16-byte value union."""

    @staticmethod
    def of(tag: GhosttyTerminalScrollViewportTag, value: Int64 = 0) -> Self:
        """Build a scroll behavior.

        Args:
            tag: One of the `GHOSTTY_TERMINAL_SCROLL_VIEWPORT_*` constants.
            value: The delta, row or prompt count. Ignored for top and bottom.

        Returns:
            The behavior, ready to pass to `ghostty_terminal_scroll_viewport`.
        """
        return Self(tag, 0, value, 0)


@fieldwise_init
struct GhosttyTerminalModeConfig(TrivialRegisterPassable):
    """A terminal mode and its value. Mirrors the C `GhosttyTerminalModeConfig` (4 bytes)."""

    var mode: UInt16
    """The packed mode, as built by `ghostty_mode_new`."""
    var value: UInt8
    """The mode's value as a C `bool`: 1 for set, 0 for reset."""


# GhosttyTerminalOption.
comptime GHOSTTY_TERMINAL_OPT_INVALID = 0
"""Not a real option. ghostty_terminal_set() returns GHOSTTY_INVALID_VALUE for it."""
comptime GHOSTTY_TERMINAL_OPT_USERDATA = 1
"""Opaque userdata pointer passed to all callbacks. Input type: `void*`."""
comptime GHOSTTY_TERMINAL_OPT_WRITE_PTY = 2
"""Callback invoked when the terminal needs to write data back to the pty (e.g. in response to a DECRQM query, device status report, or VT-driven mode 2048 enable). Input type: `GhosttyTerminalWritePtyFn`."""
comptime GHOSTTY_TERMINAL_OPT_BELL = 3
"""Callback invoked when the terminal receives a BEL character (0x07). Input type: `GhosttyTerminalBellFn`."""
comptime GHOSTTY_TERMINAL_OPT_ENQUIRY = 4
"""Callback invoked when the terminal receives an ENQ character (0x05). Input type: `GhosttyTerminalEnquiryFn`."""
comptime GHOSTTY_TERMINAL_OPT_XTVERSION = 5
"""Callback invoked when the terminal receives an XTVERSION query (CSI > q). Input type: `GhosttyTerminalXtversionFn`."""
comptime GHOSTTY_TERMINAL_OPT_TITLE_CHANGED = 6
"""Callback invoked when the terminal title changes via escape sequences (e.g. OSC 0 or OSC 2). Input type: `GhosttyTerminalTitleChangedFn`."""
comptime GHOSTTY_TERMINAL_OPT_SIZE = 7
"""Callback invoked in response to XTWINOPS size queries (CSI 14/16/18/19 t). Input type: `GhosttyTerminalSizeFn`."""
comptime GHOSTTY_TERMINAL_OPT_COLOR_SCHEME = 8
"""Callback invoked in response to a color scheme device status report query (CSI ? 996 n). Input type: `GhosttyTerminalColorSchemeFn`."""
comptime GHOSTTY_TERMINAL_OPT_DEVICE_ATTRIBUTES = 9
"""Callback invoked in response to a device attributes query (CSI c, CSI > c, or CSI = c). Input type: `GhosttyTerminalDeviceAttributesFn`."""
comptime GHOSTTY_TERMINAL_OPT_TITLE = 10
"""Set the terminal title manually. Input type: `GhosttyString*`."""
comptime GHOSTTY_TERMINAL_OPT_PWD = 11
"""Set the terminal working directory manually. Input type: `GhosttyString*`."""
comptime GHOSTTY_TERMINAL_OPT_COLOR_FOREGROUND = 12
"""Set the default foreground color. Input type: `GhosttyColorRgb*`."""
comptime GHOSTTY_TERMINAL_OPT_COLOR_BACKGROUND = 13
"""Set the default background color. Input type: `GhosttyColorRgb*`."""
comptime GHOSTTY_TERMINAL_OPT_COLOR_CURSOR = 14
"""Set the default cursor color. Input type: `GhosttyColorRgb*`."""
comptime GHOSTTY_TERMINAL_OPT_COLOR_PALETTE = 15
"""Set the default 256-color palette."""
comptime GHOSTTY_TERMINAL_OPT_KITTY_IMAGE_STORAGE_LIMIT = 16
"""Set the Kitty image storage limit in bytes. Input type: `uint64_t*`."""
comptime GHOSTTY_TERMINAL_OPT_KITTY_IMAGE_MEDIUM_FILE = 17
"""Enable or disable Kitty image loading via the file medium. Input type: `bool*`."""
comptime GHOSTTY_TERMINAL_OPT_KITTY_IMAGE_MEDIUM_TEMP_FILE = 18
"""Enable Kitty image loading via the temporary file medium, restricted to the provided directory. Input type: `GhosttyString*`."""
comptime GHOSTTY_TERMINAL_OPT_KITTY_IMAGE_MEDIUM_SHARED_MEM = 19
"""Enable or disable Kitty image loading via the shared memory medium. Input type: `bool*`."""
comptime GHOSTTY_TERMINAL_OPT_APC_MAX_BYTES = 20
"""Set the maximum bytes the APC handler will buffer for all protocols. Input type: `size_t*`."""
comptime GHOSTTY_TERMINAL_OPT_APC_MAX_BYTES_KITTY = 21
"""Set the maximum bytes the APC handler will buffer for Kitty graphics protocol data. Input type: `size_t*`."""
comptime GHOSTTY_TERMINAL_OPT_SELECTION = 22
"""Set the active screen selection. Input type: `GhosttySelection*`."""
comptime GHOSTTY_TERMINAL_OPT_DEFAULT_CURSOR_STYLE = 23
"""Set the default cursor style used by DECSCUSR reset (CSI 0 q). Input type: `GhosttyCursorStyle*`."""
comptime GHOSTTY_TERMINAL_OPT_DEFAULT_CURSOR_BLINK = 24
"""Set whether the default cursor should blink when reset by DECSCUSR (CSI 0 q). Input type: `bool*`."""
comptime GHOSTTY_TERMINAL_OPT_GLYPH_PROTOCOL = 25
"""Enable or disable Glyph Protocol APC handling. Input type: `bool*`."""
comptime GHOSTTY_TERMINAL_OPT_PWD_CHANGED = 26
"""Callback invoked when the terminal pwd changes via escape sequences (OSC 7, OSC 9, or OSC 1337 CurrentDir). Input type: `GhosttyTerminalPwdChangedFn`."""
comptime GHOSTTY_TERMINAL_OPT_CLIPBOARD_WRITE = 27
"""Callback invoked when the running program performs a clipboard write. Input type: `GhosttyTerminalClipboardWriteFn`."""
comptime GHOSTTY_TERMINAL_OPT_SCROLLBACK_MAX_BYTES = 28
"""Set the maximum scrollback allocation in bytes. Input type: `size_t*`."""
comptime GHOSTTY_TERMINAL_OPT_SCROLLBACK_MAX_LINES = 29
"""Set the maximum number of physical lines retained in scrollback. Input type: `size_t*`."""
comptime GHOSTTY_TERMINAL_OPT_DESKTOP_NOTIFICATION = 30
"""Callback invoked when the running program requests a desktop notification via OSC 9 or OSC 777. Input type: `GhosttyTerminalDesktopNotificationFn`."""
comptime GHOSTTY_TERMINAL_OPT_PROGRESS_REPORT = 31
"""Callback invoked when the running program reports progress via OSC 9;4. Input type: `GhosttyTerminalProgressReportFn`."""
comptime GHOSTTY_TERMINAL_OPT_CONTINUATION_MAX_BYTES = 32
"""Set the maximum number of replay-safe VT continuation bytes retained. Input type: `size_t*`."""
comptime GHOSTTY_TERMINAL_OPT_TITLE_REPORT = 33
"""Enable window title reports in response to CSI 21 t. Input type: `bool*`."""
comptime GHOSTTY_TERMINAL_OPT_MODE_DEFAULT = 34
"""Set the reset default for a terminal mode. Input type: `GhosttyTerminalModeConfig*`."""
comptime GHOSTTY_TERMINAL_OPT_MODE = 35
"""Set the current value of a terminal mode. Input type: `GhosttyTerminalModeConfig*`."""
comptime GHOSTTY_TERMINAL_OPT_UNKNOWN_SEQUENCE = 36
"""Callback for escape sequences that libghostty-vt does not implement. Input type: `GhosttyTerminalUnknownSequenceFn`."""
comptime GHOSTTY_TERMINAL_OPT_UNKNOWN_MAX_BYTES = 37
"""The most bytes of each unsupported sequence to keep and pass to the GHOSTTY_TERMINAL_OPT_UNKNOWN_SEQUENCE callback. Input type: `size_t*`."""
comptime GHOSTTY_TERMINAL_OPT_TERMINFO_NAME = 38
"""Set the name of the terminfo entry this terminal runs as, reported in response to an XTGETTCAP query for "TN" (e.g. "xterm-256color"). Input type: `GhosttyString*`."""
comptime GHOSTTY_TERMINAL_OPT_CLIPBOARD_READ = 39
"""Callback invoked when the running program requests clipboard contents via OSC 52 with a "?" payload or a Kitty clipboard (OSC 5522) read. Input type: `GhosttyTerminalClipboardReadFn`."""
comptime GHOSTTY_TERMINAL_OPT_CLIPBOARD_WRITE_MAX_BYTES = 40
"""Set the maximum total decoded bytes a single Kitty clipboard protocol (OSC 5522) write transaction may accumulate. Input type: `size_t*`."""
comptime GHOSTTY_TERMINAL_OPT_RESIZE_PULL_SCROLLBACK = 41
"""Set whether a resize may pull rows out of scrollback back into the active area. Input type: `bool*`."""
comptime GHOSTTY_TERMINAL_OPT_RENDER_HOLD = 42
"""Callback invoked when the running program asks the terminal to stop updating the screen and when it allows updates again. Input type: `GhosttyTerminalRenderHoldFn`."""
comptime GHOSTTY_TERMINAL_OPT_SEMANTIC_PROMPT = 43
"""Callback invoked when the shell reports a step of a command: a prompt starts, input starts, output starts, or the command ends. Input type: `GhosttyTerminalSemanticPromptFn`."""
comptime GHOSTTY_TERMINAL_OPT_RESET = 44
"""Callback invoked after the running program performs a full reset (RIS, ESC c). Input type: `GhosttyTerminalResetFn`."""
comptime GHOSTTY_TERMINAL_OPT_XT_CHECKSUM_REPORT = 45
"""Enable checksum reports in response to DECRQCRA (CSI Pi ; Pg ; Pt ; Pl ; Pb ; Pr * y). Input type: `bool*`."""
comptime GHOSTTY_TERMINAL_OPT_XT_CHECKSUM_EXTENSION = 46
"""Set how the DECRQCRA checksum is calculated after a reset (RIS or DECSTR). Input type: `uint8_t*`."""
comptime GHOSTTY_TERMINAL_OPT_PROGRAM_STATUS = 47
"""Callback invoked when the running program sends a program status report via OSC 7501. Input type: `GhosttyTerminalProgramStatusFn`."""
comptime GHOSTTY_TERMINAL_OPT_RESIZE_WINDOW = 48
"""Callback invoked when the running program asks to resize the window, such as with CSI 8 ; rows ; columns t. Input type: `GhosttyTerminalResizeWindowFn`."""

# GhosttyTerminalData.
comptime GHOSTTY_TERMINAL_DATA_INVALID = 0
"""Invalid data type."""
comptime GHOSTTY_TERMINAL_DATA_COLS = 1
"""Terminal width in cells. Output type: `uint16_t *`."""
comptime GHOSTTY_TERMINAL_DATA_ROWS = 2
"""Terminal height in cells. Output type: `uint16_t *`."""
comptime GHOSTTY_TERMINAL_DATA_CURSOR_X = 3
"""Cursor column position (0-indexed). Output type: `uint16_t *`."""
comptime GHOSTTY_TERMINAL_DATA_CURSOR_Y = 4
"""Cursor row position within the active area (0-indexed). Output type: `uint16_t *`."""
comptime GHOSTTY_TERMINAL_DATA_CURSOR_PENDING_WRAP = 5
"""Whether the cursor has a pending wrap (next print will soft-wrap). Output type: `bool *`."""
comptime GHOSTTY_TERMINAL_DATA_ACTIVE_SCREEN = 6
"""The currently active screen. Output type: `GhosttyTerminalScreen *`."""
comptime GHOSTTY_TERMINAL_DATA_CURSOR_VISIBLE = 7
"""Whether the cursor is visible (DEC mode 25). Output type: `bool *`."""
comptime GHOSTTY_TERMINAL_DATA_KITTY_KEYBOARD_FLAGS = 8
"""Current Kitty keyboard protocol flags."""
comptime GHOSTTY_TERMINAL_DATA_SCROLLBAR = 9
"""Scrollbar state for the terminal viewport. Output type: `GhosttyTerminalScrollbar *`."""
comptime GHOSTTY_TERMINAL_DATA_CURSOR_SGR_STYLE = 10
"""The current SGR style of the cursor. Output type: `GhosttyStyle *`."""
comptime GHOSTTY_TERMINAL_DATA_MOUSE_TRACKING = 11
"""Whether any mouse tracking mode is active. Output type: `bool *`."""
comptime GHOSTTY_TERMINAL_DATA_TITLE = 12
"""The terminal title as set by escape sequences (e.g. OSC 0/2). Output type: `GhosttyString *`."""
comptime GHOSTTY_TERMINAL_DATA_PWD = 13
"""The terminal's current working directory as set by escape sequences (e.g. OSC 7). Output type: `GhosttyString *`."""
comptime GHOSTTY_TERMINAL_DATA_TOTAL_ROWS = 14
"""The total number of rows in the active screen including scrollback. Output type: `size_t *`."""
comptime GHOSTTY_TERMINAL_DATA_SCROLLBACK_ROWS = 15
"""The number of scrollback rows (total rows minus viewport rows). Output type: `size_t *`."""
comptime GHOSTTY_TERMINAL_DATA_WIDTH_PX = 16
"""The total width of the terminal in pixels. Output type: `uint32_t *`."""
comptime GHOSTTY_TERMINAL_DATA_HEIGHT_PX = 17
"""The total height of the terminal in pixels. Output type: `uint32_t *`."""
comptime GHOSTTY_TERMINAL_DATA_COLOR_FOREGROUND = 18
"""The effective foreground color (override or default). Output type: `GhosttyColorRgb *`."""
comptime GHOSTTY_TERMINAL_DATA_COLOR_BACKGROUND = 19
"""The effective background color (override or default). Output type: `GhosttyColorRgb *`."""
comptime GHOSTTY_TERMINAL_DATA_COLOR_CURSOR = 20
"""The effective cursor color (override or default). Output type: `GhosttyColorRgb *`."""
comptime GHOSTTY_TERMINAL_DATA_COLOR_PALETTE = 21
"""The current 256-color palette."""
comptime GHOSTTY_TERMINAL_DATA_COLOR_FOREGROUND_DEFAULT = 22
"""The default foreground color (ignoring any OSC override). Output type: `GhosttyColorRgb *`."""
comptime GHOSTTY_TERMINAL_DATA_COLOR_BACKGROUND_DEFAULT = 23
"""The default background color (ignoring any OSC override). Output type: `GhosttyColorRgb *`."""
comptime GHOSTTY_TERMINAL_DATA_COLOR_CURSOR_DEFAULT = 24
"""The default cursor color (ignoring any OSC override). Output type: `GhosttyColorRgb *`."""
comptime GHOSTTY_TERMINAL_DATA_COLOR_PALETTE_DEFAULT = 25
"""The default 256-color palette (ignoring any OSC overrides)."""
comptime GHOSTTY_TERMINAL_DATA_KITTY_IMAGE_STORAGE_LIMIT = 26
"""The Kitty image storage limit in bytes for the active screen. Output type: `uint64_t *`."""
comptime GHOSTTY_TERMINAL_DATA_KITTY_IMAGE_MEDIUM_FILE = 27
"""Whether the file medium is enabled for Kitty image loading on the active screen. ghostty_terminal_get() returns GHOSTTY_UNSUPPORTED for this data when Kitty graphics are disabled at build time. Output type: `bool *`."""
comptime GHOSTTY_TERMINAL_DATA_KITTY_IMAGE_MEDIUM_TEMP_FILE = 28
"""The directory allowed for Kitty image loading via the temporary file medium on the active screen. Output type: `GhosttyString *`."""
comptime GHOSTTY_TERMINAL_DATA_KITTY_IMAGE_MEDIUM_SHARED_MEM = 29
"""Whether the shared memory medium is enabled for Kitty image loading on the active screen. ghostty_terminal_get() returns GHOSTTY_UNSUPPORTED for this data when Kitty graphics are disabled at build time. Output type: `bool *`."""
comptime GHOSTTY_TERMINAL_DATA_KITTY_GRAPHICS = 30
"""The Kitty graphics image storage for the active screen. Output type: `GhosttyKittyGraphics *`."""
comptime GHOSTTY_TERMINAL_DATA_SELECTION = 31
"""The active screen's current selection. Output type: `GhosttySelection *`."""
comptime GHOSTTY_TERMINAL_DATA_VIEWPORT_ACTIVE = 32
"""Whether the viewport is currently pinned to the active area. Output type: `bool *`."""
comptime GHOSTTY_TERMINAL_DATA_VT_PROCESSING_ERROR = 33
"""Whether VT processing encountered a non-gracefully handled error that may have prevented a terminal-owned semantic update. Output type: `bool *`."""
comptime GHOSTTY_TERMINAL_DATA_SCROLLBACK_MAX_BYTES = 34
"""The configured maximum scrollback allocation in bytes. Output type: `size_t *`."""
comptime GHOSTTY_TERMINAL_DATA_SCROLLBACK_MAX_LINES = 35
"""The configured maximum number of physical scrollback lines. Output type: `size_t *`."""
comptime GHOSTTY_TERMINAL_DATA_CONTINUATION_MAX_BYTES = 36
"""The configured maximum retained VT continuation size in bytes. Output type: `size_t *`."""
comptime GHOSTTY_TERMINAL_DATA_MODE = 37
"""Get the current value of a terminal mode. Input/output type: `GhosttyTerminalModeConfig *`."""
comptime GHOSTTY_TERMINAL_DATA_VT_GROUND = 38
"""Whether VT processing is at ground. Output type: `bool *`."""
comptime GHOSTTY_TERMINAL_DATA_CURSOR_AT_PROMPT = 39
"""Whether the cursor is currently at a semantic shell prompt or input area. Output type: `bool *`."""
comptime GHOSTTY_TERMINAL_DATA_CLIPBOARD_WRITE_MAX_BYTES = 40
"""The configured maximum decoded bytes per Kitty clipboard protocol (OSC 5522) write transaction. Output type: `size_t *`."""
comptime GHOSTTY_TERMINAL_DATA_MOUSE_SHAPE = 41
"""The mouse pointer shape requested by the application through OSC 22. Output type: `GhosttyMouseShape *`."""
comptime GHOSTTY_TERMINAL_DATA_MEMORY_USAGE = 42
"""How much memory the terminal holds. Output type: `GhosttyTerminalMemoryUsage *`."""
comptime GHOSTTY_TERMINAL_DATA_MOUSE_SHIFT_CAPTURE = 43
"""Whether the program wants mouse events with shift held, as set by XTSHIFTESCAPE (CSI > Ps s). Output type: `bool *`."""
comptime GHOSTTY_TERMINAL_DATA_MODIFY_OTHER_KEYS_STATE_2 = 44
"""Whether the program has turned on xterm's modifyOtherKeys state 2. Output type: `bool *`."""

# GhosttyTerminalScreen.
comptime GHOSTTY_TERMINAL_SCREEN_PRIMARY = 0
"""The primary (normal) screen."""
comptime GHOSTTY_TERMINAL_SCREEN_ALTERNATE = 1
"""The alternate screen."""

# GhosttyTerminalScrollViewportTag.
comptime GHOSTTY_TERMINAL_SCROLL_VIEWPORT_TOP = 0
"""Scroll to the top of the scrollback."""
comptime GHOSTTY_TERMINAL_SCROLL_VIEWPORT_BOTTOM = 1
"""Scroll to the bottom (active area)."""
comptime GHOSTTY_TERMINAL_SCROLL_VIEWPORT_DELTA = 2
"""Scroll by a delta amount (up is negative)."""
comptime GHOSTTY_TERMINAL_SCROLL_VIEWPORT_ROW = 3
"""Scroll to an absolute row offset from the top of the scrollable area."""
comptime GHOSTTY_TERMINAL_SCROLL_VIEWPORT_DELTA_PROMPT = 4
"""Scroll by a number of prompts relative to the viewport top."""

# GhosttyTerminalCompressionMode.
comptime GHOSTTY_TERMINAL_COMPRESSION_MODE_INCREMENTAL = 0
"""Perform one bounded compression step suitable for idle scheduling."""
comptime GHOSTTY_TERMINAL_COMPRESSION_MODE_FULL = 1
"""Synchronously inspect every currently eligible page."""

# GhosttyTerminalCompressionResult.
comptime GHOSTTY_TERMINAL_COMPRESSION_RESULT_UNSUPPORTED = 0
"""Retained-mapping reclamation is unavailable on this target."""
comptime GHOSTTY_TERMINAL_COMPRESSION_RESULT_PENDING = 1
"""More incremental compression work remains."""
comptime GHOSTTY_TERMINAL_COMPRESSION_RESULT_COMPLETE = 2
"""The pass has no continuation to schedule."""

# GhosttyFormatterOption.
comptime GHOSTTY_FORMATTER_OPT_INVALID = 0
"""Not an option."""
comptime GHOSTTY_FORMATTER_OPT_EMIT = 1
"""The output format: plain text, VT sequences, or HTML."""
comptime GHOSTTY_FORMATTER_OPT_UNWRAP = 2
"""Join lines that wrapped because they were too long for the screen."""
comptime GHOSTTY_FORMATTER_OPT_TRIM = 3
"""Remove spaces from the end of each line that has other text."""
comptime GHOSTTY_FORMATTER_OPT_SELECTION = 4
"""Format only the content inside a selection."""
comptime GHOSTTY_FORMATTER_OPT_EXTRAS = 5
"""Terminal state to add to VT output."""

# GhosttyFormatterFormat.
comptime GHOSTTY_FORMATTER_FORMAT_PLAIN = 0
"""Plain text (no escape sequences)."""
comptime GHOSTTY_FORMATTER_FORMAT_VT = 1
"""VT sequences preserving colors, styles, URLs, etc."""
comptime GHOSTTY_FORMATTER_FORMAT_HTML = 2
"""HTML with inline styles."""

# Formatter extras (GhosttyFormatterExtras bits).
comptime GHOSTTY_FORMATTER_EXTRA_PALETTE: GhosttyFormatterExtras = 1 << 0
"""Restore the color palette with OSC 4."""
comptime GHOSTTY_FORMATTER_EXTRA_MODES: GhosttyFormatterExtras = 1 << 1
"""Restore terminal modes that differ from their defaults with CSI h and l."""
comptime GHOSTTY_FORMATTER_EXTRA_SCROLLING_REGION: GhosttyFormatterExtras = 1 << 2
"""Restore the scrolling region with DECSTBM and DECSLRM."""
comptime GHOSTTY_FORMATTER_EXTRA_TABSTOPS: GhosttyFormatterExtras = 1 << 3
"""Restore tab stops by clearing them all and setting each one again."""
comptime GHOSTTY_FORMATTER_EXTRA_PWD: GhosttyFormatterExtras = 1 << 4
"""Restore the working directory with OSC 7."""
comptime GHOSTTY_FORMATTER_EXTRA_KEYBOARD: GhosttyFormatterExtras = 1 << 5
"""Restore keyboard modes such as modifyOtherKeys."""
comptime GHOSTTY_FORMATTER_EXTRA_CURSOR: GhosttyFormatterExtras = 1 << 6
"""Restore the cursor position with CUP."""
comptime GHOSTTY_FORMATTER_EXTRA_STYLE: GhosttyFormatterExtras = 1 << 7
"""Restore the style the cursor writes new text with, using SGR."""
comptime GHOSTTY_FORMATTER_EXTRA_HYPERLINK: GhosttyFormatterExtras = 1 << 8
"""Restore the hyperlink the cursor writes new text with, using OSC 8."""
comptime GHOSTTY_FORMATTER_EXTRA_PROTECTION: GhosttyFormatterExtras = 1 << 9
"""Restore character protection with DECSCA."""
comptime GHOSTTY_FORMATTER_EXTRA_KITTY_KEYBOARD: GhosttyFormatterExtras = 1 << 10
"""Restore the Kitty keyboard protocol flags."""
comptime GHOSTTY_FORMATTER_EXTRA_CHARSETS: GhosttyFormatterExtras = 1 << 11
"""Restore the character sets, such as the line drawing set."""
comptime GHOSTTY_FORMATTER_EXTRAS_NONE: GhosttyFormatterExtras = 0
"""No extras. VT output has only the text and its styles."""
comptime GHOSTTY_FORMATTER_EXTRAS_ALL: GhosttyFormatterExtras = 0xFFF
"""Every extra."""
comptime GHOSTTY_FORMATTER_EXTRAS_DEFAULT: GhosttyFormatterExtras = (
    GHOSTTY_FORMATTER_EXTRA_PALETTE | GHOSTTY_FORMATTER_EXTRA_STYLE | GHOSTTY_FORMATTER_EXTRA_HYPERLINK
)
"""The extras a new formatter starts with: the palette, the cursor style and the cursor hyperlink."""


# --- Writing until a boundary ---

comptime GhosttyTerminalBoundary = UInt32
"""Bit flags for `ghostty_terminal_vt_write_until`: where in the VT stream to stop."""
comptime GhosttyTerminalStringKind = c_int
"""Type alias for the control string kind enumeration."""
comptime GhosttyTerminalStringIntroducer = c_int
"""Type alias for the control string introducer enumeration."""
comptime GhosttyTerminalStringEnd = c_int
"""Type alias for the control string end enumeration."""

# GhosttyTerminalBoundary.
comptime GHOSTTY_TERMINAL_BOUNDARY_GROUND = UInt32(1) << 0
"""The stream is not inside any escape sequence or partial UTF-8 character."""
comptime GHOSTTY_TERMINAL_BOUNDARY_APC_START = UInt32(1) << 1
"""The byte that started an APC string: `_` after ESC, or 0x9F."""
comptime GHOSTTY_TERMINAL_BOUNDARY_APC_END = UInt32(1) << 2
"""The byte that ended an APC, SOS or PM string."""
comptime GHOSTTY_TERMINAL_BOUNDARY_DCS_START = UInt32(1) << 3
"""The byte that started a DCS string: `P` after ESC, or 0x90."""
comptime GHOSTTY_TERMINAL_BOUNDARY_DCS_END = UInt32(1) << 4
"""The byte that ended a DCS string, whether it was still in its header or already in its payload."""
comptime GHOSTTY_TERMINAL_BOUNDARY_OSC_START = UInt32(1) << 5
"""The byte that started an OSC string: `]` after ESC, or 0x9D."""
comptime GHOSTTY_TERMINAL_BOUNDARY_OSC_END = UInt32(1) << 6
"""The byte that ended an OSC string."""

# GhosttyTerminalStringKind.
comptime GHOSTTY_TERMINAL_STRING_KIND_APC = 0
"""An APC, SOS or PM string."""
comptime GHOSTTY_TERMINAL_STRING_KIND_DCS = 1
"""A DCS string, started by `P` (0x50) after ESC or by 0x90."""
comptime GHOSTTY_TERMINAL_STRING_KIND_OSC = 2
"""An OSC string, started by `]` (0x5D) after ESC or by 0x9D."""

# GhosttyTerminalStringIntroducer.
comptime GHOSTTY_TERMINAL_STRING_INTRODUCER_ESC = 0
"""ESC followed by `_`, `X`, `^`, `P` or `]`."""
comptime GHOSTTY_TERMINAL_STRING_INTRODUCER_C1 = 1
"""A single 8-bit byte: 0x9F (APC), 0x98 (SOS), 0x9E (PM), 0x90 (DCS) or 0x9D (OSC)."""

# GhosttyTerminalStringEnd.
comptime GHOSTTY_TERMINAL_STRING_END_ST_ESC = 0
"""ESC, the first byte of the string terminator `ESC \\`."""
comptime GHOSTTY_TERMINAL_STRING_END_ST_C1 = 1
"""0x9C, the 8-bit string terminator."""
comptime GHOSTTY_TERMINAL_STRING_END_CANCELLED = 2
"""CAN (0x18) or SUB (0x1A) cancelled the string."""
comptime GHOSTTY_TERMINAL_STRING_END_ABORTED = 3
"""Another 8-bit control byte cut the string short."""
comptime GHOSTTY_TERMINAL_STRING_END_BEL = 4
"""BEL (0x07) terminated the string."""


@fieldwise_init
struct GhosttyTerminalWriteStop(TrivialRegisterPassable):
    """Where `ghostty_terminal_vt_write_until` stopped, and why. Mirrors the 40-byte sized C struct.

    Fields that do not apply to a stop are zero; check `reached` first.
    """

    var size: c_size_t
    """Size of this struct in bytes (40)."""
    var consumed: c_size_t
    """Input bytes consumed, including the byte that reached the boundary."""
    var reached: UInt32
    """The `GHOSTTY_TERMINAL_BOUNDARY_*` flags reached; 0 if none."""
    var kind: GhosttyTerminalStringKind
    """The string's kind, when `reached` has a START or END flag."""
    var introducer: GhosttyTerminalStringIntroducer
    """How the string started, when `reached` has a START flag."""
    var end: GhosttyTerminalStringEnd
    """How the string ended, when `reached` has an END flag."""
    var byte: UInt8
    """The byte that started or ended the string."""
    var _pad0: UInt8
    """Padding."""
    var _pad1: UInt16
    """Padding."""
    var _pad2: UInt32
    """Padding."""

    @staticmethod
    def empty() -> Self:
        """Create a zeroed stop with its size set.

        Returns:
            The stop.
        """
        return Self(c_size_t(40), 0, 0, 0, 0, 0, 0, 0, 0, 0)

