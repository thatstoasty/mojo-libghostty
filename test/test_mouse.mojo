from ghoul.ghostty.mouse import (
    GHOSTTY_MOUSE_ACTION_MOTION,
    GHOSTTY_MOUSE_ACTION_PRESS,
    GHOSTTY_MOUSE_ACTION_RELEASE,
    GHOSTTY_MOUSE_BUTTON_FOUR,
    GHOSTTY_MOUSE_BUTTON_LEFT,
    GHOSTTY_MOUSE_BUTTON_RIGHT,
    GHOSTTY_MOUSE_ENCODER_OPT_FORMAT,
    GHOSTTY_MOUSE_FORMAT_SGR,
    GHOSTTY_MOUSE_FORMAT_SGR_PIXELS,
    GHOSTTY_MOUSE_FORMAT_X10,
    GHOSTTY_MOUSE_TRACKING_ANY,
    GHOSTTY_MOUSE_TRACKING_BUTTON,
    GHOSTTY_MOUSE_TRACKING_NORMAL,
    GhosttyMouseEncoderSize,
    GhosttyMousePosition,
)
from ghoul.ghostty.types import GHOSTTY_MODS_CTRL, GHOSTTY_MODS_SHIFT
from harness import run_suite
from std.testing import TestSuite, assert_equal, assert_false, assert_raises, assert_true

from ghoul import MouseEncoder, MouseEvent, Terminal


comptime _NO_BUTTON: Int32 = -1


def _event(action: Int32, button: Int32, x: Float32, y: Float32) raises -> MouseEvent:
    var event = MouseEvent()
    event.set_action(action)
    if button != _NO_BUTTON:
        event.set_button(button)
    event.set_position(x, y)
    return event^


def _sgr_encoder(mode: Int32 = GHOSTTY_MOUSE_TRACKING_NORMAL) raises -> MouseEncoder:
    # 80x30 cells of 10x20 pixels.
    var encoder = MouseEncoder()
    encoder.set_tracking_mode(mode)
    encoder.set_format(GHOSTTY_MOUSE_FORMAT_SGR)
    encoder.set_size(GhosttyMouseEncoderSize.of(800, 600, cell_width=10, cell_height=20))
    return encoder^


# --- MouseEvent ---


def test_event_defaults() raises -> None:
    var event = MouseEvent()
    assert_equal(event.action(), GHOSTTY_MOUSE_ACTION_PRESS)
    assert_false(event.button())
    assert_equal(event.mods(), 0)
    assert_equal(event.position(), GhosttyMousePosition(0, 0))


def test_event_setters_round_trip() raises -> None:
    var event = MouseEvent()
    event.set_action(GHOSTTY_MOUSE_ACTION_RELEASE)
    event.set_button(GHOSTTY_MOUSE_BUTTON_RIGHT)
    event.set_mods(GHOSTTY_MODS_SHIFT | GHOSTTY_MODS_CTRL)
    event.set_position(12.5, 40.25)
    assert_equal(event.action(), GHOSTTY_MOUSE_ACTION_RELEASE)
    assert_equal(event.button().value(), GHOSTTY_MOUSE_BUTTON_RIGHT)
    assert_equal(event.mods(), GHOSTTY_MODS_SHIFT | GHOSTTY_MODS_CTRL)
    assert_equal(event.position(), GhosttyMousePosition(12.5, 40.25))
    event.clear_button()
    assert_false(event.button())


def test_event_rejects_unknown_values() raises -> None:
    var event = MouseEvent()
    with assert_raises(contains="invalid value"):
        event.set_action(99)
    with assert_raises(contains="invalid value"):
        event.set_button(99)


# --- MouseEncoder ---


def test_tracking_off_encodes_nothing() raises -> None:
    var encoder = MouseEncoder()
    var event = _event(GHOSTTY_MOUSE_ACTION_PRESS, GHOSTTY_MOUSE_BUTTON_LEFT, 5, 5)
    assert_equal(encoder.encode(event), "")


def test_sgr_press_and_release() raises -> None:
    var encoder = _sgr_encoder()
    # Pixel (12.5, 40.25) is column 2, row 3 (1-based).
    var press = _event(GHOSTTY_MOUSE_ACTION_PRESS, GHOSTTY_MOUSE_BUTTON_LEFT, 12.5, 40.25)
    assert_equal(encoder.encode(press), "\x1b[<0;2;3M")
    var release = _event(GHOSTTY_MOUSE_ACTION_RELEASE, GHOSTTY_MOUSE_BUTTON_LEFT, 12.5, 40.25)
    assert_equal(encoder.encode(release), "\x1b[<0;2;3m")


def test_sgr_modifiers_and_wheel() raises -> None:
    var encoder = _sgr_encoder()
    var event = _event(GHOSTTY_MOUSE_ACTION_PRESS, GHOSTTY_MOUSE_BUTTON_LEFT, 0, 0)
    event.set_mods(GHOSTTY_MODS_CTRL)
    assert_equal(encoder.encode(event), "\x1b[<16;1;1M")
    var wheel = _event(GHOSTTY_MOUSE_ACTION_PRESS, GHOSTTY_MOUSE_BUTTON_FOUR, 0, 0)
    assert_equal(encoder.encode(wheel), "\x1b[<64;1;1M")


def test_x10_format() raises -> None:
    var encoder = _sgr_encoder()
    encoder.set_format(GHOSTTY_MOUSE_FORMAT_X10)
    var event = _event(GHOSTTY_MOUSE_ACTION_PRESS, GHOSTTY_MOUSE_BUTTON_LEFT, 0, 0)
    # CSI M, then button + 32, column + 32, row + 32.
    assert_equal(encoder.encode(event), "\x1b[M !!")


def test_motion_needs_motion_tracking() raises -> None:
    var motion = _event(GHOSTTY_MOUSE_ACTION_MOTION, _NO_BUTTON, 25, 25)
    var normal = _sgr_encoder(GHOSTTY_MOUSE_TRACKING_NORMAL)
    assert_equal(normal.encode(motion), "")
    var any = _sgr_encoder(GHOSTTY_MOUSE_TRACKING_ANY)
    # Motion adds 32; no button is 3.
    assert_equal(any.encode(motion), "\x1b[<35;3;2M")


def test_button_tracking_reports_drag() raises -> None:
    var encoder = _sgr_encoder(GHOSTTY_MOUSE_TRACKING_BUTTON)
    encoder.set_any_button_pressed(True)
    var drag = _event(GHOSTTY_MOUSE_ACTION_MOTION, GHOSTTY_MOUSE_BUTTON_LEFT, 25, 25)
    assert_equal(encoder.encode(drag), "\x1b[<32;3;2M")


def test_track_last_cell_skips_motion_in_same_cell() raises -> None:
    var encoder = _sgr_encoder(GHOSTTY_MOUSE_TRACKING_ANY)
    encoder.set_track_last_cell(True)
    assert_true(encoder.encode(_event(GHOSTTY_MOUSE_ACTION_MOTION, _NO_BUTTON, 21, 21)) != "")
    # Same cell: nothing.
    assert_equal(encoder.encode(_event(GHOSTTY_MOUSE_ACTION_MOTION, _NO_BUTTON, 29, 39)), "")
    # New cell: reported.
    assert_true(encoder.encode(_event(GHOSTTY_MOUSE_ACTION_MOTION, _NO_BUTTON, 31, 21)) != "")
    # After a reset the same cell is reported again.
    encoder.reset()
    assert_true(encoder.encode(_event(GHOSTTY_MOUSE_ACTION_MOTION, _NO_BUTTON, 31, 21)) != "")


def test_sgr_pixels_format() raises -> None:
    var encoder = _sgr_encoder()
    encoder.set_format(GHOSTTY_MOUSE_FORMAT_SGR_PIXELS)
    var event = _event(GHOSTTY_MOUSE_ACTION_PRESS, GHOSTTY_MOUSE_BUTTON_LEFT, 12, 40)
    assert_equal(encoder.encode(event), "\x1b[<0;12;40M")


def test_set_from_terminal() raises -> None:
    var term = Terminal(cols=80, rows=30)
    var encoder = MouseEncoder()
    encoder.set_size(GhosttyMouseEncoderSize.of(800, 600, cell_width=10, cell_height=20))
    var event = _event(GHOSTTY_MOUSE_ACTION_PRESS, GHOSTTY_MOUSE_BUTTON_LEFT, 0, 0)

    encoder.set_from_terminal(term)
    assert_equal(encoder.encode(event), "")

    # A program turns on normal tracking and SGR format.
    term.write("\x1b[?1000h\x1b[?1006h")
    encoder.set_from_terminal(term)
    assert_equal(encoder.encode(event), "\x1b[<0;1;1M")


def test_reset_option() raises -> None:
    var encoder = _sgr_encoder()
    encoder.reset_option(GHOSTTY_MOUSE_ENCODER_OPT_FORMAT)
    var event = _event(GHOSTTY_MOUSE_ACTION_PRESS, GHOSTTY_MOUSE_BUTTON_LEFT, 0, 0)
    assert_equal(encoder.encode(event), "\x1b[M !!")


def test_invalid_encoder_values_raise() raises -> None:
    var encoder = MouseEncoder()
    with assert_raises(contains="invalid value"):
        encoder.set_format(99)
    with assert_raises(contains="invalid value"):
        encoder.set_size(GhosttyMouseEncoderSize.of(800, 600, cell_width=0, cell_height=20))


def main() raises -> None:
    run_suite(TestSuite.discover_tests[__functions_in_module()]())
