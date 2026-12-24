"""C types and constants for the `libghostty-vt` search API.

The enum constants are generated from `ghostty/vt/search.h`
(libghostty-vt 1.1.0). Data keys and options note their C value type.
"""

from std.ffi import c_int, c_size_t
from libghostty_mojo.ghostty.api import ghostty
from libghostty_mojo.ghostty.types import (
    GhosttyAllocator,
    GhosttyResult,
    ImmutExternalPointer,
    MutExternalPointer,
    _check,
)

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


def ghostty_search_new(
    terminal: ImmPointer[NoneType, _], allocator: Optional[GhosttyAllocator] = None
) raises -> GhosttySearch:
    """Create a search bound to a terminal.

    Args:
        terminal: The terminal to search.
        allocator: The allocator, or None for the library's default.

    Returns:
        The new handle. The caller owns it and must free it.

    Raises:
        Error: If it could not be created.
    """
    var search: Optional[GhosttySearch] = None
    _check(ghostty()._fn_ghostty_search_new(allocator, Pointer(to=search), terminal), "ghostty_search_new")
    if not search:
        raise Error("ghostty_search_new succeeded but returned NULL")
    return search.value()


def ghostty_search_free(search: MutPointer[NoneType, _]):
    """Free a search.

    Args:
        search: The search.
    """
    ghostty()._fn_ghostty_search_free(search)


def ghostty_search_tick(
    search: MutPointer[NoneType, _], out_status: MutPointer[GhosttySearchStatus, _]
) -> GhosttyResult:
    """Make a bounded amount of search progress without reading the terminal.

    Args:
        search: The search.
        out_status: Where to write the status.

    Returns:
        The result code.
    """
    return ghostty()._fn_ghostty_search_tick(search, out_status)


def ghostty_search_feed(search: MutPointer[NoneType, _]) -> GhosttyResult:
    """Read the terminal to update the search.

    Args:
        search: The search.

    Returns:
        The result code.
    """
    return ghostty()._fn_ghostty_search_feed(search)


def ghostty_search_run(search: MutPointer[NoneType, _]) -> GhosttyResult:
    """Feed and tick until the search is caught up with the terminal.

    Args:
        search: The search.

    Returns:
        The result code.
    """
    return ghostty()._fn_ghostty_search_run(search)


def ghostty_search_select_next(search: MutPointer[NoneType, _]) -> GhosttyResult:
    """Select the next match, toward older content.

    Args:
        search: The search.

    Returns:
        The result code.
    """
    return ghostty()._fn_ghostty_search_select_next(search)


def ghostty_search_select_prev(search: MutPointer[NoneType, _]) -> GhosttyResult:
    """Select the previous match, toward newer content.

    Args:
        search: The search.

    Returns:
        The result code.
    """
    return ghostty()._fn_ghostty_search_select_prev(search)


def ghostty_search_set(
    search: MutPointer[NoneType, _], option: GhosttySearchOption, value: Optional[ImmPointer[NoneType, _]]
) -> GhosttyResult:
    """Set a search option.

    Args:
        search: The search.
        option: One of the `GHOSTTY_SEARCH_OPT_*` constants.
        value: Pointer to the value, or `None` where the option allows.

    Returns:
        The result code.
    """
    return ghostty()._fn_ghostty_search_set(search, option, value)


def ghostty_search_get(
    search: ImmPointer[NoneType, _], data: GhosttySearchData, value: MutPointer[NoneType, _]
) -> GhosttyResult:
    """Read search state.

    Args:
        search: The search.
        data: One of the `GHOSTTY_SEARCH_DATA_*` constants.
        value: Where to write the value. Its type is listed on the data key.

    Returns:
        The result code.
    """
    return ghostty()._fn_ghostty_search_get(search, data, value)


def ghostty_search_get_multi(
    search: ImmPointer[NoneType, _],
    count: c_size_t,
    keys: ImmPointer[GhosttySearchData, _],
    values: MutPointer[MutPointer[NoneType, _], _],
    out_written: Optional[MutPointer[c_size_t, _]],
) -> GhosttyResult:
    """Read several values from a search in one call.

    Processing stops at the first key that fails, including one with no value.

    Args:
        search: The search.
        count: How many keys there are.
        keys: The `GHOSTTY_SEARCH_DATA_*` constants to read.
        values: One output pointer per key, each of the type its key documents.
        out_written: Receives how many values were written, or None.

    Returns:
        `GHOSTTY_SUCCESS` if every key succeeded, otherwise the result of the first that failed.
    """
    return ghostty()._fn_ghostty_search_get_multi(search, count, keys, values, out_written)
