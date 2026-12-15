"""Raw C bindings to the `libghostty-vt` library."""

from std import os
from std.ffi import OwnedDLHandle, RTLD, c_char, c_int, c_size_t
from std.sys import CompilationTarget, get_defined_string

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
    GhosttyAllocator,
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


def _load_symbol[F: TrivialRegisterPassable](lib: OwnedDLHandle, name: StaticString) raises -> F:
    """Resolve a symbol in `lib` as a typed C function pointer.

    `OwnedDLHandle.get_function` returns an untyped callable, so the symbol
    address is reinterpreted as the `def(...) abi("C") thin` type instead. This
    keeps every raw binding's signature checked at compile time.

    The caller must keep `lib` loaded for as long as the result is used.

    Parameters:
        F: The `def(...) abi("C") thin` function type of the symbol.

    Args:
        lib: The loaded library.
        name: The symbol name.

    Returns:
        The function pointer.

    Raises:
        Error: If the library does not export `name`.
    """
    var symbol = lib.get_symbol[NoneType](name)
    if not symbol:
        raise Error(t"libghostty-vt does not export `{name}`")
    var address = symbol.value()
    return Pointer(to=address).unsafe_bitcast[F]()[]


def _find_libghostty_vt_library() raises -> String:
    """Locate `libghostty-vt` via `$CONDA_PREFIX` (pixi).

    Returns:
        Library path string for `OwnedDLHandle`.

    Raises:
        Error: If the library path cannot be determined from either the environment variable or the conda prefix.
    """
    var path = os.getenv("GHOSTTY_VT_LIB_PATH")
    if path != "":
        return path

    var prefix = os.getenv("CONDA_PREFIX", "")
    if prefix != "":
        comptime if CompilationTarget.is_macos():
            return String(t"{prefix}/lib/libghostty-vt.dylib")
        else:
            return String(t"{prefix}/lib/libghostty-vt.so")
    else:
        raise Error(
            "The path to the libghostty-vt library is not set. Set the path as either a compilation variable with `-D"
            " GHOSTTY_VT_LIB_PATH=/path/to/libghostty-vt.dylib` or `-D"
            " GHOSTTY_VT_LIB_PATH=/path/to/libghostty-vt.so`. Or set the `GHOSTTY_VT_LIB_PATH` environment variable to"
            " the path to the libghostty-vt library like `GHOSTTY_VT_LIB_PATH=/path/to/libghostty-vt.dylib` or"
            " `GHOSTTY_VT_LIB_PATH=/path/to/libghostty-vt.so`."
        )


# C `bool` is a single byte and is only guaranteed to be zero-extended in the
# low bit, so it is bound as `UInt8` at the FFI boundary and normalized to Mojo
# `Bool` one layer up in `bindings.mojo`.
comptime c_bool = UInt8
"""Type alias for the C `bool` type at the FFI boundary."""

# --- OSC parser ---
comptime ghostty_osc_new = def(Optional[GhosttyAllocator], MutExternalPointer[Optional[GhosttyOscParser]]) abi(
    "C"
) thin -> GhosttyResult
"""Raw OSC parser constructor."""
comptime ghostty_osc_free = def(GhosttyOscParser) abi("C") thin -> NoneType
"""Raw OSC parser destructor."""
comptime ghostty_osc_reset = def(GhosttyOscParser) abi("C") thin -> NoneType
"""Raw OSC parser reset."""
comptime ghostty_osc_next = def(GhosttyOscParser, UInt8) abi("C") thin -> NoneType
"""Raw OSC parser single-byte feed."""
comptime ghostty_osc_end = def(GhosttyOscParser, UInt8) abi("C") thin -> Optional[GhosttyOscCommand]
"""Raw OSC parser finalize."""
comptime ghostty_osc_command_type = def(GhosttyOscCommand) abi("C") thin -> GhosttyOscCommandType
"""Raw OSC command type accessor."""
comptime ghostty_osc_command_data = def(GhosttyOscCommand, GhosttyOscCommandData, MutExternalPointer[NoneType]) abi(
    "C"
) thin -> GhosttyResult
"""Raw OSC command data accessor."""

# --- SGR parser ---
comptime ghostty_sgr_new = def(Optional[GhosttyAllocator], MutExternalPointer[Optional[GhosttySgrParser]]) abi(
    "C"
) thin -> GhosttyResult
"""Raw SGR parser constructor."""
comptime ghostty_sgr_free = def(GhosttySgrParser) abi("C") thin -> NoneType
"""Raw SGR parser destructor."""
comptime ghostty_sgr_reset = def(GhosttySgrParser) abi("C") thin -> NoneType
"""Raw SGR parser reset."""
comptime ghostty_sgr_set_params = def(
    GhosttySgrParser, ImmutExternalPointer[UInt16], ImmutExternalPointer[c_char], c_size_t
) abi("C") thin -> GhosttyResult
"""Raw SGR parameter setter."""
comptime ghostty_sgr_next = def(GhosttySgrParser, MutExternalPointer[GhosttySgrAttribute]) abi("C") thin -> c_bool
"""Raw SGR attribute iterator step."""

# --- Key events ---
comptime ghostty_key_event_new = def(Optional[GhosttyAllocator], MutExternalPointer[Optional[GhosttyKeyEvent]]) abi(
    "C"
) thin -> GhosttyResult
"""Raw key event constructor."""
comptime ghostty_key_event_free = def(GhosttyKeyEvent) abi("C") thin -> NoneType
"""Raw key event destructor."""
comptime ghostty_key_event_set_action = def(GhosttyKeyEvent, GhosttyKeyAction) abi("C") thin -> NoneType
"""Raw key event action setter."""
comptime ghostty_key_event_get_action = def(GhosttyKeyEvent) abi("C") thin -> GhosttyKeyAction
"""Raw key event action getter."""
comptime ghostty_key_event_set_key = def(GhosttyKeyEvent, GhosttyKey) abi("C") thin -> NoneType
"""Raw key event key setter."""
comptime ghostty_key_event_get_key = def(GhosttyKeyEvent) abi("C") thin -> GhosttyKey
"""Raw key event key getter."""
comptime ghostty_key_event_set_mods = def(GhosttyKeyEvent, GhosttyMods) abi("C") thin -> NoneType
"""Raw key event modifier setter."""
comptime ghostty_key_event_get_mods = def(GhosttyKeyEvent) abi("C") thin -> GhosttyMods
"""Raw key event modifier getter."""
comptime ghostty_key_event_set_consumed_mods = def(GhosttyKeyEvent, GhosttyMods) abi("C") thin -> NoneType
"""Raw key event consumed-modifier setter."""
comptime ghostty_key_event_get_consumed_mods = def(GhosttyKeyEvent) abi("C") thin -> GhosttyMods
"""Raw key event consumed-modifier getter."""
comptime ghostty_key_event_set_composing = def(GhosttyKeyEvent, c_bool) abi("C") thin -> NoneType
"""Raw key event composing setter."""
comptime ghostty_key_event_get_composing = def(GhosttyKeyEvent) abi("C") thin -> c_bool
"""Raw key event composing getter."""
comptime ghostty_key_event_set_utf8 = def(GhosttyKeyEvent, GhosttyString) abi("C") thin -> GhosttyResult
"""Raw key event UTF-8 text setter. Takes `GhosttyString` by value."""
comptime ghostty_key_event_get_utf8 = def(GhosttyKeyEvent) abi("C") thin -> GhosttyString
"""Raw key event UTF-8 text getter. Returns `GhosttyString` by value."""
comptime ghostty_key_event_set_unshifted_codepoint = def(GhosttyKeyEvent, UInt32) abi("C") thin -> NoneType
"""Raw key event unshifted codepoint setter."""
comptime ghostty_key_event_get_unshifted_codepoint = def(GhosttyKeyEvent) abi("C") thin -> UInt32
"""Raw key event unshifted codepoint getter."""

# --- Key encoder ---
comptime ghostty_key_encoder_new = def(Optional[GhosttyAllocator], MutExternalPointer[Optional[GhosttyKeyEncoder]]) abi(
    "C"
) thin -> GhosttyResult
"""Raw key encoder constructor."""
comptime ghostty_key_encoder_free = def(GhosttyKeyEncoder) abi("C") thin -> NoneType
"""Raw key encoder destructor."""
comptime ghostty_key_encoder_set = def(
    GhosttyKeyEncoder, GhosttyKeyEncoderOption, Optional[ImmutExternalPointer[NoneType]]
) abi("C") thin -> GhosttyResult
"""Raw key encoder option setter. A NULL value resets the option to its default."""
comptime ghostty_key_encoder_encode = def(
    GhosttyKeyEncoder, GhosttyKeyEvent, MutExternalPointer[UInt8], c_size_t, MutExternalPointer[c_size_t]
) abi("C") thin -> GhosttyResult
"""Raw key encoder encode."""

# --- Paste ---
comptime ghostty_paste_is_safe = def(ImmutExternalPointer[c_char], c_size_t) abi("C") thin -> c_bool
"""Raw bracketed-paste safety check."""

# --- Terminal ---
comptime ghostty_terminal_new = def(
    Optional[GhosttyAllocator], MutExternalPointer[Optional[GhosttyTerminal]], UInt16, UInt16
) abi("C") thin -> GhosttyResult
"""Raw terminal constructor."""
comptime ghostty_terminal_free = def(GhosttyTerminal) abi("C") thin -> NoneType
"""Raw terminal destructor."""
comptime ghostty_terminal_reset = def(GhosttyTerminal) abi("C") thin -> NoneType
"""Raw full terminal reset (RIS)."""
comptime ghostty_terminal_resize = def(GhosttyTerminal, UInt16, UInt16, UInt32, UInt32) abi("C") thin -> GhosttyResult
"""Raw terminal resize."""
comptime ghostty_terminal_set = def(
    GhosttyTerminal, GhosttyTerminalOption, Optional[ImmutExternalPointer[NoneType]]
) abi("C") thin -> GhosttyResult
"""Raw terminal option setter. A NULL value resets or clears the option."""
comptime ghostty_terminal_vt_write = def(GhosttyTerminal, ImmutExternalPointer[UInt8], c_size_t) abi(
    "C"
) thin -> NoneType
"""Raw VT byte stream write."""
comptime ghostty_terminal_scroll_viewport = def(GhosttyTerminal, GhosttyTerminalScrollViewport) abi(
    "C"
) thin -> GhosttyResult
"""Raw viewport scroll. Takes the 24-byte `GhosttyTerminalScrollViewport` by value."""
comptime ghostty_terminal_get = def(GhosttyTerminal, GhosttyTerminalData, MutExternalPointer[NoneType]) abi(
    "C"
) thin -> GhosttyResult
"""Raw terminal data getter."""
comptime ghostty_terminal_compression_activity = def(GhosttyTerminal, MutExternalPointer[UInt64]) abi(
    "C"
) thin -> GhosttyResult
"""Raw scrollback compression activity token getter."""
comptime ghostty_terminal_compress = def(
    GhosttyTerminal, GhosttyTerminalCompressionMode, MutExternalPointer[GhosttyTerminalCompressionResult]
) abi("C") thin -> GhosttyResult
"""Raw scrollback compression step."""
comptime ghostty_terminal_continuation_buf = def(
    GhosttyTerminal, MutExternalPointer[UInt8], c_size_t, MutExternalPointer[c_size_t]
) abi("C") thin -> GhosttyResult
"""Raw replay-safe VT continuation copy into a caller buffer."""

# --- Formatter ---
comptime ghostty_formatter_terminal_new = def(
    Optional[GhosttyAllocator], MutExternalPointer[Optional[GhosttyFormatter]], GhosttyTerminal
) abi("C") thin -> GhosttyResult
"""Raw terminal formatter constructor."""
comptime ghostty_formatter_free = def(GhosttyFormatter) abi("C") thin -> NoneType
"""Raw formatter destructor."""
comptime ghostty_formatter_set = def(
    GhosttyFormatter, GhosttyFormatterOption, Optional[ImmutExternalPointer[NoneType]]
) abi("C") thin -> GhosttyResult
"""Raw formatter option setter. A NULL value resets the option to its default."""
comptime ghostty_formatter_get = def(GhosttyFormatter, GhosttyFormatterOption, MutExternalPointer[NoneType]) abi(
    "C"
) thin -> GhosttyResult
"""Raw formatter option getter."""
comptime ghostty_formatter_format_buf = def(
    GhosttyFormatter, MutExternalPointer[UInt8], c_size_t, MutExternalPointer[c_size_t]
) abi("C") thin -> GhosttyResult
"""Raw format into a caller buffer."""

# --- Mouse ---
comptime ghostty_mouse_event_new = def(Optional[GhosttyAllocator], MutExternalPointer[Optional[GhosttyMouseEvent]]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_mouse_event_new`."""
comptime ghostty_mouse_encoder_new = def(Optional[GhosttyAllocator], MutExternalPointer[Optional[GhosttyMouseEncoder]]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_mouse_encoder_new`."""

# --- Render state ---
comptime ghostty_render_state_new = def(Optional[GhosttyAllocator], MutExternalPointer[Optional[GhosttyRenderState]]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_render_state_new`."""
comptime ghostty_render_state_row_iterator_new = def(Optional[GhosttyAllocator], MutExternalPointer[Optional[GhosttyRenderStateRowIterator]]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_render_state_row_iterator_new`."""
comptime ghostty_render_state_row_cells_new = def(Optional[GhosttyAllocator], MutExternalPointer[Optional[GhosttyRenderStateRowCells]]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_render_state_row_cells_new`."""
comptime ghostty_mouse_event_free = def(GhosttyMouseEvent) abi("C") thin -> NoneType
"""Raw `ghostty_mouse_event_free`."""
comptime ghostty_mouse_event_set_action = def(GhosttyMouseEvent, GhosttyMouseAction) abi("C") thin -> GhosttyResult
"""Raw `ghostty_mouse_event_set_action`."""
comptime ghostty_mouse_event_get_action = def(GhosttyMouseEvent) abi("C") thin -> GhosttyMouseAction
"""Raw `ghostty_mouse_event_get_action`."""
comptime ghostty_mouse_event_set_button = def(GhosttyMouseEvent, GhosttyMouseButton) abi("C") thin -> GhosttyResult
"""Raw `ghostty_mouse_event_set_button`."""
comptime ghostty_mouse_event_clear_button = def(GhosttyMouseEvent) abi("C") thin -> GhosttyResult
"""Raw `ghostty_mouse_event_clear_button`."""
comptime ghostty_mouse_event_get_button = def(GhosttyMouseEvent, MutExternalPointer[GhosttyMouseButton]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_mouse_event_get_button`."""
comptime ghostty_mouse_event_set_mods = def(GhosttyMouseEvent, GhosttyMods) abi("C") thin -> GhosttyResult
"""Raw `ghostty_mouse_event_set_mods`."""
comptime ghostty_mouse_event_get_mods = def(GhosttyMouseEvent) abi("C") thin -> GhosttyMods
"""Raw `ghostty_mouse_event_get_mods`."""
comptime ghostty_mouse_event_set_position = def(GhosttyMouseEvent, GhosttyMousePosition) abi("C") thin -> GhosttyResult
"""Raw `ghostty_mouse_event_set_position`."""
comptime ghostty_mouse_event_get_position = def(GhosttyMouseEvent) abi("C") thin -> GhosttyMousePosition
"""Raw `ghostty_mouse_event_get_position`."""
comptime ghostty_mouse_encoder_free = def(GhosttyMouseEncoder) abi("C") thin -> NoneType
"""Raw `ghostty_mouse_encoder_free`."""
comptime ghostty_mouse_encoder_set = def(GhosttyMouseEncoder, GhosttyMouseEncoderOption, Optional[ImmutExternalPointer[NoneType]]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_mouse_encoder_set`."""
comptime ghostty_mouse_encoder_set_from_terminal = def(GhosttyMouseEncoder, GhosttyTerminal) abi("C") thin -> GhosttyResult
"""Raw `ghostty_mouse_encoder_set_from_terminal`."""
comptime ghostty_mouse_encoder_reset = def(GhosttyMouseEncoder) abi("C") thin -> GhosttyResult
"""Raw `ghostty_mouse_encoder_reset`."""
comptime ghostty_mouse_encoder_encode = def(GhosttyMouseEncoder, GhosttyMouseEvent, MutExternalPointer[UInt8], c_size_t, MutExternalPointer[c_size_t]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_mouse_encoder_encode`."""
comptime ghostty_render_state_free = def(GhosttyRenderState) abi("C") thin -> NoneType
"""Raw `ghostty_render_state_free`."""
comptime ghostty_render_state_update = def(GhosttyRenderState, GhosttyTerminal) abi("C") thin -> GhosttyResult
"""Raw `ghostty_render_state_update`."""
comptime ghostty_render_state_begin_update = def(GhosttyRenderState, GhosttyTerminal) abi("C") thin -> GhosttyResult
"""Raw `ghostty_render_state_begin_update`."""
comptime ghostty_render_state_end_update = def(GhosttyRenderState) abi("C") thin -> GhosttyResult
"""Raw `ghostty_render_state_end_update`."""
comptime ghostty_render_state_clean = def(GhosttyRenderState) abi("C") thin -> GhosttyResult
"""Raw `ghostty_render_state_clean`."""
comptime ghostty_render_state_get = def(GhosttyRenderState, GhosttyRenderStateData, MutExternalPointer[NoneType]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_render_state_get`."""
comptime ghostty_render_state_set = def(GhosttyRenderState, GhosttyRenderStateOption, Optional[ImmutExternalPointer[NoneType]]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_render_state_set`."""
comptime ghostty_render_state_row_iterator_free = def(GhosttyRenderStateRowIterator) abi("C") thin -> NoneType
"""Raw `ghostty_render_state_row_iterator_free`."""
comptime ghostty_render_state_row_iterator_next = def(GhosttyRenderStateRowIterator) abi("C") thin -> c_bool
"""Raw `ghostty_render_state_row_iterator_next`."""
comptime ghostty_render_state_row_iterator_next_dirty = def(GhosttyRenderStateRowIterator, MutExternalPointer[UInt16]) abi("C") thin -> c_bool
"""Raw `ghostty_render_state_row_iterator_next_dirty`."""
comptime ghostty_render_state_row_get = def(GhosttyRenderStateRowIterator, GhosttyRenderStateRowData, MutExternalPointer[NoneType]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_render_state_row_get`."""
comptime ghostty_render_state_row_set = def(GhosttyRenderStateRowIterator, GhosttyRenderStateRowOption, Optional[ImmutExternalPointer[NoneType]]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_render_state_row_set`."""
comptime ghostty_render_state_row_cells_free = def(GhosttyRenderStateRowCells) abi("C") thin -> NoneType
"""Raw `ghostty_render_state_row_cells_free`."""
comptime ghostty_render_state_row_cells_next = def(GhosttyRenderStateRowCells) abi("C") thin -> c_bool
"""Raw `ghostty_render_state_row_cells_next`."""
comptime ghostty_render_state_row_cells_select = def(GhosttyRenderStateRowCells, UInt16) abi("C") thin -> GhosttyResult
"""Raw `ghostty_render_state_row_cells_select`."""
comptime ghostty_render_state_row_cells_get = def(GhosttyRenderStateRowCells, GhosttyRenderStateRowCellsData, MutExternalPointer[NoneType]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_render_state_row_cells_get`."""


struct _ghostty_vt(Movable):
    """Loaded `libghostty-vt` shared library and its function pointers.

    DO NOT USE THIS DIRECTLY. Use the safe wrappers in `bindings.mojo` instead.
    """

    var lib: OwnedDLHandle
    """The loaded `libghostty-vt` shared library."""

    var _fn_ghostty_osc_new: ghostty_osc_new
    var _fn_ghostty_osc_free: ghostty_osc_free
    var _fn_ghostty_osc_reset: ghostty_osc_reset
    var _fn_ghostty_osc_next: ghostty_osc_next
    var _fn_ghostty_osc_end: ghostty_osc_end
    var _fn_ghostty_osc_command_type: ghostty_osc_command_type
    var _fn_ghostty_osc_command_data: ghostty_osc_command_data

    var _fn_ghostty_sgr_new: ghostty_sgr_new
    var _fn_ghostty_sgr_free: ghostty_sgr_free
    var _fn_ghostty_sgr_reset: ghostty_sgr_reset
    var _fn_ghostty_sgr_set_params: ghostty_sgr_set_params
    var _fn_ghostty_sgr_next: ghostty_sgr_next

    var _fn_ghostty_key_event_new: ghostty_key_event_new
    var _fn_ghostty_key_event_free: ghostty_key_event_free
    var _fn_ghostty_key_event_set_action: ghostty_key_event_set_action
    var _fn_ghostty_key_event_get_action: ghostty_key_event_get_action
    var _fn_ghostty_key_event_set_key: ghostty_key_event_set_key
    var _fn_ghostty_key_event_get_key: ghostty_key_event_get_key
    var _fn_ghostty_key_event_set_mods: ghostty_key_event_set_mods
    var _fn_ghostty_key_event_get_mods: ghostty_key_event_get_mods
    var _fn_ghostty_key_event_set_consumed_mods: ghostty_key_event_set_consumed_mods
    var _fn_ghostty_key_event_get_consumed_mods: ghostty_key_event_get_consumed_mods
    var _fn_ghostty_key_event_set_composing: ghostty_key_event_set_composing
    var _fn_ghostty_key_event_get_composing: ghostty_key_event_get_composing
    var _fn_ghostty_key_event_set_utf8: ghostty_key_event_set_utf8
    var _fn_ghostty_key_event_get_utf8: ghostty_key_event_get_utf8
    var _fn_ghostty_key_event_set_unshifted_codepoint: ghostty_key_event_set_unshifted_codepoint
    var _fn_ghostty_key_event_get_unshifted_codepoint: ghostty_key_event_get_unshifted_codepoint

    var _fn_ghostty_key_encoder_new: ghostty_key_encoder_new
    var _fn_ghostty_key_encoder_free: ghostty_key_encoder_free
    var _fn_ghostty_key_encoder_set: ghostty_key_encoder_set
    var _fn_ghostty_key_encoder_encode: ghostty_key_encoder_encode

    var _fn_ghostty_paste_is_safe: ghostty_paste_is_safe

    var _fn_ghostty_terminal_new: ghostty_terminal_new
    var _fn_ghostty_terminal_free: ghostty_terminal_free
    var _fn_ghostty_terminal_reset: ghostty_terminal_reset
    var _fn_ghostty_terminal_resize: ghostty_terminal_resize
    var _fn_ghostty_terminal_set: ghostty_terminal_set
    var _fn_ghostty_terminal_vt_write: ghostty_terminal_vt_write
    var _fn_ghostty_terminal_scroll_viewport: ghostty_terminal_scroll_viewport
    var _fn_ghostty_terminal_get: ghostty_terminal_get
    var _fn_ghostty_terminal_compression_activity: ghostty_terminal_compression_activity
    var _fn_ghostty_terminal_compress: ghostty_terminal_compress
    var _fn_ghostty_terminal_continuation_buf: ghostty_terminal_continuation_buf
    var _fn_ghostty_formatter_terminal_new: ghostty_formatter_terminal_new
    var _fn_ghostty_formatter_free: ghostty_formatter_free
    var _fn_ghostty_formatter_set: ghostty_formatter_set
    var _fn_ghostty_formatter_get: ghostty_formatter_get
    var _fn_ghostty_formatter_format_buf: ghostty_formatter_format_buf

    var _fn_ghostty_mouse_event_new: ghostty_mouse_event_new
    var _fn_ghostty_mouse_encoder_new: ghostty_mouse_encoder_new
    var _fn_ghostty_render_state_new: ghostty_render_state_new
    var _fn_ghostty_render_state_row_iterator_new: ghostty_render_state_row_iterator_new
    var _fn_ghostty_render_state_row_cells_new: ghostty_render_state_row_cells_new
    var _fn_ghostty_mouse_event_free: ghostty_mouse_event_free
    var _fn_ghostty_mouse_event_set_action: ghostty_mouse_event_set_action
    var _fn_ghostty_mouse_event_get_action: ghostty_mouse_event_get_action
    var _fn_ghostty_mouse_event_set_button: ghostty_mouse_event_set_button
    var _fn_ghostty_mouse_event_clear_button: ghostty_mouse_event_clear_button
    var _fn_ghostty_mouse_event_get_button: ghostty_mouse_event_get_button
    var _fn_ghostty_mouse_event_set_mods: ghostty_mouse_event_set_mods
    var _fn_ghostty_mouse_event_get_mods: ghostty_mouse_event_get_mods
    var _fn_ghostty_mouse_event_set_position: ghostty_mouse_event_set_position
    var _fn_ghostty_mouse_event_get_position: ghostty_mouse_event_get_position
    var _fn_ghostty_mouse_encoder_free: ghostty_mouse_encoder_free
    var _fn_ghostty_mouse_encoder_set: ghostty_mouse_encoder_set
    var _fn_ghostty_mouse_encoder_set_from_terminal: ghostty_mouse_encoder_set_from_terminal
    var _fn_ghostty_mouse_encoder_reset: ghostty_mouse_encoder_reset
    var _fn_ghostty_mouse_encoder_encode: ghostty_mouse_encoder_encode
    var _fn_ghostty_render_state_free: ghostty_render_state_free
    var _fn_ghostty_render_state_update: ghostty_render_state_update
    var _fn_ghostty_render_state_begin_update: ghostty_render_state_begin_update
    var _fn_ghostty_render_state_end_update: ghostty_render_state_end_update
    var _fn_ghostty_render_state_clean: ghostty_render_state_clean
    var _fn_ghostty_render_state_get: ghostty_render_state_get
    var _fn_ghostty_render_state_set: ghostty_render_state_set
    var _fn_ghostty_render_state_row_iterator_free: ghostty_render_state_row_iterator_free
    var _fn_ghostty_render_state_row_iterator_next: ghostty_render_state_row_iterator_next
    var _fn_ghostty_render_state_row_iterator_next_dirty: ghostty_render_state_row_iterator_next_dirty
    var _fn_ghostty_render_state_row_get: ghostty_render_state_row_get
    var _fn_ghostty_render_state_row_set: ghostty_render_state_row_set
    var _fn_ghostty_render_state_row_cells_free: ghostty_render_state_row_cells_free
    var _fn_ghostty_render_state_row_cells_next: ghostty_render_state_row_cells_next
    var _fn_ghostty_render_state_row_cells_select: ghostty_render_state_row_cells_select
    var _fn_ghostty_render_state_row_cells_get: ghostty_render_state_row_cells_get

    def __init__(out self) raises:
        """Load `libghostty-vt` and resolve every bound symbol.

        Raises:
            Error: If the library cannot be found or loaded, or lacks a bound symbol.
        """
        var defined_path = get_defined_string["GHOSTTY_VT_LIB_PATH", ""]()
        try:
            if defined_path != "":
                self.lib = OwnedDLHandle(defined_path, RTLD.LAZY)
            else:
                self.lib = OwnedDLHandle(_find_libghostty_vt_library(), RTLD.LAZY)
        except e:
            raise Error(t"Error loading libghostty-vt: {e}")

        self._fn_ghostty_osc_new = _load_symbol[ghostty_osc_new](self.lib, "ghostty_osc_new")
        self._fn_ghostty_osc_free = _load_symbol[ghostty_osc_free](self.lib, "ghostty_osc_free")
        self._fn_ghostty_osc_reset = _load_symbol[ghostty_osc_reset](self.lib, "ghostty_osc_reset")
        self._fn_ghostty_osc_next = _load_symbol[ghostty_osc_next](self.lib, "ghostty_osc_next")
        self._fn_ghostty_osc_end = _load_symbol[ghostty_osc_end](self.lib, "ghostty_osc_end")
        self._fn_ghostty_osc_command_type = _load_symbol[ghostty_osc_command_type](self.lib, "ghostty_osc_command_type")
        self._fn_ghostty_osc_command_data = _load_symbol[ghostty_osc_command_data](self.lib, "ghostty_osc_command_data")
        self._fn_ghostty_sgr_new = _load_symbol[ghostty_sgr_new](self.lib, "ghostty_sgr_new")
        self._fn_ghostty_sgr_free = _load_symbol[ghostty_sgr_free](self.lib, "ghostty_sgr_free")
        self._fn_ghostty_sgr_reset = _load_symbol[ghostty_sgr_reset](self.lib, "ghostty_sgr_reset")
        self._fn_ghostty_sgr_set_params = _load_symbol[ghostty_sgr_set_params](self.lib, "ghostty_sgr_set_params")
        self._fn_ghostty_sgr_next = _load_symbol[ghostty_sgr_next](self.lib, "ghostty_sgr_next")
        self._fn_ghostty_key_event_new = _load_symbol[ghostty_key_event_new](self.lib, "ghostty_key_event_new")
        self._fn_ghostty_key_event_free = _load_symbol[ghostty_key_event_free](self.lib, "ghostty_key_event_free")
        self._fn_ghostty_key_event_set_action = _load_symbol[ghostty_key_event_set_action](self.lib, "ghostty_key_event_set_action")
        self._fn_ghostty_key_event_get_action = _load_symbol[ghostty_key_event_get_action](self.lib, "ghostty_key_event_get_action")
        self._fn_ghostty_key_event_set_key = _load_symbol[ghostty_key_event_set_key](self.lib, "ghostty_key_event_set_key")
        self._fn_ghostty_key_event_get_key = _load_symbol[ghostty_key_event_get_key](self.lib, "ghostty_key_event_get_key")
        self._fn_ghostty_key_event_set_mods = _load_symbol[ghostty_key_event_set_mods](self.lib, "ghostty_key_event_set_mods")
        self._fn_ghostty_key_event_get_mods = _load_symbol[ghostty_key_event_get_mods](self.lib, "ghostty_key_event_get_mods")
        self._fn_ghostty_key_event_set_consumed_mods = _load_symbol[ghostty_key_event_set_consumed_mods](self.lib, "ghostty_key_event_set_consumed_mods")
        self._fn_ghostty_key_event_get_consumed_mods = _load_symbol[ghostty_key_event_get_consumed_mods](self.lib, "ghostty_key_event_get_consumed_mods")
        self._fn_ghostty_key_event_set_composing = _load_symbol[ghostty_key_event_set_composing](self.lib, "ghostty_key_event_set_composing")
        self._fn_ghostty_key_event_get_composing = _load_symbol[ghostty_key_event_get_composing](self.lib, "ghostty_key_event_get_composing")
        self._fn_ghostty_key_event_set_utf8 = _load_symbol[ghostty_key_event_set_utf8](self.lib, "ghostty_key_event_set_utf8")
        self._fn_ghostty_key_event_get_utf8 = _load_symbol[ghostty_key_event_get_utf8](self.lib, "ghostty_key_event_get_utf8")
        self._fn_ghostty_key_event_set_unshifted_codepoint = _load_symbol[ghostty_key_event_set_unshifted_codepoint](self.lib, "ghostty_key_event_set_unshifted_codepoint")
        self._fn_ghostty_key_event_get_unshifted_codepoint = _load_symbol[ghostty_key_event_get_unshifted_codepoint](self.lib, "ghostty_key_event_get_unshifted_codepoint")
        self._fn_ghostty_key_encoder_new = _load_symbol[ghostty_key_encoder_new](self.lib, "ghostty_key_encoder_new")
        self._fn_ghostty_key_encoder_free = _load_symbol[ghostty_key_encoder_free](self.lib, "ghostty_key_encoder_free")
        self._fn_ghostty_key_encoder_set = _load_symbol[ghostty_key_encoder_set](self.lib, "ghostty_key_encoder_set")
        self._fn_ghostty_key_encoder_encode = _load_symbol[ghostty_key_encoder_encode](self.lib, "ghostty_key_encoder_encode")
        self._fn_ghostty_paste_is_safe = _load_symbol[ghostty_paste_is_safe](self.lib, "ghostty_paste_is_safe")
        self._fn_ghostty_terminal_new = _load_symbol[ghostty_terminal_new](self.lib, "ghostty_terminal_new")
        self._fn_ghostty_terminal_free = _load_symbol[ghostty_terminal_free](self.lib, "ghostty_terminal_free")
        self._fn_ghostty_terminal_reset = _load_symbol[ghostty_terminal_reset](self.lib, "ghostty_terminal_reset")
        self._fn_ghostty_terminal_resize = _load_symbol[ghostty_terminal_resize](self.lib, "ghostty_terminal_resize")
        self._fn_ghostty_terminal_set = _load_symbol[ghostty_terminal_set](self.lib, "ghostty_terminal_set")
        self._fn_ghostty_terminal_vt_write = _load_symbol[ghostty_terminal_vt_write](self.lib, "ghostty_terminal_vt_write")
        self._fn_ghostty_terminal_scroll_viewport = _load_symbol[ghostty_terminal_scroll_viewport](self.lib, "ghostty_terminal_scroll_viewport")
        self._fn_ghostty_terminal_get = _load_symbol[ghostty_terminal_get](self.lib, "ghostty_terminal_get")
        self._fn_ghostty_terminal_compression_activity = _load_symbol[ghostty_terminal_compression_activity](self.lib, "ghostty_terminal_compression_activity")
        self._fn_ghostty_terminal_compress = _load_symbol[ghostty_terminal_compress](self.lib, "ghostty_terminal_compress")
        self._fn_ghostty_terminal_continuation_buf = _load_symbol[ghostty_terminal_continuation_buf](self.lib, "ghostty_terminal_continuation_buf")
        self._fn_ghostty_formatter_terminal_new = _load_symbol[ghostty_formatter_terminal_new](self.lib, "ghostty_formatter_terminal_new")
        self._fn_ghostty_formatter_free = _load_symbol[ghostty_formatter_free](self.lib, "ghostty_formatter_free")
        self._fn_ghostty_formatter_set = _load_symbol[ghostty_formatter_set](self.lib, "ghostty_formatter_set")
        self._fn_ghostty_formatter_get = _load_symbol[ghostty_formatter_get](self.lib, "ghostty_formatter_get")
        self._fn_ghostty_formatter_format_buf = _load_symbol[ghostty_formatter_format_buf](self.lib, "ghostty_formatter_format_buf")
        self._fn_ghostty_mouse_event_new = _load_symbol[ghostty_mouse_event_new](self.lib, "ghostty_mouse_event_new")
        self._fn_ghostty_mouse_encoder_new = _load_symbol[ghostty_mouse_encoder_new](self.lib, "ghostty_mouse_encoder_new")
        self._fn_ghostty_render_state_new = _load_symbol[ghostty_render_state_new](self.lib, "ghostty_render_state_new")
        self._fn_ghostty_render_state_row_iterator_new = _load_symbol[ghostty_render_state_row_iterator_new](self.lib, "ghostty_render_state_row_iterator_new")
        self._fn_ghostty_render_state_row_cells_new = _load_symbol[ghostty_render_state_row_cells_new](self.lib, "ghostty_render_state_row_cells_new")
        self._fn_ghostty_mouse_event_free = _load_symbol[ghostty_mouse_event_free](self.lib, "ghostty_mouse_event_free")
        self._fn_ghostty_mouse_event_set_action = _load_symbol[ghostty_mouse_event_set_action](self.lib, "ghostty_mouse_event_set_action")
        self._fn_ghostty_mouse_event_get_action = _load_symbol[ghostty_mouse_event_get_action](self.lib, "ghostty_mouse_event_get_action")
        self._fn_ghostty_mouse_event_set_button = _load_symbol[ghostty_mouse_event_set_button](self.lib, "ghostty_mouse_event_set_button")
        self._fn_ghostty_mouse_event_clear_button = _load_symbol[ghostty_mouse_event_clear_button](self.lib, "ghostty_mouse_event_clear_button")
        self._fn_ghostty_mouse_event_get_button = _load_symbol[ghostty_mouse_event_get_button](self.lib, "ghostty_mouse_event_get_button")
        self._fn_ghostty_mouse_event_set_mods = _load_symbol[ghostty_mouse_event_set_mods](self.lib, "ghostty_mouse_event_set_mods")
        self._fn_ghostty_mouse_event_get_mods = _load_symbol[ghostty_mouse_event_get_mods](self.lib, "ghostty_mouse_event_get_mods")
        self._fn_ghostty_mouse_event_set_position = _load_symbol[ghostty_mouse_event_set_position](self.lib, "ghostty_mouse_event_set_position")
        self._fn_ghostty_mouse_event_get_position = _load_symbol[ghostty_mouse_event_get_position](self.lib, "ghostty_mouse_event_get_position")
        self._fn_ghostty_mouse_encoder_free = _load_symbol[ghostty_mouse_encoder_free](self.lib, "ghostty_mouse_encoder_free")
        self._fn_ghostty_mouse_encoder_set = _load_symbol[ghostty_mouse_encoder_set](self.lib, "ghostty_mouse_encoder_set")
        self._fn_ghostty_mouse_encoder_set_from_terminal = _load_symbol[ghostty_mouse_encoder_set_from_terminal](self.lib, "ghostty_mouse_encoder_set_from_terminal")
        self._fn_ghostty_mouse_encoder_reset = _load_symbol[ghostty_mouse_encoder_reset](self.lib, "ghostty_mouse_encoder_reset")
        self._fn_ghostty_mouse_encoder_encode = _load_symbol[ghostty_mouse_encoder_encode](self.lib, "ghostty_mouse_encoder_encode")
        self._fn_ghostty_render_state_free = _load_symbol[ghostty_render_state_free](self.lib, "ghostty_render_state_free")
        self._fn_ghostty_render_state_update = _load_symbol[ghostty_render_state_update](self.lib, "ghostty_render_state_update")
        self._fn_ghostty_render_state_begin_update = _load_symbol[ghostty_render_state_begin_update](self.lib, "ghostty_render_state_begin_update")
        self._fn_ghostty_render_state_end_update = _load_symbol[ghostty_render_state_end_update](self.lib, "ghostty_render_state_end_update")
        self._fn_ghostty_render_state_clean = _load_symbol[ghostty_render_state_clean](self.lib, "ghostty_render_state_clean")
        self._fn_ghostty_render_state_get = _load_symbol[ghostty_render_state_get](self.lib, "ghostty_render_state_get")
        self._fn_ghostty_render_state_set = _load_symbol[ghostty_render_state_set](self.lib, "ghostty_render_state_set")
        self._fn_ghostty_render_state_row_iterator_free = _load_symbol[ghostty_render_state_row_iterator_free](self.lib, "ghostty_render_state_row_iterator_free")
        self._fn_ghostty_render_state_row_iterator_next = _load_symbol[ghostty_render_state_row_iterator_next](self.lib, "ghostty_render_state_row_iterator_next")
        self._fn_ghostty_render_state_row_iterator_next_dirty = _load_symbol[ghostty_render_state_row_iterator_next_dirty](self.lib, "ghostty_render_state_row_iterator_next_dirty")
        self._fn_ghostty_render_state_row_get = _load_symbol[ghostty_render_state_row_get](self.lib, "ghostty_render_state_row_get")
        self._fn_ghostty_render_state_row_set = _load_symbol[ghostty_render_state_row_set](self.lib, "ghostty_render_state_row_set")
        self._fn_ghostty_render_state_row_cells_free = _load_symbol[ghostty_render_state_row_cells_free](self.lib, "ghostty_render_state_row_cells_free")
        self._fn_ghostty_render_state_row_cells_next = _load_symbol[ghostty_render_state_row_cells_next](self.lib, "ghostty_render_state_row_cells_next")
        self._fn_ghostty_render_state_row_cells_select = _load_symbol[ghostty_render_state_row_cells_select](self.lib, "ghostty_render_state_row_cells_select")
        self._fn_ghostty_render_state_row_cells_get = _load_symbol[ghostty_render_state_row_cells_get](self.lib, "ghostty_render_state_row_cells_get")
