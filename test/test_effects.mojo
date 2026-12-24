from std.testing import TestSuite, assert_equal, assert_false, assert_raises, assert_true

from libghostty_mojo import (
    ClipboardRead,
    ClipboardReadReply,
    ClipboardWrite,
    ClipboardWriteReply,
    DeviceAttributes,
    SemanticPromptEvent,
    Terminal,
    TerminalEffects,
    UnknownSequence,
)
from libghostty_mojo.ghostty.effects import (
    GHOSTTY_CLIPBOARD_LOCATION_STANDARD,
    GHOSTTY_COLOR_SCHEME_DARK,
    GHOSTTY_DA_CONFORMANCE_VT220,
    GHOSTTY_DA_DEVICE_TYPE_VT220,
    GHOSTTY_DA_FEATURE_ANSI_COLOR,
    GHOSTTY_DA_FEATURE_CLIPBOARD,
    GHOSTTY_SEMANTIC_PROMPT_COMMAND_END,
    GHOSTTY_SEMANTIC_PROMPT_PROMPT_START,
    GHOSTTY_TERMINAL_PROGRESS_STATE_SET,
    GHOSTTY_TERMINAL_UNKNOWN_SEQUENCE_OSC,
    GhosttyColorScheme,
    GhosttySizeReportSize,
    GhosttyTerminalProgressState,
)


struct Replies(TerminalEffects):
    """Handles only `write_pty`; everything else uses the defaults."""

    var out: List[UInt8]

    def __init__(out self):
        self.out = []

    def write_pty(mut self, data: Span[UInt8, _]):
        self.out.extend(data)

    def take(mut self) -> String:
        var text = String(from_utf8_lossy=self.out)
        self.out.clear()
        return text


struct Recorder(TerminalEffects):
    """Records every effect and answers every query."""

    comptime READS_CLIPBOARD = True

    var out: List[UInt8]
    var log: List[String]
    var clipboard: String
    var allow_clipboard_read: Bool

    def __init__(out self):
        self.out = []
        self.log = []
        self.clipboard = ""
        self.allow_clipboard_read = True

    def take(mut self) -> String:
        var text = String(from_utf8_lossy=self.out)
        self.out.clear()
        return text

    def write_pty(mut self, data: Span[UInt8, _]):
        self.out.extend(data)

    def bell(mut self):
        self.log.append("bell")

    def title_changed(mut self, title: String):
        self.log.append("title " + title)

    def pwd_changed(mut self, pwd: String):
        self.log.append("pwd " + pwd)

    def enquiry(mut self) -> String:
        return "answerback"

    def xtversion(mut self) -> String:
        return "myterm 1.0"

    def size(mut self) -> Optional[GhosttySizeReportSize]:
        return GhosttySizeReportSize(24, 80, 10, 20)

    def color_scheme(mut self) -> Optional[GhosttyColorScheme]:
        return GhosttyColorScheme(GHOSTTY_COLOR_SCHEME_DARK)

    def device_attributes(mut self) -> Optional[DeviceAttributes]:
        return DeviceAttributes(
            GHOSTTY_DA_CONFORMANCE_VT220,
            [GHOSTTY_DA_FEATURE_ANSI_COLOR, GHOSTTY_DA_FEATURE_CLIPBOARD],
            GHOSTTY_DA_DEVICE_TYPE_VT220,
            7,
            0,
            0x63,
        )

    def render_hold(mut self, held: Bool):
        self.log.append("hold " + String(held))

    def reset(mut self):
        self.log.append("reset")

    def resize_window(mut self, columns: Int, rows: Int):
        self.log.append(String(t"resize {columns}x{rows}"))

    def desktop_notification(mut self, title: String, body: String):
        self.log.append("notify " + title + "|" + body)

    def progress_report(mut self, state: GhosttyTerminalProgressState, progress: Optional[Int]):
        if state == GHOSTTY_TERMINAL_PROGRESS_STATE_SET:
            self.log.append(String(t"progress {progress.value()}"))

    def semantic_prompt(mut self, event: SemanticPromptEvent):
        if event.kind == GHOSTTY_SEMANTIC_PROMPT_COMMAND_END:
            self.log.append(String(t"command end {event.exit_code.value()}"))
        elif event.kind == GHOSTTY_SEMANTIC_PROMPT_PROMPT_START:
            self.log.append("prompt")

    def unknown_sequence(mut self, sequence: UnknownSequence):
        if sequence.tag == GHOSTTY_TERMINAL_UNKNOWN_SEQUENCE_OSC:
            self.log.append("unknown " + sequence.text())

    def clipboard_write(mut self, request: ClipboardWrite) -> ClipboardWriteReply:
        self.clipboard = request.text().value()
        return ClipboardWriteReply.done()

    def clipboard_read(mut self, request: ClipboardRead) -> ClipboardReadReply:
        if not self.allow_clipboard_read:
            return ClipboardReadReply.denied()
        return ClipboardReadReply.text(self.clipboard)

    def take_log(mut self) -> List[String]:
        var log = self.log.copy()
        self.log.clear()
        return log^


def test_replies_reach_write_pty() raises -> None:
    var term = Terminal(cols=20, rows=5)
    var effects = Replies()
    term.write("ab\x1b[6n", effects)  # Cursor position report.
    assert_equal(effects.take(), "\x1b[1;3R")


def test_without_effects_queries_get_no_answer() raises -> None:
    var term = Terminal(cols=20, rows=5)
    var effects = Replies()
    term.write("\x1b[6n", effects)
    _ = effects.take()
    term.write("\x1b[6n")  # No effects: the callbacks are removed.
    term.write("x", effects)
    assert_equal(effects.take(), "")


def test_defaults_ignore_queries() raises -> None:
    var term = Terminal(cols=20, rows=5)
    var effects = Replies()
    term.write("\x05\x1b[18t\x1b[?996n", effects)  # ENQ, size, color scheme.
    assert_equal(effects.take(), "")
    term.write("\x1b[>q", effects)  # XTVERSION falls back to the library's name.
    assert_true("libghostty" in effects.take())


def test_notifications() raises -> None:
    var term = Terminal(cols=20, rows=5)
    var effects = Recorder()
    term.write("\x07\x1b]2;hello\x07\x1b]7;file:///tmp\x07", effects)
    var log = effects.take_log()
    assert_equal(len(log), 3)
    assert_equal(log[0], "bell")
    assert_equal(log[1], "title hello")
    assert_equal(log[2], "pwd file:///tmp")


def test_query_answers() raises -> None:
    var term = Terminal(cols=20, rows=5)
    var effects = Recorder()
    term.write("\x05", effects)
    assert_equal(effects.take(), "answerback")
    term.write("\x1b[>q", effects)
    assert_equal(effects.take(), "\x1bP>|myterm 1.0\x1b\\")
    term.write("\x1b[18t", effects)
    assert_equal(effects.take(), "\x1b[8;24;80t")
    term.write("\x1b[?996n", effects)
    assert_equal(effects.take(), "\x1b[?997;1n")


def test_device_attributes() raises -> None:
    var term = Terminal(cols=20, rows=5)
    var effects = Recorder()
    term.write("\x1b[c", effects)
    assert_equal(effects.take(), "\x1b[?62;22;52c")
    term.write("\x1b[>c", effects)
    assert_equal(effects.take(), "\x1b[>1;7;0c")
    term.write("\x1b[=c", effects)
    assert_equal(effects.take(), "\x1bP!|00000063\x1b\\")


def test_render_hold_and_resize_request() raises -> None:
    var term = Terminal(cols=20, rows=5)
    var effects = Recorder()
    term.write("\x1b[?2026h\x1b[?2026l\x1b[8;30;100t", effects)
    var log = effects.take_log()
    assert_equal(len(log), 3)
    assert_equal(log[0], "hold True")
    assert_equal(log[1], "hold False")
    assert_equal(log[2], "resize 100x30")


def test_desktop_notification_and_progress() raises -> None:
    var term = Terminal(cols=20, rows=5)
    var effects = Recorder()
    term.write("\x1b]777;notify;Build;done\x07\x1b]9;4;1;42\x07", effects)
    var log = effects.take_log()
    assert_equal(len(log), 2)
    assert_equal(log[0], "notify Build|done")
    assert_equal(log[1], "progress 42")


def test_semantic_prompt() raises -> None:
    var term = Terminal(cols=20, rows=5)
    var effects = Recorder()
    term.write("\x1b]133;A\x07$ \x1b]133;B\x07false\r\n\x1b]133;C\x07\x1b]133;D;1\x07", effects)
    var log = effects.take_log()
    assert_equal(len(log), 2)
    assert_equal(log[0], "prompt")
    assert_equal(log[1], "command end 1")


def test_unknown_sequence_needs_a_byte_limit() raises -> None:
    var term = Terminal(cols=20, rows=5)
    var effects = Recorder()
    term.write("\x1b]9999;one\x07", effects)
    assert_equal(len(effects.take_log()), 0)
    term.set_unknown_sequence_max_bytes(64)
    term.write("\x1b]9999;two\x07", effects)
    var log = effects.take_log()
    assert_equal(len(log), 1)
    assert_equal(log[0], "unknown 9999;two")


def test_clipboard_round_trip() raises -> None:
    var term = Terminal(cols=20, rows=5)
    var effects = Recorder()
    term.write("\x1b]52;c;aGVsbG8gY2xpcA==\x07", effects)  # Base64 "hello clip".
    assert_equal(effects.clipboard, "hello clip")
    term.write("\x1b]52;c;?\x07", effects)
    assert_equal(effects.take(), "\x1b]52;c;aGVsbG8gY2xpcA==\x07")


def test_denied_clipboard_read_answers_empty() raises -> None:
    var term = Terminal(cols=20, rows=5)
    var effects = Recorder()
    effects.clipboard = "secret"
    effects.allow_clipboard_read = False
    term.write("\x1b]52;c;?\x07", effects)
    assert_equal(effects.take(), "\x1b]52;c;\x07")


def test_clipboard_read_needs_opt_in() raises -> None:
    var term = Terminal(cols=20, rows=5)
    var effects = Replies()  # READS_CLIPBOARD is False.
    term.write("\x1b]52;c;?\x07", effects)
    assert_equal(effects.take(), "")


def test_paste_follows_bracketed_mode() raises -> None:
    var term = Terminal(cols=20, rows=5)
    var effects = Replies()
    assert_true(term.paste("ls -la", effects))
    assert_equal(effects.take(), "ls -la")
    term.write("\x1b[?2004h", effects)
    assert_true(term.paste("ls -la", effects))
    assert_equal(effects.take(), "\x1b[200~ls -la\x1b[201~")


def test_paste_of_nothing() raises -> None:
    var term = Terminal(cols=20, rows=5)
    var effects = Replies()
    assert_false(term.paste("", effects))


def test_unsafe_paste_needs_confirmation() raises -> None:
    var term = Terminal(cols=20, rows=5)
    var effects = Replies()
    with assert_raises(contains="allow_unsafe"):
        _ = term.paste("rm -rf x\n", effects)
    assert_equal(effects.take(), "")
    assert_true(term.paste("rm -rf x\n", effects, allow_unsafe=True))
    assert_equal(effects.take(), "rm -rf x\r")


def test_resize_sends_in_band_size_report() raises -> None:
    var term = Terminal(cols=20, rows=5)
    var effects = Recorder()
    term.write("\x1b[?2048h", effects)  # Enabling mode 2048 sends a report right away.
    assert_equal(effects.take(), "\x1b[48;24;80;480;800t")
    # After a resize the report comes from the terminal's new geometry.
    term.resize(30, 6, effects, 10, 20)
    assert_equal(effects.take(), "\x1b[48;6;30;120;300t")


def test_enabling_in_band_size_reports_needs_a_size_answer() raises -> None:
    var term = Terminal(cols=20, rows=5)
    var effects = Replies()
    term.write("\x1b[?2048h", effects)
    assert_equal(effects.take(), "")
    term.resize(30, 6, effects)
    assert_equal(effects.take(), "\x1b[48;6;30;0;0t")


def test_program_reset_calls_reset() raises -> None:
    var term = Terminal(cols=20, rows=5)
    var effects = Recorder()
    term.write("\x1bc", effects)
    var log = effects.take_log()
    assert_true(len(log) >= 1)
    assert_equal(log[len(log) - 1], "reset")


def test_api_reset_ends_render_hold() raises -> None:
    var term = Terminal(cols=20, rows=5)
    var effects = Recorder()
    term.write("\x1b[?2026h", effects)
    _ = effects.take_log()
    term.reset(effects)
    var log = effects.take_log()
    assert_equal(len(log), 1)
    assert_equal(log[0], "hold False")


def test_switching_effects_types() raises -> None:
    var term = Terminal(cols=20, rows=5)
    var replies = Replies()
    var recorder = Recorder()
    term.write("\x05", recorder)
    assert_equal(recorder.take(), "answerback")
    term.write("\x05", replies)
    assert_equal(replies.take(), "")
    term.write("\x05", recorder)
    assert_equal(recorder.take(), "answerback")


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
