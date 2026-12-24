from ghoul.ghostty.effects import (
    GHOSTTY_COLOR_SCHEME_DARK,
    GHOSTTY_COLOR_SCHEME_LIGHT,
    GHOSTTY_MODE_REPORT_NOT_RECOGNIZED,
    GHOSTTY_MODE_REPORT_RESET,
    GHOSTTY_MODE_REPORT_SET,
    GHOSTTY_SIZE_REPORT_CSI_14_T,
    GHOSTTY_SIZE_REPORT_CSI_16_T,
    GHOSTTY_SIZE_REPORT_CSI_18_T,
    GHOSTTY_SIZE_REPORT_MODE_2048,
)
from ghoul.ghostty.modes import GHOSTTY_MODE_BRACKETED_PASTE
from harness import run_suite
from std.testing import TestSuite, assert_equal, assert_raises

from ghoul import encode_color_scheme_report, encode_focus, encode_mode_report, encode_size_report


def test_focus() raises -> None:
    assert_equal(encode_focus(True), "\x1b[I")
    assert_equal(encode_focus(False), "\x1b[O")


def test_size_report_mode_2048() raises -> None:
    # Rows, columns, then the text area height and width in pixels.
    assert_equal(encode_size_report(GHOSTTY_SIZE_REPORT_MODE_2048, 24, 80, 10, 20), "\x1b[48;24;80;480;800t")


def test_size_report_xtwinops() raises -> None:
    assert_equal(encode_size_report(GHOSTTY_SIZE_REPORT_CSI_14_T, 24, 80, 10, 20), "\x1b[4;480;800t")
    assert_equal(encode_size_report(GHOSTTY_SIZE_REPORT_CSI_16_T, 24, 80, 10, 20), "\x1b[6;20;10t")
    assert_equal(encode_size_report(GHOSTTY_SIZE_REPORT_CSI_18_T, 24, 80, 10, 20), "\x1b[8;24;80t")


def test_size_report_rejects_out_of_range() raises -> None:
    with assert_raises():
        _ = encode_size_report(GHOSTTY_SIZE_REPORT_CSI_18_T, 70000, 80, 10, 20)
    with assert_raises():
        _ = encode_size_report(GHOSTTY_SIZE_REPORT_CSI_18_T, 24, 80, -1, 20)


def test_mode_report() raises -> None:
    assert_equal(encode_mode_report(GHOSTTY_MODE_BRACKETED_PASTE, GHOSTTY_MODE_REPORT_SET), "\x1b[?2004;1$y")
    assert_equal(encode_mode_report(GHOSTTY_MODE_BRACKETED_PASTE, GHOSTTY_MODE_REPORT_RESET), "\x1b[?2004;2$y")
    assert_equal(encode_mode_report(GHOSTTY_MODE_BRACKETED_PASTE, GHOSTTY_MODE_REPORT_NOT_RECOGNIZED), "\x1b[?2004;0$y")


def test_color_scheme_report() raises -> None:
    assert_equal(encode_color_scheme_report(GHOSTTY_COLOR_SCHEME_DARK), "\x1b[?997;1n")
    assert_equal(encode_color_scheme_report(GHOSTTY_COLOR_SCHEME_LIGHT), "\x1b[?997;2n")


def main() raises:
    run_suite(TestSuite.discover_tests[__functions_in_module()]())
