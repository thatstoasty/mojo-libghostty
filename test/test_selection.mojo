from ghoul.ghostty.selection import (
    GHOSTTY_SELECTION_ADJUST_END_OF_LINE,
    GHOSTTY_SELECTION_GESTURE_AUTOSCROLL_NONE,
    GHOSTTY_SELECTION_GESTURE_AUTOSCROLL_UP,
    GHOSTTY_SELECTION_GESTURE_BEHAVIOR_CELL,
    GHOSTTY_SELECTION_GESTURE_BEHAVIOR_LINE,
    GHOSTTY_SELECTION_GESTURE_BEHAVIOR_WORD,
    GHOSTTY_SELECTION_GESTURE_EVENT_OPT_BEHAVIORS,
    GHOSTTY_SELECTION_GESTURE_EVENT_TYPE_DRAG,
    GHOSTTY_SELECTION_GESTURE_EVENT_TYPE_PRESS,
    GHOSTTY_SELECTION_GESTURE_EVENT_TYPE_RELEASE,
    GHOSTTY_SELECTION_ORDER_FORWARD,
    GHOSTTY_SELECTION_ORDER_REVERSE,
)
from ghoul.ghostty.terminal import GHOSTTY_FORMATTER_FORMAT_PLAIN
from harness import run_suite
from std.testing import TestSuite, assert_equal, assert_false, assert_raises, assert_true

from ghoul import (
    GridRef,
    Point,
    Selection,
    SelectionGesture,
    SelectionGestureEvent,
    Terminal,
    active_selection,
    clear_selection,
    select_all,
    select_line,
    select_output,
    select_word,
    select_word_between,
)


comptime _TEXT = "hello world-foo bar\r\nsecond line here"
"""Two rows on a 20-column terminal."""


def _term() raises -> Terminal:
    var term = Terminal(cols=20, rows=4)
    term.write(_TEXT)
    return term^


# --- Making selections ---


def test_select_word_default_boundaries() raises -> None:
    var term = _term()
    # '-' is not one of Ghostty's default word boundaries; space is.
    var word = select_word(term, Point.active(7, 0)).value()
    assert_equal(word.text(), "world-foo")
    assert_equal(word.start().point().value(), Point.active(6, 0))
    assert_equal(word.end().point().value(), Point.active(14, 0))
    assert_false(word.is_rectangle())


def test_select_word_custom_boundary() raises -> None:
    var term = _term()
    # With only '-' as a boundary, the space no longer splits words.
    assert_equal(select_word(term, Point.active(7, 0), boundary=String("-")).value().text(), "hello world")
    assert_equal(select_word(term, Point.active(12, 0), boundary=String("-")).value().text(), "foo bar")


def test_select_word_on_empty_cell() raises -> None:
    var term = _term()
    assert_false(select_word(term, Point.active(19, 3)))


def test_select_word_between() raises -> None:
    var term = _term()
    var word = select_word_between(term, Point.active(0, 0), Point.active(5, 0)).value()
    assert_equal(word.text(), "hello")


def test_select_line_trims_whitespace() raises -> None:
    var term = Terminal(cols=12, rows=2)
    term.write("  padded  x")
    var line = select_line(term, Point.active(4, 0)).value()
    assert_equal(line.start().point().value(), Point.active(2, 0))
    assert_equal(line.end().point().value(), Point.active(10, 0))
    assert_equal(line.text(), "padded  x")


def test_select_line_joins_soft_wrap() raises -> None:
    var term = Terminal(cols=5, rows=3)
    term.write("abcdefg")
    var line = select_line(term, Point.active(1, 1)).value()
    assert_equal(line.start().point().value(), Point.active(0, 0))
    assert_equal(line.end().point().value(), Point.active(1, 1))


def test_select_all() raises -> None:
    var term = _term()
    assert_equal(select_all(term).value().text(), "hello world-foo bar\nsecond line here")
    var empty = Terminal(cols=5, rows=2)
    assert_false(select_all(empty))


def test_select_output_uses_prompt_marks() raises -> None:
    var term = Terminal(cols=20, rows=6)
    term.write("\x1b]133;A\x07$ \x1b]133;B\x07ls\r\n\x1b]133;C\x07file1\r\nfile2\r\n\x1b]133;D;0\x07\x1b]133;A\x07$ ")
    assert_equal(select_output(term, Point.active(1, 1)).value().text(), "file1\nfile2")
    assert_false(select_output(term, Point.active(0, 0)))


def test_select_out_of_bounds_raises() raises -> None:
    var term = _term()
    with assert_raises(contains="outside the terminal"):
        _ = select_word(term, Point.active(25, 0))


# --- Working with selections ---


def test_range_keeps_direction() raises -> None:
    var term = _term()
    var backward = Selection(term, Point.active(4, 1), Point.active(1, 0))
    assert_equal(backward.order(), GHOSTTY_SELECTION_ORDER_REVERSE)
    assert_equal(backward.text(), "ello world-foo bar\nsecon")
    var forward = backward.ordered()
    assert_equal(forward.order(), GHOSTTY_SELECTION_ORDER_FORWARD)
    assert_equal(forward.start().point().value(), Point.active(1, 0))
    assert_equal(forward.end().point().value(), Point.active(4, 1))
    assert_true(forward.same_as(backward.ordered(GHOSTTY_SELECTION_ORDER_FORWARD)))


def test_rectangle_selection() raises -> None:
    var term = _term()
    var block = Selection(term, Point.active(1, 0), Point.active(3, 1), rectangle=True)
    assert_true(block.is_rectangle())
    assert_equal(block.text(), "ell\neco")
    assert_false(block.contains(Point.active(10, 0)))


def test_contains() raises -> None:
    var term = _term()
    var range = Selection(term, Point.active(1, 0), Point.active(4, 1))
    assert_true(range.contains(Point.active(1, 0)))
    assert_true(range.contains(Point.active(19, 0)))
    assert_true(range.contains(Point.active(4, 1)))
    assert_false(range.contains(Point.active(0, 0)))
    assert_false(range.contains(Point.active(5, 1)))


def test_same_as() raises -> None:
    var term = _term()
    var a = Selection(term, Point.active(0, 0), Point.active(4, 0))
    var b = select_word(term, Point.active(2, 0)).value()
    assert_true(a.same_as(b))
    assert_false(a.same_as(Selection(term, Point.active(0, 0), Point.active(4, 0), rectangle=True)))


def test_adjust() raises -> None:
    var term = _term()
    var word = select_word(term, Point.active(7, 0)).value()
    word.adjust(GHOSTTY_SELECTION_ADJUST_END_OF_LINE)
    assert_equal(word.text(), "world-foo bar")


def test_active_selection_round_trip() raises -> None:
    var term = _term()
    assert_false(active_selection(term))
    var word = select_word(term, Point.active(7, 0)).value()
    word.set_active()
    var active = active_selection(term).value()
    assert_true(active.same_as(word))
    assert_equal(active.text(), "world-foo")
    clear_selection(term)
    assert_false(active_selection(term))


def test_formatter_selection() raises -> None:
    var term = _term()
    var word = select_word(term, Point.active(0, 1)).value()
    var formatter = term.formatter()
    formatter.set_format(GHOSTTY_FORMATTER_FORMAT_PLAIN)
    formatter.set_selection(word.raw)
    assert_equal(formatter.format(), "second")
    formatter.clear_selection()
    assert_equal(formatter.format(), "hello world-foo bar\nsecond line here")


# --- Gestures ---


def _press(
    mut gesture: SelectionGesture, x: Int, y: Int, time_ns: UInt64
) raises -> Optional[Selection[gesture.origin]]:
    var event = SelectionGestureEvent(GHOSTTY_SELECTION_GESTURE_EVENT_TYPE_PRESS)
    event.set_grid_ref(GridRef(gesture._terminal[], Point.active(x, y)))
    event.set_time_ns(time_ns)
    event.set_repeat_interval_ns(500_000_000)
    event.set_repeat_distance(4.0)
    event.set_position(Float64(x * 10 + 5), Float64(y * 20 + 10))
    return gesture.apply(event)


def _release(mut gesture: SelectionGesture, x: Int, y: Int) raises -> Bool:
    var event = SelectionGestureEvent(GHOSTTY_SELECTION_GESTURE_EVENT_TYPE_RELEASE)
    event.set_grid_ref(GridRef(gesture._terminal[], Point.active(x, y)))
    return Bool(gesture.apply(event))


def test_gesture_click_counts() raises -> None:
    var term = _term()
    var gesture = SelectionGesture(term)
    assert_equal(gesture.click_count(), 0)
    assert_false(gesture.anchor())
    # A single click selects nothing until it drags.
    assert_false(_press(gesture, 7, 0, 1_000_000))
    assert_equal(gesture.click_count(), 1)
    assert_equal(gesture.behavior(), GHOSTTY_SELECTION_GESTURE_BEHAVIOR_CELL)
    assert_equal(gesture.anchor().value().point().value(), Point.active(7, 0))
    assert_false(_release(gesture, 7, 0))
    # Clicks 100 ms apart on the same spot: double selects a word, triple a line.
    assert_equal(_press(gesture, 7, 0, 101_000_000).value().text(), "world-foo")
    assert_equal(gesture.click_count(), 2)
    assert_equal(gesture.behavior(), GHOSTTY_SELECTION_GESTURE_BEHAVIOR_WORD)
    _ = _release(gesture, 7, 0)
    assert_equal(_press(gesture, 7, 0, 201_000_000).value().text(), "hello world-foo bar")
    assert_equal(gesture.click_count(), 3)
    assert_equal(gesture.behavior(), GHOSTTY_SELECTION_GESTURE_BEHAVIOR_LINE)
    gesture.reset()
    assert_equal(gesture.click_count(), 0)


def test_gesture_slow_clicks_stay_single() raises -> None:
    var term = _term()
    var gesture = SelectionGesture(term)
    _ = _press(gesture, 7, 0, 1_000_000)
    _ = _release(gesture, 7, 0)
    # One second later is past the 500 ms repeat interval.
    assert_false(_press(gesture, 7, 0, 1_001_000_000))
    assert_equal(gesture.click_count(), 1)


def test_gesture_drag() raises -> None:
    var term = _term()
    var gesture = SelectionGesture(term)
    _ = _press(gesture, 1, 0, 1_000_000)
    var drag = SelectionGestureEvent(GHOSTTY_SELECTION_GESTURE_EVENT_TYPE_DRAG)
    drag.set_geometry(columns=20, cell_width=10, padding_left=0, screen_height=80)
    drag.set_grid_ref(GridRef(term, Point.active(4, 1)))
    # Cell 4 spans x 40-50. A forward drag includes it only past its midpoint.
    drag.set_position(42.0, 30.0)
    assert_equal(gesture.apply(drag).value().text(), "ello world-foo bar\nseco")
    drag.set_position(48.0, 30.0)
    var range = gesture.apply(drag).value()
    assert_equal(range.text(), "ello world-foo bar\nsecon")
    assert_true(gesture.dragged())
    assert_equal(gesture.autoscroll(), GHOSTTY_SELECTION_GESTURE_AUTOSCROLL_NONE)
    drag.set_rectangle(True)
    var block = gesture.apply(drag).value()
    assert_true(block.is_rectangle())
    assert_equal(block.text(), "ello\necon")
    # Dragging above the surface asks for autoscroll up.
    drag.set_position(48.0, -5.0)
    _ = gesture.apply(drag)
    assert_equal(gesture.autoscroll(), GHOSTTY_SELECTION_GESTURE_AUTOSCROLL_UP)


def test_gesture_drag_needs_geometry() raises -> None:
    var term = _term()
    var gesture = SelectionGesture(term)
    _ = _press(gesture, 1, 0, 1_000_000)
    var drag = SelectionGestureEvent(GHOSTTY_SELECTION_GESTURE_EVENT_TYPE_DRAG)
    drag.set_grid_ref(GridRef(term, Point.active(4, 1)))
    with assert_raises(contains="invalid value"):
        _ = gesture.apply(drag)


def test_gesture_behaviors_and_boundary() raises -> None:
    var term = _term()
    var gesture = SelectionGesture(term)
    var press = SelectionGestureEvent(GHOSTTY_SELECTION_GESTURE_EVENT_TYPE_PRESS)
    press.set_grid_ref(GridRef(term, Point.active(7, 0)))
    press.set_behaviors(
        GHOSTTY_SELECTION_GESTURE_BEHAVIOR_WORD,
        GHOSTTY_SELECTION_GESTURE_BEHAVIOR_LINE,
        GHOSTTY_SELECTION_GESTURE_BEHAVIOR_LINE,
    )
    press.set_word_boundary(" -")
    assert_equal(gesture.apply(press).value().text(), "world")
    press.clear(GHOSTTY_SELECTION_GESTURE_EVENT_OPT_BEHAVIORS)
    gesture.reset()
    assert_false(gesture.apply(press))


def main() raises -> None:
    run_suite(TestSuite.discover_tests[__functions_in_module()]())
