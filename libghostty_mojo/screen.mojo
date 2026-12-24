"""Read single cells of a terminal: points, grid references, cells, rows and styles.

These are for looking at particular cells, such as the one under the mouse.
They are not fast enough to draw a frame; use `RenderState` for that.
"""

from std.ffi import c_size_t

from libghostty_mojo._ptr import _void
from libghostty_mojo.ghostty.screen import (
    ghostty_cell_get,
    ghostty_grid_ref_cell,
    ghostty_grid_ref_graphemes,
    ghostty_grid_ref_hyperlink_uri,
    ghostty_grid_ref_row,
    ghostty_grid_ref_style,
    ghostty_row_get,
    ghostty_terminal_grid_ref,
    ghostty_terminal_grid_ref_track,
    ghostty_terminal_point_from_grid_ref,
    ghostty_tracked_grid_ref_free,
    ghostty_tracked_grid_ref_has_value,
    ghostty_tracked_grid_ref_point,
    ghostty_tracked_grid_ref_set,
    ghostty_tracked_grid_ref_snapshot,
)
from libghostty_mojo.ghostty.types import _check
from libghostty_mojo.ghostty.screen import (
    GHOSTTY_CELL_CONTENT_BG_COLOR_PALETTE,
    GHOSTTY_CELL_CONTENT_BG_COLOR_RGB,
    GHOSTTY_CELL_DATA_CODEPOINT,
    GHOSTTY_CELL_DATA_COLOR_PALETTE,
    GHOSTTY_CELL_DATA_COLOR_RGB,
    GHOSTTY_CELL_DATA_CONTENT_TAG,
    GHOSTTY_CELL_DATA_HAS_HYPERLINK,
    GHOSTTY_CELL_DATA_HAS_STYLING,
    GHOSTTY_CELL_DATA_HAS_TEXT,
    GHOSTTY_CELL_DATA_PROTECTED,
    GHOSTTY_CELL_DATA_SEMANTIC_CONTENT,
    GHOSTTY_CELL_DATA_STYLE_ID,
    GHOSTTY_CELL_DATA_WIDE,
    GHOSTTY_POINT_TAG_ACTIVE,
    GHOSTTY_POINT_TAG_HISTORY,
    GHOSTTY_POINT_TAG_SCREEN,
    GHOSTTY_POINT_TAG_VIEWPORT,
    GHOSTTY_ROW_DATA_DIRTY,
    GHOSTTY_ROW_DATA_GRAPHEME,
    GHOSTTY_ROW_DATA_HYPERLINK,
    GHOSTTY_ROW_DATA_KITTY_VIRTUAL_PLACEHOLDER,
    GHOSTTY_ROW_DATA_SEMANTIC_PROMPT,
    GHOSTTY_ROW_DATA_STYLED,
    GHOSTTY_ROW_DATA_WRAP,
    GHOSTTY_ROW_DATA_WRAP_CONTINUATION,
    GhosttyCell,
    GhosttyCellContentTag,
    GhosttyCellData,
    GhosttyCellSemanticContent,
    GhosttyCellWide,
    GhosttyGridRef,
    GhosttyPoint,
    GhosttyPointCoordinate,
    GhosttyPointTag,
    GhosttyRow,
    GhosttyRowData,
    GhosttyRowSemanticPrompt,
    GhosttyStyle,
    GhosttyStyleId,
    GhosttyTrackedGridRef,
)
from libghostty_mojo.ghostty.types import (
    GHOSTTY_INVALID_VALUE,
    GHOSTTY_NO_VALUE,
    GHOSTTY_OUT_OF_SPACE,
    GhosttyColorRgb,
)
from libghostty_mojo.terminal import Terminal


@fieldwise_init
struct Point(Equatable, TrivialRegisterPassable, Writable):
    """A column and row in one of the terminal's coordinate systems.

    The same row has a different number in each system:

    - active: the area the cursor moves in. Row 0 is the top of the screen
      when the viewport is at the bottom.
    - viewport: what is visible now, which changes as the user scrolls.
    - screen: everything, from the oldest scrollback row down.
    - history: only the scrollback rows above the active area.
    """

    var tag: GhosttyPointTag
    """The coordinate system, one of the `GHOSTTY_POINT_TAG_*` constants."""
    var x: Int
    """Column, from 0."""
    var y: Int
    """Row, from 0."""

    @staticmethod
    def active(x: Int, y: Int) -> Self:
        """Make a point in the active area.

        Args:
            x: Column.
            y: Row.

        Returns:
            The point.
        """
        return Self(GHOSTTY_POINT_TAG_ACTIVE, x, y)

    @staticmethod
    def viewport(x: Int, y: Int) -> Self:
        """Make a point in the visible viewport.

        Args:
            x: Column.
            y: Row.

        Returns:
            The point.
        """
        return Self(GHOSTTY_POINT_TAG_VIEWPORT, x, y)

    @staticmethod
    def screen(x: Int, y: Int) -> Self:
        """Make a point counted from the oldest scrollback row.

        Args:
            x: Column.
            y: Row.

        Returns:
            The point.
        """
        return Self(GHOSTTY_POINT_TAG_SCREEN, x, y)

    @staticmethod
    def history(x: Int, y: Int) -> Self:
        """Make a point in the scrollback above the active area.

        Args:
            x: Column.
            y: Row.

        Returns:
            The point.
        """
        return Self(GHOSTTY_POINT_TAG_HISTORY, x, y)

    def _c(self) raises -> GhosttyPoint:
        """Convert to the C type.

        Returns:
            The C point.

        Raises:
            Error: If `x` or `y` does not fit the C fields.
        """
        if self.x < 0 or self.x > 65535:
            raise Error(t"point column {self.x} must be between 0 and 65535")
        if self.y < 0 or self.y > 4294967295:
            raise Error(t"point row {self.y} must be between 0 and 4294967295")
        return GhosttyPoint.of(self.tag, UInt16(self.x), UInt32(self.y))


def _point(tag: GhosttyPointTag, coordinate: GhosttyPointCoordinate) -> Point:
    """Convert a C coordinate to a `Point`.

    Args:
        tag: The coordinate system it is in.
        coordinate: The C coordinate.

    Returns:
        The point.
    """
    return Point(tag, Int(coordinate.x), Int(coordinate.y))


@fieldwise_init
struct Cell(Equatable, TrivialRegisterPassable):
    """One grid cell, copied out of the terminal.

    A `Cell` is a plain value, so it stays readable after the terminal
    changes. It holds the cell's base codepoint, not its whole grapheme
    cluster or full style; read those from the `GridRef` it came from.
    """

    var raw: GhosttyCell
    """The packed C cell value."""

    def _get[T: TrivialRegisterPassable](self, data: GhosttyCellData, var initial: T) raises -> T:
        """Read one field into a value of its documented C type.

        Parameters:
            T: The C output type documented for `data`.

        Args:
            data: One of the `GHOSTTY_CELL_DATA_*` constants.
            initial: Storage for the value.

        Returns:
            The value.

        Raises:
            Error: If the read failed.
        """
        var out = initial
        _check(ghostty_cell_get(self.raw, data, _void(out)), "ghostty_cell_get")
        return out

    def codepoint(self) raises -> UInt32:
        """Get the cell's base codepoint.

        Returns:
            The codepoint, or 0 if the cell has no text.

        Raises:
            Error: If the read failed.
        """
        return self._get(GHOSTTY_CELL_DATA_CODEPOINT, UInt32(0))

    def content_tag(self) raises -> GhosttyCellContentTag:
        """Get what kind of content the cell holds.

        Returns:
            One of the `GHOSTTY_CELL_CONTENT_*` constants.

        Raises:
            Error: If the read failed.
        """
        return self._get(GHOSTTY_CELL_DATA_CONTENT_TAG, GhosttyCellContentTag(0))

    def wide(self) raises -> GhosttyCellWide:
        """Get the cell's width behavior.

        Returns:
            One of the `GHOSTTY_CELL_WIDE_*` constants. The second cell of a
            wide character is `GHOSTTY_CELL_WIDE_SPACER_TAIL`.

        Raises:
            Error: If the read failed.
        """
        return self._get(GHOSTTY_CELL_DATA_WIDE, GhosttyCellWide(0))

    def has_text(self) raises -> Bool:
        """Whether the cell has text to draw.

        Returns:
            True if it has text.

        Raises:
            Error: If the read failed.
        """
        return self._get(GHOSTTY_CELL_DATA_HAS_TEXT, UInt8(0)) != 0

    def has_styling(self) raises -> Bool:
        """Whether the cell has a non-default style.

        Returns:
            True if it is styled.

        Raises:
            Error: If the read failed.
        """
        return self._get(GHOSTTY_CELL_DATA_HAS_STYLING, UInt8(0)) != 0

    def style_id(self) raises -> GhosttyStyleId:
        """Get the cell's style identifier. 0 is the default style.

        Returns:
            The style id.

        Raises:
            Error: If the read failed.
        """
        return self._get(GHOSTTY_CELL_DATA_STYLE_ID, GhosttyStyleId(0))

    def has_hyperlink(self) raises -> Bool:
        """Whether the cell is part of an OSC 8 hyperlink.

        Returns:
            True if it has a hyperlink.

        Raises:
            Error: If the read failed.
        """
        return self._get(GHOSTTY_CELL_DATA_HAS_HYPERLINK, UInt8(0)) != 0

    def is_protected(self) raises -> Bool:
        """Whether the cell is protected from selective erase (DECSCA).

        Returns:
            True if protected.

        Raises:
            Error: If the read failed.
        """
        return self._get(GHOSTTY_CELL_DATA_PROTECTED, UInt8(0)) != 0

    def semantic_content(self) raises -> GhosttyCellSemanticContent:
        """Get whether the cell is output, input or prompt, as marked by OSC 133.

        Returns:
            One of the `GHOSTTY_CELL_SEMANTIC_*` constants.

        Raises:
            Error: If the read failed.
        """
        return self._get(GHOSTTY_CELL_DATA_SEMANTIC_CONTENT, GhosttyCellSemanticContent(0))

    def background_palette(self) raises -> Optional[UInt8]:
        """Get the palette background of a cell that holds only a background color.

        Erasing with a background color set makes such cells.

        Returns:
            The palette index, or `None` if the cell is not a palette background cell.

        Raises:
            Error: If the read failed.
        """
        if self.content_tag() != GHOSTTY_CELL_CONTENT_BG_COLOR_PALETTE:
            return None
        return self._get(GHOSTTY_CELL_DATA_COLOR_PALETTE, UInt8(0))

    def background_rgb(self) raises -> Optional[GhosttyColorRgb]:
        """Get the RGB background of a cell that holds only a background color.

        Returns:
            The color, or `None` if the cell is not an RGB background cell.

        Raises:
            Error: If the read failed.
        """
        if self.content_tag() != GHOSTTY_CELL_CONTENT_BG_COLOR_RGB:
            return None
        var rgb = self._get(GHOSTTY_CELL_DATA_COLOR_RGB, SIMD[DType.uint8, 4](0))
        return GhosttyColorRgb(rgb[0], rgb[1], rgb[2])


@fieldwise_init
struct Row(Equatable, TrivialRegisterPassable):
    """One grid row's flags, copied out of the terminal. It does not hold the row's cells."""

    var raw: GhosttyRow
    """The C row value."""

    def _get[T: TrivialRegisterPassable](self, data: GhosttyRowData, var initial: T) raises -> T:
        """Read one field into a value of its documented C type.

        Parameters:
            T: The C output type documented for `data`.

        Args:
            data: One of the `GHOSTTY_ROW_DATA_*` constants.
            initial: Storage for the value.

        Returns:
            The value.

        Raises:
            Error: If the read failed.
        """
        var out = initial
        _check(ghostty_row_get(self.raw, data, _void(out)), "ghostty_row_get")
        return out

    def _flag(self, data: GhosttyRowData) raises -> Bool:
        """Read a `bool` field.

        Args:
            data: One of the `GHOSTTY_ROW_DATA_*` constants.

        Returns:
            The value.

        Raises:
            Error: If the read failed.
        """
        return self._get(data, UInt8(0)) != 0

    def wrapped(self) raises -> Bool:
        """Whether the row soft-wraps onto the next one.

        Returns:
            True if the next row continues this one.

        Raises:
            Error: If the read failed.
        """
        return self._flag(GHOSTTY_ROW_DATA_WRAP)

    def wrap_continuation(self) raises -> Bool:
        """Whether the row continues a soft-wrapped row above it.

        Returns:
            True if it is a continuation.

        Raises:
            Error: If the read failed.
        """
        return self._flag(GHOSTTY_ROW_DATA_WRAP_CONTINUATION)

    def has_graphemes(self) raises -> Bool:
        """Whether any cell in the row holds a multi-codepoint grapheme cluster.

        Returns:
            True if any cell does.

        Raises:
            Error: If the read failed.
        """
        return self._flag(GHOSTTY_ROW_DATA_GRAPHEME)

    def styled(self) raises -> Bool:
        """Whether any cell in the row may be styled. False positives are possible.

        Returns:
            False only if no cell is styled.

        Raises:
            Error: If the read failed.
        """
        return self._flag(GHOSTTY_ROW_DATA_STYLED)

    def has_hyperlink(self) raises -> Bool:
        """Whether any cell in the row may have a hyperlink. False positives are possible.

        Returns:
            False only if no cell has a hyperlink.

        Raises:
            Error: If the read failed.
        """
        return self._flag(GHOSTTY_ROW_DATA_HYPERLINK)

    def semantic_prompt(self) raises -> GhosttyRowSemanticPrompt:
        """Get whether the row holds shell prompt cells, as marked by OSC 133.

        Returns:
            One of the `GHOSTTY_ROW_SEMANTIC_*` constants.

        Raises:
            Error: If the read failed.
        """
        return self._get(GHOSTTY_ROW_DATA_SEMANTIC_PROMPT, GhosttyRowSemanticPrompt(0))

    def kitty_virtual_placeholder(self) raises -> Bool:
        """Whether the row holds a Kitty graphics virtual placeholder.

        Returns:
            True if it does.

        Raises:
            Error: If the read failed.
        """
        return self._flag(GHOSTTY_ROW_DATA_KITTY_VIRTUAL_PLACEHOLDER)

    def dirty(self) raises -> Bool:
        """Whether the row changed and needs a redraw.

        Returns:
            True if dirty.

        Raises:
            Error: If the read failed.
        """
        return self._flag(GHOSTTY_ROW_DATA_DIRTY)


@fieldwise_init
struct GridRef[origin: ImmOrigin](TrivialRegisterPassable):
    """A reference to one cell of a terminal.

    A grid reference is a snapshot: it is only valid until the next call
    that changes the terminal, such as `write` or `resize`. Using it after
    that reads whatever is now at that place in memory. To follow a cell
    across changes, use `TrackedGridRef`.

    ```mojo
    from libghostty_mojo import GridRef, Point, Terminal

    def main() raises:
        var term = Terminal(cols=80, rows=24)
        term.write("\\x1b[1mhi\\x1b[0m")
        var cell = GridRef(term, Point.active(0, 0))
        print(cell.text(), cell.style().bold())   # h True
    ```

    Parameters:
        origin: The origin of the `Terminal` this reference points into.
    """

    var _terminal: Pointer[Terminal, Self.origin]
    """Keeps the terminal alive while the reference exists."""
    var raw: GhosttyGridRef
    """The C grid reference."""

    def __init__(out self, ref[Self.origin] terminal: Terminal, point: Point) raises:
        """Find the cell at a point.

        Lookups in the active area and viewport are fast. Screen and history
        points may have to walk the whole scrollback.

        Args:
            terminal: The terminal.
            point: The point.

        Raises:
            Error: If the point is outside its coordinate system.
        """
        self._terminal = Pointer(to=terminal)
        var out = GhosttyGridRef.zero()
        var code = ghostty_terminal_grid_ref(terminal.unsafe_ptr(), point._c(), Pointer(to=out))
        self.raw = out
        if code == GHOSTTY_INVALID_VALUE:
            raise Error(t"point ({point.x}, {point.y}) is outside the terminal")
        _check(code, "ghostty_terminal_grid_ref")

    def point(self, tag: GhosttyPointTag = GHOSTTY_POINT_TAG_ACTIVE) raises -> Optional[Point]:
        """Get the cell's position in a coordinate system.

        Args:
            tag: One of the `GHOSTTY_POINT_TAG_*` constants.

        Returns:
            The point, or `None` if the cell is outside that system, such as
            a scrollback cell in active coordinates.

        Raises:
            Error: If the conversion failed.
        """
        var raw = self.raw
        var out = GhosttyPointCoordinate.of(0, 0)
        var code = ghostty_terminal_point_from_grid_ref(
            self._terminal[].unsafe_ptr(), Pointer(to=raw), tag, Pointer(to=out)
        )
        if code == GHOSTTY_NO_VALUE:
            return None
        _check(code, "ghostty_terminal_point_from_grid_ref")
        return _point(tag, out)

    def cell(self) raises -> Cell:
        """Copy out the cell.

        Returns:
            The cell.

        Raises:
            Error: If the read failed.
        """
        var raw = self.raw
        var out = GhosttyCell(0)
        _check(ghostty_grid_ref_cell(Pointer(to=raw), Pointer(to=out)), "ghostty_grid_ref_cell")
        return Cell(out)

    def row(self) raises -> Row:
        """Copy out the row the cell is in.

        Returns:
            The row.

        Raises:
            Error: If the read failed.
        """
        var raw = self.raw
        var out = GhosttyRow(0)
        _check(ghostty_grid_ref_row(Pointer(to=raw), Pointer(to=out)), "ghostty_grid_ref_row")
        return Row(out)

    def style(self) raises -> GhosttyStyle:
        """Get the cell's full style.

        Returns:
            The style.

        Raises:
            Error: If the read failed.
        """
        var raw = self.raw
        var out = GhosttyStyle.default()
        _check(ghostty_grid_ref_style(Pointer(to=raw), Pointer(to=out)), "ghostty_grid_ref_style")
        return out

    def codepoints(self) raises -> List[UInt32]:
        """Get the codepoints of the cell's grapheme cluster: the base codepoint then any combining ones.

        Returns:
            The codepoints, empty if the cell has no text.

        Raises:
            Error: If the read failed.
        """
        var raw = self.raw
        var buf = List[UInt32](length=4, fill=0)
        while True:
            var written = c_size_t(0)
            var code = ghostty_grid_ref_graphemes(
                Pointer(to=raw),
                buf.unsafe_ptr(),
                c_size_t(len(buf)),
                Pointer(to=written),
            )
            if code == GHOSTTY_OUT_OF_SPACE and Int(written) > len(buf):
                buf = List[UInt32](length=Int(written), fill=0)
                continue
            _check(code, "ghostty_grid_ref_graphemes")
            buf.resize(Int(written), 0)
            return buf^

    def text(self) raises -> String:
        """Get the cell's text: its whole grapheme cluster.

        Returns:
            The text, empty if the cell has none.

        Raises:
            Error: If the read failed or a codepoint is invalid.
        """
        var out = String()
        for value in self.codepoints():
            var codepoint = Codepoint.from_u32(value)
            if not codepoint:
                raise Error(t"cell holds invalid codepoint {value}")
            out += String(codepoint.value())
        return out^

    def hyperlink(self) raises -> String:
        """Get the URI of the cell's OSC 8 hyperlink.

        Returns:
            The URI, empty if the cell has no hyperlink.

        Raises:
            Error: If the read failed.
        """
        var raw = self.raw
        var buf = List[UInt8](length=64, fill=0)
        while True:
            var written = c_size_t(0)
            var code = ghostty_grid_ref_hyperlink_uri(
                Pointer(to=raw),
                buf.unsafe_ptr(),
                c_size_t(len(buf)),
                Pointer(to=written),
            )
            if code == GHOSTTY_OUT_OF_SPACE and Int(written) > len(buf):
                buf = List[UInt8](length=Int(written), fill=0)
                continue
            _check(code, "ghostty_grid_ref_hyperlink_uri")
            return String(from_utf8_lossy=Span(buf)[0 : Int(written)])


struct TrackedGridRef[origin: ImmOrigin](Movable):
    """A reference to one cell that follows it as the terminal changes.

    Scrolling, scrollback pruning and resizing move the reference along with
    its cell. If the cell is discarded, the reference reports no value.

    Parameters:
        origin: The origin of the `Terminal` this reference points into.
    """

    var _terminal: Pointer[Terminal, Self.origin]
    """Keeps the terminal alive while the reference exists."""
    var _ptr: GhosttyTrackedGridRef
    """The underlying tracked reference handle."""

    def __init__(out self, ref[Self.origin] terminal: Terminal, point: Point) raises:
        """Start tracking the cell at a point.

        Args:
            terminal: The terminal.
            point: The point.

        Raises:
            Error: If the point is outside its coordinate system.
        """
        self._terminal = Pointer(to=terminal)
        self._ptr = ghostty_terminal_grid_ref_track(terminal.unsafe_ptr(), point._c())

    def __deinit__(deinit self):
        """Free the tracked reference."""
        ghostty_tracked_grid_ref_free(self.unsafe_ptr())

    def unsafe_ptr[self_origin: Origin, //](ref[self_origin] self) -> Pointer[NoneType, self_origin]:
        """Get the handle to pass to raw calls.

        The pointer carries the origin of this object, so it and everything it
        holds stay alive until the call returns.

        Parameters:
            self_origin: The origin of this object.

        Returns:
            The handle.
        """
        return self._ptr.unsafe_mut_cast[self_origin.mut]().unsafe_origin_cast[self_origin]()

    def has_value(self) -> Bool:
        """Whether the tracked cell still exists.

        Returns:
            False once the cell was discarded, for example pruned from scrollback.
        """
        return ghostty_tracked_grid_ref_has_value(self.unsafe_ptr())

    def point(self, tag: GhosttyPointTag = GHOSTTY_POINT_TAG_ACTIVE) raises -> Optional[Point]:
        """Get the tracked cell's current position.

        Args:
            tag: One of the `GHOSTTY_POINT_TAG_*` constants.

        Returns:
            The point, or `None` if the cell was discarded or is outside that system.

        Raises:
            Error: If the conversion failed.
        """
        var out = GhosttyPointCoordinate.of(0, 0)
        var code = ghostty_tracked_grid_ref_point(self.unsafe_ptr(), tag, Pointer(to=out))
        if code == GHOSTTY_NO_VALUE:
            return None
        _check(code, "ghostty_tracked_grid_ref_point")
        return _point(tag, out)

    def set(mut self, point: Point) raises:
        """Track a different cell.

        Args:
            point: The new point.

        Raises:
            Error: If the point is outside its coordinate system.
        """
        _check(
            ghostty_tracked_grid_ref_set(self.unsafe_ptr(), self._terminal[].unsafe_ptr(), point._c()),
            "ghostty_tracked_grid_ref_set",
        )

    def snapshot(self) raises -> Optional[GridRef[Self.origin]]:
        """Get an untracked reference to the tracked cell as it is now.

        Returns:
            The reference, valid until the terminal next changes, or `None`
            if the cell was discarded.

        Raises:
            Error: If the snapshot failed.
        """
        var out = GhosttyGridRef.zero()
        var code = ghostty_tracked_grid_ref_snapshot(self.unsafe_ptr(), Pointer(to=out))
        if code == GHOSTTY_NO_VALUE:
            return None
        _check(code, "ghostty_tracked_grid_ref_snapshot")
        return GridRef[Self.origin](self._terminal, out)
