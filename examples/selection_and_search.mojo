"""Inspect a cell, select with clicks and a drag, and run a find bar over scrollback."""

from libghostty_mojo import (
    GridRef,
    Point,
    Search,
    SelectionGesture,
    SelectionGestureEvent,
    Terminal,
    active_selection,
    select_output,
)
from libghostty_mojo.ghostty.screen import GHOSTTY_POINT_TAG_SCREEN
from libghostty_mojo.ghostty.selection import (
    GHOSTTY_SELECTION_GESTURE_EVENT_TYPE_DRAG,
    GHOSTTY_SELECTION_GESTURE_EVENT_TYPE_PRESS,
    GHOSTTY_SELECTION_GESTURE_EVENT_TYPE_RELEASE,
)

comptime CELL_W = 10
"""Cell width in pixels for the pretend window."""
comptime CELL_H = 20
"""Cell height in pixels."""


def click(mut gesture: SelectionGesture, terminal: Terminal, x: Int, y: Int, time_ms: Int) raises -> String:
    """Press and release at a cell, returning what the press selected."""
    var press = SelectionGestureEvent(GHOSTTY_SELECTION_GESTURE_EVENT_TYPE_PRESS)
    press.set_grid_ref(GridRef(terminal, Point.active(x, y)))
    press.set_position(Float64(x * CELL_W + 5), Float64(y * CELL_H + 10))
    press.set_time_ns(UInt64(time_ms) * 1_000_000)
    press.set_repeat_interval_ns(500_000_000)
    press.set_repeat_distance(4.0)
    var selected = gesture.apply(press)
    var release = SelectionGestureEvent(GHOSTTY_SELECTION_GESTURE_EVENT_TYPE_RELEASE)
    release.set_grid_ref(GridRef(terminal, Point.active(x, y)))
    _ = gesture.apply(release)
    if not selected:
        return "(nothing)"
    return repr(selected.value().text())


def main() raises:
    var term = Terminal(cols=40, rows=4)
    # A shell session with OSC 133 prompt marks, so command output can be selected.
    for i in range(6):
        term.write("\x1b]133;A\x07$ \x1b]133;B\x07make\r\n\x1b]133;C\x07")
        term.write(String(t"\x1b[1;31merror\x1b[0m: build {i} failed\r\n"))
        term.write("\x1b]133;D;1\x07")
    term.write("\x1b]133;A\x07$ ")

    print("--- the cell under the mouse ---")
    var cell = GridRef(term, Point.active(0, 2))
    var style = cell.style()
    print("text:", repr(cell.text()), " bold:", style.bold(), " fg palette:", style.fg_color.palette().value())
    print("screen row:", cell.point(GHOSTTY_POINT_TAG_SCREEN).value().y, "of", term.total_rows())

    print("\n--- clicks on row 2 ---")
    var gesture = SelectionGesture(term)
    print("single:", click(gesture, term, 9, 2, 1000))
    print("double:", click(gesture, term, 9, 2, 1100))
    print("triple:", click(gesture, term, 9, 2, 1200))

    print("\n--- drag from row 1 to row 2 ---")
    gesture.reset()
    _ = click(gesture, term, 2, 1, 5000)
    var drag = SelectionGestureEvent(GHOSTTY_SELECTION_GESTURE_EVENT_TYPE_DRAG)
    drag.set_geometry(columns=40, cell_width=CELL_W, padding_left=0, screen_height=4 * CELL_H)
    drag.set_grid_ref(GridRef(term, Point.active(4, 2)))
    drag.set_position(48.0, 50.0)
    var dragged = gesture.apply(drag).value()
    dragged.set_active()
    print("selected:", repr(active_selection(term).value().text()))

    print("\n--- copy the output of the command on row 2 ---")
    print(repr(select_output(term, Point.active(0, 2)).value().text()))

    print("\n--- find bar ---")
    var search = Search(term)
    search.set_needle("error")
    search.run()
    for _ in range(3):
        _ = search.select_next()
        var found = search.selected_match().value()
        var row = found.start().point(GHOSTTY_POINT_TAG_SCREEN).value().y
        print(t"match {search.selected_index().value() + 1} of {search.total_matches()} on screen row {row}")
    print("viewport scrolled into history:", not term.viewport_active())
