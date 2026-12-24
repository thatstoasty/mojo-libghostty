from ghoul.ghostty.types import (
    GHOSTTY_SGR_ATTR_BOLD,
    GHOSTTY_SGR_ATTR_DIRECT_COLOR_FG,
    GHOSTTY_SGR_ATTR_FG_8,
    GHOSTTY_SGR_ATTR_ITALIC,
    GHOSTTY_SGR_ATTR_RESET_BOLD,
    GHOSTTY_SGR_ATTR_UNDERLINE,
    GHOSTTY_SGR_ATTR_UNKNOWN,
    GHOSTTY_SGR_ATTR_UNSET,
    GHOSTTY_SGR_UNDERLINE_CURLY,
    GHOSTTY_SGR_UNDERLINE_SINGLE,
    GhosttyColorRgb,
)
from harness import run_suite
from std.testing import TestSuite, assert_equal, assert_false, assert_raises, assert_true

from ghoul import SGR_SEPARATOR_COLON, SGR_SEPARATOR_SEMICOLON, SgrParser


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
        SGR_SEPARATOR_COLON,
        SGR_SEPARATOR_COLON,
        SGR_SEPARATOR_COLON,
        SGR_SEPARATOR_COLON,
        SGR_SEPARATOR_SEMICOLON,
    ]
    parser.set_params(params, separators)

    var attr = parser.next_attribute()
    assert_true(Bool(attr))
    assert_equal(attr.value().tag, GHOSTTY_SGR_ATTR_DIRECT_COLOR_FG)
    assert_equal(attr.value().value_rgb(), GhosttyColorRgb(10, 20, 30))


def test_colon_joins_the_next_parameter() raises -> None:
    # `4:3` is a curly underline; `4;3` is an underline, then italic.
    var parser = SgrParser()
    parser.set_params([4, 3], [SGR_SEPARATOR_COLON, SGR_SEPARATOR_SEMICOLON])
    var curly = parser.next_attribute().value().copy()
    assert_equal(curly.tag, GHOSTTY_SGR_ATTR_UNDERLINE)
    assert_equal(curly.value_i32(), GHOSTTY_SGR_UNDERLINE_CURLY)
    assert_false(Bool(parser.next_attribute()))

    parser.set_params([4, 3], [SGR_SEPARATOR_SEMICOLON, SGR_SEPARATOR_SEMICOLON])
    var single = parser.next_attribute().value().copy()
    assert_equal(single.tag, GHOSTTY_SGR_ATTR_UNDERLINE)
    assert_equal(single.value_i32(), GHOSTTY_SGR_UNDERLINE_SINGLE)
    assert_equal(parser.next_attribute().value().tag, GHOSTTY_SGR_ATTR_ITALIC)


def test_params_are_copied() raises -> None:
    var parser = SgrParser()
    var params: List[UInt16] = [1, 3]
    parser.set_params(params)
    params[0] = 9
    params[1] = 9
    assert_equal(parser.next_attribute().value().tag, GHOSTTY_SGR_ATTR_BOLD)
    assert_equal(parser.next_attribute().value().tag, GHOSTTY_SGR_ATTR_ITALIC)
    assert_equal(len(params), 2)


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


def test_unknown_attribute_keeps_its_params() raises -> None:
    var parser = SgrParser()
    parser.set_params([1, 999, 3])
    _ = parser.next_attribute()
    var attr = parser.next_attribute().value().copy()
    assert_equal(attr.tag, GHOSTTY_SGR_ATTR_UNKNOWN)
    var unknown = attr.value_unknown()
    assert_equal(Int(unknown.full_len), 3)
    assert_equal(unknown.full_ptr[unsafe_offset=1], 999)
    assert_equal(unknown.partial_ptr[], 999)
    # The pointers are into the parser, so it has to live until here.
    assert_equal(parser.next_attribute().value().tag, GHOSTTY_SGR_ATTR_ITALIC)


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
        parser.set_params(params, separators)


def test_parser_is_reusable() raises -> None:
    var parser = SgrParser()
    var first = parser.parse([1])
    var second = parser.parse([3])
    assert_equal(first[0].tag, GHOSTTY_SGR_ATTR_BOLD)
    assert_equal(second[0].tag, GHOSTTY_SGR_ATTR_ITALIC)


def main() raises -> None:
    run_suite(TestSuite.discover_tests[__functions_in_module()]())
