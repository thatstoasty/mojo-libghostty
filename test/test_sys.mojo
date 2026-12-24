from ghoul.ghostty.types import MutExternalPointer
from harness import run_suite
from std.ffi import _get_global
from std.memory import Allocation, Layout, alloc, dealloc
from std.testing import TestSuite, assert_equal, assert_false, assert_not_equal, assert_raises, assert_true

from ghoul import (
    KittyGraphics,
    LogHandler,
    LogLevel,
    SecureRandom,
    Terminal,
    TerminalEffects,
    disable_logging,
    disable_png_decoding,
    enable_png_decoding,
    reset_secure_random,
    set_log_handler,
    set_secure_random,
)


comptime PNG_1X1_BLUE = "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGNgYPgPAAEDAQAIicLsAAAAAElFTkSuQmCC"
"""A 1x1 RGB PNG with one blue pixel."""


def kitty(command: String, payload: String = "") -> String:
    if payload.byte_length() == 0:
        return "\x1b_G" + command + "\x1b\\"
    return "\x1b_G" + command + ";" + payload + "\x1b\\"


def new_terminal() raises -> Terminal:
    var term = Terminal(cols=20, rows=5)
    term.resize(20, 5, cell_width_px=10, cell_height_px=20)
    return term^


# --- A process-global list the log handler appends to ---


def _init_log() -> Optional[MutExternalPointer[NoneType]]:
    var ptr = alloc(Layout[List[String]](length=1)).unsafe_leak()
    ptr.unsafe_write(List[String]())
    return ptr.unsafe_bitcast[NoneType]()


def _destroy_log(log: Optional[MutExternalPointer[NoneType]]):
    if not log:
        return
    var ptr = log.value().unsafe_bitcast[List[String]]()
    ptr.unsafe_deinit_pointee()
    dealloc(Allocation(unsafe_owned_ptr=ptr, layout=Layout[List[String]](length=1)))


def logged() -> MutExternalPointer[List[String]]:
    return _get_global["test_sys_log", _init_log, _destroy_log]().value().unsafe_bitcast[List[String]]()


struct Recorder(LogHandler):
    @staticmethod
    def log(level: LogLevel, scope: StringSpan, message: StringSpan):
        logged()[].append(String(t"{level} {scope}: {message}"))


# --- Effects for paste events ---


struct Pty(TerminalEffects):
    comptime READS_CLIPBOARD = True
    var sent: List[UInt8]

    def __init__(out self):
        self.sent = []

    def write_pty(mut self, data: Span[UInt8, _]):
        self.sent.extend(data)


def paste_event() raises -> String:
    """Paste with Kitty paste events on, which needs a random one-time password."""
    var term = Terminal(cols=20, rows=5)
    var pty = Pty()
    term.write("\x1b[?5522h", pty)
    _ = term.paste("hi", pty)
    return String(unsafe_from_utf8=pty.sent)


struct Zeros(SecureRandom):
    @staticmethod
    def fill(buffer: Span[mut=True, UInt8, MutUntrackedOrigin]) -> Bool:
        for i in range(len(buffer)):
            buffer[i] = 0
        return True


struct NoEntropy(SecureRandom):
    @staticmethod
    def fill(buffer: Span[mut=True, UInt8, MutUntrackedOrigin]) -> Bool:
        return False


# --- Tests ---


def test_png_decoding_on_and_off() raises:
    var term = new_terminal()
    disable_png_decoding()
    term.write(kitty("a=t,f=100,i=1,q=2", PNG_1X1_BLUE))
    assert_false(KittyGraphics(term).image(1))

    enable_png_decoding()
    term.write(kitty("a=t,f=100,i=2,q=2", PNG_1X1_BLUE))
    var image = KittyGraphics(term).image(2).value()
    assert_equal(image.width(), 1)
    assert_equal(image.height(), 1)
    assert_equal(image.pixels().value(), [0, 0, 255, 255])

    disable_png_decoding()
    term.write(kitty("a=t,f=100,i=3,q=2", PNG_1X1_BLUE))
    assert_false(KittyGraphics(term).image(3))


def test_corrupt_png_is_rejected() raises:
    enable_png_decoding()
    var term = new_terminal()
    term.write(kitty("a=t,f=100,i=1,q=2", "iVBORw0KGgoAAAANSUhEUgAAAAEAAAAB"))
    assert_false(KittyGraphics(term).image(1))
    disable_png_decoding()


def test_log_handler() raises:
    logged()[].clear()
    set_log_handler[Recorder]()
    var term = new_terminal()
    disable_png_decoding()
    term.write(kitty("a=t,f=100,i=1", PNG_1X1_BLUE))
    disable_logging()
    var count = len(logged()[])
    assert_true(count > 0)
    assert_true(logged()[][count - 1].startswith("warning kitty_gfx: "))

    term.write(kitty("a=t,f=100,i=1", PNG_1X1_BLUE))
    assert_equal(len(logged()[]), count)


def test_log_level_names() raises:
    assert_equal(String(LogLevel.ERROR), "error")
    assert_equal(String(LogLevel.WARNING), "warning")
    assert_equal(String(LogLevel.INFO), "info")
    assert_equal(String(LogLevel.DEBUG), "debug")
    assert_equal(String(LogLevel(9)), "level 9")


def test_secure_random_source() raises:
    # The platform source gives each paste event a new password.
    assert_not_equal(paste_event(), paste_event())

    set_secure_random[Zeros]()
    var first = paste_event()
    assert_equal(first, paste_event())
    assert_true("pw=" in first)

    set_secure_random[NoEntropy]()
    with assert_raises(contains="I/O error"):
        _ = paste_event()

    reset_secure_random()
    assert_not_equal(paste_event(), paste_event())


def main() raises:
    run_suite(TestSuite.discover_tests[__functions_in_module()]())
