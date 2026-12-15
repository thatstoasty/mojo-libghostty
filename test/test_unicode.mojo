from std.testing import TestSuite, assert_equal

from libghostty_mojo import codepoint_width, first_grapheme, text_width


def test_codepoint_widths() raises -> None:
    assert_equal(codepoint_width(0x61), 1)  # a
    assert_equal(codepoint_width(0x65E5), 2)  # 日
    assert_equal(codepoint_width(0x1F600), 2)  # 😀
    assert_equal(codepoint_width(0x301), 0)  # Combining acute accent.
    assert_equal(codepoint_width(0x200D), 0)  # Zero-width joiner.
    assert_equal(codepoint_width(0x110000), 1)  # Past Unicode: 1, never an error.


def test_codepoint_width_of_codepoint() raises -> None:
    for codepoint in "日".codepoints():
        assert_equal(codepoint_width(codepoint), 2)


def test_text_width() raises -> None:
    assert_equal(text_width(""), 0)
    assert_equal(text_width("hello"), 5)
    assert_equal(text_width("héllo"), 5)
    assert_equal(text_width("日本語"), 6)
    assert_equal(text_width("é"), 1)  # e plus a combining accent.


def test_clusters_count_once() raises -> None:
    assert_equal(text_width("👍🏽"), 2)  # Skin tone modifier.
    assert_equal(text_width("👨‍👩‍👧"), 2)  # ZWJ family.
    assert_equal(text_width("❤️"), 2)  # VS16 asks for emoji presentation.
    assert_equal(text_width("❤"), 1)


def test_without_grapheme_clustering() raises -> None:
    assert_equal(text_width("👍🏽", grapheme_clustering=False), 4)
    assert_equal(text_width("👨‍👩‍👧", grapheme_clustering=False), 6)
    assert_equal(text_width("❤️", grapheme_clustering=False), 1)


def test_first_grapheme() raises -> None:
    var codepoints: List[UInt32] = [0x1F44D, 0x1F3FD, 0x61]
    var cluster = first_grapheme(codepoints)
    assert_equal(cluster.length, 2)
    assert_equal(cluster.width, 2)
    var empty = List[UInt32]()
    assert_equal(first_grapheme(empty).length, 0)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
