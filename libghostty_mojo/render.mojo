"""Render state: a snapshot of a terminal's rows, cells, cursor, colors and images for drawing a frame."""

from std.ffi import c_size_t

from libghostty_mojo.allocator import CustomAllocator, _handle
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
    GHOSTTY_RENDER_STATE_DATA_IMAGE_ITERATOR,
    GHOSTTY_RENDER_STATE_DATA_IMAGE_PLACEMENTS_GENERATION,
    GHOSTTY_RENDER_STATE_DATA_OVERSCAN,
    GHOSTTY_RENDER_STATE_DATA_OVERSCAN_REQUEST,
    GHOSTTY_RENDER_STATE_DATA_ROW_ITERATOR,
    GHOSTTY_RENDER_STATE_DATA_ROWS,
    GHOSTTY_RENDER_STATE_IMAGE_DATA_CELL_OFFSET_X,
    GHOSTTY_RENDER_STATE_IMAGE_DATA_CELL_OFFSET_Y,
    GHOSTTY_RENDER_STATE_IMAGE_DATA_GRID_COLS,
    GHOSTTY_RENDER_STATE_IMAGE_DATA_GRID_ROWS,
    GHOSTTY_RENDER_STATE_IMAGE_DATA_IMAGE_GENERATION,
    GHOSTTY_RENDER_STATE_IMAGE_DATA_IMAGE_ID,
    GHOSTTY_RENDER_STATE_IMAGE_DATA_KITTY_KIND,
    GHOSTTY_RENDER_STATE_IMAGE_DATA_KITTY_PLACEMENT_ID,
    GHOSTTY_RENDER_STATE_IMAGE_DATA_LAYER,
    GHOSTTY_RENDER_STATE_IMAGE_DATA_PIXEL_HEIGHT,
    GHOSTTY_RENDER_STATE_IMAGE_DATA_PIXEL_WIDTH,
    GHOSTTY_RENDER_STATE_IMAGE_DATA_PROTOCOL,
    GHOSTTY_RENDER_STATE_IMAGE_DATA_SOURCE_HEIGHT,
    GHOSTTY_RENDER_STATE_IMAGE_DATA_SOURCE_WIDTH,
    GHOSTTY_RENDER_STATE_IMAGE_DATA_SOURCE_X,
    GHOSTTY_RENDER_STATE_IMAGE_DATA_SOURCE_Y,
    GHOSTTY_RENDER_STATE_IMAGE_DATA_VIEWPORT_COL,
    GHOSTTY_RENDER_STATE_IMAGE_DATA_VIEWPORT_ROW,
    GHOSTTY_RENDER_STATE_IMAGE_DATA_Z,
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
    GHOSTTY_RENDER_STATE_ROW_DATA_CELLS_RAW,
    GHOSTTY_RENDER_STATE_ROW_DATA_DIRTY,
    GHOSTTY_RENDER_STATE_ROW_DATA_ID,
    GHOSTTY_RENDER_STATE_ROW_DATA_RAW,
    GHOSTTY_RENDER_STATE_ROW_DATA_SELECTION,
    GHOSTTY_RENDER_STATE_ROW_DATA_VIEWPORT_Y,
    GHOSTTY_RENDER_STATE_ROW_OPT_DIRTY,
    GhosttyBuffer,
    GhosttyImageLayer,
    GhosttyImageProtocol,
    GhosttyRenderState,
    GhosttyRenderStateCursor,
    GhosttyRenderStateData,
    GhosttyRenderStateDirty,
    GhosttyRenderStateImageData,
    GhosttyRenderStateImageIterator,
    GhosttyRenderStateKittyPlacementKind,
    GhosttyRenderStateOverscan,
    GhosttyRenderStateRowCells,
    GhosttyRenderStateRowCellsData,
    GhosttyRenderStateRowData,
    GhosttyRenderStateRowId,
    GhosttyRenderStateRowIterator,
    GhosttyRenderStateRowSelection,
)
from libghostty_mojo.c.screen import GHOSTTY_CELL_WIDE_SPACER_TAIL, GhosttyCell, GhosttyCellsView, GhosttyRow, GhosttyStyle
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


def _check_batch(code: GhosttyResult, written: Int, required: Int, operation: StaticString) raises -> Int:
    """Check a batch read whose keys from `required` on may have no value.

    Args:
        code: The result of the `*_get_multi` call.
        written: How many values it wrote.
        required: How many leading keys must succeed.
        operation: The call's name, for errors.

    Returns:
        How many values were written.

    Raises:
        Error: If a required key failed, or the call failed in another way.
    """
    if code == GHOSTTY_NO_VALUE and written >= required:
        return written
    _check(code, operation)
    return written


def _key_ptr[T: AnyType](keys: List[T]) -> ImmutExternalPointer[T]:
    """Point C at a key array for it to read.

    Parameters:
        T: The key type.

    Args:
        keys: The keys. Keep them alive past the call with `_ = keys^`.

    Returns:
        A read-only pointer to the first key.
    """
    return keys.unsafe_ptr().as_imm().unsafe_origin_cast[ImmUntrackedOrigin]()


def _value_ptrs(mut values: List[MutExternalPointer[NoneType]]) -> MutExternalPointer[MutExternalPointer[NoneType]]:
    """Point C at an array of output pointers.

    Args:
        values: The pointers. Keep them alive past the call with `_ = values^`.

    Returns:
        A pointer to the first one.
    """
    return values.unsafe_ptr().unsafe_origin_cast[MutUntrackedOrigin]()


@fieldwise_init
struct RenderFrame(ImplicitlyCopyable):
    """What a renderer reads once per frame, from `RenderState.read`."""

    var cols: Int
    """Viewport width in cells."""
    var rows: Int
    """Viewport height in cells."""
    var dirty: GhosttyRenderStateDirty
    """How much changed: one of the `GHOSTTY_RENDER_STATE_DIRTY_*` constants."""
    var cursor: GhosttyRenderStateCursor
    """The cursor: viewport position, visibility, blinking and style."""
    var background: GhosttyColorRgb
    """The default background color."""
    var foreground: GhosttyColorRgb
    """The default foreground color."""
    var cursor_color: Optional[GhosttyColorRgb]
    """The cursor color the terminal set, or None to draw the cursor the default way."""


@fieldwise_init
struct RenderRow(ImplicitlyCopyable):
    """What a renderer reads once per row, from `RowIterator.read`."""

    var dirty: Bool
    """Whether the row changed in the last update."""
    var viewport_y: Int
    """Position relative to the top of the viewport; negative or past the end for overscan rows."""
    var id: GhosttyRenderStateRowId
    """Identity across updates, for caching per-row work."""
    var row: Row
    """The row's flags, such as whether it soft-wraps."""
    var selection: Optional[Tuple[Int, Int]]
    """The first and last selected column (inclusive), or None."""


@fieldwise_init
struct RenderCell(ImplicitlyCopyable):
    """What a renderer reads once per cell, from `RowCells.read`. Use `RowCells.text` for the text itself."""

    var cell: Cell
    """The cell: codepoint, width and other details."""
    var style: GhosttyStyle
    """The full style: colors as set (not resolved), attributes and underline."""
    var grapheme_len: Int
    """Codepoints in the cell, including the base codepoint; 0 if it has no text."""
    var selected: Bool
    """Whether the cell is inside the current selection."""
    var has_styling: Bool
    """Whether the cell has any explicit styling."""
    var foreground: Optional[GhosttyColorRgb]
    """The resolved foreground color, or None for the default. Bold brightening is not applied."""
    var background: Optional[GhosttyColorRgb]
    """The resolved background color, or None for the default."""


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
    var _allocator: Optional[CustomAllocator]
    """The allocator this object and what it creates use, or None for the library's default. Holding it keeps it alive."""

    def __init__(out self, *, var allocator: Optional[CustomAllocator] = None) raises:
        """Create an empty render state.

        Args:
            allocator: The allocator for this object and what it creates, or None for the library's default.

        Raises:
            Error: If it could not be created.
        """
        self._ptr = ghostty_ffi()[].render_state_new(_handle(allocator))
        self._allocator = allocator^

    def __deinit__(deinit self):
        """Free the render state."""
        ghostty_ffi()[].render_state_free(self._ptr)
        # Last: freeing above may call into the allocator, and Mojo would
        # otherwise destroy this unused field before the body runs.
        _ = self._allocator^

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

    def read(self) raises -> RenderFrame:
        """Read the size, dirty state, cursor and colors in one library call.

        Returns:
            The frame's values.

        Raises:
            Error: If the values could not be read.
        """
        var keys: List[GhosttyRenderStateData] = [
            GHOSTTY_RENDER_STATE_DATA_COLS,
            GHOSTTY_RENDER_STATE_DATA_ROWS,
            GHOSTTY_RENDER_STATE_DATA_DIRTY,
            GHOSTTY_RENDER_STATE_DATA_CURSOR,
            GHOSTTY_RENDER_STATE_DATA_COLOR_BACKGROUND,
            GHOSTTY_RENDER_STATE_DATA_COLOR_FOREGROUND,
            GHOSTTY_RENDER_STATE_DATA_COLOR_CURSOR,  # Last: it may have no value.
        ]
        var cols = _Out(UInt16(0))
        var rows = _Out(UInt16(0))
        var dirty = _Out(GhosttyRenderStateDirty(0))
        var cursor = _Out(GhosttyRenderStateCursor.sized())
        var background = _Out(SIMD[DType.uint8, 4](0))
        var foreground = _Out(SIMD[DType.uint8, 4](0))
        var cursor_color = _Out(SIMD[DType.uint8, 4](0))
        var values: List[MutExternalPointer[NoneType]] = [
            cols.any(),
            rows.any(),
            dirty.any(),
            cursor.any(),
            background.any(),
            foreground.any(),
            cursor_color.any(),
        ]
        var written = _Out(c_size_t(0))
        var code = ghostty_ffi()[].render_state_get_multi(
            self._ptr, c_size_t(len(keys)), _key_ptr(keys), _value_ptrs(values), written.ptr()
        )
        var count = _check_batch(code, Int(written.value()), 6, "ghostty_render_state_get_multi")
        _ = keys^
        _ = values^
        return RenderFrame(
            Int(cols.value()),
            Int(rows.value()),
            dirty.value(),
            cursor.value(),
            _rgb(background.value()),
            _rgb(foreground.value()),
            Optional(_rgb(cursor_color.value())) if count == 7 else None,
        )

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

    # --- Images ---

    def image_placements_generation(self) raises -> UInt64:
        """Get a value that changes whenever an update changes the image placements.

        If it matches the value from the last frame, the placements are the
        same and need not be read again. Compare it only for equality.

        Returns:
            The value; always 0 when the library has no Kitty graphics.

        Raises:
            Error: If the read failed.
        """
        var out = _Out(UInt64(0))
        _ = self._get(GHOSTTY_RENDER_STATE_DATA_IMAGE_PLACEMENTS_GENERATION, out.any())
        return out.value()

    def image_iterator[origin: Origin, //](ref[origin] self) raises -> ImageIterator[origin]:
        """Iterate over the image placements the last update found, in no particular order.

        Parameters:
            origin: The origin of this render state, inferred at the call site.

        Returns:
            An iterator positioned before the first placement. Call `next` to move onto it.

        Raises:
            Error: If the iterator could not be created.
        """
        return ImageIterator[origin](Pointer(to=self))

    def image_placements(self) raises -> List[ImagePlacement]:
        """List the image placements to draw, in drawing order.

        The order is by layer, then by z-index within a layer: draw
        `GHOSTTY_IMAGE_LAYER_BELOW_BACKGROUND` images, then the cell
        backgrounds, then `BELOW_TEXT` images, the text, and last the
        `ABOVE_TEXT` images. Read each image's pixels with
        `KittyGraphics(terminal).image(placement.image_id)`.

        Returns:
            The placements.

        Raises:
            Error: If they could not be read.
        """
        var placements = List[ImagePlacement]()
        var images = self.image_iterator()
        while images.next():
            var placement = images.placement()
            # Insertion sort: lists are short, and it keeps equal entries in order.
            var at = len(placements)
            while at > 0 and placement._draws_before(placements[at - 1]):
                at -= 1
            placements.insert(at, placement)
        return placements^

    def row_iterator[origin: Origin, //](ref[origin] self) raises -> RowIterator[origin]:
        """Iterate over the rows the last update captured, top to bottom.

        Parameters:
            origin: The origin of this render state, inferred at the call site.

        Returns:
            An iterator positioned before the first row. Call `next` to move onto it.
            It keeps this render state alive, but is only valid until the next
            `update`, which Mojo does not stop you from calling meanwhile.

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
        self._ptr = ghostty_ffi()[].render_state_row_iterator_new(_handle(state[]._allocator))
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

    def read(self) raises -> RenderRow:
        """Read the current row's dirty flag, position, id, flags and selection in one library call.

        Returns:
            The row's values.

        Raises:
            Error: If the values could not be read, for example before the first `next`.
        """
        var keys: List[GhosttyRenderStateRowData] = [
            GHOSTTY_RENDER_STATE_ROW_DATA_DIRTY,
            GHOSTTY_RENDER_STATE_ROW_DATA_VIEWPORT_Y,
            GHOSTTY_RENDER_STATE_ROW_DATA_ID,
            GHOSTTY_RENDER_STATE_ROW_DATA_RAW,
            GHOSTTY_RENDER_STATE_ROW_DATA_SELECTION,  # Last: it may have no value.
        ]
        var dirty = _Out(UInt8(0))
        var viewport_y = _Out(Int32(0))
        var id = _Out(GhosttyRenderStateRowId(0, 0))
        var raw = _Out(GhosttyRow(0))
        var selection = _Out(GhosttyRenderStateRowSelection.sized())
        var values: List[MutExternalPointer[NoneType]] = [
            dirty.any(),
            viewport_y.any(),
            id.any(),
            raw.any(),
            selection.any(),
        ]
        var written = _Out(c_size_t(0))
        var code = ghostty_ffi()[].render_state_row_get_multi(
            self._ptr, c_size_t(len(keys)), _key_ptr(keys), _value_ptrs(values), written.ptr()
        )
        var count = _check_batch(code, Int(written.value()), 4, "ghostty_render_state_row_get_multi")
        _ = keys^
        _ = values^
        var selected: Optional[Tuple[Int, Int]] = None
        if count == 5:
            selected = (Int(selection.value().start_x), Int(selection.value().end_x))
        return RenderRow(dirty.value() != 0, Int(viewport_y.value()), id.value(), Row(raw.value()), selected)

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

    def raw_cells(self) raises -> ImmSpan[Cell, origin_of(Self.origin)]:
        """Get every cell of the current row in one library call, without copying them.

        One `Cell` per column, the same values `RowCells.cell` gives one at a
        time. Use it when you only need each cell's packed value (codepoint,
        width, whether it has text or styling); `RowCells` also resolves
        graphemes, styles and colors.

        ```mojo
        from libghostty_mojo import RenderState, Terminal

        def main() raises:
            var term = Terminal(cols=4, rows=1)
            term.write("hi")
            var state = RenderState()
            state.update(term)
            var rows = state.row_iterator()
            _ = rows.next()
            for cell in rows.raw_cells():
                print(cell.has_text())  # True, True, False, False
        ```

        Returns:
            The cells, read-only. They keep the render state alive, but are only
            valid until its next `update`, which Mojo does not stop you from
            calling meanwhile.

        Raises:
            Error: If the cells could not be read, for example before the first `next`.
        """
        var view = _Out(GhosttyCellsView.empty())
        _ = self._get(GHOSTTY_RENDER_STATE_ROW_DATA_CELLS_RAW, view.any())
        var cells = view.value()
        if not cells.ptr or cells.len == 0:
            return ImmSpan[Cell, origin_of(Self.origin)]()
        # `Cell` is a single-field wrapper over `GhosttyCell`, so the layouts match.
        var first = cells.ptr.value().unsafe_mut_cast[Self.origin.mut]().unsafe_bitcast[Cell]().unsafe_origin_cast[Self.origin]()
        # Read-only: the cells are the library's const memory.
        return Span(Span[Cell, Self.origin](unsafe_ptr=first, length=Int(cells.len)))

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
        self._ptr = ghostty_ffi()[].render_state_row_cells_new(_handle(state[]._allocator))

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

    def read(self) raises -> RenderCell:
        """Read everything about the current cell except its text, in one library call (two when it has a default foreground but a set background).

        Returns:
            The cell's values.

        Raises:
            Error: If the values could not be read, for example before the first `next`.
        """
        # The colors go last: either may have no value, which stops the batch.
        var keys: List[GhosttyRenderStateRowCellsData] = [
            GHOSTTY_RENDER_STATE_ROW_CELLS_DATA_RAW,
            GHOSTTY_RENDER_STATE_ROW_CELLS_DATA_STYLE,
            GHOSTTY_RENDER_STATE_ROW_CELLS_DATA_GRAPHEMES_LEN,
            GHOSTTY_RENDER_STATE_ROW_CELLS_DATA_SELECTED,
            GHOSTTY_RENDER_STATE_ROW_CELLS_DATA_HAS_STYLING,
            GHOSTTY_RENDER_STATE_ROW_CELLS_DATA_FG_COLOR,
            GHOSTTY_RENDER_STATE_ROW_CELLS_DATA_BG_COLOR,
        ]
        var raw = _Out(GhosttyCell(0))
        var style = _Out(GhosttyStyle.default())
        var grapheme_len = _Out(UInt32(0))
        var selected = _Out(UInt8(0))
        var has_styling = _Out(UInt8(0))
        var foreground = _Out(SIMD[DType.uint8, 4](0))
        var background = _Out(SIMD[DType.uint8, 4](0))
        var values: List[MutExternalPointer[NoneType]] = [
            raw.any(),
            style.any(),
            grapheme_len.any(),
            selected.any(),
            has_styling.any(),
            foreground.any(),
            background.any(),
        ]
        var written = _Out(c_size_t(0))
        var code = ghostty_ffi()[].render_state_row_cells_get_multi(
            self._ptr, c_size_t(len(keys)), _key_ptr(keys), _value_ptrs(values), written.ptr()
        )
        var count = _check_batch(code, Int(written.value()), 5, "ghostty_render_state_row_cells_get_multi")
        _ = keys^
        _ = values^
        var fg: Optional[GhosttyColorRgb] = None
        var bg: Optional[GhosttyColorRgb] = None
        if count == 7:
            fg = _rgb(foreground.value())
            bg = _rgb(background.value())
        elif count == 6:
            fg = _rgb(foreground.value())
        else:
            bg = self.background_color()  # The missing foreground stopped the batch.
        return RenderCell(
            Cell(raw.value()),
            style.value(),
            Int(grapheme_len.value()),
            selected.value() != 0,
            has_styling.value() != 0,
            fg,
            bg,
        )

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


@fieldwise_init
struct ImagePlacement(ImplicitlyCopyable, Movable, Writable):
    """One image to draw: which image, where, how big, and which part of it.

    Fixed and relative placements are reported at full size, so they can
    start left of or above the viewport and need clipping.
    """

    var protocol: GhosttyImageProtocol
    """Where the image came from: `GHOSTTY_IMAGE_PROTOCOL_KITTY`."""
    var image_id: Int
    """The image's ID within its protocol."""
    var image_generation: UInt64
    """Changes whenever the image's pixels change; with `image_id`, a texture cache key."""
    var layer: GhosttyImageLayer
    """The `GHOSTTY_IMAGE_LAYER_*` layer to draw it in."""
    var z: Int
    """The z-index, which orders images within a layer. Virtual placements are -1."""
    var viewport_col: Int
    """The column of the top-left cell, 0 at the viewport's left edge. Can be negative."""
    var viewport_row: Int
    """The row of the top-left cell, 0 at the viewport's top. Negative above it."""
    var grid_cols: Int
    """The number of columns of cells it covers."""
    var grid_rows: Int
    """The number of rows of cells it covers."""
    var cell_offset_x: Int
    """Pixels from the left edge of the top-left cell to the image."""
    var cell_offset_y: Int
    """Pixels from the top edge of the top-left cell to the image."""
    var pixel_width: Int
    """The width to draw the image at, in pixels."""
    var pixel_height: Int
    """The height to draw the image at, in pixels."""
    var source_x: Int
    """The left edge of the part of the image to draw, in image pixels."""
    var source_y: Int
    """The top edge of the part of the image to draw, in image pixels."""
    var source_width: Int
    """The width of the part of the image to draw; scale it to `pixel_width`."""
    var source_height: Int
    """The height of the part of the image to draw; scale it to `pixel_height`."""
    var kitty_placement_id: Int
    """Kitty only: the placement ID, or 0 if there is none."""
    var kitty_kind: Optional[GhosttyRenderStateKittyPlacementKind]
    """Kitty only: a `GHOSTTY_RENDER_STATE_KITTY_PLACEMENT_KIND_*` constant; None for other protocols."""

    def _draws_before(self, other: Self) -> Bool:
        """Compare drawing order: by layer, then z-index.

        Args:
            other: The other placement.

        Returns:
            True if this one is drawn first.
        """
        if self.layer != other.layer:
            return self.layer < other.layer
        return self.z < other.z


comptime _IMAGE_KEYS: List[GhosttyRenderStateImageData] = [
    GHOSTTY_RENDER_STATE_IMAGE_DATA_PROTOCOL,
    GHOSTTY_RENDER_STATE_IMAGE_DATA_IMAGE_ID,
    GHOSTTY_RENDER_STATE_IMAGE_DATA_IMAGE_GENERATION,
    GHOSTTY_RENDER_STATE_IMAGE_DATA_LAYER,
    GHOSTTY_RENDER_STATE_IMAGE_DATA_Z,
    GHOSTTY_RENDER_STATE_IMAGE_DATA_VIEWPORT_COL,
    GHOSTTY_RENDER_STATE_IMAGE_DATA_VIEWPORT_ROW,
    GHOSTTY_RENDER_STATE_IMAGE_DATA_GRID_COLS,
    GHOSTTY_RENDER_STATE_IMAGE_DATA_GRID_ROWS,
    GHOSTTY_RENDER_STATE_IMAGE_DATA_CELL_OFFSET_X,
    GHOSTTY_RENDER_STATE_IMAGE_DATA_CELL_OFFSET_Y,
    GHOSTTY_RENDER_STATE_IMAGE_DATA_PIXEL_WIDTH,
    GHOSTTY_RENDER_STATE_IMAGE_DATA_PIXEL_HEIGHT,
    GHOSTTY_RENDER_STATE_IMAGE_DATA_SOURCE_X,
    GHOSTTY_RENDER_STATE_IMAGE_DATA_SOURCE_Y,
    GHOSTTY_RENDER_STATE_IMAGE_DATA_SOURCE_WIDTH,
    GHOSTTY_RENDER_STATE_IMAGE_DATA_SOURCE_HEIGHT,
]
"""The image keys every protocol has, read together with one `get_multi` call."""


struct ImageIterator[origin: Origin](Movable):
    """A cursor over a render state's image placements. Create one with `RenderState.image_iterator()`.

    It starts before the first placement: call `next` and read the placement
    while it returns True. For drawing order, use `RenderState.image_placements`.

    Parameters:
        origin: The origin of the `RenderState` being read.
    """

    var _state: Pointer[RenderState, Self.origin]
    """Keeps the render state alive and unchanged while placements are read."""
    var _ptr: GhosttyRenderStateImageIterator
    """The underlying iterator handle."""

    def __init__(out self, state: Pointer[RenderState, Self.origin]) raises:
        """Create an iterator over a render state's image placements.

        Args:
            state: The render state.

        Raises:
            Error: If the iterator could not be created.
        """
        self._state = state
        self._ptr = ghostty_ffi()[].render_state_image_iterator_new(_handle(state[]._allocator))
        # C reads the handle through this pointer and fills in the iterator.
        var handle = _Out(self._ptr)
        _ = state[]._get(GHOSTTY_RENDER_STATE_DATA_IMAGE_ITERATOR, handle.any())
        _ = handle^

    def __deinit__(deinit self):
        """Free the iterator."""
        ghostty_ffi()[].render_state_image_iterator_free(self._ptr)

    def next(mut self) -> Bool:
        """Move to the next placement.

        Returns:
            True if there is a placement to read, False at the end.
        """
        return ghostty_ffi()[].render_state_image_iterator_next(self._ptr) != 0

    def placement(self) raises -> ImagePlacement:
        """Read the current placement.

        Returns:
            The placement.

        Raises:
            Error: If it could not be read, for example before the first `next`.
        """
        # Every key's value fits in 8 bytes, so each gets one slot of a heap
        # buffer and C writes its value at the start of the slot.
        comptime count = len(_IMAGE_KEYS)
        var keys = materialize[_IMAGE_KEYS]()
        var slots = List[UInt64](length=count, fill=0)
        var base = slots.unsafe_ptr().unsafe_origin_cast[MutUntrackedOrigin]()
        var values = List[MutExternalPointer[NoneType]](capacity=count)
        for i in range(count):
            values.append(base.unsafe_offset(i).unsafe_bitcast[NoneType]())
        var code = ghostty_ffi()[].render_state_image_get_multi(
            self._ptr,
            c_size_t(count),
            keys.unsafe_ptr().as_imm().unsafe_origin_cast[ImmUntrackedOrigin](),
            values.unsafe_ptr().unsafe_origin_cast[MutUntrackedOrigin](),
            None,
        )
        _ = keys^
        _ = values^
        _check(code, "ghostty_render_state_image_get_multi")

        @always_inline
        def u32(i: Int) {imm base} -> Int:
            return Int(base.unsafe_offset(i).unsafe_bitcast[UInt32]()[])

        @always_inline
        def i32(i: Int) {imm base} -> Int:
            return Int(base.unsafe_offset(i).unsafe_bitcast[Int32]()[])

        var placement = ImagePlacement(
            GhosttyImageProtocol(i32(0)),
            u32(1),
            base[unsafe_offset=2],
            GhosttyImageLayer(i32(3)),
            i32(4),
            i32(5),
            i32(6),
            u32(7),
            u32(8),
            u32(9),
            u32(10),
            u32(11),
            u32(12),
            u32(13),
            u32(14),
            u32(15),
            u32(16),
            0,
            None,
        )
        _ = slots^
        var placement_id = _Out(UInt32(0))
        var code_id = ghostty_ffi()[].render_state_image_get(
            self._ptr, GHOSTTY_RENDER_STATE_IMAGE_DATA_KITTY_PLACEMENT_ID, placement_id.any()
        )
        if code_id != GHOSTTY_NO_VALUE:
            _check(code_id, "ghostty_render_state_image_get")
            placement.kitty_placement_id = Int(placement_id.value())
        var kind = _Out(GhosttyRenderStateKittyPlacementKind(0))
        var code_kind = ghostty_ffi()[].render_state_image_get(
            self._ptr, GHOSTTY_RENDER_STATE_IMAGE_DATA_KITTY_KIND, kind.any()
        )
        if code_kind != GHOSTTY_NO_VALUE:
            _check(code_kind, "ghostty_render_state_image_get")
            placement.kitty_kind = kind.value()
        return placement
