"""Render state: a snapshot of a terminal's rows, cells, cursor and colors for drawing a frame."""

from libghostty_mojo._ptr import _Out
from libghostty_mojo.c.api import ghostty_ffi
from libghostty_mojo.c.bindings import _check
from libghostty_mojo.c.render import (
    GHOSTTY_RENDER_STATE_DATA_COLOR_BACKGROUND,
    GHOSTTY_RENDER_STATE_DATA_COLOR_CURSOR,
    GHOSTTY_RENDER_STATE_DATA_COLOR_FOREGROUND,
    GHOSTTY_RENDER_STATE_DATA_COLOR_PALETTE,
    GHOSTTY_RENDER_STATE_DATA_COLS,
    GHOSTTY_RENDER_STATE_DATA_CURSOR,
    GHOSTTY_RENDER_STATE_DATA_DIRTY,
    GHOSTTY_RENDER_STATE_DATA_OVERSCAN,
    GHOSTTY_RENDER_STATE_DATA_OVERSCAN_REQUEST,
    GHOSTTY_RENDER_STATE_DATA_ROW_ITERATOR,
    GHOSTTY_RENDER_STATE_DATA_ROWS,
    GHOSTTY_RENDER_STATE_OPT_DIRTY,
    GHOSTTY_RENDER_STATE_OPT_OVERSCAN,
    GHOSTTY_RENDER_STATE_ROW_CELLS_DATA_BG_COLOR,
    GHOSTTY_RENDER_STATE_ROW_CELLS_DATA_FG_COLOR,
    GHOSTTY_RENDER_STATE_ROW_CELLS_DATA_GRAPHEMES_LEN,
    GHOSTTY_RENDER_STATE_ROW_CELLS_DATA_GRAPHEMES_UTF8,
    GHOSTTY_RENDER_STATE_ROW_CELLS_DATA_HAS_STYLING,
    GHOSTTY_RENDER_STATE_ROW_CELLS_DATA_RAW,
    GHOSTTY_RENDER_STATE_ROW_CELLS_DATA_SELECTED,
    GHOSTTY_RENDER_STATE_ROW_CELLS_DATA_STYLE,
    GHOSTTY_RENDER_STATE_ROW_DATA_CELLS,
    GHOSTTY_RENDER_STATE_ROW_DATA_DIRTY,
    GHOSTTY_RENDER_STATE_ROW_DATA_ID,
    GHOSTTY_RENDER_STATE_ROW_DATA_RAW,
    GHOSTTY_RENDER_STATE_ROW_DATA_SELECTION,
    GHOSTTY_RENDER_STATE_ROW_DATA_VIEWPORT_Y,
    GHOSTTY_RENDER_STATE_ROW_OPT_DIRTY,
    GhosttyBuffer,
    GhosttyRenderState,
    GhosttyRenderStateCursor,
    GhosttyRenderStateData,
    GhosttyRenderStateDirty,
    GhosttyRenderStateOverscan,
    GhosttyRenderStateRowCells,
    GhosttyRenderStateRowCellsData,
    GhosttyRenderStateRowData,
    GhosttyRenderStateRowId,
    GhosttyRenderStateRowIterator,
    GhosttyRenderStateRowSelection,
)
from libghostty_mojo.c.screen import GHOSTTY_CELL_WIDE_SPACER_TAIL, GhosttyCell, GhosttyRow, GhosttyStyle
from libghostty_mojo.c.types import (
    GHOSTTY_NO_VALUE,
    GHOSTTY_OUT_OF_SPACE,
    GhosttyColorRgb,
    GhosttyResult,
    ImmutExternalPointer,
    MutExternalPointer,
)
from libghostty_mojo.screen import Cell, Row
from libghostty_mojo.terminal import Terminal


def _handle_ptr[T: AnyType](mut value: T) -> MutExternalPointer[NoneType]:
    """Point C at an existing handle that it reads and fills in.

    Only for the row iterator and row cells handles, which C reads through
    the pointer: keep the local alive past the call with `_ = value`. Values
    that C writes go through an `_Out` slot instead.

    Parameters:
        T: The handle's type.

    Args:
        value: The handle.

    Returns:
        An untyped pointer to `value`.
    """
    return Pointer(to=value).unsafe_bitcast[NoneType]().unsafe_origin_cast[MutUntrackedOrigin]()


def _in[T: AnyType](ref value: T) -> Optional[ImmutExternalPointer[NoneType]]:
    """Point C at a value for it to read.

    Parameters:
        T: The value's type.

    Args:
        value: The value. Keep it alive past the call with `_ = value`.

    Returns:
        An untyped read-only pointer to `value`.
    """
    return Pointer(to=value).unsafe_bitcast[NoneType]().as_imm().unsafe_origin_cast[ImmUntrackedOrigin]()


def _rgb(rgb: SIMD[DType.uint8, 4]) -> GhosttyColorRgb:
    """Convert the 4-byte scratch value a C `GhosttyColorRgb` was written into.

    `GhosttyColorRgb` is three bytes with byte alignment; a 4-lane byte vector
    has the same leading layout and is register-passable.

    Args:
        rgb: The scratch value.

    Returns:
        The color.
    """
    return GhosttyColorRgb(rgb[0], rgb[1], rgb[2])


struct RenderState(Movable):
    """A copy of everything needed to draw one frame of a terminal.

    Call `update` with a terminal, then read the rows, cells, cursor and
    colors. Reading needs no access to the terminal, so it can keep working
    meanwhile. Use the dirty state to redraw only what changed, and `clean`
    after a frame is drawn.

    ```mojo
    from libghostty_mojo import RenderState, Terminal

    def main() raises:
        var term = Terminal(cols=80, rows=24)
        term.write("hello")
        var state = RenderState()
        state.update(term)
        var rows = state.row_iterator()
        while rows.next():
            print(rows.text())
    ```
    """

    var _ptr: GhosttyRenderState
    """The underlying render state handle."""

    def __init__(out self) raises:
        """Create an empty render state.

        Raises:
            Error: If it could not be created.
        """
        self._ptr = ghostty_ffi()[].render_state_new()

    def __deinit__(deinit self):
        """Free the render state."""
        ghostty_ffi()[].render_state_free(self._ptr)

    # --- Updating ---

    def update(mut self, terminal: Terminal) raises:
        """Capture the terminal's current state. Row and cell data read before this is no longer valid.

        Args:
            terminal: The terminal to read.

        Raises:
            Error: If the update failed.
        """
        _check(ghostty_ffi()[].render_state_update(self._ptr, terminal._ptr), "ghostty_render_state_update")

    def begin_update(mut self, terminal: Terminal) raises:
        """Start a two-phase update: the only part that reads the terminal.

        Hold a lock shared with the terminal's writer only for this call, then
        call `end_update` after releasing it. The state is incomplete until then.

        Args:
            terminal: The terminal to read.

        Raises:
            Error: If the update failed.
        """
        _check(
            ghostty_ffi()[].render_state_begin_update(self._ptr, terminal._ptr), "ghostty_render_state_begin_update"
        )

    def end_update(mut self) raises:
        """Finish a two-phase update. It does not touch the terminal.

        Raises:
            Error: If the update failed.
        """
        _check(ghostty_ffi()[].render_state_end_update(self._ptr), "ghostty_render_state_end_update")

    def clean(mut self) raises:
        """Mark the frame as drawn: clear the global and every row's dirty flag.

        Raises:
            Error: If the call failed.
        """
        _check(ghostty_ffi()[].render_state_clean(self._ptr), "ghostty_render_state_clean")

    # --- Reading ---

    def _get(self, data: GhosttyRenderStateData, out_ptr: MutExternalPointer[NoneType]) raises -> Bool:
        """Read a data key into memory the caller owns.

        Args:
            data: One of the `GHOSTTY_RENDER_STATE_DATA_*` constants.
            out_ptr: Where to write the value.

        Returns:
            False if the key has no value.

        Raises:
            Error: If the read failed.
        """
        var code = ghostty_ffi()[].render_state_get(self._ptr, data, out_ptr)
        if code == GHOSTTY_NO_VALUE:
            return False
        _check(code, "ghostty_render_state_get")
        return True

    def dirty(self) raises -> GhosttyRenderStateDirty:
        """Get how much changed in the last update.

        Returns:
            One of the `GHOSTTY_RENDER_STATE_DIRTY_*` constants: `FALSE` means
            the frame can be skipped, `PARTIAL` that only dirty rows need a
            redraw, `FULL` that everything does.

        Raises:
            Error: If the value could not be read.
        """
        var value = _Out(GhosttyRenderStateDirty(0))
        _ = self._get(GHOSTTY_RENDER_STATE_DATA_DIRTY, value.any())
        return value.value()

    def set_dirty(mut self, value: GhosttyRenderStateDirty) raises:
        """Set the global dirty state, for consumers that draw part of a frame.

        Args:
            value: One of the `GHOSTTY_RENDER_STATE_DIRTY_*` constants.

        Raises:
            Error: If the value is unknown.
        """
        var slot = value
        var code = ghostty_ffi()[].render_state_set(self._ptr, GHOSTTY_RENDER_STATE_OPT_DIRTY, _in(slot))
        _ = slot
        _check(code, "ghostty_render_state_set")

    def cols(self) raises -> Int:
        """Get the viewport width in cells.

        Returns:
            The number of columns.

        Raises:
            Error: If the value could not be read.
        """
        var value = _Out(UInt16(0))
        _ = self._get(GHOSTTY_RENDER_STATE_DATA_COLS, value.any())
        return Int(value.value())

    def rows(self) raises -> Int:
        """Get the viewport height in cells, not counting overscan rows.

        Returns:
            The number of rows.

        Raises:
            Error: If the value could not be read.
        """
        var value = _Out(UInt16(0))
        _ = self._get(GHOSTTY_RENDER_STATE_DATA_ROWS, value.any())
        return Int(value.value())

    def cursor(self) raises -> GhosttyRenderStateCursor:
        """Get all cursor state: position in the viewport, visibility, blinking and style.

        Returns:
            The cursor. Its viewport fields are valid only if `viewport_has_value` is 1.

        Raises:
            Error: If the value could not be read.
        """
        var value = _Out(GhosttyRenderStateCursor.sized())
        _ = self._get(GHOSTTY_RENDER_STATE_DATA_CURSOR, value.any())
        return value.value()

    def background_color(self) raises -> GhosttyColorRgb:
        """Get the default background color.

        Returns:
            The color.

        Raises:
            Error: If the value could not be read.
        """
        var rgb = _Out(SIMD[DType.uint8, 4](0))
        _ = self._get(GHOSTTY_RENDER_STATE_DATA_COLOR_BACKGROUND, rgb.any())
        return _rgb(rgb.value())

    def foreground_color(self) raises -> GhosttyColorRgb:
        """Get the default foreground color.

        Returns:
            The color.

        Raises:
            Error: If the value could not be read.
        """
        var rgb = _Out(SIMD[DType.uint8, 4](0))
        _ = self._get(GHOSTTY_RENDER_STATE_DATA_COLOR_FOREGROUND, rgb.any())
        return _rgb(rgb.value())

    def cursor_color(self) raises -> Optional[GhosttyColorRgb]:
        """Get the cursor color, if the terminal set one explicitly.

        Returns:
            The color, or `None` to draw the cursor in the default way.

        Raises:
            Error: If the value could not be read.
        """
        var rgb = _Out(SIMD[DType.uint8, 4](0))
        if not self._get(GHOSTTY_RENDER_STATE_DATA_COLOR_CURSOR, rgb.any()):
            return None
        return _rgb(rgb.value())

    def palette(self) raises -> List[GhosttyColorRgb]:
        """Get the active 256-color palette.

        Returns:
            256 colors, indexed by palette number.

        Raises:
            Error: If the value could not be read.
        """
        var raw = List[UInt8](length=256 * 3, fill=0)
        _ = self._get(
            GHOSTTY_RENDER_STATE_DATA_COLOR_PALETTE,
            raw.unsafe_ptr().unsafe_bitcast[NoneType]().unsafe_origin_cast[MutUntrackedOrigin](),
        )
        var colors = List[GhosttyColorRgb](capacity=256)
        for i in range(256):
            colors.append(GhosttyColorRgb(raw[3 * i], raw[3 * i + 1], raw[3 * i + 2]))
        return colors^

    def overscan(self) raises -> GhosttyRenderStateOverscan:
        """Get how many overscan rows the last update captured above and below the viewport.

        Returns:
            The captured rows, never more than requested.

        Raises:
            Error: If the value could not be read.
        """
        var value = _Out(GhosttyRenderStateOverscan(0, 0))
        _ = self._get(GHOSTTY_RENDER_STATE_DATA_OVERSCAN, value.any())
        return value.value()

    def overscan_request(self) raises -> GhosttyRenderStateOverscan:
        """Get the overscan request the next update will use.

        Returns:
            The request. Both sides are zero by default.

        Raises:
            Error: If the value could not be read.
        """
        var value = _Out(GhosttyRenderStateOverscan(0, 0))
        _ = self._get(GHOSTTY_RENDER_STATE_DATA_OVERSCAN_REQUEST, value.any())
        return value.value()

    def set_overscan(mut self, above: Int, below: Int) raises:
        """Request extra rows above and below the viewport, for smooth scrolling.

        The request takes effect on the next update and stays until changed.

        Args:
            above: Rows above the viewport, 0-65535.
            below: Rows below the viewport, 0-65535.

        Raises:
            Error: If a count is out of range or was rejected.
        """
        if above < 0 or above > 65535 or below < 0 or below > 65535:
            raise Error("overscan rows must be between 0 and 65535")
        var slot = GhosttyRenderStateOverscan(UInt16(above), UInt16(below))
        var code = ghostty_ffi()[].render_state_set(self._ptr, GHOSTTY_RENDER_STATE_OPT_OVERSCAN, _in(slot))
        _ = slot
        _check(code, "ghostty_render_state_set")

    def row_iterator[origin: Origin, //](ref[origin] self) raises -> RowIterator[origin]:
        """Iterate over the rows the last update captured, top to bottom.

        Parameters:
            origin: The origin of this render state, inferred at the call site.

        Returns:
            An iterator positioned before the first row. Call `next` to move onto it.
            It borrows this render state, so the state cannot be updated while
            the iterator is in use.

        Raises:
            Error: If the iterator could not be created.
        """
        return RowIterator[origin](Pointer(to=self))


struct RowIterator[origin: Origin](Movable):
    """A cursor over a render state's rows. Create one with `RenderState.row_iterator()`.

    It starts before the first row: call `next` (or `next_dirty`) and read the
    row while it returns True.

    Parameters:
        origin: The origin of the `RenderState` being read.
    """

    var _state: Pointer[RenderState, Self.origin]
    """Keeps the render state alive and unchanged while rows are read."""
    var _ptr: GhosttyRenderStateRowIterator
    """The underlying iterator handle."""

    def __init__(out self, state: Pointer[RenderState, Self.origin]) raises:
        """Create an iterator over a render state's rows.

        Args:
            state: The render state.

        Raises:
            Error: If the iterator could not be created.
        """
        self._state = state
        self._ptr = ghostty_ffi()[].render_state_row_iterator_new()
        # C reads the handle through this pointer and fills in the iterator.
        # `_ = handle` keeps the store alive: Mojo cannot see C's read.
        var handle = self._ptr
        _ = state[]._get(GHOSTTY_RENDER_STATE_DATA_ROW_ITERATOR, _handle_ptr(handle))
        _ = handle

    def __deinit__(deinit self):
        """Free the iterator."""
        ghostty_ffi()[].render_state_row_iterator_free(self._ptr)

    def next(mut self) -> Bool:
        """Move to the next row.

        Returns:
            True if there is a row to read, False at the end.
        """
        return ghostty_ffi()[].render_state_row_iterator_next(self._ptr) != 0

    def next_dirty(mut self) -> Optional[Int]:
        """Move to the next row that needs a redraw.

        With `DIRTY_FULL` every remaining row is returned; with `DIRTY_FALSE`
        none are. This does not clear any dirty flag.

        Returns:
            The row's position in the iterator, or `None` at the end. Without
            overscan this is the viewport y; with it, use `viewport_y`.
        """
        var y = _Out(UInt16(0))
        var moved = ghostty_ffi()[].render_state_row_iterator_next_dirty(
            self._ptr, y.ptr()
        )
        if moved == 0:
            return None
        return Int(y.value())

    def _get(self, data: GhosttyRenderStateRowData, out_ptr: MutExternalPointer[NoneType]) raises -> Bool:
        """Read a row data key into memory the caller owns.

        Args:
            data: One of the `GHOSTTY_RENDER_STATE_ROW_DATA_*` constants.
            out_ptr: Where to write the value.

        Returns:
            False if the key has no value.

        Raises:
            Error: If the read failed, for example before the first `next`.
        """
        var code = ghostty_ffi()[].render_state_row_get(self._ptr, data, out_ptr)
        if code == GHOSTTY_NO_VALUE:
            return False
        _check(code, "ghostty_render_state_row_get")
        return True

    def dirty(self) raises -> Bool:
        """Check whether the current row changed in the last update.

        Returns:
            True if the row needs a redraw.

        Raises:
            Error: If the value could not be read.
        """
        var value = _Out(UInt8(0))
        _ = self._get(GHOSTTY_RENDER_STATE_ROW_DATA_DIRTY, value.any())
        return value.value() != 0

    def set_dirty(mut self, value: Bool) raises:
        """Set the current row's dirty flag, for consumers that draw part of a frame.

        Args:
            value: False once the row is drawn.

        Raises:
            Error: If the library rejected the call.
        """
        var slot = UInt8(1) if value else UInt8(0)
        var code = ghostty_ffi()[].render_state_row_set(self._ptr, GHOSTTY_RENDER_STATE_ROW_OPT_DIRTY, _in(slot))
        _ = slot
        _check(code, "ghostty_render_state_row_set")

    def viewport_y(self) raises -> Int:
        """Get the row's position relative to the top of the viewport.

        Returns:
            0 to rows - 1 for viewport rows; negative for overscan rows above,
            rows or more for overscan rows below.

        Raises:
            Error: If the value could not be read.
        """
        var value = _Out(Int32(0))
        _ = self._get(GHOSTTY_RENDER_STATE_ROW_DATA_VIEWPORT_Y, value.any())
        return Int(value.value())

    def id(self) raises -> GhosttyRenderStateRowId:
        """Get the row's identity across updates, for caching per-row work.

        Returns:
            An opaque id. Only equality is meaningful.

        Raises:
            Error: If the value could not be read.
        """
        var value = _Out(GhosttyRenderStateRowId(0, 0))
        _ = self._get(GHOSTTY_RENDER_STATE_ROW_DATA_ID, value.any())
        return value.value()

    def selection(self) raises -> Optional[Tuple[Int, Int]]:
        """Get the selected column range in this row.

        Returns:
            The first and last selected column (inclusive), or `None` if
            nothing in the row is selected.

        Raises:
            Error: If the value could not be read.
        """
        var value = _Out(GhosttyRenderStateRowSelection.sized())
        if not self._get(GHOSTTY_RENDER_STATE_ROW_DATA_SELECTION, value.any()):
            return None
        return (Int(value.value().start_x), Int(value.value().end_x))

    def cells(self) raises -> RowCells[Self.origin]:
        """Get a cursor over the current row's cells.

        Returns:
            A cursor positioned before the first cell. It stays valid after
            this iterator moves on, until the render state is updated.

        Raises:
            Error: If the cells could not be read.
        """
        var cells = RowCells[Self.origin](self._state)
        # As in `__init__`: C reads the handle, so keep the store alive.
        var handle = cells._ptr
        _ = self._get(GHOSTTY_RENDER_STATE_ROW_DATA_CELLS, _handle_ptr(handle))
        _ = handle
        return cells^

    def row(self) raises -> Row:
        """Copy out the current row's flags, such as whether it soft-wraps.

        Returns:
            The row.

        Raises:
            Error: If the value could not be read.
        """
        var value = _Out(GhosttyRow(0))
        _ = self._get(GHOSTTY_RENDER_STATE_ROW_DATA_RAW, value.any())
        return Row(value.value())

    def text(self) raises -> String:
        """Get the current row's text as drawn: one entry per column.

        Cells with no text become spaces. The spacer cell after a wide
        character is skipped, since the wide character covers both columns.
        Use a `Formatter` for text that matches what a user would copy.

        Returns:
            The row's text, with trailing spaces kept.

        Raises:
            Error: If the cells could not be read.
        """
        var result = String()
        var cells = self.cells()
        while cells.next():
            if cells.cell().wide() == GHOSTTY_CELL_WIDE_SPACER_TAIL:
                continue
            var text = cells.text()
            if text.byte_length() == 0:
                result += " "
            else:
                result += text
        return result^


struct RowCells[origin: Origin](Movable):
    """A cursor over one row's cells. Create one with `RowIterator.cells()`.

    It starts before the first cell: call `next` (or `select`) and read the
    cell while it returns True.

    Parameters:
        origin: The origin of the `RenderState` being read.
    """

    var _state: Pointer[RenderState, Self.origin]
    """Keeps the render state alive and unchanged while cells are read."""
    var _ptr: GhosttyRenderStateRowCells
    """The underlying cells handle."""

    def __init__(out self, state: Pointer[RenderState, Self.origin]) raises:
        """Create an empty cells cursor. `RowIterator.cells()` fills it.

        Args:
            state: The render state.

        Raises:
            Error: If the cursor could not be created.
        """
        self._state = state
        self._ptr = ghostty_ffi()[].render_state_row_cells_new()

    def __deinit__(deinit self):
        """Free the cells cursor."""
        ghostty_ffi()[].render_state_row_cells_free(self._ptr)

    def next(mut self) -> Bool:
        """Move to the next cell.

        Returns:
            True if there is a cell to read, False at the end of the row.
        """
        return ghostty_ffi()[].render_state_row_cells_next(self._ptr) != 0

    def select(mut self, x: Int) raises:
        """Move to a column.

        Args:
            x: The zero-based column.

        Raises:
            Error: If `x` is out of range.
        """
        if x < 0 or x > 65535:
            raise Error(t"column {x} is out of range")
        _check(ghostty_ffi()[].render_state_row_cells_select(self._ptr, UInt16(x)), "ghostty_render_state_row_cells_select")

    def _get(self, data: GhosttyRenderStateRowCellsData, out_ptr: MutExternalPointer[NoneType]) raises -> GhosttyResult:
        """Read a cell data key into memory the caller owns.

        Args:
            data: One of the `GHOSTTY_RENDER_STATE_ROW_CELLS_DATA_*` constants.
            out_ptr: Where to write the value.

        Returns:
            The result code, which is success, `GHOSTTY_NO_VALUE` or `GHOSTTY_OUT_OF_SPACE`.

        Raises:
            Error: On any other result.
        """
        var code = ghostty_ffi()[].render_state_row_cells_get(self._ptr, data, out_ptr)
        if code == GHOSTTY_NO_VALUE or code == GHOSTTY_OUT_OF_SPACE:
            return code
        _check(code, "ghostty_render_state_row_cells_get")
        return code

    def grapheme_len(self) raises -> Int:
        """Get the number of codepoints in the cell, including the base codepoint.

        Returns:
            The count, 0 if the cell has no text.

        Raises:
            Error: If the value could not be read.
        """
        var value = _Out(UInt32(0))
        _ = self._get(GHOSTTY_RENDER_STATE_ROW_CELLS_DATA_GRAPHEMES_LEN, value.any())
        return Int(value.value())

    def text(self) raises -> String:
        """Get the cell's full grapheme cluster as text.

        Returns:
            The text, empty if the cell has none.

        Raises:
            Error: If the value could not be read.
        """
        var bytes = List[UInt8](length=16, fill=0)
        while True:
            var buffer = _Out(
                GhosttyBuffer(bytes.unsafe_ptr().unsafe_origin_cast[MutUntrackedOrigin](), UInt(len(bytes)), 0)
            )
            var code = self._get(GHOSTTY_RENDER_STATE_ROW_CELLS_DATA_GRAPHEMES_UTF8, buffer.any())
            var count = Int(buffer.value().len)
            if code == GHOSTTY_OUT_OF_SPACE and count > len(bytes):
                bytes = List[UInt8](length=count, fill=0)
                continue
            return String(unsafe_from_utf8=Span(bytes)[0:count])

    def foreground_color(self) raises -> Optional[GhosttyColorRgb]:
        """Get the cell's resolved foreground color. Bold brightening is not applied.

        Returns:
            The color, or `None` to use the default foreground.

        Raises:
            Error: If the value could not be read.
        """
        var rgb = _Out(SIMD[DType.uint8, 4](0))
        if self._get(GHOSTTY_RENDER_STATE_ROW_CELLS_DATA_FG_COLOR, rgb.any()) == GHOSTTY_NO_VALUE:
            return None
        return _rgb(rgb.value())

    def background_color(self) raises -> Optional[GhosttyColorRgb]:
        """Get the cell's resolved background color.

        Returns:
            The color, or `None` to use the default background.

        Raises:
            Error: If the value could not be read.
        """
        var rgb = _Out(SIMD[DType.uint8, 4](0))
        if self._get(GHOSTTY_RENDER_STATE_ROW_CELLS_DATA_BG_COLOR, rgb.any()) == GHOSTTY_NO_VALUE:
            return None
        return _rgb(rgb.value())

    def selected(self) raises -> Bool:
        """Check whether the cell is inside the current selection.

        Returns:
            True if selected.

        Raises:
            Error: If the value could not be read.
        """
        var value = _Out(UInt8(0))
        _ = self._get(GHOSTTY_RENDER_STATE_ROW_CELLS_DATA_SELECTED, value.any())
        return value.value() != 0

    def cell(self) raises -> Cell:
        """Copy out the current cell, for its codepoint, width and other details.

        Returns:
            The cell.

        Raises:
            Error: If the value could not be read.
        """
        var value = _Out(GhosttyCell(0))
        _ = self._get(GHOSTTY_RENDER_STATE_ROW_CELLS_DATA_RAW, value.any())
        return Cell(value.value())

    def style(self) raises -> GhosttyStyle:
        """Get the current cell's full style: colors as set (not resolved), attributes and underline.

        Returns:
            The style.

        Raises:
            Error: If the value could not be read.
        """
        var value = _Out(GhosttyStyle.default())
        _ = self._get(GHOSTTY_RENDER_STATE_ROW_CELLS_DATA_STYLE, value.any())
        return value.value()

    def has_styling(self) raises -> Bool:
        """Check whether the cell has any explicit styling, such as bold or a color.

        Returns:
            True if the cell is styled.

        Raises:
            Error: If the value could not be read.
        """
        var value = _Out(UInt8(0))
        _ = self._get(GHOSTTY_RENDER_STATE_ROW_CELLS_DATA_HAS_STYLING, value.any())
        return value.value() != 0
