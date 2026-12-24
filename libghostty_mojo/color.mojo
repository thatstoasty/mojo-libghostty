"""Ghostty's color rules: color strings, the 256-color palette, X11 names, luminance and contrast.

Use these when your app has to agree with Ghostty about what a color means,
such as reading a theme file, or to pick UI colors from a background's
luminance. None of them needs a terminal.

```mojo
from libghostty_mojo import contrast_ratio, default_palette, parse_color

def main():
    var accent = parse_color("#ff8000").value()
    print(accent)                                    # #ff8000
    print(parse_color("rgb:ff/80/00").value() == accent)   # True
    var palette = default_palette()
    print(contrast_ratio(palette[0], palette[15]) > 4.5)   # True
```
"""

from std.ffi import c_char, c_size_t

from libghostty_mojo.ghostty.color import (
    ghostty_color_contrast,
    ghostty_color_luminance,
    ghostty_color_palette_default,
    ghostty_color_palette_generate,
    ghostty_color_parse,
    ghostty_color_parse_palette_entry,
    ghostty_color_parse_x11,
    ghostty_color_perceived_luminance,
    ghostty_color_x11_name_count,
    ghostty_color_x11_names,
)
from libghostty_mojo.ghostty.color import GHOSTTY_COLOR_PALETTE_SIZE, GhosttyColorPaletteMask
from libghostty_mojo.ghostty.types import GHOSTTY_SUCCESS, GhosttyColorRgb, ImmutExternalPointer, MutExternalPointer


@fieldwise_init
struct PaletteEntry(ImplicitlyCopyable, Movable, Writable):
    """A parsed `N=COLOR` palette entry."""

    var index: UInt8
    """The palette index."""
    var color: GhosttyColorRgb
    """The color."""


@fieldwise_init
struct X11Color(Copyable, Movable, Writable):
    """An entry in Ghostty's X11 color name table."""

    var name: String
    """The name, spelled as in `rgb.txt`."""
    var color: GhosttyColorRgb
    """The color."""


def _text_ptr(text: StringSpan) -> Pointer[c_char, text.origin]:
    """Point C at a string's bytes.

    Args:
        text: The text.

    Returns:
        A pointer to the first byte, with the origin of the text.
    """
    return text.unsafe_ptr().unsafe_bitcast[c_char]()


def _black() -> GhosttyColorRgb:
    """Make black, the starting value of output slots.

    Returns:
        Black.
    """
    return GhosttyColorRgb(0, 0, 0)


def parse_color(text: StringSpan) -> Optional[GhosttyColorRgb]:
    """Parse a color the way Ghostty's config and OSC color sequences do.

    Accepts X11 names (`"dark orange"`), hex in 3, 6, 9 or 12 digits (the `#`
    is optional for 3 and 6 digits) and `rgb:R/G/B` or `rgbi:R/G/B`.
    Surrounding spaces and tabs are ignored.

    Args:
        text: The color.

    Returns:
        The color, or None if `text` is not one.
    """
    var color = _black()
    var code = ghostty_color_parse(_text_ptr(text), c_size_t(text.byte_length()), Pointer(to=color))
    if code != GHOSTTY_SUCCESS:
        return None
    return color


def parse_x11_color(name: StringSpan) -> Optional[GhosttyColorRgb]:
    """Look up an X11 color name, ignoring case and surrounding blanks.

    Args:
        name: The name, such as `"SteelBlue"`. Hex values are not accepted.

    Returns:
        The color, or None if no color has that name.
    """
    var color = _black()
    var code = ghostty_color_parse_x11(_text_ptr(name), c_size_t(name.byte_length()), Pointer(to=color))
    if code != GHOSTTY_SUCCESS:
        return None
    return color


def parse_palette_entry(text: StringSpan) -> Optional[PaletteEntry]:
    """Parse a Ghostty `palette` config entry, `N=COLOR`.

    `N` is 0 to 255, in decimal or with a `0x`, `0o` or `0b` prefix. `COLOR`
    takes anything `parse_color` does.

    Args:
        text: The entry, such as `"4=#1e66f5"`.

    Returns:
        The entry, or None if `text` is not one.
    """
    var index = UInt8(0)
    var color = _black()
    var code = ghostty_color_parse_palette_entry(
        _text_ptr(text), c_size_t(text.byte_length()), Pointer(to=index), Pointer(to=color)
    )
    if code != GHOSTTY_SUCCESS:
        return None
    return PaletteEntry(index, color)


def default_palette() -> List[GhosttyColorRgb]:
    """Get Ghostty's default 256-color palette.

    Returns:
        256 colors: Ghostty's 16 base colors, the xterm 6x6x6 cube and the gray ramp.
    """
    var palette = List[GhosttyColorRgb](length=GHOSTTY_COLOR_PALETTE_SIZE, fill=_black())
    ghostty_color_palette_default(palette.unsafe_ptr())
    return palette^


def generate_palette(
    background: GhosttyColorRgb,
    foreground: GhosttyColorRgb,
    var base: Optional[List[GhosttyColorRgb]] = None,
    keep: List[Int] = [],
    harmonious: Bool = False,
) raises -> List[GhosttyColorRgb]:
    """Generate a 256-color palette that fits a theme's background and foreground.

    Indices 0-15 come from `base`. The 6x6x6 cube (16-231) is interpolated in
    CIELAB from those colors, and the gray ramp (232-255) runs from the
    background to the foreground.

    Args:
        background: The terminal background.
        foreground: The terminal foreground.
        base: 256 colors to start from, or None for Ghostty's default palette.
        keep: More indices to copy from `base` unchanged, such as ones a theme sets.
        harmonious: For light themes, keep the background-to-foreground
            direction. When False the cube and ramp run dark to light.

    Returns:
        256 colors.

    Raises:
        Error: If `base` does not hold 256 colors or an index in `keep` is not 0 to 255.
    """
    var mask = GhosttyColorPaletteMask()
    for index in keep:
        if index < 0 or index > 255:
            raise Error(t"palette index {index} is out of range")
        mask.set(UInt8(index))
    var palette: List[GhosttyColorRgb]
    if base:
        if len(base.value()) != GHOSTTY_COLOR_PALETTE_SIZE:
            raise Error(t"a base palette needs 256 colors, not {len(base.value())}")
        palette = base.take()
    else:
        palette = default_palette()
    var generated = List[GhosttyColorRgb](length=GHOSTTY_COLOR_PALETTE_SIZE, fill=_black())
    ghostty_color_palette_generate(
        Optional(palette.unsafe_ptr().as_imm()),
        Optional(Pointer(to=mask).as_imm()),
        Pointer(to=background),
        Pointer(to=foreground),
        harmonious,
        generated.unsafe_ptr(),
    )
    return generated^


def luminance(color: GhosttyColorRgb) -> Float64:
    """Calculate the W3C relative luminance of a color.

    Args:
        color: The color.

    Returns:
        0.0 for black to 1.0 for white.
    """
    return ghostty_color_luminance(Pointer(to=color))


def perceived_luminance(color: GhosttyColorRgb) -> Float64:
    """Calculate how light a color looks.

    Ghostty treats a background as light when this is above 0.5.

    Args:
        color: The color.

    Returns:
        0.0 for black to 1.0 for white.
    """
    return ghostty_color_perceived_luminance(Pointer(to=color))


def contrast_ratio(a: GhosttyColorRgb, b: GhosttyColorRgb) -> Float64:
    """Calculate the WCAG contrast ratio of two colors.

    WCAG asks for at least 4.5 between body text and its background.

    Args:
        a: One color.
        b: The other color.

    Returns:
        1.0 for identical colors up to 21.0 for black and white.
    """
    return ghostty_color_contrast(Pointer(to=a), Pointer(to=b))


def x11_colors() -> List[X11Color]:
    """List Ghostty's X11 color names.

    Aliases are separate entries, such as `"medium spring green"` and
    `"MediumSpringGreen"`. `parse_x11_color` matches these names in any case.

    Returns:
        Every entry, in `rgb.txt` order.
    """
    var count = Int(ghostty_color_x11_name_count())
    var table = ghostty_color_x11_names()
    var colors = List[X11Color](capacity=count)
    for i in range(count):
        ref entry = table[unsafe_offset=i]
        if entry.name == 0:
            break
        var name = ImmutExternalPointer[UInt8](unsafe_from_address=Int(entry.name))
        var length = 0
        while name[unsafe_offset=length] != 0:
            length += 1
        colors.append(X11Color(String(unsafe_from_utf8=Span(unsafe_ptr=name, length=length)), entry.color.copy()))
    return colors^
