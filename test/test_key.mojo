from ghoul.ghostty.keys import (
    GHOSTTY_KEY_A,
    GHOSTTY_KEY_ARROW_DOWN,
    GHOSTTY_KEY_ARROW_UP,
    GHOSTTY_KEY_BACKSPACE,
    GHOSTTY_KEY_ENTER,
    GHOSTTY_KEY_ESCAPE,
    GHOSTTY_KEY_F1,
    GHOSTTY_KEY_TAB,
    GHOSTTY_KEY_UNIDENTIFIED,
)
from ghoul.ghostty.types import (
    GHOSTTY_KEY_ACTION_PRESS,
    GHOSTTY_KEY_ACTION_RELEASE,
    GHOSTTY_KEY_ENCODER_OPT_CURSOR_KEY_APPLICATION,
    GHOSTTY_KEY_ENCODER_OPT_INVALID,
    GHOSTTY_KITTY_KEY_DISAMBIGUATE,
    GHOSTTY_MODS_ALT,
    GHOSTTY_MODS_CTRL,
    GHOSTTY_MODS_SHIFT,
)
from harness import run_suite
from std.testing import TestSuite, assert_equal, assert_false, assert_raises, assert_true

from ghoul import KeyEncoder, KeyEvent, Terminal


def test_defaults_to_a_press_of_an_unidentified_key() raises -> None:
    var event = KeyEvent()
    assert_equal(event.action(), GHOSTTY_KEY_ACTION_PRESS)
    assert_equal(event.key(), GHOSTTY_KEY_UNIDENTIFIED)


def test_action_roundtrip() raises -> None:
    var event = KeyEvent()
    event.set_action(GHOSTTY_KEY_ACTION_RELEASE)
    assert_equal(event.action(), GHOSTTY_KEY_ACTION_RELEASE)


def test_key_roundtrip() raises -> None:
    var event = KeyEvent()
    event.set_key(GHOSTTY_KEY_F1)
    assert_equal(event.key(), GHOSTTY_KEY_F1)


def test_mods_roundtrip() raises -> None:
    var event = KeyEvent()
    event.set_mods(GHOSTTY_MODS_CTRL | GHOSTTY_MODS_SHIFT)
    assert_equal(event.mods(), GHOSTTY_MODS_CTRL | GHOSTTY_MODS_SHIFT)


def test_consumed_mods_roundtrip() raises -> None:
    var event = KeyEvent()
    event.set_consumed_mods(GHOSTTY_MODS_ALT)
    assert_equal(event.consumed_mods(), GHOSTTY_MODS_ALT)


def test_composing_roundtrip() raises -> None:
    var event = KeyEvent()
    assert_false(event.composing())
    event.set_composing(True)
    assert_true(event.composing())


def test_unshifted_codepoint_roundtrip() raises -> None:
    var event = KeyEvent()
    event.set_unshifted_codepoint(97)
    assert_equal(event.unshifted_codepoint(), 97)


def test_utf8_roundtrip() raises -> None:
    var event = KeyEvent()
    assert_equal(event.utf8(), "")
    event.set_utf8("hello")
    assert_equal(event.utf8(), "hello")


def test_utf8_survives_a_temporary_source_string() raises -> None:
    # `ghostty_key_event_set_utf8` borrows rather than copies, so KeyEvent has to
    # keep the bytes alive itself.
    var event = KeyEvent()
    var source = String("transient")
    event.set_utf8(source^)
    assert_equal(event.utf8(), "transient")


def test_encode_arrow_up() raises -> None:
    var event = KeyEvent()
    event.set_key(GHOSTTY_KEY_ARROW_UP)
    var encoder = KeyEncoder()
    assert_equal(encoder.encode(event), "\x1b[A")


def test_encode_arrow_down() raises -> None:
    var event = KeyEvent()
    event.set_key(GHOSTTY_KEY_ARROW_DOWN)
    var encoder = KeyEncoder()
    assert_equal(encoder.encode(event), "\x1b[B")


def test_encode_cursor_key_application_mode() raises -> None:
    var event = KeyEvent()
    event.set_key(GHOSTTY_KEY_ARROW_UP)

    var encoder = KeyEncoder()
    encoder.set_cursor_key_application(True)
    assert_equal(encoder.encode(event), "\x1bOA")


def test_encode_enter_tab_escape() raises -> None:
    var encoder = KeyEncoder()

    var enter = KeyEvent()
    enter.set_key(GHOSTTY_KEY_ENTER)
    assert_equal(encoder.encode(enter), "\r")

    var tab = KeyEvent()
    tab.set_key(GHOSTTY_KEY_TAB)
    assert_equal(encoder.encode(tab), "\t")

    var escape = KeyEvent()
    escape.set_key(GHOSTTY_KEY_ESCAPE)
    assert_equal(encoder.encode(escape), "\x1b")


def test_encode_ctrl_a() raises -> None:
    var event = KeyEvent()
    event.set_key(GHOSTTY_KEY_A)
    event.set_mods(GHOSTTY_MODS_CTRL)
    event.set_unshifted_codepoint(97)

    var encoder = KeyEncoder()
    assert_equal(encoder.encode(event), "\x01")


def test_encode_release_produces_nothing() raises -> None:
    var event = KeyEvent()
    event.set_key(GHOSTTY_KEY_A)
    event.set_action(GHOSTTY_KEY_ACTION_RELEASE)
    event.set_unshifted_codepoint(97)

    var encoder = KeyEncoder()
    assert_equal(encoder.encode(event), "")


def test_kitty_flags_change_encoding() raises -> None:
    var event = KeyEvent()
    event.set_key(GHOSTTY_KEY_ESCAPE)

    var plain = KeyEncoder()
    var kitty = KeyEncoder()
    kitty.set_kitty_flags(GHOSTTY_KITTY_KEY_DISAMBIGUATE)

    # With disambiguation on, escape is reported as a CSI sequence rather than a
    # bare ESC byte.
    assert_equal(plain.encode(event), "\x1b")
    assert_equal(kitty.encode(event), "\x1b[27u")


def test_encoder_is_reusable() raises -> None:
    var encoder = KeyEncoder()

    var up = KeyEvent()
    up.set_key(GHOSTTY_KEY_ARROW_UP)
    var down = KeyEvent()
    down.set_key(GHOSTTY_KEY_ARROW_DOWN)

    assert_equal(encoder.encode(up), "\x1b[A")
    assert_equal(encoder.encode(down), "\x1b[B")
    assert_equal(encoder.encode(up), "\x1b[A")


def test_empty_utf8_clears_text() raises -> None:
    var event = KeyEvent()
    event.set_utf8("a")
    event.set_utf8("")
    assert_equal(event.utf8(), "")


def test_backarrow_key_mode() raises -> None:
    var event = KeyEvent()
    event.set_key(GHOSTTY_KEY_BACKSPACE)

    var encoder = KeyEncoder()
    assert_equal(encoder.encode(event), "\x7f")
    encoder.set_backarrow_key_mode(True)
    assert_equal(encoder.encode(event), "\x08")


def test_reset_option_restores_default() raises -> None:
    var event = KeyEvent()
    event.set_key(GHOSTTY_KEY_ARROW_UP)

    var encoder = KeyEncoder()
    encoder.set_cursor_key_application(True)
    assert_equal(encoder.encode(event), "\x1bOA")
    encoder.reset_option(GHOSTTY_KEY_ENCODER_OPT_CURSOR_KEY_APPLICATION)
    assert_equal(encoder.encode(event), "\x1b[A")


def test_invalid_option_raises() raises -> None:
    var encoder = KeyEncoder()
    with assert_raises(contains="invalid value"):
        encoder.reset_option(GHOSTTY_KEY_ENCODER_OPT_INVALID)


def test_set_from_terminal_follows_cursor_key_mode() raises -> None:
    var term = Terminal(cols=10, rows=3)
    var encoder = KeyEncoder()
    var event = KeyEvent()
    event.set_key(GHOSTTY_KEY_ARROW_UP)
    encoder.set_from_terminal(term)
    assert_equal(encoder.encode(event), "\x1b[A")
    term.write("\x1b[?1h")  # DECCKM: application cursor keys.
    encoder.set_from_terminal(term)
    assert_equal(encoder.encode(event), "\x1bOA")


def test_set_from_terminal_follows_kitty_flags() raises -> None:
    var term = Terminal(cols=10, rows=3)
    term.write("\x1b[>1u")  # Push Kitty flags: disambiguate.
    var encoder = KeyEncoder()
    encoder.set_from_terminal(term)
    var event = KeyEvent()
    event.set_key(GHOSTTY_KEY_ESCAPE)
    assert_equal(encoder.encode(event), "\x1b[27u")


def main() raises -> None:
    run_suite(TestSuite.discover_tests[__functions_in_module()]())
