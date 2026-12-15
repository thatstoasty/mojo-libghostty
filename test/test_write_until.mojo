from std.ffi import c_size_t
from std.testing import TestSuite, assert_equal, assert_false, assert_raises, assert_true

from libghostty_mojo import Terminal, TerminalEffects, WriteStop
from libghostty_mojo._ptr import _Out
from libghostty_mojo.c.api import ghostty_ffi
from libghostty_mojo.c.effects import GhosttyUserdata, GhosttyWriter
from libghostty_mojo.c.terminal import (
    GHOSTTY_TERMINAL_BOUNDARY_APC_END,
    GHOSTTY_TERMINAL_BOUNDARY_APC_START,
    GHOSTTY_TERMINAL_BOUNDARY_DCS_END,
    GHOSTTY_TERMINAL_BOUNDARY_DCS_START,
    GHOSTTY_TERMINAL_BOUNDARY_GROUND,
    GHOSTTY_TERMINAL_BOUNDARY_OSC_END,
    GHOSTTY_TERMINAL_BOUNDARY_OSC_START,
    GHOSTTY_TERMINAL_STRING_END_ABORTED,
    GHOSTTY_TERMINAL_STRING_END_BEL,
    GHOSTTY_TERMINAL_STRING_END_CANCELLED,
    GHOSTTY_TERMINAL_STRING_END_ST_ESC,
    GHOSTTY_TERMINAL_STRING_INTRODUCER_C1,
    GHOSTTY_TERMINAL_STRING_INTRODUCER_ESC,
    GHOSTTY_TERMINAL_STRING_KIND_APC,
    GHOSTTY_TERMINAL_STRING_KIND_DCS,
    GHOSTTY_TERMINAL_STRING_KIND_OSC,
)
from libghostty_mojo.c.types import ImmutExternalPointer, MutExternalPointer

comptime ALL_STRINGS = (
    GHOSTTY_TERMINAL_BOUNDARY_APC_START
    | GHOSTTY_TERMINAL_BOUNDARY_APC_END
    | GHOSTTY_TERMINAL_BOUNDARY_DCS_START
    | GHOSTTY_TERMINAL_BOUNDARY_DCS_END
    | GHOSTTY_TERMINAL_BOUNDARY_OSC_START
    | GHOSTTY_TERMINAL_BOUNDARY_OSC_END
)
"""Every start and end boundary."""


def bytes_of(text: StringSpan) -> List[UInt8]:
    return List[UInt8](text.as_bytes())


def test_osc_start_and_bel_end() raises:
    var term = Terminal(cols=20, rows=5)
    var data = bytes_of("ab\x1b]0;title\x07cd")
    var start = term.write_until(data, GHOSTTY_TERMINAL_BOUNDARY_OSC_START)
    assert_equal(start.consumed, 4)
    assert_equal(start.reached, GHOSTTY_TERMINAL_BOUNDARY_OSC_START)
    assert_equal(start.kind, GHOSTTY_TERMINAL_STRING_KIND_OSC)
    assert_equal(start.introducer, GHOSTTY_TERMINAL_STRING_INTRODUCER_ESC)
    assert_equal(start.byte, UInt8(ord("]")))
    assert_equal(term.plain_text(), "ab")

    var end = term.write_until(Span(data)[4:], GHOSTTY_TERMINAL_BOUNDARY_OSC_END)
    assert_equal(end.consumed, 8)  # "0;title" and BEL.
    assert_equal(end.end, GHOSTTY_TERMINAL_STRING_END_BEL)
    assert_equal(end.byte, 0x07)
    assert_equal(term.title(), "title")


def test_st_leaves_the_backslash() raises:
    var term = Terminal(cols=20, rows=5)
    var data = bytes_of("\x1b]2;hi\x1b\\x")
    var end = term.write_until(data, GHOSTTY_TERMINAL_BOUNDARY_OSC_END)
    assert_equal(end.end, GHOSTTY_TERMINAL_STRING_END_ST_ESC)
    # The ESC of ESC \ is consumed; the backslash starts the next write.
    assert_equal(data[end.consumed], UInt8(ord("\\")))
    var rest = term.write_until(Span(data)[end.consumed :], GHOSTTY_TERMINAL_BOUNDARY_OSC_END)
    assert_false(rest.stopped())
    assert_equal(term.title(), "hi")
    assert_equal(term.plain_text(), "x")


def test_apc_and_dcs() raises:
    var term = Terminal(cols=20, rows=5)
    var data = bytes_of("\x1b_Gq=2\x1b\\\x1bP+q544e\x1b\\")
    var stops = List[WriteStop]()
    var at = 0
    while at < len(data):
        var stop = term.write_until(Span(data)[at:], ALL_STRINGS)
        if not stop.stopped():
            break
        stops.append(stop)
        at += stop.consumed
    assert_equal(len(stops), 4)
    assert_equal(stops[0].reached, GHOSTTY_TERMINAL_BOUNDARY_APC_START)
    assert_equal(stops[0].kind, GHOSTTY_TERMINAL_STRING_KIND_APC)
    assert_equal(stops[1].reached, GHOSTTY_TERMINAL_BOUNDARY_APC_END)
    assert_equal(stops[2].reached, GHOSTTY_TERMINAL_BOUNDARY_DCS_START)
    assert_equal(stops[2].kind, GHOSTTY_TERMINAL_STRING_KIND_DCS)
    assert_equal(stops[3].reached, GHOSTTY_TERMINAL_BOUNDARY_DCS_END)


def test_cancelled_string() raises:
    var term = Terminal(cols=20, rows=5)
    var data = bytes_of("\x1b]0;never\x18after")
    # Open the string first: asking for ground at ground stops at once.
    var start = term.write_until(data, GHOSTTY_TERMINAL_BOUNDARY_OSC_START)
    var stop = term.write_until(
        Span(data)[start.consumed :], GHOSTTY_TERMINAL_BOUNDARY_OSC_END | GHOSTTY_TERMINAL_BOUNDARY_GROUND
    )
    assert_equal(stop.end, GHOSTTY_TERMINAL_STRING_END_CANCELLED)
    # CAN ends the string and returns to ground with the same byte.
    assert_true(stop.reached_any(GHOSTTY_TERMINAL_BOUNDARY_OSC_END))
    assert_true(stop.reached_any(GHOSTTY_TERMINAL_BOUNDARY_GROUND))
    term.write_bytes(Span(data)[start.consumed + stop.consumed :])
    assert_equal(term.title(), "")
    assert_equal(term.plain_text(), "after")


def test_c1_byte_ends_one_string_and_starts_another() raises:
    var term = Terminal(cols=20, rows=5)
    var data = bytes_of("\x1b_abc")
    data.append(0x9D)  # 8-bit OSC introducer inside the APC.
    var stop = term.write_until(data, ALL_STRINGS)
    assert_equal(stop.reached, GHOSTTY_TERMINAL_BOUNDARY_APC_START)
    stop = term.write_until(Span(data)[stop.consumed :], ALL_STRINGS)
    assert_equal(stop.reached, GHOSTTY_TERMINAL_BOUNDARY_APC_END | GHOSTTY_TERMINAL_BOUNDARY_OSC_START)
    assert_equal(stop.kind, GHOSTTY_TERMINAL_STRING_KIND_APC)
    assert_equal(stop.end, GHOSTTY_TERMINAL_STRING_END_ABORTED)
    assert_equal(stop.introducer, GHOSTTY_TERMINAL_STRING_INTRODUCER_C1)
    assert_equal(stop.byte, 0x9D)


def test_ground() raises:
    var term = Terminal(cols=20, rows=5)
    assert_true(term.at_ground())
    var at_once = term.write_until(bytes_of("text"), GHOSTTY_TERMINAL_BOUNDARY_GROUND)
    assert_equal(at_once.consumed, 0)  # Already at ground: nothing consumed.
    assert_equal(term.plain_text(), "")

    term.write("\x1b[3")
    assert_false(term.at_ground())
    var stop = term.write_until(bytes_of("1mX"), GHOSTTY_TERMINAL_BOUNDARY_GROUND)
    assert_equal(stop.consumed, 2)
    assert_true(term.at_ground())


def test_partial_utf8_is_not_ground() raises:
    var term = Terminal(cols=20, rows=5)
    term.write_bytes(Span(bytes_of("é"))[:1])
    assert_false(term.at_ground())
    term.write_bytes(Span(bytes_of("é"))[1:])
    assert_true(term.at_ground())
    assert_equal(term.plain_text(), "é")


def test_input_runs_out() raises:
    var term = Terminal(cols=20, rows=5)
    var stop = term.write_until(bytes_of("plain text"), GHOSTTY_TERMINAL_BOUNDARY_OSC_START)
    assert_false(stop.stopped())
    assert_equal(stop.consumed, 10)
    assert_equal(stop.reached, 0)
    var empty = term.write_until(List[UInt8](), GHOSTTY_TERMINAL_BOUNDARY_OSC_START)
    assert_equal(empty.consumed, 0)


def test_zero_boundaries_raise() raises:
    var term = Terminal(cols=20, rows=5)
    with assert_raises(contains="boundary"):
        _ = term.write_until(bytes_of("x"), 0)
    with assert_raises(contains="invalid value"):
        _ = term.write_until(bytes_of("x"), UInt32(1) << 20)


def test_same_state_as_one_write() raises:
    var text = "one\r\n\x1b]0;t1\x07two\x1b[1m\x1b_Gq=2\x1b\\\x1bP+q544e\x1b\\three\x1b]0;t2\x1b\\"
    var whole = Terminal(cols=20, rows=5)
    whole.write(text)
    var pieces = Terminal(cols=20, rows=5)
    var data = bytes_of(text)
    var at = 0
    var titles = List[String]()
    while at < len(data):
        var stop = pieces.write_until(Span(data)[at:], ALL_STRINGS)
        at += stop.consumed
        if stop.reached_any(GHOSTTY_TERMINAL_BOUNDARY_OSC_END):
            titles.append(pieces.title())
    assert_equal(titles, ["t1", "t2"])
    assert_equal(pieces.plain_text(), whole.plain_text())
    assert_equal(pieces.title(), whole.title())
    assert_equal(pieces.cursor_x(), whole.cursor_x())


struct Bells(TerminalEffects):
    var count: Int

    def __init__(out self):
        self.count = 0

    def bell(mut self):
        self.count += 1


def test_effects_run_for_consumed_bytes_only() raises:
    var term = Terminal(cols=20, rows=5)
    var bells = Bells()
    var data = bytes_of("\x07\x1b]0;x\x07\x07")
    var stop = term.write_until(data, GHOSTTY_TERMINAL_BOUNDARY_OSC_START, bells)
    assert_equal(stop.consumed, 3)
    assert_equal(bells.count, 1)
    _ = term.write_until(Span(data)[stop.consumed :], GHOSTTY_TERMINAL_BOUNDARY_OSC_END, bells)
    assert_equal(bells.count, 1)  # The BEL ending the OSC is not a bell.
    term.write_bytes(Span(data)[len(data) - 1 :], bells)
    assert_equal(bells.count, 2)


# --- Raw continuation functions ---


def _collect(userdata: GhosttyUserdata, data: ImmutExternalPointer[UInt8], length: c_size_t) abi("C") -> Bool:
    var bytes = userdata.unsafe_bitcast[List[UInt8]]()
    for i in range(Int(length)):
        bytes[].append(data[unsafe_offset=i])
    return True


def test_raw_continuation_write_and_alloc() raises:
    var term = Terminal(cols=20, rows=5)
    term.set_continuation_max_bytes(64)
    term.write("ab\x1b]0;par")
    var expected = bytes_of("\x1b]0;par")
    assert_equal(term.continuation(), expected)

    var collected = _Out(List[UInt8]())
    var write: def(GhosttyUserdata, ImmutExternalPointer[UInt8], c_size_t) abi("C") thin -> Bool = _collect
    var write_address = Pointer(to=write).unsafe_bitcast[UInt]()[]
    var code = ghostty_ffi()[].terminal_continuation_write(
        term._ptr, GhosttyWriter(write_address, UInt(Int(collected.ptr())))
    )
    assert_equal(code, 0)
    assert_equal(collected.value(), expected)

    var ptr = _Out(Optional[MutExternalPointer[UInt8]](None))
    var length = _Out(c_size_t(0))
    assert_equal(ghostty_ffi()[].terminal_continuation_alloc(term._ptr, None, ptr.ptr(), length.ptr()), 0)
    assert_equal(Int(length.value()), len(expected))
    var copied = List[UInt8]()
    for i in range(Int(length.value())):
        copied.append(ptr.value().value()[unsafe_offset=i])
    assert_equal(copied, expected)
    ghostty_ffi()[].free(None, ptr.value().value(), length.value())
    # Raw calls take term._ptr; keep the terminal alive until they are done.
    _ = term^


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
