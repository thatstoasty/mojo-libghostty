"""C types and constants for the `libghostty-vt` color API (`ghostty/vt/color.h`).

`GhosttyColorRgb` and `GhosttyColorPaletteIndex` live in `c/types.mojo`,
since the SGR and terminal APIs use them too.
"""

from std.ffi import c_char, c_size_t
from libghostty_mojo.ghostty.api import ghostty
from libghostty_mojo.ghostty.handle import c_bool
from libghostty_mojo.ghostty.types import (
    GhosttyColorRgb,
    GhosttyResult,
    ImmutExternalPointer,
    MutExternalPointer,
)

comptime GHOSTTY_COLOR_PALETTE_SIZE = 256
"""Entries in a terminal palette."""

comptime GHOSTTY_COLOR_NAMED_BLACK = 0
"""Palette index of black."""
comptime GHOSTTY_COLOR_NAMED_RED = 1
"""Palette index of red."""
comptime GHOSTTY_COLOR_NAMED_GREEN = 2
"""Palette index of green."""
comptime GHOSTTY_COLOR_NAMED_YELLOW = 3
"""Palette index of yellow."""
comptime GHOSTTY_COLOR_NAMED_BLUE = 4
"""Palette index of blue."""
comptime GHOSTTY_COLOR_NAMED_MAGENTA = 5
"""Palette index of magenta."""
comptime GHOSTTY_COLOR_NAMED_CYAN = 6
"""Palette index of cyan."""
comptime GHOSTTY_COLOR_NAMED_WHITE = 7
"""Palette index of white."""
comptime GHOSTTY_COLOR_NAMED_BRIGHT_BLACK = 8
"""Palette index of bright black."""
comptime GHOSTTY_COLOR_NAMED_BRIGHT_RED = 9
"""Palette index of bright red."""
comptime GHOSTTY_COLOR_NAMED_BRIGHT_GREEN = 10
"""Palette index of bright green."""
comptime GHOSTTY_COLOR_NAMED_BRIGHT_YELLOW = 11
"""Palette index of bright yellow."""
comptime GHOSTTY_COLOR_NAMED_BRIGHT_BLUE = 12
"""Palette index of bright blue."""
comptime GHOSTTY_COLOR_NAMED_BRIGHT_MAGENTA = 13
"""Palette index of bright magenta."""
comptime GHOSTTY_COLOR_NAMED_BRIGHT_CYAN = 14
"""Palette index of bright cyan."""
comptime GHOSTTY_COLOR_NAMED_BRIGHT_WHITE = 15
"""Palette index of bright white."""


@fieldwise_init
struct GhosttyColorPaletteMask(TrivialRegisterPassable):
    """A 256-bit set of palette indices. Mirrors the C `GhosttyColorPaletteMask` struct.

    Index `i` is in the set when bit `i & 63` of word `i >> 6` is 1.
    """

    var bits0: UInt64
    """Indices 0-63."""
    var bits1: UInt64
    """Indices 64-127."""
    var bits2: UInt64
    """Indices 128-191."""
    var bits3: UInt64
    """Indices 192-255."""

    def __init__(out self):
        """Create an empty mask."""
        self = Self(0, 0, 0, 0)

    def set(mut self, index: UInt8):
        """Add an index to the set.

        Args:
            index: The palette index.
        """
        var bit = UInt64(1) << UInt64(index & 63)
        var word = index >> 6
        if word == 0:
            self.bits0 |= bit
        elif word == 1:
            self.bits1 |= bit
        elif word == 2:
            self.bits2 |= bit
        else:
            self.bits3 |= bit

    def is_set(self, index: UInt8) -> Bool:
        """Check whether an index is in the set.

        Args:
            index: The palette index.

        Returns:
            True if the index is in the set.
        """
        var bit = UInt64(1) << UInt64(index & 63)
        var word = index >> 6
        var bits = self.bits0 if word == 0 else (self.bits1 if word == 1 else (self.bits2 if word == 2 else self.bits3))
        return (bits & bit) != 0


struct GhosttyColorX11Entry(Copyable, Movable):
    """An entry in the X11 color name table. Mirrors the C `GhosttyColorX11Entry` struct.

    Read only through the pointer `ghostty_color_x11_names` returns.
    """

    var name: UInt
    """Address of the NUL-terminated name, or 0 for the table's end."""
    var color: GhosttyColorRgb
    """The color."""
    var _pad0: UInt8
    """Padding to 16 bytes."""
    var _pad1: UInt32
    """Padding to 16 bytes."""


def ghostty_color_parse_x11(
    name: ImmPointer[c_char, _], name_len: c_size_t, out_color: MutPointer[GhosttyColorRgb, _]
) -> GhosttyResult:
    """Look up an X11 color name, ignoring case and surrounding blanks.

    Args:
        name: The name bytes.
        name_len: The length of `name` in bytes.
        out_color: Receives the color.

    Returns:
        The result code: `GHOSTTY_INVALID_VALUE` if no color has that name.
    """
    return ghostty()._fn_ghostty_color_parse_x11(name, name_len, out_color)


def ghostty_color_parse(
    value: ImmPointer[c_char, _], value_len: c_size_t, out_color: MutPointer[GhosttyColorRgb, _]
) -> GhosttyResult:
    """Parse a color: an X11 name, hex in 3, 6, 9 or 12 digits, or `rgb:`/`rgbi:` syntax.

    Args:
        value: The color bytes.
        value_len: The length of `value` in bytes.
        out_color: Receives the color.

    Returns:
        The result code: `GHOSTTY_INVALID_VALUE` if parsing failed.
    """
    return ghostty()._fn_ghostty_color_parse(value, value_len, out_color)


def ghostty_color_parse_palette_entry(
    value: ImmPointer[c_char, _],
    value_len: c_size_t,
    out_index: MutPointer[UInt8, _],
    out_color: MutPointer[GhosttyColorRgb, _],
) -> GhosttyResult:
    """Parse a Ghostty `palette` config entry, `N=COLOR`.

    Args:
        value: The entry bytes.
        value_len: The length of `value` in bytes.
        out_index: Receives the palette index.
        out_color: Receives the color.

    Returns:
        The result code: `GHOSTTY_INVALID_VALUE` if parsing failed.
    """
    return ghostty()._fn_ghostty_color_parse_palette_entry(value, value_len, out_index, out_color)


def ghostty_color_palette_default(out_palette: MutPointer[GhosttyColorRgb, _]):
    """Write Ghostty's default 256-color palette.

    Args:
        out_palette: Receives exactly 256 colors.
    """
    ghostty()._fn_ghostty_color_palette_default(out_palette)


def ghostty_color_palette_generate(
    base: Optional[ImmPointer[GhosttyColorRgb, _]],
    skip: Optional[ImmPointer[GhosttyColorPaletteMask, _]],
    background: ImmPointer[GhosttyColorRgb, _],
    foreground: ImmPointer[GhosttyColorRgb, _],
    harmonious: Bool,
    out_palette: MutPointer[GhosttyColorRgb, _],
):
    """Generate a 256-color palette: the cube and gray ramp from a base palette and the terminal colors.

    Args:
        base: 256 base colors, or None for Ghostty's default palette.
        skip: Indices to keep from `base`, or None for none beyond 0-15.
        background: The terminal background.
        foreground: The terminal foreground.
        harmonious: For light themes, keep the background-to-foreground direction.
        out_palette: Receives exactly 256 colors. May be `base`.
    """
    ghostty()._fn_ghostty_color_palette_generate(
        base, skip, background, foreground, c_bool(1 if harmonious else 0), out_palette
    )


def ghostty_color_luminance(color: ImmPointer[GhosttyColorRgb, _]) -> Float64:
    """Calculate W3C relative luminance.

    Args:
        color: The color.

    Returns:
        0.0 for black to 1.0 for white.
    """
    return ghostty()._fn_ghostty_color_luminance(color)


def ghostty_color_perceived_luminance(color: ImmPointer[GhosttyColorRgb, _]) -> Float64:
    """Calculate perceived luminance; Ghostty treats a background above 0.5 as light.

    Args:
        color: The color.

    Returns:
        0.0 for black to 1.0 for white.
    """
    return ghostty()._fn_ghostty_color_perceived_luminance(color)


def ghostty_color_contrast(a: ImmPointer[GhosttyColorRgb, _], b: ImmPointer[GhosttyColorRgb, _]) -> Float64:
    """Calculate the WCAG contrast ratio of two colors.

    Args:
        a: The first color.
        b: The second color.

    Returns:
        1.0 for identical colors to 21.0 for black and white.
    """
    return ghostty()._fn_ghostty_color_contrast(a, b)


def ghostty_color_x11_names() -> ImmutExternalPointer[GhosttyColorX11Entry]:
    """Get the X11 color name table, ended by an entry whose name is NULL.

    Returns:
        The first entry, in static memory.
    """
    return ghostty()._fn_ghostty_color_x11_names()


def ghostty_color_x11_name_count() -> c_size_t:
    """Count the X11 color name table's entries.

    Returns:
        The number of entries, not counting the terminator.
    """
    return ghostty()._fn_ghostty_color_x11_name_count()
