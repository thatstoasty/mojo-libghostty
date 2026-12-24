"""Read a theme, pick readable text colors, measure text, and check the loaded library."""

from libghostty_mojo import (
    build_info,
    contrast_ratio,
    generate_palette,
    parse_color,
    parse_palette_entry,
    perceived_luminance,
    text_width,
    version,
)
from libghostty_mojo.ghostty.types import GhosttyColorRgb


def main() raises:
    print("libghostty-vt", version())
    var info = build_info()
    print("kitty graphics:", info.kitty_graphics, "| snapshots:", info.snapshot)

    # A light theme, as lines from a Ghostty config file.
    var background = parse_color("#eff1f5").value()
    var foreground = parse_color("rgb:4c/4f/69").value()
    var theme: List[String] = ["0=#5c5f77", "1=#d20f39", "2=#40a02b", "4=#1e66f5"]
    print("light background:", perceived_luminance(background) > 0.5)

    # Fill in the 256-color palette around the theme's own colors.
    var palette = generate_palette(background, foreground)
    var keep = List[Int]()
    for line in theme:
        var entry = parse_palette_entry(line).value()
        palette[Int(entry.index)] = entry.color
        keep.append(Int(entry.index))
    palette = generate_palette(background, foreground, base=palette^, keep=keep)
    print("blue:", palette[4], "| cube corner:", palette[16], "| gray ramp:", palette[232], "to", palette[255])

    # Which of the 16 base colors are readable as text on the background?
    for index in range(16):
        var ratio = contrast_ratio(palette[index], background)
        if ratio >= 4.5:
            print("  readable:", index, palette[index], "contrast", Float64(Int(ratio * 10)) / 10)

    # Measure text the way the terminal will lay it out.
    for text in ["ls -la", "日本語", "👍🏽 ok", "👨‍👩‍👧"]:
        print(
            repr(text),
            "is",
            text_width(text),
            "cells,",
            text_width(text, grapheme_clustering=False),
            "without clustering",
        )
