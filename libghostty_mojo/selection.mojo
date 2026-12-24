"""Select terminal content: by word, line, command output or range, and from mouse gestures."""

from std.ffi import c_size_t

from libghostty_mojo.allocator import CustomAllocator, _handle
from libghostty_mojo._ptr import _void
from libghostty_mojo.ghostty.selection import (
    _codepoint_ptr,
    ghostty_selection_gesture_event,
    ghostty_selection_gesture_event_free,
    ghostty_selection_gesture_event_new,
    ghostty_selection_gesture_event_set,
    ghostty_selection_gesture_free,
    ghostty_selection_gesture_get,
    ghostty_selection_gesture_new,
    ghostty_selection_gesture_reset,
    ghostty_terminal_select_all,
    ghostty_terminal_select_line,
    ghostty_terminal_select_output,
    ghostty_terminal_select_word,
    ghostty_terminal_select_word_between,
    ghostty_terminal_selection_adjust,
    ghostty_terminal_selection_contains,
    ghostty_terminal_selection_equal,
    ghostty_terminal_selection_order,
    ghostty_terminal_selection_ordered,
)
from libghostty_mojo.ghostty.terminal import ghostty_terminal_set
from libghostty_mojo.ghostty.types import _NULL
from libghostty_mojo.ghostty.types import _check
from libghostty_mojo.ghostty.screen import GhosttyGridRef, GhosttyPointCoordinate
from libghostty_mojo.ghostty.selection import (
    GHOSTTY_SELECTION_GESTURE_DATA_ANCHOR,
    GHOSTTY_SELECTION_GESTURE_DATA_AUTOSCROLL,
    GHOSTTY_SELECTION_GESTURE_DATA_BEHAVIOR,
    GHOSTTY_SELECTION_GESTURE_DATA_CLICK_COUNT,
    GHOSTTY_SELECTION_GESTURE_DATA_DRAGGED,
    GHOSTTY_SELECTION_GESTURE_EVENT_OPT_BEHAVIORS,
    GHOSTTY_SELECTION_GESTURE_EVENT_OPT_GEOMETRY,
    GHOSTTY_SELECTION_GESTURE_EVENT_OPT_POSITION,
    GHOSTTY_SELECTION_GESTURE_EVENT_OPT_RECTANGLE,
    GHOSTTY_SELECTION_GESTURE_EVENT_OPT_REF,
    GHOSTTY_SELECTION_GESTURE_EVENT_OPT_REPEAT_DISTANCE,
    GHOSTTY_SELECTION_GESTURE_EVENT_OPT_REPEAT_INTERVAL_NS,
    GHOSTTY_SELECTION_GESTURE_EVENT_OPT_TIME_NS,
    GHOSTTY_SELECTION_GESTURE_EVENT_OPT_VIEWPORT,
    GHOSTTY_SELECTION_GESTURE_EVENT_OPT_WORD_BOUNDARY_CODEPOINTS,
    GHOSTTY_SELECTION_ORDER_FORWARD,
    GhosttyCodepoints,
    GhosttySelection,
    GhosttySelectionAdjust,
    GhosttySelectionGesture,
    GhosttySelectionGestureAutoscroll,
    GhosttySelectionGestureBehavior,
    GhosttySelectionGestureBehaviors,
    GhosttySelectionGestureData,
    GhosttySelectionGestureEvent,
    GhosttySelectionGestureEventOption,
    GhosttySelectionGestureEventType,
    GhosttySelectionGestureGeometry,
    GhosttySelectionOrder,
    GhosttySurfacePosition,
    GhosttyTerminalSelectLineOptions,
    GhosttyTerminalSelectWordBetweenOptions,
    GhosttyTerminalSelectWordOptions,
)
from libghostty_mojo.ghostty.terminal import (
    GHOSTTY_FORMATTER_FORMAT_PLAIN,
    GHOSTTY_TERMINAL_DATA_SELECTION,
    GHOSTTY_TERMINAL_OPT_SELECTION,
    GhosttyFormatterFormat,
)
from libghostty_mojo.ghostty.types import GHOSTTY_NO_VALUE, GhosttyResult
from libghostty_mojo.screen import GridRef, Point
from libghostty_mojo.terminal import Terminal


def _codepoints(text: StringSpan) -> List[UInt32]:
    """Split text into Unicode scalar values.

    Args:
        text: The text.

    Returns:
        One value per codepoint.
    """
    var out = List[UInt32]()
    for codepoint in text.codepoints():
        out.append(UInt32(codepoint.to_u32()))
    return out^


@fieldwise_init
struct Selection[origin: ImmOrigin](TrivialRegisterPassable):
    """A range of a terminal's cells between two ends, both included.

    Like a `GridRef`, a selection is a snapshot that is only valid until the
    next call that changes the terminal. Making a selection does not show
    it: call `set_active` for that.

    ```mojo
    from libghostty_mojo import Point, Terminal, select_word

    def main() raises:
        var term = Terminal(cols=80, rows=24)
        term.write("hello world")
        var word = select_word(term, Point.active(7, 0))
        if word:
            print(word.value().text())   # world
    ```

    Parameters:
        origin: The origin of the `Terminal` this selection is in.
    """

    var _terminal: Pointer[Terminal, Self.origin]
    """Keeps the terminal alive while the selection exists."""
    var raw: GhosttySelection
    """The C selection."""

    def __init__(
        out self, ref[Self.origin] terminal: Terminal, start: Point, end: Point, rectangle: Bool = False
    ) raises:
        """Select the cells from one point to another.

        Args:
            terminal: The terminal.
            start: The first cell. It may come after `end`.
            end: The last cell.
            rectangle: Whether to select a rectangular block with `start`
                and `end` at opposite corners, rather than running text.

        Raises:
            Error: If either point is outside the terminal.
        """
        var first = GridRef(terminal, start)
        var last = GridRef(terminal, end)
        self._terminal = Pointer(to=terminal)
        self.raw = GhosttySelection.of(first.raw, last.raw, rectangle)

    def start(self) -> GridRef[Self.origin]:
        """Get the cell where the selection starts.

        Returns:
            The cell. It comes after `end` if the user selected backward.
        """
        return GridRef[Self.origin](self._terminal, self.raw.start)

    def end(self) -> GridRef[Self.origin]:
        """Get the cell where the selection ends.

        Returns:
            The cell.
        """
        return GridRef[Self.origin](self._terminal, self.raw.end)

    def is_rectangle(self) -> Bool:
        """Whether this is a rectangular block selection.

        Returns:
            True for a block, False for running text.
        """
        return self.raw.rectangle != 0

    def order(self) raises -> GhosttySelectionOrder:
        """Get the order of the selection's ends.

        Returns:
            One of the `GHOSTTY_SELECTION_ORDER_*` constants.

        Raises:
            Error: If the order could not be read.
        """
        var raw = self.raw
        var out = GhosttySelectionOrder(0)
        var code = ghostty_terminal_selection_order(self._terminal[].unsafe_ptr(), Pointer(to=raw), Pointer(to=out))
        _check(code, "ghostty_terminal_selection_order")
        return out

    def ordered(self, desired: GhosttySelectionOrder = GHOSTTY_SELECTION_ORDER_FORWARD) raises -> Self:
        """Get a copy with the ends in the requested order.

        Args:
            desired: `GHOSTTY_SELECTION_ORDER_FORWARD` for top-left first, or
                `GHOSTTY_SELECTION_ORDER_REVERSE` for bottom-right first.

        Returns:
            The reordered selection.

        Raises:
            Error: If the order is invalid.
        """
        var raw = self.raw
        var out = GhosttySelection.zero()
        var code = ghostty_terminal_selection_ordered(
            self._terminal[].unsafe_ptr(), Pointer(to=raw), desired, Pointer(to=out)
        )
        _check(code, "ghostty_terminal_selection_ordered")
        return Self(self._terminal, out)

    def contains(self, point: Point) raises -> Bool:
        """Whether a cell is inside the selection.

        Args:
            point: The cell.

        Returns:
            True if it is selected.

        Raises:
            Error: If the point is invalid.
        """
        var raw = self.raw
        var out = UInt8(0)
        var code = ghostty_terminal_selection_contains(
            self._terminal[].unsafe_ptr(), Pointer(to=raw), point._c(), Pointer(to=out)
        )
        _check(code, "ghostty_terminal_selection_contains")
        return out != 0

    def same_as(self, other: Selection) raises -> Bool:
        """Whether two selections cover the same cells the same way.

        Args:
            other: The other selection, from the same terminal.

        Returns:
            True if both ends and the rectangle flag match.

        Raises:
            Error: If the comparison failed.
        """
        var a = self.raw
        var b = other.raw
        var out = UInt8(0)
        var code = ghostty_terminal_selection_equal(
            self._terminal[].unsafe_ptr(), Pointer(to=a), Pointer(to=b), Pointer(to=out)
        )
        _check(code, "ghostty_terminal_selection_equal")
        return out != 0

    def adjust(mut self, adjustment: GhosttySelectionAdjust) raises:
        """Move the selection's logical end, as keyboard selection does.

        Args:
            adjustment: One of the `GHOSTTY_SELECTION_ADJUST_*` constants.

        Raises:
            Error: If the adjustment is invalid.
        """
        var raw = self.raw
        var code = ghostty_terminal_selection_adjust(self._terminal[].unsafe_ptr(), Pointer(to=raw), adjustment)
        _check(code, "ghostty_terminal_selection_adjust")
        self.raw = raw

    def text(self, format: GhosttyFormatterFormat = GHOSTTY_FORMATTER_FORMAT_PLAIN) raises -> String:
        """Get the selected content, as for copying to the clipboard.

        Args:
            format: One of the `GHOSTTY_FORMATTER_FORMAT_*` constants.

        Returns:
            The content. Plain text has trailing spaces trimmed.

        Raises:
            Error: If formatting failed.
        """
        var formatter = self._terminal[].formatter()
        formatter.set_format(format)
        formatter.set_selection(self.raw)
        return formatter.format()

    def set_active(self) raises:
        """Make this the terminal's active selection, the one a renderer highlights.

        The terminal keeps its own tracked copy, so it follows the content
        as the terminal changes.

        Raises:
            Error: If the selection is invalid.
        """
        var raw = self.raw
        # `_ptr`, not `unsafe_ptr()`: C changes the terminal, but it is only borrowed immutably here.
        var code = ghostty_terminal_set(self._terminal[]._ptr, GHOSTTY_TERMINAL_OPT_SELECTION, Optional(_void(raw)))
        _check(code, "ghostty_terminal_set")


def _select_result[
    o: ImmOrigin, //
](ref[o] terminal: Terminal, code: GhosttyResult, raw: GhosttySelection, operation: StaticString) raises -> Optional[
    Selection[o]
]:
    """Turn the result of a select call into an optional selection.

    Parameters:
        o: The origin of the terminal.

    Args:
        terminal: The terminal.
        code: The result code.
        raw: The selection the call wrote.
        operation: The C function name, for errors.

    Returns:
        The selection, or `None` for `GHOSTTY_NO_VALUE`.

    Raises:
        Error: For any other failure.
    """
    if code == GHOSTTY_NO_VALUE:
        return None
    _check(code, operation)
    return Selection[o](Pointer(to=terminal), raw)


def select_word[
    o: ImmOrigin, //
](ref[o] terminal: Terminal, at: Point, boundary: Optional[String] = None) raises -> Optional[Selection[o]]:
    """Select the word under a cell, as a double click does.

    Parameters:
        o: The origin of the terminal.

    Args:
        terminal: The terminal.
        at: The cell.
        boundary: Characters that end a word, or `None` for Ghostty's defaults.

    Returns:
        The word, or `None` if there is no word there.

    Raises:
        Error: If the point is outside the terminal.
    """
    var codepoints = _codepoints(boundary.value()) if boundary else List[UInt32]()
    var options = GhosttyTerminalSelectWordOptions.of(GridRef(terminal, at).raw, Span(codepoints))
    var out = GhosttySelection.zero()
    var code = ghostty_terminal_select_word(terminal.unsafe_ptr(), Pointer(to=options), Pointer(to=out))
    return _select_result(terminal, code, out, "ghostty_terminal_select_word")


def select_word_between[
    o: ImmOrigin, //
](ref[o] terminal: Terminal, start: Point, end: Point, boundary: Optional[String] = None) raises -> Optional[
    Selection[o]
]:
    """Select the first word found going from one cell toward another.

    This keeps a double-click drag steady while the pointer is between words.

    Parameters:
        o: The origin of the terminal.

    Args:
        terminal: The terminal.
        start: Where to start looking.
        end: Where to stop looking, inclusive.
        boundary: Characters that end a word, or `None` for Ghostty's defaults.

    Returns:
        The word, or `None` if there is none in the range.

    Raises:
        Error: If a point is outside the terminal.
    """
    var codepoints = _codepoints(boundary.value()) if boundary else List[UInt32]()
    var options = GhosttyTerminalSelectWordBetweenOptions.of(
        GridRef(terminal, start).raw, GridRef(terminal, end).raw, Span(codepoints)
    )
    var out = GhosttySelection.zero()
    var code = ghostty_terminal_select_word_between(terminal.unsafe_ptr(), Pointer(to=options), Pointer(to=out))
    return _select_result(terminal, code, out, "ghostty_terminal_select_word_between")


def select_line[
    o: ImmOrigin, //
](
    ref[o] terminal: Terminal,
    at: Point,
    whitespace: Optional[String] = None,
    stop_at_prompt: Bool = False,
) raises -> Optional[Selection[o]]:
    """Select the line under a cell, as a triple click does. Soft-wrapped rows count as one line.

    Parameters:
        o: The origin of the terminal.

    Args:
        terminal: The terminal.
        at: The cell.
        whitespace: Characters to trim from both ends, or `None` for Ghostty's defaults.
        stop_at_prompt: Whether a change between prompt and output ends the line.

    Returns:
        The line, or `None` if it has nothing to select.

    Raises:
        Error: If the point is outside the terminal.
    """
    var codepoints = _codepoints(whitespace.value()) if whitespace else List[UInt32]()
    var options = GhosttyTerminalSelectLineOptions.of(GridRef(terminal, at).raw, Span(codepoints), stop_at_prompt)
    var out = GhosttySelection.zero()
    var code = ghostty_terminal_select_line(terminal.unsafe_ptr(), Pointer(to=options), Pointer(to=out))
    return _select_result(terminal, code, out, "ghostty_terminal_select_line")


def select_all[o: ImmOrigin, //](ref[o] terminal: Terminal) raises -> Optional[Selection[o]]:
    """Select all selectable content, scrollback included.

    Parameters:
        o: The origin of the terminal.

    Args:
        terminal: The terminal.

    Returns:
        The selection, or `None` if the terminal is empty.

    Raises:
        Error: If the selection failed.
    """
    var out = GhosttySelection.zero()
    var code = ghostty_terminal_select_all(terminal.unsafe_ptr(), Pointer(to=out))
    return _select_result(terminal, code, out, "ghostty_terminal_select_all")


def select_output[o: ImmOrigin, //](ref[o] terminal: Terminal, at: Point) raises -> Optional[Selection[o]]:
    """Select the output of the command under a cell. Needs OSC 133 prompt marks from the shell.

    Parameters:
        o: The origin of the terminal.

    Args:
        terminal: The terminal.
        at: A cell inside the command's output.

    Returns:
        The output, or `None` if the cell is not command output.

    Raises:
        Error: If the point is outside the terminal.
    """
    var grid_ref = GridRef(terminal, at).raw
    var out = GhosttySelection.zero()
    var code = ghostty_terminal_select_output(terminal.unsafe_ptr(), Pointer(to=grid_ref), Pointer(to=out))
    return _select_result(terminal, code, out, "ghostty_terminal_select_output")


def active_selection[o: ImmOrigin, //](ref[o] terminal: Terminal) raises -> Optional[Selection[o]]:
    """Get the terminal's active selection.

    Parameters:
        o: The origin of the terminal.

    Args:
        terminal: The terminal.

    Returns:
        A snapshot of the selection, or `None` if nothing is selected.

    Raises:
        Error: If the read failed.
    """
    var raw = terminal._get(GHOSTTY_TERMINAL_DATA_SELECTION, GhosttySelection.zero())
    if not raw:
        return None
    return Selection[o](Pointer(to=terminal), raw.value())


def clear_selection(mut terminal: Terminal) raises:
    """Clear the terminal's active selection.

    Args:
        terminal: The terminal.

    Raises:
        Error: If the terminal rejected the change.
    """
    terminal.reset_option(GHOSTTY_TERMINAL_OPT_SELECTION)


struct SelectionGestureEvent(Movable):
    """A reusable pointer event to feed a `SelectionGesture`.

    The event type is fixed at creation. Set the options the type needs,
    then pass the event to `SelectionGesture.apply`; options persist, so an
    event can be reused for every drag:

    - press: `set_grid_ref` (required). To detect double and triple clicks,
      also set `set_time_ns`, `set_repeat_interval_ns` and
      `set_repeat_distance`: the interval and distance default to 0, which
      makes every press a single click.
    - release: `set_grid_ref` (optional).
    - drag: `set_grid_ref` and `set_geometry` (required), `set_position`.
    - autoscroll tick: `set_viewport` and `set_geometry` (required).
    - deep press: only `set_word_boundary`.
    """

    var _ptr: GhosttySelectionGestureEvent
    """The underlying event handle."""
    var _allocator: Optional[CustomAllocator]
    """The allocator this object and what it creates use, or None for the library's default. Holding it keeps it alive."""

    def __init__(
        out self, type: GhosttySelectionGestureEventType, *, var allocator: Optional[CustomAllocator] = None
    ) raises:
        """Create an event.

        Args:
            type: One of the `GHOSTTY_SELECTION_GESTURE_EVENT_TYPE_*` constants.
            allocator: The allocator for this object and what it creates, or None for the library's default.

        Raises:
            Error: If the type is invalid or the event could not be created.
        """
        self._ptr = ghostty_selection_gesture_event_new(type, _handle(allocator))
        self._allocator = allocator^

    def __deinit__(deinit self):
        """Free the event."""
        ghostty_selection_gesture_event_free(self.unsafe_ptr())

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

    def _set[T: TrivialRegisterPassable](mut self, option: GhosttySelectionGestureEventOption, value: T) raises:
        """Set an option, passing `value` to C by pointer.

        Parameters:
            T: The C value type documented for `option`.

        Args:
            option: One of the `GHOSTTY_SELECTION_GESTURE_EVENT_OPT_*` constants.
            value: The value. The event copies it.

        Raises:
            Error: If the option or value is invalid for this event.
        """
        var slot = value
        var code = ghostty_selection_gesture_event_set(self.unsafe_ptr(), option, Optional(_void(slot)))
        _check(code, "ghostty_selection_gesture_event_set")

    def clear(mut self, option: GhosttySelectionGestureEventOption) raises:
        """Clear an option, returning it to its default.

        Args:
            option: One of the `GHOSTTY_SELECTION_GESTURE_EVENT_OPT_*` constants.

        Raises:
            Error: If the option is invalid.
        """
        _check(
            ghostty_selection_gesture_event_set(self.unsafe_ptr(), option, _NULL),
            "ghostty_selection_gesture_event_set",
        )

    def set_grid_ref(mut self, cell: GridRef) raises:
        """Set the cell under the pointer.

        Args:
            cell: The cell, valid for the terminal's current state.

        Raises:
            Error: If the event type does not take a cell.
        """
        self._set(GHOSTTY_SELECTION_GESTURE_EVENT_OPT_REF, cell.raw)

    def set_position(mut self, x: Float64, y: Float64) raises:
        """Set the pointer position in surface pixels, from the top-left.

        Args:
            x: X position.
            y: Y position.

        Raises:
            Error: If the event type does not take a position.
        """
        self._set(GHOSTTY_SELECTION_GESTURE_EVENT_OPT_POSITION, GhosttySurfacePosition(x, y))

    def set_repeat_distance(mut self, pixels: Float64) raises:
        """Set how far apart two clicks may be and still count as a double click.

        Args:
            pixels: The distance in pixels.

        Raises:
            Error: If the value is invalid.
        """
        self._set(GHOSTTY_SELECTION_GESTURE_EVENT_OPT_REPEAT_DISTANCE, pixels)

    def set_time_ns(mut self, time_ns: UInt64) raises:
        """Set the event time from a monotonic clock. Without it, every press is a single click.

        Args:
            time_ns: The time in nanoseconds.

        Raises:
            Error: If the value is invalid.
        """
        self._set(GHOSTTY_SELECTION_GESTURE_EVENT_OPT_TIME_NS, time_ns)

    def set_repeat_interval_ns(mut self, interval_ns: UInt64) raises:
        """Set how close in time two clicks must be to count as a double click.

        Args:
            interval_ns: The interval in nanoseconds.

        Raises:
            Error: If the value is invalid.
        """
        self._set(GHOSTTY_SELECTION_GESTURE_EVENT_OPT_REPEAT_INTERVAL_NS, interval_ns)

    def set_word_boundary(mut self, boundary: StringSpan) raises:
        """Set the characters that end a word for word selection.

        Args:
            boundary: The characters. The event copies them.

        Raises:
            Error: If the event type does not take word boundaries.
        """
        var codepoints = _codepoints(boundary)
        var value = GhosttyCodepoints(_codepoint_ptr(Span(codepoints)), c_size_t(len(codepoints)))
        _check(
            ghostty_selection_gesture_event_set(
                self.unsafe_ptr(),
                GHOSTTY_SELECTION_GESTURE_EVENT_OPT_WORD_BOUNDARY_CODEPOINTS,
                Optional(_void(value)),
            ),
            "ghostty_selection_gesture_event_set",
        )

    def set_behaviors(
        mut self,
        single_click: GhosttySelectionGestureBehavior,
        double_click: GhosttySelectionGestureBehavior,
        triple_click: GhosttySelectionGestureBehavior,
    ) raises:
        """Set what each click count selects. The default is cell, word, line.

        Args:
            single_click: One of the `GHOSTTY_SELECTION_GESTURE_BEHAVIOR_*` constants.
            double_click: The behavior for a double click.
            triple_click: The behavior for a triple click.

        Raises:
            Error: If a behavior is invalid.
        """
        self._set(
            GHOSTTY_SELECTION_GESTURE_EVENT_OPT_BEHAVIORS,
            GhosttySelectionGestureBehaviors(single_click, double_click, triple_click),
        )

    def set_rectangle(mut self, rectangle: Bool) raises:
        """Set whether a drag selects a rectangular block, as Alt-drag usually does.

        Args:
            rectangle: True for a block.

        Raises:
            Error: If the event type does not take this option.
        """
        self._set(GHOSTTY_SELECTION_GESTURE_EVENT_OPT_RECTANGLE, UInt8(1) if rectangle else UInt8(0))

    def set_geometry(mut self, columns: Int, cell_width: Int, padding_left: Int, screen_height: Int) raises:
        """Set the display geometry a drag is measured against.

        Args:
            columns: Number of columns drawn. Must be non-zero.
            cell_width: Cell width in pixels. Must be non-zero.
            padding_left: Pixels before the first column.
            screen_height: Surface height in pixels. Must be non-zero.

        Raises:
            Error: If a value is invalid.
        """
        self._set(
            GHOSTTY_SELECTION_GESTURE_EVENT_OPT_GEOMETRY,
            GhosttySelectionGestureGeometry(
                UInt32(columns), UInt32(cell_width), UInt32(padding_left), UInt32(screen_height)
            ),
        )

    def set_viewport(mut self, x: Int, y: Int) raises:
        """Set the viewport cell an autoscroll tick continues the drag at.

        Args:
            x: Column.
            y: Row.

        Raises:
            Error: If the event type does not take a viewport cell.
        """
        self._set(GHOSTTY_SELECTION_GESTURE_EVENT_OPT_VIEWPORT, GhosttyPointCoordinate.of(UInt16(x), UInt32(y)))


struct SelectionGesture[origin: ImmOrigin](Movable):
    """Turns pointer presses, drags and releases into selections.

    It handles click counting (cell, word or line selection), drag
    granularity and autoscroll at the edges. The selections it returns are
    not shown until you call `Selection.set_active`.

    Parameters:
        origin: The origin of the `Terminal` the gesture selects in.
    """

    var _terminal: Pointer[Terminal, Self.origin]
    """Keeps the terminal alive while the gesture exists."""
    var _ptr: GhosttySelectionGesture
    """The underlying gesture handle."""

    def __init__(out self, ref[Self.origin] terminal: Terminal) raises:
        """Create gesture state for a terminal.

        Args:
            terminal: The terminal.

        Raises:
            Error: If the gesture could not be created.
        """
        self._terminal = Pointer(to=terminal)
        self._ptr = ghostty_selection_gesture_new(_handle(terminal._allocator))

    def __deinit__(deinit self):
        """Free the gesture."""
        ghostty_selection_gesture_free(self.unsafe_ptr(), Optional(self._terminal[].unsafe_ptr()))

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

    def apply(mut self, event: SelectionGestureEvent) raises -> Optional[Selection[Self.origin]]:
        """Apply an event.

        Args:
            event: The event.

        Returns:
            The selection the gesture now covers, or `None` if the event
            produces none: releases never do, and an autoscroll tick has
            none when there is nothing to scroll.

        Raises:
            Error: If the event is missing a required option.
        """
        var out = GhosttySelection.zero()
        var code = ghostty_selection_gesture_event(
            self.unsafe_ptr(), self._terminal[].unsafe_ptr(), event.unsafe_ptr(), Pointer(to=out)
        )
        if code == GHOSTTY_NO_VALUE:
            return None
        _check(code, "ghostty_selection_gesture_event")
        return Selection[Self.origin](self._terminal, out)

    def reset(mut self):
        """Cancel the current click sequence."""
        ghostty_selection_gesture_reset(self.unsafe_ptr(), self._terminal[].unsafe_ptr())

    def _get[T: TrivialRegisterPassable](self, data: GhosttySelectionGestureData, var initial: T) raises -> Optional[T]:
        """Read gesture state into a value of its documented C type.

        Parameters:
            T: The C output type documented for `data`.

        Args:
            data: One of the `GHOSTTY_SELECTION_GESTURE_DATA_*` constants.
            initial: Storage for the value.

        Returns:
            The value, or `None` if it has none.

        Raises:
            Error: If the read failed.
        """
        var out = initial
        var code = ghostty_selection_gesture_get(self.unsafe_ptr(), self._terminal[].unsafe_ptr(), data, _void(out))
        if code == GHOSTTY_NO_VALUE:
            return None
        _check(code, "ghostty_selection_gesture_get")
        return out

    def click_count(self) raises -> Int:
        """Get the current click count: 1 for a single click, 2 for a double click and so on.

        Returns:
            The count, 0 when no click sequence is active.

        Raises:
            Error: If the read failed.
        """
        return Int(self._get(GHOSTTY_SELECTION_GESTURE_DATA_CLICK_COUNT, UInt8(0)).or_else(0))

    def dragged(self) raises -> Bool:
        """Whether the current or last press has been dragged.

        Returns:
            True after a drag.

        Raises:
            Error: If the read failed.
        """
        return self._get(GHOSTTY_SELECTION_GESTURE_DATA_DRAGGED, UInt8(0)).or_else(0) != 0

    def autoscroll(self) raises -> GhosttySelectionGestureAutoscroll:
        """Get the direction a drag wants the viewport to scroll.

        While it is up or down, send autoscroll tick events from a timer.

        Returns:
            One of the `GHOSTTY_SELECTION_GESTURE_AUTOSCROLL_*` constants.

        Raises:
            Error: If the read failed.
        """
        return self._get(GHOSTTY_SELECTION_GESTURE_DATA_AUTOSCROLL, GhosttySelectionGestureAutoscroll(0)).or_else(0)

    def behavior(self) raises -> GhosttySelectionGestureBehavior:
        """Get what the current click sequence selects.

        Returns:
            One of the `GHOSTTY_SELECTION_GESTURE_BEHAVIOR_*` constants.

        Raises:
            Error: If the read failed.
        """
        return self._get(GHOSTTY_SELECTION_GESTURE_DATA_BEHAVIOR, GhosttySelectionGestureBehavior(0)).or_else(0)

    def anchor(self) raises -> Optional[GridRef[Self.origin]]:
        """Get the cell the current press started on.

        Returns:
            The cell, or `None` if no press is active.

        Raises:
            Error: If the read failed.
        """
        var raw = self._get(GHOSTTY_SELECTION_GESTURE_DATA_ANCHOR, GhosttyGridRef.zero())
        if not raw:
            return None
        return GridRef[Self.origin](self._terminal, raw.value())
