"""C types and constants for the `libghostty-vt` selection API.

The enum constants are generated from `ghostty/vt/selection.h`
(libghostty-vt 1.1.0). Nullable C pointers inside structs are held as plain
addresses (`UInt`), with 0 meaning NULL.
"""

from std.ffi import c_int, c_size_t
from libghostty_mojo.ghostty.api import ghostty
from libghostty_mojo.ghostty.handle import c_bool
from libghostty_mojo.ghostty.screen import GhosttyGridRef, GhosttyPoint
from libghostty_mojo.ghostty.terminal import GhosttyTerminal
from libghostty_mojo.ghostty.types import (
    GhosttyAllocator,
    GhosttyResult,
    ImmutExternalPointer,
    MutExternalPointer,
    _check,
)

comptime GhosttySelectionGesture = MutExternalPointer[NoneType]
"""Opaque handle to selection gesture state."""
comptime GhosttySelectionGestureEvent = MutExternalPointer[NoneType]
"""Opaque handle to a reusable selection gesture event."""

comptime GhosttySelectionOrder = c_int
"""Type alias for the selection endpoint order enumeration."""
comptime GhosttySelectionAdjust = c_int
"""Type alias for the selection adjustment enumeration."""
comptime GhosttySelectionGestureBehavior = c_int
"""Type alias for the gesture behavior enumeration."""
comptime GhosttySelectionGestureAutoscroll = c_int
"""Type alias for the gesture autoscroll enumeration."""
comptime GhosttySelectionGestureData = c_int
"""Type alias for the gesture data key enumeration."""
comptime GhosttySelectionGestureEventType = c_int
"""Type alias for the gesture event type enumeration."""
comptime GhosttySelectionGestureEventOption = c_int
"""Type alias for the gesture event option enumeration."""


@fieldwise_init
struct GhosttySelection(TrivialRegisterPassable):
    """A range of cells between two grid references. Mirrors the C `GhosttySelection` (40 bytes).

    Both ends are included. The ends keep the direction the user selected
    in, so `start` may come after `end`.
    """

    var start: GhosttyGridRef
    """The cell where the selection starts."""
    var end: GhosttyGridRef
    """The cell where the selection ends."""
    var rectangle: UInt8
    """1 for a rectangular block selection, 0 for a linear one."""
    var _pad0: UInt8
    """Padding, matching the C layout."""
    var _pad1: UInt16
    """Padding, matching the C layout."""
    var _pad2: UInt32
    """Padding, matching the C layout."""

    @staticmethod
    def zero() -> Self:
        """Build an empty selection, as C's `{0}` does.

        Returns:
            The selection, ready to pass to a function that fills it in.
        """
        return Self(GhosttyGridRef.zero(), GhosttyGridRef.zero(), 0, 0, 0, 0)

    @staticmethod
    def of(start: GhosttyGridRef, end: GhosttyGridRef, rectangle: Bool) -> Self:
        """Build a selection from its two ends.

        Args:
            start: The first cell.
            end: The last cell.
            rectangle: Whether to select a rectangular block.

        Returns:
            The selection.
        """
        return Self(start, end, UInt8(1) if rectangle else UInt8(0), 0, 0, 0)


@fieldwise_init
struct GhosttySelectionBuffer[origin: MutOrigin](TrivialRegisterPassable):
    """A caller-provided buffer of selections. Mirrors the C `GhosttySelectionBuffer`.

    On `GHOSTTY_SUCCESS`, `len` is the number of entries written; on
    `GHOSTTY_OUT_OF_SPACE` it is the capacity needed.

    Parameters:
        origin: The origin of the buffer.
    """

    var ptr: Pointer[GhosttySelection, Self.origin]
    """Destination for the selections."""
    var cap: c_size_t
    """Capacity of `ptr` in entries."""
    var len: c_size_t
    """Entries written, or the capacity needed."""


def _codepoint_ptr(codepoints: Span[UInt32, _]) -> Optional[Pointer[UInt32, codepoints.origin]]:
    """Point C at codepoints.

    Args:
        codepoints: The codepoints.

    Returns:
        The first codepoint, or None if there are none.
    """
    if len(codepoints) == 0:
        return None
    return codepoints.unsafe_ptr()


@fieldwise_init
struct GhosttyTerminalSelectWordOptions[origin: Origin](ImplicitlyCopyable):
    """Options for `ghostty_terminal_select_word`. Mirrors the sized C struct (40 bytes).

    Parameters:
        origin: The origin of the codepoints.
    """

    var size: c_size_t
    """Size of this struct in bytes: always 40."""
    var grid_ref: GhosttyGridRef
    """The cell to select the word under."""
    var boundary_codepoints: Optional[Pointer[UInt32, Self.origin]]
    """The word-boundary codepoints, or None for Ghostty's defaults."""
    var boundary_codepoints_len: c_size_t
    """Number of boundary codepoints."""

    @staticmethod
    def of(grid_ref: GhosttyGridRef, boundary_codepoints: Span[UInt32, Self.origin]) -> Self:
        """Build sized options.

        Args:
            grid_ref: The cell to select the word under.
            boundary_codepoints: The boundary codepoints, or empty for the defaults.

        Returns:
            The options.
        """
        return Self(40, grid_ref, _codepoint_ptr(boundary_codepoints), c_size_t(len(boundary_codepoints)))


@fieldwise_init
struct GhosttyTerminalSelectWordBetweenOptions[origin: Origin](ImplicitlyCopyable):
    """Options for `ghostty_terminal_select_word_between`. Mirrors the sized C struct (56 bytes).

    Parameters:
        origin: The origin of the codepoints.
    """

    var size: c_size_t
    """Size of this struct in bytes: always 56."""
    var start: GhosttyGridRef
    """Where the search starts."""
    var end: GhosttyGridRef
    """Where the search ends, inclusive."""
    var boundary_codepoints: Optional[Pointer[UInt32, Self.origin]]
    """The word-boundary codepoints, or None for Ghostty's defaults."""
    var boundary_codepoints_len: c_size_t
    """Number of boundary codepoints."""

    @staticmethod
    def of(start: GhosttyGridRef, end: GhosttyGridRef, boundary_codepoints: Span[UInt32, Self.origin]) -> Self:
        """Build sized options.

        Args:
            start: Where the search starts.
            end: Where the search ends, inclusive.
            boundary_codepoints: The boundary codepoints, or empty for the defaults.

        Returns:
            The options.
        """
        return Self(56, start, end, _codepoint_ptr(boundary_codepoints), c_size_t(len(boundary_codepoints)))


@fieldwise_init
struct GhosttyTerminalSelectLineOptions[origin: Origin](ImplicitlyCopyable):
    """Options for `ghostty_terminal_select_line`. Mirrors the sized C struct (48 bytes).

    Parameters:
        origin: The origin of the codepoints.
    """

    var size: c_size_t
    """Size of this struct in bytes: always 48."""
    var grid_ref: GhosttyGridRef
    """The cell to select the line under."""
    var whitespace: Optional[Pointer[UInt32, Self.origin]]
    """The codepoints to trim, or None for Ghostty's defaults."""
    var whitespace_len: c_size_t
    """Number of whitespace codepoints."""
    var semantic_prompt_boundary: UInt8
    """1 to stop the line at semantic prompt changes."""
    var _pad0: UInt8
    """Padding, matching the C layout."""
    var _pad1: UInt16
    """Padding, matching the C layout."""
    var _pad2: UInt32
    """Padding, matching the C layout."""

    @staticmethod
    def of(
        grid_ref: GhosttyGridRef, whitespace: Span[UInt32, Self.origin], semantic_prompt_boundary: Bool = False
    ) -> Self:
        """Build sized options.

        Args:
            grid_ref: The cell to select the line under.
            whitespace: The codepoints to trim, or empty for the defaults.
            semantic_prompt_boundary: Whether semantic prompt changes bound the line.

        Returns:
            The options.
        """
        return Self(
            48,
            grid_ref,
            _codepoint_ptr(whitespace),
            c_size_t(len(whitespace)),
            UInt8(1) if semantic_prompt_boundary else UInt8(0),
            0,
            0,
            0,
        )


@fieldwise_init
struct GhosttySelectionGestureBehaviors(Equatable, TrivialRegisterPassable):
    """What single, double and triple clicks select. Mirrors the C `GhosttySelectionGestureBehaviors`."""

    var single_click: GhosttySelectionGestureBehavior
    """Behavior for a single click."""
    var double_click: GhosttySelectionGestureBehavior
    """Behavior for a double click."""
    var triple_click: GhosttySelectionGestureBehavior
    """Behavior for a triple click."""


@fieldwise_init
struct GhosttySelectionGestureGeometry(Equatable, TrivialRegisterPassable):
    """Display geometry for drag events. Mirrors the C `GhosttySelectionGestureGeometry`."""

    var columns: UInt32
    """Number of columns in the rendered grid. Must be non-zero."""
    var cell_width: UInt32
    """Width of one cell in surface pixels. Must be non-zero."""
    var padding_left: UInt32
    """Left padding before the grid, in surface pixels."""
    var screen_height: UInt32
    """Height of the rendered surface in surface pixels. Must be non-zero."""


@fieldwise_init
struct GhosttySurfacePosition(Equatable, TrivialRegisterPassable):
    """A pointer position in surface pixels. Mirrors the C `GhosttySurfacePosition`."""

    var x: Float64
    """X position, from the left edge."""
    var y: Float64
    """Y position, from the top edge."""


@fieldwise_init
struct GhosttyCodepoints[origin: Origin](ImplicitlyCopyable):
    """A borrowed list of Unicode scalar values. Mirrors the C `GhosttyCodepoints`.

    Parameters:
        origin: The origin of the codepoints.
    """

    var ptr: Optional[Pointer[UInt32, Self.origin]]
    """The codepoints, or None."""
    var len: c_size_t
    """Number of values."""


# GhosttySelectionOrder.
comptime GHOSTTY_SELECTION_ORDER_FORWARD = 0
"""Start is before end in top-left to bottom-right order."""
comptime GHOSTTY_SELECTION_ORDER_REVERSE = 1
"""End is before start in top-left to bottom-right order."""
comptime GHOSTTY_SELECTION_ORDER_MIRRORED_FORWARD = 2
"""Rectangular selection from top-right to bottom-left."""
comptime GHOSTTY_SELECTION_ORDER_MIRRORED_REVERSE = 3
"""Rectangular selection from bottom-left to top-right."""

# GhosttySelectionAdjust.
comptime GHOSTTY_SELECTION_ADJUST_LEFT = 0
"""Move left to the previous non-empty cell, wrapping upward."""
comptime GHOSTTY_SELECTION_ADJUST_RIGHT = 1
"""Move right to the next non-empty cell, wrapping downward."""
comptime GHOSTTY_SELECTION_ADJUST_UP = 2
"""Move up one row at the current column, or to the beginning of the line if already at the top."""
comptime GHOSTTY_SELECTION_ADJUST_DOWN = 3
"""Move down to the next non-blank row at the current column, or to the end of the line if none exists."""
comptime GHOSTTY_SELECTION_ADJUST_HOME = 4
"""Move to the top-left cell of the screen."""
comptime GHOSTTY_SELECTION_ADJUST_END = 5
"""Move to the right edge of the last non-blank row on the screen."""
comptime GHOSTTY_SELECTION_ADJUST_PAGE_UP = 6
"""Move up by one terminal page height, or to home if that would move past the top."""
comptime GHOSTTY_SELECTION_ADJUST_PAGE_DOWN = 7
"""Move down by one terminal page height, or to end if that would move past the bottom."""
comptime GHOSTTY_SELECTION_ADJUST_BEGINNING_OF_LINE = 8
"""Move to the left edge of the current line."""
comptime GHOSTTY_SELECTION_ADJUST_END_OF_LINE = 9
"""Move to the right edge of the current line."""

# GhosttySelectionGestureBehavior.
comptime GHOSTTY_SELECTION_GESTURE_BEHAVIOR_CELL = 0
"""Cell-granular drag selection."""
comptime GHOSTTY_SELECTION_GESTURE_BEHAVIOR_WORD = 1
"""Word selection on press and word-granular drag selection."""
comptime GHOSTTY_SELECTION_GESTURE_BEHAVIOR_LINE = 2
"""Line selection on press and line-granular drag selection."""
comptime GHOSTTY_SELECTION_GESTURE_BEHAVIOR_OUTPUT = 3
"""Semantic command output selection on press and drag."""

# GhosttySelectionGestureAutoscroll.
comptime GHOSTTY_SELECTION_GESTURE_AUTOSCROLL_NONE = 0
"""No selection autoscroll is requested."""
comptime GHOSTTY_SELECTION_GESTURE_AUTOSCROLL_UP = 1
"""Selection dragging should autoscroll the viewport upward."""
comptime GHOSTTY_SELECTION_GESTURE_AUTOSCROLL_DOWN = 2
"""Selection dragging should autoscroll the viewport downward."""

# GhosttySelectionGestureData.
comptime GHOSTTY_SELECTION_GESTURE_DATA_INVALID = 0
"""Not a real data type. ghostty_selection_gesture_get() returns GHOSTTY_INVALID_VALUE for it."""
comptime GHOSTTY_SELECTION_GESTURE_DATA_CLICK_COUNT = 1
"""Current click count: uint8_t*. 0 means inactive."""
comptime GHOSTTY_SELECTION_GESTURE_DATA_DRAGGED = 2
"""Whether the current/last left-click gesture has dragged: bool*."""
comptime GHOSTTY_SELECTION_GESTURE_DATA_AUTOSCROLL = 3
"""Current autoscroll request: GhosttySelectionGestureAutoscroll*."""
comptime GHOSTTY_SELECTION_GESTURE_DATA_BEHAVIOR = 4
"""Current gesture behavior: GhosttySelectionGestureBehavior*."""
comptime GHOSTTY_SELECTION_GESTURE_DATA_ANCHOR = 5
"""Current left-click anchor: GhosttyGridRef*."""

# GhosttySelectionGestureEventType.
comptime GHOSTTY_SELECTION_GESTURE_EVENT_TYPE_PRESS = 0
"""Press event for ghostty_selection_gesture_event()."""
comptime GHOSTTY_SELECTION_GESTURE_EVENT_TYPE_RELEASE = 1
"""Release event for ghostty_selection_gesture_event()."""
comptime GHOSTTY_SELECTION_GESTURE_EVENT_TYPE_DRAG = 2
"""Drag event for ghostty_selection_gesture_event()."""
comptime GHOSTTY_SELECTION_GESTURE_EVENT_TYPE_AUTOSCROLL_TICK = 3
"""Autoscroll tick event for ghostty_selection_gesture_event()."""
comptime GHOSTTY_SELECTION_GESTURE_EVENT_TYPE_DEEP_PRESS = 4
"""Deep press event for ghostty_selection_gesture_event()."""

# GhosttySelectionGestureEventOption.
comptime GHOSTTY_SELECTION_GESTURE_EVENT_OPT_INVALID = 0
"""Not a real option. ghostty_selection_gesture_event_set() returns GHOSTTY_INVALID_VALUE for it."""
comptime GHOSTTY_SELECTION_GESTURE_EVENT_OPT_REF = 1
"""Grid reference under the pointer: GhosttyGridRef*."""
comptime GHOSTTY_SELECTION_GESTURE_EVENT_OPT_POSITION = 2
"""Surface-space pointer position: GhosttySurfacePosition*."""
comptime GHOSTTY_SELECTION_GESTURE_EVENT_OPT_REPEAT_DISTANCE = 3
"""Maximum repeat-click distance in pixels: double*."""
comptime GHOSTTY_SELECTION_GESTURE_EVENT_OPT_TIME_NS = 4
"""Optional monotonic event time in nanoseconds: uint64_t*."""
comptime GHOSTTY_SELECTION_GESTURE_EVENT_OPT_REPEAT_INTERVAL_NS = 5
"""Maximum interval between repeat clicks in nanoseconds: uint64_t*."""
comptime GHOSTTY_SELECTION_GESTURE_EVENT_OPT_WORD_BOUNDARY_CODEPOINTS = 6
"""Word-boundary codepoints: GhosttyCodepoints*."""
comptime GHOSTTY_SELECTION_GESTURE_EVENT_OPT_BEHAVIORS = 7
"""Selection behavior table: GhosttySelectionGestureBehaviors*."""
comptime GHOSTTY_SELECTION_GESTURE_EVENT_OPT_RECTANGLE = 8
"""Whether a drag or autoscroll tick should produce a rectangular selection: bool*."""
comptime GHOSTTY_SELECTION_GESTURE_EVENT_OPT_GEOMETRY = 9
"""Drag display geometry: GhosttySelectionGestureGeometry*."""
comptime GHOSTTY_SELECTION_GESTURE_EVENT_OPT_VIEWPORT = 10
"""Viewport coordinate for an autoscroll tick: GhosttyPointCoordinate*."""


def ghostty_selection_gesture_event_new(
    type: GhosttySelectionGestureEventType,
    allocator: Optional[GhosttyAllocator] = None,
) raises -> GhosttySelectionGestureEvent:
    """Create a reusable selection gesture event of a fixed type.

    Args:
        type: One of the `GHOSTTY_SELECTION_GESTURE_EVENT_TYPE_*` constants.
        allocator: The allocator, or None for the library's default.

    Returns:
        The new handle. The caller owns it and must free it.

    Raises:
        Error: If it could not be created.
    """
    var handle: Optional[GhosttySelectionGestureEvent] = None
    var code = ghostty()._fn_ghostty_selection_gesture_event_new(allocator, Pointer(to=handle), type)
    _check(code, "ghostty_selection_gesture_event_new")
    if not handle:
        raise Error("ghostty_selection_gesture_event_new succeeded but returned NULL")
    return handle.value()


def ghostty_selection_gesture_event_free(event: MutPointer[NoneType, _]):
    """Free a selection gesture event.

    Args:
        event: The event.
    """
    ghostty()._fn_ghostty_selection_gesture_event_free(event)


def ghostty_selection_gesture_event_set(
    event: MutPointer[NoneType, _],
    option: GhosttySelectionGestureEventOption,
    value: Optional[ImmPointer[NoneType, _]],
) -> GhosttyResult:
    """Set or clear an option on a selection gesture event.

    Args:
        event: The event.
        option: One of the `GHOSTTY_SELECTION_GESTURE_EVENT_OPT_*` constants.
        value: Pointer to the value, or `None` to clear the option.

    Returns:
        The result code.
    """
    return ghostty()._fn_ghostty_selection_gesture_event_set(event, option, value)


def ghostty_selection_gesture_event(
    gesture: MutPointer[NoneType, _],
    terminal: ImmPointer[NoneType, _],
    event: ImmPointer[NoneType, _],
    out_selection: MutPointer[GhosttySelection, _],
) -> GhosttyResult:
    """Apply a gesture event and get the resulting selection.

    Args:
        gesture: The gesture.
        terminal: The terminal.
        event: The event.
        out_selection: Where to write the resulting selection.

    Returns:
        The result code.
    """
    return ghostty()._fn_ghostty_selection_gesture_event(gesture, terminal, event, out_selection)


def ghostty_selection_gesture_new(allocator: Optional[GhosttyAllocator] = None) raises -> GhosttySelectionGesture:
    """Create selection gesture state.

    Args:
        allocator: The allocator, or None for the library's default.

    Returns:
        The new handle. The caller owns it and must free it.

    Raises:
        Error: If it could not be created.
    """
    var handle: Optional[GhosttySelectionGesture] = None
    var code = ghostty()._fn_ghostty_selection_gesture_new(allocator, Pointer(to=handle))
    _check(code, "ghostty_selection_gesture_new")
    if not handle:
        raise Error("ghostty_selection_gesture_new succeeded but returned NULL")
    return handle.value()


def ghostty_selection_gesture_free(gesture: MutPointer[NoneType, _], terminal: Optional[ImmPointer[NoneType, _]]):
    """Free selection gesture state.

    Args:
        gesture: The gesture.
        terminal: The terminal last used with it, or `None` if it was freed.
    """
    ghostty()._fn_ghostty_selection_gesture_free(gesture, terminal)


def ghostty_selection_gesture_reset(gesture: MutPointer[NoneType, _], terminal: ImmPointer[NoneType, _]):
    """Cancel any active click sequence.

    Args:
        gesture: The gesture.
        terminal: The terminal last used with it.
    """
    ghostty()._fn_ghostty_selection_gesture_reset(gesture, terminal)


def ghostty_selection_gesture_get(
    gesture: ImmPointer[NoneType, _],
    terminal: ImmPointer[NoneType, _],
    data: GhosttySelectionGestureData,
    value: MutPointer[NoneType, _],
) -> GhosttyResult:
    """Read gesture state.

    Args:
        gesture: The gesture.
        terminal: The terminal.
        data: One of the `GHOSTTY_SELECTION_GESTURE_DATA_*` constants.
        value: Where to write the value. Its type is listed on the data key.

    Returns:
        The result code.
    """
    return ghostty()._fn_ghostty_selection_gesture_get(gesture, terminal, data, value)


def ghostty_terminal_select_word[
    o: Origin, //
](
    terminal: ImmPointer[NoneType, _],
    options: ImmPointer[GhosttyTerminalSelectWordOptions[o], _],
    out_selection: MutPointer[GhosttySelection, _],
) -> GhosttyResult:
    """Select the word under a cell.

    Parameters:
        o: The origin of the codepoints in `options`.

    Args:
        terminal: The terminal.
        options: The options.
        out_selection: Where to write the selection.

    Returns:
        The result code.
    """
    return ghostty()._fn_ghostty_terminal_select_word(terminal, options, out_selection)


def ghostty_terminal_select_word_between[
    o: Origin, //
](
    terminal: ImmPointer[NoneType, _],
    options: ImmPointer[GhosttyTerminalSelectWordBetweenOptions[o], _],
    out_selection: MutPointer[GhosttySelection, _],
) -> GhosttyResult:
    """Select the first word found between two cells.

    Parameters:
        o: The origin of the codepoints in `options`.

    Args:
        terminal: The terminal.
        options: The options.
        out_selection: Where to write the selection.

    Returns:
        The result code.
    """
    return ghostty()._fn_ghostty_terminal_select_word_between(terminal, options, out_selection)


def ghostty_terminal_select_line[
    o: Origin, //
](
    terminal: ImmPointer[NoneType, _],
    options: ImmPointer[GhosttyTerminalSelectLineOptions[o], _],
    out_selection: MutPointer[GhosttySelection, _],
) -> GhosttyResult:
    """Select the line under a cell.

    Parameters:
        o: The origin of the codepoints in `options`.

    Args:
        terminal: The terminal.
        options: The options.
        out_selection: Where to write the selection.

    Returns:
        The result code.
    """
    return ghostty()._fn_ghostty_terminal_select_line(terminal, options, out_selection)


def ghostty_terminal_select_all(
    terminal: ImmPointer[NoneType, _],
    out_selection: MutPointer[GhosttySelection, _],
) -> GhosttyResult:
    """Select all selectable content.

    Args:
        terminal: The terminal.
        out_selection: Where to write the selection.

    Returns:
        The result code.
    """
    return ghostty()._fn_ghostty_terminal_select_all(terminal, out_selection)


def ghostty_terminal_select_output(
    terminal: ImmPointer[NoneType, _],
    grid_ref: ImmPointer[GhosttyGridRef, _],
    out_selection: MutPointer[GhosttySelection, _],
) -> GhosttyResult:
    """Select the command output around a cell.

    Args:
        terminal: The terminal.
        grid_ref: A cell inside the command output.
        out_selection: Where to write the selection.

    Returns:
        The result code.
    """
    return ghostty()._fn_ghostty_terminal_select_output(terminal, grid_ref, out_selection)


def ghostty_terminal_selection_adjust(
    terminal: ImmPointer[NoneType, _],
    selection: MutPointer[GhosttySelection, _],
    adjustment: GhosttySelectionAdjust,
) -> GhosttyResult:
    """Move a selection's logical end.

    Args:
        terminal: The terminal.
        selection: The selection to adjust in place.
        adjustment: One of the `GHOSTTY_SELECTION_ADJUST_*` constants.

    Returns:
        The result code.
    """
    return ghostty()._fn_ghostty_terminal_selection_adjust(terminal, selection, adjustment)


def ghostty_terminal_selection_order(
    terminal: ImmPointer[NoneType, _],
    selection: ImmPointer[GhosttySelection, _],
    out_order: MutPointer[GhosttySelectionOrder, _],
) -> GhosttyResult:
    """Get the order of a selection's ends.

    Args:
        terminal: The terminal.
        selection: The selection.
        out_order: Where to write the order.

    Returns:
        The result code.
    """
    return ghostty()._fn_ghostty_terminal_selection_order(terminal, selection, out_order)


def ghostty_terminal_selection_ordered(
    terminal: ImmPointer[NoneType, _],
    selection: ImmPointer[GhosttySelection, _],
    desired: GhosttySelectionOrder,
    out_selection: MutPointer[GhosttySelection, _],
) -> GhosttyResult:
    """Get a copy of a selection with its ends in the requested order.

    Args:
        terminal: The terminal.
        selection: The selection.
        desired: One of the `GHOSTTY_SELECTION_ORDER_*` constants.
        out_selection: Where to write the reordered selection.

    Returns:
        The result code.
    """
    return ghostty()._fn_ghostty_terminal_selection_ordered(terminal, selection, desired, out_selection)


def ghostty_terminal_selection_contains(
    terminal: ImmPointer[NoneType, _],
    selection: ImmPointer[GhosttySelection, _],
    point: GhosttyPoint,
    out_contains: MutPointer[c_bool, _],
) -> GhosttyResult:
    """Test whether a point is inside a selection.

    Args:
        terminal: The terminal.
        selection: The selection.
        point: The point to test.
        out_contains: Where to write the result.

    Returns:
        The result code.
    """
    return ghostty()._fn_ghostty_terminal_selection_contains(terminal, selection, point, out_contains)


def ghostty_terminal_selection_equal(
    terminal: ImmPointer[NoneType, _],
    a: ImmPointer[GhosttySelection, _],
    b: ImmPointer[GhosttySelection, _],
    out_equal: MutPointer[c_bool, _],
) -> GhosttyResult:
    """Test whether two selections are equal.

    Args:
        terminal: The terminal.
        a: The first selection.
        b: The second selection.
        out_equal: Where to write the result.

    Returns:
        The result code.
    """
    return ghostty()._fn_ghostty_terminal_selection_equal(terminal, a, b, out_equal)


def ghostty_selection_gesture_get_multi(
    gesture: ImmPointer[NoneType, _],
    terminal: ImmPointer[NoneType, _],
    count: c_size_t,
    keys: ImmPointer[GhosttySelectionGestureData, _],
    values: MutPointer[MutPointer[NoneType, _], _],
    out_written: Optional[MutPointer[c_size_t, _]],
) -> GhosttyResult:
    """Read several values from a selection gesture in one call.

    Processing stops at the first key that fails, including one with no value.

    Args:
        gesture: The gesture.
        terminal: The terminal.
        count: How many keys there are.
        keys: The `GHOSTTY_SELECTION_GESTURE_DATA_*` constants to read.
        values: One output pointer per key, each of the type its key documents.
        out_written: Receives how many values were written, or None.

    Returns:
        `GHOSTTY_SUCCESS` if every key succeeded, otherwise the result of the first that failed.
    """
    return ghostty()._fn_ghostty_selection_gesture_get_multi(gesture, terminal, count, keys, values, out_written)
