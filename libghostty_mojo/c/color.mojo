"""C types and constants for the `libghostty-vt` color API (`ghostty/vt/color.h`).

`GhosttyColorRgb` and `GhosttyColorPaletteIndex` live in `c/types.mojo`,
since the SGR and terminal APIs use them too.
"""

from libghostty_mojo.c.types import GhosttyColorRgb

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
