"""What the loaded `libghostty-vt` is: its version, how it was built and which features it has.

Check these when your program has to adapt to the library it loaded, such as
offering images only when the library has Kitty graphics. The values never
change while the program runs.

```mojo
from libghostty_mojo import build_info, version

def main() raises:
    print(version())                 # 1.1.0
    var info = build_info()
    print(info.major, info.minor)    # 1 1
    print(info.kitty_graphics)       # True on desktop builds
```
"""

from std.ffi import c_char, c_size_t

from libghostty_mojo._ptr import _Out
from libghostty_mojo.c.api import ghostty_ffi
from libghostty_mojo.c.bindings import _check
from libghostty_mojo.c.build_info import (
    GHOSTTY_BUILD_INFO_FEATURE_COLOR,
    GHOSTTY_BUILD_INFO_FEATURE_FORMATTER,
    GHOSTTY_BUILD_INFO_FEATURE_GLYPH_PROTOCOL,
    GHOSTTY_BUILD_INFO_FEATURE_GRID_INTROSPECTION,
    GHOSTTY_BUILD_INFO_FEATURE_INPUT_ENCODE,
    GHOSTTY_BUILD_INFO_FEATURE_RENDER_STATE,
    GHOSTTY_BUILD_INFO_FEATURE_SEARCH,
    GHOSTTY_BUILD_INFO_FEATURE_SELECTION,
    GHOSTTY_BUILD_INFO_FEATURE_SNAPSHOT,
    GHOSTTY_BUILD_INFO_KITTY_GRAPHICS,
    GHOSTTY_BUILD_INFO_OPTIMIZE,
    GHOSTTY_BUILD_INFO_SIMD,
    GHOSTTY_BUILD_INFO_TMUX_CONTROL_MODE,
    GHOSTTY_BUILD_INFO_VERSION_BUILD,
    GHOSTTY_BUILD_INFO_VERSION_MAJOR,
    GHOSTTY_BUILD_INFO_VERSION_MINOR,
    GHOSTTY_BUILD_INFO_VERSION_PATCH,
    GHOSTTY_BUILD_INFO_VERSION_PRE,
    GHOSTTY_BUILD_INFO_VERSION_STRING,
    GhosttyBuildInfo,
    GhosttyOptimizeMode,
)
from libghostty_mojo.c.raw_bindings import c_bool
from libghostty_mojo.c.types import GHOSTTY_UNSUPPORTED, GhosttyString, ImmutExternalPointer


def version() -> String:
    """Get the loaded library's version.

    This is the library your program loaded, which can differ from the one
    the bindings were written for.

    Returns:
        The version, such as `"1.1.0"`, or `"1.2.0-dev+abc1234"` for a development build.
    """
    var text = ghostty_ffi()[].version().unsafe_bitcast[UInt8]()
    var length = 0
    while text[unsafe_offset=length] != 0:
        length += 1
    return String(unsafe_from_utf8=Span(unsafe_ptr=text, length=length))


def _flag(data: GhosttyBuildInfo) raises -> Bool:
    """Read a yes/no build fact.

    Args:
        data: The `GHOSTTY_BUILD_INFO_*` key.

    Returns:
        The value, or False if the library is too old to know the key.

    Raises:
        Error: If the query failed.
    """
    var value = _Out(c_bool(0))
    var code = ghostty_ffi()[].build_info(data, value.any())
    if code == GHOSTTY_UNSUPPORTED:
        return False
    _check(code, "ghostty_build_info")
    return value.value() != 0


def _number(data: GhosttyBuildInfo) raises -> Int:
    """Read a numeric build fact.

    Args:
        data: The `GHOSTTY_BUILD_INFO_*` key.

    Returns:
        The value.

    Raises:
        Error: If the query failed.
    """
    var value = _Out(c_size_t(0))
    _check(ghostty_ffi()[].build_info(data, value.any()), "ghostty_build_info")
    return Int(value.value())


def _text(data: GhosttyBuildInfo) raises -> String:
    """Read a string build fact.

    Args:
        data: The `GHOSTTY_BUILD_INFO_*` key.

    Returns:
        An owned copy, empty when the library has no value.

    Raises:
        Error: If the query failed.
    """
    var value = _Out(GhosttyString.empty())
    _check(ghostty_ffi()[].build_info(data, value.any()), "ghostty_build_info")
    return value.value().to_string()


@fieldwise_init
struct BuildInfo(Copyable, Movable, Writable):
    """How the loaded `libghostty-vt` was built. Read it with `build_info()`."""

    var version: String
    """The full version, such as `"1.1.0"`."""
    var major: Int
    """The major version number."""
    var minor: Int
    """The minor version number."""
    var patch: Int
    """The patch version number."""
    var pre: String
    """Pre-release metadata such as `"dev"`; empty for a release."""
    var build: String
    """Build metadata such as a commit hash; empty if there is none."""
    var optimize: GhosttyOptimizeMode
    """The optimization mode: one of the `GHOSTTY_OPTIMIZE_*` constants."""
    var simd: Bool
    """Whether SIMD code paths are on."""
    var kitty_graphics: Bool
    """Whether the Kitty graphics protocol is available."""
    var tmux_control_mode: Bool
    """Whether tmux control mode is available."""
    var snapshot: Bool
    """Whether the snapshot functions are available."""
    var formatter: Bool
    """Whether `Formatter` is available."""
    var selection: Bool
    """Whether selection is available."""
    var search: Bool
    """Whether `Search` is available."""
    var render_state: Bool
    """Whether `RenderState` is available."""
    var input_encode: Bool
    """Whether the key, mouse, focus and paste encoders are available."""
    var color: Bool
    """Whether the `libghostty_mojo.color` functions are available."""
    var grid_introspection: Bool
    """Whether `GridRef`, cells and rows are available."""
    var glyph_protocol: Bool
    """Whether programs can register custom glyphs."""


def build_info() raises -> BuildInfo:
    """Read how the loaded library was built.

    A feature the library is too old to report shows as False.

    Returns:
        The build info.

    Raises:
        Error: If a query failed.
    """
    var optimize = _Out(GhosttyOptimizeMode(0))
    _check(ghostty_ffi()[].build_info(GHOSTTY_BUILD_INFO_OPTIMIZE, optimize.any()), "ghostty_build_info")
    return BuildInfo(
        _text(GHOSTTY_BUILD_INFO_VERSION_STRING),
        _number(GHOSTTY_BUILD_INFO_VERSION_MAJOR),
        _number(GHOSTTY_BUILD_INFO_VERSION_MINOR),
        _number(GHOSTTY_BUILD_INFO_VERSION_PATCH),
        _text(GHOSTTY_BUILD_INFO_VERSION_PRE),
        _text(GHOSTTY_BUILD_INFO_VERSION_BUILD),
        optimize.value(),
        _flag(GHOSTTY_BUILD_INFO_SIMD),
        _flag(GHOSTTY_BUILD_INFO_KITTY_GRAPHICS),
        _flag(GHOSTTY_BUILD_INFO_TMUX_CONTROL_MODE),
        _flag(GHOSTTY_BUILD_INFO_FEATURE_SNAPSHOT),
        _flag(GHOSTTY_BUILD_INFO_FEATURE_FORMATTER),
        _flag(GHOSTTY_BUILD_INFO_FEATURE_SELECTION),
        _flag(GHOSTTY_BUILD_INFO_FEATURE_SEARCH),
        _flag(GHOSTTY_BUILD_INFO_FEATURE_RENDER_STATE),
        _flag(GHOSTTY_BUILD_INFO_FEATURE_INPUT_ENCODE),
        _flag(GHOSTTY_BUILD_INFO_FEATURE_COLOR),
        _flag(GHOSTTY_BUILD_INFO_FEATURE_GRID_INTROSPECTION),
        _flag(GHOSTTY_BUILD_INFO_FEATURE_GLYPH_PROTOCOL),
    )
