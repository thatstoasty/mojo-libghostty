"""Terminal effects: what a program running in the terminal asks your app to do.

Programs talk back to their terminal. They query its size, colors and
version, ring the bell, set the window title, copy to the clipboard and post
notifications. The terminal turns each of these into a call on a
`TerminalEffects` value that you pass to the terminal methods that run program
output:

```mojo
from ghoul import Terminal, TerminalEffects

struct MyEffects(TerminalEffects):
    var replies: List[UInt8]
    var bells: Int

    def __init__(out self):
        self.replies = []
        self.bells = 0

    def write_pty(mut self, data: Span[UInt8, _]):
        self.replies.extend(data)   # Send these to the program's pty.

    def bell(mut self):
        self.bells += 1

def main() raises:
    var term = Terminal(cols=80, rows=24)
    var effects = MyEffects()
    term.write("\\x1b[6n\\x07", effects)   # Cursor position query, then BEL.
    print(repr(String(unsafe_from_utf8=effects.replies)), effects.bells)   # '\\x1b[1;1R' 1
```

Every method has a default that behaves as if your app did not handle that
effect, so implement only the ones you need. Effects only ever fire during
`Terminal.write`, `write_bytes`, `paste`, `reset` and `resize` calls that are
given the effects value; the other overloads of those methods turn effects off.

Clipboard reads are the exception to "implement what you need": set
`comptime READS_CLIPBOARD = True` in your struct as well as implementing
`clipboard_read`. Handling clipboard reads also turns on Kitty paste events
(mode 5522), so the library does not do it for every effects type.
"""

from std.ffi import c_int, c_size_t

from ghoul._ptr import _void
from ghoul.ghostty.terminal import ghostty_terminal_get, ghostty_terminal_paste, ghostty_terminal_set
from ghoul.ghostty.types import _NULL
from ghoul.ghostty.types import _c_bytes, _c_str, _check
from ghoul.ghostty.effects import (
    GHOSTTY_CLIPBOARD_READ_RESULT_DENIED,
    GHOSTTY_CLIPBOARD_READ_RESULT_SUCCESS,
    GHOSTTY_CLIPBOARD_WRITE_RESULT_DENIED,
    GHOSTTY_CLIPBOARD_WRITE_RESULT_SUCCESS,
    GHOSTTY_DA_MAX_FEATURES,
    GHOSTTY_DA_OFFSET_CONFORMANCE_LEVEL,
    GHOSTTY_DA_OFFSET_DEVICE_TYPE,
    GHOSTTY_DA_OFFSET_FEATURES,
    GHOSTTY_DA_OFFSET_FIRMWARE_VERSION,
    GHOSTTY_DA_OFFSET_NUM_FEATURES,
    GHOSTTY_DA_OFFSET_ROM_CARTRIDGE,
    GHOSTTY_DA_OFFSET_UNIT_ID,
    GhosttyClipboardContent,
    GhosttyClipboardLocation,
    GhosttyClipboardRead,
    GhosttyClipboardReadReply,
    GhosttyClipboardReadReplyFn,
    GhosttyClipboardReadResult,
    GhosttyClipboardWrite,
    GhosttyClipboardWriteReply,
    GhosttyClipboardWriteReplyFn,
    GhosttyClipboardWriteResult,
    GhosttyColorScheme,
    GhosttyMimeReader,
    GhosttyMimeReaderFn,
    GhosttyPaste,
    GhosttyPasteSource,
    GhosttyProgramStatusKind,
    GhosttyProgramStatusState,
    GhosttySemanticPromptKind,
    GhosttySemanticPromptPromptKind,
    GhosttySizeReportSize,
    GhosttyTerminalClipboardReadFn,
    GhosttyTerminalClipboardWriteFn,
    GhosttyTerminalColorSchemeFn,
    GhosttyTerminalDesktopNotification,
    GhosttyTerminalDesktopNotificationFn,
    GhosttyTerminalDeviceAttributesFn,
    GhosttyTerminalNotifyFn,
    GhosttyTerminalProgramStatus,
    GhosttyTerminalProgramStatusFn,
    GhosttyTerminalProgressReport,
    GhosttyTerminalProgressReportFn,
    GhosttyTerminalProgressState,
    GhosttyTerminalRenderHoldFn,
    GhosttyTerminalResizeWindow,
    GhosttyTerminalResizeWindowFn,
    GhosttyTerminalSemanticPrompt,
    GhosttyTerminalSemanticPromptFn,
    GhosttyTerminalSizeFn,
    GhosttyTerminalStringFn,
    GHOSTTY_TERMINAL_UNKNOWN_SEQUENCE_APC,
    GHOSTTY_TERMINAL_UNKNOWN_SEQUENCE_OSC,
    GhosttyTerminalUnknownOscSequence,
    GhosttyTerminalUnknownSequence,
    GhosttyTerminalUnknownStringSequence,
    GhosttyTerminalUnknownSequenceFn,
    GhosttyTerminalUnknownSequenceTag,
    GhosttyTerminalWritePtyFn,
    GhosttyUserdata,
    GhosttyWriter,
)
from ghoul.ghostty.terminal import (
    GHOSTTY_TERMINAL_DATA_PWD,
    GHOSTTY_TERMINAL_DATA_TITLE,
    GHOSTTY_TERMINAL_OPT_BELL,
    GHOSTTY_TERMINAL_OPT_CLIPBOARD_READ,
    GHOSTTY_TERMINAL_OPT_CLIPBOARD_WRITE,
    GHOSTTY_TERMINAL_OPT_COLOR_SCHEME,
    GHOSTTY_TERMINAL_OPT_DESKTOP_NOTIFICATION,
    GHOSTTY_TERMINAL_OPT_DEVICE_ATTRIBUTES,
    GHOSTTY_TERMINAL_OPT_ENQUIRY,
    GHOSTTY_TERMINAL_OPT_PROGRAM_STATUS,
    GHOSTTY_TERMINAL_OPT_PROGRESS_REPORT,
    GHOSTTY_TERMINAL_OPT_PWD_CHANGED,
    GHOSTTY_TERMINAL_OPT_RENDER_HOLD,
    GHOSTTY_TERMINAL_OPT_RESET,
    GHOSTTY_TERMINAL_OPT_RESIZE_WINDOW,
    GHOSTTY_TERMINAL_OPT_SEMANTIC_PROMPT,
    GHOSTTY_TERMINAL_OPT_SIZE,
    GHOSTTY_TERMINAL_OPT_TITLE_CHANGED,
    GHOSTTY_TERMINAL_OPT_UNKNOWN_SEQUENCE,
    GHOSTTY_TERMINAL_OPT_USERDATA,
    GHOSTTY_TERMINAL_OPT_WRITE_PTY,
    GHOSTTY_TERMINAL_OPT_XTVERSION,
    GhosttyTerminal,
    GhosttyTerminalData,
    GhosttyTerminalOption,
)
from ghoul.ghostty.types import (
    GHOSTTY_REJECTED,
    GhosttyExternalString,
    GhosttyString,
    ImmutExternalPointer,
    MutExternalPointer,
)


# --- Values passed to and returned from effects ---


@fieldwise_init
struct ClipboardContent(Copyable, Movable):
    """One representation of clipboard data, tagged with its MIME type."""

    var mime: String
    """The MIME type, such as `text/plain`."""
    var data: List[UInt8]
    """The data. Binary-safe; not necessarily UTF-8."""

    @staticmethod
    def plain_text(text: StringSpan) -> Self:
        """Create a `text/plain` representation.

        Args:
            text: The text.

        Returns:
            The representation.
        """
        return Self("text/plain", List[UInt8](text.as_bytes()))

    def text(self) -> String:
        """Decode the data as UTF-8, replacing invalid bytes.

        Returns:
            The text.
        """
        return String(from_utf8_lossy=self.data)


@fieldwise_init
struct ClipboardWrite(Copyable, Movable):
    """A program's request to write the clipboard (OSC 52, OSC 1337 Copy, OSC 5522)."""

    var location: GhosttyClipboardLocation
    """The clipboard to write, one of `GHOSTTY_CLIPBOARD_LOCATION_*`."""
    var contents: List[ClipboardContent]
    """Representations of one value, to commit together. Empty means clear the clipboard."""
    var name: String
    """Name of the writing program, if the protocol carries one."""
    var granted: Bool
    """True if a session grant already covers this request, so you can skip asking."""
    var can_remember: Bool
    """True if your reply may set `remember` to record a session grant."""

    def text(self) -> Optional[String]:
        """Get the first `text/*` representation as text.

        Returns:
            The text, or None if there is no text representation.
        """
        for content in self.contents:
            if content.mime.startswith("text/"):
                return content.text()
        return None


@fieldwise_init
struct ClipboardWriteReply(Copyable, Movable):
    """Your answer to a `ClipboardWrite`."""

    var result: GhosttyClipboardWriteResult
    """One of the `GHOSTTY_CLIPBOARD_WRITE_RESULT_*` constants."""
    var remember: Bool
    """Record a session grant for this program. Honored only on success when the request `can_remember`."""

    @staticmethod
    def done() -> Self:
        """Report that the clipboard was written.

        Returns:
            The reply.
        """
        return Self(GHOSTTY_CLIPBOARD_WRITE_RESULT_SUCCESS, False)

    @staticmethod
    def denied() -> Self:
        """Report that the write was not allowed.

        Returns:
            The reply.
        """
        return Self(GHOSTTY_CLIPBOARD_WRITE_RESULT_DENIED, False)


@fieldwise_init
struct ClipboardRead(Copyable, Movable):
    """A program's request to read the clipboard (OSC 52 `?`, OSC 5522).

    Answering lets the program read what the person using your terminal
    copied, so ask them first unless `granted` is set.
    """

    var location: GhosttyClipboardLocation
    """The clipboard to read, one of `GHOSTTY_CLIPBOARD_LOCATION_*`."""
    var mimes: List[String]
    """The MIME types wanted, in order of preference. OSC 52 asks for `text/plain`."""
    var wants_list: Bool
    """True if the program also wants the list of MIME types the clipboard has."""
    var name: String
    """Name of the reading program, if the protocol carries one."""
    var granted: Bool
    """True if a session grant already covers this request, so you can skip asking."""
    var can_remember: Bool
    """True if your reply may set `remember` to record a session grant."""


@fieldwise_init
struct ClipboardReadReply(Copyable, Movable):
    """Your answer to a `ClipboardRead`."""

    var result: GhosttyClipboardReadResult
    """One of the `GHOSTTY_CLIPBOARD_READ_RESULT_*` constants."""
    var contents: List[ClipboardContent]
    """One representation per requested MIME type that the clipboard has."""
    var available: List[String]
    """All MIME types on the clipboard, used when the request `wants_list`."""
    var remember: Bool
    """Record a session grant for this program. Honored only on success when the request `can_remember`."""

    @staticmethod
    def text(text: StringSpan) -> Self:
        """Answer with plain text, the only thing OSC 52 can carry.

        Args:
            text: The clipboard text.

        Returns:
            The reply.
        """
        return Self(GHOSTTY_CLIPBOARD_READ_RESULT_SUCCESS, [ClipboardContent.plain_text(text)], ["text/plain"], False)

    @staticmethod
    def denied() -> Self:
        """Refuse the read. OSC 52 programs see an empty clipboard.

        Returns:
            The reply.
        """
        return Self(GHOSTTY_CLIPBOARD_READ_RESULT_DENIED, [], [], False)


@fieldwise_init
struct DeviceAttributes(Copyable, Movable):
    """The answer to device attributes queries (DA1 `CSI c`, DA2 `CSI > c`, DA3 `CSI = c`)."""

    var conformance_level: UInt16
    """DA1 conformance level, one of `GHOSTTY_DA_CONFORMANCE_*`."""
    var features: List[UInt16]
    """DA1 feature codes, `GHOSTTY_DA_FEATURE_*`; at most 64 are reported."""
    var device_type: UInt16
    """DA2 device type, one of `GHOSTTY_DA_DEVICE_TYPE_*`."""
    var firmware_version: UInt16
    """DA2 firmware version."""
    var rom_cartridge: UInt16
    """DA2 ROM cartridge registration number."""
    var unit_id: UInt32
    """DA3 unit ID."""


@fieldwise_init
struct ProgramStatus(Copyable, Movable):
    """A program's report of what it is doing, for a tab or dock indicator."""

    var state: GhosttyProgramStatusState
    """One of the `GHOSTTY_PROGRAM_STATUS_STATE_*` constants."""
    var kind: GhosttyProgramStatusKind
    """What a blocked program waits for, one of `GHOSTTY_PROGRAM_STATUS_KIND_*`."""
    var progress: Optional[Int]
    """Percent complete, if given."""
    var id: String
    """Identifier of the reporting task."""
    var app: String
    """Name of the reporting application."""
    var title: String
    """Short title."""
    var message: String
    """Longer message."""


@fieldwise_init
struct SemanticPromptEvent(Copyable, Movable):
    """A shell integration mark (OSC 133): prompt, input, output or command end."""

    var kind: GhosttySemanticPromptKind
    """Which mark, one of `GHOSTTY_SEMANTIC_PROMPT_*` such as `GHOSTTY_SEMANTIC_PROMPT_COMMAND_END`."""
    var prompt_kind: GhosttySemanticPromptPromptKind
    """For prompt starts, one of `GHOSTTY_SEMANTIC_PROMPT_PROMPT_*`."""
    var exit_code: Optional[Int]
    """For command ends, the exit code if the shell reported it."""
    var command: String
    """The command line, if the shell reported it."""
    var error: String
    """Error text, if the shell reported it."""


@fieldwise_init
struct UnknownSequence(Copyable, Movable):
    """A sequence the terminal does not support, such as an unknown OSC."""

    var tag: GhosttyTerminalUnknownSequenceTag
    """`GHOSTTY_TERMINAL_UNKNOWN_SEQUENCE_OSC` or `GHOSTTY_TERMINAL_UNKNOWN_SEQUENCE_APC`."""
    var content: List[UInt8]
    """The payload, without the introducer and terminator."""
    var truncated: Bool
    """True if the payload was cut at the terminal's unknown-sequence byte limit."""

    def text(self) -> String:
        """Decode the payload as UTF-8, replacing invalid bytes.

        Returns:
            The text.
        """
        return String(from_utf8_lossy=self.content)


# --- The trait ---


trait TerminalEffects:
    """Handlers for what a program running in a terminal asks your app to do.

    Every method has a default that matches an app that does not handle the
    effect. See the module documentation for an example.
    """

    comptime READS_CLIPBOARD: Bool = False
    """Set to True when you implement `clipboard_read`. It also turns on Kitty paste events."""

    def write_pty(mut self, data: Span[UInt8, _]):
        """Receive bytes the terminal sends back to the program: query answers and reports.

        Write them to the program's pty. The default drops them, so programs
        that ask the terminal something get no answer.

        Args:
            data: The bytes, valid only during the call.
        """
        pass

    def bell(mut self):
        """Ring the bell (BEL)."""
        pass

    def title_changed(mut self, title: String):
        """React to the program setting the window title.

        Args:
            title: The new title.
        """
        pass

    def pwd_changed(mut self, pwd: String):
        """React to the program reporting its working directory (OSC 7).

        Args:
            pwd: The new working directory, usually a `file://` URL.
        """
        pass

    def enquiry(mut self) -> String:
        """Answer ENQ (0x05).

        Returns:
            The answer. The default, an empty string, sends nothing.
        """
        return String()

    def xtversion(mut self) -> String:
        """Answer an XTVERSION query (`CSI > q`).

        Returns:
            Your terminal's name and version, such as `myterm 1.0`. The
            default, an empty string, reports `libghostty`.
        """
        return String()

    def size(mut self) -> Optional[GhosttySizeReportSize]:
        """Answer size queries (XTWINOPS 14/16/18/19) and in-band size reports (mode 2048).

        Returns:
            The rows, columns and cell size in pixels, or None (the default)
            to send no report.
        """
        return None

    def color_scheme(mut self) -> Optional[GhosttyColorScheme]:
        """Answer a color scheme query (`CSI ? 996 n`).

        Returns:
            `GHOSTTY_COLOR_SCHEME_LIGHT` or `GHOSTTY_COLOR_SCHEME_DARK`, or
            None (the default) to ignore the query.
        """
        return None

    def device_attributes(mut self) -> Optional[DeviceAttributes]:
        """Answer device attributes queries (DA1, DA2, DA3).

        Returns:
            The attributes, or None (the default) to report the library's defaults.
        """
        return None

    def render_hold(mut self, held: Bool):
        """React to the program pausing screen updates (synchronized output, mode 2026).

        Args:
            held: True when the hold starts, False when it ends. Calls come in pairs.
        """
        pass

    def reset(mut self):
        """React to the program performing a full reset (RIS, `ESC c`).

        The title and working directory are cleared without `title_changed`
        or `pwd_changed` calls, so update what you show for them here.
        `Terminal.reset` does not call this.
        """
        pass

    def resize_window(mut self, columns: Int, rows: Int):
        """React to the program asking for a new window size (XTWINOPS 8).

        Args:
            columns: The requested columns, or 0 to keep the current value.
            rows: The requested rows, or 0 to keep the current value.
        """
        pass

    def desktop_notification(mut self, title: String, body: String):
        """Show a desktop notification (OSC 9, OSC 777).

        Args:
            title: The title, empty if none.
            body: The body text.
        """
        pass

    def progress_report(mut self, state: GhosttyTerminalProgressState, progress: Optional[Int]):
        """Show a progress indicator (ConEmu OSC 9;4).

        Args:
            state: One of the `GHOSTTY_TERMINAL_PROGRESS_STATE_*` constants.
            progress: Percent complete, if given.
        """
        pass

    def program_status(mut self, status: ProgramStatus):
        """React to a program status report.

        Args:
            status: The report.
        """
        pass

    def semantic_prompt(mut self, event: SemanticPromptEvent):
        """React to a shell integration mark (OSC 133).

        Args:
            event: The mark.
        """
        pass

    def unknown_sequence(mut self, sequence: UnknownSequence):
        """Inspect a sequence the terminal does not support.

        Only called once `Terminal.set_unknown_sequence_max_bytes` is above 0.

        Args:
            sequence: The sequence.
        """
        pass

    def clipboard_write(mut self, request: ClipboardWrite) -> ClipboardWriteReply:
        """Write the clipboard for the program.

        Args:
            request: What to write and where.

        Returns:
            The outcome. The default denies the write.
        """
        return ClipboardWriteReply.denied()

    def clipboard_read(mut self, request: ClipboardRead) -> ClipboardReadReply:
        """Read the clipboard for the program. Requires `READS_CLIPBOARD = True`.

        Args:
            request: What to read.

        Returns:
            The contents, or a refusal. The default denies the read.
        """
        return ClipboardReadReply.denied()


# --- Plumbing between C and the trait ---


struct _EffectsContext[E: TerminalEffects]:
    """What the C callbacks receive as `userdata` during one terminal call.

    Parameters:
        E: The effects type.
    """

    var effects: Pointer[Self.E, MutUntrackedOrigin]
    """The caller's effects value."""
    var enquiry: String
    """Keeps the last ENQ answer alive while C reads it."""
    var xtversion: String
    """Keeps the last XTVERSION answer alive while C reads it."""

    def __init__(out self, mut effects: Self.E):
        """Point at an effects value.

        Args:
            effects: The effects value. It must outlive the context.
        """
        self.effects = Pointer(to=effects).unsafe_origin_cast[MutUntrackedOrigin]()
        self.enquiry = String()
        self.xtversion = String()


def _ctx[E: TerminalEffects](userdata: GhosttyUserdata) -> Pointer[_EffectsContext[E], MutUntrackedOrigin]:
    """Recover the context from a callback's `userdata`.

    Parameters:
        E: The effects type.

    Args:
        userdata: The non-NULL `userdata`.

    Returns:
        The context.
    """
    return userdata.unsafe_bitcast[_EffectsContext[E]]()


def _is_null(userdata: GhosttyUserdata) -> Bool:
    """Check for a NULL `userdata`, which means no effects value is attached.

    Args:
        userdata: The `userdata`.

    Returns:
        True if it is NULL.
    """
    return Int(userdata) == 0


def _at[T: AnyType](address: UInt) -> ImmutExternalPointer[T]:
    """Turn an address from a C struct field into a pointer.

    Parameters:
        T: The pointee type.

    Args:
        address: The address.

    Returns:
        The pointer.
    """
    return Pointer(to=address).unsafe_bitcast[ImmutExternalPointer[T]]()[]


def _str(value: GhosttyString[_]) -> String:
    """Copy a C string, replacing invalid UTF-8.

    Args:
        value: The string.

    Returns:
        An owned copy.
    """
    if value.len == 0:
        return String()
    return String(from_utf8_lossy=Span(unsafe_ptr=value.ptr, length=Int(value.len)))


def _bytes(value: GhosttyString[_]) -> List[UInt8]:
    """Copy the bytes of a C string.

    Args:
        value: The string.

    Returns:
        An owned copy.
    """
    if value.len == 0:
        return List[UInt8]()
    return List[UInt8](Span(unsafe_ptr=value.ptr, length=Int(value.len)))


def _terminal_string(terminal: GhosttyTerminal, data: GhosttyTerminalData) -> String:
    """Read a string from the terminal that invoked a callback.

    Args:
        terminal: The terminal handle.
        data: `GHOSTTY_TERMINAL_DATA_TITLE` or `GHOSTTY_TERMINAL_DATA_PWD`.

    Returns:
        A copy of the value, empty if it has none or could not be read.
    """
    var out = GhosttyExternalString.empty()
    var code = ghostty_terminal_get(terminal, data, _void(out))
    if code != 0:
        return String()
    return _str(out)


def _on_write_pty[
    E: TerminalEffects
](terminal: GhosttyTerminal, userdata: GhosttyUserdata, data: ImmutExternalPointer[UInt8], length: c_size_t) abi("C"):
    """C callback for `write_pty`.

    Parameters:
        E: The effects type.

    Args:
        terminal: The terminal.
        userdata: The context.
        data: The bytes.
        length: The number of bytes.
    """
    if _is_null(userdata) or length == 0:
        return
    _ctx[E](userdata)[].effects[].write_pty(Span(unsafe_ptr=data, length=Int(length)))


def _on_bell[E: TerminalEffects](terminal: GhosttyTerminal, userdata: GhosttyUserdata) abi("C"):
    """C callback for `bell`.

    Parameters:
        E: The effects type.

    Args:
        terminal: The terminal.
        userdata: The context.
    """
    if not _is_null(userdata):
        _ctx[E](userdata)[].effects[].bell()


def _on_title_changed[E: TerminalEffects](terminal: GhosttyTerminal, userdata: GhosttyUserdata) abi("C"):
    """C callback for `title_changed`.

    Parameters:
        E: The effects type.

    Args:
        terminal: The terminal.
        userdata: The context.
    """
    if not _is_null(userdata):
        _ctx[E](userdata)[].effects[].title_changed(_terminal_string(terminal, GHOSTTY_TERMINAL_DATA_TITLE))


def _on_pwd_changed[E: TerminalEffects](terminal: GhosttyTerminal, userdata: GhosttyUserdata) abi("C"):
    """C callback for `pwd_changed`.

    Parameters:
        E: The effects type.

    Args:
        terminal: The terminal.
        userdata: The context.
    """
    if not _is_null(userdata):
        _ctx[E](userdata)[].effects[].pwd_changed(_terminal_string(terminal, GHOSTTY_TERMINAL_DATA_PWD))


def _on_reset[E: TerminalEffects](terminal: GhosttyTerminal, userdata: GhosttyUserdata) abi("C"):
    """C callback for `reset`.

    Parameters:
        E: The effects type.

    Args:
        terminal: The terminal.
        userdata: The context.
    """
    if not _is_null(userdata):
        _ctx[E](userdata)[].effects[].reset()


def _on_enquiry[
    E: TerminalEffects
](terminal: GhosttyTerminal, userdata: GhosttyUserdata) abi("C") -> GhosttyExternalString:
    """C callback for `enquiry`.

    Parameters:
        E: The effects type.

    Args:
        terminal: The terminal.
        userdata: The context.

    Returns:
        The answer, kept alive by the context.
    """
    if _is_null(userdata):
        return GhosttyExternalString.empty()
    var ctx = _ctx[E](userdata)
    ctx[].enquiry = ctx[].effects[].enquiry()
    return _c_str(ctx[].enquiry).untracked()


def _on_xtversion[
    E: TerminalEffects
](terminal: GhosttyTerminal, userdata: GhosttyUserdata) abi("C") -> GhosttyExternalString:
    """C callback for `xtversion`.

    Parameters:
        E: The effects type.

    Args:
        terminal: The terminal.
        userdata: The context.

    Returns:
        The answer, kept alive by the context.
    """
    if _is_null(userdata):
        return GhosttyExternalString.empty()
    var ctx = _ctx[E](userdata)
    ctx[].xtversion = ctx[].effects[].xtversion()
    return _c_str(ctx[].xtversion).untracked()


def _on_size[
    E: TerminalEffects
](terminal: GhosttyTerminal, userdata: GhosttyUserdata, out_size: MutExternalPointer[GhosttySizeReportSize]) abi(
    "C"
) -> Bool:
    """C callback for `size`.

    Parameters:
        E: The effects type.

    Args:
        terminal: The terminal.
        userdata: The context.
        out_size: Receives the size.

    Returns:
        True if the size was filled in.
    """
    if _is_null(userdata):
        return False
    var size = _ctx[E](userdata)[].effects[].size()
    if not size:
        return False
    out_size[] = size.value()
    return True


def _on_color_scheme[
    E: TerminalEffects
](terminal: GhosttyTerminal, userdata: GhosttyUserdata, out_scheme: MutExternalPointer[GhosttyColorScheme]) abi(
    "C"
) -> Bool:
    """C callback for `color_scheme`.

    Parameters:
        E: The effects type.

    Args:
        terminal: The terminal.
        userdata: The context.
        out_scheme: Receives the scheme.

    Returns:
        True if the scheme was filled in.
    """
    if _is_null(userdata):
        return False
    var scheme = _ctx[E](userdata)[].effects[].color_scheme()
    if not scheme:
        return False
    out_scheme[] = scheme.value()
    return True


def _store[T: TrivialRegisterPassable](base: MutExternalPointer[UInt8], offset: Int, value: T):
    """Write a value into a C struct at a byte offset.

    Parameters:
        T: The field type.

    Args:
        base: The struct.
        offset: The field's byte offset.
        value: The value.
    """
    var address = UInt(Int(base)) + UInt(offset)
    Pointer(to=address).unsafe_bitcast[MutExternalPointer[T]]()[][] = value


def _on_device_attributes[
    E: TerminalEffects
](terminal: GhosttyTerminal, userdata: GhosttyUserdata, out_attrs: MutExternalPointer[UInt8]) abi("C") -> Bool:
    """C callback for `device_attributes`.

    Parameters:
        E: The effects type.

    Args:
        terminal: The terminal.
        userdata: The context.
        out_attrs: The zeroed C `GhosttyDeviceAttributes` to fill in.

    Returns:
        True if the attributes were filled in.
    """
    if _is_null(userdata):
        return False
    var attrs = _ctx[E](userdata)[].effects[].device_attributes()
    if not attrs:
        return False
    ref a = attrs.value()
    _store(out_attrs, GHOSTTY_DA_OFFSET_CONFORMANCE_LEVEL, a.conformance_level)
    var count = min(len(a.features), GHOSTTY_DA_MAX_FEATURES)
    for i in range(count):
        _store(out_attrs, GHOSTTY_DA_OFFSET_FEATURES + 2 * i, a.features[i])
    _store(out_attrs, GHOSTTY_DA_OFFSET_NUM_FEATURES, c_size_t(count))
    _store(out_attrs, GHOSTTY_DA_OFFSET_DEVICE_TYPE, a.device_type)
    _store(out_attrs, GHOSTTY_DA_OFFSET_FIRMWARE_VERSION, a.firmware_version)
    _store(out_attrs, GHOSTTY_DA_OFFSET_ROM_CARTRIDGE, a.rom_cartridge)
    _store(out_attrs, GHOSTTY_DA_OFFSET_UNIT_ID, a.unit_id)
    return True


def _on_render_hold[E: TerminalEffects](terminal: GhosttyTerminal, userdata: GhosttyUserdata, held: Bool) abi("C"):
    """C callback for `render_hold`.

    Parameters:
        E: The effects type.

    Args:
        terminal: The terminal.
        userdata: The context.
        held: Whether a hold starts.
    """
    if not _is_null(userdata):
        _ctx[E](userdata)[].effects[].render_hold(held)


def _on_resize_window[
    E: TerminalEffects
](
    terminal: GhosttyTerminal,
    userdata: GhosttyUserdata,
    request: ImmutExternalPointer[GhosttyTerminalResizeWindow],
) abi("C"):
    """C callback for `resize_window`.

    Parameters:
        E: The effects type.

    Args:
        terminal: The terminal.
        userdata: The context.
        request: The request.
    """
    if not _is_null(userdata):
        var r = request[]
        _ctx[E](userdata)[].effects[].resize_window(Int(r.columns), Int(r.rows))


def _on_desktop_notification[
    E: TerminalEffects
](
    terminal: GhosttyTerminal,
    userdata: GhosttyUserdata,
    notification: ImmutExternalPointer[GhosttyTerminalDesktopNotification],
) abi("C"):
    """C callback for `desktop_notification`.

    Parameters:
        E: The effects type.

    Args:
        terminal: The terminal.
        userdata: The context.
        notification: The notification.
    """
    if not _is_null(userdata):
        var n = notification[]
        _ctx[E](userdata)[].effects[].desktop_notification(_str(n.title), _str(n.body))


def _progress(value: Int8) -> Optional[Int]:
    """Convert a C progress percentage, where -1 means none.

    Args:
        value: The C value.

    Returns:
        The percentage, or None.
    """
    if value < 0:
        return None
    return Int(value)


def _on_progress_report[
    E: TerminalEffects
](
    terminal: GhosttyTerminal,
    userdata: GhosttyUserdata,
    report: ImmutExternalPointer[GhosttyTerminalProgressReport],
) abi("C"):
    """C callback for `progress_report`.

    Parameters:
        E: The effects type.

    Args:
        terminal: The terminal.
        userdata: The context.
        report: The report.
    """
    if not _is_null(userdata):
        var r = report[]
        _ctx[E](userdata)[].effects[].progress_report(r.state, _progress(r.progress))


def _on_program_status[
    E: TerminalEffects
](
    terminal: GhosttyTerminal,
    userdata: GhosttyUserdata,
    report: ImmutExternalPointer[GhosttyTerminalProgramStatus],
) abi("C"):
    """C callback for `program_status`.

    Parameters:
        E: The effects type.

    Args:
        terminal: The terminal.
        userdata: The context.
        report: The report.
    """
    if not _is_null(userdata):
        var r = report[]
        _ctx[E](userdata)[].effects[].program_status(
            ProgramStatus(
                r.state, r.kind, _progress(r.progress), _str(r.id), _str(r.app), _str(r.title), _str(r.message)
            )
        )


def _on_semantic_prompt[
    E: TerminalEffects
](
    terminal: GhosttyTerminal,
    userdata: GhosttyUserdata,
    event: ImmutExternalPointer[GhosttyTerminalSemanticPrompt],
) abi("C"):
    """C callback for `semantic_prompt`.

    Parameters:
        E: The effects type.

    Args:
        terminal: The terminal.
        userdata: The context.
        event: The mark.
    """
    if not _is_null(userdata):
        var e = event[]
        var exit_code = Optional[Int](Int(e.exit_code)) if e.has_exit_code != 0 else None
        _ctx[E](userdata)[].effects[].semantic_prompt(
            SemanticPromptEvent(e.kind, e.prompt_kind, exit_code, _str(e.command), _str(e.error))
        )


def _on_unknown_sequence[
    E: TerminalEffects
](
    terminal: GhosttyTerminal,
    userdata: GhosttyUserdata,
    sequence: ImmutExternalPointer[GhosttyTerminalUnknownSequence],
) abi("C"):
    """C callback for `unknown_sequence`.

    Parameters:
        E: The effects type.

    Args:
        terminal: The terminal.
        userdata: The context.
        sequence: The sequence.
    """
    if _is_null(userdata):
        return
    var tag = sequence[].tag
    var content: List[UInt8]
    var truncated: Bool
    if tag == GHOSTTY_TERMINAL_UNKNOWN_SEQUENCE_OSC:
        var osc = sequence[].value.unsafe_get[GhosttyTerminalUnknownOscSequence]()
        content = _bytes(osc.content)
        truncated = osc.truncated != 0
    elif tag == GHOSTTY_TERMINAL_UNKNOWN_SEQUENCE_APC:
        var apc = sequence[].value.unsafe_get[GhosttyTerminalUnknownStringSequence]()
        content = _bytes(apc.content)
        truncated = apc.truncated != 0
    else:
        # A kind added by a newer library, with a payload these bindings cannot read.
        return
    _ctx[E](userdata)[].effects[].unknown_sequence(UnknownSequence(tag, content^, truncated))


def _on_clipboard_write[
    E: TerminalEffects
](terminal: GhosttyTerminal, userdata: GhosttyUserdata, request: ImmutExternalPointer[GhosttyClipboardWrite]) abi("C"):
    """C callback for `clipboard_write`. Not replying denies the write.

    Parameters:
        E: The effects type.

    Args:
        terminal: The terminal.
        userdata: The context.
        request: The request.
    """
    if _is_null(userdata):
        return
    var w = request[]
    var contents = List[ClipboardContent](capacity=Int(w.contents_len))
    var items = _at[GhosttyClipboardContent](w.contents)
    for i in range(Int(w.contents_len)):
        var item = items[unsafe_offset=i]
        contents.append(ClipboardContent(_str(item.mime), _bytes(item.data)))
    var reply = (
        _ctx[E](userdata)[]
        .effects[]
        .clipboard_write(ClipboardWrite(w.location, contents^, _str(w.name), w.granted != 0, w.can_remember != 0))
    )
    var c_reply = GhosttyClipboardWriteReply(c_size_t(16), reply.result, UInt8(1) if reply.remember else UInt8(0), 0, 0)
    # The C type has untracked arguments. Restore the origin of `c_reply`, so its contents reach C.
    var answer = rebind[
        def(
            ImmutExternalPointer[GhosttyClipboardWrite], Pointer[GhosttyClipboardWriteReply, origin_of(c_reply)]
        ) abi("C") thin -> NoneType
    ](w.reply)
    answer(request, Pointer(to=c_reply))


def _on_clipboard_read[
    E: TerminalEffects
](terminal: GhosttyTerminal, userdata: GhosttyUserdata, request: ImmutExternalPointer[GhosttyClipboardRead]) abi("C"):
    """C callback for `clipboard_read`. Not replying answers with an empty clipboard.

    Parameters:
        E: The effects type.

    Args:
        terminal: The terminal.
        userdata: The context.
        request: The request.
    """
    if _is_null(userdata):
        return
    var r = request[]
    var mimes = List[String](capacity=Int(r.mimes_len))
    var names = _at[GhosttyExternalString](r.mimes)
    for i in range(Int(r.mimes_len)):
        mimes.append(_str(names[unsafe_offset=i]))
    var reply = (
        _ctx[E](userdata)[]
        .effects[]
        .clipboard_read(
            ClipboardRead(r.location, mimes^, r.list != 0, _str(r.name), r.granted != 0, r.can_remember != 0)
        )
    )
    # Borrowed C views of the reply. `views` ties the lists and the bytes in `reply` to the call below.
    var contents = List[GhosttyClipboardContent](capacity=len(reply.contents))
    for ref content in reply.contents:
        contents.append(GhosttyClipboardContent(_c_str(content.mime).untracked(), _c_bytes(content.data).untracked()))
    var available = List[GhosttyExternalString](capacity=len(reply.available))
    for ref mime in reply.available:
        available.append(_c_str(mime).untracked())
    comptime views = ImmOrigin(origin_of(contents, available, reply))
    var c_reply = GhosttyClipboardReadReply[views](
        c_size_t(56),
        reply.result,
        0,
        Optional(contents.unsafe_ptr().as_imm().unsafe_origin_cast[views]()) if len(contents) > 0 else None,
        c_size_t(len(contents)),
        Optional(available.unsafe_ptr().as_imm().unsafe_origin_cast[views]()) if len(available) > 0 else None,
        c_size_t(len(available)),
        UInt8(1) if reply.remember else UInt8(0),
        0,
        0,
        0,
    )
    # The C type has untracked arguments. Restore the origin of `c_reply`, so its contents reach C.
    var answer = rebind[
        def(
            ImmutExternalPointer[GhosttyClipboardRead], Pointer[GhosttyClipboardReadReply[views], origin_of(c_reply)]
        ) abi("C") thin -> NoneType
    ](r.reply)
    answer(request, Pointer(to=c_reply))


def _fn_ptr[F: TrivialRegisterPassable](f: F) -> Optional[ImmutExternalPointer[NoneType]]:
    """Get a C function pointer as the `const void*` value `ghostty_terminal_set` takes.

    Parameters:
        F: The `def(...) abi("C") thin` type.

    Args:
        f: The function.

    Returns:
        Its address.
    """
    var value = f
    return Pointer(to=value).unsafe_bitcast[ImmutExternalPointer[NoneType]]()[]


def _effects_id[E: TerminalEffects]() -> UInt:
    """Identify an effects type by the address of its `write_pty` callback.

    Parameters:
        E: The effects type.

    Returns:
        A nonzero value unique to `E`.
    """
    var f: GhosttyTerminalWritePtyFn = _on_write_pty[E]
    return Pointer(to=f).unsafe_bitcast[UInt]()[]


def _set(
    terminal: MutPointer[NoneType, _], option: GhosttyTerminalOption, value: Optional[ImmutExternalPointer[NoneType]]
) raises:
    """Set a terminal option to a pointer value.

    Args:
        terminal: The terminal.
        option: The option.
        value: The pointer, or None to clear the option.

    Raises:
        Error: If the library rejected it.
    """
    _check(ghostty_terminal_set(terminal, option, value), "ghostty_terminal_set")


def _register[E: TerminalEffects](terminal: MutPointer[NoneType, _]) raises:
    """Install the C callbacks for an effects type.

    Parameters:
        E: The effects type.

    Args:
        terminal: The terminal.

    Raises:
        Error: If the library rejected a callback.
    """
    var write_pty: GhosttyTerminalWritePtyFn = _on_write_pty[E]
    var bell: GhosttyTerminalNotifyFn = _on_bell[E]
    var title_changed: GhosttyTerminalNotifyFn = _on_title_changed[E]
    var pwd_changed: GhosttyTerminalNotifyFn = _on_pwd_changed[E]
    var reset: GhosttyTerminalNotifyFn = _on_reset[E]
    var enquiry: GhosttyTerminalStringFn = _on_enquiry[E]
    var xtversion: GhosttyTerminalStringFn = _on_xtversion[E]
    var size: GhosttyTerminalSizeFn = _on_size[E]
    var color_scheme: GhosttyTerminalColorSchemeFn = _on_color_scheme[E]
    var device_attributes: GhosttyTerminalDeviceAttributesFn = _on_device_attributes[E]
    var render_hold: GhosttyTerminalRenderHoldFn = _on_render_hold[E]
    var resize_window: GhosttyTerminalResizeWindowFn = _on_resize_window[E]
    var notification: GhosttyTerminalDesktopNotificationFn = _on_desktop_notification[E]
    var progress: GhosttyTerminalProgressReportFn = _on_progress_report[E]
    var status: GhosttyTerminalProgramStatusFn = _on_program_status[E]
    var prompt: GhosttyTerminalSemanticPromptFn = _on_semantic_prompt[E]
    var unknown: GhosttyTerminalUnknownSequenceFn = _on_unknown_sequence[E]
    var clipboard_write: GhosttyTerminalClipboardWriteFn = _on_clipboard_write[E]
    _set(terminal, GHOSTTY_TERMINAL_OPT_WRITE_PTY, _fn_ptr(write_pty))
    _set(terminal, GHOSTTY_TERMINAL_OPT_BELL, _fn_ptr(bell))
    _set(terminal, GHOSTTY_TERMINAL_OPT_TITLE_CHANGED, _fn_ptr(title_changed))
    _set(terminal, GHOSTTY_TERMINAL_OPT_PWD_CHANGED, _fn_ptr(pwd_changed))
    _set(terminal, GHOSTTY_TERMINAL_OPT_RESET, _fn_ptr(reset))
    _set(terminal, GHOSTTY_TERMINAL_OPT_ENQUIRY, _fn_ptr(enquiry))
    _set(terminal, GHOSTTY_TERMINAL_OPT_XTVERSION, _fn_ptr(xtversion))
    _set(terminal, GHOSTTY_TERMINAL_OPT_SIZE, _fn_ptr(size))
    _set(terminal, GHOSTTY_TERMINAL_OPT_COLOR_SCHEME, _fn_ptr(color_scheme))
    _set(terminal, GHOSTTY_TERMINAL_OPT_DEVICE_ATTRIBUTES, _fn_ptr(device_attributes))
    _set(terminal, GHOSTTY_TERMINAL_OPT_RENDER_HOLD, _fn_ptr(render_hold))
    _set(terminal, GHOSTTY_TERMINAL_OPT_RESIZE_WINDOW, _fn_ptr(resize_window))
    _set(terminal, GHOSTTY_TERMINAL_OPT_DESKTOP_NOTIFICATION, _fn_ptr(notification))
    _set(terminal, GHOSTTY_TERMINAL_OPT_PROGRESS_REPORT, _fn_ptr(progress))
    _set(terminal, GHOSTTY_TERMINAL_OPT_PROGRAM_STATUS, _fn_ptr(status))
    _set(terminal, GHOSTTY_TERMINAL_OPT_SEMANTIC_PROMPT, _fn_ptr(prompt))
    _set(terminal, GHOSTTY_TERMINAL_OPT_UNKNOWN_SEQUENCE, _fn_ptr(unknown))
    _set(terminal, GHOSTTY_TERMINAL_OPT_CLIPBOARD_WRITE, _fn_ptr(clipboard_write))
    comptime if E.READS_CLIPBOARD:
        var clipboard_read: GhosttyTerminalClipboardReadFn = _on_clipboard_read[E]
        _set(terminal, GHOSTTY_TERMINAL_OPT_CLIPBOARD_READ, _fn_ptr(clipboard_read))
    else:
        _set(terminal, GHOSTTY_TERMINAL_OPT_CLIPBOARD_READ, None)


def _unregister(terminal: MutPointer[NoneType, _]):
    """Remove every callback `_register` installed, and the `userdata`.

    Clearing an option cannot fail for a valid terminal, so results are ignored.

    Args:
        terminal: The terminal.
    """
    var options: List[GhosttyTerminalOption] = [
        GHOSTTY_TERMINAL_OPT_WRITE_PTY,
        GHOSTTY_TERMINAL_OPT_BELL,
        GHOSTTY_TERMINAL_OPT_TITLE_CHANGED,
        GHOSTTY_TERMINAL_OPT_PWD_CHANGED,
        GHOSTTY_TERMINAL_OPT_RESET,
        GHOSTTY_TERMINAL_OPT_ENQUIRY,
        GHOSTTY_TERMINAL_OPT_XTVERSION,
        GHOSTTY_TERMINAL_OPT_SIZE,
        GHOSTTY_TERMINAL_OPT_COLOR_SCHEME,
        GHOSTTY_TERMINAL_OPT_DEVICE_ATTRIBUTES,
        GHOSTTY_TERMINAL_OPT_RENDER_HOLD,
        GHOSTTY_TERMINAL_OPT_RESIZE_WINDOW,
        GHOSTTY_TERMINAL_OPT_DESKTOP_NOTIFICATION,
        GHOSTTY_TERMINAL_OPT_PROGRESS_REPORT,
        GHOSTTY_TERMINAL_OPT_PROGRAM_STATUS,
        GHOSTTY_TERMINAL_OPT_SEMANTIC_PROMPT,
        GHOSTTY_TERMINAL_OPT_UNKNOWN_SEQUENCE,
        GHOSTTY_TERMINAL_OPT_CLIPBOARD_WRITE,
        GHOSTTY_TERMINAL_OPT_CLIPBOARD_READ,
        GHOSTTY_TERMINAL_OPT_USERDATA,
    ]
    for option in options:
        _ = ghostty_terminal_set(terminal, option, _NULL)


def _attach[E: TerminalEffects](terminal: MutPointer[NoneType, _], mut ctx: _EffectsContext[E]) raises:
    """Point the callbacks at a context for the duration of one call.

    Parameters:
        E: The effects type.

    Args:
        terminal: The terminal.
        ctx: The context. Keep it alive until `_detach`.

    Raises:
        Error: If the library rejected the `userdata`.
    """
    var address = Pointer(to=ctx).unsafe_origin_cast[MutUntrackedOrigin]().unsafe_bitcast[NoneType]()
    _set(terminal, GHOSTTY_TERMINAL_OPT_USERDATA, address.as_imm().unsafe_origin_cast[ImmUntrackedOrigin]())


def _detach(terminal: MutPointer[NoneType, _]):
    """Clear the `userdata`, so callbacks outside an effects call do nothing.

    Args:
        terminal: The terminal.
    """
    _ = ghostty_terminal_set(terminal, GHOSTTY_TERMINAL_OPT_USERDATA, _NULL)


# --- Paste ---


@fieldwise_init
struct _PasteSource(TrivialRegisterPassable):
    """The text a paste reads, as the `userdata` of `_on_paste_read`."""

    var ptr: ImmutExternalPointer[UInt8]
    """The text bytes."""
    var len: c_size_t
    """The number of bytes."""


def _on_paste_read(
    userdata: GhosttyUserdata, mime: GhosttyExternalString, writer: GhosttyWriter[MutUntrackedOrigin]
) abi("C") -> Bool:
    """C `GhosttyMimeReaderFn` that hands the paste text to the library.

    Args:
        userdata: The `_PasteSource`.
        mime: The MIME type asked for; always `text/plain` here.
        writer: Where to write the data.

    Returns:
        Whether the writer accepted the data.
    """
    var source = userdata.unsafe_bitcast[_PasteSource]()[]
    return writer.write(writer.userdata, source.ptr, source.len)


def _paste(
    terminal: MutPointer[NoneType, _],
    text: StringSpan,
    location: GhosttyClipboardLocation,
    source: GhosttyPasteSource,
    allow_unsafe: Bool,
) raises -> Bool:
    """Run `ghostty_terminal_paste` with plain text. Callbacks must be attached.

    Args:
        terminal: The terminal.
        text: The text.
        location: The clipboard it came from.
        source: Why the paste happened.
        allow_unsafe: Paste text that could inject commands.

    Returns:
        True if anything was written to the pty.

    Raises:
        Error: If the text was rejected as unsafe, or the paste failed.
    """
    var mime = String("text/plain")
    var mimes: List[GhosttyExternalString] = [_c_str(mime).untracked()]
    var data = _PasteSource(
        text.unsafe_ptr().as_imm().unsafe_origin_cast[ImmUntrackedOrigin](), c_size_t(text.byte_length())
    )
    # Ties everything the request points to, directly or not, to the call below.
    comptime sources = ImmOrigin(origin_of(mimes, mime, data, text.origin))
    var request = GhosttyPaste[sources](
        c_size_t(56),
        location,
        source,
        Optional(mimes.unsafe_ptr().as_imm().unsafe_origin_cast[sources]()),
        c_size_t(len(mimes)),
        GhosttyMimeReader[sources](_on_paste_read, _void(data).as_imm().unsafe_origin_cast[sources]()),
        UInt8(1) if allow_unsafe else UInt8(0),
        0,
        0,
        0,
    )
    var pasted = UInt8(0)
    var code = ghostty_terminal_paste(terminal, Pointer(to=request), Pointer(to=pasted))
    if code == GHOSTTY_REJECTED:
        raise Error("paste rejected: the text could run commands; confirm with the user, then pass allow_unsafe=True")
    _check(code, "ghostty_terminal_paste")
    return pasted != 0
