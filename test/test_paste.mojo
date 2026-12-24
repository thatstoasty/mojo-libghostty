from harness import run_suite
from std.testing import TestSuite, assert_equal, assert_false, assert_true

from ghoul import encode_paste, is_paste_safe


def test_plain_text_is_safe() raises -> None:
    assert_true(is_paste_safe("ls -la"))


def test_empty_is_safe() raises -> None:
    assert_true(is_paste_safe(""))


def test_newline_is_unsafe() raises -> None:
    assert_false(is_paste_safe("ls\n"))


def test_line_terminators_and_paste_end_are_unsafe() raises -> None:
    # Since libghostty-vt 1.0 a carriage return is unsafe too (it is what the
    # Enter key sends), as is the bracketed-paste end sequence. A lone ESC is
    # still reported safe. Asserted here so a change in upstream behavior shows
    # up as a test failure.
    assert_false(is_paste_safe("ls\r"))
    assert_false(is_paste_safe("ls\n"))
    assert_false(is_paste_safe("he\x1b[201~llo"))
    assert_true(is_paste_safe("ls\x1b"))


def test_embedded_newline_is_unsafe() raises -> None:
    assert_false(is_paste_safe("echo hi\nrm -rf /"))


def test_unicode_is_safe() raises -> None:
    assert_true(is_paste_safe("echo 'héllo 👻'"))



def test_encode_paste_bracketed() raises -> None:
    assert_equal(encode_paste("ls -la", bracketed=True), "\x1b[200~ls -la\x1b[201~")


def test_encode_paste_plain_turns_newlines_into_returns() raises -> None:
    assert_equal(encode_paste("a\nb", bracketed=False), "a\rb")


def test_encode_paste_strips_escape() raises -> None:
    assert_equal(encode_paste("a\x1bb", bracketed=True), "\x1b[200~a b\x1b[201~")


def test_encode_paste_empty() raises -> None:
    assert_equal(encode_paste("", bracketed=False), "")


def test_encode_paste_long_text_grows_buffer() raises -> None:
    var text = String("x") * 5000
    assert_equal(encode_paste(text, bracketed=True).byte_length(), 5000 + 12)

def main() raises -> None:
    run_suite(TestSuite.discover_tests[__functions_in_module()]())
