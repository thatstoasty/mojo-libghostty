"""A terminal emulator, and formatters that turn its screen into text, VT or HTML."""

from std.ffi import c_size_t

from libghostty_mojo.allocator import CustomAllocator, _handle
from libghostty_mojo._ptr import _Out
from libghostty_mojo.c.api import ghostty_ffi
from libghostty_mojo.c.bindings import _check
from libghostty_mojo.c.effects import (
    GHOSTTY_CLIPBOARD_LOCATION_STANDARD,
    GHOSTTY_PASTE_SOURCE_CLIPBOARD,
    GhosttyClipboardLocation,
    GhosttyPasteSource,
    GhosttyUserdata,
    GhosttyWriter,
)
from libghostty_mojo.effects import (
    TerminalEffects,
    _attach,
    _detach,
    _effects_id,
    _EffectsContext,
    _paste,
    _register,
    _unregister,
)
from libghostty_mojo.c.modes import GhosttyMode
from libghostty_mojo.c.selection import GhosttySelection
from libghostty_mojo.c.kitty_graphics import GhosttyKittyGraphics
from libghostty_mojo.c.terminal import (
    GHOSTTY_TERMINAL_BOUNDARY_GROUND,
    GhosttyTerminalBoundary,
    GhosttyTerminalStringEnd,
    GhosttyTerminalStringIntroducer,
    GhosttyTerminalStringKind,
    GhosttyTerminalWriteStop,
    GHOSTTY_TERMINAL_OPT_UNKNOWN_MAX_BYTES,
    GHOSTTY_TERMINAL_DATA_KITTY_GRAPHICS,
    GHOSTTY_TERMINAL_DATA_KITTY_IMAGE_MEDIUM_FILE,
    GHOSTTY_TERMINAL_DATA_KITTY_IMAGE_MEDIUM_SHARED_MEM,
    GHOSTTY_TERMINAL_DATA_KITTY_IMAGE_MEDIUM_TEMP_FILE,
    GHOSTTY_TERMINAL_DATA_KITTY_IMAGE_STORAGE_LIMIT,
    GHOSTTY_TERMINAL_OPT_APC_MAX_BYTES_KITTY,
    GHOSTTY_TERMINAL_OPT_KITTY_IMAGE_MEDIUM_FILE,
    GHOSTTY_TERMINAL_OPT_KITTY_IMAGE_MEDIUM_SHARED_MEM,
    GHOSTTY_TERMINAL_OPT_KITTY_IMAGE_MEDIUM_TEMP_FILE,
    GHOSTTY_TERMINAL_OPT_KITTY_IMAGE_STORAGE_LIMIT,
    GHOSTTY_FORMATTER_FORMAT_HTML,
    GHOSTTY_FORMATTER_FORMAT_PLAIN,
    GHOSTTY_FORMATTER_FORMAT_VT,
    GHOSTTY_FORMATTER_OPT_EMIT,
    GHOSTTY_FORMATTER_OPT_EXTRAS,
    GHOSTTY_FORMATTER_OPT_SELECTION,
    GHOSTTY_FORMATTER_OPT_TRIM,
    GHOSTTY_FORMATTER_OPT_UNWRAP,
    GHOSTTY_TERMINAL_COMPRESSION_MODE_FULL,
    GHOSTTY_TERMINAL_COMPRESSION_MODE_INCREMENTAL,
    GHOSTTY_TERMINAL_DATA_ACTIVE_SCREEN,
    GHOSTTY_TERMINAL_DATA_COLOR_BACKGROUND,
    GHOSTTY_TERMINAL_DATA_COLOR_FOREGROUND,
    GHOSTTY_TERMINAL_DATA_COLS,
    GHOSTTY_TERMINAL_DATA_CONTINUATION_MAX_BYTES,
    GHOSTTY_TERMINAL_DATA_CURSOR_AT_PROMPT,
    GHOSTTY_TERMINAL_DATA_CURSOR_PENDING_WRAP,
    GHOSTTY_TERMINAL_DATA_CURSOR_VISIBLE,
    GHOSTTY_TERMINAL_DATA_CURSOR_X,
    GHOSTTY_TERMINAL_DATA_CURSOR_Y,
    GHOSTTY_TERMINAL_DATA_HEIGHT_PX,
    GHOSTTY_TERMINAL_DATA_MODE,
    GHOSTTY_TERMINAL_DATA_PWD,
    GHOSTTY_TERMINAL_DATA_ROWS,
    GHOSTTY_TERMINAL_DATA_SCROLLBACK_MAX_LINES,
    GHOSTTY_TERMINAL_DATA_SCROLLBACK_ROWS,
    GHOSTTY_TERMINAL_DATA_SCROLLBAR,
    GHOSTTY_TERMINAL_DATA_TITLE,
    GHOSTTY_TERMINAL_DATA_TOTAL_ROWS,
    GHOSTTY_TERMINAL_DATA_VIEWPORT_ACTIVE,
    GHOSTTY_TERMINAL_DATA_VT_GROUND,
    GHOSTTY_TERMINAL_DATA_WIDTH_PX,
    GHOSTTY_TERMINAL_OPT_COLOR_BACKGROUND,
    GHOSTTY_TERMINAL_OPT_COLOR_FOREGROUND,
    GHOSTTY_TERMINAL_OPT_CONTINUATION_MAX_BYTES,
    GHOSTTY_TERMINAL_OPT_MODE,
    GHOSTTY_TERMINAL_OPT_PWD,
    GHOSTTY_TERMINAL_OPT_SCROLLBACK_MAX_LINES,
    GHOSTTY_TERMINAL_OPT_TITLE,
    GHOSTTY_TERMINAL_SCREEN_ALTERNATE,
    GHOSTTY_TERMINAL_SCROLL_VIEWPORT_BOTTOM,
    GHOSTTY_TERMINAL_SCROLL_VIEWPORT_DELTA,
    GHOSTTY_TERMINAL_SCROLL_VIEWPORT_ROW,
    GHOSTTY_TERMINAL_SCROLL_VIEWPORT_TOP,
    GhosttyFormatter,
    GhosttyFormatterExtras,
    GhosttyFormatterFormat,
    GhosttyFormatterOption,
    GhosttyTerminal,
    GhosttyTerminalCompressionMode,
    GhosttyTerminalCompressionResult,
    GhosttyTerminalData,
    GhosttyTerminalModeConfig,
    GhosttyTerminalOption,
    GhosttyTerminalScreen,
    GhosttyTerminalScrollbar,
    GhosttyTerminalScrollViewport,
)
from libghostty_mojo.c.types import (
    GHOSTTY_NO_VALUE,
    GHOSTTY_SUCCESS,
    GHOSTTY_OUT_OF_SPACE,
    GhosttyColorRgb,
    GhosttyResult,
    GhosttyString,
    ImmutExternalPointer,
    MutExternalPointer,
)


def _as_u16(value: Int, name: StaticString) raises -> UInt16:
    """Convert a cell count to the C `uint16_t`, rejecting values that do not fit.

    Args:
        value: The value to convert.
        name: The argument name, used in the error message.

    Returns:
        The value as a `UInt16`.

    Raises:
        Error: If `value` is not between 1 and 65535.
    """
    if value < 1 or value > 65535:
        raise Error(t"{name} must be between 1 and 65535, got {value}")
    return UInt16(value)


def _continuation_buf(
    handle: GhosttyTerminal, buf: MutExternalPointer[UInt8], buf_len: c_size_t, out_written: MutExternalPointer[c_size_t]
) -> GhosttyResult:
    """Adapter giving `terminal_continuation_buf` the shape `_read_buffer` expects.

    Args:
        handle: The terminal.
        buf: The buffer to write into.
        buf_len: The size of `buf`.
        out_written: Receives the bytes written or needed.

    Returns:
        The result code.
    """
    return ghostty_ffi()[].terminal_continuation_buf(handle, buf, buf_len, out_written)


trait ByteWriter:
    """Receives bytes as they are produced, for example to stream them to a file.

    `Formatter.format_to` and `encode_snapshot_to` take one.
    """

    def write_bytes(mut self, data: Span[UInt8, _]) -> Bool:
        """Take the next bytes.

        Args:
            data: The bytes, valid only during the call.

        Returns:
            True if all of them were accepted; False stops the producer with an error.
        """
        ...


struct _ListWriter(ByteWriter):
    """Collects bytes in memory."""

    var bytes: List[UInt8]
    """The bytes so far."""

    def __init__(out self):
        """Start empty."""
        self.bytes = []

    def write_bytes(mut self, data: Span[UInt8, _]) -> Bool:
        """Append bytes.

        Args:
            data: The bytes.

        Returns:
            Always True.
        """
        self.bytes.extend(data)
        return True

    def into_bytes(deinit self) -> List[UInt8]:
        """Give up the collected bytes.

        Returns:
            The bytes.
        """
        return self.bytes^


comptime _WriteFn = def(GhosttyUserdata, Optional[ImmutExternalPointer[UInt8]], c_size_t) abi("C") thin -> Bool
"""The `GhosttyWriterFn` shape, with a nullable data pointer."""


def _on_write[
    W: ByteWriter
](userdata: GhosttyUserdata, data: Optional[ImmutExternalPointer[UInt8]], length: c_size_t) abi("C") -> Bool:
    """C writer callback that hands bytes to a `ByteWriter`.

    Parameters:
        W: The writer type.

    Args:
        userdata: The writer.
        data: The bytes.
        length: How many there are.

    Returns:
        Whether the writer accepted them.
    """
    if length == 0 or not data:
        return True
    return userdata.unsafe_bitcast[W]()[].write_bytes(Span(unsafe_ptr=data.value(), length=Int(length)))


def _writer[W: ByteWriter](mut writer: W) -> GhosttyWriter:
    """Make a C writer that passes bytes to `writer`.

    Parameters:
        W: The writer type.

    Args:
        writer: The writer. It must outlive every use of the result.

    Returns:
        The C writer.
    """
    var write: _WriteFn = _on_write[W]
    return GhosttyWriter(Pointer(to=write).unsafe_bitcast[UInt]()[], UInt(Int(Pointer(to=writer))))


def _read_buffer[
    fill: def(
        MutExternalPointer[NoneType], MutExternalPointer[UInt8], c_size_t, MutExternalPointer[c_size_t]
    ) thin -> GhosttyResult
](handle: MutExternalPointer[NoneType]) raises -> List[UInt8]:
    """Run a C "write into a caller buffer" call, growing the buffer until the output fits.

    Parameters:
        fill: The call. It reports a too-small buffer as `GHOSTTY_OUT_OF_SPACE`
            with the size needed in `out_written`.

    Args:
        handle: The handle to pass to `fill`.

    Returns:
        The bytes written.

    Raises:
        Error: If the call failed for any reason other than a small buffer.
    """
    var buf = List[UInt8](length=256, fill=0)
    while True:
        var written = _Out(c_size_t(0))
        var code = fill(
            handle,
            buf.unsafe_ptr().unsafe_origin_cast[MutUntrackedOrigin](),
            c_size_t(len(buf)),
            written.ptr(),
        )
        if code == GHOSTTY_OUT_OF_SPACE and Int(written.value()) > len(buf):
            buf = List[UInt8](length=Int(written.value()), fill=0)
            continue
        _check(code, "write into buffer")
        buf.resize(Int(written.value()), 0)
        return buf^


@fieldwise_init
struct WriteStop(ImplicitlyCopyable, Writable):
    """Where `Terminal.write_until` stopped, and why.

    `kind`, `introducer`, `end` and `byte` only mean something for the
    boundaries in `reached` that they belong to; check `reached` first.
    """

    var consumed: Int
    """Input bytes the terminal processed, including the byte that reached the boundary.
    Write the rest in your next call."""
    var reached: GhosttyTerminalBoundary
    """The `GHOSTTY_TERMINAL_BOUNDARY_*` flags reached; 0 if the input ran out first."""
    var kind: GhosttyTerminalStringKind
    """For a START or END flag: `GHOSTTY_TERMINAL_STRING_KIND_APC`, `_DCS` or `_OSC`.
    When one byte ends a string and starts another, the kind that ended."""
    var introducer: GhosttyTerminalStringIntroducer
    """For a START flag: `GHOSTTY_TERMINAL_STRING_INTRODUCER_ESC` or `_C1`."""
    var end: GhosttyTerminalStringEnd
    """For an END flag: one of the `GHOSTTY_TERMINAL_STRING_END_*` constants."""
    var byte: UInt8
    """For a START or END flag: the byte that started or ended the string, such as `]` or BEL."""

    def stopped(self) -> Bool:
        """Check whether a boundary was reached before the input ran out.

        Returns:
            True if `reached` has any flag.
        """
        return self.reached != 0

    def reached_any(self, boundaries: GhosttyTerminalBoundary) -> Bool:
        """Check whether the stop reached any of `boundaries`.

        Args:
            boundaries: `GHOSTTY_TERMINAL_BOUNDARY_*` flags.

        Returns:
            True if `reached` shares a flag with `boundaries`.
        """
        return (self.reached & boundaries) != 0


struct Terminal(Movable):
    """A terminal emulator: feed it VT-encoded output, then inspect its state.

    The terminal starts on the primary screen with Ghostty's default
    scrollback limits. Escape sequences that need a reply (device status
    reports, mode queries) and requests such as the bell or a clipboard
    write are ignored unless you pass a `TerminalEffects` value to `write`,
    `write_bytes`, `paste`, `reset` or `resize`; see
    `libghostty_mojo.effects`.

    ```mojo
    from libghostty_mojo import Terminal

    def main() raises:
        var term = Terminal(cols=80, rows=24)
        term.write("hello\\r\\n\\x1b[1mworld\\x1b[0m")
        print(term.plain_text())     # hello\\nworld
        print(term.cursor_y())       # 1
    ```
    """

    var _ptr: GhosttyTerminal
    """The underlying terminal handle."""
    var _effects_id: UInt
    """Which effects type's callbacks are installed, or 0 for none."""
    var _allocator: Optional[CustomAllocator]
    """The allocator this object and what it creates use, or None for the library's default. Holding it keeps it alive."""

    def __init__(out self, cols: Int, rows: Int, *, var allocator: Optional[CustomAllocator] = None) raises:
        """Create a terminal.

        Args:
            cols: Width in cells, 1-65535.
            rows: Height in cells, 1-65535.
            allocator: The allocator for this object and what it creates, or None for the library's default.

        Raises:
            Error: If the size is out of range or the terminal could not be created.
        """
        self._ptr = ghostty_ffi()[].terminal_new(_as_u16(cols, "cols"), _as_u16(rows, "rows"), _handle(allocator))
        self._effects_id = 0
        self._allocator = allocator^

    @doc_hidden
    def __init__(out self, *, unsafe_handle: GhosttyTerminal, var allocator: Optional[CustomAllocator] = None):
        """Take ownership of a terminal handle the library created, such as a restored snapshot.

        Args:
            unsafe_handle: The handle. This value frees it.
            allocator: The allocator the handle was created with, kept alive with it.
        """
        self._ptr = unsafe_handle
        self._effects_id = 0
        self._allocator = allocator^

    def __deinit__(deinit self):
        """Free the terminal."""
        ghostty_ffi()[].terminal_free(self._ptr)
        # Last: freeing above may call into the allocator, and Mojo would
        # otherwise destroy this unused field before the body runs.
        _ = self._allocator^

    # --- Input ---
    def write(mut self, data: StringSpan):
        """Feed VT-encoded text, such as a program's output, to the terminal.

        Malformed input never fails: the terminal is built to accept untrusted
        bytes and keeps its state consistent.

        Args:
            data: The text, which may contain escape sequences.
        """
        self.write_bytes(data.as_bytes())

    def write_bytes(mut self, data: Span[UInt8, _]):
        """Feed raw VT-encoded bytes to the terminal.

        The bytes do not need to end on a sequence or UTF-8 boundary; the
        parser carries partial input over to the next write.

        Args:
            data: The bytes.
        """
        self._no_effects()
        if len(data) == 0:
            return
        ghostty_ffi()[].terminal_vt_write(
            self._ptr,
            data.unsafe_ptr().as_imm().unsafe_origin_cast[ImmUntrackedOrigin](),
            c_size_t(len(data)),
        )

    def reset(mut self):
        """Perform a full reset (RIS): modes, scrollback and contents. The size is kept."""
        self._no_effects()
        ghostty_ffi()[].terminal_reset(self._ptr)

    def resize(mut self, cols: Int, rows: Int, cell_width_px: Int = 0, cell_height_px: Int = 0) raises:
        """Resize the terminal. The primary screen reflows if wraparound is on.

        Args:
            cols: New width in cells, 1-65535.
            rows: New height in cells, 1-65535.
            cell_width_px: Width of one cell in pixels, used by image protocols and size reports.
            cell_height_px: Height of one cell in pixels.

        Raises:
            Error: If the size is out of range or the resize failed.
        """
        self._no_effects()
        self._resize(cols, rows, cell_width_px, cell_height_px)

    def _resize(mut self, cols: Int, rows: Int, cell_width_px: Int, cell_height_px: Int) raises:
        """Resize without changing which effects are attached.

        Args:
            cols: New width in cells, 1-65535.
            rows: New height in cells, 1-65535.
            cell_width_px: Width of one cell in pixels.
            cell_height_px: Height of one cell in pixels.

        Raises:
            Error: If the size is out of range or the resize failed.
        """
        if cell_width_px < 0 or cell_height_px < 0:
            raise Error("cell pixel sizes must not be negative")
        var code = ghostty_ffi()[].terminal_resize(
            self._ptr,
            _as_u16(cols, "cols"),
            _as_u16(rows, "rows"),
            UInt32(cell_width_px),
            UInt32(cell_height_px),
        )
        _check(code, "ghostty_terminal_resize")

    # --- Effects ---

    def _use_effects[E: TerminalEffects](mut self) raises:
        """Install the callbacks for an effects type, unless they already are.

        Parameters:
            E: The effects type.

        Raises:
            Error: If the library rejected a callback.
        """
        var id = _effects_id[E]()
        if self._effects_id != id:
            _register[E](self._ptr)
            self._effects_id = id

    def _no_effects(mut self):
        """Remove installed callbacks, so the terminal behaves as if it had none."""
        if self._effects_id != 0:
            _unregister(self._ptr)
            self._effects_id = 0

    def write[E: TerminalEffects](mut self, data: StringSpan, mut effects: E) raises:
        """Feed VT-encoded text to the terminal, sending what the program asks for to `effects`.

        Parameters:
            E: The effects type.

        Args:
            data: The text, which may contain escape sequences.
            effects: Receives replies to send to the program, the bell, title
                changes, clipboard requests and the other effects.

        Raises:
            Error: If the callbacks could not be installed.
        """
        self.write_bytes(data.as_bytes(), effects)

    def write_bytes[E: TerminalEffects](mut self, data: Span[UInt8, _], mut effects: E) raises:
        """Feed raw VT-encoded bytes to the terminal, sending what the program asks for to `effects`.

        Parameters:
            E: The effects type.

        Args:
            data: The bytes.
            effects: Receives the effects.

        Raises:
            Error: If the callbacks could not be installed.
        """
        self._use_effects[E]()
        if len(data) == 0:
            return
        var ctx = _EffectsContext[E](effects)
        _attach(self._ptr, ctx)
        ghostty_ffi()[].terminal_vt_write(
            self._ptr,
            data.unsafe_ptr().as_imm().unsafe_origin_cast[ImmUntrackedOrigin](),
            c_size_t(len(data)),
        )
        _detach(self._ptr)
        _ = ctx^

    # --- Writing until a boundary ---

    def _write_until(mut self, data: Span[UInt8, _], boundaries: GhosttyTerminalBoundary) raises -> WriteStop:
        """Run `ghostty_terminal_vt_write_until` with whatever effects are attached.

        Args:
            data: The bytes.
            boundaries: Where to stop.

        Returns:
            Where it stopped.

        Raises:
            Error: If `boundaries` is 0 or has undefined flags.
        """
        if boundaries == 0:
            raise Error("write_until needs at least one boundary")
        var stop = _Out(GhosttyTerminalWriteStop.empty())
        var bytes = Optional(data.unsafe_ptr().as_imm().unsafe_origin_cast[ImmUntrackedOrigin]()) if len(data) > 0 else None
        var code = ghostty_ffi()[].terminal_vt_write_until(self._ptr, bytes, c_size_t(len(data)), boundaries, stop.ptr())
        if code != GHOSTTY_NO_VALUE:
            _check(code, "ghostty_terminal_vt_write_until")
        var raw = stop.value()
        return WriteStop(Int(raw.consumed), raw.reached, raw.kind, raw.introducer, raw.end, raw.byte)

    def write_until(mut self, data: Span[UInt8, _], boundaries: GhosttyTerminalBoundary) raises -> WriteStop:
        """Feed VT bytes, stopping right after the first byte that reaches one of `boundaries`.

        Use it to find the exact bytes of each APC, DCS or OSC string as the
        terminal parses them, or to wait until the stream is between
        sequences before inserting your own. Only `consumed` bytes are
        processed; pass `data[stop.consumed:]` in the next call. Feeding every
        byte this way leaves the terminal exactly as `write_bytes` would.

        ```mojo
        from libghostty_mojo import Terminal
        from libghostty_mojo.c.terminal import GHOSTTY_TERMINAL_BOUNDARY_OSC_START

        var term = Terminal(cols=20, rows=5)
        var data = "ab\\x1b]0;title\\x07cd".as_bytes()
        var stop = term.write_until(data, GHOSTTY_TERMINAL_BOUNDARY_OSC_START)
        print(stop.consumed, stop.stopped())  # 4 True: "ab", ESC and "]"
        ```

        `boundaries` takes `GHOSTTY_TERMINAL_BOUNDARY_*` flags combined with
        `|`. `GHOSTTY_TERMINAL_BOUNDARY_GROUND` is a state: when the stream is
        already between sequences, the call stops at once and consumes nothing.

        Args:
            data: The bytes.
            boundaries: The flags to stop at; at least one.

        Returns:
            Where the call stopped. When the input ran out first, `consumed` is
            `len(data)` and `reached` is 0.

        Raises:
            Error: If `boundaries` is 0 or has undefined flags.
        """
        self._no_effects()
        return self._write_until(data, boundaries)

    def write_until[
        E: TerminalEffects
    ](mut self, data: Span[UInt8, _], boundaries: GhosttyTerminalBoundary, mut effects: E) raises -> WriteStop:
        """Feed VT bytes up to a boundary, sending what the program asks for to `effects`.

        Effects run only for the bytes consumed. See the other overload.

        Parameters:
            E: The effects type.

        Args:
            data: The bytes.
            boundaries: The `GHOSTTY_TERMINAL_BOUNDARY_*` flags to stop at; at least one.
            effects: Receives the effects.

        Returns:
            Where the call stopped.

        Raises:
            Error: If `boundaries` is 0 or has undefined flags, or the callbacks
                could not be installed.
        """
        self._use_effects[E]()
        var ctx = _EffectsContext[E](effects)
        _attach(self._ptr, ctx)
        try:
            var stop = self._write_until(data, boundaries)
            _detach(self._ptr)
            _ = ctx^
            return stop
        except e:
            _detach(self._ptr)
            _ = ctx^
            raise e^

    def at_ground(mut self) raises -> Bool:
        """Check whether the input so far ended between sequences: no escape sequence or UTF-8 character is unfinished.

        That is when you can safely insert your own sequences.

        Returns:
            True at ground.

        Raises:
            Error: If the check failed.
        """
        var empty = List[UInt8]()
        return self._write_until(empty, GHOSTTY_TERMINAL_BOUNDARY_GROUND).stopped()

    def reset[E: TerminalEffects](mut self, mut effects: E) raises:
        """Perform a full reset (RIS), telling `effects` if it ended a render hold.

        Unlike a reset the program asks for, this does not call
        `effects.reset`.

        Parameters:
            E: The effects type.

        Args:
            effects: Receives the effects.

        Raises:
            Error: If the callbacks could not be installed.
        """
        self._use_effects[E]()
        var ctx = _EffectsContext[E](effects)
        _attach(self._ptr, ctx)
        ghostty_ffi()[].terminal_reset(self._ptr)
        _detach(self._ptr)
        _ = ctx^

    def resize[
        E: TerminalEffects
    ](mut self, cols: Int, rows: Int, mut effects: E, cell_width_px: Int = 0, cell_height_px: Int = 0) raises:
        """Resize the terminal, sending the resulting effects to `effects`.

        A resize ends a render hold, and sends an in-band size report through
        `effects.write_pty` while the program has mode 2048 on.

        Parameters:
            E: The effects type.

        Args:
            cols: New width in cells, 1-65535.
            rows: New height in cells, 1-65535.
            effects: Receives the effects.
            cell_width_px: Width of one cell in pixels.
            cell_height_px: Height of one cell in pixels.

        Raises:
            Error: If the size is out of range or the resize failed.
        """
        self._use_effects[E]()
        var ctx = _EffectsContext[E](effects)
        _attach(self._ptr, ctx)
        try:
            self._resize(cols, rows, cell_width_px, cell_height_px)
        finally:
            _detach(self._ptr)
        _ = ctx^

    def paste[
        E: TerminalEffects
    ](
        mut self,
        text: StringSpan,
        mut effects: E,
        allow_unsafe: Bool = False,
        location: GhosttyClipboardLocation = GHOSTTY_CLIPBOARD_LOCATION_STANDARD,
        source: GhosttyPasteSource = GHOSTTY_PASTE_SOURCE_CLIPBOARD,
    ) raises -> Bool:
        """Paste text the way the program asked for: bracketed, plain, or as a Kitty paste event.

        The bytes to send arrive through `effects.write_pty`. The viewport is
        not scrolled.

        Parameters:
            E: The effects type.

        Args:
            text: The pasted text.
            effects: Receives the bytes to send to the program.
            allow_unsafe: Paste text that could run commands. Leave it False,
                and when the paste raises, ask the person using your terminal
                and paste again with True.
            location: The clipboard the text came from.
            source: `GHOSTTY_PASTE_SOURCE_CLIPBOARD` for a paste the user asked
                for; `GHOSTTY_PASTE_SOURCE_TEXT` for other inserted text, which
                is never sent as a paste event.

        Returns:
            True if anything was sent; False if `text` is empty.

        Raises:
            Error: If the text could run commands and `allow_unsafe` is False,
                or the paste failed.
        """
        self._use_effects[E]()
        var ctx = _EffectsContext[E](effects)
        _attach(self._ptr, ctx)
        var pasted: Bool
        try:
            pasted = _paste(self._ptr, text, location, source, allow_unsafe)
        finally:
            _detach(self._ptr)
        _ = ctx^
        return pasted

    def set_unknown_sequence_max_bytes(mut self, limit: Int) raises:
        """Set how many bytes of each unsupported sequence to pass to `TerminalEffects.unknown_sequence`.

        The default, 0, reports nothing.

        Args:
            limit: The byte limit.

        Raises:
            Error: If `limit` is negative or the library rejected it.
        """
        if limit < 0:
            raise Error("limit must not be negative")
        self._set(GHOSTTY_TERMINAL_OPT_UNKNOWN_MAX_BYTES, c_size_t(limit))

    # --- Kitty graphics ---

    def tick_kitty_animations(mut self, now_ms: Int) raises -> Optional[Int]:
        """Move playing Kitty image animations to the frame due now.

        Call it once per frame you draw. Each animation moves at most one
        frame per call. Like `write`, it invalidates `KittyImage` handles
        and pixels read before it.

        Args:
            now_ms: The time in milliseconds on a clock you choose, such as
                time since your app started. It must never go backward.

        Returns:
            When the next frame is due, on the same clock, or None if no
            animation is playing.

        Raises:
            Error: If `now_ms` is negative or the library has no Kitty graphics.
        """
        if now_ms < 0:
            raise Error("now_ms must not be negative")
        var storage = _Out(Optional[GhosttyKittyGraphics](None))
        _check(
            ghostty_ffi()[].terminal_get(self._ptr, GHOSTTY_TERMINAL_DATA_KITTY_GRAPHICS, storage.any()),
            "ghostty_terminal_get",
        )
        var next_ms = _Out(UInt64(0))
        var code = ghostty_ffi()[].kitty_graphics_animation_tick(storage.value().value(), UInt64(now_ms), next_ms.ptr())
        if code == GHOSTTY_NO_VALUE:
            return None
        _check(code, "ghostty_kitty_graphics_animation_tick")
        return Int(next_ms.value())

    def kitty_image_storage_limit(self) raises -> Int:
        """Get the most bytes of Kitty images the active screen keeps.

        Returns:
            The limit. 0 means Kitty graphics are off.

        Raises:
            Error: If the library has no Kitty graphics.
        """
        return Int(self._get_value(GHOSTTY_TERMINAL_DATA_KITTY_IMAGE_STORAGE_LIMIT, UInt64(0)))

    def set_kitty_image_storage_limit(mut self, limit: Optional[Int]) raises:
        """Set the most bytes of Kitty images to keep; past it, the oldest are evicted.

        Args:
            limit: The limit in bytes, 0 to turn Kitty graphics off, or None
                for the default of 10 MB.

        Raises:
            Error: If `limit` is negative or the library has no Kitty graphics.
        """
        if not limit:
            self.reset_option(GHOSTTY_TERMINAL_OPT_KITTY_IMAGE_STORAGE_LIMIT)
            return
        if limit.value() < 0:
            raise Error("limit must not be negative")
        self._set(GHOSTTY_TERMINAL_OPT_KITTY_IMAGE_STORAGE_LIMIT, UInt64(limit.value()))

    def set_kitty_max_command_bytes(mut self, limit: Optional[Int]) raises:
        """Set the most bytes the terminal buffers for one Kitty graphics command.

        Args:
            limit: The limit in bytes, or None for the built-in default.

        Raises:
            Error: If `limit` is negative or the library rejected it.
        """
        if not limit:
            self.reset_option(GHOSTTY_TERMINAL_OPT_APC_MAX_BYTES_KITTY)
            return
        if limit.value() < 0:
            raise Error("limit must not be negative")
        self._set(GHOSTTY_TERMINAL_OPT_APC_MAX_BYTES_KITTY, c_size_t(limit.value()))

    def kitty_file_medium(self) raises -> Bool:
        """Whether programs may send Kitty images as paths to files they name.

        Returns:
            True when allowed. Off by default.

        Raises:
            Error: If the library has no Kitty graphics.
        """
        return self._get_bool(GHOSTTY_TERMINAL_DATA_KITTY_IMAGE_MEDIUM_FILE)

    def set_kitty_file_medium(mut self, allowed: Bool) raises:
        """Allow or refuse Kitty images sent as file paths. This lets programs read any file you can.

        Args:
            allowed: Whether to allow it.

        Raises:
            Error: If the library has no Kitty graphics.
        """
        self._set(GHOSTTY_TERMINAL_OPT_KITTY_IMAGE_MEDIUM_FILE, UInt8(1 if allowed else 0))

    def kitty_temp_file_directory(self) raises -> Optional[String]:
        """Get the directory programs may send Kitty images through as temporary files.

        Returns:
            The directory, or None when the medium is off (the default).

        Raises:
            Error: If the library has no Kitty graphics.
        """
        var directory = self._get_string(GHOSTTY_TERMINAL_DATA_KITTY_IMAGE_MEDIUM_TEMP_FILE)
        if directory.byte_length() == 0:
            return None
        return directory^

    def set_kitty_temp_file_directory(mut self, directory: Optional[String]) raises:
        """Allow Kitty images sent as temporary files in one directory, which the terminal deletes after reading.

        Args:
            directory: The only directory allowed, or None to turn the medium off.

        Raises:
            Error: If the library has no Kitty graphics.
        """
        if not directory or directory.value().byte_length() == 0:
            self.reset_option(GHOSTTY_TERMINAL_OPT_KITTY_IMAGE_MEDIUM_TEMP_FILE)
            return
        var text = directory.value()
        self._set(
            GHOSTTY_TERMINAL_OPT_KITTY_IMAGE_MEDIUM_TEMP_FILE,
            GhosttyString(
                text.unsafe_ptr().as_imm().unsafe_origin_cast[ImmUntrackedOrigin](), c_size_t(text.byte_length())
            ),
        )
        _ = text^  # The terminal copies the string during the call.

    def kitty_shared_memory_medium(self) raises -> Bool:
        """Whether programs may send Kitty images through POSIX shared memory.

        Returns:
            True when allowed. Off by default.

        Raises:
            Error: If the library has no Kitty graphics.
        """
        return self._get_bool(GHOSTTY_TERMINAL_DATA_KITTY_IMAGE_MEDIUM_SHARED_MEM)

    def set_kitty_shared_memory_medium(mut self, allowed: Bool) raises:
        """Allow or refuse Kitty images sent through POSIX shared memory.

        Args:
            allowed: Whether to allow it.

        Raises:
            Error: If the library has no Kitty graphics.
        """
        self._set(GHOSTTY_TERMINAL_OPT_KITTY_IMAGE_MEDIUM_SHARED_MEM, UInt8(1 if allowed else 0))

    # --- Low-level access ---

    def _get[T: TrivialRegisterPassable](self, data: GhosttyTerminalData, var initial: T) raises -> Optional[T]:
        """Read one data key into a value of its documented C type.

        Parameters:
            T: The C output type documented for `data`.

        Args:
            data: One of the `GHOSTTY_TERMINAL_DATA_*` constants.
            initial: The value to start from. For in/out keys such as
                `GHOSTTY_TERMINAL_DATA_MODE`, this carries the input.

        Returns:
            The value, or `None` if the key has no value.

        Raises:
            Error: If the read failed.
        """
        var out = _Out(initial)
        var code = ghostty_ffi()[].terminal_get(
            self._ptr, data, out.any()
        )
        if code == GHOSTTY_NO_VALUE:
            return None
        _check(code, "ghostty_terminal_get")
        return out.value()

    def _get_value[T: TrivialRegisterPassable](self, data: GhosttyTerminalData, var initial: T) raises -> T:
        """Read a data key that always has a value.

        Parameters:
            T: The C output type documented for `data`.

        Args:
            data: One of the `GHOSTTY_TERMINAL_DATA_*` constants.
            initial: The value to start from.

        Returns:
            The value.

        Raises:
            Error: If the read failed or unexpectedly had no value.
        """
        var value = self._get(data, initial)
        if not value:
            raise Error(t"terminal data key {data} unexpectedly has no value")
        return value.value()

    def _get_bool(self, data: GhosttyTerminalData) raises -> Bool:
        """Read a data key whose C type is `bool`.

        Args:
            data: One of the `GHOSTTY_TERMINAL_DATA_*` constants.

        Returns:
            The value.

        Raises:
            Error: If the read failed.
        """
        return self._get_value(data, UInt8(0)) != 0

    def _get_string(self, data: GhosttyTerminalData) raises -> String:
        """Read a data key whose C type is `GhosttyString`, copying the bytes.

        Args:
            data: One of the `GHOSTTY_TERMINAL_DATA_*` constants.

        Returns:
            An owned copy, empty if the terminal has no value.

        Raises:
            Error: If the read failed.
        """
        var value = self._get(data, GhosttyString.empty())
        if not value:
            return String()
        return value.value().to_string()

    def _set[T: TrivialRegisterPassable](mut self, option: GhosttyTerminalOption, value: T) raises:
        """Set an option, passing `value` to C by pointer.

        Parameters:
            T: The C input type documented for `option`.

        Args:
            option: One of the `GHOSTTY_TERMINAL_OPT_*` constants.
            value: The value.

        Raises:
            Error: If the library rejected the option or value.
        """
        var slot = value
        var code = ghostty_ffi()[].terminal_set(
            self._ptr,
            option,
            Pointer(to=slot).unsafe_bitcast[NoneType]().as_imm().unsafe_origin_cast[ImmUntrackedOrigin](),
        )
        # The untracked-origin cast hides this use of `slot` from Mojo, which
        # would otherwise end its lifetime -- and drop the store -- before the call.
        _ = slot
        _check(code, "ghostty_terminal_set")

    def reset_option(mut self, option: GhosttyTerminalOption) raises:
        """Reset or clear an option by passing NULL for its value.

        What NULL means is documented on each option: for example it clears
        the title, removes a scrollback limit, or unsets a default color.

        Args:
            option: One of the `GHOSTTY_TERMINAL_OPT_*` constants.

        Raises:
            Error: If the library rejected the option.
        """
        _check(ghostty_ffi()[].terminal_set(self._ptr, option, None), "ghostty_terminal_set")

    # --- Size and cursor ---

    def cols(self) raises -> Int:
        """Get the width in cells.

        Returns:
            The number of columns.

        Raises:
            Error: If the value could not be read.
        """
        return Int(self._get_value(GHOSTTY_TERMINAL_DATA_COLS, UInt16(0)))

    def rows(self) raises -> Int:
        """Get the height in cells.

        Returns:
            The number of rows.

        Raises:
            Error: If the value could not be read.
        """
        return Int(self._get_value(GHOSTTY_TERMINAL_DATA_ROWS, UInt16(0)))

    def width_px(self) raises -> Int:
        """Get the width in pixels: columns times the cell width given to `resize`.

        Returns:
            The width in pixels, zero if no cell size was set.

        Raises:
            Error: If the value could not be read.
        """
        return Int(self._get_value(GHOSTTY_TERMINAL_DATA_WIDTH_PX, UInt32(0)))

    def height_px(self) raises -> Int:
        """Get the height in pixels: rows times the cell height given to `resize`.

        Returns:
            The height in pixels, zero if no cell size was set.

        Raises:
            Error: If the value could not be read.
        """
        return Int(self._get_value(GHOSTTY_TERMINAL_DATA_HEIGHT_PX, UInt32(0)))

    def cursor_x(self) raises -> Int:
        """Get the cursor column (0-indexed).

        Returns:
            The cursor column.

        Raises:
            Error: If the value could not be read.
        """
        return Int(self._get_value(GHOSTTY_TERMINAL_DATA_CURSOR_X, UInt16(0)))

    def cursor_y(self) raises -> Int:
        """Get the cursor row within the active area (0-indexed).

        Returns:
            The cursor row.

        Raises:
            Error: If the value could not be read.
        """
        return Int(self._get_value(GHOSTTY_TERMINAL_DATA_CURSOR_Y, UInt16(0)))

    def cursor_visible(self) raises -> Bool:
        """Check whether the cursor is visible (DEC mode 25).

        Returns:
            True if the cursor is visible.

        Raises:
            Error: If the value could not be read.
        """
        return self._get_bool(GHOSTTY_TERMINAL_DATA_CURSOR_VISIBLE)

    def cursor_pending_wrap(self) raises -> Bool:
        """Check whether the next printed character will soft-wrap to a new line.

        Returns:
            True if a wrap is pending.

        Raises:
            Error: If the value could not be read.
        """
        return self._get_bool(GHOSTTY_TERMINAL_DATA_CURSOR_PENDING_WRAP)

    def cursor_at_prompt(self) raises -> Bool:
        """Check whether the cursor is at a shell prompt or input area (needs OSC 133 markers).

        Returns:
            True if the cursor is at a prompt. False without prompt markers or on the alternate screen.

        Raises:
            Error: If the value could not be read.
        """
        return self._get_bool(GHOSTTY_TERMINAL_DATA_CURSOR_AT_PROMPT)

    # --- Screens and state ---

    def active_screen(self) raises -> GhosttyTerminalScreen:
        """Get the active screen.

        Returns:
            One of the `GHOSTTY_TERMINAL_SCREEN_*` constants.

        Raises:
            Error: If the value could not be read.
        """
        return self._get_value(GHOSTTY_TERMINAL_DATA_ACTIVE_SCREEN, GhosttyTerminalScreen(0))

    def is_alternate_screen(self) raises -> Bool:
        """Check whether the alternate screen is active, as used by full-screen programs.

        Returns:
            True on the alternate screen.

        Raises:
            Error: If the value could not be read.
        """
        return self.active_screen() == GHOSTTY_TERMINAL_SCREEN_ALTERNATE

    def vt_ground(self) raises -> Bool:
        """Check whether the input stream is between sequences, where it is safe to inject bytes.

        Returns:
            True if the parser is not inside any escape sequence or UTF-8 character.

        Raises:
            Error: If the value could not be read.
        """
        return self._get_bool(GHOSTTY_TERMINAL_DATA_VT_GROUND)

    def mode(self, mode: GhosttyMode) raises -> Bool:
        """Get the value of a terminal mode.

        Args:
            mode: One of the `GHOSTTY_MODE_*` constants from `libghostty_mojo.c.modes`.

        Returns:
            True if the mode is set.

        Raises:
            Error: If the mode is unknown.
        """
        var config = self._get_value(GHOSTTY_TERMINAL_DATA_MODE, GhosttyTerminalModeConfig(mode, 0))
        return config.value != 0

    def set_mode(mut self, mode: GhosttyMode, value: Bool) raises:
        """Set the value of a terminal mode. This does not change what a reset restores.

        Args:
            mode: One of the `GHOSTTY_MODE_*` constants from `libghostty_mojo.c.modes`.
            value: True to set the mode, False to reset it.

        Raises:
            Error: If the mode is unknown.
        """
        self._set(GHOSTTY_TERMINAL_OPT_MODE, GhosttyTerminalModeConfig(mode, UInt8(1) if value else UInt8(0)))

    def title(self) raises -> String:
        """Get the window title, as set by OSC 0/2 or `set_title`.

        Returns:
            An owned copy of the title, empty if none is set.

        Raises:
            Error: If the value could not be read.
        """
        return self._get_string(GHOSTTY_TERMINAL_DATA_TITLE)

    def set_title(mut self, title: StringSpan) raises:
        """Set the window title. The terminal copies the text; an empty string clears it.

        Args:
            title: The new title.

        Raises:
            Error: If the library rejected the title.
        """
        self._set_string(GHOSTTY_TERMINAL_OPT_TITLE, title)

    def pwd(self) raises -> String:
        """Get the working directory, as set by OSC 7 or `set_pwd`.

        Returns:
            An owned copy of the working directory, empty if none is set.

        Raises:
            Error: If the value could not be read.
        """
        return self._get_string(GHOSTTY_TERMINAL_DATA_PWD)

    def set_pwd(mut self, pwd: StringSpan) raises:
        """Set the working directory. The terminal copies the text; an empty string clears it.

        Args:
            pwd: The new working directory.

        Raises:
            Error: If the library rejected the value.
        """
        self._set_string(GHOSTTY_TERMINAL_OPT_PWD, pwd)

    def _set_string(mut self, option: GhosttyTerminalOption, value: StringSpan) raises:
        """Set an option whose C input type is `GhosttyString`.

        Args:
            option: One of the `GHOSTTY_TERMINAL_OPT_*` constants.
            value: The text. The terminal copies it during the call.

        Raises:
            Error: If the library rejected the value.
        """
        if value.byte_length() == 0:
            self._set(option, GhosttyString.empty())
            return
        self._set(
            option,
            GhosttyString(
                value.unsafe_ptr().as_imm().unsafe_origin_cast[ImmUntrackedOrigin](), c_size_t(value.byte_length())
            ),
        )

    # --- Colors ---

    def foreground_color(self) raises -> Optional[GhosttyColorRgb]:
        """Get the effective default foreground color.

        Returns:
            The color, or `None` if none is set.

        Raises:
            Error: If the value could not be read.
        """
        return self._get_color(GHOSTTY_TERMINAL_DATA_COLOR_FOREGROUND)

    def background_color(self) raises -> Optional[GhosttyColorRgb]:
        """Get the effective default background color.

        Returns:
            The color, or `None` if none is set.

        Raises:
            Error: If the value could not be read.
        """
        return self._get_color(GHOSTTY_TERMINAL_DATA_COLOR_BACKGROUND)

    def set_foreground_color(mut self, color: Optional[GhosttyColorRgb]) raises:
        """Set the default foreground color.

        Args:
            color: The color, or `None` to unset it.

        Raises:
            Error: If the library rejected the color.
        """
        self._set_color(GHOSTTY_TERMINAL_OPT_COLOR_FOREGROUND, color)

    def set_background_color(mut self, color: Optional[GhosttyColorRgb]) raises:
        """Set the default background color.

        Args:
            color: The color, or `None` to unset it.

        Raises:
            Error: If the library rejected the color.
        """
        self._set_color(GHOSTTY_TERMINAL_OPT_COLOR_BACKGROUND, color)

    def _get_color(self, data: GhosttyTerminalData) raises -> Optional[GhosttyColorRgb]:
        """Read a data key whose C type is `GhosttyColorRgb`.

        Args:
            data: One of the `GHOSTTY_TERMINAL_DATA_COLOR_*` constants.

        Returns:
            The color, or `None` if none is set.

        Raises:
            Error: If the read failed.
        """
        var rgb = _Out(SIMD[DType.uint8, 4](0))
        var code = ghostty_ffi()[].terminal_get(
            self._ptr, data, rgb.any()
        )
        if code == GHOSTTY_NO_VALUE:
            return None
        _check(code, "ghostty_terminal_get")
        return GhosttyColorRgb(rgb.value()[0], rgb.value()[1], rgb.value()[2])

    def _set_color(mut self, option: GhosttyTerminalOption, color: Optional[GhosttyColorRgb]) raises:
        """Set an option whose C input type is `GhosttyColorRgb`.

        Args:
            option: One of the `GHOSTTY_TERMINAL_OPT_COLOR_*` constants.
            color: The color, or `None` to unset it.

        Raises:
            Error: If the library rejected the color.
        """
        if not color:
            self.reset_option(option)
            return
        # `GhosttyColorRgb` is three bytes with byte alignment; a 4-lane byte
        # vector has the same leading layout and is register-passable.
        var c = color.value().copy()
        self._set(option, SIMD[DType.uint8, 4](c.r, c.g, c.b, 0))

    # --- Scrollback and viewport ---

    def total_rows(self) raises -> Int:
        """Get the number of rows on the active screen, including scrollback.

        Returns:
            The total number of rows.

        Raises:
            Error: If the value could not be read.
        """
        return Int(self._get_value(GHOSTTY_TERMINAL_DATA_TOTAL_ROWS, c_size_t(0)))

    def scrollback_rows(self) raises -> Int:
        """Get the number of rows in scrollback: the total minus the viewport rows.

        Returns:
            The number of scrollback rows.

        Raises:
            Error: If the value could not be read.
        """
        return Int(self._get_value(GHOSTTY_TERMINAL_DATA_SCROLLBACK_ROWS, c_size_t(0)))

    def scrollback_max_lines(self) raises -> Optional[Int]:
        """Get the configured scrollback line limit.

        Returns:
            The limit, or `None` if scrollback is unlimited by lines.

        Raises:
            Error: If the value could not be read.
        """
        var limit = self._get(GHOSTTY_TERMINAL_DATA_SCROLLBACK_MAX_LINES, c_size_t(0))
        if not limit:
            return None
        return Int(limit.value())

    def set_scrollback_max_lines(mut self, limit: Optional[Int]) raises:
        """Set the scrollback line limit.

        The limit is approximate: scrollback is pruned a page at a time, so
        more lines than the limit are usually kept.

        Args:
            limit: The maximum number of lines, or `None` for no line limit.

        Raises:
            Error: If the limit is negative or was rejected.
        """
        if not limit:
            self.reset_option(GHOSTTY_TERMINAL_OPT_SCROLLBACK_MAX_LINES)
            return
        if limit.value() < 0:
            raise Error("scrollback limit must not be negative")
        self._set(GHOSTTY_TERMINAL_OPT_SCROLLBACK_MAX_LINES, c_size_t(limit.value()))

    def scrollbar(self) raises -> GhosttyTerminalScrollbar:
        """Get the scrollbar state of the viewport.

        Returns:
            The total rows, the viewport's offset from the top, and its length.

        Raises:
            Error: If the value could not be read.
        """
        return self._get_value(GHOSTTY_TERMINAL_DATA_SCROLLBAR, GhosttyTerminalScrollbar(0, 0, 0))

    def viewport_active(self) raises -> Bool:
        """Check whether the viewport follows the active area rather than showing history.

        Returns:
            True if the viewport is pinned to the bottom.

        Raises:
            Error: If the value could not be read.
        """
        return self._get_bool(GHOSTTY_TERMINAL_DATA_VIEWPORT_ACTIVE)

    def scroll_to_top(mut self) raises:
        """Scroll the viewport to the top of the scrollback.

        Raises:
            Error: If scrolling failed.
        """
        self._scroll(GhosttyTerminalScrollViewport.of(GHOSTTY_TERMINAL_SCROLL_VIEWPORT_TOP))

    def scroll_to_bottom(mut self) raises:
        """Scroll the viewport back to the active area.

        Raises:
            Error: If scrolling failed.
        """
        self._scroll(GhosttyTerminalScrollViewport.of(GHOSTTY_TERMINAL_SCROLL_VIEWPORT_BOTTOM))

    def scroll_by(mut self, rows: Int) raises:
        """Scroll the viewport by a number of rows.

        Args:
            rows: Rows to scroll; negative scrolls up into history.

        Raises:
            Error: If scrolling failed.
        """
        self._scroll(GhosttyTerminalScrollViewport.of(GHOSTTY_TERMINAL_SCROLL_VIEWPORT_DELTA, Int64(rows)))

    def scroll_to_row(mut self, row: Int) raises:
        """Scroll the viewport so its top is at an absolute row.

        Args:
            row: Row offset from the top of the scrollable area, as in `scrollbar().offset`.

        Raises:
            Error: If `row` is negative or scrolling failed.
        """
        if row < 0:
            raise Error("row must not be negative")
        self._scroll(GhosttyTerminalScrollViewport.of(GHOSTTY_TERMINAL_SCROLL_VIEWPORT_ROW, Int64(row)))

    def _scroll(mut self, behavior: GhosttyTerminalScrollViewport) raises:
        """Scroll the viewport.

        Args:
            behavior: How to scroll.

        Raises:
            Error: If scrolling failed.
        """
        _check(ghostty_ffi()[].terminal_scroll_viewport(self._ptr, behavior), "ghostty_terminal_scroll_viewport")

    # --- Compression ---

    def compression_activity(self) raises -> UInt64:
        """Get the scrollback compression activity token.

        Cache it and restart an idle-compression timer whenever it changes.

        Returns:
            An opaque token. Only equality comparisons are meaningful.

        Raises:
            Error: If the token could not be read.
        """
        var activity = _Out(UInt64(0))
        var code = ghostty_ffi()[].terminal_compression_activity(
            self._ptr, activity.ptr()
        )
        _check(code, "ghostty_terminal_compression_activity")
        return activity.value()

    def compress(mut self, full: Bool = False) raises -> GhosttyTerminalCompressionResult:
        """Compress eligible scrollback. The logical contents never change.

        Args:
            full: False for one bounded step suitable for an idle callback,
                True for a synchronous pass over all scrollback.

        Returns:
            One of the `GHOSTTY_TERMINAL_COMPRESSION_RESULT_*` constants.
            `PENDING` means another incremental step should be scheduled.

        Raises:
            Error: If compression failed.
        """
        var mode = GhosttyTerminalCompressionMode(
            GHOSTTY_TERMINAL_COMPRESSION_MODE_FULL if full else GHOSTTY_TERMINAL_COMPRESSION_MODE_INCREMENTAL
        )
        var result = _Out(GhosttyTerminalCompressionResult(0))
        var code = ghostty_ffi()[].terminal_compress(
            self._ptr, mode, result.ptr()
        )
        _check(code, "ghostty_terminal_compress")
        return result.value()

    # --- Continuation ---

    def set_continuation_max_bytes(mut self, limit: Int) raises:
        """Enable or disable continuation tracking (see `continuation`).

        Args:
            limit: The maximum continuation size in bytes. Zero disables tracking.

        Raises:
            Error: If the limit is negative or was rejected.
        """
        if limit < 0:
            raise Error("continuation limit must not be negative")
        self._set(GHOSTTY_TERMINAL_OPT_CONTINUATION_MAX_BYTES, c_size_t(limit))

    def continuation_max_bytes(self) raises -> Int:
        """Get the continuation tracking limit.

        Returns:
            The limit in bytes, zero if tracking is disabled.

        Raises:
            Error: If the value could not be read.
        """
        var limit = self._get(GHOSTTY_TERMINAL_DATA_CONTINUATION_MAX_BYTES, c_size_t(0))
        return Int(limit.value()) if limit else 0

    def continuation(self) raises -> List[UInt8]:
        """Get the unfinished escape sequence or UTF-8 character at the end of the input.

        Writing these bytes to a fresh terminal before more input replays the
        parser state. Tracking must be enabled with `set_continuation_max_bytes`
        before the input is written.

        Returns:
            The continuation bytes, empty if the input ended on a boundary.

        Raises:
            Error: If tracking is disabled or the continuation is unavailable.
        """
        return _read_buffer[_continuation_buf](self._ptr)

    # --- Formatting ---

    def formatter[origin: Origin, //](ref[origin] self) raises -> Formatter[origin]:
        """Create a formatter for this terminal's active screen.

        Parameters:
            origin: The origin of this terminal, inferred at the call site.

        Returns:
            A formatter that keeps this terminal alive. Each `format` call
            reflects the terminal's state at the time of the call.

        Raises:
            Error: If the formatter could not be created.
        """
        return Formatter[origin](Pointer(to=self), ghostty_ffi()[].formatter_terminal_new(self._ptr, _handle(self._allocator)))

    def plain_text(self) raises -> String:
        """Get the active screen as plain text, with trailing spaces trimmed.

        Returns:
            The screen contents, one line per row.

        Raises:
            Error: If formatting failed.
        """
        return self.formatter().format()


@fieldwise_init
struct Formatter[origin: Origin](Movable):
    """Turns a terminal's active screen into plain text, VT sequences or HTML.

    Create one with `Terminal.formatter()`. It holds a `Pointer` back to the
    terminal, so the terminal cannot be destroyed while the formatter is live.

    ```mojo
    from libghostty_mojo import Terminal
    from libghostty_mojo.c.terminal import GHOSTTY_FORMATTER_FORMAT_HTML

    def main() raises:
        var term = Terminal(cols=80, rows=24)
        term.write("\\x1b[31mred\\x1b[0m")
        var formatter = term.formatter()
        formatter.set_format(GHOSTTY_FORMATTER_FORMAT_HTML)
        print(formatter.format())
    ```

    Parameters:
        origin: The origin of the `Terminal` this formatter reads.
    """

    var _terminal: Pointer[Terminal, Self.origin]
    """Keeps the terminal alive for as long as this formatter exists."""
    var _ptr: GhosttyFormatter
    """The underlying formatter handle."""

    def __deinit__(deinit self):
        """Free the formatter."""
        ghostty_ffi()[].formatter_free(self._ptr)

    def _set[T: TrivialRegisterPassable](mut self, option: GhosttyFormatterOption, value: T) raises:
        """Set an option, passing `value` to C by pointer.

        Parameters:
            T: The C value type documented for `option`.

        Args:
            option: One of the `GHOSTTY_FORMATTER_OPT_*` constants.
            value: The value. The formatter copies it.

        Raises:
            Error: If the library rejected the option or value.
        """
        var slot = value
        var code = ghostty_ffi()[].formatter_set(
            self._ptr,
            option,
            Pointer(to=slot).unsafe_bitcast[NoneType]().as_imm().unsafe_origin_cast[ImmUntrackedOrigin](),
        )
        # See `Terminal._set`: keep `slot` alive across the call.
        _ = slot
        _check(code, "ghostty_formatter_set")

    def _get[T: TrivialRegisterPassable](self, option: GhosttyFormatterOption, var initial: T) raises -> T:
        """Read an option into a value of its documented C type.

        Parameters:
            T: The C value type documented for `option`.

        Args:
            option: One of the `GHOSTTY_FORMATTER_OPT_*` constants.
            initial: Storage for the value.

        Returns:
            The value.

        Raises:
            Error: If the read failed.
        """
        var out = _Out(initial)
        var code = ghostty_ffi()[].formatter_get(
            self._ptr, option, out.any()
        )
        _check(code, "ghostty_formatter_get")
        return out.value()

    def reset_option(mut self, option: GhosttyFormatterOption) raises:
        """Reset an option to the default a new formatter starts with.

        Args:
            option: One of the `GHOSTTY_FORMATTER_OPT_*` constants.

        Raises:
            Error: If the library rejected the option.
        """
        _check(ghostty_ffi()[].formatter_set(self._ptr, option, None), "ghostty_formatter_set")

    def set_format(mut self, format: GhosttyFormatterFormat) raises:
        """Set the output format. The default is plain text.

        Args:
            format: One of the `GHOSTTY_FORMATTER_FORMAT_*` constants.

        Raises:
            Error: If the format is unknown.
        """
        self._set(GHOSTTY_FORMATTER_OPT_EMIT, format)

    def get_format(self) raises -> GhosttyFormatterFormat:
        """Get the output format.

        Returns:
            One of the `GHOSTTY_FORMATTER_FORMAT_*` constants.

        Raises:
            Error: If the value could not be read.
        """
        return self._get(GHOSTTY_FORMATTER_OPT_EMIT, GhosttyFormatterFormat(0))

    def set_selection(mut self, selection: GhosttySelection) raises:
        """Format only a selection instead of the whole screen.

        The formatter copies the selection, which must be valid for the
        terminal's current state. `Selection.text` is usually simpler.

        Args:
            selection: The selection.

        Raises:
            Error: If the library rejected the selection.
        """
        self._set(GHOSTTY_FORMATTER_OPT_SELECTION, selection)

    def clear_selection(mut self) raises:
        """Go back to formatting the whole screen.

        Raises:
            Error: If the library rejected the change.
        """
        self.reset_option(GHOSTTY_FORMATTER_OPT_SELECTION)

    def set_unwrap(mut self, value: Bool) raises:
        """Set whether soft-wrapped lines are joined back into one line. The default is False.

        Args:
            value: True to join wrapped lines.

        Raises:
            Error: If the library rejected the value.
        """
        self._set(GHOSTTY_FORMATTER_OPT_UNWRAP, UInt8(1) if value else UInt8(0))

    def unwrap(self) raises -> Bool:
        """Get whether soft-wrapped lines are joined.

        Returns:
            True if wrapped lines are joined.

        Raises:
            Error: If the value could not be read.
        """
        return self._get(GHOSTTY_FORMATTER_OPT_UNWRAP, UInt8(0)) != 0

    def set_trim(mut self, value: Bool) raises:
        """Set whether trailing spaces are removed from each line. The default is True.

        Args:
            value: True to trim trailing spaces.

        Raises:
            Error: If the library rejected the value.
        """
        self._set(GHOSTTY_FORMATTER_OPT_TRIM, UInt8(1) if value else UInt8(0))

    def trim(self) raises -> Bool:
        """Get whether trailing spaces are removed.

        Returns:
            True if trailing spaces are trimmed.

        Raises:
            Error: If the value could not be read.
        """
        return self._get(GHOSTTY_FORMATTER_OPT_TRIM, UInt8(0)) != 0

    def set_extras(mut self, extras: GhosttyFormatterExtras) raises:
        """Set which terminal state VT output restores. Plain text and HTML ignore this.

        Args:
            extras: A bitmask of `GHOSTTY_FORMATTER_EXTRA_*` values.

        Raises:
            Error: If a bit has no meaning.
        """
        self._set(GHOSTTY_FORMATTER_OPT_EXTRAS, extras)

    def extras(self) raises -> GhosttyFormatterExtras:
        """Get which terminal state VT output restores.

        Returns:
            A bitmask of `GHOSTTY_FORMATTER_EXTRA_*` values.

        Raises:
            Error: If the value could not be read.
        """
        return self._get(GHOSTTY_FORMATTER_OPT_EXTRAS, GhosttyFormatterExtras(0))

    def format_bytes(self) raises -> List[UInt8]:
        """Format the terminal's current state.

        Returns:
            The formatted bytes.

        Raises:
            Error: If formatting failed.
        """
        # One formatting pass into library memory, then a copy; a caller
        # buffer could need a second pass when the first guess is too small.
        var ptr = _Out(Optional[MutExternalPointer[UInt8]](None))
        var length = _Out(c_size_t(0))
        _check(
            ghostty_ffi()[].formatter_format_alloc(self._ptr, _handle(self._terminal[]._allocator), ptr.ptr(), length.ptr()),
            "ghostty_formatter_format_alloc",
        )
        var bytes = List[UInt8]()
        if ptr.value():
            bytes.extend(Span(unsafe_ptr=ptr.value().value(), length=Int(length.value())))
            ghostty_ffi()[].free(_handle(self._terminal[]._allocator), ptr.value().value(), length.value())
        return bytes^

    def format_to[W: ByteWriter](self, mut writer: W) raises:
        """Format the terminal's current state, passing the output to `writer` as it is produced.

        Use this to stream large output, such as a whole scrollback as HTML,
        without holding all of it in memory.

        Parameters:
            W: The writer type.

        Args:
            writer: Receives the output. Its `write_bytes` must not use this
                formatter or its terminal.

        Raises:
            Error: If the writer refused bytes (I/O error) or formatting failed.
                Bytes already passed to the writer stay there.
        """
        _check(ghostty_ffi()[].formatter_format(self._ptr, _writer(writer)), "ghostty_formatter_format")

    def format(self) raises -> String:
        """Format the terminal's current state as a string.

        Returns:
            The formatted text: plain text, VT sequences or HTML, per `set_format`.

        Raises:
            Error: If formatting failed.
        """
        var bytes = self.format_bytes()
        return String(unsafe_from_utf8=Span(bytes))
