"""C types and constants for the `libghostty-vt` search API.

The enum constants are generated from `ghostty/vt/search.h`
(libghostty-vt 1.1.0). Data keys and options note their C value type.
"""

from std.ffi import c_int

from libghostty_mojo.c.types import MutExternalPointer

comptime GhosttySearch = MutExternalPointer[NoneType]
"""Opaque handle to a search."""

comptime GhosttySearchStatus = c_int
"""Type alias for the search status enumeration."""
comptime GhosttySearchScroll = c_int
"""Type alias for the search scroll policy enumeration."""
comptime GhosttySearchData = c_int
"""Type alias for the search data key enumeration."""
comptime GhosttySearchOption = c_int
"""Type alias for the search option enumeration."""

# GhosttySearchStatus.
comptime GHOSTTY_SEARCH_STATUS_RUNNING = 0
"""More progress is possible with `ghostty_search_tick`, which needs no terminal access."""
comptime GHOSTTY_SEARCH_STATUS_FEED_REQUIRED = 1
"""Blocked until `ghostty_search_feed` reads the terminal."""
comptime GHOSTTY_SEARCH_STATUS_COMPLETE = 2
"""Caught up with the terminal state as of the last feed."""

# GhosttySearchScroll.
comptime GHOSTTY_SEARCH_SCROLL_IF_NEEDED = 0
"""Scroll the viewport so the match is visible, only if it is not already visible."""
comptime GHOSTTY_SEARCH_SCROLL_NONE = 1
"""Never scroll the viewport."""

# GhosttySearchData.
comptime GHOSTTY_SEARCH_DATA_INVALID = 0
"""Not a real data type. ghostty_search_get() returns GHOSTTY_INVALID_VALUE for it."""
comptime GHOSTTY_SEARCH_DATA_STATUS = 1
"""Current search status: GhosttySearchStatus*."""
comptime GHOSTTY_SEARCH_DATA_NEEDLE = 2
"""The needle this search is looking for: GhosttyString*."""
comptime GHOSTTY_SEARCH_DATA_TOTAL_MATCHES = 3
"""Total matches found so far on the active screen: size_t*."""
comptime GHOSTTY_SEARCH_DATA_SELECTED_INDEX = 4
"""Index of the selected match: size_t*."""
comptime GHOSTTY_SEARCH_DATA_SELECTED_MATCH = 5
"""The selected match: GhosttySelection*."""
comptime GHOSTTY_SEARCH_DATA_MATCHES = 6
"""All matches on the active screen, ordered newest to oldest, from the bottom of the active area up through scrollback: GhosttySelectionBuffer*."""
comptime GHOSTTY_SEARCH_DATA_VIEWPORT_MATCHES = 7
"""Matches on the pages covering the viewport, for drawing highlight rectangles: GhosttySelectionBuffer*."""
comptime GHOSTTY_SEARCH_DATA_SELECT_SCROLL = 8
"""Current scroll policy: GhosttySearchScroll*."""

# GhosttySearchOption.
comptime GHOSTTY_SEARCH_OPT_INVALID = 0
"""Not a real option. ghostty_search_set() returns GHOSTTY_INVALID_VALUE for it."""
comptime GHOSTTY_SEARCH_OPT_NEEDLE = 1
"""Set the needle to search for: const GhosttyString*."""
comptime GHOSTTY_SEARCH_OPT_SELECT_SCROLL = 4
"""Set the scroll policy applied by ghostty_search_select_next() and ghostty_search_select_prev(): const GhosttySearchScroll*."""

