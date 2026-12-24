from std.testing import TestSuite, assert_equal, assert_false, assert_raises, assert_true

from libghostty_mojo import RenderState, Terminal
from libghostty_mojo.ghostty.render import (
    GHOSTTY_CURSOR_STYLE_BAR,
    GHOSTTY_CURSOR_STYLE_BLOCK,
    GHOSTTY_RENDER_STATE_DIRTY_FALSE,
    GHOSTTY_RENDER_STATE_DIRTY_FULL,
    GHOSTTY_RENDER_STATE_DIRTY_PARTIAL,
    GhosttyRenderStateOverscan,
)
from libghostty_mojo.ghostty.screen import GHOSTTY_CELL_WIDE_SPACER_TAIL, GHOSTTY_CELL_WIDE_WIDE
from libghostty_mojo.ghostty.types import GHOSTTY_SGR_UNDERLINE_SINGLE, GhosttyColorRgb


def _rows_text(state: RenderState) raises -> List[String]:
    var lines = List[String]()
    var rows = state.row_iterator()
    while rows.next():
        lines.append(rows.text())
    return lines^


def test_empty_state() raises -> None:
    var state = RenderState()
    assert_equal(state.cols(), 0)
    var rows = state.row_iterator()
    assert_false(rows.next())


def test_update_captures_size_and_rows() raises -> None:
    var term = Terminal(cols=6, rows=3)
    term.write("hi\r\nyo")
    var state = RenderState()
    state.update(term)
    assert_equal(state.cols(), 6)
    assert_equal(state.rows(), 3)
    var lines = _rows_text(state)
    assert_equal(len(lines), 3)
    assert_equal(lines[0], "hi    ")
    assert_equal(lines[1], "yo    ")
    assert_equal(lines[2], "      ")


def test_state_is_a_snapshot() raises -> None:
    var term = Terminal(cols=4, rows=1)
    term.write("old")
    var state = RenderState()
    state.update(term)
    term.write("\rnew")
    assert_equal(_rows_text(state)[0], "old ")
    state.update(term)
    assert_equal(_rows_text(state)[0], "new ")


def test_begin_and_end_update() raises -> None:
    var term = Terminal(cols=4, rows=1)
    term.write("ab")
    var state = RenderState()
    state.begin_update(term)
    state.end_update()
    assert_equal(_rows_text(state)[0], "ab  ")


def test_dirty_tracking() raises -> None:
    var term = Terminal(cols=10, rows=4)
    var state = RenderState()
    state.update(term)
    assert_equal(state.dirty(), GHOSTTY_RENDER_STATE_DIRTY_FULL)

    state.clean()
    assert_equal(state.dirty(), GHOSTTY_RENDER_STATE_DIRTY_FALSE)
    var rows = state.row_iterator()
    assert_false(rows.next_dirty())

    # Change only row 2. Row 0 held the cursor, so it is redrawn too.
    term.write("\x1b[3;1Hchanged")
    state.update(term)
    assert_equal(state.dirty(), GHOSTTY_RENDER_STATE_DIRTY_PARTIAL)
    var dirty_rows = List[Int]()
    var it = state.row_iterator()
    while True:
        var y = it.next_dirty()
        if not y:
            break
        dirty_rows.append(y.value())
        assert_true(it.dirty())
    assert_true(2 in dirty_rows)
    assert_false(1 in dirty_rows)
    assert_false(3 in dirty_rows)


def test_set_dirty() raises -> None:
    var term = Terminal(cols=10, rows=2)
    var state = RenderState()
    state.update(term)
    state.set_dirty(GHOSTTY_RENDER_STATE_DIRTY_PARTIAL)
    assert_equal(state.dirty(), GHOSTTY_RENDER_STATE_DIRTY_PARTIAL)
    var rows = state.row_iterator()
    assert_true(rows.next())
    rows.set_dirty(False)
    assert_false(rows.dirty())


def test_cursor() raises -> None:
    var term = Terminal(cols=10, rows=4)
    term.write("abc\r\nd")
    var state = RenderState()
    state.update(term)
    var cursor = state.cursor()
    assert_equal(cursor.viewport_has_value, 1)
    assert_equal(cursor.viewport_x, 1)
    assert_equal(cursor.viewport_y, 1)
    assert_equal(cursor.visible, 1)
    assert_equal(cursor.visual_style, GHOSTTY_CURSOR_STYLE_BLOCK)

    # DECTCEM off and DECSCUSR 6 (steady bar).
    term.write("\x1b[?25l\x1b[6 q")
    state.update(term)
    cursor = state.cursor()
    assert_equal(cursor.visible, 0)
    assert_equal(cursor.visual_style, GHOSTTY_CURSOR_STYLE_BAR)


def test_colors_and_palette() raises -> None:
    var term = Terminal(cols=10, rows=2)
    term.set_foreground_color(GhosttyColorRgb(1, 2, 3))
    term.set_background_color(GhosttyColorRgb(4, 5, 6))
    var state = RenderState()
    state.update(term)
    assert_equal(state.foreground_color(), GhosttyColorRgb(1, 2, 3))
    assert_equal(state.background_color(), GhosttyColorRgb(4, 5, 6))
    assert_false(state.cursor_color())

    var palette = state.palette()
    assert_equal(len(palette), 256)
    # The xterm 256-color cube: index 196 is pure red.
    assert_equal(palette[196], GhosttyColorRgb(0xFF, 0, 0))

    # OSC 4 changes a palette entry; OSC 12 sets the cursor color.
    term.write("\x1b]4;1;rgb:10/20/30\x07\x1b]12;rgb:aa/bb/cc\x07")
    state.update(term)
    assert_equal(state.palette()[1], GhosttyColorRgb(0x10, 0x20, 0x30))
    assert_equal(state.cursor_color().value(), GhosttyColorRgb(0xAA, 0xBB, 0xCC))


def test_cells() raises -> None:
    var term = Terminal(cols=6, rows=1)
    term.write("a\x1b[1;38;2;1;2;3;48;2;4;5;6mb\x1b[0me\u0301")  # e + combining acute
    var state = RenderState()
    state.update(term)
    var rows = state.row_iterator()
    assert_true(rows.next())
    var cells = rows.cells()

    assert_true(cells.next())
    assert_equal(cells.text(), "a")
    assert_equal(cells.grapheme_len(), 1)
    assert_false(cells.has_styling())
    assert_false(cells.foreground_color())
    assert_false(cells.background_color())
    assert_false(cells.selected())

    assert_true(cells.next())
    assert_equal(cells.text(), "b")
    assert_true(cells.has_styling())
    assert_equal(cells.foreground_color().value(), GhosttyColorRgb(1, 2, 3))
    assert_equal(cells.background_color().value(), GhosttyColorRgb(4, 5, 6))

    assert_true(cells.next())
    assert_equal(cells.grapheme_len(), 2)
    assert_equal(cells.text(), "é")

    assert_true(cells.next())
    assert_equal(cells.text(), "")
    assert_equal(cells.grapheme_len(), 0)


def test_cell_select() raises -> None:
    var term = Terminal(cols=5, rows=1)
    term.write("abcde")
    var state = RenderState()
    state.update(term)
    var rows = state.row_iterator()
    assert_true(rows.next())
    var cells = rows.cells()
    cells.select(3)
    assert_equal(cells.text(), "d")
    with assert_raises(contains="invalid value"):
        cells.select(5)


def test_long_grapheme_grows_buffer() raises -> None:
    var term = Terminal(cols=4, rows=1)
    term.write("\x1b[?2027h")  # Grapheme clustering, so the ZWJ family is one cell.
    var family = "👨‍👩‍👧‍👦"  # 25 bytes of UTF-8: more than the initial 16.
    term.write(family)
    var state = RenderState()
    state.update(term)
    var rows = state.row_iterator()
    assert_true(rows.next())
    var cells = rows.cells()
    assert_true(cells.next())
    assert_equal(cells.text(), family)


def test_row_identity_and_viewport_y() raises -> None:
    var term = Terminal(cols=5, rows=2)
    var state = RenderState()
    state.update(term)
    var rows = state.row_iterator()
    assert_true(rows.next())
    var first = rows.id()
    assert_equal(rows.viewport_y(), 0)
    assert_true(rows.next())
    assert_equal(rows.viewport_y(), 1)
    assert_true(rows.id() != first)
    assert_false(rows.selection())

    # Without scrolling, the same row keeps its id.
    term.write("x")
    state.update(term)
    var again = state.row_iterator()
    assert_true(again.next())
    assert_true(again.id() == first)


def test_overscan() raises -> None:
    var term = Terminal(cols=5, rows=2)
    for i in range(6):
        term.write(String(t"{i}\r\n"))
    var state = RenderState()
    assert_equal(state.overscan_request(), GhosttyRenderStateOverscan(0, 0))
    state.set_overscan(above=2, below=3)
    assert_equal(state.overscan_request(), GhosttyRenderStateOverscan(2, 3))
    state.update(term)
    # Two scrollback rows exist above; nothing exists below the active area.
    assert_equal(state.overscan(), GhosttyRenderStateOverscan(2, 0))
    var ys = List[Int]()
    var rows = state.row_iterator()
    while rows.next():
        ys.append(rows.viewport_y())
    assert_equal(len(ys), 4)
    assert_equal(ys[0], -2)
    assert_equal(ys[3], 1)

    with assert_raises(contains="overscan"):
        state.set_overscan(above=-1, below=0)


def test_wide_character_covers_two_columns() raises -> None:
    var term = Terminal(cols=6, rows=2)
    term.write("中ab")
    var state = RenderState()
    state.update(term)
    # The spacer after the wide character is skipped: 5 entries cover 6 columns.
    assert_equal(_rows_text(state)[0], "中ab  ")
    var rows = state.row_iterator()
    _ = rows.next()
    var cells = rows.cells()
    _ = cells.next()
    assert_equal(cells.cell().wide(), GHOSTTY_CELL_WIDE_WIDE)
    assert_equal(cells.cell().codepoint(), 0x4E2D)
    _ = cells.next()
    assert_equal(cells.cell().wide(), GHOSTTY_CELL_WIDE_SPACER_TAIL)


def test_cell_style() raises -> None:
    var term = Terminal(cols=6, rows=2)
    term.write("\x1b[3;4;32mX\x1b[0mY")
    var state = RenderState()
    state.update(term)
    var rows = state.row_iterator()
    _ = rows.next()
    var cells = rows.cells()
    _ = cells.next()
    var style = cells.style()
    assert_true(style.italic())
    assert_equal(style.underline(), GHOSTTY_SGR_UNDERLINE_SINGLE)
    assert_equal(style.fg_color.palette().value(), 2)
    _ = cells.next()
    assert_true(cells.style().is_default())


def test_row_wrap_flags() raises -> None:
    var term = Terminal(cols=4, rows=3)
    term.write("abcdef")
    var state = RenderState()
    state.update(term)
    var rows = state.row_iterator()
    _ = rows.next()
    assert_true(rows.row().wrapped())
    _ = rows.next()
    assert_true(rows.row().wrap_continuation())
    assert_false(rows.row().wrapped())


def test_raw_cells_match_cell_by_cell() raises -> None:
    var term = Terminal(cols=6, rows=2)
    term.write("h\x1b[1mi\x1b[0m\u754c\r\nx")
    var state = RenderState()
    state.update(term)
    var rows = state.row_iterator()
    var row_count = 0
    while rows.next():
        var raw = rows.raw_cells()
        assert_equal(len(raw), 6)
        var cells = rows.cells()
        var i = 0
        while cells.next():
            assert_true(raw[i] == cells.cell())
            i += 1
        assert_equal(i, 6)
        row_count += 1
    assert_equal(row_count, 2)


def test_raw_cells_values() raises -> None:
    var term = Terminal(cols=5, rows=1)
    term.write("a\u754c")
    var state = RenderState()
    state.update(term)
    var rows = state.row_iterator()
    _ = rows.next()
    var raw = rows.raw_cells()
    assert_equal(raw[0].codepoint(), UInt32(ord("a")))
    assert_true(raw[0].has_text())
    assert_equal(raw[1].codepoint(), UInt32(0x754C))
    assert_equal(raw[1].wide(), GHOSTTY_CELL_WIDE_WIDE)
    assert_equal(raw[2].wide(), GHOSTTY_CELL_WIDE_SPACER_TAIL)
    assert_false(raw[4].has_text())
    var with_text = 0
    for cell in raw:
        if cell.has_text():
            with_text += 1
    assert_equal(with_text, 2)


def test_raw_cells_before_next_raises() raises -> None:
    var term = Terminal(cols=5, rows=1)
    var state = RenderState()
    state.update(term)
    var rows = state.row_iterator()
    with assert_raises():
        _ = rows.raw_cells()


def main() raises -> None:
    TestSuite.discover_tests[__functions_in_module()]().run()
