"""Decode SGR parameter sequences into styling attributes."""

from libghostty_mojo import SgrParser
from libghostty_mojo.ghostty.types import (
    GHOSTTY_SGR_ATTR_BOLD,
    GHOSTTY_SGR_ATTR_DIRECT_COLOR_BG,
    GHOSTTY_SGR_ATTR_DIRECT_COLOR_FG,
    GHOSTTY_SGR_ATTR_FG_8,
    GHOSTTY_SGR_ATTR_ITALIC,
    GHOSTTY_SGR_ATTR_UNDERLINE,
    GHOSTTY_SGR_ATTR_UNSET,
)


def describe(tag: Int32) -> String:
    if tag == GHOSTTY_SGR_ATTR_UNSET:
        return String("reset")
    elif tag == GHOSTTY_SGR_ATTR_BOLD:
        return String("bold")
    elif tag == GHOSTTY_SGR_ATTR_ITALIC:
        return String("italic")
    return String("tag ") + String(tag)


def main() raises:
    var parser = SgrParser()

    # `ESC [ 1 ; 3 ; 31 m` -- bold, italic, red foreground.
    for attr in parser.parse([1, 3, 31]):
        if attr.tag == GHOSTTY_SGR_ATTR_FG_8:
            print("palette foreground index", attr.value_u8())
        elif attr.tag == GHOSTTY_SGR_ATTR_UNDERLINE:
            print("underline style", attr.value_i32())
        else:
            print(describe(attr.tag))

    # `ESC [ 38 ; 2 ; 255 ; 128 ; 0 m` -- 24-bit orange foreground.
    for attr in parser.parse([38, 2, 255, 128, 0]):
        if attr.tag == GHOSTTY_SGR_ATTR_DIRECT_COLOR_FG:
            print("direct foreground", attr.value_rgb())
        elif attr.tag == GHOSTTY_SGR_ATTR_DIRECT_COLOR_BG:
            print("direct background", attr.value_rgb())
