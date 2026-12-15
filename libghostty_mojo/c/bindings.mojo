"""Safe wrapper layer around the raw `libghostty-vt` C bindings."""

from std.ffi import c_char, c_int, c_size_t

from libghostty_mojo.c.raw_bindings import _ghostty_vt, c_bool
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
    GhosttyRenderStateOption,
    GhosttyRenderStateRowCells,
    GhosttyRenderStateRowCellsData,
    GhosttyRenderStateRowData,
    GhosttyRenderStateRowIterator,
    GhosttyRenderStateRowOption,
)
from libghostty_mojo.c.terminal import (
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
    GhosttyKey,
    GhosttyKeyAction,
    GhosttyKeyEncoder,
    GhosttyKeyEncoderOption,
    GhosttyKeyEvent,
    GhosttyMods,
    GhosttyOscCommand,
    GhosttyOscCommandData,
    GhosttyOscCommandType,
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

    def osc_new(self) raises -> GhosttyOscParser:
        """Create a new OSC parser using the default allocator.

        Returns:
            The new parser. The caller owns it and must free it with `osc_free`.

        Raises:
            Error: If the parser could not be created.
        """
        var out: Optional[GhosttyOscParser] = None
        var code = self.lib._fn_ghostty_osc_new(None, Pointer(to=out).unsafe_origin_cast[MutUntrackedOrigin]())
        _check(code, "ghostty_osc_new")
        if not out:
            raise Error("ghostty_osc_new succeeded but returned NULL")
        return out.value()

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

    def sgr_new(self) raises -> GhosttySgrParser:
        """Create a new SGR parser using the default allocator.

        Returns:
            The new parser. The caller owns it and must free it with `sgr_free`.

        Raises:
            Error: If the parser could not be created.
        """
        var out: Optional[GhosttySgrParser] = None
        var code = self.lib._fn_ghostty_sgr_new(None, Pointer(to=out).unsafe_origin_cast[MutUntrackedOrigin]())
        _check(code, "ghostty_sgr_new")
        if not out:
            raise Error("ghostty_sgr_new succeeded but returned NULL")
        return out.value()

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

    def key_event_new(self) raises -> GhosttyKeyEvent:
        """Create a new key event using the default allocator.

        Returns:
            The new event. The caller owns it and must free it with `key_event_free`.

        Raises:
            Error: If the event could not be created.
        """
        var out: Optional[GhosttyKeyEvent] = None
        var code = self.lib._fn_ghostty_key_event_new(None, Pointer(to=out).unsafe_origin_cast[MutUntrackedOrigin]())
        _check(code, "ghostty_key_event_new")
        if not out:
            raise Error("ghostty_key_event_new succeeded but returned NULL")
        return out.value()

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

    def key_encoder_new(self) raises -> GhosttyKeyEncoder:
        """Create a new key encoder using the default allocator.

        Returns:
            The new encoder. The caller owns it and must free it with `key_encoder_free`.

        Raises:
            Error: If the encoder could not be created.
        """
        var out: Optional[GhosttyKeyEncoder] = None
        var code = self.lib._fn_ghostty_key_encoder_new(None, Pointer(to=out).unsafe_origin_cast[MutUntrackedOrigin]())
        _check(code, "ghostty_key_encoder_new")
        if not out:
            raise Error("ghostty_key_encoder_new succeeded but returned NULL")
        return out.value()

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

    def terminal_new(self, cols: UInt16, rows: UInt16) raises -> GhosttyTerminal:
        """Create a new terminal using the default allocator.

        Args:
            cols: Width in cells. Must be greater than zero.
            rows: Height in cells. Must be greater than zero.

        Returns:
            The new terminal. The caller owns it and must free it with `terminal_free`.

        Raises:
            Error: If the terminal could not be created.
        """
        var out: Optional[GhosttyTerminal] = None
        var code = self.lib._fn_ghostty_terminal_new(
            None, Pointer(to=out).unsafe_origin_cast[MutUntrackedOrigin](), cols, rows
        )
        _check(code, "ghostty_terminal_new")
        if not out:
            raise Error("ghostty_terminal_new succeeded but returned NULL")
        return out.value()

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

    def formatter_terminal_new(self, terminal: GhosttyTerminal) raises -> GhosttyFormatter:
        """Create a formatter for a terminal's active screen.

        The terminal must outlive the formatter.

        Args:
            terminal: The terminal to format.

        Returns:
            The new formatter. The caller owns it and must free it with `formatter_free`.

        Raises:
            Error: If the formatter could not be created.
        """
        var out: Optional[GhosttyFormatter] = None
        var code = self.lib._fn_ghostty_formatter_terminal_new(
            None, Pointer(to=out).unsafe_origin_cast[MutUntrackedOrigin](), terminal
        )
        _check(code, "ghostty_formatter_terminal_new")
        if not out:
            raise Error("ghostty_formatter_terminal_new succeeded but returned NULL")
        return out.value()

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

    def mouse_event_new(self) raises -> GhosttyMouseEvent:
        """Create a mouse event using the default allocator.

        Returns:
            The new handle. The caller owns it and must free it with `mouse_event_free`.

        Raises:
            Error: If it could not be created.
        """
        var out: Optional[GhosttyMouseEvent] = None
        var code = self.lib._fn_ghostty_mouse_event_new(None, Pointer(to=out).unsafe_origin_cast[MutUntrackedOrigin]())
        _check(code, "ghostty_mouse_event_new")
        if not out:
            raise Error("ghostty_mouse_event_new succeeded but returned NULL")
        return out.value()

    def mouse_encoder_new(self) raises -> GhosttyMouseEncoder:
        """Create a mouse encoder using the default allocator.

        Returns:
            The new handle. The caller owns it and must free it with `mouse_encoder_free`.

        Raises:
            Error: If it could not be created.
        """
        var out: Optional[GhosttyMouseEncoder] = None
        var code = self.lib._fn_ghostty_mouse_encoder_new(None, Pointer(to=out).unsafe_origin_cast[MutUntrackedOrigin]())
        _check(code, "ghostty_mouse_encoder_new")
        if not out:
            raise Error("ghostty_mouse_encoder_new succeeded but returned NULL")
        return out.value()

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

    def render_state_new(self) raises -> GhosttyRenderState:
        """Create a render state using the default allocator.

        Returns:
            The new handle. The caller owns it and must free it with `render_state_free`.

        Raises:
            Error: If it could not be created.
        """
        var out: Optional[GhosttyRenderState] = None
        var code = self.lib._fn_ghostty_render_state_new(None, Pointer(to=out).unsafe_origin_cast[MutUntrackedOrigin]())
        _check(code, "ghostty_render_state_new")
        if not out:
            raise Error("ghostty_render_state_new succeeded but returned NULL")
        return out.value()

    def render_state_row_iterator_new(self) raises -> GhosttyRenderStateRowIterator:
        """Create an empty row iterator. Populate it with `GHOSTTY_RENDER_STATE_DATA_ROW_ITERATOR`.

        Returns:
            The new handle. The caller owns it and must free it with `render_state_row_iterator_free`.

        Raises:
            Error: If it could not be created.
        """
        var out: Optional[GhosttyRenderStateRowIterator] = None
        var code = self.lib._fn_ghostty_render_state_row_iterator_new(None, Pointer(to=out).unsafe_origin_cast[MutUntrackedOrigin]())
        _check(code, "ghostty_render_state_row_iterator_new")
        if not out:
            raise Error("ghostty_render_state_row_iterator_new succeeded but returned NULL")
        return out.value()

    def render_state_row_cells_new(self) raises -> GhosttyRenderStateRowCells:
        """Create an empty row cells iterator. Populate it with `GHOSTTY_RENDER_STATE_ROW_DATA_CELLS`.

        Returns:
            The new handle. The caller owns it and must free it with `render_state_row_cells_free`.

        Raises:
            Error: If it could not be created.
        """
        var out: Optional[GhosttyRenderStateRowCells] = None
        var code = self.lib._fn_ghostty_render_state_row_cells_new(None, Pointer(to=out).unsafe_origin_cast[MutUntrackedOrigin]())
        _check(code, "ghostty_render_state_row_cells_new")
        if not out:
            raise Error("ghostty_render_state_row_cells_new succeeded but returned NULL")
        return out.value()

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
