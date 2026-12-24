from ghoul.ghostty.screen import GHOSTTY_POINT_TAG_SCREEN, GHOSTTY_POINT_TAG_VIEWPORT
from ghoul.ghostty.search import (
    GHOSTTY_SEARCH_SCROLL_IF_NEEDED,
    GHOSTTY_SEARCH_SCROLL_NONE,
    GHOSTTY_SEARCH_STATUS_COMPLETE,
    GHOSTTY_SEARCH_STATUS_FEED_REQUIRED,
    GHOSTTY_SEARCH_STATUS_RUNNING,
)
from harness import run_suite
from std.testing import TestSuite, assert_equal, assert_false, assert_true

from ghoul import Point, Search, Terminal


def _log() raises -> Terminal:
    """A 20x3 terminal with 11 lines: "line N ERROR here" for N in 0-9, then "Error last".

    Rows 0-8 are in scrollback; the screen y of line N is N.
    """
    var term = Terminal(cols=20, rows=3)
    for i in range(10):
        term.write(String(t"line {i} ERROR here\r\n"))
    term.write("Error last")
    return term^


def test_idle_search() raises -> None:
    var term = _log()
    var search = Search(term)
    assert_equal(search.status(), GHOSTTY_SEARCH_STATUS_COMPLETE)
    assert_equal(search.needle(), "")
    assert_equal(search.total_matches(), 0)
    assert_false(search.selected_index())
    assert_false(search.selected_match())
    assert_false(search.select_next())
    assert_equal(len(search.matches()), 0)


def test_needle_starts_search() raises -> None:
    var term = _log()
    var search = Search(term)
    search.set_needle("error")
    assert_equal(search.needle(), "error")
    # Nothing has read the terminal yet.
    assert_equal(search.status(), GHOSTTY_SEARCH_STATUS_FEED_REQUIRED)
    assert_equal(search.total_matches(), 0)


def test_run_finds_matches_in_scrollback() raises -> None:
    var term = _log()
    var search = Search(term)
    # ASCII letters match case-insensitively: ERROR and Error both count.
    search.set_needle("error")
    search.run()
    assert_equal(search.status(), GHOSTTY_SEARCH_STATUS_COMPLETE)
    assert_equal(search.total_matches(), 11)


def test_matches_are_newest_first() raises -> None:
    var term = _log()
    var search = Search(term)
    search.set_needle("error")
    search.run()
    var matches = search.matches()
    assert_equal(len(matches), 11)
    assert_equal(matches[0].text(), "Error")
    assert_equal(matches[0].start().point(GHOSTTY_POINT_TAG_SCREEN).value(), Point.screen(0, 10))
    assert_equal(matches[1].text(), "ERROR")
    assert_equal(matches[1].start().point(GHOSTTY_POINT_TAG_SCREEN).value(), Point.screen(7, 9))
    assert_equal(matches[10].start().point(GHOSTTY_POINT_TAG_SCREEN).value(), Point.screen(7, 0))


def test_many_matches_grow_buffer() raises -> None:
    var term = Terminal(cols=40, rows=5)
    for _ in range(30):
        term.write("x x\r\n")
    var search = Search(term)
    search.set_needle("x")
    search.run()
    assert_equal(search.total_matches(), 60)
    assert_equal(len(search.matches()), 60)


def test_viewport_matches() raises -> None:
    var term = _log()
    var search = Search(term)
    search.set_needle("error")
    search.run()
    var visible = 0
    for found in search.viewport_matches():
        if found.start().point(GHOSTTY_POINT_TAG_VIEWPORT):
            visible += 1
    # The viewport shows lines 8, 9 and "Error last".
    assert_equal(visible, 3)


def test_select_next_and_prev_wrap() raises -> None:
    var term = _log()
    var search = Search(term)
    search.set_needle("error")
    search.run()
    assert_true(search.select_next())
    assert_equal(search.selected_index().value(), 0)
    assert_equal(search.selected_match().value().text(), "Error")
    assert_true(search.select_next())
    assert_equal(search.selected_index().value(), 1)
    assert_true(search.select_prev())
    assert_equal(search.selected_index().value(), 0)
    # Before the newest match, selection wraps to the oldest.
    assert_true(search.select_prev())
    assert_equal(search.selected_index().value(), 10)


def test_selecting_scrolls_viewport() raises -> None:
    var term = _log()
    var search = Search(term)
    search.set_needle("error")
    assert_equal(search.scroll(), GHOSTTY_SEARCH_SCROLL_IF_NEEDED)
    search.run()
    assert_true(search.select_prev())
    assert_false(term.viewport_active())


def test_scroll_none_keeps_viewport() raises -> None:
    var term = _log()
    var search = Search(term)
    search.set_needle("error")
    search.set_scroll(GHOSTTY_SEARCH_SCROLL_NONE)
    assert_equal(search.scroll(), GHOSTTY_SEARCH_SCROLL_NONE)
    search.run()
    assert_true(search.select_prev())
    assert_true(term.viewport_active())


def test_changing_needle_restarts() raises -> None:
    var term = _log()
    var search = Search(term)
    search.set_needle("error")
    search.run()
    search.set_needle("zzz")
    search.run()
    assert_equal(search.total_matches(), 0)
    assert_false(search.select_next())


def test_clear_needle() raises -> None:
    var term = _log()
    var search = Search(term)
    search.set_needle("error")
    search.run()
    search.clear_needle()
    assert_equal(search.needle(), "")
    assert_equal(search.status(), GHOSTTY_SEARCH_STATUS_COMPLETE)
    assert_equal(search.total_matches(), 0)
    search.set_needle("error")
    search.set_needle("")
    assert_equal(search.needle(), "")


def test_manual_feed_and_tick() raises -> None:
    var term = _log()
    var search = Search(term)
    search.set_needle("error")
    var status = search.tick()
    assert_equal(status, GHOSTTY_SEARCH_STATUS_FEED_REQUIRED)
    var feeds = 0
    while status != GHOSTTY_SEARCH_STATUS_COMPLETE:
        if status == GHOSTTY_SEARCH_STATUS_FEED_REQUIRED:
            search.feed()
            feeds += 1
        status = search.tick()
        assert_true(feeds < 100)
    assert_equal(search.total_matches(), 11)
    _ = GHOSTTY_SEARCH_STATUS_RUNNING


def test_new_output_needs_a_feed() raises -> None:
    var term = _log()
    var search = Search(term)
    search.set_needle("error")
    search.run()
    term.write("\r\nanother error")
    assert_equal(search.total_matches(), 11)
    search.run()
    assert_equal(search.total_matches(), 12)


def main() raises -> None:
    run_suite(TestSuite.discover_tests[__functions_in_module()]())
