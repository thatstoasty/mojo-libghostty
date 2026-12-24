"""C types and constants for `libghostty-vt` terminal effects (callbacks) and report encoders.

The enum constants are generated from `ghostty/vt/terminal.h`, `device.h`,
`focus.h`, `paste.h`, `size_report.h` and `modes.h` (libghostty-vt 1.1.0).
Struct layouts follow `src/terminal/c/abi/aarch64-macos.json`.
"""

from std.ffi import UnsafeUnion, c_char, c_int, c_size_t
from ghoul.ghostty.api import ghostty
from ghoul.ghostty.handle import c_bool
from ghoul.ghostty.modes import GhosttyMode
from ghoul.ghostty.terminal import GhosttyTerminal
from ghoul.ghostty.types import (
    GhosttyResult,
    GhosttyExternalString,
    GhosttyString,
    ImmutExternalPointer,
    MutExternalPointer,
)

comptime GhosttyTerminalUnknownSequenceTag = c_int
"""Type alias for the unknown sequence kind enumeration."""
comptime GhosttyClipboardLocation = c_int
"""Type alias for the clipboard location enumeration."""
comptime GhosttyClipboardWriteResult = c_int
"""Type alias for the clipboard write result enumeration."""
comptime GhosttyClipboardReadResult = c_int
"""Type alias for the clipboard read result enumeration."""
comptime GhosttyTerminalProgressState = c_int
"""Type alias for the progress report state enumeration."""
comptime GhosttyProgramStatusState = c_int
"""Type alias for the program status state enumeration."""
comptime GhosttyProgramStatusKind = c_int
"""Type alias for the program status kind enumeration."""
comptime GhosttySemanticPromptKind = c_int
"""Type alias for the semantic prompt event kind enumeration."""
comptime GhosttySemanticPromptPromptKind = c_int
"""Type alias for the semantic prompt prompt kind enumeration."""
comptime GhosttyTerminalResizeWindowTag = c_int
"""Type alias for the resize window request kind enumeration."""
comptime GhosttyColorScheme = c_int
"""Type alias for the color scheme enumeration."""
comptime GhosttyFocusEvent = c_int
"""Type alias for the focus event enumeration."""
comptime GhosttyPasteSource = c_int
"""Type alias for the paste source enumeration."""
comptime GhosttySizeReportStyle = c_int
"""Type alias for the size report style enumeration."""
comptime GhosttyModeReportState = c_int
"""Type alias for the DECRPM mode report state enumeration."""

comptime GhosttyUserdata = MutExternalPointer[NoneType]
"""The `void* userdata` every terminal callback receives."""

comptime GhosttyTerminalWritePtyFn = def(GhosttyTerminal, GhosttyUserdata, ImmutExternalPointer[UInt8], c_size_t) abi(
    "C"
) thin -> NoneType
"""C `GhosttyTerminalWritePtyFn`: bytes the terminal sends back to the pty."""
comptime GhosttyTerminalNotifyFn = def(GhosttyTerminal, GhosttyUserdata) abi("C") thin -> NoneType
"""C `GhosttyTerminalBellFn`, `TitleChangedFn`, `PwdChangedFn` and `ResetFn`."""
comptime GhosttyTerminalStringFn = def(GhosttyTerminal, GhosttyUserdata) abi("C") thin -> GhosttyExternalString
"""C `GhosttyTerminalEnquiryFn` and `GhosttyTerminalXtversionFn`."""
comptime GhosttyTerminalSizeFn = def(GhosttyTerminal, GhosttyUserdata, MutExternalPointer[GhosttySizeReportSize]) abi(
    "C"
) thin -> Bool
"""C `GhosttyTerminalSizeFn`."""
comptime GhosttyTerminalColorSchemeFn = def(
    GhosttyTerminal, GhosttyUserdata, MutExternalPointer[GhosttyColorScheme]
) abi("C") thin -> Bool
"""C `GhosttyTerminalColorSchemeFn`."""
comptime GhosttyTerminalDeviceAttributesFn = def(GhosttyTerminal, GhosttyUserdata, MutExternalPointer[UInt8]) abi(
    "C"
) thin -> Bool
"""C `GhosttyTerminalDeviceAttributesFn`. The struct is written at the `GHOSTTY_DA_OFFSET_*` offsets."""
comptime GhosttyTerminalRenderHoldFn = def(GhosttyTerminal, GhosttyUserdata, Bool) abi("C") thin -> NoneType
"""C `GhosttyTerminalRenderHoldFn`."""
comptime GhosttyTerminalResizeWindowFn = def(
    GhosttyTerminal, GhosttyUserdata, ImmutExternalPointer[GhosttyTerminalResizeWindow]
) abi("C") thin -> NoneType
"""C `GhosttyTerminalResizeWindowFn`."""
comptime GhosttyTerminalDesktopNotificationFn = def(
    GhosttyTerminal, GhosttyUserdata, ImmutExternalPointer[GhosttyTerminalDesktopNotification]
) abi("C") thin -> NoneType
"""C `GhosttyTerminalDesktopNotificationFn`."""
comptime GhosttyTerminalProgressReportFn = def(
    GhosttyTerminal, GhosttyUserdata, ImmutExternalPointer[GhosttyTerminalProgressReport]
) abi("C") thin -> NoneType
"""C `GhosttyTerminalProgressReportFn`."""
comptime GhosttyTerminalProgramStatusFn = def(
    GhosttyTerminal, GhosttyUserdata, ImmutExternalPointer[GhosttyTerminalProgramStatus]
) abi("C") thin -> NoneType
"""C `GhosttyTerminalProgramStatusFn`."""
comptime GhosttyTerminalSemanticPromptFn = def(
    GhosttyTerminal, GhosttyUserdata, ImmutExternalPointer[GhosttyTerminalSemanticPrompt]
) abi("C") thin -> NoneType
"""C `GhosttyTerminalSemanticPromptFn`."""
comptime GhosttyTerminalUnknownSequenceFn = def(
    GhosttyTerminal, GhosttyUserdata, ImmutExternalPointer[GhosttyTerminalUnknownSequence]
) abi("C") thin -> NoneType
"""C `GhosttyTerminalUnknownSequenceFn`."""
comptime GhosttyTerminalClipboardWriteFn = def(
    GhosttyTerminal, GhosttyUserdata, ImmutExternalPointer[GhosttyClipboardWrite]
) abi("C") thin -> NoneType
"""C `GhosttyTerminalClipboardWriteFn`."""
comptime GhosttyTerminalClipboardReadFn = def(
    GhosttyTerminal, GhosttyUserdata, ImmutExternalPointer[GhosttyClipboardRead]
) abi("C") thin -> NoneType
"""C `GhosttyTerminalClipboardReadFn`."""
comptime GhosttyClipboardWriteReplyFn = def(
    ImmutExternalPointer[GhosttyClipboardWrite], ImmutExternalPointer[GhosttyClipboardWriteReply]
) abi("C") thin -> NoneType
"""C `GhosttyClipboardWriteReplyFn`: answers a clipboard write request."""
# The reply is a `void*` because naming `GhosttyClipboardReadReply` here crashes the
# compiler ("failed to run the pass manager") on `size_of[GhosttyClipboardRead]()`.
comptime GhosttyClipboardReadReplyFn = def(
    ImmutExternalPointer[GhosttyClipboardRead], ImmutExternalPointer[NoneType]
) abi("C") thin -> NoneType
"""C `GhosttyClipboardReadReplyFn`: answers a clipboard read request with a `GhosttyClipboardReadReply`."""
comptime GhosttyWriterFn = def(GhosttyUserdata, ImmutExternalPointer[UInt8], c_size_t) abi("C") thin -> Bool
"""C `GhosttyWriterFn`: receives the data of a clipboard representation."""
comptime GhosttyMimeReaderFn = def(GhosttyUserdata, GhosttyExternalString, GhosttyWriter[MutUntrackedOrigin]) abi(
    "C"
) thin -> Bool
"""C `GhosttyMimeReaderFn`: produces the data of a paste representation."""

# GhosttyTerminalUnknownSequenceTag.
comptime GHOSTTY_TERMINAL_UNKNOWN_SEQUENCE_APC = 0
"""Application Program Command (APC)."""
comptime GHOSTTY_TERMINAL_UNKNOWN_SEQUENCE_OSC = 1
"""Operating System Command (OSC)."""

# GhosttyClipboardLocation.
comptime GHOSTTY_CLIPBOARD_LOCATION_STANDARD = 0
"""The standard system clipboard."""
comptime GHOSTTY_CLIPBOARD_LOCATION_SELECTION = 1
"""The selection clipboard."""
comptime GHOSTTY_CLIPBOARD_LOCATION_PRIMARY = 2
"""The primary selection clipboard."""

# GhosttyClipboardWriteResult.
comptime GHOSTTY_CLIPBOARD_WRITE_RESULT_SUCCESS = 0
"""The clipboard write completed successfully."""
comptime GHOSTTY_CLIPBOARD_WRITE_RESULT_DENIED = 1
"""The clipboard write was denied by policy or the user."""
comptime GHOSTTY_CLIPBOARD_WRITE_RESULT_UNSUPPORTED = 2
"""The destination or one or more representations are unsupported."""
comptime GHOSTTY_CLIPBOARD_WRITE_RESULT_BUSY = 3
"""The clipboard is temporarily unavailable."""
comptime GHOSTTY_CLIPBOARD_WRITE_RESULT_INVALID_DATA = 4
"""One or more representations contain invalid data."""
comptime GHOSTTY_CLIPBOARD_WRITE_RESULT_IO_ERROR = 5
"""The clipboard write failed due to an I/O error."""

# GhosttyClipboardReadResult.
comptime GHOSTTY_CLIPBOARD_READ_RESULT_SUCCESS = 0
"""The clipboard was read; the reply carries its contents."""
comptime GHOSTTY_CLIPBOARD_READ_RESULT_DENIED = 1
"""The clipboard read was denied by policy or the user."""
comptime GHOSTTY_CLIPBOARD_READ_RESULT_UNSUPPORTED = 2
"""You cannot read this clipboard."""
comptime GHOSTTY_CLIPBOARD_READ_RESULT_BUSY = 3
"""The clipboard is temporarily unavailable."""
comptime GHOSTTY_CLIPBOARD_READ_RESULT_IO_ERROR = 4
"""Reading the clipboard failed due to an I/O error."""

# GhosttyTerminalProgressState.
comptime GHOSTTY_TERMINAL_PROGRESS_STATE_REMOVE = 0
"""Remove any visible progress indication."""
comptime GHOSTTY_TERMINAL_PROGRESS_STATE_SET = 1
"""Show determinate progress."""
comptime GHOSTTY_TERMINAL_PROGRESS_STATE_ERROR = 2
"""Show a failed progress state."""
comptime GHOSTTY_TERMINAL_PROGRESS_STATE_INDETERMINATE = 3
"""Show indeterminate progress."""
comptime GHOSTTY_TERMINAL_PROGRESS_STATE_PAUSE = 4
"""Show paused progress."""

# GhosttyProgramStatusState.
comptime GHOSTTY_PROGRAM_STATUS_STATE_IDLE = 0
"""At rest, waiting for the user's next instruction."""
comptime GHOSTTY_PROGRAM_STATUS_STATE_WORKING = 1
"""Running on its own."""
comptime GHOSTTY_PROGRAM_STATUS_STATE_DONE = 2
"""Finished a piece of work, and the result is ready for the user to look at."""
comptime GHOSTTY_PROGRAM_STATUS_STATE_BLOCKED = 3
"""Can't continue until the user does something."""
comptime GHOSTTY_PROGRAM_STATUS_STATE_ERROR = 4
"""Failed and stopped."""
comptime GHOSTTY_PROGRAM_STATUS_STATE_CLEAR = 5
"""Not a real state."""

# GhosttyProgramStatusKind.
comptime GHOSTTY_PROGRAM_STATUS_KIND_NONE = 0
"""The program didn't say, or the state isn't GHOSTTY_PROGRAM_STATUS_STATE_BLOCKED."""
comptime GHOSTTY_PROGRAM_STATUS_KIND_PERMISSION = 1
"""Approval to do something, such as "Apply these changes?"."""
comptime GHOSTTY_PROGRAM_STATUS_KIND_QUESTION = 2
"""An answer the user has to type."""
comptime GHOSTTY_PROGRAM_STATUS_KIND_AUTH = 3
"""A login, password, token, or other credential."""

# GhosttySemanticPromptKind.
comptime GHOSTTY_SEMANTIC_PROMPT_INVALID = 0
"""Never reported."""
comptime GHOSTTY_SEMANTIC_PROMPT_PROMPT_START = 1
"""The shell started drawing a prompt."""
comptime GHOSTTY_SEMANTIC_PROMPT_INPUT_START = 2
"""The prompt is drawn and the user can start typing a command."""
comptime GHOSTTY_SEMANTIC_PROMPT_OUTPUT_START = 3
"""The user submitted the command and it started running."""
comptime GHOSTTY_SEMANTIC_PROMPT_COMMAND_END = 4
"""The command finished running."""

# GhosttySemanticPromptPromptKind.
comptime GHOSTTY_SEMANTIC_PROMPT_PROMPT_PRIMARY = 0
"""The main prompt shown before each command."""
comptime GHOSTTY_SEMANTIC_PROMPT_PROMPT_RIGHT = 1
"""A prompt drawn at the right edge of the line, such as zsh's RPROMPT."""
comptime GHOSTTY_SEMANTIC_PROMPT_PROMPT_CONTINUATION = 2
"""A prompt at the start of an extra line of a command that spans several lines."""
comptime GHOSTTY_SEMANTIC_PROMPT_PROMPT_SECONDARY = 3
"""Another prompt for an extra line of input, such as bash's PS2."""

# GhosttyTerminalResizeWindowTag.
comptime GHOSTTY_TERMINAL_RESIZE_WINDOW_GRID = 0
"""Resize the window's text area to a size in rows and columns (CSI 8 ; rows ; columns t)."""

# GhosttyColorScheme.
comptime GHOSTTY_COLOR_SCHEME_LIGHT = 0
"""`GHOSTTY_COLOR_SCHEME_LIGHT`"""
comptime GHOSTTY_COLOR_SCHEME_DARK = 1
"""`GHOSTTY_COLOR_SCHEME_DARK`"""

# GhosttyFocusEvent.
comptime GHOSTTY_FOCUS_GAINED = 0
"""Terminal window gained focus."""
comptime GHOSTTY_FOCUS_LOST = 1
"""Terminal window lost focus."""

# GhosttyPasteSource.
comptime GHOSTTY_PASTE_SOURCE_CLIPBOARD = 0
"""The user pasted from a clipboard: keybind, menu, middle click."""
comptime GHOSTTY_PASTE_SOURCE_TEXT = 1
"""Text inserted some other way: IME commit, drag and drop, scripted input."""

# GhosttySizeReportStyle.
comptime GHOSTTY_SIZE_REPORT_MODE_2048 = 0
"""In-band size report (mode 2048): `ESC [ 48 ; rows ; cols ; height ; width t`"""
comptime GHOSTTY_SIZE_REPORT_CSI_14_T = 1
"""XTWINOPS text area size in pixels: `ESC [ 4 ; height ; width t`"""
comptime GHOSTTY_SIZE_REPORT_CSI_16_T = 2
"""XTWINOPS cell size in pixels: `ESC [ 6 ; height ; width t`"""
comptime GHOSTTY_SIZE_REPORT_CSI_18_T = 3
"""XTWINOPS text area size in characters: `ESC [ 8 ; rows ; cols t`"""
comptime GHOSTTY_SIZE_REPORT_CSI_19_T = 4
"""XTWINOPS screen size in characters: ESC [ 9 ; rows ; cols t The physical screen size is not known, so this reports the text area size in characters, the same as CSI 18 t."""

# GhosttyModeReportState.
comptime GHOSTTY_MODE_REPORT_NOT_RECOGNIZED = 0
"""Mode is not recognized."""
comptime GHOSTTY_MODE_REPORT_SET = 1
"""Mode is set (enabled)."""
comptime GHOSTTY_MODE_REPORT_RESET = 2
"""Mode is reset (disabled)."""
comptime GHOSTTY_MODE_REPORT_PERMANENTLY_SET = 3
"""Mode is permanently set."""
comptime GHOSTTY_MODE_REPORT_PERMANENTLY_RESET = 4
"""Mode is permanently reset."""

# Device attribute (DA1/DA2) values from `device.h`.
comptime GHOSTTY_DA_CONFORMANCE_VT100 = 1
"""DA1 conformance level: VT100."""
comptime GHOSTTY_DA_CONFORMANCE_VT220 = 62
"""DA1 conformance level: VT220 (level 2)."""
comptime GHOSTTY_DA_CONFORMANCE_VT320 = 63
"""DA1 conformance level: VT320 (level 3)."""
comptime GHOSTTY_DA_CONFORMANCE_VT420 = 64
"""DA1 conformance level: VT420 (level 4)."""
comptime GHOSTTY_DA_CONFORMANCE_VT520 = 65
"""DA1 conformance level: VT520 (level 5)."""
comptime GHOSTTY_DA_FEATURE_COLUMNS_132 = 1
"""DA1 feature: 132 columns."""
comptime GHOSTTY_DA_FEATURE_PRINTER = 2
"""DA1 feature: printer port."""
comptime GHOSTTY_DA_FEATURE_SIXEL = 4
"""DA1 feature: Sixel graphics."""
comptime GHOSTTY_DA_FEATURE_SELECTIVE_ERASE = 6
"""DA1 feature: selective erase."""
comptime GHOSTTY_DA_FEATURE_USER_DEFINED_KEYS = 8
"""DA1 feature: user-defined keys."""
comptime GHOSTTY_DA_FEATURE_NATIONAL_REPLACEMENT = 9
"""DA1 feature: national replacement character sets."""
comptime GHOSTTY_DA_FEATURE_TECHNICAL_CHARACTERS = 15
"""DA1 feature: technical character set."""
comptime GHOSTTY_DA_FEATURE_LOCATOR = 16
"""DA1 feature: locator port."""
comptime GHOSTTY_DA_FEATURE_TERMINAL_STATE = 17
"""DA1 feature: terminal state interrogation."""
comptime GHOSTTY_DA_FEATURE_WINDOWING = 18
"""DA1 feature: windowing capability."""
comptime GHOSTTY_DA_FEATURE_HORIZONTAL_SCROLLING = 21
"""DA1 feature: horizontal scrolling."""
comptime GHOSTTY_DA_FEATURE_ANSI_COLOR = 22
"""DA1 feature: ANSI color."""
comptime GHOSTTY_DA_FEATURE_RECTANGULAR_EDITING = 28
"""DA1 feature: rectangular editing."""
comptime GHOSTTY_DA_FEATURE_ANSI_TEXT_LOCATOR = 29
"""DA1 feature: ANSI text locator."""
comptime GHOSTTY_DA_FEATURE_CLIPBOARD = 52
"""DA1 feature: clipboard access (OSC 52)."""
comptime GHOSTTY_DA_DEVICE_TYPE_VT100 = 0
"""DA2 device type: VT100."""
comptime GHOSTTY_DA_DEVICE_TYPE_VT220 = 1
"""DA2 device type: VT220."""
comptime GHOSTTY_DA_DEVICE_TYPE_VT240 = 2
"""DA2 device type: VT240."""
comptime GHOSTTY_DA_DEVICE_TYPE_VT330 = 18
"""DA2 device type: VT330."""
comptime GHOSTTY_DA_DEVICE_TYPE_VT340 = 19
"""DA2 device type: VT340."""
comptime GHOSTTY_DA_DEVICE_TYPE_VT320 = 24
"""DA2 device type: VT320."""


@fieldwise_init
struct GhosttySizeReportSize(TrivialRegisterPassable):
    """Terminal geometry for size reports. Mirrors the 12-byte C struct."""

    var rows: UInt16
    """Row count in cells."""
    var columns: UInt16
    """Column count in cells."""
    var cell_width: UInt32
    """Width of one cell in pixels."""
    var cell_height: UInt32
    """Height of one cell in pixels."""


comptime GHOSTTY_DEVICE_ATTRIBUTES_SIZE = 160
"""Size of the C `GhosttyDeviceAttributes` struct in bytes.

The struct holds a 64-entry `uint16_t` array, which this Mojo nightly has no
fixed-size array type for, so the bindings write its fields at these byte
offsets instead of mirroring it.
"""
comptime GHOSTTY_DA_OFFSET_CONFORMANCE_LEVEL = 0
"""Byte offset of `primary.conformance_level` (`uint16_t`)."""
comptime GHOSTTY_DA_OFFSET_FEATURES = 2
"""Byte offset of `primary.features` (`uint16_t[64]`)."""
comptime GHOSTTY_DA_MAX_FEATURES = 64
"""Capacity of `primary.features`."""
comptime GHOSTTY_DA_OFFSET_NUM_FEATURES = 136
"""Byte offset of `primary.num_features` (`size_t`)."""
comptime GHOSTTY_DA_OFFSET_DEVICE_TYPE = 144
"""Byte offset of `secondary.device_type` (`uint16_t`)."""
comptime GHOSTTY_DA_OFFSET_FIRMWARE_VERSION = 146
"""Byte offset of `secondary.firmware_version` (`uint16_t`)."""
comptime GHOSTTY_DA_OFFSET_ROM_CARTRIDGE = 148
"""Byte offset of `secondary.rom_cartridge` (`uint16_t`)."""
comptime GHOSTTY_DA_OFFSET_UNIT_ID = 152
"""Byte offset of `tertiary.unit_id` (`uint32_t`)."""


@fieldwise_init
struct GhosttyClipboardContent(TrivialRegisterPassable):
    """One MIME representation of clipboard data. Mirrors the 32-byte C struct."""

    var mime: GhosttyExternalString
    """MIME type, such as `text/plain`."""
    var data: GhosttyExternalString
    """The data. Binary-safe; not necessarily UTF-8."""


@fieldwise_init
struct GhosttyClipboardWrite(TrivialRegisterPassable):
    """A clipboard write request (OSC 52 and friends). Mirrors the 64-byte C struct."""

    var location: GhosttyClipboardLocation
    """The clipboard to write."""
    var _pad0: UInt32
    """Padding."""
    var contents: UInt
    """Address of the `GhosttyClipboardContent` array."""
    var contents_len: c_size_t
    """Number of representations; zero asks to clear the clipboard."""
    var name: GhosttyExternalString
    """Name of the writing program, if the protocol carries one."""
    var granted: UInt8
    """Nonzero if a session grant already covers this request."""
    var can_remember: UInt8
    """Nonzero if the reply may record a session grant."""
    var _pad1: UInt16
    """Padding."""
    var _pad2: UInt32
    """Padding."""
    var ctx: UInt
    """Terminal-owned reply state. Do not access."""
    var reply: GhosttyClipboardWriteReplyFn
    """Answers the request."""


@fieldwise_init
struct GhosttyClipboardWriteReply(TrivialRegisterPassable):
    """The answer to a clipboard write. Mirrors the 16-byte sized C struct."""

    var size: c_size_t
    """Size of this struct in bytes."""
    var result: GhosttyClipboardWriteResult
    """Outcome of the write."""
    var remember: UInt8
    """Nonzero to record a session grant."""
    var _pad0: UInt8
    """Padding."""
    var _pad1: UInt16
    """Padding."""


@fieldwise_init
struct GhosttyClipboardRead(TrivialRegisterPassable):
    """A clipboard read request (OSC 52 `?`, OSC 5522). Mirrors the 72-byte C struct."""

    var location: GhosttyClipboardLocation
    """The clipboard to read."""
    var _pad0: UInt32
    """Padding."""
    var mimes: UInt
    """Address of the requested MIME types (`GhosttyString` array)."""
    var mimes_len: c_size_t
    """Number of requested MIME types."""
    var list: UInt8
    """Nonzero if the program also wants the list of available MIME types."""
    var _pad1: UInt8
    """Padding."""
    var _pad2: UInt16
    """Padding."""
    var _pad3: UInt32
    """Padding."""
    var name: GhosttyExternalString
    """Name of the reading program, if the protocol carries one."""
    var granted: UInt8
    """Nonzero if a session grant already covers this request."""
    var can_remember: UInt8
    """Nonzero if the reply may record a session grant."""
    var _pad4: UInt16
    """Padding."""
    var _pad5: UInt32
    """Padding."""
    var ctx: UInt
    """Terminal-owned reply state. Do not access."""
    var reply: GhosttyClipboardReadReplyFn
    """Answers the request."""


@fieldwise_init
struct GhosttyClipboardReadReply[origin: Origin](ImplicitlyCopyable):
    """The answer to a clipboard read. Mirrors the 56-byte sized C struct.

    Parameters:
        origin: The origin of the memory it points to.
    """

    var size: c_size_t
    """Size of this struct in bytes."""
    var result: GhosttyClipboardReadResult
    """Outcome of the read."""
    var _pad0: UInt32
    """Padding."""
    var contents: Optional[Pointer[GhosttyClipboardContent, Self.origin]]
    """The representations, or None."""
    var contents_len: c_size_t
    """Number of representations."""
    var available: Optional[Pointer[GhosttyExternalString, Self.origin]]
    """The available MIME types, or None."""
    var available_len: c_size_t
    """Number of available MIME types."""
    var remember: UInt8
    """Nonzero to record a session grant."""
    var _pad1: UInt8
    """Padding."""
    var _pad2: UInt16
    """Padding."""
    var _pad3: UInt32
    """Padding."""


@fieldwise_init
struct GhosttyTerminalDesktopNotification(TrivialRegisterPassable):
    """A desktop notification request (OSC 9, OSC 777). Mirrors the 32-byte C struct."""

    var title: GhosttyExternalString
    """The title, empty if none."""
    var body: GhosttyExternalString
    """The body text."""


@fieldwise_init
struct GhosttyTerminalProgressReport(TrivialRegisterPassable):
    """A progress report (ConEmu OSC 9;4). Mirrors the 8-byte C struct."""

    var state: GhosttyTerminalProgressState
    """The progress state."""
    var progress: Int8
    """Percent complete, or -1 if not given."""
    var _pad0: UInt8
    """Padding."""
    var _pad1: UInt16
    """Padding."""


@fieldwise_init
struct GhosttyTerminalProgramStatus(TrivialRegisterPassable):
    """A program status report. Mirrors the 80-byte C struct."""

    var state: GhosttyProgramStatusState
    """What the program is doing."""
    var kind: GhosttyProgramStatusKind
    """What a blocked program is waiting for."""
    var progress: Int8
    """Percent complete, or -1 if not given."""
    var _pad0: UInt8
    """Padding."""
    var _pad1: UInt16
    """Padding."""
    var _pad2: UInt32
    """Padding."""
    var id: GhosttyExternalString
    """Identifier of the reporting task."""
    var app: GhosttyExternalString
    """Name of the reporting application."""
    var title: GhosttyExternalString
    """Short title."""
    var message: GhosttyExternalString
    """Longer message."""


@fieldwise_init
struct GhosttyTerminalSemanticPrompt(TrivialRegisterPassable):
    """A shell integration (OSC 133) event. Mirrors the 48-byte C struct."""

    var kind: GhosttySemanticPromptKind
    """Which mark this is."""
    var prompt_kind: GhosttySemanticPromptPromptKind
    """The kind of prompt, for prompt start marks."""
    var has_exit_code: UInt8
    """Nonzero if `exit_code` is set."""
    var _pad0: UInt8
    """Padding."""
    var _pad1: UInt16
    """Padding."""
    var exit_code: Int32
    """Exit code of the finished command."""
    var command: GhosttyExternalString
    """The command line, if the shell reported it."""
    var error: GhosttyExternalString
    """Error text, if the shell reported it."""


@fieldwise_init
struct GhosttyTerminalResizeWindow(TrivialRegisterPassable):
    """A request to resize the window (XTWINOPS 8). Mirrors the 24-byte C struct."""

    var tag: GhosttyTerminalResizeWindowTag
    """The kind of request. Only `GHOSTTY_TERMINAL_RESIZE_WINDOW_GRID` exists."""
    var _pad0: UInt32
    """Padding."""
    var rows: UInt16
    """Requested rows; 0 means keep the current value."""
    var columns: UInt16
    """Requested columns; 0 means keep the current value."""
    var _pad1: UInt32
    """Padding."""
    var _pad2: UInt64
    """Padding."""


@fieldwise_init
struct GhosttyTerminalUnknownStringSequence(TrivialRegisterPassable):
    """An unsupported APC. Mirrors the 24-byte C struct."""

    var truncated: UInt8
    """Nonzero if the content was cut at `GHOSTTY_TERMINAL_OPT_UNKNOWN_MAX_BYTES`, or memory ran out."""
    var content: GhosttyExternalString
    """The sequence payload."""


@fieldwise_init
struct GhosttyTerminalUnknownOscSequence(TrivialRegisterPassable):
    """An unsupported OSC. Mirrors the 32-byte C struct."""

    var truncated: UInt8
    """Nonzero if the content was cut at `GHOSTTY_TERMINAL_OPT_UNKNOWN_MAX_BYTES`, or memory ran out."""
    var content: GhosttyExternalString
    """The sequence payload."""
    var terminator: c_int
    """The `GhosttyOscTerminator` that ended the sequence."""


comptime GhosttyTerminalUnknownSequenceValue = UnsafeUnion[
    GhosttyTerminalUnknownStringSequence, GhosttyTerminalUnknownOscSequence, Array[UInt64, 16]
]
"""The payload of an unsupported sequence. Mirrors the C union."""


@fieldwise_init
struct GhosttyTerminalUnknownSequence(ImplicitlyCopyable):
    """An unsupported sequence. Mirrors the 136-byte C tagged union."""

    var tag: GhosttyTerminalUnknownSequenceTag
    """The kind of sequence."""
    var value: GhosttyTerminalUnknownSequenceValue
    """The payload. `tag` says which member is set."""


@fieldwise_init
struct GhosttyWriter[origin: Origin](TrivialRegisterPassable):
    """A data sink. Mirrors the 16-byte C `GhosttyWriter` struct.

    Parameters:
        origin: The origin of `userdata`.
    """

    var write: GhosttyWriterFn
    """Receives the data."""
    var userdata: Pointer[NoneType, Self.origin]
    """Passed to `write`."""


@fieldwise_init
struct GhosttyMimeReader[origin: Origin](TrivialRegisterPassable):
    """A data source for pastes. Mirrors the 16-byte C `GhosttyMimeReader` struct.

    Parameters:
        origin: The origin of `userdata`.
    """

    var read: GhosttyMimeReaderFn
    """Produces the data. C allows NULL here, but this field cannot hold it."""
    var userdata: Pointer[NoneType, Self.origin]
    """Passed to `read`."""


@fieldwise_init
struct GhosttyPaste[origin: Origin](ImplicitlyCopyable):
    """A paste request for `ghostty_terminal_paste`. Mirrors the 56-byte sized C struct.

    Parameters:
        origin: The origin of the memory it points to.
    """

    var size: c_size_t
    """Size of this struct in bytes."""
    var location: GhosttyClipboardLocation
    """The clipboard the contents came from."""
    var source: GhosttyPasteSource
    """Why the paste happened."""
    var mimes: Optional[Pointer[GhosttyExternalString, Self.origin]]
    """The available MIME types, or None."""
    var mimes_len: c_size_t
    """Number of MIME types."""
    var reader: GhosttyMimeReader[Self.origin]
    """Produces the data of the representation being pasted."""
    var allow_unsafe: UInt8
    """Nonzero to paste text that could inject commands."""
    var _pad0: UInt8
    """Padding."""
    var _pad1: UInt16
    """Padding."""
    var _pad2: UInt32
    """Padding."""


def ghostty_paste_is_safe(data: ImmPointer[c_char, _], length: c_size_t) -> Bool:
    """Check whether pasted data is safe to send to the terminal unbracketed.

    Args:
        data: Pointer to the pasted bytes.
        length: The number of bytes.

    Returns:
        True if the data contains nothing that could trigger execution.
    """
    return ghostty()._fn_ghostty_paste_is_safe(data, length) != 0


def ghostty_focus_encode(
    event: GhosttyFocusEvent,
    buf: MutPointer[UInt8, _],
    buf_len: c_size_t,
    out_written: MutPointer[c_size_t, _],
) -> GhosttyResult:
    """Encode a focus in/out report (`CSI I` / `CSI O`).

    Args:
        event: `GHOSTTY_FOCUS_GAINED` or `GHOSTTY_FOCUS_LOST`.
        buf: The buffer to write into.
        buf_len: The size of `buf` in bytes.
        out_written: Receives the bytes written, or the size needed if the result is `GHOSTTY_OUT_OF_SPACE`.

    Returns:
        The result code.
    """
    return ghostty()._fn_ghostty_focus_encode(event, buf, buf_len, out_written)


def ghostty_paste_encode(
    data: MutPointer[c_char, _],
    data_len: c_size_t,
    bracketed: Bool,
    buf: MutPointer[UInt8, _],
    buf_len: c_size_t,
    out_written: MutPointer[c_size_t, _],
) -> GhosttyResult:
    """Encode pasted text for the pty, stripping unsafe control bytes.

    Args:
        data: The text. Modified in place: unsafe bytes become spaces.
        data_len: The length of `data` in bytes.
        bracketed: Wrap the text in bracketed-paste markers; otherwise newlines become carriage returns.
        buf: The buffer to write into.
        buf_len: The size of `buf` in bytes.
        out_written: Receives the bytes written, or the size needed if the result is `GHOSTTY_OUT_OF_SPACE`.

    Returns:
        The result code.
    """
    return ghostty()._fn_ghostty_paste_encode(data, data_len, c_bool(1 if bracketed else 0), buf, buf_len, out_written)


def ghostty_size_report_encode(
    style: GhosttySizeReportStyle,
    size: ImmPointer[GhosttySizeReportSize, _],
    buf: MutPointer[UInt8, _],
    buf_len: c_size_t,
    out_written: MutPointer[c_size_t, _],
) -> GhosttyResult:
    """Encode a terminal size report (mode 2048 or XTWINOPS).

    Args:
        style: One of the `GHOSTTY_SIZE_REPORT_*` constants.
        size: The geometry to report.
        buf: The buffer to write into.
        buf_len: The size of `buf` in bytes.
        out_written: Receives the bytes written, or the size needed if the result is `GHOSTTY_OUT_OF_SPACE`.

    Returns:
        The result code.
    """
    return ghostty()._fn_ghostty_size_report_encode(style, size, buf, buf_len, out_written)


def ghostty_mode_report_encode(
    mode: GhosttyMode,
    state: GhosttyModeReportState,
    buf: MutPointer[UInt8, _],
    buf_len: c_size_t,
    out_written: MutPointer[c_size_t, _],
) -> GhosttyResult:
    """Encode a DECRPM mode report.

    Args:
        mode: The mode reported on.
        state: One of the `GHOSTTY_MODE_REPORT_*` constants.
        buf: The buffer to write into.
        buf_len: The size of `buf` in bytes.
        out_written: Receives the bytes written, or the size needed if the result is `GHOSTTY_OUT_OF_SPACE`.

    Returns:
        The result code.
    """
    return ghostty()._fn_ghostty_mode_report_encode(mode, state, buf, buf_len, out_written)


def ghostty_color_scheme_report_encode(
    scheme: GhosttyColorScheme,
    buf: MutPointer[UInt8, _],
    buf_len: c_size_t,
    out_written: MutPointer[c_size_t, _],
) -> GhosttyResult:
    """Encode a color scheme report (the answer to `CSI ? 996 n`).

    Args:
        scheme: `GHOSTTY_COLOR_SCHEME_LIGHT` or `GHOSTTY_COLOR_SCHEME_DARK`.
        buf: The buffer to write into.
        buf_len: The size of `buf` in bytes.
        out_written: Receives the bytes written, or the size needed if the result is `GHOSTTY_OUT_OF_SPACE`.

    Returns:
        The result code.
    """
    return ghostty()._fn_ghostty_color_scheme_report_encode(scheme, buf, buf_len, out_written)
