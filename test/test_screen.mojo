from ghoul.ghostty.screen import (
    GHOSTTY_CELL_CONTENT_BG_COLOR_PALETTE,
    GHOSTTY_CELL_CONTENT_BG_COLOR_RGB,
    GHOSTTY_CELL_CONTENT_CODEPOINT,
    GHOSTTY_CELL_SEMANTIC_INPUT,
    GHOSTTY_CELL_SEMANTIC_OUTPUT,
    GHOSTTY_CELL_WIDE_NARROW,
    GHOSTTY_CELL_WIDE_SPACER_TAIL,
    GHOSTTY_CELL_WIDE_WIDE,
    GHOSTTY_POINT_TAG_ACTIVE,
    GHOSTTY_POINT_TAG_HISTORY,
    GHOSTTY_POINT_TAG_SCREEN,
    GHOSTTY_POINT_TAG_VIEWPORT,
    GHOSTTY_ROW_SEMANTIC_NONE,
    GHOSTTY_ROW_SEMANTIC_PROMPT,
    GHOSTTY_STYLE_FLAG_BOLD,
    GhosttyStyle,
)
from ghoul.ghostty.types import GHOSTTY_SGR_UNDERLINE_CURLY, GHOSTTY_SGR_UNDERLINE_NONE, GhosttyColorRgb
from harness import run_suite
from std.testing import TestSuite, assert_equal, assert_false, assert_raises, assert_true

from ghoul import Cell, GridRef, Point, Terminal, TrackedGridRef


def _five_lines() raises -> Terminal:
    """A 10x3 terminal holding lines a-e: a and b in scrollback, c-e active."""
    var term = Terminal(cols=10, rows=3)
    term.write("a\r\nb\r\nc\r\nd\r\ne")
    return term^


def test_point_constructors() raises -> None:
    assert_equal(Point.active(1, 2).tag, GHOSTTY_POINT_TAG_ACTIVE)
    assert_equal(Point.viewport(1, 2).tag, GHOSTTY_POINT_TAG_VIEWPORT)
    assert_equal(Point.screen(1, 2).tag, GHOSTTY_POINT_TAG_SCREEN)
    assert_equal(Point.history(1, 2).tag, GHOSTTY_POINT_TAG_HISTORY)
    assert_equal(Point.active(3, 4).x, 3)
    assert_equal(Point.active(3, 4).y, 4)


def test_grid_ref_reads_cell() raises -> None:
    var term = Terminal(cols=10, rows=3)
    term.write("hello")
    var cell_ref = GridRef(term, Point.active(1, 0))
    assert_equal(cell_ref.text(), "e")
    var cell = cell_ref.cell()
    assert_equal(cell.codepoint(), UInt32(ord("e")))
    assert_true(cell.has_text())
    assert_equal(cell.content_tag(), GHOSTTY_CELL_CONTENT_CODEPOINT)
    assert_equal(cell.wide(), GHOSTTY_CELL_WIDE_NARROW)
    assert_false(cell.has_styling())
    assert_false(cell.is_protected())


def test_empty_cell() raises -> None:
    var term = Terminal(cols=10, rows=3)
    var cell_ref = GridRef(term, Point.active(4, 1))
    assert_equal(cell_ref.text(), "")
    assert_equal(len(cell_ref.codepoints()), 0)
    assert_equal(cell_ref.cell().codepoint(), 0)
    assert_false(cell_ref.cell().has_text())


def test_grid_ref_out_of_bounds_raises() raises -> None:
    var term = Terminal(cols=10, rows=3)
    with assert_raises(contains="outside the terminal"):
        _ = GridRef(term, Point.active(10, 0))
    with assert_raises(contains="outside the terminal"):
        _ = GridRef(term, Point.active(0, 3))
    with assert_raises(contains="between 0 and 65535"):
        _ = GridRef(term, Point.active(-1, 0))


def test_style_bold_palette() raises -> None:
    var term = Terminal(cols=10, rows=3)
    term.write("\x1b[1;31mX\x1b[0mY")
    var styled = GridRef(term, Point.active(0, 0))
    var style = styled.style()
    assert_true(style.bold())
    assert_true(style.has(GHOSTTY_STYLE_FLAG_BOLD))
    assert_false(style.italic())
    assert_equal(style.fg_color.palette().value(), 1)
    assert_false(style.bg_color.is_set())
    assert_false(style.is_default())
    assert_true(styled.cell().has_styling())
    var plain = GridRef(term, Point.active(1, 0)).style()
    assert_true(plain.is_default())
    assert_true(plain == GhosttyStyle.default())


def test_style_rgb_underline_and_flags() raises -> None:
    var term = Terminal(cols=10, rows=3)
    term.write("\x1b[38;2;10;20;30;4:3;7;9mX")
    var style = GridRef(term, Point.active(0, 0)).style()
    assert_equal(style.fg_color.rgb().value(), GhosttyColorRgb(10, 20, 30))
    assert_false(style.fg_color.palette())
    assert_equal(style.underline(), GHOSTTY_SGR_UNDERLINE_CURLY)
    assert_true(style.inverse())
    assert_true(style.strikethrough())
    assert_false(style.bold())
    assert_equal(GhosttyStyle.default().underline(), GHOSTTY_SGR_UNDERLINE_NONE)


def test_grapheme_cluster() raises -> None:
    var term = Terminal(cols=10, rows=3)
    term.write("éx")
    var cell_ref = GridRef(term, Point.active(0, 0))
    var codepoints = cell_ref.codepoints()
    assert_equal(len(codepoints), 2)
    assert_equal(codepoints[0], 0x65)
    assert_equal(codepoints[1], 0x301)
    assert_equal(cell_ref.text(), "é")
    assert_true(cell_ref.row().has_graphemes())
    assert_equal(GridRef(term, Point.active(1, 0)).text(), "x")


def test_long_grapheme_grows_buffer() raises -> None:
    var term = Terminal(cols=10, rows=3)
    # Mode 2027 makes the terminal cluster graphemes, so the ZWJ family is one cell.
    term.write("\x1b[?2027h\U0001F468\u200D\U0001F469\u200D\U0001F467\u200D\U0001F466")
    var cell_ref = GridRef(term, Point.active(0, 0))
    var codepoints = cell_ref.codepoints()
    assert_equal(len(codepoints), 7)
    assert_equal(codepoints[0], 0x1F468)
    assert_equal(codepoints[6], 0x1F466)
    assert_equal(cell_ref.text(), "\U0001F468\u200D\U0001F469\u200D\U0001F467\u200D\U0001F466")


def test_wide_character() raises -> None:
    var term = Terminal(cols=10, rows=3)
    term.write("中a")
    assert_equal(GridRef(term, Point.active(0, 0)).cell().wide(), GHOSTTY_CELL_WIDE_WIDE)
    var tail = GridRef(term, Point.active(1, 0))
    assert_equal(tail.cell().wide(), GHOSTTY_CELL_WIDE_SPACER_TAIL)
    assert_equal(tail.text(), "")
    assert_equal(GridRef(term, Point.active(2, 0)).text(), "a")


def test_hyperlink() raises -> None:
    var term = Terminal(cols=20, rows=3)
    term.write("\x1b]8;;https://example.com/a\x1b\\link\x1b]8;;\x1b\\ no")
    var linked = GridRef(term, Point.active(2, 0))
    assert_true(linked.cell().has_hyperlink())
    assert_equal(linked.hyperlink(), "https://example.com/a")
    assert_true(linked.row().has_hyperlink())
    var plain = GridRef(term, Point.active(6, 0))
    assert_false(plain.cell().has_hyperlink())
    assert_equal(plain.hyperlink(), "")


def test_long_hyperlink_grows_buffer() raises -> None:
    var uri = String("https://example.com/") + String("x") * 300
    var term = Terminal(cols=20, rows=3)
    term.write(String(t"\x1b]8;;{uri}\x1b\\L\x1b]8;;\x1b\\"))
    assert_equal(GridRef(term, Point.active(0, 0)).hyperlink(), uri)


def test_coordinate_systems() raises -> None:
    var term = _five_lines()
    assert_equal(GridRef(term, Point.active(0, 0)).text(), "c")
    assert_equal(GridRef(term, Point.viewport(0, 2)).text(), "e")
    assert_equal(GridRef(term, Point.screen(0, 4)).text(), "e")
    assert_equal(GridRef(term, Point.history(0, 0)).text(), "a")
    assert_equal(GridRef(term, Point.history(0, 1)).text(), "b")


def test_point_from_grid_ref() raises -> None:
    var term = _five_lines()
    var active = GridRef(term, Point.active(0, 1))
    assert_equal(active.point().value(), Point.active(0, 1))
    assert_equal(active.point(GHOSTTY_POINT_TAG_SCREEN).value(), Point.screen(0, 3))
    var old = GridRef(term, Point.history(0, 1))
    assert_false(old.point())
    assert_equal(old.point(GHOSTTY_POINT_TAG_SCREEN).value(), Point.screen(0, 1))


def test_row_wrap_flags() raises -> None:
    var term = Terminal(cols=5, rows=3)
    term.write("abcdefg")
    var first = GridRef(term, Point.active(0, 0)).row()
    var second = GridRef(term, Point.active(0, 1)).row()
    assert_true(first.wrapped())
    assert_false(first.wrap_continuation())
    assert_false(second.wrapped())
    assert_true(second.wrap_continuation())
    assert_equal(GridRef(term, Point.active(1, 1)).text(), "g")


def test_semantic_prompt_marks() raises -> None:
    var term = Terminal(cols=20, rows=4)
    term.write("\x1b]133;A\x07$ \x1b]133;B\x07ls\r\n\x1b]133;C\x07out\r\n")
    assert_equal(GridRef(term, Point.active(0, 0)).row().semantic_prompt(), GHOSTTY_ROW_SEMANTIC_PROMPT)
    assert_equal(GridRef(term, Point.active(0, 1)).row().semantic_prompt(), GHOSTTY_ROW_SEMANTIC_NONE)
    assert_equal(GridRef(term, Point.active(2, 0)).cell().semantic_content(), GHOSTTY_CELL_SEMANTIC_INPUT)
    assert_equal(GridRef(term, Point.active(0, 1)).cell().semantic_content(), GHOSTTY_CELL_SEMANTIC_OUTPUT)


def test_background_only_cells() raises -> None:
    var term = Terminal(cols=10, rows=3)
    # Erasing with a background color set leaves cells that hold only that color.
    term.write("\x1b[41m\x1b[2K\r\n\x1b[48;2;1;2;3m\x1b[2K")
    var palette = GridRef(term, Point.active(3, 0)).cell()
    assert_equal(palette.content_tag(), GHOSTTY_CELL_CONTENT_BG_COLOR_PALETTE)
    assert_equal(palette.background_palette().value(), 1)
    assert_false(palette.background_rgb())
    assert_false(palette.has_text())
    var rgb = GridRef(term, Point.active(3, 1)).cell()
    assert_equal(rgb.content_tag(), GHOSTTY_CELL_CONTENT_BG_COLOR_RGB)
    assert_equal(rgb.background_rgb().value(), GhosttyColorRgb(1, 2, 3))
    assert_false(rgb.background_palette())


def test_cell_is_a_plain_value() raises -> None:
    var term = Terminal(cols=10, rows=3)
    term.write("q")
    var cell = GridRef(term, Point.active(0, 0)).cell()
    term.reset()
    assert_equal(cell.codepoint(), UInt32(ord("q")))
    assert_true(cell == Cell(cell.raw))


def test_tracked_grid_ref_follows_scrolling() raises -> None:
    var term = Terminal(cols=10, rows=3)
    term.write("top")
    var tracked = TrackedGridRef(term, Point.active(0, 0))
    assert_true(tracked.has_value())
    assert_equal(tracked.point().value(), Point.active(0, 0))
    term.write("\r\n\r\n\r\n")
    # The row scrolled into history: it has no active position any more.
    assert_false(tracked.point())
    assert_equal(tracked.point(GHOSTTY_POINT_TAG_SCREEN).value(), Point.screen(0, 0))
    assert_equal(tracked.point(GHOSTTY_POINT_TAG_HISTORY).value(), Point.history(0, 0))
    assert_equal(tracked.snapshot().value().text(), "t")


def test_tracked_grid_ref_set() raises -> None:
    var term = Terminal(cols=10, rows=3)
    term.write("ab")
    var tracked = TrackedGridRef(term, Point.active(0, 0))
    tracked.set(Point.active(1, 0))
    assert_equal(tracked.point().value(), Point.active(1, 0))
    assert_equal(tracked.snapshot().value().text(), "b")
    with assert_raises():
        tracked.set(Point.active(50, 0))


def main() raises -> None:
    run_suite(TestSuite.discover_tests[__functions_in_module()]())
