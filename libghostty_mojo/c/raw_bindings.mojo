"""Raw C bindings to the `libghostty-vt` library."""

from std import os
from std.ffi import OwnedDLHandle, RTLD, c_char, c_int, c_size_t
from std.sys import CompilationTarget, get_defined_string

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

# --- Screen, grid references and styles ---
comptime ghostty_cell_get = def(GhosttyCell, GhosttyCellData, MutExternalPointer[NoneType]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_cell_get`."""
comptime ghostty_row_get = def(GhosttyRow, GhosttyRowData, MutExternalPointer[NoneType]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_row_get`."""
comptime ghostty_grid_ref_cell = def(ImmutExternalPointer[GhosttyGridRef], MutExternalPointer[GhosttyCell]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_grid_ref_cell`."""
comptime ghostty_grid_ref_row = def(ImmutExternalPointer[GhosttyGridRef], MutExternalPointer[GhosttyRow]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_grid_ref_row`."""
comptime ghostty_grid_ref_graphemes = def(ImmutExternalPointer[GhosttyGridRef], MutExternalPointer[UInt32], c_size_t, MutExternalPointer[c_size_t]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_grid_ref_graphemes`."""
comptime ghostty_grid_ref_hyperlink_uri = def(ImmutExternalPointer[GhosttyGridRef], MutExternalPointer[UInt8], c_size_t, MutExternalPointer[c_size_t]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_grid_ref_hyperlink_uri`."""
comptime ghostty_grid_ref_style = def(ImmutExternalPointer[GhosttyGridRef], MutExternalPointer[GhosttyStyle]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_grid_ref_style`."""
comptime ghostty_style_default = def(MutExternalPointer[GhosttyStyle]) abi("C") thin -> NoneType
"""Raw `ghostty_style_default`."""
comptime ghostty_style_is_default = def(ImmutExternalPointer[GhosttyStyle]) abi("C") thin -> c_bool
"""Raw `ghostty_style_is_default`."""
comptime ghostty_tracked_grid_ref_free = def(GhosttyTrackedGridRef) abi("C") thin -> NoneType
"""Raw `ghostty_tracked_grid_ref_free`."""
comptime ghostty_tracked_grid_ref_has_value = def(GhosttyTrackedGridRef) abi("C") thin -> c_bool
"""Raw `ghostty_tracked_grid_ref_has_value`."""
comptime ghostty_tracked_grid_ref_point = def(GhosttyTrackedGridRef, GhosttyPointTag, MutExternalPointer[GhosttyPointCoordinate]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_tracked_grid_ref_point`."""
comptime ghostty_tracked_grid_ref_set = def(GhosttyTrackedGridRef, GhosttyTerminal, GhosttyPoint) abi("C") thin -> GhosttyResult
"""Raw `ghostty_tracked_grid_ref_set`."""
comptime ghostty_tracked_grid_ref_snapshot = def(GhosttyTrackedGridRef, MutExternalPointer[GhosttyGridRef]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_tracked_grid_ref_snapshot`."""
comptime ghostty_terminal_grid_ref = def(GhosttyTerminal, GhosttyPoint, MutExternalPointer[GhosttyGridRef]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_terminal_grid_ref`."""
comptime ghostty_terminal_grid_ref_track = def(GhosttyTerminal, GhosttyPoint, MutExternalPointer[Optional[GhosttyTrackedGridRef]]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_terminal_grid_ref_track`."""
comptime ghostty_terminal_point_from_grid_ref = def(GhosttyTerminal, ImmutExternalPointer[GhosttyGridRef], GhosttyPointTag, MutExternalPointer[GhosttyPointCoordinate]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_terminal_point_from_grid_ref`."""

# --- Selection ---
comptime ghostty_selection_gesture_event_new = def(Optional[GhosttyAllocator], MutExternalPointer[Optional[GhosttySelectionGestureEvent]], GhosttySelectionGestureEventType) abi("C") thin -> GhosttyResult
"""Raw `ghostty_selection_gesture_event_new`."""
comptime ghostty_selection_gesture_event_free = def(GhosttySelectionGestureEvent) abi("C") thin -> NoneType
"""Raw `ghostty_selection_gesture_event_free`."""
comptime ghostty_selection_gesture_event_set = def(GhosttySelectionGestureEvent, GhosttySelectionGestureEventOption, Optional[ImmutExternalPointer[NoneType]]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_selection_gesture_event_set`."""
comptime ghostty_selection_gesture_event = def(GhosttySelectionGesture, GhosttyTerminal, GhosttySelectionGestureEvent, MutExternalPointer[GhosttySelection]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_selection_gesture_event`."""
comptime ghostty_selection_gesture_new = def(Optional[GhosttyAllocator], MutExternalPointer[Optional[GhosttySelectionGesture]]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_selection_gesture_new`."""
comptime ghostty_selection_gesture_free = def(GhosttySelectionGesture, Optional[GhosttyTerminal]) abi("C") thin -> NoneType
"""Raw `ghostty_selection_gesture_free`."""
comptime ghostty_selection_gesture_reset = def(GhosttySelectionGesture, GhosttyTerminal) abi("C") thin -> NoneType
"""Raw `ghostty_selection_gesture_reset`."""
comptime ghostty_selection_gesture_get = def(GhosttySelectionGesture, GhosttyTerminal, GhosttySelectionGestureData, MutExternalPointer[NoneType]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_selection_gesture_get`."""
comptime ghostty_terminal_select_word = def(GhosttyTerminal, ImmutExternalPointer[GhosttyTerminalSelectWordOptions], MutExternalPointer[GhosttySelection]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_terminal_select_word`."""
comptime ghostty_terminal_select_word_between = def(GhosttyTerminal, ImmutExternalPointer[GhosttyTerminalSelectWordBetweenOptions], MutExternalPointer[GhosttySelection]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_terminal_select_word_between`."""
comptime ghostty_terminal_select_line = def(GhosttyTerminal, ImmutExternalPointer[GhosttyTerminalSelectLineOptions], MutExternalPointer[GhosttySelection]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_terminal_select_line`."""
comptime ghostty_terminal_select_all = def(GhosttyTerminal, MutExternalPointer[GhosttySelection]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_terminal_select_all`."""
comptime ghostty_terminal_select_output = def(GhosttyTerminal, ImmutExternalPointer[GhosttyGridRef], MutExternalPointer[GhosttySelection]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_terminal_select_output`."""
comptime ghostty_terminal_selection_adjust = def(GhosttyTerminal, MutExternalPointer[GhosttySelection], GhosttySelectionAdjust) abi("C") thin -> GhosttyResult
"""Raw `ghostty_terminal_selection_adjust`."""
comptime ghostty_terminal_selection_order = def(GhosttyTerminal, ImmutExternalPointer[GhosttySelection], MutExternalPointer[GhosttySelectionOrder]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_terminal_selection_order`."""
comptime ghostty_terminal_selection_ordered = def(GhosttyTerminal, ImmutExternalPointer[GhosttySelection], GhosttySelectionOrder, MutExternalPointer[GhosttySelection]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_terminal_selection_ordered`."""
comptime ghostty_terminal_selection_contains = def(GhosttyTerminal, ImmutExternalPointer[GhosttySelection], GhosttyPoint, MutExternalPointer[c_bool]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_terminal_selection_contains`."""
comptime ghostty_terminal_selection_equal = def(GhosttyTerminal, ImmutExternalPointer[GhosttySelection], ImmutExternalPointer[GhosttySelection], MutExternalPointer[c_bool]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_terminal_selection_equal`."""

# --- Search ---
comptime ghostty_search_new = def(Optional[GhosttyAllocator], MutExternalPointer[Optional[GhosttySearch]], GhosttyTerminal) abi("C") thin -> GhosttyResult
"""Raw `ghostty_search_new`."""
comptime ghostty_search_free = def(GhosttySearch) abi("C") thin -> NoneType
"""Raw `ghostty_search_free`."""
comptime ghostty_search_tick = def(GhosttySearch, MutExternalPointer[GhosttySearchStatus]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_search_tick`."""
comptime ghostty_search_feed = def(GhosttySearch) abi("C") thin -> GhosttyResult
"""Raw `ghostty_search_feed`."""
comptime ghostty_search_run = def(GhosttySearch) abi("C") thin -> GhosttyResult
"""Raw `ghostty_search_run`."""
comptime ghostty_search_select_next = def(GhosttySearch) abi("C") thin -> GhosttyResult
"""Raw `ghostty_search_select_next`."""
comptime ghostty_search_select_prev = def(GhosttySearch) abi("C") thin -> GhosttyResult
"""Raw `ghostty_search_select_prev`."""
comptime ghostty_search_set = def(GhosttySearch, GhosttySearchOption, Optional[ImmutExternalPointer[NoneType]]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_search_set`."""
comptime ghostty_search_get = def(GhosttySearch, GhosttySearchData, MutExternalPointer[NoneType]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_search_get`."""
comptime ghostty_focus_encode = def(GhosttyFocusEvent, MutExternalPointer[UInt8], c_size_t, MutExternalPointer[c_size_t]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_focus_encode`."""
comptime ghostty_paste_encode = def(MutExternalPointer[c_char], c_size_t, c_bool, MutExternalPointer[UInt8], c_size_t, MutExternalPointer[c_size_t]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_paste_encode`."""
comptime ghostty_size_report_encode = def(GhosttySizeReportStyle, ImmutExternalPointer[GhosttySizeReportSize], MutExternalPointer[UInt8], c_size_t, MutExternalPointer[c_size_t]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_size_report_encode`."""
comptime ghostty_mode_report_encode = def(GhosttyMode, GhosttyModeReportState, MutExternalPointer[UInt8], c_size_t, MutExternalPointer[c_size_t]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_mode_report_encode`."""
comptime ghostty_color_scheme_report_encode = def(GhosttyColorScheme, MutExternalPointer[UInt8], c_size_t, MutExternalPointer[c_size_t]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_color_scheme_report_encode`."""
comptime ghostty_key_encoder_set_from_terminal = def(GhosttyKeyEncoder, GhosttyTerminal) abi("C") thin -> GhosttyResult
"""Raw `ghostty_key_encoder_set_from_terminal`."""
comptime ghostty_terminal_paste = def(GhosttyTerminal, ImmutExternalPointer[GhosttyPaste], MutExternalPointer[c_bool]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_terminal_paste`."""
comptime ghostty_color_parse_x11 = def(ImmutExternalPointer[c_char], c_size_t, MutExternalPointer[GhosttyColorRgb]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_color_parse_x11`."""
comptime ghostty_color_parse = def(ImmutExternalPointer[c_char], c_size_t, MutExternalPointer[GhosttyColorRgb]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_color_parse`."""
comptime ghostty_color_parse_palette_entry = def(ImmutExternalPointer[c_char], c_size_t, MutExternalPointer[UInt8], MutExternalPointer[GhosttyColorRgb]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_color_parse_palette_entry`."""
comptime ghostty_color_palette_default = def(MutExternalPointer[GhosttyColorRgb]) abi("C") thin -> None
"""Raw `ghostty_color_palette_default`."""
comptime ghostty_color_palette_generate = def(Optional[ImmutExternalPointer[GhosttyColorRgb]], Optional[ImmutExternalPointer[GhosttyColorPaletteMask]], ImmutExternalPointer[GhosttyColorRgb], ImmutExternalPointer[GhosttyColorRgb], c_bool, MutExternalPointer[GhosttyColorRgb]) abi("C") thin -> None
"""Raw `ghostty_color_palette_generate`."""
comptime ghostty_color_luminance = def(ImmutExternalPointer[GhosttyColorRgb]) abi("C") thin -> Float64
"""Raw `ghostty_color_luminance`."""
comptime ghostty_color_perceived_luminance = def(ImmutExternalPointer[GhosttyColorRgb]) abi("C") thin -> Float64
"""Raw `ghostty_color_perceived_luminance`."""
comptime ghostty_color_contrast = def(ImmutExternalPointer[GhosttyColorRgb], ImmutExternalPointer[GhosttyColorRgb]) abi("C") thin -> Float64
"""Raw `ghostty_color_contrast`."""
comptime ghostty_color_x11_names = def() abi("C") thin -> ImmutExternalPointer[GhosttyColorX11Entry]
"""Raw `ghostty_color_x11_names`."""
comptime ghostty_color_x11_name_count = def() abi("C") thin -> c_size_t
"""Raw `ghostty_color_x11_name_count`."""
comptime ghostty_unicode_codepoint_width = def(UInt32) abi("C") thin -> UInt8
"""Raw `ghostty_unicode_codepoint_width`."""
comptime ghostty_unicode_grapheme_width = def(ImmutExternalPointer[UInt32], c_size_t, MutExternalPointer[UInt8]) abi("C") thin -> c_size_t
"""Raw `ghostty_unicode_grapheme_width`."""
comptime ghostty_build_info = def(GhosttyBuildInfo, MutExternalPointer[NoneType]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_build_info`."""
comptime ghostty_version = def() abi("C") thin -> ImmutExternalPointer[c_char]
"""Raw `ghostty_version`."""
comptime ghostty_kitty_graphics_get = def(GhosttyKittyGraphics, GhosttyKittyGraphicsData, MutExternalPointer[NoneType]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_kitty_graphics_get`."""
comptime ghostty_kitty_graphics_animation_tick = def(GhosttyKittyGraphics, UInt64, MutExternalPointer[UInt64]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_kitty_graphics_animation_tick`."""
comptime ghostty_kitty_graphics_image = def(GhosttyKittyGraphics, UInt32) abi("C") thin -> Optional[GhosttyKittyGraphicsImage]
"""Raw `ghostty_kitty_graphics_image`."""
comptime ghostty_kitty_graphics_image_get = def(GhosttyKittyGraphicsImage, GhosttyKittyGraphicsImageData, MutExternalPointer[NoneType]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_kitty_graphics_image_get`."""
comptime ghostty_kitty_graphics_image_get_multi = def(GhosttyKittyGraphicsImage, c_size_t, ImmutExternalPointer[GhosttyKittyGraphicsImageData], MutExternalPointer[MutExternalPointer[NoneType]], Optional[MutExternalPointer[c_size_t]]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_kitty_graphics_image_get_multi`."""
comptime ghostty_kitty_graphics_placement_iterator_new = def(Optional[GhosttyAllocator], MutExternalPointer[Optional[GhosttyKittyGraphicsPlacementIterator]]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_kitty_graphics_placement_iterator_new`."""
comptime ghostty_kitty_graphics_placement_iterator_free = def(GhosttyKittyGraphicsPlacementIterator) abi("C") thin -> None
"""Raw `ghostty_kitty_graphics_placement_iterator_free`."""
comptime ghostty_kitty_graphics_placement_iterator_set = def(GhosttyKittyGraphicsPlacementIterator, GhosttyKittyGraphicsPlacementIteratorOption, Optional[ImmutExternalPointer[NoneType]]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_kitty_graphics_placement_iterator_set`."""
comptime ghostty_kitty_graphics_placement_next = def(GhosttyKittyGraphicsPlacementIterator) abi("C") thin -> c_bool
"""Raw `ghostty_kitty_graphics_placement_next`."""
comptime ghostty_kitty_graphics_placement_get = def(GhosttyKittyGraphicsPlacementIterator, GhosttyKittyGraphicsPlacementData, MutExternalPointer[NoneType]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_kitty_graphics_placement_get`."""
comptime ghostty_kitty_graphics_placement_get_multi = def(GhosttyKittyGraphicsPlacementIterator, c_size_t, ImmutExternalPointer[GhosttyKittyGraphicsPlacementData], MutExternalPointer[MutExternalPointer[NoneType]], Optional[MutExternalPointer[c_size_t]]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_kitty_graphics_placement_get_multi`."""
comptime ghostty_kitty_graphics_placement_rect = def(GhosttyKittyGraphicsPlacementIterator, GhosttyKittyGraphicsImage, GhosttyTerminal, MutExternalPointer[GhosttySelection]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_kitty_graphics_placement_rect`."""
comptime ghostty_kitty_graphics_placement_pixel_size = def(GhosttyKittyGraphicsPlacementIterator, GhosttyKittyGraphicsImage, GhosttyTerminal, MutExternalPointer[UInt32], MutExternalPointer[UInt32]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_kitty_graphics_placement_pixel_size`."""
comptime ghostty_kitty_graphics_placement_grid_size = def(GhosttyKittyGraphicsPlacementIterator, GhosttyKittyGraphicsImage, GhosttyTerminal, MutExternalPointer[UInt32], MutExternalPointer[UInt32]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_kitty_graphics_placement_grid_size`."""
comptime ghostty_kitty_graphics_placement_viewport_pos = def(GhosttyKittyGraphicsPlacementIterator, GhosttyKittyGraphicsImage, GhosttyTerminal, MutExternalPointer[Int32], MutExternalPointer[Int32]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_kitty_graphics_placement_viewport_pos`."""
comptime ghostty_kitty_graphics_placement_source_rect = def(GhosttyKittyGraphicsPlacementIterator, GhosttyKittyGraphicsImage, MutExternalPointer[UInt32], MutExternalPointer[UInt32], MutExternalPointer[UInt32], MutExternalPointer[UInt32]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_kitty_graphics_placement_source_rect`."""
comptime ghostty_kitty_graphics_placement_render_info = def(GhosttyKittyGraphicsPlacementIterator, GhosttyKittyGraphicsImage, GhosttyTerminal, MutExternalPointer[GhosttyKittyGraphicsPlacementRenderInfo]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_kitty_graphics_placement_render_info`."""
comptime ghostty_render_state_image_iterator_new = def(Optional[GhosttyAllocator], MutExternalPointer[Optional[GhosttyRenderStateImageIterator]]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_render_state_image_iterator_new`."""
comptime ghostty_render_state_image_iterator_free = def(GhosttyRenderStateImageIterator) abi("C") thin -> None
"""Raw `ghostty_render_state_image_iterator_free`."""
comptime ghostty_render_state_image_iterator_next = def(GhosttyRenderStateImageIterator) abi("C") thin -> c_bool
"""Raw `ghostty_render_state_image_iterator_next`."""
comptime ghostty_render_state_image_get = def(GhosttyRenderStateImageIterator, GhosttyRenderStateImageData, MutExternalPointer[NoneType]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_render_state_image_get`."""
comptime ghostty_render_state_image_get_multi = def(GhosttyRenderStateImageIterator, c_size_t, ImmutExternalPointer[GhosttyRenderStateImageData], MutExternalPointer[MutExternalPointer[NoneType]], Optional[MutExternalPointer[c_size_t]]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_render_state_image_get_multi`."""
comptime ghostty_sys_set = def(GhosttySysOption, Optional[ImmutExternalPointer[NoneType]]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_sys_set`."""
comptime ghostty_alloc = def(Optional[GhosttyAllocator], c_size_t) abi("C") thin -> Optional[MutExternalPointer[UInt8]]
"""Raw `ghostty_alloc`."""
comptime ghostty_free = def(Optional[GhosttyAllocator], MutExternalPointer[UInt8], c_size_t) abi("C") thin -> None
"""Raw `ghostty_free`."""
comptime ghostty_snapshot_encode = def(GhosttyTerminal, GhosttyWriter) abi("C") thin -> GhosttyResult
"""Raw `ghostty_snapshot_encode`."""
comptime ghostty_snapshot_encode_buf = def(GhosttyTerminal, Optional[MutExternalPointer[UInt8]], c_size_t, MutExternalPointer[c_size_t]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_snapshot_encode_buf`."""
comptime ghostty_snapshot_encode_alloc = def(GhosttyTerminal, Optional[GhosttyAllocator], MutExternalPointer[Optional[MutExternalPointer[UInt8]]], MutExternalPointer[c_size_t]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_snapshot_encode_alloc`."""
comptime ghostty_snapshot_decoder_new = def(Optional[GhosttyAllocator], MutExternalPointer[Optional[GhosttySnapshotDecoder]], GhosttyReader) abi("C") thin -> GhosttyResult
"""Raw `ghostty_snapshot_decoder_new`."""
comptime ghostty_snapshot_decoder_new_buf = def(Optional[GhosttyAllocator], MutExternalPointer[Optional[GhosttySnapshotDecoder]], ImmutExternalPointer[UInt8], c_size_t) abi("C") thin -> GhosttyResult
"""Raw `ghostty_snapshot_decoder_new_buf`."""
comptime ghostty_snapshot_decoder_free = def(GhosttySnapshotDecoder) abi("C") thin -> None
"""Raw `ghostty_snapshot_decoder_free`."""
comptime ghostty_snapshot_decoder_set = def(GhosttySnapshotDecoder, GhosttySnapshotDecoderOption, Optional[ImmutExternalPointer[NoneType]]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_snapshot_decoder_set`."""
comptime ghostty_snapshot_decoder_ready = def(GhosttySnapshotDecoder, MutExternalPointer[Optional[GhosttyTerminal]]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_snapshot_decoder_ready`."""
comptime ghostty_snapshot_decoder_next = def(GhosttySnapshotDecoder) abi("C") thin -> GhosttyResult
"""Raw `ghostty_snapshot_decoder_next`."""
comptime ghostty_snapshot_decoder_decode = def(GhosttySnapshotDecoder, MutExternalPointer[Optional[GhosttyTerminal]]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_snapshot_decoder_decode`."""
comptime ghostty_snapshot_decoder_get = def(GhosttySnapshotDecoder, GhosttySnapshotDecoderData, MutExternalPointer[NoneType]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_snapshot_decoder_get`."""
comptime ghostty_snapshot_decoder_get_multi = def(GhosttySnapshotDecoder, c_size_t, ImmutExternalPointer[GhosttySnapshotDecoderData], MutExternalPointer[MutExternalPointer[NoneType]], Optional[MutExternalPointer[c_size_t]]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_snapshot_decoder_get_multi`."""
comptime ghostty_terminal_vt_write_until = def(GhosttyTerminal, Optional[ImmutExternalPointer[UInt8]], c_size_t, UInt32, MutExternalPointer[GhosttyTerminalWriteStop]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_terminal_vt_write_until`."""
comptime ghostty_terminal_continuation_write = def(GhosttyTerminal, GhosttyWriter) abi("C") thin -> GhosttyResult
"""Raw `ghostty_terminal_continuation_write`."""
comptime ghostty_terminal_continuation_alloc = def(GhosttyTerminal, Optional[GhosttyAllocator], MutExternalPointer[Optional[MutExternalPointer[UInt8]]], MutExternalPointer[c_size_t]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_terminal_continuation_alloc`."""
comptime ghostty_terminal_get_multi = def(GhosttyTerminal, c_size_t, ImmutExternalPointer[GhosttyTerminalData], MutExternalPointer[MutExternalPointer[NoneType]], Optional[MutExternalPointer[c_size_t]]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_terminal_get_multi`."""
comptime ghostty_render_state_get_multi = def(GhosttyRenderState, c_size_t, ImmutExternalPointer[GhosttyRenderStateData], MutExternalPointer[MutExternalPointer[NoneType]], Optional[MutExternalPointer[c_size_t]]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_render_state_get_multi`."""
comptime ghostty_render_state_row_get_multi = def(GhosttyRenderStateRowIterator, c_size_t, ImmutExternalPointer[GhosttyRenderStateRowData], MutExternalPointer[MutExternalPointer[NoneType]], Optional[MutExternalPointer[c_size_t]]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_render_state_row_get_multi`."""
comptime ghostty_render_state_row_cells_get_multi = def(GhosttyRenderStateRowCells, c_size_t, ImmutExternalPointer[GhosttyRenderStateRowCellsData], MutExternalPointer[MutExternalPointer[NoneType]], Optional[MutExternalPointer[c_size_t]]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_render_state_row_cells_get_multi`."""
comptime ghostty_cell_get_multi = def(GhosttyCell, c_size_t, ImmutExternalPointer[GhosttyCellData], MutExternalPointer[MutExternalPointer[NoneType]], Optional[MutExternalPointer[c_size_t]]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_cell_get_multi`."""
comptime ghostty_row_get_multi = def(GhosttyRow, c_size_t, ImmutExternalPointer[GhosttyRowData], MutExternalPointer[MutExternalPointer[NoneType]], Optional[MutExternalPointer[c_size_t]]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_row_get_multi`."""
comptime ghostty_search_get_multi = def(GhosttySearch, c_size_t, ImmutExternalPointer[GhosttySearchData], MutExternalPointer[MutExternalPointer[NoneType]], Optional[MutExternalPointer[c_size_t]]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_search_get_multi`."""
comptime ghostty_selection_gesture_get_multi = def(GhosttySelectionGesture, GhosttyTerminal, c_size_t, ImmutExternalPointer[GhosttySelectionGestureData], MutExternalPointer[MutExternalPointer[NoneType]], Optional[MutExternalPointer[c_size_t]]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_selection_gesture_get_multi`."""
comptime ghostty_formatter_format = def(GhosttyFormatter, GhosttyWriter) abi("C") thin -> GhosttyResult
"""Raw `ghostty_formatter_format`."""
comptime ghostty_formatter_format_alloc = def(GhosttyFormatter, Optional[GhosttyAllocator], MutExternalPointer[Optional[MutExternalPointer[UInt8]]], MutExternalPointer[c_size_t]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_formatter_format_alloc`."""
comptime ghostty_osc_set = def(GhosttyOscParser, GhosttyOscOption, Optional[ImmutExternalPointer[NoneType]]) abi("C") thin -> GhosttyResult
"""Raw `ghostty_osc_set`."""
comptime ghostty_sized_init = def(Optional[MutExternalPointer[NoneType]], c_size_t) abi("C") thin -> NoneType
"""Raw `ghostty_sized_init`."""
comptime ghostty_type_json = def() abi("C") thin -> ImmutExternalPointer[c_char]
"""Raw `ghostty_type_json`."""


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
    var _fn_ghostty_cell_get: ghostty_cell_get
    var _fn_ghostty_row_get: ghostty_row_get
    var _fn_ghostty_grid_ref_cell: ghostty_grid_ref_cell
    var _fn_ghostty_grid_ref_row: ghostty_grid_ref_row
    var _fn_ghostty_grid_ref_graphemes: ghostty_grid_ref_graphemes
    var _fn_ghostty_grid_ref_hyperlink_uri: ghostty_grid_ref_hyperlink_uri
    var _fn_ghostty_grid_ref_style: ghostty_grid_ref_style
    var _fn_ghostty_style_default: ghostty_style_default
    var _fn_ghostty_style_is_default: ghostty_style_is_default
    var _fn_ghostty_tracked_grid_ref_free: ghostty_tracked_grid_ref_free
    var _fn_ghostty_tracked_grid_ref_has_value: ghostty_tracked_grid_ref_has_value
    var _fn_ghostty_tracked_grid_ref_point: ghostty_tracked_grid_ref_point
    var _fn_ghostty_tracked_grid_ref_set: ghostty_tracked_grid_ref_set
    var _fn_ghostty_tracked_grid_ref_snapshot: ghostty_tracked_grid_ref_snapshot
    var _fn_ghostty_terminal_grid_ref: ghostty_terminal_grid_ref
    var _fn_ghostty_terminal_grid_ref_track: ghostty_terminal_grid_ref_track
    var _fn_ghostty_terminal_point_from_grid_ref: ghostty_terminal_point_from_grid_ref
    var _fn_ghostty_selection_gesture_event_new: ghostty_selection_gesture_event_new
    var _fn_ghostty_selection_gesture_event_free: ghostty_selection_gesture_event_free
    var _fn_ghostty_selection_gesture_event_set: ghostty_selection_gesture_event_set
    var _fn_ghostty_selection_gesture_event: ghostty_selection_gesture_event
    var _fn_ghostty_selection_gesture_new: ghostty_selection_gesture_new
    var _fn_ghostty_selection_gesture_free: ghostty_selection_gesture_free
    var _fn_ghostty_selection_gesture_reset: ghostty_selection_gesture_reset
    var _fn_ghostty_selection_gesture_get: ghostty_selection_gesture_get
    var _fn_ghostty_terminal_select_word: ghostty_terminal_select_word
    var _fn_ghostty_terminal_select_word_between: ghostty_terminal_select_word_between
    var _fn_ghostty_terminal_select_line: ghostty_terminal_select_line
    var _fn_ghostty_terminal_select_all: ghostty_terminal_select_all
    var _fn_ghostty_terminal_select_output: ghostty_terminal_select_output
    var _fn_ghostty_terminal_selection_adjust: ghostty_terminal_selection_adjust
    var _fn_ghostty_terminal_selection_order: ghostty_terminal_selection_order
    var _fn_ghostty_terminal_selection_ordered: ghostty_terminal_selection_ordered
    var _fn_ghostty_terminal_selection_contains: ghostty_terminal_selection_contains
    var _fn_ghostty_terminal_selection_equal: ghostty_terminal_selection_equal
    var _fn_ghostty_search_new: ghostty_search_new
    var _fn_ghostty_search_free: ghostty_search_free
    var _fn_ghostty_search_tick: ghostty_search_tick
    var _fn_ghostty_search_feed: ghostty_search_feed
    var _fn_ghostty_search_run: ghostty_search_run
    var _fn_ghostty_search_select_next: ghostty_search_select_next
    var _fn_ghostty_search_select_prev: ghostty_search_select_prev
    var _fn_ghostty_search_set: ghostty_search_set
    var _fn_ghostty_search_get: ghostty_search_get
    var _fn_ghostty_focus_encode: ghostty_focus_encode
    var _fn_ghostty_paste_encode: ghostty_paste_encode
    var _fn_ghostty_size_report_encode: ghostty_size_report_encode
    var _fn_ghostty_mode_report_encode: ghostty_mode_report_encode
    var _fn_ghostty_color_scheme_report_encode: ghostty_color_scheme_report_encode
    var _fn_ghostty_key_encoder_set_from_terminal: ghostty_key_encoder_set_from_terminal
    var _fn_ghostty_terminal_paste: ghostty_terminal_paste
    var _fn_ghostty_color_parse_x11: ghostty_color_parse_x11
    var _fn_ghostty_color_parse: ghostty_color_parse
    var _fn_ghostty_color_parse_palette_entry: ghostty_color_parse_palette_entry
    var _fn_ghostty_color_palette_default: ghostty_color_palette_default
    var _fn_ghostty_color_palette_generate: ghostty_color_palette_generate
    var _fn_ghostty_color_luminance: ghostty_color_luminance
    var _fn_ghostty_color_perceived_luminance: ghostty_color_perceived_luminance
    var _fn_ghostty_color_contrast: ghostty_color_contrast
    var _fn_ghostty_color_x11_names: ghostty_color_x11_names
    var _fn_ghostty_color_x11_name_count: ghostty_color_x11_name_count
    var _fn_ghostty_unicode_codepoint_width: ghostty_unicode_codepoint_width
    var _fn_ghostty_unicode_grapheme_width: ghostty_unicode_grapheme_width
    var _fn_ghostty_build_info: ghostty_build_info
    var _fn_ghostty_version: ghostty_version
    var _fn_ghostty_kitty_graphics_get: ghostty_kitty_graphics_get
    var _fn_ghostty_kitty_graphics_animation_tick: ghostty_kitty_graphics_animation_tick
    var _fn_ghostty_kitty_graphics_image: ghostty_kitty_graphics_image
    var _fn_ghostty_kitty_graphics_image_get: ghostty_kitty_graphics_image_get
    var _fn_ghostty_kitty_graphics_image_get_multi: ghostty_kitty_graphics_image_get_multi
    var _fn_ghostty_kitty_graphics_placement_iterator_new: ghostty_kitty_graphics_placement_iterator_new
    var _fn_ghostty_kitty_graphics_placement_iterator_free: ghostty_kitty_graphics_placement_iterator_free
    var _fn_ghostty_kitty_graphics_placement_iterator_set: ghostty_kitty_graphics_placement_iterator_set
    var _fn_ghostty_kitty_graphics_placement_next: ghostty_kitty_graphics_placement_next
    var _fn_ghostty_kitty_graphics_placement_get: ghostty_kitty_graphics_placement_get
    var _fn_ghostty_kitty_graphics_placement_get_multi: ghostty_kitty_graphics_placement_get_multi
    var _fn_ghostty_kitty_graphics_placement_rect: ghostty_kitty_graphics_placement_rect
    var _fn_ghostty_kitty_graphics_placement_pixel_size: ghostty_kitty_graphics_placement_pixel_size
    var _fn_ghostty_kitty_graphics_placement_grid_size: ghostty_kitty_graphics_placement_grid_size
    var _fn_ghostty_kitty_graphics_placement_viewport_pos: ghostty_kitty_graphics_placement_viewport_pos
    var _fn_ghostty_kitty_graphics_placement_source_rect: ghostty_kitty_graphics_placement_source_rect
    var _fn_ghostty_kitty_graphics_placement_render_info: ghostty_kitty_graphics_placement_render_info
    var _fn_ghostty_render_state_image_iterator_new: ghostty_render_state_image_iterator_new
    var _fn_ghostty_render_state_image_iterator_free: ghostty_render_state_image_iterator_free
    var _fn_ghostty_render_state_image_iterator_next: ghostty_render_state_image_iterator_next
    var _fn_ghostty_render_state_image_get: ghostty_render_state_image_get
    var _fn_ghostty_render_state_image_get_multi: ghostty_render_state_image_get_multi
    var _fn_ghostty_sys_set: ghostty_sys_set
    var _fn_ghostty_alloc: ghostty_alloc
    var _fn_ghostty_free: ghostty_free
    var _fn_ghostty_sys_log_stderr: GhosttySysLogFn
    var _fn_ghostty_snapshot_encode: ghostty_snapshot_encode
    var _fn_ghostty_snapshot_encode_buf: ghostty_snapshot_encode_buf
    var _fn_ghostty_snapshot_encode_alloc: ghostty_snapshot_encode_alloc
    var _fn_ghostty_snapshot_decoder_new: ghostty_snapshot_decoder_new
    var _fn_ghostty_snapshot_decoder_new_buf: ghostty_snapshot_decoder_new_buf
    var _fn_ghostty_snapshot_decoder_free: ghostty_snapshot_decoder_free
    var _fn_ghostty_snapshot_decoder_set: ghostty_snapshot_decoder_set
    var _fn_ghostty_snapshot_decoder_ready: ghostty_snapshot_decoder_ready
    var _fn_ghostty_snapshot_decoder_next: ghostty_snapshot_decoder_next
    var _fn_ghostty_snapshot_decoder_decode: ghostty_snapshot_decoder_decode
    var _fn_ghostty_snapshot_decoder_get: ghostty_snapshot_decoder_get
    var _fn_ghostty_snapshot_decoder_get_multi: ghostty_snapshot_decoder_get_multi
    var _fn_ghostty_terminal_vt_write_until: ghostty_terminal_vt_write_until
    var _fn_ghostty_terminal_continuation_write: ghostty_terminal_continuation_write
    var _fn_ghostty_terminal_continuation_alloc: ghostty_terminal_continuation_alloc
    var _fn_ghostty_terminal_get_multi: ghostty_terminal_get_multi
    var _fn_ghostty_render_state_get_multi: ghostty_render_state_get_multi
    var _fn_ghostty_render_state_row_get_multi: ghostty_render_state_row_get_multi
    var _fn_ghostty_render_state_row_cells_get_multi: ghostty_render_state_row_cells_get_multi
    var _fn_ghostty_cell_get_multi: ghostty_cell_get_multi
    var _fn_ghostty_row_get_multi: ghostty_row_get_multi
    var _fn_ghostty_search_get_multi: ghostty_search_get_multi
    var _fn_ghostty_selection_gesture_get_multi: ghostty_selection_gesture_get_multi
    var _fn_ghostty_formatter_format: ghostty_formatter_format
    var _fn_ghostty_formatter_format_alloc: ghostty_formatter_format_alloc
    var _fn_ghostty_osc_set: ghostty_osc_set
    var _fn_ghostty_sized_init: ghostty_sized_init
    var _fn_ghostty_type_json: ghostty_type_json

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
        self._fn_ghostty_cell_get = _load_symbol[ghostty_cell_get](self.lib, "ghostty_cell_get")
        self._fn_ghostty_row_get = _load_symbol[ghostty_row_get](self.lib, "ghostty_row_get")
        self._fn_ghostty_grid_ref_cell = _load_symbol[ghostty_grid_ref_cell](self.lib, "ghostty_grid_ref_cell")
        self._fn_ghostty_grid_ref_row = _load_symbol[ghostty_grid_ref_row](self.lib, "ghostty_grid_ref_row")
        self._fn_ghostty_grid_ref_graphemes = _load_symbol[ghostty_grid_ref_graphemes](self.lib, "ghostty_grid_ref_graphemes")
        self._fn_ghostty_grid_ref_hyperlink_uri = _load_symbol[ghostty_grid_ref_hyperlink_uri](self.lib, "ghostty_grid_ref_hyperlink_uri")
        self._fn_ghostty_grid_ref_style = _load_symbol[ghostty_grid_ref_style](self.lib, "ghostty_grid_ref_style")
        self._fn_ghostty_style_default = _load_symbol[ghostty_style_default](self.lib, "ghostty_style_default")
        self._fn_ghostty_style_is_default = _load_symbol[ghostty_style_is_default](self.lib, "ghostty_style_is_default")
        self._fn_ghostty_tracked_grid_ref_free = _load_symbol[ghostty_tracked_grid_ref_free](self.lib, "ghostty_tracked_grid_ref_free")
        self._fn_ghostty_tracked_grid_ref_has_value = _load_symbol[ghostty_tracked_grid_ref_has_value](self.lib, "ghostty_tracked_grid_ref_has_value")
        self._fn_ghostty_tracked_grid_ref_point = _load_symbol[ghostty_tracked_grid_ref_point](self.lib, "ghostty_tracked_grid_ref_point")
        self._fn_ghostty_tracked_grid_ref_set = _load_symbol[ghostty_tracked_grid_ref_set](self.lib, "ghostty_tracked_grid_ref_set")
        self._fn_ghostty_tracked_grid_ref_snapshot = _load_symbol[ghostty_tracked_grid_ref_snapshot](self.lib, "ghostty_tracked_grid_ref_snapshot")
        self._fn_ghostty_terminal_grid_ref = _load_symbol[ghostty_terminal_grid_ref](self.lib, "ghostty_terminal_grid_ref")
        self._fn_ghostty_terminal_grid_ref_track = _load_symbol[ghostty_terminal_grid_ref_track](self.lib, "ghostty_terminal_grid_ref_track")
        self._fn_ghostty_terminal_point_from_grid_ref = _load_symbol[ghostty_terminal_point_from_grid_ref](self.lib, "ghostty_terminal_point_from_grid_ref")
        self._fn_ghostty_selection_gesture_event_new = _load_symbol[ghostty_selection_gesture_event_new](self.lib, "ghostty_selection_gesture_event_new")
        self._fn_ghostty_selection_gesture_event_free = _load_symbol[ghostty_selection_gesture_event_free](self.lib, "ghostty_selection_gesture_event_free")
        self._fn_ghostty_selection_gesture_event_set = _load_symbol[ghostty_selection_gesture_event_set](self.lib, "ghostty_selection_gesture_event_set")
        self._fn_ghostty_selection_gesture_event = _load_symbol[ghostty_selection_gesture_event](self.lib, "ghostty_selection_gesture_event")
        self._fn_ghostty_selection_gesture_new = _load_symbol[ghostty_selection_gesture_new](self.lib, "ghostty_selection_gesture_new")
        self._fn_ghostty_selection_gesture_free = _load_symbol[ghostty_selection_gesture_free](self.lib, "ghostty_selection_gesture_free")
        self._fn_ghostty_selection_gesture_reset = _load_symbol[ghostty_selection_gesture_reset](self.lib, "ghostty_selection_gesture_reset")
        self._fn_ghostty_selection_gesture_get = _load_symbol[ghostty_selection_gesture_get](self.lib, "ghostty_selection_gesture_get")
        self._fn_ghostty_terminal_select_word = _load_symbol[ghostty_terminal_select_word](self.lib, "ghostty_terminal_select_word")
        self._fn_ghostty_terminal_select_word_between = _load_symbol[ghostty_terminal_select_word_between](self.lib, "ghostty_terminal_select_word_between")
        self._fn_ghostty_terminal_select_line = _load_symbol[ghostty_terminal_select_line](self.lib, "ghostty_terminal_select_line")
        self._fn_ghostty_terminal_select_all = _load_symbol[ghostty_terminal_select_all](self.lib, "ghostty_terminal_select_all")
        self._fn_ghostty_terminal_select_output = _load_symbol[ghostty_terminal_select_output](self.lib, "ghostty_terminal_select_output")
        self._fn_ghostty_terminal_selection_adjust = _load_symbol[ghostty_terminal_selection_adjust](self.lib, "ghostty_terminal_selection_adjust")
        self._fn_ghostty_terminal_selection_order = _load_symbol[ghostty_terminal_selection_order](self.lib, "ghostty_terminal_selection_order")
        self._fn_ghostty_terminal_selection_ordered = _load_symbol[ghostty_terminal_selection_ordered](self.lib, "ghostty_terminal_selection_ordered")
        self._fn_ghostty_terminal_selection_contains = _load_symbol[ghostty_terminal_selection_contains](self.lib, "ghostty_terminal_selection_contains")
        self._fn_ghostty_terminal_selection_equal = _load_symbol[ghostty_terminal_selection_equal](self.lib, "ghostty_terminal_selection_equal")
        self._fn_ghostty_search_new = _load_symbol[ghostty_search_new](self.lib, "ghostty_search_new")
        self._fn_ghostty_search_free = _load_symbol[ghostty_search_free](self.lib, "ghostty_search_free")
        self._fn_ghostty_search_tick = _load_symbol[ghostty_search_tick](self.lib, "ghostty_search_tick")
        self._fn_ghostty_search_feed = _load_symbol[ghostty_search_feed](self.lib, "ghostty_search_feed")
        self._fn_ghostty_search_run = _load_symbol[ghostty_search_run](self.lib, "ghostty_search_run")
        self._fn_ghostty_search_select_next = _load_symbol[ghostty_search_select_next](self.lib, "ghostty_search_select_next")
        self._fn_ghostty_search_select_prev = _load_symbol[ghostty_search_select_prev](self.lib, "ghostty_search_select_prev")
        self._fn_ghostty_search_set = _load_symbol[ghostty_search_set](self.lib, "ghostty_search_set")
        self._fn_ghostty_search_get = _load_symbol[ghostty_search_get](self.lib, "ghostty_search_get")
        self._fn_ghostty_focus_encode = _load_symbol[ghostty_focus_encode](self.lib, "ghostty_focus_encode")
        self._fn_ghostty_paste_encode = _load_symbol[ghostty_paste_encode](self.lib, "ghostty_paste_encode")
        self._fn_ghostty_size_report_encode = _load_symbol[ghostty_size_report_encode](self.lib, "ghostty_size_report_encode")
        self._fn_ghostty_mode_report_encode = _load_symbol[ghostty_mode_report_encode](self.lib, "ghostty_mode_report_encode")
        self._fn_ghostty_color_scheme_report_encode = _load_symbol[ghostty_color_scheme_report_encode](self.lib, "ghostty_color_scheme_report_encode")
        self._fn_ghostty_key_encoder_set_from_terminal = _load_symbol[ghostty_key_encoder_set_from_terminal](self.lib, "ghostty_key_encoder_set_from_terminal")
        self._fn_ghostty_terminal_paste = _load_symbol[ghostty_terminal_paste](self.lib, "ghostty_terminal_paste")
        self._fn_ghostty_color_parse_x11 = _load_symbol[ghostty_color_parse_x11](self.lib, "ghostty_color_parse_x11")
        self._fn_ghostty_color_parse = _load_symbol[ghostty_color_parse](self.lib, "ghostty_color_parse")
        self._fn_ghostty_color_parse_palette_entry = _load_symbol[ghostty_color_parse_palette_entry](self.lib, "ghostty_color_parse_palette_entry")
        self._fn_ghostty_color_palette_default = _load_symbol[ghostty_color_palette_default](self.lib, "ghostty_color_palette_default")
        self._fn_ghostty_color_palette_generate = _load_symbol[ghostty_color_palette_generate](self.lib, "ghostty_color_palette_generate")
        self._fn_ghostty_color_luminance = _load_symbol[ghostty_color_luminance](self.lib, "ghostty_color_luminance")
        self._fn_ghostty_color_perceived_luminance = _load_symbol[ghostty_color_perceived_luminance](self.lib, "ghostty_color_perceived_luminance")
        self._fn_ghostty_color_contrast = _load_symbol[ghostty_color_contrast](self.lib, "ghostty_color_contrast")
        self._fn_ghostty_color_x11_names = _load_symbol[ghostty_color_x11_names](self.lib, "ghostty_color_x11_names")
        self._fn_ghostty_color_x11_name_count = _load_symbol[ghostty_color_x11_name_count](self.lib, "ghostty_color_x11_name_count")
        self._fn_ghostty_unicode_codepoint_width = _load_symbol[ghostty_unicode_codepoint_width](self.lib, "ghostty_unicode_codepoint_width")
        self._fn_ghostty_unicode_grapheme_width = _load_symbol[ghostty_unicode_grapheme_width](self.lib, "ghostty_unicode_grapheme_width")
        self._fn_ghostty_build_info = _load_symbol[ghostty_build_info](self.lib, "ghostty_build_info")
        self._fn_ghostty_version = _load_symbol[ghostty_version](self.lib, "ghostty_version")
        self._fn_ghostty_kitty_graphics_get = _load_symbol[ghostty_kitty_graphics_get](self.lib, "ghostty_kitty_graphics_get")
        self._fn_ghostty_kitty_graphics_animation_tick = _load_symbol[ghostty_kitty_graphics_animation_tick](self.lib, "ghostty_kitty_graphics_animation_tick")
        self._fn_ghostty_kitty_graphics_image = _load_symbol[ghostty_kitty_graphics_image](self.lib, "ghostty_kitty_graphics_image")
        self._fn_ghostty_kitty_graphics_image_get = _load_symbol[ghostty_kitty_graphics_image_get](self.lib, "ghostty_kitty_graphics_image_get")
        self._fn_ghostty_kitty_graphics_image_get_multi = _load_symbol[ghostty_kitty_graphics_image_get_multi](self.lib, "ghostty_kitty_graphics_image_get_multi")
        self._fn_ghostty_kitty_graphics_placement_iterator_new = _load_symbol[ghostty_kitty_graphics_placement_iterator_new](self.lib, "ghostty_kitty_graphics_placement_iterator_new")
        self._fn_ghostty_kitty_graphics_placement_iterator_free = _load_symbol[ghostty_kitty_graphics_placement_iterator_free](self.lib, "ghostty_kitty_graphics_placement_iterator_free")
        self._fn_ghostty_kitty_graphics_placement_iterator_set = _load_symbol[ghostty_kitty_graphics_placement_iterator_set](self.lib, "ghostty_kitty_graphics_placement_iterator_set")
        self._fn_ghostty_kitty_graphics_placement_next = _load_symbol[ghostty_kitty_graphics_placement_next](self.lib, "ghostty_kitty_graphics_placement_next")
        self._fn_ghostty_kitty_graphics_placement_get = _load_symbol[ghostty_kitty_graphics_placement_get](self.lib, "ghostty_kitty_graphics_placement_get")
        self._fn_ghostty_kitty_graphics_placement_get_multi = _load_symbol[ghostty_kitty_graphics_placement_get_multi](self.lib, "ghostty_kitty_graphics_placement_get_multi")
        self._fn_ghostty_kitty_graphics_placement_rect = _load_symbol[ghostty_kitty_graphics_placement_rect](self.lib, "ghostty_kitty_graphics_placement_rect")
        self._fn_ghostty_kitty_graphics_placement_pixel_size = _load_symbol[ghostty_kitty_graphics_placement_pixel_size](self.lib, "ghostty_kitty_graphics_placement_pixel_size")
        self._fn_ghostty_kitty_graphics_placement_grid_size = _load_symbol[ghostty_kitty_graphics_placement_grid_size](self.lib, "ghostty_kitty_graphics_placement_grid_size")
        self._fn_ghostty_kitty_graphics_placement_viewport_pos = _load_symbol[ghostty_kitty_graphics_placement_viewport_pos](self.lib, "ghostty_kitty_graphics_placement_viewport_pos")
        self._fn_ghostty_kitty_graphics_placement_source_rect = _load_symbol[ghostty_kitty_graphics_placement_source_rect](self.lib, "ghostty_kitty_graphics_placement_source_rect")
        self._fn_ghostty_kitty_graphics_placement_render_info = _load_symbol[ghostty_kitty_graphics_placement_render_info](self.lib, "ghostty_kitty_graphics_placement_render_info")
        self._fn_ghostty_render_state_image_iterator_new = _load_symbol[ghostty_render_state_image_iterator_new](self.lib, "ghostty_render_state_image_iterator_new")
        self._fn_ghostty_render_state_image_iterator_free = _load_symbol[ghostty_render_state_image_iterator_free](self.lib, "ghostty_render_state_image_iterator_free")
        self._fn_ghostty_render_state_image_iterator_next = _load_symbol[ghostty_render_state_image_iterator_next](self.lib, "ghostty_render_state_image_iterator_next")
        self._fn_ghostty_render_state_image_get = _load_symbol[ghostty_render_state_image_get](self.lib, "ghostty_render_state_image_get")
        self._fn_ghostty_render_state_image_get_multi = _load_symbol[ghostty_render_state_image_get_multi](self.lib, "ghostty_render_state_image_get_multi")
        self._fn_ghostty_sys_set = _load_symbol[ghostty_sys_set](self.lib, "ghostty_sys_set")
        self._fn_ghostty_alloc = _load_symbol[ghostty_alloc](self.lib, "ghostty_alloc")
        self._fn_ghostty_free = _load_symbol[ghostty_free](self.lib, "ghostty_free")
        self._fn_ghostty_sys_log_stderr = _load_symbol[GhosttySysLogFn](self.lib, "ghostty_sys_log_stderr")
        self._fn_ghostty_snapshot_encode = _load_symbol[ghostty_snapshot_encode](self.lib, "ghostty_snapshot_encode")
        self._fn_ghostty_snapshot_encode_buf = _load_symbol[ghostty_snapshot_encode_buf](self.lib, "ghostty_snapshot_encode_buf")
        self._fn_ghostty_snapshot_encode_alloc = _load_symbol[ghostty_snapshot_encode_alloc](self.lib, "ghostty_snapshot_encode_alloc")
        self._fn_ghostty_snapshot_decoder_new = _load_symbol[ghostty_snapshot_decoder_new](self.lib, "ghostty_snapshot_decoder_new")
        self._fn_ghostty_snapshot_decoder_new_buf = _load_symbol[ghostty_snapshot_decoder_new_buf](self.lib, "ghostty_snapshot_decoder_new_buf")
        self._fn_ghostty_snapshot_decoder_free = _load_symbol[ghostty_snapshot_decoder_free](self.lib, "ghostty_snapshot_decoder_free")
        self._fn_ghostty_snapshot_decoder_set = _load_symbol[ghostty_snapshot_decoder_set](self.lib, "ghostty_snapshot_decoder_set")
        self._fn_ghostty_snapshot_decoder_ready = _load_symbol[ghostty_snapshot_decoder_ready](self.lib, "ghostty_snapshot_decoder_ready")
        self._fn_ghostty_snapshot_decoder_next = _load_symbol[ghostty_snapshot_decoder_next](self.lib, "ghostty_snapshot_decoder_next")
        self._fn_ghostty_snapshot_decoder_decode = _load_symbol[ghostty_snapshot_decoder_decode](self.lib, "ghostty_snapshot_decoder_decode")
        self._fn_ghostty_snapshot_decoder_get = _load_symbol[ghostty_snapshot_decoder_get](self.lib, "ghostty_snapshot_decoder_get")
        self._fn_ghostty_snapshot_decoder_get_multi = _load_symbol[ghostty_snapshot_decoder_get_multi](self.lib, "ghostty_snapshot_decoder_get_multi")
        self._fn_ghostty_terminal_vt_write_until = _load_symbol[ghostty_terminal_vt_write_until](self.lib, "ghostty_terminal_vt_write_until")
        self._fn_ghostty_terminal_continuation_write = _load_symbol[ghostty_terminal_continuation_write](self.lib, "ghostty_terminal_continuation_write")
        self._fn_ghostty_terminal_continuation_alloc = _load_symbol[ghostty_terminal_continuation_alloc](self.lib, "ghostty_terminal_continuation_alloc")
        self._fn_ghostty_terminal_get_multi = _load_symbol[ghostty_terminal_get_multi](self.lib, "ghostty_terminal_get_multi")
        self._fn_ghostty_render_state_get_multi = _load_symbol[ghostty_render_state_get_multi](self.lib, "ghostty_render_state_get_multi")
        self._fn_ghostty_render_state_row_get_multi = _load_symbol[ghostty_render_state_row_get_multi](self.lib, "ghostty_render_state_row_get_multi")
        self._fn_ghostty_render_state_row_cells_get_multi = _load_symbol[ghostty_render_state_row_cells_get_multi](self.lib, "ghostty_render_state_row_cells_get_multi")
        self._fn_ghostty_cell_get_multi = _load_symbol[ghostty_cell_get_multi](self.lib, "ghostty_cell_get_multi")
        self._fn_ghostty_row_get_multi = _load_symbol[ghostty_row_get_multi](self.lib, "ghostty_row_get_multi")
        self._fn_ghostty_search_get_multi = _load_symbol[ghostty_search_get_multi](self.lib, "ghostty_search_get_multi")
        self._fn_ghostty_selection_gesture_get_multi = _load_symbol[ghostty_selection_gesture_get_multi](self.lib, "ghostty_selection_gesture_get_multi")
        self._fn_ghostty_formatter_format = _load_symbol[ghostty_formatter_format](self.lib, "ghostty_formatter_format")
        self._fn_ghostty_formatter_format_alloc = _load_symbol[ghostty_formatter_format_alloc](self.lib, "ghostty_formatter_format_alloc")
        self._fn_ghostty_osc_set = _load_symbol[ghostty_osc_set](self.lib, "ghostty_osc_set")
        self._fn_ghostty_sized_init = _load_symbol[ghostty_sized_init](self.lib, "ghostty_sized_init")
        self._fn_ghostty_type_json = _load_symbol[ghostty_type_json](self.lib, "ghostty_type_json")
