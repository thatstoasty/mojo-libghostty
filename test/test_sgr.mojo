from std.testing import TestSuite, assert_equal, assert_false, assert_raises, assert_true

from libghostty_mojo import SGR_SEPARATOR_COLON, SGR_SEPARATOR_SEMICOLON, SgrParser
from libghostty_mojo.ghostty.types import (
    GhosttyColorRgb,
    GHOSTTY_SGR_ATTR_BOLD,
    GHOSTTY_SGR_ATTR_DIRECT_COLOR_FG,
    GHOSTTY_SGR_ATTR_FG_8,
    GHOSTTY_SGR_ATTR_ITALIC,
    GHOSTTY_SGR_ATTR_RESET_BOLD,
    GHOSTTY_SGR_ATTR_UNDERLINE,
    GHOSTTY_SGR_ATTR_UNSET,
    GHOSTTY_SGR_UNDERLINE_SINGLE,
)


def test_single_bold() raises -> None:
    var parser = SgrParser()
    var attrs = parser.parse([1])
    assert_equal(len(attrs), 1)
    assert_equal(attrs[0].tag, GHOSTTY_SGR_ATTR_BOLD)


def test_multiple_attributes() raises -> None:
    var parser = SgrParser()
    var attrs = parser.parse([1, 3, 22])
    assert_equal(len(attrs), 3)
    assert_equal(attrs[0].tag, GHOSTTY_SGR_ATTR_BOLD)
    assert_equal(attrs[1].tag, GHOSTTY_SGR_ATTR_ITALIC)
    assert_equal(attrs[2].tag, GHOSTTY_SGR_ATTR_RESET_BOLD)


def test_palette_foreground_carries_index() raises -> None:
    var parser = SgrParser()
    var attrs = parser.parse([31])
    assert_equal(len(attrs), 1)
    assert_equal(attrs[0].tag, GHOSTTY_SGR_ATTR_FG_8)
    # 31 is "red", which is index 1 of the 8-color palette.
    assert_equal(attrs[0].value_u8(), 1)


def test_underline_style() raises -> None:
    var parser = SgrParser()
    var attrs = parser.parse([4])
    assert_equal(len(attrs), 1)
    assert_equal(attrs[0].tag, GHOSTTY_SGR_ATTR_UNDERLINE)
    assert_equal(attrs[0].value_i32(), GHOSTTY_SGR_UNDERLINE_SINGLE)


def test_direct_color_foreground() raises -> None:
    var parser = SgrParser()
    # 38;2;R;G;B sets a 24-bit foreground color.
    var attrs = parser.parse([38, 2, 10, 20, 30])
    assert_equal(len(attrs), 1)
    assert_equal(attrs[0].tag, GHOSTTY_SGR_ATTR_DIRECT_COLOR_FG)
    assert_equal(attrs[0].value_rgb(), GhosttyColorRgb(10, 20, 30))


def test_colon_separated_direct_color() raises -> None:
    var parser = SgrParser()
    var params: List[UInt16] = [38, 2, 10, 20, 30]
    var separators: List[UInt8] = [
        SGR_SEPARATOR_SEMICOLON,
        SGR_SEPARATOR_COLON,
        SGR_SEPARATOR_COLON,
        SGR_SEPARATOR_COLON,
        SGR_SEPARATOR_COLON,
    ]
    parser.set_params(params^, separators^)

    var attr = parser.next_attribute()
    assert_true(Bool(attr))
    assert_equal(attr.value().tag, GHOSTTY_SGR_ATTR_DIRECT_COLOR_FG)
    assert_equal(attr.value().value_rgb(), GhosttyColorRgb(10, 20, 30))


def test_empty_params_is_a_reset() raises -> None:
    # An empty SGR sequence (`ESC [ m`) means `ESC [ 0 m`, so the parser yields a
    # single UNSET attribute rather than nothing at all.
    var parser = SgrParser()
    var implicit = parser.parse(List[UInt16]())
    var explicit = parser.parse([0])
    assert_equal(len(implicit), 1)
    assert_equal(implicit[0].tag, GHOSTTY_SGR_ATTR_UNSET)
    assert_equal(len(explicit), 1)
    assert_equal(explicit[0].tag, GHOSTTY_SGR_ATTR_UNSET)


def test_next_attribute_exhausts() raises -> None:
    var parser = SgrParser()
    parser.set_params([1])
    assert_true(Bool(parser.next_attribute()))
    assert_false(Bool(parser.next_attribute()))


def test_mismatched_lengths_raise() raises -> None:
    var parser = SgrParser()
    var params: List[UInt16] = [1, 2]
    var separators: List[UInt8] = [SGR_SEPARATOR_SEMICOLON]
    with assert_raises():
        parser.set_params(params^, separators^)


def test_parser_is_reusable() raises -> None:
    var parser = SgrParser()
    var first = parser.parse([1])
    var second = parser.parse([3])
    assert_equal(first[0].tag, GHOSTTY_SGR_ATTR_BOLD)
    assert_equal(second[0].tag, GHOSTTY_SGR_ATTR_ITALIC)


def main() raises -> None:
    TestSuite.discover_tests[__functions_in_module()]().run()
