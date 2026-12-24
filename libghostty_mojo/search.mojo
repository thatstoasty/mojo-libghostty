"""Search a terminal's screen and scrollback for text."""

from std.ffi import c_size_t

from libghostty_mojo.allocator import CustomAllocator, _handle
from libghostty_mojo.ghostty.search import (
    ghostty_search_feed,
    ghostty_search_free,
    ghostty_search_get,
    ghostty_search_new,
    ghostty_search_run,
    ghostty_search_select_next,
    ghostty_search_select_prev,
    ghostty_search_set,
    ghostty_search_tick,
)
from libghostty_mojo.ghostty.types import _NULL, _c_str, _check
from libghostty_mojo.ghostty.search import (
    GHOSTTY_SEARCH_DATA_MATCHES,
    GHOSTTY_SEARCH_DATA_NEEDLE,
    GHOSTTY_SEARCH_DATA_SELECT_SCROLL,
    GHOSTTY_SEARCH_DATA_SELECTED_INDEX,
    GHOSTTY_SEARCH_DATA_SELECTED_MATCH,
    GHOSTTY_SEARCH_DATA_STATUS,
    GHOSTTY_SEARCH_DATA_TOTAL_MATCHES,
    GHOSTTY_SEARCH_DATA_VIEWPORT_MATCHES,
    GHOSTTY_SEARCH_OPT_NEEDLE,
    GHOSTTY_SEARCH_OPT_SELECT_SCROLL,
    GhosttySearch,
    GhosttySearchData,
    GhosttySearchOption,
    GhosttySearchScroll,
    GhosttySearchStatus,
)
from libghostty_mojo.ghostty.selection import GhosttySelection, GhosttySelectionBuffer
from libghostty_mojo.ghostty.types import (
    GHOSTTY_NO_VALUE,
    GHOSTTY_OUT_OF_SPACE,
    GhosttyResult,
    GhosttyExternalString,
)
from libghostty_mojo.selection import Selection
from libghostty_mojo.terminal import Terminal


struct Search[origin: ImmOrigin](Movable):
    """Finds every occurrence of a string in a terminal, scrollback included.

    Matching is byte-exact except that ASCII letters ignore case. For a
    one-shot search, set the needle and call `run`. A find bar over a large
    scrollback can instead call `feed` and `tick` itself to spread the work
    out. Results reflect the terminal as of the last feed, so feed again
    after the terminal changes.

    ```mojo
    from libghostty_mojo import Search, Terminal

    def main() raises:
        var term = Terminal(cols=80, rows=24)
        term.write("error: one\\r\\nok\\r\\nerror: two")
        var search = Search(term)
        search.set_needle("error")
        search.run()
        print(search.total_matches())   # 2
        if search.select_next():
            print(search.selected_match().value().text())   # error
    ```

    Parameters:
        origin: The origin of the `Terminal` being searched.
    """

    var _terminal: Pointer[Terminal, Self.origin]
    """Keeps the terminal alive while the search exists."""
    var _ptr: GhosttySearch
    """The underlying search handle."""

    def __init__(out self, ref[Self.origin] terminal: Terminal) raises:
        """Create an idle search with no needle.

        Args:
            terminal: The terminal to search.

        Raises:
            Error: If the search could not be created.
        """
        self._terminal = Pointer(to=terminal)
        self._ptr = ghostty_search_new(terminal.unsafe_ptr(), _handle(terminal._allocator))

    def __deinit__(deinit self):
        """Free the search and release what it tracks in the terminal."""
        ghostty_search_free(self.unsafe_ptr())

    def unsafe_ptr[self_origin: Origin, //](ref[self_origin] self) -> Pointer[NoneType, self_origin]:
        """Get the search handle to pass to raw calls.

        The pointer carries the origin of this `Search`, so the search and
        everything it holds stay alive until the call returns.

        Parameters:
            self_origin: The origin of this `Search`.

        Returns:
            The handle.
        """
        return self._ptr.unsafe_mut_cast[self_origin.mut]().unsafe_origin_cast[self_origin]()

    # --- Options ---

    def _set[T: TrivialRegisterPassable](mut self, option: GhosttySearchOption, value: T) raises:
        """Set an option, passing `value` to C by pointer.

        Parameters:
            T: The C value type documented for `option`.

        Args:
            option: One of the `GHOSTTY_SEARCH_OPT_*` constants.
            value: The value. The search copies it.

        Raises:
            Error: If the library rejected the option or value.
        """
        var ptr = Pointer(to=value).unsafe_bitcast[NoneType]().as_imm()
        _check(ghostty_search_set(self.unsafe_ptr(), option, Optional(ptr)), "ghostty_search_set")

    def set_needle(mut self, needle: StringSpan) raises:
        """Set the text to look for, restarting the search.

        Setting the same needle again keeps the results, so a find bar can
        resubmit on every keystroke. An empty needle clears the search.

        Args:
            needle: The text. The search copies it.

        Raises:
            Error: If the needle could not be set.
        """
        if needle.byte_length() == 0:
            self.clear_needle()
            return
        self._set(GHOSTTY_SEARCH_OPT_NEEDLE, _c_str(needle))

    def clear_needle(mut self) raises:
        """Clear the needle and drop all results.

        Raises:
            Error: If the needle could not be cleared.
        """
        _check(ghostty_search_set(self.unsafe_ptr(), GHOSTTY_SEARCH_OPT_NEEDLE, _NULL), "ghostty_search_set")

    def set_scroll(mut self, policy: GhosttySearchScroll) raises:
        """Set whether selecting a match scrolls the viewport to it.

        Args:
            policy: One of the `GHOSTTY_SEARCH_SCROLL_*` constants. The default
                is `GHOSTTY_SEARCH_SCROLL_IF_NEEDED`.

        Raises:
            Error: If the policy is invalid.
        """
        self._set(GHOSTTY_SEARCH_OPT_SELECT_SCROLL, policy)

    # --- Driving ---

    def run(mut self) raises:
        """Search until caught up with the terminal. This blocks for as long as the scrollback takes.

        Raises:
            Error: If the terminal was freed.
        """
        _check(ghostty_search_run(self.unsafe_ptr()), "ghostty_search_run")

    def feed(mut self) raises:
        """Read the terminal to catch the search up with it. Each call does a bounded amount of work.

        Raises:
            Error: If the terminal was freed.
        """
        _check(ghostty_search_feed(self.unsafe_ptr()), "ghostty_search_feed")

    def tick(mut self) raises -> GhosttySearchStatus:
        """Make a bounded amount of progress without reading the terminal.

        Call it while the status is `GHOSTTY_SEARCH_STATUS_RUNNING`, and
        `feed` when it is `GHOSTTY_SEARCH_STATUS_FEED_REQUIRED`.

        Returns:
            One of the `GHOSTTY_SEARCH_STATUS_*` constants.

        Raises:
            Error: If the terminal was freed.
        """
        var status = GhosttySearchStatus(0)
        _check(ghostty_search_tick(self.unsafe_ptr(), Pointer(to=status)), "ghostty_search_tick")
        return status

    def select_next(mut self) raises -> Bool:
        """Select the next match, moving up toward older content and wrapping around.

        This catches up with the terminal first and may scroll the viewport;
        see `set_scroll`.

        Returns:
            True if a match is selected, False if there are no matches.

        Raises:
            Error: If the terminal was freed.
        """
        return self._select(ghostty_search_select_next(self.unsafe_ptr()), "ghostty_search_select_next")

    def select_prev(mut self) raises -> Bool:
        """Select the previous match, moving down toward newer content and wrapping around.

        Returns:
            True if a match is selected, False if there are no matches.

        Raises:
            Error: If the terminal was freed.
        """
        return self._select(ghostty_search_select_prev(self.unsafe_ptr()), "ghostty_search_select_prev")

    def _select(self, code: GhosttyResult, operation: StaticString) raises -> Bool:
        """Interpret the result of a select call.

        Args:
            code: The result code.
            operation: The C function name, for errors.

        Returns:
            False for `GHOSTTY_NO_VALUE`, True for success.

        Raises:
            Error: For any other failure.
        """
        if code == GHOSTTY_NO_VALUE:
            return False
        _check(code, operation)
        return True

    # --- Results ---

    def _get[T: TrivialRegisterPassable](self, data: GhosttySearchData, var initial: T) raises -> Optional[T]:
        """Read search state into a value of its documented C type.

        Parameters:
            T: The C output type documented for `data`.

        Args:
            data: One of the `GHOSTTY_SEARCH_DATA_*` constants.
            initial: Storage for the value.

        Returns:
            The value, or `None` if it has none.

        Raises:
            Error: If the read failed.
        """
        var code = ghostty_search_get(self.unsafe_ptr(), data, Pointer(to=initial).unsafe_bitcast[NoneType]())
        if code == GHOSTTY_NO_VALUE:
            return None
        _check(code, "ghostty_search_get")
        return initial

    def status(self) raises -> GhosttySearchStatus:
        """Get how far the search has got.

        Returns:
            One of the `GHOSTTY_SEARCH_STATUS_*` constants.

        Raises:
            Error: If the read failed.
        """
        return self._get(GHOSTTY_SEARCH_DATA_STATUS, GhosttySearchStatus(0)).or_else(0)

    def needle(self) raises -> String:
        """Get the text being searched for.

        Returns:
            The needle, empty if none is set.

        Raises:
            Error: If the read failed.
        """
        var value = self._get(GHOSTTY_SEARCH_DATA_NEEDLE, GhosttyExternalString.empty())
        if not value:
            return String()
        return value.value().to_string()

    def scroll(self) raises -> GhosttySearchScroll:
        """Get whether selecting a match scrolls the viewport.

        Returns:
            One of the `GHOSTTY_SEARCH_SCROLL_*` constants.

        Raises:
            Error: If the read failed.
        """
        return self._get(GHOSTTY_SEARCH_DATA_SELECT_SCROLL, GhosttySearchScroll(0)).or_else(0)

    def total_matches(self) raises -> Int:
        """Get the number of matches found so far on the active screen.

        Returns:
            The count, 0 before the first feed.

        Raises:
            Error: If the read failed.
        """
        return Int(self._get(GHOSTTY_SEARCH_DATA_TOTAL_MATCHES, c_size_t(0)).or_else(0))

    def selected_index(self) raises -> Optional[Int]:
        """Get the position of the selected match, counting from the newest match at 0.

        A "k of n" find bar shows `selected_index() + 1` of `total_matches()`.

        Returns:
            The index, or `None` if nothing is selected.

        Raises:
            Error: If the read failed.
        """
        var index = self._get(GHOSTTY_SEARCH_DATA_SELECTED_INDEX, c_size_t(0))
        if not index:
            return None
        return Int(index.value())

    def selected_match(self) raises -> Optional[Selection[Self.origin]]:
        """Get the selected match.

        Returns:
            The match, valid until the terminal next changes, or `None` if
            nothing is selected.

        Raises:
            Error: If the read failed.
        """
        var raw = self._get(GHOSTTY_SEARCH_DATA_SELECTED_MATCH, GhosttySelection.zero())
        if not raw:
            return None
        return Selection[Self.origin](self._terminal, raw.value())

    def _read_matches(self, data: GhosttySearchData) raises -> List[Selection[Self.origin]]:
        """Read a list of matches, growing the buffer as needed.

        Args:
            data: `GHOSTTY_SEARCH_DATA_MATCHES` or `GHOSTTY_SEARCH_DATA_VIEWPORT_MATCHES`.

        Returns:
            The matches.

        Raises:
            Error: If the read failed.
        """
        var raw = List[GhosttySelection](length=16, fill=GhosttySelection.zero())
        while True:
            var buffer = GhosttySelectionBuffer(raw.unsafe_ptr(), c_size_t(len(raw)), 0)
            var code = ghostty_search_get(self.unsafe_ptr(), data, Pointer(to=buffer).unsafe_bitcast[NoneType]())
            var count = Int(buffer.len)
            if code == GHOSTTY_OUT_OF_SPACE and count > len(raw):
                raw = List[GhosttySelection](length=count, fill=GhosttySelection.zero())
                continue
            _check(code, "ghostty_search_get")
            var out = List[Selection[Self.origin]](capacity=count)
            for i in range(count):
                out.append(Selection[Self.origin](self._terminal, raw[i]))
            return out^

    def matches(self) raises -> List[Selection[Self.origin]]:
        """Get every match on the active screen, newest first: from the bottom of the screen up through scrollback.

        Returns:
            The matches, valid until the terminal next changes.

        Raises:
            Error: If the read failed.
        """
        return self._read_matches(GHOSTTY_SEARCH_DATA_MATCHES)

    def viewport_matches(self) raises -> List[Selection[Self.origin]]:
        """Get the matches on the pages covering the viewport, for drawing highlights.

        The list can include matches just outside the viewport. Skip those
        whose `start().point(GHOSTTY_POINT_TAG_VIEWPORT)` is `None`.

        Returns:
            The matches, as of the last feed.

        Raises:
            Error: If the read failed.
        """
        return self._read_matches(GHOSTTY_SEARCH_DATA_VIEWPORT_MATCHES)
