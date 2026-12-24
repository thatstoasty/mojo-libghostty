from std.testing import TestSuite, assert_equal, assert_false, assert_raises, assert_true

from libghostty_mojo import ByteWriter, Terminal
from libghostty_mojo.ghostty.modes import GHOSTTY_MODE_BRACKETED_PASTE, GHOSTTY_MODE_INSERT, GHOSTTY_MODE_WRAPAROUND
from libghostty_mojo.ghostty.terminal import (
    GHOSTTY_FORMATTER_EXTRA_CURSOR,
    GHOSTTY_FORMATTER_EXTRAS_DEFAULT,
    GHOSTTY_FORMATTER_EXTRAS_NONE,
    GHOSTTY_FORMATTER_FORMAT_HTML,
    GHOSTTY_FORMATTER_FORMAT_PLAIN,
    GHOSTTY_FORMATTER_FORMAT_VT,
    GHOSTTY_FORMATTER_OPT_EMIT,
    GHOSTTY_TERMINAL_COMPRESSION_RESULT_COMPLETE,
    GHOSTTY_TERMINAL_COMPRESSION_RESULT_PENDING,
    GHOSTTY_TERMINAL_COMPRESSION_RESULT_UNSUPPORTED,
    GHOSTTY_TERMINAL_OPT_TITLE,
    GHOSTTY_TERMINAL_SCREEN_PRIMARY,
)
from libghostty_mojo.ghostty.types import GhosttyColorRgb


# --- Terminal ---


def test_new_terminal_size_and_cursor() raises -> None:
    var term = Terminal(cols=80, rows=24)
    assert_equal(term.cols(), 80)
    assert_equal(term.rows(), 24)
    assert_equal(term.cursor_x(), 0)
    assert_equal(term.cursor_y(), 0)
    assert_true(term.cursor_visible())
    assert_equal(term.active_screen(), GHOSTTY_TERMINAL_SCREEN_PRIMARY)
    assert_equal(term.plain_text(), "")


def test_invalid_size_raises() raises -> None:
    with assert_raises(contains="cols"):
        _ = Terminal(cols=0, rows=24)
    with assert_raises(contains="rows"):
        _ = Terminal(cols=80, rows=70000)


def test_write_moves_cursor_and_fills_screen() raises -> None:
    var term = Terminal(cols=80, rows=24)
    term.write("hello\r\nworld")
    assert_equal(term.plain_text(), "hello\nworld")
    assert_equal(term.cursor_x(), 5)
    assert_equal(term.cursor_y(), 1)


def test_write_bytes_across_split_sequence() raises -> None:
    var term = Terminal(cols=80, rows=24)
    # Split a CUP sequence and a UTF-8 character across writes.
    term.write_bytes("\x1b[3;".as_bytes())
    assert_false(term.vt_ground())
    term.write_bytes("5Hé".as_bytes()[0:3])
    term.write_bytes("é".as_bytes()[1:2])
    assert_true(term.vt_ground())
    assert_equal(term.cursor_y(), 2)
    assert_equal(term.cursor_x(), 5)


def test_pending_wrap() raises -> None:
    var term = Terminal(cols=5, rows=3)
    term.write("abcde")
    assert_true(term.cursor_pending_wrap())
    term.write("f")
    assert_false(term.cursor_pending_wrap())
    assert_equal(term.cursor_y(), 1)


def test_title_and_pwd_from_escape_sequences() raises -> None:
    var term = Terminal(cols=80, rows=24)
    assert_equal(term.title(), "")
    term.write("\x1b]2;my title\x07\x1b]7;file://host/tmp/dir\x07")
    assert_equal(term.title(), "my title")
    assert_true("/tmp/dir" in term.pwd())


def test_set_title_and_clear() raises -> None:
    var term = Terminal(cols=80, rows=24)
    term.set_title("héllo 👻")
    assert_equal(term.title(), "héllo 👻")
    term.set_title("")
    assert_equal(term.title(), "")
    term.set_title("again")
    term.reset_option(GHOSTTY_TERMINAL_OPT_TITLE)
    assert_equal(term.title(), "")


def test_modes() raises -> None:
    var term = Terminal(cols=80, rows=24)
    assert_true(term.mode(GHOSTTY_MODE_WRAPAROUND))
    assert_false(term.mode(GHOSTTY_MODE_BRACKETED_PASTE))
    term.write("\x1b[?2004h")  # DEC private mode
    assert_true(term.mode(GHOSTTY_MODE_BRACKETED_PASTE))
    term.write("\x1b[4h")  # ANSI mode
    assert_true(term.mode(GHOSTTY_MODE_INSERT))
    term.set_mode(GHOSTTY_MODE_BRACKETED_PASTE, False)
    assert_false(term.mode(GHOSTTY_MODE_BRACKETED_PASTE))


def test_alternate_screen() raises -> None:
    var term = Terminal(cols=80, rows=24)
    term.write("main")
    term.write("\x1b[?1049h")
    assert_true(term.is_alternate_screen())
    term.write("\x1b[Halt")  # The cursor keeps its column; home it first.
    assert_equal(term.plain_text(), "alt")
    term.write("\x1b[?1049l")
    assert_false(term.is_alternate_screen())
    assert_equal(term.plain_text(), "main")


def test_colors() raises -> None:
    var term = Terminal(cols=80, rows=24)
    term.set_foreground_color(GhosttyColorRgb(0x12, 0x34, 0x56))
    var fg = term.foreground_color()
    assert_true(fg)
    assert_equal(fg.value(), GhosttyColorRgb(0x12, 0x34, 0x56))
    term.set_background_color(GhosttyColorRgb(1, 2, 3))
    assert_equal(term.background_color().value(), GhosttyColorRgb(1, 2, 3))
    term.set_foreground_color(None)
    assert_false(term.foreground_color())


def test_resize() raises -> None:
    var term = Terminal(cols=80, rows=24)
    term.resize(100, 30, cell_width_px=8, cell_height_px=16)
    assert_equal(term.cols(), 100)
    assert_equal(term.rows(), 30)
    assert_equal(term.width_px(), 800)
    assert_equal(term.height_px(), 480)
    with assert_raises(contains="cols"):
        term.resize(0, 30)


def test_reset_clears_screen_and_keeps_size() raises -> None:
    var term = Terminal(cols=40, rows=10)
    term.write("\x1b]2;title\x07text\x1b[?2004h")
    term.reset()
    assert_equal(term.plain_text(), "")
    assert_equal(term.cols(), 40)
    assert_equal(term.cursor_x(), 0)
    assert_false(term.mode(GHOSTTY_MODE_BRACKETED_PASTE))


def _fill_lines(mut term: Terminal, count: Int):
    for i in range(count):
        term.write(String(t"line {i}\r\n"))


def test_scrollback_and_viewport() raises -> None:
    var term = Terminal(cols=20, rows=5)
    _fill_lines(term, 20)
    assert_equal(term.total_rows(), 21)
    assert_equal(term.scrollback_rows(), 16)
    assert_true(term.viewport_active())

    var bar = term.scrollbar()
    assert_equal(bar.total, 21)
    assert_equal(bar.offset, 16)
    assert_equal(bar.len, 5)

    term.scroll_to_top()
    assert_false(term.viewport_active())
    assert_equal(term.scrollbar().offset, 0)

    term.scroll_by(3)
    assert_equal(term.scrollbar().offset, 3)
    term.scroll_by(-1)
    assert_equal(term.scrollbar().offset, 2)

    term.scroll_to_row(10)
    assert_equal(term.scrollbar().offset, 10)

    term.scroll_to_bottom()
    assert_true(term.viewport_active())
    assert_equal(term.scrollbar().offset, 16)


def test_scrollback_limit() raises -> None:
    var term = Terminal(cols=20, rows=5)
    term.set_scrollback_max_lines(100)
    assert_equal(term.scrollback_max_lines().value(), 100)
    term.set_scrollback_max_lines(None)
    assert_false(term.scrollback_max_lines())


def test_continuation() raises -> None:
    var term = Terminal(cols=80, rows=24)
    term.set_continuation_max_bytes(64)
    assert_equal(term.continuation_max_bytes(), 64)
    term.write("abc")
    assert_equal(len(term.continuation()), 0)
    term.write("\x1b[1;3")
    assert_equal(String(unsafe_from_utf8=term.continuation()), "\x1b[1;3")


def test_compression() raises -> None:
    var term = Terminal(cols=20, rows=5)
    _fill_lines(term, 200)
    _ = term.compression_activity()
    var result = term.compress(full=True)
    assert_true(
        result == GHOSTTY_TERMINAL_COMPRESSION_RESULT_COMPLETE
        or result == GHOSTTY_TERMINAL_COMPRESSION_RESULT_PENDING
        or result == GHOSTTY_TERMINAL_COMPRESSION_RESULT_UNSUPPORTED
    )
    # Compression never changes logical contents.
    assert_equal(term.total_rows(), 201)


# --- Formatter ---


def test_formatter_defaults() raises -> None:
    var term = Terminal(cols=80, rows=24)
    var formatter = term.formatter()
    assert_equal(formatter.get_format(), GHOSTTY_FORMATTER_FORMAT_PLAIN)
    assert_false(formatter.unwrap())
    assert_true(formatter.trim())
    assert_equal(formatter.extras(), GHOSTTY_FORMATTER_EXTRAS_DEFAULT)


def test_formatter_reflects_later_writes() raises -> None:
    var term = Terminal(cols=80, rows=24)
    term.write("one")
    # The formatter borrows the terminal, so writes go through a new borrow
    # after it is gone; each format call reads the current state.
    assert_equal(term.formatter().format(), "one")
    term.write(" two")
    assert_equal(term.formatter().format(), "one two")


def test_formatter_vt_output_keeps_styles() raises -> None:
    var term = Terminal(cols=80, rows=24)
    term.write("\x1b[1mbold\x1b[0m plain")
    var formatter = term.formatter()
    formatter.set_format(GHOSTTY_FORMATTER_FORMAT_VT)
    formatter.set_extras(GHOSTTY_FORMATTER_EXTRAS_NONE)
    var out = formatter.format()
    assert_true("\x1b[1mbold" in out)
    assert_true("plain" in out)
    # Without the palette extra there is no OSC 4.
    assert_false("\x1b]4;" in out)


def test_formatter_vt_output_larger_than_initial_buffer() raises -> None:
    var term = Terminal(cols=80, rows=24)
    term.write("x")
    var formatter = term.formatter()
    formatter.set_format(GHOSTTY_FORMATTER_FORMAT_VT)
    # The default extras include the 256-color palette: several KiB.
    var out = formatter.format()
    assert_true(out.byte_length() > 1024)
    assert_true(out.endswith("x") or "x" in out)


def test_formatter_cursor_extra() raises -> None:
    var term = Terminal(cols=80, rows=24)
    term.write("ab\r\ncd")
    var formatter = term.formatter()
    formatter.set_format(GHOSTTY_FORMATTER_FORMAT_VT)
    formatter.set_extras(GHOSTTY_FORMATTER_EXTRA_CURSOR)
    # Cursor is at row 2, column 3 (1-based).
    assert_true("\x1b[2;3H" in formatter.format())


def test_formatter_html() raises -> None:
    var term = Terminal(cols=80, rows=24)
    term.write("<b>&")
    var formatter = term.formatter()
    formatter.set_format(GHOSTTY_FORMATTER_FORMAT_HTML)
    var out = formatter.format()
    assert_true("&lt;b&gt;&amp;" in out)


def test_formatter_unwrap_and_trim() raises -> None:
    var term = Terminal(cols=5, rows=4)
    term.write("abcdefg")
    var formatter = term.formatter()
    assert_equal(formatter.format(), "abcde\nfg")
    formatter.set_unwrap(True)
    assert_equal(formatter.format(), "abcdefg")

    var term2 = Terminal(cols=10, rows=2)
    term2.write("a  \r\nb")
    var formatter2 = term2.formatter()
    formatter2.set_trim(False)
    assert_true(formatter2.format().startswith("a  "))


def test_formatter_reset_option() raises -> None:
    var term = Terminal(cols=80, rows=24)
    var formatter = term.formatter()
    formatter.set_format(GHOSTTY_FORMATTER_FORMAT_HTML)
    formatter.reset_option(GHOSTTY_FORMATTER_OPT_EMIT)
    assert_equal(formatter.get_format(), GHOSTTY_FORMATTER_FORMAT_PLAIN)


def test_formatter_invalid_format_raises() raises -> None:
    var term = Terminal(cols=80, rows=24)
    var formatter = term.formatter()
    with assert_raises(contains="invalid value"):
        formatter.set_format(99)


struct Chunks(ByteWriter):
    var bytes: List[UInt8]
    var calls: Int
    var accept: Bool

    def __init__(out self, accept: Bool = True):
        self.bytes = []
        self.calls = 0
        self.accept = accept

    def write_bytes(mut self, data: Span[UInt8, _]) -> Bool:
        self.calls += 1
        self.bytes.extend(data)
        return self.accept


def test_format_to_matches_format_bytes() raises -> None:
    var term = Terminal(cols=20, rows=4)
    term.write("\x1b[1mbold\x1b[0m line\r\nsecond")
    var formatter = term.formatter()
    formatter.set_format(GHOSTTY_FORMATTER_FORMAT_VT)
    var writer = Chunks()
    formatter.format_to(writer)
    assert_true(writer.calls > 0)
    assert_true(writer.bytes == formatter.format_bytes())


def test_format_to_large_html_output() raises -> None:
    var term = Terminal(cols=80, rows=24)
    for i in range(200):
        term.write(String(t"\x1b[3{i % 8}mline {i}\x1b[0m\r\n"))
    var formatter = term.formatter()
    formatter.set_format(GHOSTTY_FORMATTER_FORMAT_HTML)
    var writer = Chunks()
    formatter.format_to(writer)
    assert_true(len(writer.bytes) > 4096)
    assert_true(writer.bytes == formatter.format_bytes())


def test_format_to_writer_refusal_raises() raises -> None:
    var term = Terminal(cols=10, rows=2)
    term.write("hello")
    var formatter = term.formatter()
    var writer = Chunks(accept=False)
    with assert_raises():
        formatter.format_to(writer)
    assert_equal(writer.calls, 1)


def test_format_empty_terminal() raises -> None:
    var term = Terminal(cols=10, rows=2)
    var formatter = term.formatter()
    assert_equal(len(formatter.format_bytes()), 0)
    var writer = Chunks()
    formatter.format_to(writer)
    assert_equal(writer.calls, 0)


def main() raises -> None:
    TestSuite.discover_tests[__functions_in_module()]().run()
