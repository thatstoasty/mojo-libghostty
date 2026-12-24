"""C types and constants for the `libghostty-vt` render state API.

The enum constants are generated from `ghostty/vt/render.h` and
`ghostty/vt/types.h` (libghostty-vt 1.1.0). Data keys note their C output type
in parentheses.
"""

from std.ffi import c_int, c_size_t
from libghostty_mojo.ghostty.api import ghostty
from libghostty_mojo.ghostty.handle import c_bool
from libghostty_mojo.ghostty.terminal import GhosttyTerminal
from libghostty_mojo.ghostty.types import (
    GhosttyAllocator,
    GhosttyResult,
    ImmutExternalPointer,
    MutExternalPointer,
    _check,
)

comptime GhosttyRenderState = MutExternalPointer[NoneType]
"""Opaque handle to a render state."""
comptime GhosttyRenderStateRowIterator = MutExternalPointer[NoneType]
"""Opaque handle to a render state row iterator."""
comptime GhosttyRenderStateRowCells = MutExternalPointer[NoneType]
"""Opaque handle to a render state row cells iterator."""
comptime GhosttyRenderStateImageIterator = MutExternalPointer[NoneType]
"""Opaque handle to a render state image placement iterator."""

comptime GhosttyRenderStateDirty = c_int
"""Type alias for the render state dirty enumeration."""
comptime GhosttyImageLayer = c_int
"""Type alias for the image layer enumeration."""
comptime GhosttyImageProtocol = c_int
"""Type alias for the image protocol enumeration."""
comptime GhosttyRenderStateKittyPlacementKind = c_int
"""Type alias for the Kitty placement kind enumeration."""
comptime GhosttyRenderStateImageData = c_int
"""Type alias for the render state image data key enumeration."""
comptime GhosttyRenderStateData = c_int
"""Type alias for the render state data key enumeration."""
comptime GhosttyRenderStateOption = c_int
"""Type alias for the render state option enumeration."""
comptime GhosttyRenderStateRowData = c_int
"""Type alias for the row data key enumeration."""
comptime GhosttyRenderStateRowOption = c_int
"""Type alias for the row option enumeration."""
comptime GhosttyRenderStateRowCellsData = c_int
"""Type alias for the row cell data key enumeration."""
comptime GhosttyCursorStyle = c_int
"""Type alias for the cursor visual style enumeration."""


@fieldwise_init
struct GhosttyRenderStateOverscan(Equatable, TrivialRegisterPassable, Writable):
    """Rows above and below the viewport. Mirrors the C `GhosttyRenderStateOverscan`."""

    var above: UInt16
    """Rows above the top of the viewport."""
    var below: UInt16
    """Rows below the bottom of the viewport."""


@fieldwise_init
struct GhosttyRenderStateRowId(Equatable, TrivialRegisterPassable):
    """The identity of a row across updates. Mirrors the C `GhosttyRenderStateRowId`.

    Treat it as opaque: only equality is meaningful. An all-zero id is never
    valid, so it can mean "no row".
    """

    var bits0: UInt64
    """First opaque word."""
    var bits1: UInt64
    """Second opaque word."""


@fieldwise_init
struct GhosttyRenderStateRowSelection(TrivialRegisterPassable):
    """A row's selected cell range. Mirrors the sized C struct `GhosttyRenderStateRowSelection`."""

    var size: c_size_t
    """Size of this struct in bytes: always 16."""
    var start_x: UInt16
    """First selected column."""
    var end_x: UInt16
    """Last selected column, inclusive."""
    var _padding: UInt32
    """Tail padding, matching the C layout."""

    @staticmethod
    def sized() -> Self:
        """Build an empty selection with `size` set, as `GHOSTTY_INIT_SIZED` does.

        Returns:
            The selection, ready to pass to a getter.
        """
        return Self(16, 0, 0, 0)


@fieldwise_init
struct GhosttyRenderStateCursor(TrivialRegisterPassable):
    """All cursor state. Mirrors the sized C struct `GhosttyRenderStateCursor` (24 bytes).

    The C `bool` fields are `UInt8` here: 1 for true, 0 for false.
    """

    var size: c_size_t
    """Size of this struct in bytes: always 24."""
    var viewport_has_value: UInt8
    """Whether the cursor is inside the viewport. The viewport fields are only valid if so."""
    var _pad0: UInt8
    """Padding, matching the C layout."""
    var viewport_x: UInt16
    """Cursor column in the viewport."""
    var viewport_y: UInt16
    """Cursor row in the viewport."""
    var wide_tail: UInt8
    """Whether the cursor is on the tail of a wide character."""
    var visible: UInt8
    """Whether the cursor is visible based on terminal modes."""
    var blinking: UInt8
    """Whether the cursor should blink based on terminal modes."""
    var password_input: UInt8
    """Whether the cursor is at a password input field."""
    var _pad1: UInt16
    """Padding, matching the C layout."""
    var visual_style: GhosttyCursorStyle
    """One of the `GHOSTTY_CURSOR_STYLE_*` constants."""

    @staticmethod
    def sized() -> Self:
        """Build an empty cursor with `size` set, as `GHOSTTY_INIT_SIZED` does.

        Returns:
            The cursor, ready to pass to a getter.
        """
        return Self(24, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)


@fieldwise_init
struct GhosttyBuffer[origin: MutOrigin](TrivialRegisterPassable):
    """A caller-provided byte buffer. Mirrors the C `GhosttyBuffer`.

    On `GHOSTTY_SUCCESS`, `len` is the number of bytes written; on
    `GHOSTTY_OUT_OF_SPACE` it is the capacity needed.

    Parameters:
        origin: The origin of the buffer.
    """

    var ptr: Pointer[UInt8, Self.origin]
    """Destination for the bytes."""
    var cap: c_size_t
    """Capacity of `ptr` in bytes."""
    var len: c_size_t
    """Bytes written, or the capacity needed."""


# GhosttyRenderStateDirty.
comptime GHOSTTY_RENDER_STATE_DIRTY_FALSE = 0
"""Not dirty at all; rendering can be skipped."""
comptime GHOSTTY_RENDER_STATE_DIRTY_PARTIAL = 1
"""Some rows changed; renderer can redraw incrementally."""
comptime GHOSTTY_RENDER_STATE_DIRTY_FULL = 2
"""Global state changed; renderer should redraw everything."""

# GhosttyRenderStateData.
comptime GHOSTTY_RENDER_STATE_DATA_INVALID = 0
"""Invalid / sentinel value."""
comptime GHOSTTY_RENDER_STATE_DATA_COLS = 1
"""Viewport width in cells (uint16_t)."""
comptime GHOSTTY_RENDER_STATE_DATA_ROWS = 2
"""Viewport height in cells (uint16_t)."""
comptime GHOSTTY_RENDER_STATE_DATA_DIRTY = 3
"""Current dirty state (GhosttyRenderStateDirty)."""
comptime GHOSTTY_RENDER_STATE_DATA_ROW_ITERATOR = 4
"""Populate a pre-allocated GhosttyRenderStateRowIterator with row data from the render state (GhosttyRenderStateRowIterator)."""
comptime GHOSTTY_RENDER_STATE_DATA_COLOR_BACKGROUND = 5
"""Default/current background color (GhosttyColorRgb)."""
comptime GHOSTTY_RENDER_STATE_DATA_COLOR_FOREGROUND = 6
"""Default/current foreground color (GhosttyColorRgb)."""
comptime GHOSTTY_RENDER_STATE_DATA_COLOR_CURSOR = 7
"""Cursor color when explicitly set by terminal state (GhosttyColorRgb)."""
comptime GHOSTTY_RENDER_STATE_DATA_COLOR_CURSOR_HAS_VALUE = 8
"""Whether an explicit cursor color is set (bool)."""
comptime GHOSTTY_RENDER_STATE_DATA_COLOR_PALETTE = 9
"""The active 256-color palette (GhosttyColorRgb[256])."""
comptime GHOSTTY_RENDER_STATE_DATA_CURSOR_VISUAL_STYLE = 10
"""The visual style of the cursor (GhosttyCursorStyle)."""
comptime GHOSTTY_RENDER_STATE_DATA_CURSOR_VISIBLE = 11
"""Whether the cursor is visible based on terminal modes (bool)."""
comptime GHOSTTY_RENDER_STATE_DATA_CURSOR_BLINKING = 12
"""Whether the cursor should blink based on terminal modes (bool)."""
comptime GHOSTTY_RENDER_STATE_DATA_CURSOR_PASSWORD_INPUT = 13
"""Whether the cursor is at a password input field (bool)."""
comptime GHOSTTY_RENDER_STATE_DATA_CURSOR_VIEWPORT_HAS_VALUE = 14
"""Whether the cursor is visible within the viewport (bool)."""
comptime GHOSTTY_RENDER_STATE_DATA_CURSOR_VIEWPORT_X = 15
"""Cursor viewport x position in cells (uint16_t)."""
comptime GHOSTTY_RENDER_STATE_DATA_CURSOR_VIEWPORT_Y = 16
"""Cursor viewport y position in cells (uint16_t)."""
comptime GHOSTTY_RENDER_STATE_DATA_CURSOR_VIEWPORT_WIDE_TAIL = 17
"""Whether the cursor is on the tail of a wide character (bool)."""
comptime GHOSTTY_RENDER_STATE_DATA_CURSOR = 18
"""All cursor state in one sized struct (GhosttyRenderStateCursor)."""
comptime GHOSTTY_RENDER_STATE_DATA_COLORS = 19
"""All render-state colors in one sized struct (GhosttyRenderStateColors)."""
comptime GHOSTTY_RENDER_STATE_DATA_OVERSCAN = 20
"""How many overscan rows the last update captured on each side (GhosttyRenderStateOverscan)."""
comptime GHOSTTY_RENDER_STATE_DATA_OVERSCAN_REQUEST = 21
"""The overscan request most recently set with GHOSTTY_RENDER_STATE_OPT_OVERSCAN (GhosttyRenderStateOverscan)."""
comptime GHOSTTY_RENDER_STATE_DATA_IMAGE_ITERATOR = 22
"""Populate an existing GhosttyRenderStateImageIterator with the image placements found by the last update."""
comptime GHOSTTY_RENDER_STATE_DATA_IMAGE_PLACEMENTS_GENERATION = 23
"""A value (uint64_t) that changes whenever an update changes the placements that GHOSTTY_RENDER_STATE_DATA_IMAGE_ITERATOR returns."""

# GhosttyRenderStateOption.
comptime GHOSTTY_RENDER_STATE_OPT_INVALID = 0
"""Not a real option. ghostty_render_state_set() returns GHOSTTY_INVALID_VALUE for it."""
comptime GHOSTTY_RENDER_STATE_OPT_DIRTY = 1
"""Set dirty state (GhosttyRenderStateDirty)."""
comptime GHOSTTY_RENDER_STATE_OPT_OVERSCAN = 2
"""Request overscan rows above and below the viewport (GhosttyRenderStateOverscan)."""

# GhosttyRenderStateRowData.
comptime GHOSTTY_RENDER_STATE_ROW_DATA_INVALID = 0
"""Invalid / sentinel value."""
comptime GHOSTTY_RENDER_STATE_ROW_DATA_DIRTY = 1
"""Whether the current row is dirty (bool)."""
comptime GHOSTTY_RENDER_STATE_ROW_DATA_RAW = 2
"""The raw row value (GhosttyRow)."""
comptime GHOSTTY_RENDER_STATE_ROW_DATA_CELLS = 3
"""Populate a pre-allocated GhosttyRenderStateRowCells with cell data for the current row (GhosttyRenderStateRowCells)."""
comptime GHOSTTY_RENDER_STATE_ROW_DATA_SELECTION = 4
"""Row-local selected cell range (GhosttyRenderStateRowSelection)."""
comptime GHOSTTY_RENDER_STATE_ROW_DATA_CELLS_RAW = 5
"""A borrowed view of the raw cell values for the current row (GhosttyCellsView)."""
comptime GHOSTTY_RENDER_STATE_ROW_DATA_VIEWPORT_Y = 6
"""The row's position relative to the top of the viewport (int32_t)."""
comptime GHOSTTY_RENDER_STATE_ROW_DATA_ID = 7
"""The row's identity across updates (GhosttyRenderStateRowId)."""

# GhosttyRenderStateRowOption.
comptime GHOSTTY_RENDER_STATE_ROW_OPT_INVALID = 0
"""Not a real option. ghostty_render_state_row_set() returns GHOSTTY_INVALID_VALUE for it."""
comptime GHOSTTY_RENDER_STATE_ROW_OPT_DIRTY = 1
"""Set dirty state for the current row (bool)."""

# GhosttyRenderStateRowCellsData.
comptime GHOSTTY_RENDER_STATE_ROW_CELLS_DATA_INVALID = 0
"""Invalid / sentinel value."""
comptime GHOSTTY_RENDER_STATE_ROW_CELLS_DATA_RAW = 1
"""The raw cell value (GhosttyCell)."""
comptime GHOSTTY_RENDER_STATE_ROW_CELLS_DATA_STYLE = 2
"""The style for the current cell (GhosttyStyle)."""
comptime GHOSTTY_RENDER_STATE_ROW_CELLS_DATA_GRAPHEMES_LEN = 3
"""The total number of grapheme codepoints including the base codepoint (uint32_t)."""
comptime GHOSTTY_RENDER_STATE_ROW_CELLS_DATA_GRAPHEMES_BUF = 4
"""Copy the cell's grapheme codepoints into a buffer you provide (GhosttyCodepointBuffer)."""
comptime GHOSTTY_RENDER_STATE_ROW_CELLS_DATA_BG_COLOR = 5
"""The resolved background color of the cell (GhosttyColorRgb)."""
comptime GHOSTTY_RENDER_STATE_ROW_CELLS_DATA_FG_COLOR = 6
"""The resolved foreground color of the cell (GhosttyColorRgb)."""
comptime GHOSTTY_RENDER_STATE_ROW_CELLS_DATA_SELECTED = 7
"""Whether the cell is contained within the current selection (bool)."""
comptime GHOSTTY_RENDER_STATE_ROW_CELLS_DATA_HAS_STYLING = 8
"""Whether the cell has any explicit styling (bool)."""
comptime GHOSTTY_RENDER_STATE_ROW_CELLS_DATA_GRAPHEMES_UTF8 = 9
"""Encode the current cell's full grapheme cluster as UTF-8 into a caller-provided buffer (GhosttyBuffer)."""

# GhosttyCursorStyle.
comptime GHOSTTY_CURSOR_STYLE_BAR = 0
"""Bar cursor (DECSCUSR 5, 6)."""
comptime GHOSTTY_CURSOR_STYLE_BLOCK = 1
"""Block cursor (DECSCUSR 1, 2)."""
comptime GHOSTTY_CURSOR_STYLE_UNDERLINE = 2
"""Underline cursor (DECSCUSR 3, 4)."""
comptime GHOSTTY_CURSOR_STYLE_BLOCK_HOLLOW = 3
"""Hollow block cursor."""

# GhosttyImageLayer.
comptime GHOSTTY_IMAGE_LAYER_BELOW_BACKGROUND = 0
"""Below the cell background colors."""
comptime GHOSTTY_IMAGE_LAYER_BELOW_TEXT = 1
"""Above the cell background colors and below the text."""
comptime GHOSTTY_IMAGE_LAYER_ABOVE_TEXT = 2
"""Above the text."""

# Layer masks for filters such as `GHOSTTY_KITTY_GRAPHICS_PLACEMENT_ITERATOR_OPT_LAYER`.
comptime GHOSTTY_IMAGE_LAYER_MASK_BELOW_BACKGROUND = UInt32(1) << GHOSTTY_IMAGE_LAYER_BELOW_BACKGROUND
"""Mask bit for `GHOSTTY_IMAGE_LAYER_BELOW_BACKGROUND`."""
comptime GHOSTTY_IMAGE_LAYER_MASK_BELOW_TEXT = UInt32(1) << GHOSTTY_IMAGE_LAYER_BELOW_TEXT
"""Mask bit for `GHOSTTY_IMAGE_LAYER_BELOW_TEXT`."""
comptime GHOSTTY_IMAGE_LAYER_MASK_ABOVE_TEXT = UInt32(1) << GHOSTTY_IMAGE_LAYER_ABOVE_TEXT
"""Mask bit for `GHOSTTY_IMAGE_LAYER_ABOVE_TEXT`."""

# GhosttyImageProtocol.
comptime GHOSTTY_IMAGE_PROTOCOL_KITTY = 0
"""The Kitty graphics protocol."""

# GhosttyRenderStateKittyPlacementKind.
comptime GHOSTTY_RENDER_STATE_KITTY_PLACEMENT_KIND_VIRTUAL = 0
"""Part of a virtual placement: one run of neighboring placeholder cells in a single row."""
comptime GHOSTTY_RENDER_STATE_KITTY_PLACEMENT_KIND_RELATIVE = 1
"""A placement that a program positioned relative to another placement, its parent."""
comptime GHOSTTY_RENDER_STATE_KITTY_PLACEMENT_KIND_FIXED = 2
"""A placement at a cell on the screen."""

# GhosttyRenderStateImageData.
comptime GHOSTTY_RENDER_STATE_IMAGE_DATA_INVALID = 0
"""Invalid value."""
comptime GHOSTTY_RENDER_STATE_IMAGE_DATA_PROTOCOL = 1
"""The protocol the image came from (GhosttyImageProtocol)."""
comptime GHOSTTY_RENDER_STATE_IMAGE_DATA_IMAGE_ID = 2
"""The ID of the image to draw (uint32_t)."""
comptime GHOSTTY_RENDER_STATE_IMAGE_DATA_IMAGE_GENERATION = 3
"""The generation of the image's contents (uint64_t)."""
comptime GHOSTTY_RENDER_STATE_IMAGE_DATA_LAYER = 4
"""The layer to draw the image in (GhosttyImageLayer)."""
comptime GHOSTTY_RENDER_STATE_IMAGE_DATA_Z = 5
"""The z-index (int32_t), which orders images within a layer."""
comptime GHOSTTY_RENDER_STATE_IMAGE_DATA_VIEWPORT_COL = 6
"""The column of the top-left cell (int32_t), where 0 is the leftmost column of the viewport."""
comptime GHOSTTY_RENDER_STATE_IMAGE_DATA_VIEWPORT_ROW = 7
"""The row of the top-left cell (int32_t), where 0 is the top row of the viewport."""
comptime GHOSTTY_RENDER_STATE_IMAGE_DATA_GRID_COLS = 8
"""The number of columns of cells the placement covers (uint32_t)."""
comptime GHOSTTY_RENDER_STATE_IMAGE_DATA_GRID_ROWS = 9
"""The number of rows of cells the placement covers (uint32_t)."""
comptime GHOSTTY_RENDER_STATE_IMAGE_DATA_CELL_OFFSET_X = 10
"""How far the image starts from the left edge of the top-left cell, in pixels (uint32_t)."""
comptime GHOSTTY_RENDER_STATE_IMAGE_DATA_CELL_OFFSET_Y = 11
"""How far the image starts from the top edge of the top-left cell, in pixels (uint32_t)."""
comptime GHOSTTY_RENDER_STATE_IMAGE_DATA_PIXEL_WIDTH = 12
"""The width to draw the image at, in pixels (uint32_t)."""
comptime GHOSTTY_RENDER_STATE_IMAGE_DATA_PIXEL_HEIGHT = 13
"""The height to draw the image at, in pixels (uint32_t)."""
comptime GHOSTTY_RENDER_STATE_IMAGE_DATA_SOURCE_X = 14
"""The left edge of the part of the image to draw, in image pixels (uint32_t)."""
comptime GHOSTTY_RENDER_STATE_IMAGE_DATA_SOURCE_Y = 15
"""The top edge of the part of the image to draw, in image pixels (uint32_t)."""
comptime GHOSTTY_RENDER_STATE_IMAGE_DATA_SOURCE_WIDTH = 16
"""The width of the part of the image to draw, in image pixels (uint32_t)."""
comptime GHOSTTY_RENDER_STATE_IMAGE_DATA_SOURCE_HEIGHT = 17
"""The height of the part of the image to draw, in image pixels (uint32_t)."""
comptime GHOSTTY_RENDER_STATE_IMAGE_DATA_KITTY_PLACEMENT_ID = 18
"""Kitty graphics only: the placement ID (uint32_t), or 0 if there isn't one."""
comptime GHOSTTY_RENDER_STATE_IMAGE_DATA_KITTY_KIND = 19
"""Kitty graphics only: the kind of placement (GhosttyRenderStateKittyPlacementKind)."""


def ghostty_render_state_new(allocator: Optional[GhosttyAllocator] = None) raises -> GhosttyRenderState:
    """Create a render state using the given or default allocator.

    Args:
        allocator: The allocator, or None for the library's default.

    Returns:
        The new handle. The caller owns it and must free it with `ghostty_render_state_free`.

    Raises:
        Error: If it could not be created.
    """
    var handle: Optional[GhosttyRenderState] = None
    var code = ghostty()._fn_ghostty_render_state_new(allocator, Pointer(to=handle))
    _check(code, "ghostty_render_state_new")
    if not handle:
        raise Error("ghostty_render_state_new succeeded but returned NULL")
    return handle.value()


def ghostty_render_state_row_iterator_new(
    allocator: Optional[GhosttyAllocator] = None,
) raises -> GhosttyRenderStateRowIterator:
    """Create an empty row iterator. Populate it with `GHOSTTY_RENDER_STATE_DATA_ROW_ITERATOR`.

    Args:
        allocator: The allocator, or None for the library's default.

    Returns:
        The new handle. The caller owns it and must free it with `ghostty_render_state_row_iterator_free`.

    Raises:
        Error: If it could not be created.
    """
    var handle: Optional[GhosttyRenderStateRowIterator] = None
    var code = ghostty()._fn_ghostty_render_state_row_iterator_new(allocator, Pointer(to=handle))
    _check(code, "ghostty_render_state_row_iterator_new")
    if not handle:
        raise Error("ghostty_render_state_row_iterator_new succeeded but returned NULL")
    return handle.value()


def ghostty_render_state_row_cells_new(
    allocator: Optional[GhosttyAllocator] = None,
) raises -> GhosttyRenderStateRowCells:
    """Create an empty row cells iterator. Populate it with `GHOSTTY_RENDER_STATE_ROW_DATA_CELLS`.

    Args:
        allocator: The allocator, or None for the library's default.

    Returns:
        The new handle. The caller owns it and must free it with `ghostty_render_state_row_cells_free`.

    Raises:
        Error: If it could not be created.
    """
    var handle: Optional[GhosttyRenderStateRowCells] = None
    var code = ghostty()._fn_ghostty_render_state_row_cells_new(allocator, Pointer(to=handle))
    _check(code, "ghostty_render_state_row_cells_new")
    if not handle:
        raise Error("ghostty_render_state_row_cells_new succeeded but returned NULL")
    return handle.value()


def ghostty_render_state_free(state: MutPointer[NoneType, _]):
    """Free a render state.

    Args:
        state: The render state to free.
    """
    ghostty()._fn_ghostty_render_state_free(state)


def ghostty_render_state_update(state: MutPointer[NoneType, _], terminal: ImmPointer[NoneType, _]) -> GhosttyResult:
    """Update a render state from a terminal: a begin and end update in one call.

    Args:
        state: The render state.
        terminal: The terminal to read.

    Returns:
        The result code.
    """
    return ghostty()._fn_ghostty_render_state_update(state, terminal)


def ghostty_render_state_begin_update(
    state: MutPointer[NoneType, _],
    terminal: ImmPointer[NoneType, _],
) -> GhosttyResult:
    """Begin an update: the only phase that reads the terminal.

    Args:
        state: The render state.
        terminal: The terminal to read.

    Returns:
        The result code.
    """
    return ghostty()._fn_ghostty_render_state_begin_update(state, terminal)


def ghostty_render_state_end_update(state: MutPointer[NoneType, _]) -> GhosttyResult:
    """Finish an update. Safe while the terminal is being modified.

    Args:
        state: The render state.

    Returns:
        The result code.
    """
    return ghostty()._fn_ghostty_render_state_end_update(state)


def ghostty_render_state_clean(state: MutPointer[NoneType, _]) -> GhosttyResult:
    """Mark all dirty state, global and per row, as consumed.

    Args:
        state: The render state.

    Returns:
        The result code.
    """
    return ghostty()._fn_ghostty_render_state_clean(state)


def ghostty_render_state_get(
    state: ImmPointer[NoneType, _],
    data: GhosttyRenderStateData,
    out_ptr: MutPointer[NoneType, _],
) -> GhosttyResult:
    """Read a piece of render state.

    Args:
        state: The render state.
        data: One of the `GHOSTTY_RENDER_STATE_DATA_*` constants.
        out_ptr: Where to write the value. Its type is listed on the data key.

    Returns:
        The result code. `GHOSTTY_NO_VALUE` if the value is unset.
    """
    return ghostty()._fn_ghostty_render_state_get(state, data, out_ptr)


def ghostty_render_state_set(
    state: MutPointer[NoneType, _],
    option: GhosttyRenderStateOption,
    value: Optional[ImmPointer[NoneType, _]],
) -> GhosttyResult:
    """Set a render state option.

    Args:
        state: The render state.
        option: One of the `GHOSTTY_RENDER_STATE_OPT_*` constants.
        value: Pointer to the value, or `None` to reset it where the option allows.

    Returns:
        The result code.
    """
    return ghostty()._fn_ghostty_render_state_set(state, option, value)


def ghostty_render_state_row_iterator_free(iterator: MutPointer[NoneType, _]):
    """Free a row iterator.

    Args:
        iterator: The iterator to free.
    """
    ghostty()._fn_ghostty_render_state_row_iterator_free(iterator)


def ghostty_render_state_row_iterator_next(iterator: MutPointer[NoneType, _]) -> c_bool:
    """Move a row iterator to the next row.

    Args:
        iterator: The iterator.

    Returns:
        1 if it moved to a row, 0 at the end.
    """
    return ghostty()._fn_ghostty_render_state_row_iterator_next(iterator)


def ghostty_render_state_row_iterator_next_dirty(
    iterator: MutPointer[NoneType, _],
    out_y: MutPointer[UInt16, _],
) -> c_bool:
    """Move a row iterator to the next row that needs a redraw.

    Args:
        iterator: The iterator.
        out_y: Receives the row's position in the iterator, written only when moving.

    Returns:
        1 if it moved to a row, 0 at the end.
    """
    return ghostty()._fn_ghostty_render_state_row_iterator_next_dirty(iterator, out_y)


def ghostty_render_state_row_get(
    iterator: ImmPointer[NoneType, _],
    data: GhosttyRenderStateRowData,
    out_ptr: MutPointer[NoneType, _],
) -> GhosttyResult:
    """Read data for the current row.

    Args:
        iterator: The iterator, positioned on a row.
        data: One of the `GHOSTTY_RENDER_STATE_ROW_DATA_*` constants.
        out_ptr: Where to write the value.

    Returns:
        The result code.
    """
    return ghostty()._fn_ghostty_render_state_row_get(iterator, data, out_ptr)


def ghostty_render_state_row_set(
    iterator: MutPointer[NoneType, _],
    option: GhosttyRenderStateRowOption,
    value: Optional[ImmPointer[NoneType, _]],
) -> GhosttyResult:
    """Set an option on the current row.

    Args:
        iterator: The iterator, positioned on a row.
        option: One of the `GHOSTTY_RENDER_STATE_ROW_OPT_*` constants.
        value: Pointer to the value.

    Returns:
        The result code.
    """
    return ghostty()._fn_ghostty_render_state_row_set(iterator, option, value)


def ghostty_render_state_row_cells_free(cells: MutPointer[NoneType, _]):
    """Free a row cells iterator.

    Args:
        cells: The cells iterator to free.
    """
    ghostty()._fn_ghostty_render_state_row_cells_free(cells)


def ghostty_render_state_row_cells_next(cells: MutPointer[NoneType, _]) -> c_bool:
    """Move a row cells iterator to the next cell.

    Args:
        cells: The cells iterator.

    Returns:
        1 if it moved to a cell, 0 at the end.
    """
    return ghostty()._fn_ghostty_render_state_row_cells_next(cells)


def ghostty_render_state_row_cells_select(cells: MutPointer[NoneType, _], x: UInt16) -> GhosttyResult:
    """Move a row cells iterator to a column.

    Args:
        cells: The cells iterator.
        x: The zero-based column.

    Returns:
        The result code. `GHOSTTY_INVALID_VALUE` if `x` is out of range.
    """
    return ghostty()._fn_ghostty_render_state_row_cells_select(cells, x)


def ghostty_render_state_row_cells_get(
    cells: ImmPointer[NoneType, _],
    data: GhosttyRenderStateRowCellsData,
    out_ptr: MutPointer[NoneType, _],
) -> GhosttyResult:
    """Read data for the current cell.

    Args:
        cells: The cells iterator, positioned on a cell.
        data: One of the `GHOSTTY_RENDER_STATE_ROW_CELLS_DATA_*` constants.
        out_ptr: Where to write the value.

    Returns:
        The result code. `GHOSTTY_NO_VALUE` if the value is unset.
    """
    return ghostty()._fn_ghostty_render_state_row_cells_get(cells, data, out_ptr)


def ghostty_render_state_image_iterator_new(
    allocator: Optional[GhosttyAllocator] = None,
) raises -> GhosttyRenderStateImageIterator:
    """Create an empty image iterator. Fill it with `GHOSTTY_RENDER_STATE_DATA_IMAGE_ITERATOR`.

    Args:
        allocator: The allocator, or None for the library's default.

    Returns:
        The new handle. The caller owns it and must free it with `ghostty_render_state_image_iterator_free`.

    Raises:
        Error: If it could not be created.
    """
    var handle: Optional[GhosttyRenderStateImageIterator] = None
    var code = ghostty()._fn_ghostty_render_state_image_iterator_new(allocator, Pointer(to=handle))
    _check(code, "ghostty_render_state_image_iterator_new")
    if not handle:
        raise Error("ghostty_render_state_image_iterator_new succeeded but returned NULL")
    return handle.value()


def ghostty_render_state_image_iterator_free(iterator: MutPointer[NoneType, _]):
    """Free an image iterator.

    Args:
        iterator: The iterator.
    """
    ghostty()._fn_ghostty_render_state_image_iterator_free(iterator)


def ghostty_render_state_image_iterator_next(iterator: MutPointer[NoneType, _]) -> c_bool:
    """Move an image iterator to the next placement.

    Args:
        iterator: The iterator.

    Returns:
        1 if it moved to a placement, 0 at the end.
    """
    return ghostty()._fn_ghostty_render_state_image_iterator_next(iterator)


def ghostty_render_state_image_get(
    iterator: ImmPointer[NoneType, _],
    data: GhosttyRenderStateImageData,
    out_ptr: MutPointer[NoneType, _],
) -> GhosttyResult:
    """Read a value from the image iterator's current placement.

    Args:
        iterator: The iterator, moved to a placement.
        data: One of the `GHOSTTY_RENDER_STATE_IMAGE_DATA_*` constants.
        out_ptr: Receives the value; its type depends on `data`.

    Returns:
        The result code: `GHOSTTY_NO_VALUE` for a key of another protocol.
    """
    return ghostty()._fn_ghostty_render_state_image_get(iterator, data, out_ptr)


def ghostty_render_state_image_get_multi(
    iterator: ImmPointer[NoneType, _],
    count: c_size_t,
    keys: ImmPointer[GhosttyRenderStateImageData, _],
    values: MutPointer[MutPointer[NoneType, _], _],
    out_written: Optional[MutPointer[c_size_t, _]],
) -> GhosttyResult:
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
    return ghostty()._fn_ghostty_render_state_image_get_multi(iterator, count, keys, values, out_written)


def ghostty_render_state_get_multi(
    state: ImmPointer[NoneType, _],
    count: c_size_t,
    keys: ImmPointer[GhosttyRenderStateData, _],
    values: MutPointer[MutPointer[NoneType, _], _],
    out_written: Optional[MutPointer[c_size_t, _]],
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
    return ghostty()._fn_ghostty_render_state_get_multi(state, count, keys, values, out_written)


def ghostty_render_state_row_get_multi(
    iterator: ImmPointer[NoneType, _],
    count: c_size_t,
    keys: ImmPointer[GhosttyRenderStateRowData, _],
    values: MutPointer[MutPointer[NoneType, _], _],
    out_written: Optional[MutPointer[c_size_t, _]],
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
    return ghostty()._fn_ghostty_render_state_row_get_multi(iterator, count, keys, values, out_written)


def ghostty_render_state_row_cells_get_multi(
    cells: ImmPointer[NoneType, _],
    count: c_size_t,
    keys: ImmPointer[GhosttyRenderStateRowCellsData, _],
    values: MutPointer[MutPointer[NoneType, _], _],
    out_written: Optional[MutPointer[c_size_t, _]],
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
    return ghostty()._fn_ghostty_render_state_row_cells_get_multi(cells, count, keys, values, out_written)
