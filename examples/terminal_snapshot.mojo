"""Run program output through a terminal, then snapshot the screen as plain text, VT and HTML."""

from libghostty_mojo import Terminal
from libghostty_mojo.ghostty.modes import GHOSTTY_MODE_BRACKETED_PASTE
from libghostty_mojo.ghostty.terminal import (
    GHOSTTY_FORMATTER_EXTRA_CURSOR,
    GHOSTTY_FORMATTER_EXTRA_STYLE,
    GHOSTTY_FORMATTER_FORMAT_HTML,
    GHOSTTY_FORMATTER_FORMAT_VT,
)


def main() raises:
    var term = Terminal(cols=40, rows=6)

    # What a shell session might send: a title, colored text, a cursor move
    # that overwrites earlier output, and a mode change.
    term.write("\x1b]2;build: libghostty-mojo\x07")
    term.write("$ pixi run tests\r\n")
    term.write("\x1b[32mpass\x1b[0m test_osc\r\n")
    term.write("\x1b[31mFAIL\x1b[0m test_key\r\n")
    term.write("\x1b[1A\x1b[32mpass\x1b[0m")  # Up one line, overwrite FAIL.
    term.write("\r\n\x1b[?2004h$ ")

    print("title:   ", repr(term.title()))
    print("size:    ", term.cols(), "x", term.rows())
    print("cursor:  ", term.cursor_x(), ",", term.cursor_y())
    print("bracketed paste:", term.mode(GHOSTTY_MODE_BRACKETED_PASTE))

    print("\n--- plain text ---")
    print(term.plain_text())

    var formatter = term.formatter()

    print("\n--- VT (styles and cursor only) ---")
    formatter.set_format(GHOSTTY_FORMATTER_FORMAT_VT)
    formatter.set_extras(GHOSTTY_FORMATTER_EXTRA_STYLE | GHOSTTY_FORMATTER_EXTRA_CURSOR)
    print(repr(formatter.format()))

    print("\n--- HTML (first 120 bytes) ---")
    formatter.set_format(GHOSTTY_FORMATTER_FORMAT_HTML)
    var html = formatter.format()
    print(html[byte = 0 : min(120, html.byte_length())], "...")
