"""Safe wrapper layer around the raw `libghostty-vt` C bindings."""

from libghostty_mojo._ptr import _Out
from std.ffi import c_char, c_int, c_size_t

from libghostty_mojo.c.raw_bindings import _ghostty_vt, c_bool
from libghostty_mojo.c.build_info import GhosttyBuildInfo
from libghostty_mojo.c.color import GhosttyColorPaletteMask, GhosttyColorX11Entry
from libghostty_mojo.c.effects import (
    GhosttyColorScheme,
    GhosttyFocusEvent,
    GhosttyModeReportState,
    GhosttyPaste,
    GhosttySizeReportSize,
    GhosttySizeReportStyle,
    GhosttyWriter,
)
from libghostty_mojo.c.kitty_graphics import (
    GhosttyKittyGraphics,
    GhosttyKittyGraphicsData,
    GhosttyKittyGraphicsImage,
    GhosttyKittyGraphicsImageData,
    GhosttyKittyGraphicsPlacementData,
    GhosttyKittyGraphicsPlacementIterator,
    GhosttyKittyGraphicsPlacementIteratorOption,
    GhosttyKittyGraphicsPlacementRenderInfo,
)
from libghostty_mojo.c.modes import GhosttyMode
from libghostty_mojo.c.sys import GhosttySysLogFn, GhosttySysOption
from libghostty_mojo.c.snapshot import (
    GhosttyReader,
    GhosttySnapshotDecoder,
    GhosttySnapshotDecoderData,
    GhosttySnapshotDecoderOption,
)
from libghostty_mojo.c.mouse import (
    GhosttyMouseAction,
    GhosttyMouseButton,
    GhosttyMouseEncoder,
    GhosttyMouseEncoderOption,
    GhosttyMouseEvent,
    GhosttyMousePosition,
)
from libghostty_mojo.c.render import (
    GhosttyRenderState,
    GhosttyRenderStateData,
    GhosttyRenderStateImageData,
    GhosttyRenderStateImageIterator,
    GhosttyRenderStateOption,
    GhosttyRenderStateRowCells,
    GhosttyRenderStateRowCellsData,
    GhosttyRenderStateRowData,
    GhosttyRenderStateRowIterator,
    GhosttyRenderStateRowOption,
)
from libghostty_mojo.c.screen import (
    GhosttyCell,
    GhosttyCellData,
    GhosttyGridRef,
    GhosttyPoint,
    GhosttyPointCoordinate,
    GhosttyPointTag,
    GhosttyRow,
    GhosttyRowData,
    GhosttyStyle,
    GhosttyTrackedGridRef,
)
from libghostty_mojo.c.search import GhosttySearch, GhosttySearchData, GhosttySearchOption, GhosttySearchStatus
from libghostty_mojo.c.selection import (
    GhosttySelection,
    GhosttySelectionAdjust,
    GhosttySelectionGesture,
    GhosttySelectionGestureData,
    GhosttySelectionGestureEvent,
    GhosttySelectionGestureEventOption,
    GhosttySelectionGestureEventType,
    GhosttySelectionOrder,
    GhosttyTerminalSelectLineOptions,
    GhosttyTerminalSelectWordBetweenOptions,
    GhosttyTerminalSelectWordOptions,
)
from libghostty_mojo.c.terminal import (
    GhosttyTerminalWriteStop,
    GhosttyFormatter,
    GhosttyFormatterOption,
    GhosttyTerminal,
    GhosttyTerminalCompressionMode,
    GhosttyTerminalCompressionResult,
    GhosttyTerminalData,
    GhosttyTerminalOption,
    GhosttyTerminalScrollViewport,
)
from libghostty_mojo.c.types import (
    GHOSTTY_INVALID_VALUE,
    GHOSTTY_IO_ERROR,
    GHOSTTY_LIMIT_EXCEEDED,
    GHOSTTY_NO_VALUE,
    GHOSTTY_OUT_OF_MEMORY,
    GHOSTTY_OUT_OF_SPACE,
    GHOSTTY_REJECTED,
    GHOSTTY_SUCCESS,
    GHOSTTY_UNSUPPORTED,
    GhosttyAllocator,
    GhosttyColorRgb,
    GhosttyKey,
    GhosttyKeyAction,
    GhosttyKeyEncoder,
    GhosttyKeyEncoderOption,
    GhosttyKeyEvent,
    GhosttyMods,
    GhosttyOscCommand,
    GhosttyOscCommandData,
    GhosttyOscCommandType,
    GhosttyOscOption,
    GhosttyOscParser,
    GhosttyResult,
    GhosttySgrAttribute,
    GhosttySgrParser,
    GhosttyString,
    ImmutExternalPointer,
    MutExternalPointer,
)


def _check(code: GhosttyResult, operation: StaticString) raises:
    """Raise if a `libghostty-vt` result code indicates failure.

    Args:
        code: The result code returned by the C API.
        operation: The name of the operation, used in the error message.

    Raises:
        Error: If `code` is not `GHOSTTY_SUCCESS`.
    """
    if code == GHOSTTY_SUCCESS:
        return
    if code == GHOSTTY_OUT_OF_MEMORY:
        raise Error(t"{operation} failed: out of memory")
    if code == GHOSTTY_INVALID_VALUE:
        raise Error(t"{operation} failed: invalid value")
    if code == GHOSTTY_OUT_OF_SPACE:
        raise Error(t"{operation} failed: buffer too small")
    if code == GHOSTTY_NO_VALUE:
        raise Error(t"{operation} failed: no value")
    if code == GHOSTTY_IO_ERROR:
        raise Error(t"{operation} failed: I/O error")
    if code == GHOSTTY_LIMIT_EXCEEDED:
        raise Error(t"{operation} failed: limit exceeded")
    if code == GHOSTTY_REJECTED:
        raise Error(t"{operation} failed: rejected by a safety check")
    if code == GHOSTTY_UNSUPPORTED:
        raise Error(t"{operation} failed: unsupported by this libghostty-vt build")
    raise Error(t"{operation} failed: unknown result code {code}")


@fieldwise_init
struct ghostty_vt(Movable):
    """The `libghostty-vt` library and its functions."""

    var lib: _ghostty_vt
    """The raw bindings. DO NOT USE THIS DIRECTLY. Use the safe wrappers instead."""

    def __init__(out self) raises:
        """Load the `libghostty-vt` library.

        Raises:
            Error: If the library fails to load.
        """
        self.lib = _ghostty_vt()

    # --- OSC parser ---

    def osc_new(self, allocator: Optional[GhosttyAllocator] = None) raises -> GhosttyOscParser:
        """Create a new OSC parser using the given or default allocator.

        Args:
            allocator: The allocator, or None for the library's default.

        Returns:
            The new parser. The caller owns it and must free it with `osc_free`.

        Raises:
            Error: If the parser could not be created.
        """
        var out = _Out(Optional[GhosttyOscParser](None))
        var code = self.lib._fn_ghostty_osc_new(allocator, out.ptr())
        _check(code, "ghostty_osc_new")
        if not out.value():
            raise Error("ghostty_osc_new succeeded but returned NULL")
        return out.value().value()

    def osc_free(self, parser: GhosttyOscParser):
        """Free an OSC parser.

        Args:
            parser: The parser to free.
        """
        self.lib._fn_ghostty_osc_free(parser)

    def osc_reset(self, parser: GhosttyOscParser):
        """Reset an OSC parser to its initial state.

        Args:
            parser: The parser to reset.
        """
        self.lib._fn_ghostty_osc_reset(parser)

    def osc_next(self, parser: GhosttyOscParser, byte: UInt8):
        """Feed a single byte to an OSC parser.

        Args:
            parser: The parser to feed.
            byte: The byte to feed.
        """
        self.lib._fn_ghostty_osc_next(parser, byte)

    def osc_end(self, parser: GhosttyOscParser, terminator: UInt8) -> Optional[GhosttyOscCommand]:
        """Finalize parsing and return the parsed command, if any.

        Args:
            parser: The parser to finalize.
            terminator: The terminating byte (`0x07` for BEL, `0x5C` for ST, or `0` for none).

        Returns:
            The parsed command, owned by the parser, or `None` if no valid command was parsed.
        """
        return self.lib._fn_ghostty_osc_end(parser, terminator)

    def osc_command_type(self, command: GhosttyOscCommand) -> GhosttyOscCommandType:
        """Get the type of a parsed OSC command.

        Args:
            command: The command to inspect.

        Returns:
            One of the `GHOSTTY_OSC_COMMAND_*` constants.
        """
        return self.lib._fn_ghostty_osc_command_type(command)

    def osc_command_data(
        self, command: GhosttyOscCommand, data: GhosttyOscCommandData, out_ptr: MutExternalPointer[NoneType]
    ) -> GhosttyResult:
        """Extract data from a parsed OSC command.

        Args:
            command: The command to extract from.
            data: Which piece of data to extract.
            out_ptr: Where to write the extracted data. The pointee type depends on `data`.

        Returns:
            `GHOSTTY_SUCCESS` if the data was written, `GHOSTTY_NO_VALUE` if the
            command carries no data of this kind, or another error code.
        """
        return self.lib._fn_ghostty_osc_command_data(command, data, out_ptr)

    # --- SGR parser ---

    def sgr_new(self, allocator: Optional[GhosttyAllocator] = None) raises -> GhosttySgrParser:
        """Create a new SGR parser using the given or default allocator.

        Args:
            allocator: The allocator, or None for the library's default.

        Returns:
            The new parser. The caller owns it and must free it with `sgr_free`.

        Raises:
            Error: If the parser could not be created.
        """
        var out = _Out(Optional[GhosttySgrParser](None))
        var code = self.lib._fn_ghostty_sgr_new(allocator, out.ptr())
        _check(code, "ghostty_sgr_new")
        if not out.value():
            raise Error("ghostty_sgr_new succeeded but returned NULL")
        return out.value().value()

    def sgr_free(self, parser: GhosttySgrParser):
        """Free an SGR parser.

        Args:
            parser: The parser to free.
        """
        self.lib._fn_ghostty_sgr_free(parser)

    def sgr_reset(self, parser: GhosttySgrParser):
        """Reset an SGR parser to its initial state.

        Args:
            parser: The parser to reset.
        """
        self.lib._fn_ghostty_sgr_reset(parser)

    def sgr_set_params(
        self,
        parser: GhosttySgrParser,
        params: ImmutExternalPointer[UInt16],
        separators: ImmutExternalPointer[c_char],
        length: c_size_t,
    ) -> GhosttyResult:
        """Load a parameter sequence into an SGR parser.

        Args:
            parser: The parser to load into.
            params: The SGR parameters.
            separators: One byte per parameter: 0 for `;`, 1 for `:`.
            length: The number of parameters.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_sgr_set_params(parser, params, separators, length)

    def sgr_next(self, parser: GhosttySgrParser, attr: MutExternalPointer[GhosttySgrAttribute]) -> Bool:
        """Advance an SGR parser to the next attribute.

        Args:
            parser: The parser to advance.
            attr: Where to write the next attribute.

        Returns:
            True if an attribute was written, False when the sequence is exhausted.
        """
        return self.lib._fn_ghostty_sgr_next(parser, attr) != 0

    # --- Key events ---

    def key_event_new(self, allocator: Optional[GhosttyAllocator] = None) raises -> GhosttyKeyEvent:
        """Create a new key event using the given or default allocator.

        Args:
            allocator: The allocator, or None for the library's default.

        Returns:
            The new event. The caller owns it and must free it with `key_event_free`.

        Raises:
            Error: If the event could not be created.
        """
        var out = _Out(Optional[GhosttyKeyEvent](None))
        var code = self.lib._fn_ghostty_key_event_new(allocator, out.ptr())
        _check(code, "ghostty_key_event_new")
        if not out.value():
            raise Error("ghostty_key_event_new succeeded but returned NULL")
        return out.value().value()

    def key_event_free(self, event: GhosttyKeyEvent):
        """Free a key event.

        Args:
            event: The event to free.
        """
        self.lib._fn_ghostty_key_event_free(event)

    def key_event_set_action(self, event: GhosttyKeyEvent, action: GhosttyKeyAction):
        """Set the action of a key event.

        Args:
            event: The event to modify.
            action: One of the `GHOSTTY_KEY_ACTION_*` constants.
        """
        self.lib._fn_ghostty_key_event_set_action(event, action)

    def key_event_get_action(self, event: GhosttyKeyEvent) -> GhosttyKeyAction:
        """Get the action of a key event.

        Args:
            event: The event to inspect.

        Returns:
            One of the `GHOSTTY_KEY_ACTION_*` constants.
        """
        return self.lib._fn_ghostty_key_event_get_action(event)

    def key_event_set_key(self, event: GhosttyKeyEvent, key: GhosttyKey):
        """Set the physical key of a key event.

        Args:
            event: The event to modify.
            key: One of the `GHOSTTY_KEY_*` constants.
        """
        self.lib._fn_ghostty_key_event_set_key(event, key)

    def key_event_get_key(self, event: GhosttyKeyEvent) -> GhosttyKey:
        """Get the physical key of a key event.

        Args:
            event: The event to inspect.

        Returns:
            One of the `GHOSTTY_KEY_*` constants.
        """
        return self.lib._fn_ghostty_key_event_get_key(event)

    def key_event_set_mods(self, event: GhosttyKeyEvent, mods: GhosttyMods):
        """Set the modifiers held during a key event.

        Args:
            event: The event to modify.
            mods: A bitmask of `GHOSTTY_MODS_*` constants.
        """
        self.lib._fn_ghostty_key_event_set_mods(event, mods)

    def key_event_get_mods(self, event: GhosttyKeyEvent) -> GhosttyMods:
        """Get the modifiers held during a key event.

        Args:
            event: The event to inspect.

        Returns:
            A bitmask of `GHOSTTY_MODS_*` constants.
        """
        return self.lib._fn_ghostty_key_event_get_mods(event)

    def key_event_set_consumed_mods(self, event: GhosttyKeyEvent, mods: GhosttyMods):
        """Set the modifiers consumed while translating a key event.

        Args:
            event: The event to modify.
            mods: A bitmask of `GHOSTTY_MODS_*` constants.
        """
        self.lib._fn_ghostty_key_event_set_consumed_mods(event, mods)

    def key_event_get_consumed_mods(self, event: GhosttyKeyEvent) -> GhosttyMods:
        """Get the modifiers consumed while translating a key event.

        Args:
            event: The event to inspect.

        Returns:
            A bitmask of `GHOSTTY_MODS_*` constants.
        """
        return self.lib._fn_ghostty_key_event_get_consumed_mods(event)

    def key_event_set_composing(self, event: GhosttyKeyEvent, composing: Bool):
        """Set whether a key event occurred during IME composition.

        Args:
            event: The event to modify.
            composing: True if the event occurred while composing.
        """
        self.lib._fn_ghostty_key_event_set_composing(event, UInt8(1) if composing else UInt8(0))

    def key_event_get_composing(self, event: GhosttyKeyEvent) -> Bool:
        """Get whether a key event occurred during IME composition.

        Args:
            event: The event to inspect.

        Returns:
            True if the event occurred while composing.
        """
        return self.lib._fn_ghostty_key_event_get_composing(event) != 0

    def key_event_set_utf8(self, event: GhosttyKeyEvent, utf8: GhosttyString) -> GhosttyResult:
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
        return self.lib._fn_ghostty_key_event_set_utf8(event, utf8)

    def key_event_get_utf8(self, event: GhosttyKeyEvent) -> GhosttyString:
        """Get the UTF-8 text associated with a key event.

        Args:
            event: The event to inspect.

        Returns:
            The bytes, borrowed from the event: the same ones passed to
            `key_event_set_utf8`. Zero-length if no text is set.
        """
        return self.lib._fn_ghostty_key_event_get_utf8(event)

    def key_event_set_unshifted_codepoint(self, event: GhosttyKeyEvent, codepoint: UInt32):
        """Set the unshifted Unicode codepoint of a key event.

        Args:
            event: The event to modify.
            codepoint: The codepoint the key would produce without modifiers.
        """
        self.lib._fn_ghostty_key_event_set_unshifted_codepoint(event, codepoint)

    def key_event_get_unshifted_codepoint(self, event: GhosttyKeyEvent) -> UInt32:
        """Get the unshifted Unicode codepoint of a key event.

        Args:
            event: The event to inspect.

        Returns:
            The codepoint the key would produce without modifiers.
        """
        return self.lib._fn_ghostty_key_event_get_unshifted_codepoint(event)

    # --- Key encoder ---

    def key_encoder_new(self, allocator: Optional[GhosttyAllocator] = None) raises -> GhosttyKeyEncoder:
        """Create a new key encoder using the given or default allocator.

        Args:
            allocator: The allocator, or None for the library's default.

        Returns:
            The new encoder. The caller owns it and must free it with `key_encoder_free`.

        Raises:
            Error: If the encoder could not be created.
        """
        var out = _Out(Optional[GhosttyKeyEncoder](None))
        var code = self.lib._fn_ghostty_key_encoder_new(allocator, out.ptr())
        _check(code, "ghostty_key_encoder_new")
        if not out.value():
            raise Error("ghostty_key_encoder_new succeeded but returned NULL")
        return out.value().value()

    def key_encoder_free(self, encoder: GhosttyKeyEncoder):
        """Free a key encoder.

        Args:
            encoder: The encoder to free.
        """
        self.lib._fn_ghostty_key_encoder_free(encoder)

    def key_encoder_set(
        self,
        encoder: GhosttyKeyEncoder,
        option: GhosttyKeyEncoderOption,
        value: Optional[ImmutExternalPointer[NoneType]],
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
        return self.lib._fn_ghostty_key_encoder_set(encoder, option, value)

    def key_encoder_encode(
        self,
        encoder: GhosttyKeyEncoder,
        event: GhosttyKeyEvent,
        out_buf: MutExternalPointer[UInt8],
        out_buf_size: c_size_t,
        out_len: MutExternalPointer[c_size_t],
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
        return self.lib._fn_ghostty_key_encoder_encode(encoder, event, out_buf, out_buf_size, out_len)

    # --- Paste ---

    def paste_is_safe(self, data: ImmutExternalPointer[c_char], length: c_size_t) -> Bool:
        """Check whether pasted data is safe to send to the terminal unbracketed.

        Args:
            data: Pointer to the pasted bytes.
            length: The number of bytes.

        Returns:
            True if the data contains nothing that could trigger execution.
        """
        return self.lib._fn_ghostty_paste_is_safe(data, length) != 0

    # --- Terminal ---

    def terminal_new(self, cols: UInt16, rows: UInt16, allocator: Optional[GhosttyAllocator] = None) raises -> GhosttyTerminal:
        """Create a new terminal using the given or default allocator.

        Args:
            cols: Width in cells. Must be greater than zero.
            rows: Height in cells. Must be greater than zero.
            allocator: The allocator, or None for the library's default.

        Returns:
            The new terminal. The caller owns it and must free it with `terminal_free`.

        Raises:
            Error: If the terminal could not be created.
        """
        var out = _Out(Optional[GhosttyTerminal](None))
        var code = self.lib._fn_ghostty_terminal_new(
            allocator, out.ptr(), cols, rows
        )
        _check(code, "ghostty_terminal_new")
        if not out.value():
            raise Error("ghostty_terminal_new succeeded but returned NULL")
        return out.value().value()

    def terminal_free(self, terminal: GhosttyTerminal):
        """Free a terminal.

        Args:
            terminal: The terminal to free.
        """
        self.lib._fn_ghostty_terminal_free(terminal)

    def terminal_reset(self, terminal: GhosttyTerminal):
        """Perform a full reset (RIS). The dimensions are preserved.

        Args:
            terminal: The terminal to reset.
        """
        self.lib._fn_ghostty_terminal_reset(terminal)

    def terminal_resize(
        self, terminal: GhosttyTerminal, cols: UInt16, rows: UInt16, cell_width_px: UInt32, cell_height_px: UInt32
    ) -> GhosttyResult:
        """Resize a terminal.

        Args:
            terminal: The terminal to resize.
            cols: New width in cells. Must be greater than zero.
            rows: New height in cells. Must be greater than zero.
            cell_width_px: Width of one cell in pixels.
            cell_height_px: Height of one cell in pixels.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_terminal_resize(terminal, cols, rows, cell_width_px, cell_height_px)

    def terminal_set(
        self, terminal: GhosttyTerminal, option: GhosttyTerminalOption, value: Optional[ImmutExternalPointer[NoneType]]
    ) -> GhosttyResult:
        """Set a terminal option.

        Args:
            terminal: The terminal to modify.
            option: One of the `GHOSTTY_TERMINAL_OPT_*` constants.
            value: Pointer to the value, whose type is listed on the option, or
                `None` to reset or clear it.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_terminal_set(terminal, option, value)

    def terminal_vt_write(self, terminal: GhosttyTerminal, data: ImmutExternalPointer[UInt8], length: c_size_t):
        """Feed VT-encoded bytes through the terminal's parser. This never fails.

        Args:
            terminal: The terminal to write to.
            data: The bytes.
            length: The number of bytes.
        """
        self.lib._fn_ghostty_terminal_vt_write(terminal, data, length)

    def terminal_scroll_viewport(
        self, terminal: GhosttyTerminal, behavior: GhosttyTerminalScrollViewport
    ) -> GhosttyResult:
        """Scroll the terminal viewport.

        Args:
            terminal: The terminal to scroll.
            behavior: How to scroll.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_terminal_scroll_viewport(terminal, behavior)

    def terminal_get(
        self, terminal: GhosttyTerminal, data: GhosttyTerminalData, out_ptr: MutExternalPointer[NoneType]
    ) -> GhosttyResult:
        """Read a piece of terminal state.

        Args:
            terminal: The terminal to read.
            data: One of the `GHOSTTY_TERMINAL_DATA_*` constants.
            out_ptr: Where to write the value. Its type is listed on the data key.

        Returns:
            The result code. `GHOSTTY_NO_VALUE` if the value is unset.
        """
        return self.lib._fn_ghostty_terminal_get(terminal, data, out_ptr)

    def terminal_compression_activity(
        self, terminal: GhosttyTerminal, out_activity: MutExternalPointer[UInt64]
    ) -> GhosttyResult:
        """Read the scrollback compression activity token.

        Args:
            terminal: The terminal to read.
            out_activity: Receives an opaque token. Only equality comparisons are meaningful.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_terminal_compression_activity(terminal, out_activity)

    def terminal_compress(
        self,
        terminal: GhosttyTerminal,
        mode: GhosttyTerminalCompressionMode,
        out_result: MutExternalPointer[GhosttyTerminalCompressionResult],
    ) -> GhosttyResult:
        """Compress eligible scrollback.

        Args:
            terminal: The terminal to compress.
            mode: One of the `GHOSTTY_TERMINAL_COMPRESSION_MODE_*` constants.
            out_result: Receives one of the `GHOSTTY_TERMINAL_COMPRESSION_RESULT_*` constants.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_terminal_compress(terminal, mode, out_result)

    def terminal_continuation_buf(
        self,
        terminal: GhosttyTerminal,
        buf: MutExternalPointer[UInt8],
        buf_len: c_size_t,
        out_written: MutExternalPointer[c_size_t],
    ) -> GhosttyResult:
        """Copy the terminal's replay-safe VT continuation into a buffer.

        Continuation tracking must be enabled with
        `GHOSTTY_TERMINAL_OPT_CONTINUATION_MAX_BYTES` before the input that
        produced the continuation was written.

        Args:
            terminal: The terminal to read.
            buf: The buffer to write into.
            buf_len: The size of `buf` in bytes.
            out_written: Receives the bytes written, or the size needed if the
                result is `GHOSTTY_OUT_OF_SPACE`.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_terminal_continuation_buf(terminal, buf, buf_len, out_written)

    # --- Formatter ---

    def formatter_terminal_new(self, terminal: GhosttyTerminal, allocator: Optional[GhosttyAllocator] = None) raises -> GhosttyFormatter:
        """Create a formatter for a terminal's active screen.

        The terminal must outlive the formatter.

        Args:
            terminal: The terminal to format.
            allocator: The allocator, or None for the library's default.

        Returns:
            The new formatter. The caller owns it and must free it with `formatter_free`.

        Raises:
            Error: If the formatter could not be created.
        """
        var out = _Out(Optional[GhosttyFormatter](None))
        var code = self.lib._fn_ghostty_formatter_terminal_new(
            allocator, out.ptr(), terminal
        )
        _check(code, "ghostty_formatter_terminal_new")
        if not out.value():
            raise Error("ghostty_formatter_terminal_new succeeded but returned NULL")
        return out.value().value()

    def formatter_free(self, formatter: GhosttyFormatter):
        """Free a formatter.

        Args:
            formatter: The formatter to free.
        """
        self.lib._fn_ghostty_formatter_free(formatter)

    def formatter_set(
        self,
        formatter: GhosttyFormatter,
        option: GhosttyFormatterOption,
        value: Optional[ImmutExternalPointer[NoneType]],
    ) -> GhosttyResult:
        """Set a formatter option. The formatter copies the value.

        Args:
            formatter: The formatter to modify.
            option: One of the `GHOSTTY_FORMATTER_OPT_*` constants.
            value: Pointer to the value, or `None` to reset the option to its default.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_formatter_set(formatter, option, value)

    def formatter_get(
        self, formatter: GhosttyFormatter, option: GhosttyFormatterOption, out_ptr: MutExternalPointer[NoneType]
    ) -> GhosttyResult:
        """Read a formatter option.

        Args:
            formatter: The formatter to read.
            option: One of the `GHOSTTY_FORMATTER_OPT_*` constants.
            out_ptr: Where to write the value.

        Returns:
            The result code. `GHOSTTY_NO_VALUE` if the option is unset.
        """
        return self.lib._fn_ghostty_formatter_get(formatter, option, out_ptr)

    def formatter_format_buf(
        self,
        formatter: GhosttyFormatter,
        buf: MutExternalPointer[UInt8],
        buf_len: c_size_t,
        out_written: MutExternalPointer[c_size_t],
    ) -> GhosttyResult:
        """Format the terminal's current state into a buffer.

        Args:
            formatter: The formatter to run.
            buf: The buffer to write into.
            buf_len: The size of `buf` in bytes.
            out_written: Receives the bytes written, or the size needed if the
                result is `GHOSTTY_OUT_OF_SPACE`.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_formatter_format_buf(formatter, buf, buf_len, out_written)

    # --- Mouse ---

    def mouse_event_new(self, allocator: Optional[GhosttyAllocator] = None) raises -> GhosttyMouseEvent:
        """Create a mouse event using the given or default allocator.

        Args:
            allocator: The allocator, or None for the library's default.

        Returns:
            The new handle. The caller owns it and must free it with `mouse_event_free`.

        Raises:
            Error: If it could not be created.
        """
        var out = _Out(Optional[GhosttyMouseEvent](None))
        var code = self.lib._fn_ghostty_mouse_event_new(allocator, out.ptr())
        _check(code, "ghostty_mouse_event_new")
        if not out.value():
            raise Error("ghostty_mouse_event_new succeeded but returned NULL")
        return out.value().value()

    def mouse_encoder_new(self, allocator: Optional[GhosttyAllocator] = None) raises -> GhosttyMouseEncoder:
        """Create a mouse encoder using the given or default allocator.

        Args:
            allocator: The allocator, or None for the library's default.

        Returns:
            The new handle. The caller owns it and must free it with `mouse_encoder_free`.

        Raises:
            Error: If it could not be created.
        """
        var out = _Out(Optional[GhosttyMouseEncoder](None))
        var code = self.lib._fn_ghostty_mouse_encoder_new(allocator, out.ptr())
        _check(code, "ghostty_mouse_encoder_new")
        if not out.value():
            raise Error("ghostty_mouse_encoder_new succeeded but returned NULL")
        return out.value().value()

    def mouse_event_free(self, event: GhosttyMouseEvent):
        """Free a mouse event.

        Args:
            event: The event to free.
        """
        self.lib._fn_ghostty_mouse_event_free(event)

    def mouse_event_set_action(self, event: GhosttyMouseEvent, action: GhosttyMouseAction) -> GhosttyResult:
        """Set the event action.

        Args:
            event: The event.
            action: One of the `GHOSTTY_MOUSE_ACTION_*` constants.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_mouse_event_set_action(event, action)

    def mouse_event_get_action(self, event: GhosttyMouseEvent) -> GhosttyMouseAction:
        """Get the event action.

        Args:
            event: The event.

        Returns:
            One of the `GHOSTTY_MOUSE_ACTION_*` constants.
        """
        return self.lib._fn_ghostty_mouse_event_get_action(event)

    def mouse_event_set_button(self, event: GhosttyMouseEvent, button: GhosttyMouseButton) -> GhosttyResult:
        """Set the event button.

        Args:
            event: The event.
            button: One of the `GHOSTTY_MOUSE_BUTTON_*` constants.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_mouse_event_set_button(event, button)

    def mouse_event_clear_button(self, event: GhosttyMouseEvent) -> GhosttyResult:
        """Set the event button to none, as for motion with no button held.

        Args:
            event: The event.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_mouse_event_clear_button(event)

    def mouse_event_get_button(self, event: GhosttyMouseEvent, out_button: MutExternalPointer[GhosttyMouseButton]) -> GhosttyResult:
        """Get the event button.

        Args:
            event: The event.
            out_button: Receives the button, written only on success.

        Returns:
            The result code: `GHOSTTY_NO_VALUE` if the event has no button.
        """
        return self.lib._fn_ghostty_mouse_event_get_button(event, out_button)

    def mouse_event_set_mods(self, event: GhosttyMouseEvent, mods: GhosttyMods) -> GhosttyResult:
        """Set the modifiers held during the event.

        Args:
            event: The event.
            mods: A bitmask of `GHOSTTY_MODS_*` values.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_mouse_event_set_mods(event, mods)

    def mouse_event_get_mods(self, event: GhosttyMouseEvent) -> GhosttyMods:
        """Get the modifiers held during the event.

        Args:
            event: The event.

        Returns:
            A bitmask of `GHOSTTY_MODS_*` values.
        """
        return self.lib._fn_ghostty_mouse_event_get_mods(event)

    def mouse_event_set_position(self, event: GhosttyMouseEvent, position: GhosttyMousePosition) -> GhosttyResult:
        """Set the event position.

        Args:
            event: The event.
            position: The position in surface pixels.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_mouse_event_set_position(event, position)

    def mouse_event_get_position(self, event: GhosttyMouseEvent) -> GhosttyMousePosition:
        """Get the event position.

        Args:
            event: The event.

        Returns:
            The position in surface pixels.
        """
        return self.lib._fn_ghostty_mouse_event_get_position(event)

    def mouse_encoder_free(self, encoder: GhosttyMouseEncoder):
        """Free a mouse encoder.

        Args:
            encoder: The encoder to free.
        """
        self.lib._fn_ghostty_mouse_encoder_free(encoder)

    def mouse_encoder_set(self, encoder: GhosttyMouseEncoder, option: GhosttyMouseEncoderOption, value: Optional[ImmutExternalPointer[NoneType]]) -> GhosttyResult:
        """Set a mouse encoder option.

        Args:
            encoder: The encoder.
            option: One of the `GHOSTTY_MOUSE_ENCODER_OPT_*` constants.
            value: Pointer to the value, or `None` to reset the option to its default.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_mouse_encoder_set(encoder, option, value)

    def mouse_encoder_set_from_terminal(self, encoder: GhosttyMouseEncoder, terminal: GhosttyTerminal) -> GhosttyResult:
        """Set the tracking mode and format from a terminal's current modes.

        Args:
            encoder: The encoder.
            terminal: The terminal to copy the tracking mode and format from.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_mouse_encoder_set_from_terminal(encoder, terminal)

    def mouse_encoder_reset(self, encoder: GhosttyMouseEncoder) -> GhosttyResult:
        """Forget the last tracked cell used to skip repeated motion.

        Args:
            encoder: The encoder.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_mouse_encoder_reset(encoder)

    def mouse_encoder_encode(self, encoder: GhosttyMouseEncoder, event: GhosttyMouseEvent, buf: MutExternalPointer[UInt8], buf_len: c_size_t, out_written: MutExternalPointer[c_size_t]) -> GhosttyResult:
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
        return self.lib._fn_ghostty_mouse_encoder_encode(encoder, event, buf, buf_len, out_written)

    # --- Render state ---

    def render_state_new(self, allocator: Optional[GhosttyAllocator] = None) raises -> GhosttyRenderState:
        """Create a render state using the given or default allocator.

        Args:
            allocator: The allocator, or None for the library's default.

        Returns:
            The new handle. The caller owns it and must free it with `render_state_free`.

        Raises:
            Error: If it could not be created.
        """
        var out = _Out(Optional[GhosttyRenderState](None))
        var code = self.lib._fn_ghostty_render_state_new(allocator, out.ptr())
        _check(code, "ghostty_render_state_new")
        if not out.value():
            raise Error("ghostty_render_state_new succeeded but returned NULL")
        return out.value().value()

    def render_state_row_iterator_new(self, allocator: Optional[GhosttyAllocator] = None) raises -> GhosttyRenderStateRowIterator:
        """Create an empty row iterator. Populate it with `GHOSTTY_RENDER_STATE_DATA_ROW_ITERATOR`.

        Args:
            allocator: The allocator, or None for the library's default.

        Returns:
            The new handle. The caller owns it and must free it with `render_state_row_iterator_free`.

        Raises:
            Error: If it could not be created.
        """
        var out = _Out(Optional[GhosttyRenderStateRowIterator](None))
        var code = self.lib._fn_ghostty_render_state_row_iterator_new(allocator, out.ptr())
        _check(code, "ghostty_render_state_row_iterator_new")
        if not out.value():
            raise Error("ghostty_render_state_row_iterator_new succeeded but returned NULL")
        return out.value().value()

    def render_state_row_cells_new(self, allocator: Optional[GhosttyAllocator] = None) raises -> GhosttyRenderStateRowCells:
        """Create an empty row cells iterator. Populate it with `GHOSTTY_RENDER_STATE_ROW_DATA_CELLS`.

        Args:
            allocator: The allocator, or None for the library's default.

        Returns:
            The new handle. The caller owns it and must free it with `render_state_row_cells_free`.

        Raises:
            Error: If it could not be created.
        """
        var out = _Out(Optional[GhosttyRenderStateRowCells](None))
        var code = self.lib._fn_ghostty_render_state_row_cells_new(allocator, out.ptr())
        _check(code, "ghostty_render_state_row_cells_new")
        if not out.value():
            raise Error("ghostty_render_state_row_cells_new succeeded but returned NULL")
        return out.value().value()

    def render_state_free(self, state: GhosttyRenderState):
        """Free a render state.

        Args:
            state: The render state to free.
        """
        self.lib._fn_ghostty_render_state_free(state)

    def render_state_update(self, state: GhosttyRenderState, terminal: GhosttyTerminal) -> GhosttyResult:
        """Update a render state from a terminal: a begin and end update in one call.

        Args:
            state: The render state.
            terminal: The terminal to read.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_render_state_update(state, terminal)

    def render_state_begin_update(self, state: GhosttyRenderState, terminal: GhosttyTerminal) -> GhosttyResult:
        """Begin an update: the only phase that reads the terminal.

        Args:
            state: The render state.
            terminal: The terminal to read.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_render_state_begin_update(state, terminal)

    def render_state_end_update(self, state: GhosttyRenderState) -> GhosttyResult:
        """Finish an update. Safe while the terminal is being modified.

        Args:
            state: The render state.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_render_state_end_update(state)

    def render_state_clean(self, state: GhosttyRenderState) -> GhosttyResult:
        """Mark all dirty state, global and per row, as consumed.

        Args:
            state: The render state.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_render_state_clean(state)

    def render_state_get(self, state: GhosttyRenderState, data: GhosttyRenderStateData, out_ptr: MutExternalPointer[NoneType]) -> GhosttyResult:
        """Read a piece of render state.

        Args:
            state: The render state.
            data: One of the `GHOSTTY_RENDER_STATE_DATA_*` constants.
            out_ptr: Where to write the value. Its type is listed on the data key.

        Returns:
            The result code. `GHOSTTY_NO_VALUE` if the value is unset.
        """
        return self.lib._fn_ghostty_render_state_get(state, data, out_ptr)

    def render_state_set(self, state: GhosttyRenderState, option: GhosttyRenderStateOption, value: Optional[ImmutExternalPointer[NoneType]]) -> GhosttyResult:
        """Set a render state option.

        Args:
            state: The render state.
            option: One of the `GHOSTTY_RENDER_STATE_OPT_*` constants.
            value: Pointer to the value, or `None` to reset it where the option allows.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_render_state_set(state, option, value)

    def render_state_row_iterator_free(self, iterator: GhosttyRenderStateRowIterator):
        """Free a row iterator.

        Args:
            iterator: The iterator to free.
        """
        self.lib._fn_ghostty_render_state_row_iterator_free(iterator)

    def render_state_row_iterator_next(self, iterator: GhosttyRenderStateRowIterator) -> c_bool:
        """Move a row iterator to the next row.

        Args:
            iterator: The iterator.

        Returns:
            1 if it moved to a row, 0 at the end.
        """
        return self.lib._fn_ghostty_render_state_row_iterator_next(iterator)

    def render_state_row_iterator_next_dirty(self, iterator: GhosttyRenderStateRowIterator, out_y: MutExternalPointer[UInt16]) -> c_bool:
        """Move a row iterator to the next row that needs a redraw.

        Args:
            iterator: The iterator.
            out_y: Receives the row's position in the iterator, written only when moving.

        Returns:
            1 if it moved to a row, 0 at the end.
        """
        return self.lib._fn_ghostty_render_state_row_iterator_next_dirty(iterator, out_y)

    def render_state_row_get(self, iterator: GhosttyRenderStateRowIterator, data: GhosttyRenderStateRowData, out_ptr: MutExternalPointer[NoneType]) -> GhosttyResult:
        """Read data for the current row.

        Args:
            iterator: The iterator, positioned on a row.
            data: One of the `GHOSTTY_RENDER_STATE_ROW_DATA_*` constants.
            out_ptr: Where to write the value.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_render_state_row_get(iterator, data, out_ptr)

    def render_state_row_set(self, iterator: GhosttyRenderStateRowIterator, option: GhosttyRenderStateRowOption, value: Optional[ImmutExternalPointer[NoneType]]) -> GhosttyResult:
        """Set an option on the current row.

        Args:
            iterator: The iterator, positioned on a row.
            option: One of the `GHOSTTY_RENDER_STATE_ROW_OPT_*` constants.
            value: Pointer to the value.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_render_state_row_set(iterator, option, value)

    def render_state_row_cells_free(self, cells: GhosttyRenderStateRowCells):
        """Free a row cells iterator.

        Args:
            cells: The cells iterator to free.
        """
        self.lib._fn_ghostty_render_state_row_cells_free(cells)

    def render_state_row_cells_next(self, cells: GhosttyRenderStateRowCells) -> c_bool:
        """Move a row cells iterator to the next cell.

        Args:
            cells: The cells iterator.

        Returns:
            1 if it moved to a cell, 0 at the end.
        """
        return self.lib._fn_ghostty_render_state_row_cells_next(cells)

    def render_state_row_cells_select(self, cells: GhosttyRenderStateRowCells, x: UInt16) -> GhosttyResult:
        """Move a row cells iterator to a column.

        Args:
            cells: The cells iterator.
            x: The zero-based column.

        Returns:
            The result code. `GHOSTTY_INVALID_VALUE` if `x` is out of range.
        """
        return self.lib._fn_ghostty_render_state_row_cells_select(cells, x)

    def render_state_row_cells_get(self, cells: GhosttyRenderStateRowCells, data: GhosttyRenderStateRowCellsData, out_ptr: MutExternalPointer[NoneType]) -> GhosttyResult:
        """Read data for the current cell.

        Args:
            cells: The cells iterator, positioned on a cell.
            data: One of the `GHOSTTY_RENDER_STATE_ROW_CELLS_DATA_*` constants.
            out_ptr: Where to write the value.

        Returns:
            The result code. `GHOSTTY_NO_VALUE` if the value is unset.
        """
        return self.lib._fn_ghostty_render_state_row_cells_get(cells, data, out_ptr)

    # --- Screen, grid references and styles ---

    def cell_get(self, cell: GhosttyCell, data: GhosttyCellData, out_ptr: MutExternalPointer[NoneType]) -> GhosttyResult:
        """Read a field of a packed cell value.

        Args:
            cell: The cell value.
            data: One of the `GHOSTTY_CELL_DATA_*` constants.
            out_ptr: Where to write the value. Its type is listed on the data key.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_cell_get(cell, data, out_ptr)

    def row_get(self, row: GhosttyRow, data: GhosttyRowData, out_ptr: MutExternalPointer[NoneType]) -> GhosttyResult:
        """Read a field of a row value.

        Args:
            row: The row value.
            data: One of the `GHOSTTY_ROW_DATA_*` constants.
            out_ptr: Where to write the value. Its type is listed on the data key.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_row_get(row, data, out_ptr)

    def grid_ref_cell(self, grid_ref: ImmutExternalPointer[GhosttyGridRef], out_cell: MutExternalPointer[GhosttyCell]) -> GhosttyResult:
        """Get the cell a grid reference points at.

        Args:
            grid_ref: The grid reference.
            out_cell: Where to write the cell.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_grid_ref_cell(grid_ref, out_cell)

    def grid_ref_row(self, grid_ref: ImmutExternalPointer[GhosttyGridRef], out_row: MutExternalPointer[GhosttyRow]) -> GhosttyResult:
        """Get the row of the cell a grid reference points at.

        Args:
            grid_ref: The grid reference.
            out_row: Where to write the row.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_grid_ref_row(grid_ref, out_row)

    def grid_ref_graphemes(self, grid_ref: ImmutExternalPointer[GhosttyGridRef], buf: MutExternalPointer[UInt32], buf_len: c_size_t, out_written: MutExternalPointer[c_size_t]) -> GhosttyResult:
        """Copy the codepoints of the cell's grapheme cluster.

        Args:
            grid_ref: The grid reference.
            buf: Where to write the codepoints.
            buf_len: Capacity of `buf` in codepoints.
            out_written: Receives the number written, or needed on `GHOSTTY_OUT_OF_SPACE`.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_grid_ref_graphemes(grid_ref, buf, buf_len, out_written)

    def grid_ref_hyperlink_uri(self, grid_ref: ImmutExternalPointer[GhosttyGridRef], buf: MutExternalPointer[UInt8], buf_len: c_size_t, out_written: MutExternalPointer[c_size_t]) -> GhosttyResult:
        """Copy the cell's hyperlink URI. A cell without a link writes 0 bytes.

        Args:
            grid_ref: The grid reference.
            buf: Where to write the URI bytes.
            buf_len: Capacity of `buf` in bytes.
            out_written: Receives the number written, or needed on `GHOSTTY_OUT_OF_SPACE`.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_grid_ref_hyperlink_uri(grid_ref, buf, buf_len, out_written)

    def grid_ref_style(self, grid_ref: ImmutExternalPointer[GhosttyGridRef], out_style: MutExternalPointer[GhosttyStyle]) -> GhosttyResult:
        """Get the style of the cell a grid reference points at.

        Args:
            grid_ref: The grid reference.
            out_style: Where to write the style.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_grid_ref_style(grid_ref, out_style)

    def style_default(self, style: MutExternalPointer[GhosttyStyle]):
        """Reset a style to the default: no colors and no attributes.

        Args:
            style: The style to reset.
        """
        self.lib._fn_ghostty_style_default(style)

    def style_is_default(self, style: ImmutExternalPointer[GhosttyStyle]) -> Bool:
        """Check whether a style is the default style.

        Args:
            style: The style to check.

        Returns:
            The result.
        """
        return self.lib._fn_ghostty_style_is_default(style) != 0

    def tracked_grid_ref_free(self, grid_ref: GhosttyTrackedGridRef):
        """Free a tracked grid reference.

        Args:
            grid_ref: The tracked reference.
        """
        self.lib._fn_ghostty_tracked_grid_ref_free(grid_ref)

    def tracked_grid_ref_has_value(self, grid_ref: GhosttyTrackedGridRef) -> Bool:
        """Check whether a tracked grid reference still points at a cell.

        Args:
            grid_ref: The tracked reference.

        Returns:
            The result.
        """
        return self.lib._fn_ghostty_tracked_grid_ref_has_value(grid_ref) != 0

    def tracked_grid_ref_point(self, grid_ref: GhosttyTrackedGridRef, tag: GhosttyPointTag, out_point: MutExternalPointer[GhosttyPointCoordinate]) -> GhosttyResult:
        """Get the position of a tracked grid reference.

        Args:
            grid_ref: The tracked reference.
            tag: The coordinate system, one of the `GHOSTTY_POINT_TAG_*` constants.
            out_point: Where to write the coordinate.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_tracked_grid_ref_point(grid_ref, tag, out_point)

    def tracked_grid_ref_set(self, grid_ref: GhosttyTrackedGridRef, terminal: GhosttyTerminal, point: GhosttyPoint) -> GhosttyResult:
        """Move a tracked grid reference to a new point.

        Args:
            grid_ref: The tracked reference.
            terminal: The terminal that created it.
            point: The new point to track.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_tracked_grid_ref_set(grid_ref, terminal, point)

    def tracked_grid_ref_snapshot(self, grid_ref: GhosttyTrackedGridRef, out_ref: MutExternalPointer[GhosttyGridRef]) -> GhosttyResult:
        """Snapshot a tracked grid reference into an untracked one.

        Args:
            grid_ref: The tracked reference.
            out_ref: Where to write the untracked snapshot.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_tracked_grid_ref_snapshot(grid_ref, out_ref)

    def terminal_grid_ref(self, terminal: GhosttyTerminal, point: GhosttyPoint, out_ref: MutExternalPointer[GhosttyGridRef]) -> GhosttyResult:
        """Resolve a point to a grid reference.

        Args:
            terminal: The terminal.
            point: The point to resolve.
            out_ref: Where to write the reference.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_terminal_grid_ref(terminal, point, out_ref)

    def terminal_grid_ref_track(self, terminal: GhosttyTerminal, point: GhosttyPoint) raises -> GhosttyTrackedGridRef:
        """Create a tracked grid reference that follows its cell.

        Args:
            terminal: The terminal.
            point: The point to track.

        Returns:
            The new handle. The caller owns it and must free it.

        Raises:
            Error: If it could not be created.
        """
        var out = _Out(Optional[GhosttyTrackedGridRef](None))
        var code = self.lib._fn_ghostty_terminal_grid_ref_track(terminal, point, out.ptr())
        _check(code, "ghostty_terminal_grid_ref_track")
        if not out.value():
            raise Error("ghostty_terminal_grid_ref_track succeeded but returned NULL")
        return out.value().value()

    def terminal_point_from_grid_ref(self, terminal: GhosttyTerminal, grid_ref: ImmutExternalPointer[GhosttyGridRef], tag: GhosttyPointTag, out_point: MutExternalPointer[GhosttyPointCoordinate]) -> GhosttyResult:
        """Convert a grid reference to a point.

        Args:
            terminal: The terminal.
            grid_ref: The grid reference.
            tag: The coordinate system, one of the `GHOSTTY_POINT_TAG_*` constants.
            out_point: Where to write the coordinate.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_terminal_point_from_grid_ref(terminal, grid_ref, tag, out_point)

    # --- Selection ---

    def selection_gesture_event_new(self, type: GhosttySelectionGestureEventType, allocator: Optional[GhosttyAllocator] = None) raises -> GhosttySelectionGestureEvent:
        """Create a reusable selection gesture event of a fixed type.

        Args:
            type: One of the `GHOSTTY_SELECTION_GESTURE_EVENT_TYPE_*` constants.
            allocator: The allocator, or None for the library's default.

        Returns:
            The new handle. The caller owns it and must free it.

        Raises:
            Error: If it could not be created.
        """
        var out = _Out(Optional[GhosttySelectionGestureEvent](None))
        var code = self.lib._fn_ghostty_selection_gesture_event_new(allocator, out.ptr(), type)
        _check(code, "ghostty_selection_gesture_event_new")
        if not out.value():
            raise Error("ghostty_selection_gesture_event_new succeeded but returned NULL")
        return out.value().value()

    def selection_gesture_event_free(self, event: GhosttySelectionGestureEvent):
        """Free a selection gesture event.

        Args:
            event: The event.
        """
        self.lib._fn_ghostty_selection_gesture_event_free(event)

    def selection_gesture_event_set(self, event: GhosttySelectionGestureEvent, option: GhosttySelectionGestureEventOption, value: Optional[ImmutExternalPointer[NoneType]]) -> GhosttyResult:
        """Set or clear an option on a selection gesture event.

        Args:
            event: The event.
            option: One of the `GHOSTTY_SELECTION_GESTURE_EVENT_OPT_*` constants.
            value: Pointer to the value, or `None` to clear the option.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_selection_gesture_event_set(event, option, value)

    def selection_gesture_event(self, gesture: GhosttySelectionGesture, terminal: GhosttyTerminal, event: GhosttySelectionGestureEvent, out_selection: MutExternalPointer[GhosttySelection]) -> GhosttyResult:
        """Apply a gesture event and get the resulting selection.

        Args:
            gesture: The gesture.
            terminal: The terminal.
            event: The event.
            out_selection: Where to write the resulting selection.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_selection_gesture_event(gesture, terminal, event, out_selection)

    def selection_gesture_new(self, allocator: Optional[GhosttyAllocator] = None) raises -> GhosttySelectionGesture:
        """Create selection gesture state.

        Args:
            allocator: The allocator, or None for the library's default.

        Returns:
            The new handle. The caller owns it and must free it.

        Raises:
            Error: If it could not be created.
        """
        var out = _Out(Optional[GhosttySelectionGesture](None))
        var code = self.lib._fn_ghostty_selection_gesture_new(allocator, out.ptr())
        _check(code, "ghostty_selection_gesture_new")
        if not out.value():
            raise Error("ghostty_selection_gesture_new succeeded but returned NULL")
        return out.value().value()

    def selection_gesture_free(self, gesture: GhosttySelectionGesture, terminal: Optional[GhosttyTerminal]):
        """Free selection gesture state.

        Args:
            gesture: The gesture.
            terminal: The terminal last used with it, or `None` if it was freed.
        """
        self.lib._fn_ghostty_selection_gesture_free(gesture, terminal)

    def selection_gesture_reset(self, gesture: GhosttySelectionGesture, terminal: GhosttyTerminal):
        """Cancel any active click sequence.

        Args:
            gesture: The gesture.
            terminal: The terminal last used with it.
        """
        self.lib._fn_ghostty_selection_gesture_reset(gesture, terminal)

    def selection_gesture_get(self, gesture: GhosttySelectionGesture, terminal: GhosttyTerminal, data: GhosttySelectionGestureData, value: MutExternalPointer[NoneType]) -> GhosttyResult:
        """Read gesture state.

        Args:
            gesture: The gesture.
            terminal: The terminal.
            data: One of the `GHOSTTY_SELECTION_GESTURE_DATA_*` constants.
            value: Where to write the value. Its type is listed on the data key.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_selection_gesture_get(gesture, terminal, data, value)

    def terminal_select_word(self, terminal: GhosttyTerminal, options: ImmutExternalPointer[GhosttyTerminalSelectWordOptions], out_selection: MutExternalPointer[GhosttySelection]) -> GhosttyResult:
        """Select the word under a cell.

        Args:
            terminal: The terminal.
            options: The options.
            out_selection: Where to write the selection.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_terminal_select_word(terminal, options, out_selection)

    def terminal_select_word_between(self, terminal: GhosttyTerminal, options: ImmutExternalPointer[GhosttyTerminalSelectWordBetweenOptions], out_selection: MutExternalPointer[GhosttySelection]) -> GhosttyResult:
        """Select the first word found between two cells.

        Args:
            terminal: The terminal.
            options: The options.
            out_selection: Where to write the selection.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_terminal_select_word_between(terminal, options, out_selection)

    def terminal_select_line(self, terminal: GhosttyTerminal, options: ImmutExternalPointer[GhosttyTerminalSelectLineOptions], out_selection: MutExternalPointer[GhosttySelection]) -> GhosttyResult:
        """Select the line under a cell.

        Args:
            terminal: The terminal.
            options: The options.
            out_selection: Where to write the selection.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_terminal_select_line(terminal, options, out_selection)

    def terminal_select_all(self, terminal: GhosttyTerminal, out_selection: MutExternalPointer[GhosttySelection]) -> GhosttyResult:
        """Select all selectable content.

        Args:
            terminal: The terminal.
            out_selection: Where to write the selection.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_terminal_select_all(terminal, out_selection)

    def terminal_select_output(self, terminal: GhosttyTerminal, grid_ref: ImmutExternalPointer[GhosttyGridRef], out_selection: MutExternalPointer[GhosttySelection]) -> GhosttyResult:
        """Select the command output around a cell.

        Args:
            terminal: The terminal.
            grid_ref: A cell inside the command output.
            out_selection: Where to write the selection.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_terminal_select_output(terminal, grid_ref, out_selection)

    def terminal_selection_adjust(self, terminal: GhosttyTerminal, selection: MutExternalPointer[GhosttySelection], adjustment: GhosttySelectionAdjust) -> GhosttyResult:
        """Move a selection's logical end.

        Args:
            terminal: The terminal.
            selection: The selection to adjust in place.
            adjustment: One of the `GHOSTTY_SELECTION_ADJUST_*` constants.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_terminal_selection_adjust(terminal, selection, adjustment)

    def terminal_selection_order(self, terminal: GhosttyTerminal, selection: ImmutExternalPointer[GhosttySelection], out_order: MutExternalPointer[GhosttySelectionOrder]) -> GhosttyResult:
        """Get the order of a selection's ends.

        Args:
            terminal: The terminal.
            selection: The selection.
            out_order: Where to write the order.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_terminal_selection_order(terminal, selection, out_order)

    def terminal_selection_ordered(self, terminal: GhosttyTerminal, selection: ImmutExternalPointer[GhosttySelection], desired: GhosttySelectionOrder, out_selection: MutExternalPointer[GhosttySelection]) -> GhosttyResult:
        """Get a copy of a selection with its ends in the requested order.

        Args:
            terminal: The terminal.
            selection: The selection.
            desired: One of the `GHOSTTY_SELECTION_ORDER_*` constants.
            out_selection: Where to write the reordered selection.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_terminal_selection_ordered(terminal, selection, desired, out_selection)

    def terminal_selection_contains(self, terminal: GhosttyTerminal, selection: ImmutExternalPointer[GhosttySelection], point: GhosttyPoint, out_contains: MutExternalPointer[c_bool]) -> GhosttyResult:
        """Test whether a point is inside a selection.

        Args:
            terminal: The terminal.
            selection: The selection.
            point: The point to test.
            out_contains: Where to write the result.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_terminal_selection_contains(terminal, selection, point, out_contains)

    def terminal_selection_equal(self, terminal: GhosttyTerminal, a: ImmutExternalPointer[GhosttySelection], b: ImmutExternalPointer[GhosttySelection], out_equal: MutExternalPointer[c_bool]) -> GhosttyResult:
        """Test whether two selections are equal.

        Args:
            terminal: The terminal.
            a: The first selection.
            b: The second selection.
            out_equal: Where to write the result.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_terminal_selection_equal(terminal, a, b, out_equal)

    # --- Search ---

    def search_new(self, terminal: GhosttyTerminal, allocator: Optional[GhosttyAllocator] = None) raises -> GhosttySearch:
        """Create a search bound to a terminal.

        Args:
            terminal: The terminal to search.
            allocator: The allocator, or None for the library's default.

        Returns:
            The new handle. The caller owns it and must free it.

        Raises:
            Error: If it could not be created.
        """
        var out = _Out(Optional[GhosttySearch](None))
        var code = self.lib._fn_ghostty_search_new(allocator, out.ptr(), terminal)
        _check(code, "ghostty_search_new")
        if not out.value():
            raise Error("ghostty_search_new succeeded but returned NULL")
        return out.value().value()

    def search_free(self, search: GhosttySearch):
        """Free a search.

        Args:
            search: The search.
        """
        self.lib._fn_ghostty_search_free(search)

    def search_tick(self, search: GhosttySearch, out_status: MutExternalPointer[GhosttySearchStatus]) -> GhosttyResult:
        """Make a bounded amount of search progress without reading the terminal.

        Args:
            search: The search.
            out_status: Where to write the status.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_search_tick(search, out_status)

    def search_feed(self, search: GhosttySearch) -> GhosttyResult:
        """Read the terminal to update the search.

        Args:
            search: The search.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_search_feed(search)

    def search_run(self, search: GhosttySearch) -> GhosttyResult:
        """Feed and tick until the search is caught up with the terminal.

        Args:
            search: The search.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_search_run(search)

    def search_select_next(self, search: GhosttySearch) -> GhosttyResult:
        """Select the next match, toward older content.

        Args:
            search: The search.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_search_select_next(search)

    def search_select_prev(self, search: GhosttySearch) -> GhosttyResult:
        """Select the previous match, toward newer content.

        Args:
            search: The search.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_search_select_prev(search)

    def search_set(self, search: GhosttySearch, option: GhosttySearchOption, value: Optional[ImmutExternalPointer[NoneType]]) -> GhosttyResult:
        """Set a search option.

        Args:
            search: The search.
            option: One of the `GHOSTTY_SEARCH_OPT_*` constants.
            value: Pointer to the value, or `None` where the option allows.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_search_set(search, option, value)

    def search_get(self, search: GhosttySearch, data: GhosttySearchData, value: MutExternalPointer[NoneType]) -> GhosttyResult:
        """Read search state.

        Args:
            search: The search.
            data: One of the `GHOSTTY_SEARCH_DATA_*` constants.
            value: Where to write the value. Its type is listed on the data key.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_search_get(search, data, value)

    # --- Encoders, key encoder setup and paste ---

    def focus_encode(self, event: GhosttyFocusEvent, buf: MutExternalPointer[UInt8], buf_len: c_size_t, out_written: MutExternalPointer[c_size_t]) -> GhosttyResult:
        """Encode a focus in/out report (`CSI I` / `CSI O`).

        Args:
            event: `GHOSTTY_FOCUS_GAINED` or `GHOSTTY_FOCUS_LOST`.
            buf: The buffer to write into.
            buf_len: The size of `buf` in bytes.
            out_written: Receives the bytes written, or the size needed if the result is `GHOSTTY_OUT_OF_SPACE`.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_focus_encode(event, buf, buf_len, out_written)

    def paste_encode(self, data: MutExternalPointer[c_char], data_len: c_size_t, bracketed: Bool, buf: MutExternalPointer[UInt8], buf_len: c_size_t, out_written: MutExternalPointer[c_size_t]) -> GhosttyResult:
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
        return self.lib._fn_ghostty_paste_encode(data, data_len, c_bool(1 if bracketed else 0), buf, buf_len, out_written)

    def size_report_encode(self, style: GhosttySizeReportStyle, size: ImmutExternalPointer[GhosttySizeReportSize], buf: MutExternalPointer[UInt8], buf_len: c_size_t, out_written: MutExternalPointer[c_size_t]) -> GhosttyResult:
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
        return self.lib._fn_ghostty_size_report_encode(style, size, buf, buf_len, out_written)

    def mode_report_encode(self, mode: GhosttyMode, state: GhosttyModeReportState, buf: MutExternalPointer[UInt8], buf_len: c_size_t, out_written: MutExternalPointer[c_size_t]) -> GhosttyResult:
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
        return self.lib._fn_ghostty_mode_report_encode(mode, state, buf, buf_len, out_written)

    def color_scheme_report_encode(self, scheme: GhosttyColorScheme, buf: MutExternalPointer[UInt8], buf_len: c_size_t, out_written: MutExternalPointer[c_size_t]) -> GhosttyResult:
        """Encode a color scheme report (the answer to `CSI ? 996 n`).

        Args:
            scheme: `GHOSTTY_COLOR_SCHEME_LIGHT` or `GHOSTTY_COLOR_SCHEME_DARK`.
            buf: The buffer to write into.
            buf_len: The size of `buf` in bytes.
            out_written: Receives the bytes written, or the size needed if the result is `GHOSTTY_OUT_OF_SPACE`.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_color_scheme_report_encode(scheme, buf, buf_len, out_written)

    def key_encoder_set_from_terminal(self, encoder: GhosttyKeyEncoder, terminal: GhosttyTerminal) -> GhosttyResult:
        """Set a key encoder's options from a terminal's current modes and Kitty keyboard flags.

        Args:
            encoder: The encoder.
            terminal: The terminal.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_key_encoder_set_from_terminal(encoder, terminal)

    def terminal_paste(self, terminal: GhosttyTerminal, paste: ImmutExternalPointer[GhosttyPaste], out_pasted: MutExternalPointer[c_bool]) -> GhosttyResult:
        """Paste into a terminal per its current modes; output goes to the write_pty callback.

        Args:
            terminal: The terminal.
            paste: The paste request.
            out_pasted: Receives nonzero if anything was written.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_terminal_paste(terminal, paste, out_pasted)

    # --- Colors, Unicode widths and build info ---

    def color_parse_x11(self, name: ImmutExternalPointer[c_char], name_len: c_size_t, out_color: MutExternalPointer[GhosttyColorRgb]) -> GhosttyResult:
        """Look up an X11 color name, ignoring case and surrounding blanks.

        Args:
            name: The name bytes.
            name_len: The length of `name` in bytes.
            out_color: Receives the color.

        Returns:
            The result code: `GHOSTTY_INVALID_VALUE` if no color has that name.
        """
        return self.lib._fn_ghostty_color_parse_x11(name, name_len, out_color)

    def color_parse(self, value: ImmutExternalPointer[c_char], value_len: c_size_t, out_color: MutExternalPointer[GhosttyColorRgb]) -> GhosttyResult:
        """Parse a color: an X11 name, hex in 3, 6, 9 or 12 digits, or `rgb:`/`rgbi:` syntax.

        Args:
            value: The color bytes.
            value_len: The length of `value` in bytes.
            out_color: Receives the color.

        Returns:
            The result code: `GHOSTTY_INVALID_VALUE` if parsing failed.
        """
        return self.lib._fn_ghostty_color_parse(value, value_len, out_color)

    def color_parse_palette_entry(self, value: ImmutExternalPointer[c_char], value_len: c_size_t, out_index: MutExternalPointer[UInt8], out_color: MutExternalPointer[GhosttyColorRgb]) -> GhosttyResult:
        """Parse a Ghostty `palette` config entry, `N=COLOR`.

        Args:
            value: The entry bytes.
            value_len: The length of `value` in bytes.
            out_index: Receives the palette index.
            out_color: Receives the color.

        Returns:
            The result code: `GHOSTTY_INVALID_VALUE` if parsing failed.
        """
        return self.lib._fn_ghostty_color_parse_palette_entry(value, value_len, out_index, out_color)

    def color_palette_default(self, out_palette: MutExternalPointer[GhosttyColorRgb]):
        """Write Ghostty's default 256-color palette.

        Args:
            out_palette: Receives exactly 256 colors.
        """
        self.lib._fn_ghostty_color_palette_default(out_palette)

    def color_palette_generate(self, base: Optional[ImmutExternalPointer[GhosttyColorRgb]], skip: Optional[ImmutExternalPointer[GhosttyColorPaletteMask]], background: ImmutExternalPointer[GhosttyColorRgb], foreground: ImmutExternalPointer[GhosttyColorRgb], harmonious: Bool, out_palette: MutExternalPointer[GhosttyColorRgb]):
        """Generate a 256-color palette: the cube and gray ramp from a base palette and the terminal colors.

        Args:
            base: 256 base colors, or None for Ghostty's default palette.
            skip: Indices to keep from `base`, or None for none beyond 0-15.
            background: The terminal background.
            foreground: The terminal foreground.
            harmonious: For light themes, keep the background-to-foreground direction.
            out_palette: Receives exactly 256 colors. May be `base`.
        """
        self.lib._fn_ghostty_color_palette_generate(base, skip, background, foreground, c_bool(1 if harmonious else 0), out_palette)

    def color_luminance(self, color: ImmutExternalPointer[GhosttyColorRgb]) -> Float64:
        """Calculate W3C relative luminance.

        Args:
            color: The color.

        Returns:
            0.0 for black to 1.0 for white.
        """
        return self.lib._fn_ghostty_color_luminance(color)

    def color_perceived_luminance(self, color: ImmutExternalPointer[GhosttyColorRgb]) -> Float64:
        """Calculate perceived luminance; Ghostty treats a background above 0.5 as light.

        Args:
            color: The color.

        Returns:
            0.0 for black to 1.0 for white.
        """
        return self.lib._fn_ghostty_color_perceived_luminance(color)

    def color_contrast(self, a: ImmutExternalPointer[GhosttyColorRgb], b: ImmutExternalPointer[GhosttyColorRgb]) -> Float64:
        """Calculate the WCAG contrast ratio of two colors.

        Args:
            a: The first color.
            b: The second color.

        Returns:
            1.0 for identical colors to 21.0 for black and white.
        """
        return self.lib._fn_ghostty_color_contrast(a, b)

    def color_x11_names(self) -> ImmutExternalPointer[GhosttyColorX11Entry]:
        """Get the X11 color name table, ended by an entry whose name is NULL.

        Returns:
            The first entry, in static memory.
        """
        return self.lib._fn_ghostty_color_x11_names()

    def color_x11_name_count(self) -> c_size_t:
        """Count the X11 color name table's entries.

        Returns:
            The number of entries, not counting the terminator.
        """
        return self.lib._fn_ghostty_color_x11_name_count()

    def unicode_codepoint_width(self, codepoint: UInt32) -> UInt8:
        """Measure one codepoint the way the terminal does.

        Args:
            codepoint: The codepoint.

        Returns:
            Its width in cells: 0, 1 or 2.
        """
        return self.lib._fn_ghostty_unicode_codepoint_width(codepoint)

    def unicode_grapheme_width(self, codepoints: ImmutExternalPointer[UInt32], count: c_size_t, out_width: MutExternalPointer[UInt8]) -> c_size_t:
        """Find and measure the first grapheme cluster, as the terminal does with mode 2027 on.

        Args:
            codepoints: The codepoints.
            count: The number of codepoints.
            out_width: Receives the cluster's width in cells: 0, 1 or 2.

        Returns:
            The number of codepoints in the cluster; 0 only when `count` is 0.
        """
        return self.lib._fn_ghostty_unicode_grapheme_width(codepoints, count, out_width)

    def build_info(self, data: GhosttyBuildInfo, out_value: MutExternalPointer[NoneType]) -> GhosttyResult:
        """Read one fact about how the library was built.

        Args:
            data: One of the `GHOSTTY_BUILD_INFO_*` constants.
            out_value: Receives the value; its type depends on `data`.

        Returns:
            The result code: `GHOSTTY_UNSUPPORTED` if this library does not know `data`.
        """
        return self.lib._fn_ghostty_build_info(data, out_value)

    def version(self) -> ImmutExternalPointer[c_char]:
        """Get the loaded library's version string.

        Returns:
            A NUL-terminated string the library owns.
        """
        return self.lib._fn_ghostty_version()

    # --- Kitty graphics ---

    def kitty_graphics_get(self, graphics: GhosttyKittyGraphics, data: GhosttyKittyGraphicsData, out_ptr: MutExternalPointer[NoneType]) -> GhosttyResult:
        """Read a value from a screen's image storage.

        Args:
            graphics: The storage, from `GHOSTTY_TERMINAL_DATA_KITTY_GRAPHICS`.
            data: One of the `GHOSTTY_KITTY_GRAPHICS_DATA_*` constants.
            out_ptr: Receives the value; its type depends on `data`.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_kitty_graphics_get(graphics, data, out_ptr)

    def kitty_graphics_animation_tick(self, graphics: GhosttyKittyGraphics, now_ms: UInt64, out_next_ms: MutExternalPointer[UInt64]) -> GhosttyResult:
        """Advance playing animations to the frame due at `now_ms`. Invalidates image handles.

        Args:
            graphics: The storage.
            now_ms: The time in milliseconds on a clock that only moves forward.
            out_next_ms: Receives when the next frame is due, on the same clock.

        Returns:
            The result code: `GHOSTTY_NO_VALUE` if nothing is playing.
        """
        return self.lib._fn_ghostty_kitty_graphics_animation_tick(graphics, now_ms, out_next_ms)

    def kitty_graphics_image(self, graphics: GhosttyKittyGraphics, image_id: UInt32) -> Optional[GhosttyKittyGraphicsImage]:
        """Look up a stored image by ID.

        Args:
            graphics: The storage.
            image_id: The image ID.

        Returns:
            The image handle, or None if there is no such image.
        """
        return self.lib._fn_ghostty_kitty_graphics_image(graphics, image_id)

    def kitty_graphics_image_get(self, image: GhosttyKittyGraphicsImage, data: GhosttyKittyGraphicsImageData, out_ptr: MutExternalPointer[NoneType]) -> GhosttyResult:
        """Read a value from a stored image.

        Args:
            image: The image.
            data: One of the `GHOSTTY_KITTY_GRAPHICS_IMAGE_DATA_*` constants.
            out_ptr: Receives the value; its type depends on `data`.

        Returns:
            The result code: `GHOSTTY_NO_VALUE` for pixels that have not arrived.
        """
        return self.lib._fn_ghostty_kitty_graphics_image_get(image, data, out_ptr)

    def kitty_graphics_image_get_multi(self, image: GhosttyKittyGraphicsImage, count: c_size_t, keys: ImmutExternalPointer[GhosttyKittyGraphicsImageData], values: MutExternalPointer[MutExternalPointer[NoneType]], out_written: Optional[MutExternalPointer[c_size_t]]) -> GhosttyResult:
        """Read several values from a stored image in one call.

        Args:
            image: The image.
            count: The number of keys.
            keys: The data keys.
            values: One output pointer for each key.
            out_written: Receives how many values were written, or None.

        Returns:
            The result code of the first key that failed, or success.
        """
        return self.lib._fn_ghostty_kitty_graphics_image_get_multi(image, count, keys, values, out_written)

    def kitty_graphics_placement_iterator_new(self, allocator: Optional[GhosttyAllocator] = None) raises -> GhosttyKittyGraphicsPlacementIterator:
        """Create an empty placement iterator. Fill it with `GHOSTTY_KITTY_GRAPHICS_DATA_PLACEMENT_ITERATOR`.

        Args:
            allocator: The allocator, or None for the library's default.

        Returns:
            The new handle. The caller owns it and must free it with `kitty_graphics_placement_iterator_free`.

        Raises:
            Error: If it could not be created.
        """
        var out = _Out(Optional[GhosttyKittyGraphicsPlacementIterator](None))
        var code = self.lib._fn_ghostty_kitty_graphics_placement_iterator_new(allocator, out.ptr())
        _check(code, "ghostty_kitty_graphics_placement_iterator_new")
        if not out.value():
            raise Error("ghostty_kitty_graphics_placement_iterator_new succeeded but returned NULL")
        return out.value().value()

    def kitty_graphics_placement_iterator_free(self, iterator: GhosttyKittyGraphicsPlacementIterator):
        """Free a placement iterator.

        Args:
            iterator: The iterator.
        """
        self.lib._fn_ghostty_kitty_graphics_placement_iterator_free(iterator)

    def kitty_graphics_placement_iterator_set(self, iterator: GhosttyKittyGraphicsPlacementIterator, option: GhosttyKittyGraphicsPlacementIteratorOption, value: Optional[ImmutExternalPointer[NoneType]]) -> GhosttyResult:
        """Set a placement iterator option.

        Args:
            iterator: The iterator.
            option: One of the `GHOSTTY_KITTY_GRAPHICS_PLACEMENT_ITERATOR_OPT_*` constants.
            value: The value, or None to reset the option.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_kitty_graphics_placement_iterator_set(iterator, option, value)

    def kitty_graphics_placement_next(self, iterator: GhosttyKittyGraphicsPlacementIterator) -> c_bool:
        """Move a placement iterator to the next placement.

        Args:
            iterator: The iterator.

        Returns:
            1 if it moved to a placement, 0 at the end.
        """
        return self.lib._fn_ghostty_kitty_graphics_placement_next(iterator)

    def kitty_graphics_placement_get(self, iterator: GhosttyKittyGraphicsPlacementIterator, data: GhosttyKittyGraphicsPlacementData, out_ptr: MutExternalPointer[NoneType]) -> GhosttyResult:
        """Read a value from the iterator's current placement.

        Args:
            iterator: The iterator, moved to a placement.
            data: One of the `GHOSTTY_KITTY_GRAPHICS_PLACEMENT_DATA_*` constants.
            out_ptr: Receives the value; its type depends on `data`.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_kitty_graphics_placement_get(iterator, data, out_ptr)

    def kitty_graphics_placement_get_multi(self, iterator: GhosttyKittyGraphicsPlacementIterator, count: c_size_t, keys: ImmutExternalPointer[GhosttyKittyGraphicsPlacementData], values: MutExternalPointer[MutExternalPointer[NoneType]], out_written: Optional[MutExternalPointer[c_size_t]]) -> GhosttyResult:
        """Read several values from the iterator's current placement in one call.

        Args:
            iterator: The iterator, moved to a placement.
            count: The number of keys.
            keys: The data keys.
            values: One output pointer for each key.
            out_written: Receives how many values were written, or None.

        Returns:
            The result code of the first key that failed, or success.
        """
        return self.lib._fn_ghostty_kitty_graphics_placement_get_multi(iterator, count, keys, values, out_written)

    def kitty_graphics_placement_rect(self, iterator: GhosttyKittyGraphicsPlacementIterator, image: GhosttyKittyGraphicsImage, terminal: GhosttyTerminal, out_selection: MutExternalPointer[GhosttySelection]) -> GhosttyResult:
        """Get the cells the current placement covers, as a rectangular selection.

        Args:
            iterator: The iterator, moved to a placement.
            image: The placement's image.
            terminal: The terminal.
            out_selection: Receives the rectangle.

        Returns:
            The result code: `GHOSTTY_NO_VALUE` for a virtual placement.
        """
        return self.lib._fn_ghostty_kitty_graphics_placement_rect(iterator, image, terminal, out_selection)

    def kitty_graphics_placement_pixel_size(self, iterator: GhosttyKittyGraphicsPlacementIterator, image: GhosttyKittyGraphicsImage, terminal: GhosttyTerminal, out_width: MutExternalPointer[UInt32], out_height: MutExternalPointer[UInt32]) -> GhosttyResult:
        """Get the size to draw the current placement at, in pixels.

        Args:
            iterator: The iterator, moved to a placement.
            image: The placement's image.
            terminal: The terminal.
            out_width: Receives the width.
            out_height: Receives the height.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_kitty_graphics_placement_pixel_size(iterator, image, terminal, out_width, out_height)

    def kitty_graphics_placement_grid_size(self, iterator: GhosttyKittyGraphicsPlacementIterator, image: GhosttyKittyGraphicsImage, terminal: GhosttyTerminal, out_cols: MutExternalPointer[UInt32], out_rows: MutExternalPointer[UInt32]) -> GhosttyResult:
        """Get how many columns and rows the current placement covers.

        Args:
            iterator: The iterator, moved to a placement.
            image: The placement's image.
            terminal: The terminal.
            out_cols: Receives the columns.
            out_rows: Receives the rows.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_kitty_graphics_placement_grid_size(iterator, image, terminal, out_cols, out_rows)

    def kitty_graphics_placement_viewport_pos(self, iterator: GhosttyKittyGraphicsPlacementIterator, image: GhosttyKittyGraphicsImage, terminal: GhosttyTerminal, out_col: MutExternalPointer[Int32], out_row: MutExternalPointer[Int32]) -> GhosttyResult:
        """Get the current placement's top-left cell relative to the viewport.

        Args:
            iterator: The iterator, moved to a placement.
            image: The placement's image.
            terminal: The terminal.
            out_col: Receives the column.
            out_row: Receives the row, negative when scrolled above the viewport.

        Returns:
            The result code: `GHOSTTY_NO_VALUE` when it is not in the viewport or is virtual.
        """
        return self.lib._fn_ghostty_kitty_graphics_placement_viewport_pos(iterator, image, terminal, out_col, out_row)

    def kitty_graphics_placement_source_rect(self, iterator: GhosttyKittyGraphicsPlacementIterator, image: GhosttyKittyGraphicsImage, out_x: MutExternalPointer[UInt32], out_y: MutExternalPointer[UInt32], out_width: MutExternalPointer[UInt32], out_height: MutExternalPointer[UInt32]) -> GhosttyResult:
        """Get the part of the image the current placement shows, clamped to the image.

        Args:
            iterator: The iterator, moved to a placement.
            image: The placement's image.
            out_x: Receives the left edge in image pixels.
            out_y: Receives the top edge in image pixels.
            out_width: Receives the width in image pixels.
            out_height: Receives the height in image pixels.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_kitty_graphics_placement_source_rect(iterator, image, out_x, out_y, out_width, out_height)

    def kitty_graphics_placement_render_info(self, iterator: GhosttyKittyGraphicsPlacementIterator, image: GhosttyKittyGraphicsImage, terminal: GhosttyTerminal, out_info: MutExternalPointer[GhosttyKittyGraphicsPlacementRenderInfo]) -> GhosttyResult:
        """Get all of the current placement's geometry in one call.

        Args:
            iterator: The iterator, moved to a placement.
            image: The placement's image.
            terminal: The terminal.
            out_info: Receives the geometry. Its `size` must be set.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_kitty_graphics_placement_render_info(iterator, image, terminal, out_info)

    # --- Render state images ---

    def render_state_image_iterator_new(self, allocator: Optional[GhosttyAllocator] = None) raises -> GhosttyRenderStateImageIterator:
        """Create an empty image iterator. Fill it with `GHOSTTY_RENDER_STATE_DATA_IMAGE_ITERATOR`.

        Args:
            allocator: The allocator, or None for the library's default.

        Returns:
            The new handle. The caller owns it and must free it with `render_state_image_iterator_free`.

        Raises:
            Error: If it could not be created.
        """
        var out = _Out(Optional[GhosttyRenderStateImageIterator](None))
        var code = self.lib._fn_ghostty_render_state_image_iterator_new(allocator, out.ptr())
        _check(code, "ghostty_render_state_image_iterator_new")
        if not out.value():
            raise Error("ghostty_render_state_image_iterator_new succeeded but returned NULL")
        return out.value().value()

    def render_state_image_iterator_free(self, iterator: GhosttyRenderStateImageIterator):
        """Free an image iterator.

        Args:
            iterator: The iterator.
        """
        self.lib._fn_ghostty_render_state_image_iterator_free(iterator)

    def render_state_image_iterator_next(self, iterator: GhosttyRenderStateImageIterator) -> c_bool:
        """Move an image iterator to the next placement.

        Args:
            iterator: The iterator.

        Returns:
            1 if it moved to a placement, 0 at the end.
        """
        return self.lib._fn_ghostty_render_state_image_iterator_next(iterator)

    def render_state_image_get(self, iterator: GhosttyRenderStateImageIterator, data: GhosttyRenderStateImageData, out_ptr: MutExternalPointer[NoneType]) -> GhosttyResult:
        """Read a value from the image iterator's current placement.

        Args:
            iterator: The iterator, moved to a placement.
            data: One of the `GHOSTTY_RENDER_STATE_IMAGE_DATA_*` constants.
            out_ptr: Receives the value; its type depends on `data`.

        Returns:
            The result code: `GHOSTTY_NO_VALUE` for a key of another protocol.
        """
        return self.lib._fn_ghostty_render_state_image_get(iterator, data, out_ptr)

    def render_state_image_get_multi(self, iterator: GhosttyRenderStateImageIterator, count: c_size_t, keys: ImmutExternalPointer[GhosttyRenderStateImageData], values: MutExternalPointer[MutExternalPointer[NoneType]], out_written: Optional[MutExternalPointer[c_size_t]]) -> GhosttyResult:
        """Read several values from the image iterator's current placement in one call.

        Args:
            iterator: The iterator, moved to a placement.
            count: The number of keys.
            keys: The data keys.
            values: One output pointer for each key.
            out_written: Receives how many values were written, or None.

        Returns:
            The result code of the first key that failed, or success.
        """
        return self.lib._fn_ghostty_render_state_image_get_multi(iterator, count, keys, values, out_written)

    # --- System interface and allocation ---

    def sys_set(self, option: GhosttySysOption, value: Optional[ImmutExternalPointer[NoneType]]) -> GhosttyResult:
        """Set a process-global system hook. Not thread-safe: set hooks before other threads use the library.

        Args:
            option: One of the `GHOSTTY_SYS_OPT_*` constants.
            value: The function pointer or userdata, or None to clear it.

        Returns:
            The result code: `GHOSTTY_UNSUPPORTED` if this library does not know `option`.
        """
        return self.lib._fn_ghostty_sys_set(option, value)

    def sys_log_stderr(self) -> GhosttySysLogFn:
        """Get the library's built-in log callback, which writes `[level](scope): message` to stderr.

        Returns:
            The callback, ready to pass to `GHOSTTY_SYS_OPT_LOG`.
        """
        return self.lib._fn_ghostty_sys_log_stderr

    def alloc(self, allocator: Optional[GhosttyAllocator], length: c_size_t) -> Optional[MutExternalPointer[UInt8]]:
        """Allocate bytes with a library allocator.

        Args:
            allocator: The allocator, or None for the default.
            length: The number of bytes.

        Returns:
            The memory, or None if the allocation failed.
        """
        return self.lib._fn_ghostty_alloc(allocator, length)

    def free(self, allocator: Optional[GhosttyAllocator], ptr: MutExternalPointer[UInt8], length: c_size_t):
        """Free bytes allocated with `alloc` and the same allocator.

        Args:
            allocator: The allocator, or None for the default.
            ptr: The memory.
            length: Its length in bytes, as allocated.
        """
        self.lib._fn_ghostty_free(allocator, ptr, length)

    # --- Snapshots ---

    def snapshot_encode(self, terminal: GhosttyTerminal, writer: GhosttyWriter) -> GhosttyResult:
        """Encode a complete terminal snapshot through a writer callback.

        Args:
            terminal: The terminal. Nothing may change it during the call.
            writer: Receives the snapshot bytes, in order.

        Returns:
            The result code. `GHOSTTY_IO_ERROR` if the writer refused bytes;
            `GHOSTTY_INVALID_VALUE` if the parser is mid-sequence and
            continuation tracking was off when that input was written.
        """
        return self.lib._fn_ghostty_snapshot_encode(terminal, writer)

    def snapshot_encode_buf(
        self,
        terminal: GhosttyTerminal,
        buf: Optional[MutExternalPointer[UInt8]],
        buf_len: c_size_t,
        out_written: MutExternalPointer[c_size_t],
    ) -> GhosttyResult:
        """Encode a complete terminal snapshot into a buffer.

        Args:
            terminal: The terminal.
            buf: The buffer, or None with `buf_len` 0 to ask for the size.
            buf_len: The buffer's capacity.
            out_written: Receives the bytes written, or the size needed when
                the result is `GHOSTTY_OUT_OF_SPACE`.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_snapshot_encode_buf(terminal, buf, buf_len, out_written)

    def snapshot_encode_alloc(
        self,
        terminal: GhosttyTerminal,
        allocator: Optional[GhosttyAllocator],
        out_ptr: MutExternalPointer[Optional[MutExternalPointer[UInt8]]],
        out_len: MutExternalPointer[c_size_t],
    ) -> GhosttyResult:
        """Encode a complete terminal snapshot into memory the library allocates.

        Free the bytes with `free` and the same allocator.

        Args:
            terminal: The terminal.
            allocator: The allocator, or None for the default.
            out_ptr: Receives the snapshot bytes.
            out_len: Receives their length.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_snapshot_encode_alloc(terminal, allocator, out_ptr, out_len)

    def snapshot_decoder_new(self, reader: GhosttyReader, allocator: Optional[GhosttyAllocator] = None) raises -> GhosttySnapshotDecoder:
        """Create a snapshot decoder that pulls bytes from a reader callback.

        Args:
            reader: The source. It must stay valid until the decoder finishes or is freed.
            allocator: The allocator, or None for the library's default.

        Returns:
            The decoder. Free it with `snapshot_decoder_free`.

        Raises:
            Error: If the decoder could not be created.
        """
        var out = _Out(Optional[GhosttySnapshotDecoder](None))
        _check(self.lib._fn_ghostty_snapshot_decoder_new(allocator, out.ptr(), reader), "ghostty_snapshot_decoder_new")
        return out.value().value()

    def snapshot_decoder_new_buf(self, data: ImmutExternalPointer[UInt8], length: c_size_t, allocator: Optional[GhosttyAllocator] = None) raises -> GhosttySnapshotDecoder:
        """Create a snapshot decoder over bytes in memory, which are not copied.

        Args:
            data: The snapshot. It must stay valid and unchanged until the decoder finishes or is freed.
            length: Its length in bytes.
            allocator: The allocator, or None for the library's default.

        Returns:
            The decoder. Free it with `snapshot_decoder_free`.

        Raises:
            Error: If the decoder could not be created.
        """
        var out = _Out(Optional[GhosttySnapshotDecoder](None))
        _check(
            self.lib._fn_ghostty_snapshot_decoder_new_buf(allocator, out.ptr(), data, length),
            "ghostty_snapshot_decoder_new_buf",
        )
        return out.value().value()

    def snapshot_decoder_free(self, decoder: GhosttySnapshotDecoder):
        """Free a snapshot decoder. A terminal it returned stays yours and usable.

        Args:
            decoder: The decoder.
        """
        self.lib._fn_ghostty_snapshot_decoder_free(decoder)

    def snapshot_decoder_set(
        self,
        decoder: GhosttySnapshotDecoder,
        option: GhosttySnapshotDecoderOption,
        value: Optional[ImmutExternalPointer[NoneType]],
    ) -> GhosttyResult:
        """Set a decoder option before decoding starts.

        Args:
            decoder: The decoder.
            option: One of the `GHOSTTY_SNAPSHOT_DECODER_OPT_*` constants.
            value: A pointer to the value, or None for the default.

        Returns:
            The result code. `GHOSTTY_INVALID_VALUE` once decoding has started.
        """
        return self.lib._fn_ghostty_snapshot_decoder_set(decoder, option, value)

    def snapshot_decoder_ready(
        self, decoder: GhosttySnapshotDecoder, out_terminal: MutExternalPointer[Optional[GhosttyTerminal]]
    ) -> GhosttyResult:
        """Decode the snapshot up to the point where its terminal can be shown.

        Args:
            decoder: The decoder.
            out_terminal: Receives the terminal, which you own. Keep it alive
                until decoding finishes or the decoder is freed.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_snapshot_decoder_ready(decoder, out_terminal)

    def snapshot_decoder_next(self, decoder: GhosttySnapshotDecoder) -> GhosttyResult:
        """Decode one more history page or image's pixels into the terminal from `ready`.

        Args:
            decoder: The decoder.

        Returns:
            `GHOSTTY_SUCCESS` for one record, `GHOSTTY_NO_VALUE` once the snapshot is complete, or an error.
        """
        return self.lib._fn_ghostty_snapshot_decoder_next(decoder)

    def snapshot_decoder_decode(
        self, decoder: GhosttySnapshotDecoder, out_terminal: MutExternalPointer[Optional[GhosttyTerminal]]
    ) -> GhosttyResult:
        """Decode a whole snapshot in one call.

        Args:
            decoder: The decoder.
            out_terminal: Receives the terminal, which you own.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_snapshot_decoder_decode(decoder, out_terminal)

    def snapshot_decoder_get(
        self, decoder: GhosttySnapshotDecoder, data: GhosttySnapshotDecoderData, out_ptr: MutExternalPointer[NoneType]
    ) -> GhosttyResult:
        """Read a value from a snapshot decoder.

        Args:
            decoder: The decoder.
            data: One of the `GHOSTTY_SNAPSHOT_DECODER_DATA_*` constants.
            out_ptr: Receives the value, of the type the constant documents.

        Returns:
            The result code. `GHOSTTY_NO_VALUE` if the value is not available now.
        """
        return self.lib._fn_ghostty_snapshot_decoder_get(decoder, data, out_ptr)

    def snapshot_decoder_get_multi(
        self,
        decoder: GhosttySnapshotDecoder,
        count: c_size_t,
        keys: ImmutExternalPointer[GhosttySnapshotDecoderData],
        values: MutExternalPointer[MutExternalPointer[NoneType]],
        out_written: Optional[MutExternalPointer[c_size_t]],
    ) -> GhosttyResult:
        """Read several values from a snapshot decoder in one call.

        Args:
            decoder: The decoder.
            count: How many keys there are.
            keys: The `GHOSTTY_SNAPSHOT_DECODER_DATA_*` constants to read.
            values: One output pointer per key.
            out_written: Receives how many values were written, or None.

        Returns:
            The result of the first key that failed, or `GHOSTTY_SUCCESS`.
        """
        return self.lib._fn_ghostty_snapshot_decoder_get_multi(decoder, count, keys, values, out_written)

    # --- Writing until a boundary, and continuations ---

    def terminal_vt_write_until(
        self,
        terminal: GhosttyTerminal,
        data: Optional[ImmutExternalPointer[UInt8]],
        length: c_size_t,
        boundaries: UInt32,
        out_stop: MutExternalPointer[GhosttyTerminalWriteStop],
    ) -> GhosttyResult:
        """Feed VT data, stopping right after the first byte that reaches one of `boundaries`.

        Args:
            terminal: The terminal.
            data: The bytes, or None when `length` is 0.
            length: How many there are.
            boundaries: `GHOSTTY_TERMINAL_BOUNDARY_*` flags; nonzero.
            out_stop: Receives where the call stopped. Its `size` must be set.

        Returns:
            `GHOSTTY_SUCCESS` if a boundary was reached, `GHOSTTY_NO_VALUE` if
            all input was consumed without reaching one, or an error.
        """
        return self.lib._fn_ghostty_terminal_vt_write_until(terminal, data, length, boundaries, out_stop)

    def terminal_continuation_write(self, terminal: GhosttyTerminal, writer: GhosttyWriter) -> GhosttyResult:
        """Write the terminal's replay-safe VT continuation through a writer callback.

        Args:
            terminal: The terminal. Continuation tracking must have been on before the input.
            writer: Receives the bytes. It must not use `terminal`.

        Returns:
            The result code. `GHOSTTY_INVALID_VALUE` if tracking is off.
        """
        return self.lib._fn_ghostty_terminal_continuation_write(terminal, writer)

    def terminal_continuation_alloc(
        self,
        terminal: GhosttyTerminal,
        allocator: Optional[GhosttyAllocator],
        out_ptr: MutExternalPointer[Optional[MutExternalPointer[UInt8]]],
        out_len: MutExternalPointer[c_size_t],
    ) -> GhosttyResult:
        """Copy the terminal's replay-safe VT continuation into memory the library allocates.

        Free it with `free` and the same allocator. An empty continuation
        gives no memory and length 0.

        Args:
            terminal: The terminal. Continuation tracking must have been on before the input.
            allocator: The allocator, or None for the default.
            out_ptr: Receives the bytes, or None when empty.
            out_len: Receives their length.

        Returns:
            The result code. `GHOSTTY_INVALID_VALUE` if tracking is off.
        """
        return self.lib._fn_ghostty_terminal_continuation_alloc(terminal, allocator, out_ptr, out_len)

    # --- Batch getters ---

    def terminal_get_multi(
        self,
        terminal: GhosttyTerminal,
        count: c_size_t,
        keys: ImmutExternalPointer[GhosttyTerminalData],
        values: MutExternalPointer[MutExternalPointer[NoneType]],
        out_written: Optional[MutExternalPointer[c_size_t]],
    ) -> GhosttyResult:
        """Read several values from a terminal in one call.

        Processing stops at the first key that fails, including one with no value.

        Args:
            terminal: The terminal.
            count: How many keys there are.
            keys: The `GHOSTTY_TERMINAL_DATA_*` constants to read.
            values: One output pointer per key, each of the type its key documents.
            out_written: Receives how many values were written, or None.

        Returns:
            `GHOSTTY_SUCCESS` if every key succeeded, otherwise the result of the first that failed.
        """
        return self.lib._fn_ghostty_terminal_get_multi(terminal, count, keys, values, out_written)

    def render_state_get_multi(
        self,
        state: GhosttyRenderState,
        count: c_size_t,
        keys: ImmutExternalPointer[GhosttyRenderStateData],
        values: MutExternalPointer[MutExternalPointer[NoneType]],
        out_written: Optional[MutExternalPointer[c_size_t]],
    ) -> GhosttyResult:
        """Read several values from a render state in one call.

        Processing stops at the first key that fails, including one with no value.

        Args:
            state: The state.
            count: How many keys there are.
            keys: The `GHOSTTY_RENDER_STATE_DATA_*` constants to read.
            values: One output pointer per key, each of the type its key documents.
            out_written: Receives how many values were written, or None.

        Returns:
            `GHOSTTY_SUCCESS` if every key succeeded, otherwise the result of the first that failed.
        """
        return self.lib._fn_ghostty_render_state_get_multi(state, count, keys, values, out_written)

    def render_state_row_get_multi(
        self,
        iterator: GhosttyRenderStateRowIterator,
        count: c_size_t,
        keys: ImmutExternalPointer[GhosttyRenderStateRowData],
        values: MutExternalPointer[MutExternalPointer[NoneType]],
        out_written: Optional[MutExternalPointer[c_size_t]],
    ) -> GhosttyResult:
        """Read several values from the row iterator's current row in one call.

        Processing stops at the first key that fails, including one with no value.

        Args:
            iterator: The iterator.
            count: How many keys there are.
            keys: The `GHOSTTY_RENDER_STATE_ROW_DATA_*` constants to read.
            values: One output pointer per key, each of the type its key documents.
            out_written: Receives how many values were written, or None.

        Returns:
            `GHOSTTY_SUCCESS` if every key succeeded, otherwise the result of the first that failed.
        """
        return self.lib._fn_ghostty_render_state_row_get_multi(iterator, count, keys, values, out_written)

    def render_state_row_cells_get_multi(
        self,
        cells: GhosttyRenderStateRowCells,
        count: c_size_t,
        keys: ImmutExternalPointer[GhosttyRenderStateRowCellsData],
        values: MutExternalPointer[MutExternalPointer[NoneType]],
        out_written: Optional[MutExternalPointer[c_size_t]],
    ) -> GhosttyResult:
        """Read several values from the cells cursor's current cell in one call.

        Processing stops at the first key that fails, including one with no value.

        Args:
            cells: The cells.
            count: How many keys there are.
            keys: The `GHOSTTY_RENDER_STATE_ROW_CELLS_DATA_*` constants to read.
            values: One output pointer per key, each of the type its key documents.
            out_written: Receives how many values were written, or None.

        Returns:
            `GHOSTTY_SUCCESS` if every key succeeded, otherwise the result of the first that failed.
        """
        return self.lib._fn_ghostty_render_state_row_cells_get_multi(cells, count, keys, values, out_written)

    def cell_get_multi(
        self,
        cell: GhosttyCell,
        count: c_size_t,
        keys: ImmutExternalPointer[GhosttyCellData],
        values: MutExternalPointer[MutExternalPointer[NoneType]],
        out_written: Optional[MutExternalPointer[c_size_t]],
    ) -> GhosttyResult:
        """Read several values from a cell value in one call.

        Processing stops at the first key that fails, including one with no value.

        Args:
            cell: The cell.
            count: How many keys there are.
            keys: The `GHOSTTY_CELL_DATA_*` constants to read.
            values: One output pointer per key, each of the type its key documents.
            out_written: Receives how many values were written, or None.

        Returns:
            `GHOSTTY_SUCCESS` if every key succeeded, otherwise the result of the first that failed.
        """
        return self.lib._fn_ghostty_cell_get_multi(cell, count, keys, values, out_written)

    def row_get_multi(
        self,
        row: GhosttyRow,
        count: c_size_t,
        keys: ImmutExternalPointer[GhosttyRowData],
        values: MutExternalPointer[MutExternalPointer[NoneType]],
        out_written: Optional[MutExternalPointer[c_size_t]],
    ) -> GhosttyResult:
        """Read several values from a row value in one call.

        Processing stops at the first key that fails, including one with no value.

        Args:
            row: The row.
            count: How many keys there are.
            keys: The `GHOSTTY_ROW_DATA_*` constants to read.
            values: One output pointer per key, each of the type its key documents.
            out_written: Receives how many values were written, or None.

        Returns:
            `GHOSTTY_SUCCESS` if every key succeeded, otherwise the result of the first that failed.
        """
        return self.lib._fn_ghostty_row_get_multi(row, count, keys, values, out_written)

    def search_get_multi(
        self,
        search: GhosttySearch,
        count: c_size_t,
        keys: ImmutExternalPointer[GhosttySearchData],
        values: MutExternalPointer[MutExternalPointer[NoneType]],
        out_written: Optional[MutExternalPointer[c_size_t]],
    ) -> GhosttyResult:
        """Read several values from a search in one call.

        Processing stops at the first key that fails, including one with no value.

        Args:
            search: The search.
            count: How many keys there are.
            keys: The `GHOSTTY_SEARCH_DATA_*` constants to read.
            values: One output pointer per key, each of the type its key documents.
            out_written: Receives how many values were written, or None.

        Returns:
            `GHOSTTY_SUCCESS` if every key succeeded, otherwise the result of the first that failed.
        """
        return self.lib._fn_ghostty_search_get_multi(search, count, keys, values, out_written)

    def selection_gesture_get_multi(
        self,
        gesture: GhosttySelectionGesture,
        terminal: GhosttyTerminal,
        count: c_size_t,
        keys: ImmutExternalPointer[GhosttySelectionGestureData],
        values: MutExternalPointer[MutExternalPointer[NoneType]],
        out_written: Optional[MutExternalPointer[c_size_t]],
    ) -> GhosttyResult:
        """Read several values from a selection gesture in one call.

        Processing stops at the first key that fails, including one with no value.

        Args:
            gesture: The gesture.
            terminal: The terminal.
            count: How many keys there are.
            keys: The `GHOSTTY_SELECTION_GESTURE_DATA_*` constants to read.
            values: One output pointer per key, each of the type its key documents.
            out_written: Receives how many values were written, or None.

        Returns:
            `GHOSTTY_SUCCESS` if every key succeeded, otherwise the result of the first that failed.
        """
        return self.lib._fn_ghostty_selection_gesture_get_multi(gesture, terminal, count, keys, values, out_written)

    # --- Formatter output variants, OSC parser options and type metadata ---

    def formatter_format(self, formatter: GhosttyFormatter, writer: GhosttyWriter) -> GhosttyResult:
        """Format the terminal's current state, passing the output to a writer as it is produced.

        Args:
            formatter: The formatter.
            writer: Receives the output. Its callback must not use the formatter or its terminal.

        Returns:
            The result code. `GHOSTTY_IO_ERROR` if the writer refused output;
            output already written stays written.
        """
        return self.lib._fn_ghostty_formatter_format(formatter, writer)

    def formatter_format_alloc(
        self,
        formatter: GhosttyFormatter,
        allocator: Optional[GhosttyAllocator],
        out_ptr: MutExternalPointer[Optional[MutExternalPointer[UInt8]]],
        out_len: MutExternalPointer[c_size_t],
    ) -> GhosttyResult:
        """Format the terminal's current state into memory the library allocates.

        Free it with `free` and the same allocator. Empty output gives no
        memory and length 0.

        Args:
            formatter: The formatter.
            allocator: The allocator, or None for the default.
            out_ptr: Receives the bytes, or None when empty.
            out_len: Receives their length.

        Returns:
            The result code.
        """
        return self.lib._fn_ghostty_formatter_format_alloc(formatter, allocator, out_ptr, out_len)

    def osc_set(
        self, parser: GhosttyOscParser, option: GhosttyOscOption, value: Optional[ImmutExternalPointer[NoneType]]
    ) -> GhosttyResult:
        """Set an option on an OSC parser. Options survive `osc_reset`.

        Args:
            parser: The parser.
            option: One of the `GHOSTTY_OSC_OPT_*` constants.
            value: The option's input value, or None to restore its default.

        Returns:
            The result code. `GHOSTTY_UNSUPPORTED` for an option this library does not know.
        """
        return self.lib._fn_ghostty_osc_set(parser, option, value)

    def sized_init(self, ptr: Optional[MutExternalPointer[NoneType]], size: c_size_t):
        """Zero a sized struct and store `size` in its `size` field, like `GHOSTTY_INIT_SIZED`.

        Args:
            ptr: The struct, or None to do nothing.
            size: The struct's size in bytes.
        """
        self.lib._fn_ghostty_sized_init(ptr, size)

    def type_json(self) -> ImmutExternalPointer[c_char]:
        """Get the loaded library's C type manifest: layouts, enum values and getter key types, as JSON.

        Returns:
            A NUL-terminated string valid for the life of the process.
        """
        return self.lib._fn_ghostty_type_json()
