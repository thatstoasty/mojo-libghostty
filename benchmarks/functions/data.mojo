"""Input shared by the benchmarks. Everything here is generated, so every run uses the same bytes."""

comptime COLS = 120
"""Width of the terminals the benchmarks use."""
comptime ROWS = 40
"""Height of the terminals the benchmarks use."""
comptime OUTPUT_BYTES = 64 * 1024
"""Rough size of each generated stream of program output."""


def plain_output() -> String:
    """ASCII log lines with no escape sequences, about `OUTPUT_BYTES` long."""
    var out = String()
    var i = 0
    while out.byte_length() < OUTPUT_BYTES:
        out.write("2026-01-01 00:00:00 INFO worker ", i % 16, ": processed request ", i, " in ", i % 97, " ms\r\n")
        i += 1
    return out^


def styled_output() -> String:
    """Lines whose every word sets a palette, 256-color or RGB style, about `OUTPUT_BYTES` long."""
    var out = String()
    var i = 0
    while out.byte_length() < OUTPUT_BYTES:
        out.write("\x1b[1;32mok\x1b[0m \x1b[38;5;", i % 256, "mpackage\x1b[0m ")
        out.write("\x1b[38;2;", i % 256, ";128;64mversion\x1b[0m \x1b[4mpath/to/file\x1b[24m\r\n")
        i += 1
    return out^


def unicode_output() -> String:
    """Wide characters, combining marks and emoji sequences, about `OUTPUT_BYTES` long."""
    var out = String()
    while out.byte_length() < OUTPUT_BYTES:
        out.write("日本語のテキスト 한국어 텍스트 café naïve 👩‍💻 👍🏽 🇯🇵 ελληνικά\r\n")
    return out^


def redraw_output() -> String:
    """Full-screen redraws that move the cursor to every row, as a TUI does, about `OUTPUT_BYTES` long."""
    var out = String()
    var frame = 0
    while out.byte_length() < OUTPUT_BYTES:
        for row in range(ROWS):
            out.write("\x1b[", row + 1, ";1H\x1b[7m", row, "\x1b[27m frame ", frame, "\x1b[K")
        frame += 1
    return out^
