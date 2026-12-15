"""C types and constants for the `libghostty-vt` selection API.

The enum constants are generated from `ghostty/vt/selection.h`
(libghostty-vt 1.1.0). Nullable C pointers inside structs are held as plain
addresses (`UInt`), with 0 meaning NULL.
"""

from std.ffi import c_int, c_size_t

from libghostty_mojo.c.screen import GhosttyGridRef
from libghostty_mojo.c.types import MutExternalPointer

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
struct GhosttySelectionBuffer(TrivialRegisterPassable):
    """A caller-provided buffer of selections. Mirrors the C `GhosttySelectionBuffer`.

    On `GHOSTTY_SUCCESS`, `len` is the number of entries written; on
    `GHOSTTY_OUT_OF_SPACE` it is the capacity needed.
    """

    var ptr: MutExternalPointer[GhosttySelection]
    """Destination for the selections."""
    var cap: c_size_t
    """Capacity of `ptr` in entries."""
    var len: c_size_t
    """Entries written, or the capacity needed."""


@fieldwise_init
struct GhosttyTerminalSelectWordOptions(TrivialRegisterPassable):
    """Options for `ghostty_terminal_select_word`. Mirrors the sized C struct (40 bytes)."""

    var size: c_size_t
    """Size of this struct in bytes: always 40."""
    var grid_ref: GhosttyGridRef
    """The cell to select the word under."""
    var boundary_codepoints: UInt
    """Address of the word-boundary codepoints (`uint32_t`), or 0 for Ghostty's defaults."""
    var boundary_codepoints_len: c_size_t
    """Number of boundary codepoints."""

    @staticmethod
    def of(grid_ref: GhosttyGridRef, boundary_codepoints: UInt = 0, boundary_codepoints_len: Int = 0) -> Self:
        """Build sized options.

        Args:
            grid_ref: The cell to select the word under.
            boundary_codepoints: Address of the boundary codepoints, or 0 for the defaults.
            boundary_codepoints_len: Number of boundary codepoints.

        Returns:
            The options.
        """
        return Self(40, grid_ref, boundary_codepoints, c_size_t(boundary_codepoints_len))


@fieldwise_init
struct GhosttyTerminalSelectWordBetweenOptions(TrivialRegisterPassable):
    """Options for `ghostty_terminal_select_word_between`. Mirrors the sized C struct (56 bytes)."""

    var size: c_size_t
    """Size of this struct in bytes: always 56."""
    var start: GhosttyGridRef
    """Where the search starts."""
    var end: GhosttyGridRef
    """Where the search ends, inclusive."""
    var boundary_codepoints: UInt
    """Address of the word-boundary codepoints (`uint32_t`), or 0 for Ghostty's defaults."""
    var boundary_codepoints_len: c_size_t
    """Number of boundary codepoints."""

    @staticmethod
    def of(
        start: GhosttyGridRef, end: GhosttyGridRef, boundary_codepoints: UInt = 0, boundary_codepoints_len: Int = 0
    ) -> Self:
        """Build sized options.

        Args:
            start: Where the search starts.
            end: Where the search ends, inclusive.
            boundary_codepoints: Address of the boundary codepoints, or 0 for the defaults.
            boundary_codepoints_len: Number of boundary codepoints.

        Returns:
            The options.
        """
        return Self(56, start, end, boundary_codepoints, c_size_t(boundary_codepoints_len))


@fieldwise_init
struct GhosttyTerminalSelectLineOptions(TrivialRegisterPassable):
    """Options for `ghostty_terminal_select_line`. Mirrors the sized C struct (48 bytes)."""

    var size: c_size_t
    """Size of this struct in bytes: always 48."""
    var grid_ref: GhosttyGridRef
    """The cell to select the line under."""
    var whitespace: UInt
    """Address of the codepoints to trim (`uint32_t`), or 0 for Ghostty's defaults."""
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
        grid_ref: GhosttyGridRef, whitespace: UInt = 0, whitespace_len: Int = 0, semantic_prompt_boundary: Bool = False
    ) -> Self:
        """Build sized options.

        Args:
            grid_ref: The cell to select the line under.
            whitespace: Address of the codepoints to trim, or 0 for the defaults.
            whitespace_len: Number of whitespace codepoints.
            semantic_prompt_boundary: Whether semantic prompt changes bound the line.

        Returns:
            The options.
        """
        return Self(
            48,
            grid_ref,
            whitespace,
            c_size_t(whitespace_len),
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
struct GhosttyCodepoints(TrivialRegisterPassable):
    """A borrowed list of Unicode scalar values. Mirrors the C `GhosttyCodepoints`."""

    var ptr: UInt
    """Address of the `uint32_t` values, or 0 if `len` is 0."""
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

