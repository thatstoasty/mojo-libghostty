from std.ffi import c_size_t
from std.testing import TestSuite, assert_equal, assert_false, assert_true

from libghostty_mojo import (
    GridRef,
    Point,
    RenderState,
    Search,
    Selection,
    SelectionGesture,
    Terminal,
)
from libghostty_mojo._ptr import _slot, _slots
from libghostty_mojo.ghostty.render import ghostty_render_state_row_cells_get_multi
from libghostty_mojo.ghostty.screen import ghostty_cell_get_multi, ghostty_row_get_multi
from libghostty_mojo.ghostty.search import ghostty_search_get_multi
from libghostty_mojo.ghostty.selection import ghostty_selection_gesture_get_multi
from libghostty_mojo.ghostty.terminal import ghostty_terminal_get_multi
from libghostty_mojo.ghostty.screen import (
    GHOSTTY_CELL_DATA_CODEPOINT,
    GHOSTTY_CELL_DATA_HAS_STYLING,
    GHOSTTY_CELL_DATA_HAS_TEXT,
    GHOSTTY_ROW_DATA_STYLED,
    GHOSTTY_ROW_DATA_WRAP,
)
from libghostty_mojo.ghostty.search import GHOSTTY_SEARCH_DATA_STATUS, GHOSTTY_SEARCH_DATA_TOTAL_MATCHES
from libghostty_mojo.ghostty.selection import (
    GHOSTTY_SELECTION_GESTURE_DATA_CLICK_COUNT,
    GHOSTTY_SELECTION_GESTURE_DATA_DRAGGED,
)
from libghostty_mojo.ghostty.terminal import (
    GHOSTTY_TERMINAL_DATA_COLS,
    GHOSTTY_TERMINAL_DATA_CURSOR_X,
    GHOSTTY_TERMINAL_DATA_CURSOR_Y,
    GHOSTTY_TERMINAL_DATA_ROWS,
)
from libghostty_mojo.ghostty.types import GHOSTTY_NO_VALUE, GHOSTTY_SUCCESS, MutExternalPointer


struct Batch:
    """Eight-byte output slots for a raw `*_get_multi` call with small values."""

    var keys: List[Int32]
    var slots: List[UInt64]
    var values: List[MutExternalPointer[NoneType]]
    var written: c_size_t

    def __init__(out self, keys: List[Int32]):
        self.keys = keys.copy()
        self.slots = List[UInt64](length=len(keys), fill=0)
        self.values = []
        for i in range(len(keys)):
            self.values.append(_slot(self.slots[i]))
        self.written = 0

    def count(self) -> c_size_t:
        return c_size_t(len(self.keys))

    def u8(self, i: Int) -> Int:
        return Int(self.slots[i] & 0xFF)

    def u16(self, i: Int) -> Int:
        return Int(self.slots[i] & 0xFFFF)

    def u32(self, i: Int) -> Int:
        return Int(self.slots[i] & 0xFFFFFFFF)


def styled_terminal() raises -> Terminal:
    var term = Terminal(cols=8, rows=3)
    term.write("a\x1b[31mb\x1b[42mc\x1b[0m\x1b[44md\x1b[0m e\r\nwrapping row")
    return term^


# --- High-level batched reads match the single getters ---


def test_render_state_read() raises:
    var term = styled_terminal()
    term.write("\x1b]12;#ff0000\x07")
    var state = RenderState()
    state.update(term)
    var frame = state.read()
    assert_equal(frame.cols, state.cols())
    assert_equal(frame.rows, state.rows())
    assert_equal(frame.dirty, state.dirty())
    assert_equal(frame.background, state.background_color())
    assert_equal(frame.foreground, state.foreground_color())
    assert_equal(frame.cursor_color.value(), state.cursor_color().value())
    assert_equal(Int(frame.cursor.viewport_x), Int(state.cursor().viewport_x))
    assert_equal(Int(frame.cursor.viewport_y), Int(state.cursor().viewport_y))


def test_render_state_read_without_cursor_color() raises:
    var term = styled_terminal()
    var state = RenderState()
    state.update(term)
    var frame = state.read()
    assert_false(frame.cursor_color)
    assert_equal(frame.cols, 8)


def test_row_read() raises:
    var term = styled_terminal()
    var selection = Selection(term, Point.active(1, 0), Point.active(3, 0))
    selection.set_active()
    var state = RenderState()
    state.update(term)
    var rows = state.row_iterator()
    var y = 0
    while rows.next():
        var row = rows.read()
        assert_equal(row.dirty, rows.dirty())
        assert_equal(row.viewport_y, rows.viewport_y())
        assert_equal(row.viewport_y, y)
        assert_true(row.id == rows.id())
        assert_true(row.row == rows.row())
        if y == 0:
            assert_equal(row.selection.value()[0], 1)
            assert_equal(row.selection.value()[1], 3)
        else:
            assert_false(row.selection)
        y += 1
    assert_equal(y, 3)


def test_cell_read() raises:
    var term = styled_terminal()
    var state = RenderState()
    state.update(term)
    var rows = state.row_iterator()
    _ = rows.next()
    var cells = rows.cells()
    var seen = 0
    var default_fg_set_bg = 0
    while cells.next():
        var cell = cells.read()
        assert_true(cell.cell == cells.cell())
        assert_equal(cell.grapheme_len, cells.grapheme_len())
        assert_equal(cell.selected, cells.selected())
        assert_equal(cell.has_styling, cells.has_styling())
        assert_equal(Bool(cell.foreground), Bool(cells.foreground_color()))
        assert_equal(Bool(cell.background), Bool(cells.background_color()))
        if cell.foreground:
            assert_equal(cell.foreground.value(), cells.foreground_color().value())
        if cell.background:
            assert_equal(cell.background.value(), cells.background_color().value())
        if not cell.foreground and cell.background:
            default_fg_set_bg += 1  # "d": the second-call path.
        seen += 1
    assert_equal(seen, 8)
    assert_equal(default_fg_set_bg, 1)


# --- Raw batch getters ---


def test_raw_terminal_get_multi() raises:
    var term = styled_terminal()
    var batch = Batch(
        [
            GHOSTTY_TERMINAL_DATA_COLS,
            GHOSTTY_TERMINAL_DATA_ROWS,
            GHOSTTY_TERMINAL_DATA_CURSOR_X,
            GHOSTTY_TERMINAL_DATA_CURSOR_Y,
        ]
    )
    var code = ghostty_terminal_get_multi(
        term.unsafe_ptr(),
        batch.count(),
        batch.keys.unsafe_ptr(),
        _slots[origin_of(batch.slots)](batch.values),
        Optional(Pointer(to=batch.written)),
    )
    assert_equal(code, GHOSTTY_SUCCESS)
    assert_equal(Int(batch.written), 4)
    assert_equal(batch.u16(0), 8)
    assert_equal(batch.u16(1), 3)
    assert_equal(batch.u16(2), term.cursor_x())
    assert_equal(batch.u16(3), term.cursor_y())


def test_raw_cell_and_row_get_multi() raises:
    var term = styled_terminal()
    var at = GridRef(term, Point.active(1, 0))
    var cell = at.cell()
    var cells = Batch([GHOSTTY_CELL_DATA_CODEPOINT, GHOSTTY_CELL_DATA_HAS_TEXT, GHOSTTY_CELL_DATA_HAS_STYLING])
    var code = ghostty_cell_get_multi(
        cell.raw,
        cells.count(),
        cells.keys.unsafe_ptr(),
        _slots[origin_of(cells.slots)](cells.values),
        Optional(Pointer(to=cells.written)),
    )
    assert_equal(code, GHOSTTY_SUCCESS)
    assert_equal(cells.u32(0), ord("b"))
    assert_equal(cells.u8(1), 1)
    assert_equal(cells.u8(2), 1)

    var row = at.row()
    var rows = Batch([GHOSTTY_ROW_DATA_WRAP, GHOSTTY_ROW_DATA_STYLED])
    code = ghostty_row_get_multi(
        row.raw,
        rows.count(),
        rows.keys.unsafe_ptr(),
        _slots[origin_of(rows.slots)](rows.values),
        Optional(Pointer(to=rows.written)),
    )
    assert_equal(code, GHOSTTY_SUCCESS)
    assert_equal(rows.u8(0), Int(row.wrapped()))
    assert_equal(rows.u8(1), 1)


def test_raw_search_get_multi() raises:
    var term = styled_terminal()
    var search = Search(term)
    search.set_needle("row")
    search.run()
    var batch = Batch([GHOSTTY_SEARCH_DATA_STATUS, GHOSTTY_SEARCH_DATA_TOTAL_MATCHES])
    var code = ghostty_search_get_multi(
        search.unsafe_ptr(),
        batch.count(),
        batch.keys.unsafe_ptr(),
        _slots[origin_of(batch.slots)](batch.values),
        Optional(Pointer(to=batch.written)),
    )
    assert_equal(code, GHOSTTY_SUCCESS)
    assert_equal(Int32(batch.u32(0)), search.status())
    assert_equal(Int(batch.slots[1]), search.total_matches())


def test_raw_selection_gesture_get_multi() raises:
    var term = styled_terminal()
    var gesture = SelectionGesture(term)
    var batch = Batch([GHOSTTY_SELECTION_GESTURE_DATA_CLICK_COUNT, GHOSTTY_SELECTION_GESTURE_DATA_DRAGGED])
    var code = ghostty_selection_gesture_get_multi(
        gesture.unsafe_ptr(), term.unsafe_ptr(),
        batch.count(),
        batch.keys.unsafe_ptr(),
        _slots[origin_of(batch.slots)](batch.values),
        Optional(Pointer(to=batch.written)),
    )
    assert_equal(code, GHOSTTY_SUCCESS)
    assert_equal(batch.u8(0), 0)
    assert_equal(batch.u8(1), 0)


def test_raw_batch_stops_at_missing_value() raises:
    var term = styled_terminal()
    var state = RenderState()
    state.update(term)
    var rows = state.row_iterator()
    _ = rows.next()
    var cells = rows.cells()
    _ = cells.next()  # "a": default colors.
    var batch = Batch([6, 8])  # FG_COLOR (none), then HAS_STYLING.
    var code = ghostty_render_state_row_cells_get_multi(
        cells.unsafe_ptr(),
        batch.count(),
        batch.keys.unsafe_ptr(),
        _slots[origin_of(batch.slots)](batch.values),
        Optional(Pointer(to=batch.written)),
    )
    assert_equal(code, GHOSTTY_NO_VALUE)
    assert_equal(Int(batch.written), 0)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
