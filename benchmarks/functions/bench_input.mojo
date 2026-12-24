"""Benchmarks for encoding user input, and for the standalone parsers.

Measures the cost of:
- Input   — encoding a key press, a mouse click and a paste.
- Parsers — an OSC title, SGR parameters, and the width of mixed Unicode text.
- Startup — `check_layouts`, which parses the library's type manifest.

Encoders, events and parsers are created once and not timed.

These functions have no `main`; `benchmarks/run.mojo` registers and runs them.
From the workspace root::

    pixi run benchmarks
"""

from functions.data import COLS, ROWS
from ghoul.ghostty.keys import GHOSTTY_KEY_ARROW_UP
from ghoul.ghostty.mouse import GHOSTTY_MOUSE_BUTTON_LEFT, GhosttyMouseEncoderSize
from std.benchmark import Bencher, keep

from ghoul import (
    OSC_TERMINATOR_BEL,
    KeyEncoder,
    KeyEvent,
    MouseEncoder,
    MouseEvent,
    OscParser,
    SgrParser,
    Terminal,
    check_layouts,
    encode_paste,
    text_width,
)


def bench_key_encode(mut b: Bencher) raises:
    """Encode an arrow key press."""
    var encoder = KeyEncoder()
    var event = KeyEvent()
    event.set_key(GHOSTTY_KEY_ARROW_UP)

    def do() raises {imm encoder, imm event}:
        keep(encoder.encode(event).byte_length())

    b.iter(do)


def bench_mouse_encode(mut b: Bencher) raises:
    """Encode a click in SGR mouse mode."""
    var term = Terminal(cols=COLS, rows=ROWS)
    term.write("\x1b[?1000h\x1b[?1006h")
    var encoder = MouseEncoder()
    encoder.set_from_terminal(term)
    encoder.set_size(GhosttyMouseEncoderSize.of(COLS * 10, ROWS * 20, 10, 20))
    var event = MouseEvent()
    event.set_button(GHOSTTY_MOUSE_BUTTON_LEFT)
    event.set_position(114, 24)
    if encoder.encode(event).byte_length() == 0:
        raise Error("the click was not encoded, so the benchmark would measure nothing")

    def do() raises {mut encoder, imm event}:
        keep(encoder.encode(event).byte_length())

    b.iter(do)


def bench_paste_encode(mut b: Bencher, text: String) raises:
    """Encode a bracketed paste."""

    def do() raises {imm text}:
        keep(encode_paste(text, bracketed=True).byte_length())

    b.iter(do)


def bench_osc_parse(mut b: Bencher) raises:
    """Parse an OSC sequence and copy the window title out of it."""
    var parser = OscParser()

    def do() raises {mut parser}:
        parser.reset()
        parser.feed("0;~/src/ghoul: pixi run benchmarks")
        var command = parser.finish(OSC_TERMINATOR_BEL)
        keep(command.value().window_title().value().byte_length())

    b.iter(do)


def bench_sgr_parse(mut b: Bencher) raises:
    """Parse the parameters of a bold RGB style."""
    var parser = SgrParser()
    var params: List[UInt16] = [1, 38, 2, 255, 128, 0, 48, 5, 17]

    def do() raises {mut parser, imm params}:
        keep(len(parser.parse(params)))

    b.iter(do)


def bench_text_width(mut b: Bencher, text: String) raises:
    """Measure the width of text, with grapheme clustering."""

    def do() raises {imm text}:
        keep(text_width(text))

    b.iter(do)


def bench_check_layouts(mut b: Bencher) raises:
    """Compare every struct layout with the loaded library."""

    def do() raises {}:
        check_layouts()

    b.iter(do)
