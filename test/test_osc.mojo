from ghoul.ghostty.types import (
    GHOSTTY_OSC_COMMAND_CHANGE_WINDOW_ICON,
    GHOSTTY_OSC_COMMAND_CHANGE_WINDOW_TITLE,
    GHOSTTY_OSC_COMMAND_UNKNOWN,
    GHOSTTY_OSC_TERMINATOR_BEL,
    GHOSTTY_OSC_TERMINATOR_ST,
)
from harness import run_suite
from std.testing import TestSuite, assert_equal, assert_false, assert_true

from ghoul import OSC_TERMINATOR_BEL, OSC_TERMINATOR_ST, OscParser


def test_change_window_title() raises -> None:
    var parser = OscParser()
    parser.feed("0;hello world")
    var command = parser.finish(OSC_TERMINATOR_BEL)
    assert_true(Bool(command))
    assert_equal(command.value().type(), GHOSTTY_OSC_COMMAND_CHANGE_WINDOW_TITLE)
    var title = command.value().window_title()
    assert_true(Bool(title))
    assert_equal(title.value(), "hello world")


def test_osc_2_is_also_a_title() raises -> None:
    var parser = OscParser()
    parser.feed("2;title")
    var command = parser.finish(OSC_TERMINATOR_BEL)
    assert_equal(command.value().type(), GHOSTTY_OSC_COMMAND_CHANGE_WINDOW_TITLE)
    assert_equal(command.value().window_title().value(), "title")


def test_change_window_icon_has_no_title() raises -> None:
    var parser = OscParser()
    parser.feed("1;icon-name")
    var command = parser.finish(OSC_TERMINATOR_BEL)
    assert_equal(command.value().type(), GHOSTTY_OSC_COMMAND_CHANGE_WINDOW_ICON)
    assert_false(Bool(command.value().window_title()))


def test_st_terminator() raises -> None:
    var parser = OscParser()
    parser.feed("0;via-st")
    var command = parser.finish(OSC_TERMINATOR_ST)
    assert_equal(command.value().type(), GHOSTTY_OSC_COMMAND_CHANGE_WINDOW_TITLE)
    assert_equal(command.value().window_title().value(), "via-st")


def test_feed_byte_matches_feed() raises -> None:
    var parser = OscParser()
    for byte in String("0;bytewise").as_bytes():
        parser.feed_byte(byte)
    var command = parser.finish(OSC_TERMINATOR_BEL)
    assert_equal(command.value().window_title().value(), "bytewise")


def test_garbage_yields_no_command() raises -> None:
    var parser = OscParser()
    parser.feed("not-an-osc-sequence")
    assert_false(Bool(parser.finish(OSC_TERMINATOR_BEL)))


def test_empty_sequence_yields_no_command() raises -> None:
    var parser = OscParser()
    assert_false(Bool(parser.finish(OSC_TERMINATOR_BEL)))


def test_unknown_command_number_yields_no_command() raises -> None:
    var parser = OscParser()
    parser.feed("99999;x")
    assert_false(Bool(parser.finish(OSC_TERMINATOR_BEL)))


def test_reset_discards_partial_sequence() raises -> None:
    var parser = OscParser()
    parser.feed("0;discarded")
    parser.reset()
    parser.feed("0;kept")
    var command = parser.finish(OSC_TERMINATOR_BEL)
    assert_equal(command.value().window_title().value(), "kept")


def test_parser_is_reusable() raises -> None:
    var parser = OscParser()

    parser.feed("0;first")
    var first = parser.finish(OSC_TERMINATOR_BEL).value().window_title().value()

    parser.reset()
    parser.feed("0;second")
    var second = parser.finish(OSC_TERMINATOR_BEL).value().window_title().value()

    assert_equal(first, "first")
    assert_equal(second, "second")


def test_empty_title() raises -> None:
    var parser = OscParser()
    parser.feed("0;")
    var command = parser.finish(OSC_TERMINATOR_BEL)
    assert_equal(command.value().type(), GHOSTTY_OSC_COMMAND_CHANGE_WINDOW_TITLE)
    assert_equal(command.value().window_title().value(), "")


def test_unknown_numbers_are_dropped_by_default() raises -> None:
    var parser = OscParser()
    parser.feed("7400;status=busy")
    assert_false(parser.finish(OSC_TERMINATOR_BEL))


def test_unknown_numbers_reported_with_a_limit() raises -> None:
    var parser = OscParser()
    parser.set_unknown_max_bytes(1024)
    parser.feed("7400;status=busy")
    var command = parser.finish(OSC_TERMINATOR_ST)
    assert_equal(command.value().type(), GHOSTTY_OSC_COMMAND_UNKNOWN)
    var unknown = command.value().unknown().value().copy()
    assert_equal(unknown.text(), "7400;status=busy")
    assert_false(unknown.truncated)
    assert_equal(unknown.terminator, GHOSTTY_OSC_TERMINATOR_ST)


def test_unknown_content_truncated_at_limit() raises -> None:
    var parser = OscParser()
    parser.set_unknown_max_bytes(4)
    parser.feed("7400;status=busy")
    var unknown = parser.finish(OSC_TERMINATOR_BEL).value().unknown().value().copy()
    assert_equal(unknown.text(), "7400")
    assert_true(unknown.truncated)
    assert_equal(unknown.terminator, GHOSTTY_OSC_TERMINATOR_BEL)


def test_unknown_limit_survives_reset_and_zero_turns_it_off() raises -> None:
    var parser = OscParser()
    parser.set_unknown_max_bytes(64)
    parser.reset()
    parser.feed("7400;x")
    assert_true(parser.finish(OSC_TERMINATOR_BEL))
    parser.set_unknown_max_bytes(0)
    parser.reset()
    parser.feed("7400;x")
    assert_false(parser.finish(OSC_TERMINATOR_BEL))


def test_known_commands_have_no_unknown_data() raises -> None:
    var parser = OscParser()
    parser.set_unknown_max_bytes(64)
    parser.feed("0;title")
    assert_false(parser.finish(OSC_TERMINATOR_BEL).value().unknown())


def test_negative_unknown_limit_raises() raises -> None:
    var parser = OscParser()
    var raised = False
    try:
        parser.set_unknown_max_bytes(-1)
    except:
        raised = True
    assert_true(raised)


def main() raises -> None:
    run_suite(TestSuite.discover_tests[__functions_in_module()]())
