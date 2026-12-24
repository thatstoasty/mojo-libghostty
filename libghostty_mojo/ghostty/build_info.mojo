"""C types and constants for the `libghostty-vt` build info API.

The enum constants are generated from `ghostty/vt/build_info.h`
(libghostty-vt 1.1.0). Data keys note their C output type.
"""

from std.ffi import c_char, c_int
from libghostty_mojo.ghostty.api import ghostty
from libghostty_mojo.ghostty.types import GhosttyResult, ImmutExternalPointer, MutExternalPointer

comptime GhosttyOptimizeMode = c_int
"""Type alias for the build optimization mode enumeration."""
comptime GhosttyBuildInfo = c_int
"""Type alias for the build info data key enumeration."""

# GhosttyOptimizeMode.
comptime GHOSTTY_OPTIMIZE_DEBUG = 0
"""Debug build."""
comptime GHOSTTY_OPTIMIZE_RELEASE_SAFE = 1
"""Optimized, with safety checks."""
comptime GHOSTTY_OPTIMIZE_RELEASE_SMALL = 2
"""Optimized for size."""
comptime GHOSTTY_OPTIMIZE_RELEASE_FAST = 3
"""Optimized for speed, without safety checks."""

# GhosttyBuildInfo.
comptime GHOSTTY_BUILD_INFO_INVALID = 0
"""Invalid data type."""
comptime GHOSTTY_BUILD_INFO_SIMD = 1
"""Whether SIMD-accelerated code paths are enabled. Output type: `bool *`."""
comptime GHOSTTY_BUILD_INFO_KITTY_GRAPHICS = 2
"""Whether this build includes the `%kitty_graphics` feature, which provides the Kitty graphics protocol and the `ghostty_kitty_graphics_*` functions. Output type: `bool *`."""
comptime GHOSTTY_BUILD_INFO_TMUX_CONTROL_MODE = 3
"""Whether tmux control mode support is available. Output type: `bool *`."""
comptime GHOSTTY_BUILD_INFO_OPTIMIZE = 4
"""The optimization mode the library was built with. Output type: `GhosttyOptimizeMode *`."""
comptime GHOSTTY_BUILD_INFO_VERSION_STRING = 5
"""The full version string (e.g. "1.2.3" or "1.2.3-dev+abcdef"). Output type: `GhosttyString *`."""
comptime GHOSTTY_BUILD_INFO_VERSION_MAJOR = 6
"""The major version number. Output type: `size_t *`."""
comptime GHOSTTY_BUILD_INFO_VERSION_MINOR = 7
"""The minor version number. Output type: `size_t *`."""
comptime GHOSTTY_BUILD_INFO_VERSION_PATCH = 8
"""The patch version number. Output type: `size_t *`."""
comptime GHOSTTY_BUILD_INFO_VERSION_PRE = 9
"""The pre metadata string (e.g. "alpha", "beta", "dev"). Output type: `GhosttyString *`."""
comptime GHOSTTY_BUILD_INFO_VERSION_BUILD = 10
"""The build metadata string (e.g. commit hash). Output type: `GhosttyString *`."""
comptime GHOSTTY_BUILD_INFO_FEATURE_SNAPSHOT = 11
"""Whether this build includes the `%snapshot` feature, which provides the `ghostty_snapshot_*` functions. Output type: `bool *`."""
comptime GHOSTTY_BUILD_INFO_FEATURE_FORMATTER = 12
"""Whether this build includes the `%formatter` feature, which provides the `ghostty_formatter_*` functions. Output type: `bool *`."""
comptime GHOSTTY_BUILD_INFO_FEATURE_SELECTION = 13
"""Whether this build includes the `%selection` feature, which provides the `ghostty_terminal_select_*`, `ghostty_terminal_selection_*` and `ghostty_selection_gesture_*` functions. Output type: `bool *`."""
comptime GHOSTTY_BUILD_INFO_FEATURE_SEARCH = 14
"""Whether this build includes the `%search` feature, which provides the `ghostty_search_*` functions. Output type: `bool *`."""
comptime GHOSTTY_BUILD_INFO_FEATURE_RENDER_STATE = 15
"""Whether this build includes the `%render_state` feature, which provides the `ghostty_render_state_*` functions. Output type: `bool *`."""
comptime GHOSTTY_BUILD_INFO_FEATURE_INPUT_ENCODE = 16
"""Whether this build includes the `%input_encode` feature, which provides the key, mouse, focus and paste encoding functions. Output type: `bool *`."""
comptime GHOSTTY_BUILD_INFO_FEATURE_COLOR = 17
"""Whether this build includes the `%color` feature, which provides the `ghostty_color_*` functions. Output type: `bool *`."""
comptime GHOSTTY_BUILD_INFO_FEATURE_GRID_INTROSPECTION = 18
"""Whether this build includes the `%grid_introspection` feature, which provides the `ghostty_grid_ref_*`, `ghostty_tracked_grid_ref_*`, `ghostty_cell_get*` and `ghostty_row_get*` functions. Output type: `bool *`."""
comptime GHOSTTY_BUILD_INFO_FEATURE_GLYPH_PROTOCOL = 19
"""Whether this build includes the `%glyph_protocol` feature, which lets applications register custom glyphs with Ghostty's glyph protocol. Output type: `bool *`."""


def ghostty_build_info(data: GhosttyBuildInfo, out_value: MutPointer[NoneType, _]) -> GhosttyResult:
    """Read one fact about how the library was built.

    Args:
        data: One of the `GHOSTTY_BUILD_INFO_*` constants.
        out_value: Receives the value; its type depends on `data`.

    Returns:
        The result code: `GHOSTTY_UNSUPPORTED` if this library does not know `data`.
    """
    return ghostty()._fn_ghostty_build_info(data, out_value)


def ghostty_version() -> ImmutExternalPointer[c_char]:
    """Get the loaded library's version string.

    Returns:
        A NUL-terminated string the library owns.
    """
    return ghostty()._fn_ghostty_version()
