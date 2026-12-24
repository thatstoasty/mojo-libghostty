from ghoul.ghostty.color import GHOSTTY_COLOR_NAMED_BRIGHT_WHITE, GhosttyColorPaletteMask
from ghoul.ghostty.types import GhosttyColorRgb
from harness import run_suite
from std.testing import TestSuite, assert_almost_equal, assert_equal, assert_false, assert_raises, assert_true

from ghoul import (
    contrast_ratio,
    default_palette,
    generate_palette,
    luminance,
    parse_color,
    parse_palette_entry,
    parse_x11_color,
    perceived_luminance,
    x11_colors,
)


def rgb(r: UInt8, g: UInt8, b: UInt8) -> GhosttyColorRgb:
    return GhosttyColorRgb(r, g, b)


def test_parse_hex() raises -> None:
    assert_equal(parse_color("#ff8000").value(), rgb(255, 128, 0))
    assert_equal(parse_color("ff8000").value(), rgb(255, 128, 0))
    assert_equal(parse_color("#f80").value(), rgb(255, 136, 0))
    assert_equal(parse_color("  #ff8000\t").value(), rgb(255, 128, 0))


def test_parse_rgb_spec() raises -> None:
    assert_equal(parse_color("rgb:ff/80/00").value(), rgb(255, 128, 0))
    assert_equal(parse_color("rgbi:1/0/0").value(), rgb(255, 0, 0))


def test_parse_x11_name() raises -> None:
    assert_equal(parse_color("SteelBlue").value(), rgb(70, 130, 180))
    assert_equal(parse_x11_color(" steel blue ").value(), rgb(70, 130, 180))


def test_parse_x11_rejects_hex() raises -> None:
    assert_false(parse_x11_color("#ff8000"))


def test_parse_failure() raises -> None:
    assert_false(parse_color("not a color"))
    assert_false(parse_color(""))


def test_palette_entry() raises -> None:
    var entry = parse_palette_entry("4=#1e66f5").value()
    assert_equal(entry.index, 4)
    assert_equal(entry.color, rgb(0x1E, 0x66, 0xF5))
    assert_equal(parse_palette_entry(" 0x10 = red ").value().index, 16)


def test_palette_entry_failures() raises -> None:
    assert_false(parse_palette_entry("256=red"))
    assert_false(parse_palette_entry("red"))
    assert_false(parse_palette_entry("4=nope"))


def test_default_palette() raises -> None:
    var palette = default_palette()
    assert_equal(len(palette), 256)
    assert_equal(palette[16], rgb(0, 0, 0))  # The cube starts at black.
    assert_equal(palette[231], rgb(255, 255, 255))  # And ends at white.
    assert_equal(palette[232], rgb(8, 8, 8))  # The gray ramp.
    assert_equal(palette[255], rgb(238, 238, 238))


def test_generate_palette_ramp_runs_background_to_foreground() raises -> None:
    var palette = generate_palette(rgb(0, 0, 0), rgb(255, 255, 255))
    assert_equal(len(palette), 256)
    assert_equal(palette[0], default_palette()[0])  # 0-15 come from the base.
    assert_true(luminance(palette[232]) < luminance(palette[255]))


def test_generate_palette_light_theme() raises -> None:
    var white = rgb(255, 255, 255)
    var black = rgb(0, 0, 0)
    # Not harmonious: the cube runs dark to light even on a light theme.
    var plain = generate_palette(white, black)
    assert_equal(plain[16], black)
    assert_equal(plain[231], white)
    # Harmonious: the cube keeps the background-to-foreground direction.
    var harmonious = generate_palette(white, black, harmonious=True)
    assert_equal(harmonious[16], white)


def test_generate_palette_keeps_indices() raises -> None:
    var base = default_palette()
    base[20] = rgb(1, 2, 3)
    base[21] = rgb(1, 2, 3)
    var palette = generate_palette(rgb(0, 0, 0), rgb(255, 255, 255), base=base^, keep=[20])
    assert_equal(palette[20], rgb(1, 2, 3))
    assert_true(palette[21] != rgb(1, 2, 3))


def test_generate_palette_checks_arguments() raises -> None:
    var short: List[GhosttyColorRgb] = [rgb(0, 0, 0)]
    with assert_raises(contains="256 colors"):
        _ = generate_palette(rgb(0, 0, 0), rgb(255, 255, 255), base=short^)
    with assert_raises(contains="out of range"):
        _ = generate_palette(rgb(0, 0, 0), rgb(255, 255, 255), keep=[256])


def test_luminance() raises -> None:
    assert_almost_equal(luminance(rgb(255, 255, 255)), 1.0)
    assert_almost_equal(luminance(rgb(0, 0, 0)), 0.0)
    assert_true(perceived_luminance(rgb(255, 255, 255)) > 0.5)
    assert_true(perceived_luminance(rgb(0, 0, 0)) < 0.5)


def test_contrast() raises -> None:
    assert_almost_equal(contrast_ratio(rgb(0, 0, 0), rgb(255, 255, 255)), 21.0)
    assert_almost_equal(contrast_ratio(rgb(255, 255, 255), rgb(0, 0, 0)), 21.0)
    assert_almost_equal(contrast_ratio(rgb(9, 9, 9), rgb(9, 9, 9)), 1.0)


def test_x11_colors() raises -> None:
    var colors = x11_colors()
    assert_true(len(colors) > 700)
    var found = False
    for entry in colors:
        if entry.name == "SteelBlue":
            assert_equal(entry.color, rgb(70, 130, 180))
            found = True
    assert_true(found)


def test_palette_mask() raises -> None:
    var mask = GhosttyColorPaletteMask()
    mask.set(GHOSTTY_COLOR_NAMED_BRIGHT_WHITE)
    mask.set(200)
    assert_true(mask.is_set(15))
    assert_true(mask.is_set(200))
    assert_false(mask.is_set(14))
    assert_false(mask.is_set(201))


def main() raises:
    run_suite(TestSuite.discover_tests[__functions_in_module()]())
