from std.memory import ArcPointer
from std.testing import TestSuite, assert_equal, assert_false, assert_raises, assert_true

from libghostty_mojo import (
    Allocator,
    CustomAllocator,
    KeyEncoder,
    KeyEvent,
    MouseEncoder,
    MouseEvent,
    OscParser,
    RenderState,
    Search,
    SelectionGesture,
    SelectionGestureEvent,
    SgrParser,
    SnapshotDecoder,
    SystemAllocator,
    Terminal,
    encode_snapshot,
)
from libghostty_mojo.ghostty.sys import ghostty_alloc, ghostty_free
from libghostty_mojo.ghostty.selection import GHOSTTY_SELECTION_GESTURE_EVENT_TYPE_PRESS
from libghostty_mojo.ghostty.types import MutExternalPointer


@fieldwise_init
struct Stats(Copyable, Movable):
    var live: Int
    var calls: Int
    var destroyed: Bool


struct Counting(Allocator):
    """Counts blocks and records when it is destroyed. Can be told to fail."""

    var stats: ArcPointer[Stats]
    var fail: Bool
    var system: SystemAllocator

    def __init__(out self, stats: ArcPointer[Stats], fail: Bool = False):
        self.stats = stats
        self.fail = fail
        self.system = SystemAllocator()

    def alloc(mut self, length: Int, alignment: Int) -> Optional[MutExternalPointer[UInt8]]:
        if self.fail:
            return None
        var block = self.system.alloc(length, alignment)
        if block:
            self.stats[].live += 1
            self.stats[].calls += 1
        return block

    def free(mut self, memory: MutExternalPointer[UInt8], length: Int, alignment: Int):
        self.stats[].live -= 1
        self.system.free(memory, length, alignment)

    def __deinit__(deinit self):
        self.stats[].destroyed = True


def counting() -> Tuple[CustomAllocator, ArcPointer[Stats]]:
    var stats = ArcPointer(Stats(0, 0, False))
    return (CustomAllocator(Counting(stats)), stats)


def test_terminal_uses_and_returns_memory() raises -> None:
    var made = counting()
    var stats = made[1]
    var term = Terminal(cols=80, rows=24, allocator=made[0])
    _ = made^
    term.write("hello\r\nworld")
    assert_true(stats[].live > 0)
    assert_equal(term.plain_text(), "hello\nworld")
    _ = term^
    assert_equal(stats[].live, 0)
    assert_true(stats[].destroyed)


def test_allocator_lives_as_long_as_its_last_user() raises -> None:
    var stats = ArcPointer(Stats(0, 0, False))
    var term = Terminal(cols=10, rows=2, allocator=CustomAllocator(Counting(stats)))
    # The temporary handle is gone; the terminal's copy keeps the allocator.
    assert_false(stats[].destroyed)
    assert_equal(term._allocator.value().references(), 1)
    term.write("still works")
    assert_true(stats[].live > 0)
    _ = term^
    assert_true(stats[].destroyed)
    assert_equal(stats[].live, 0)


def test_failing_allocator_raises() raises -> None:
    var stats = ArcPointer(Stats(0, 0, False))
    with assert_raises():
        _ = Terminal(cols=10, rows=2, allocator=CustomAllocator(Counting(stats, fail=True)))
    with assert_raises():
        _ = OscParser(allocator=CustomAllocator(Counting(stats, fail=True)))
    assert_true(stats[].destroyed)


def test_every_constructor_takes_an_allocator() raises -> None:
    var made = counting()
    var allocator = made[0]
    var stats = made[1]
    var calls = 0

    _ = OscParser(allocator=allocator)
    assert_true(stats[].calls > calls)
    calls = stats[].calls
    _ = SgrParser(allocator=allocator)
    assert_true(stats[].calls > calls)
    calls = stats[].calls
    _ = KeyEvent(allocator=allocator)
    assert_true(stats[].calls > calls)
    calls = stats[].calls
    _ = KeyEncoder(allocator=allocator)
    assert_true(stats[].calls > calls)
    calls = stats[].calls
    _ = MouseEvent(allocator=allocator)
    assert_true(stats[].calls > calls)
    calls = stats[].calls
    _ = MouseEncoder(allocator=allocator)
    assert_true(stats[].calls > calls)
    calls = stats[].calls
    _ = SelectionGestureEvent(GHOSTTY_SELECTION_GESTURE_EVENT_TYPE_PRESS, allocator=allocator)
    assert_true(stats[].calls > calls)
    calls = stats[].calls
    _ = RenderState(allocator=allocator)
    assert_true(stats[].calls > calls)
    assert_equal(stats[].live, 0)


def test_terminal_children_use_its_allocator() raises -> None:
    var made = counting()
    var stats = made[1]
    var term = Terminal(cols=20, rows=4, allocator=made[0])
    _ = made^
    term.write("needle here\r\nand a needle there")

    var calls = stats[].calls
    var formatter = term.formatter()
    assert_true(stats[].calls > calls)
    calls = stats[].calls
    assert_equal(formatter.format(), "needle here\nand a needle there")
    assert_true(stats[].calls > calls, "format_bytes allocates with the terminal's allocator")
    _ = formatter^

    calls = stats[].calls
    var search = Search(term)
    search.set_needle("needle")
    search.run()
    assert_equal(search.total_matches(), 2)
    assert_true(stats[].calls > calls)
    _ = search^

    calls = stats[].calls
    _ = SelectionGesture(term)
    assert_true(stats[].calls > calls)

    var before = stats[].live
    _ = term^
    assert_true(before > 0)
    assert_equal(stats[].live, 0)
    assert_true(stats[].destroyed)


def test_render_state_children_use_its_allocator() raises -> None:
    var made = counting()
    var stats = made[1]
    var term = Terminal(cols=8, rows=2)
    term.write("ab")
    var state = RenderState(allocator=made[0])
    _ = made^
    state.update(term)
    var calls = stats[].calls
    var rows = state.row_iterator()
    assert_true(stats[].calls > calls)
    calls = stats[].calls
    _ = rows.next()
    var cells = rows.cells()
    assert_true(stats[].calls > calls)
    var count = 0
    while cells.next():
        count += 1
    assert_equal(count, 8)
    _ = cells^
    _ = rows^
    _ = state^
    assert_equal(stats[].live, 0)
    assert_true(stats[].destroyed)


def test_restored_terminal_keeps_decoder_allocator() raises -> None:
    var source = Terminal(cols=10, rows=2)
    source.write("restored")
    var bytes = encode_snapshot(source)
    var made = counting()
    var stats = made[1]
    var decoder = SnapshotDecoder(bytes^, allocator=made[0])
    _ = made^
    var term = decoder.decode()
    _ = decoder^
    assert_false(stats[].destroyed)
    assert_equal(term.plain_text(), "restored")
    assert_true(stats[].live > 0)
    _ = term^
    assert_equal(stats[].live, 0)
    assert_true(stats[].destroyed)


def test_raw_alloc_and_free_through_handle() raises -> None:
    var made = counting()
    var allocator = made[0]
    var stats = made[1]
    var block = ghostty_alloc(allocator.handle(), 64)
    assert_true(block)
    assert_equal(stats[].live, 1)
    block.value()[unsafe_offset=63] = 7
    ghostty_free(allocator.handle(), block.value(), 64)
    # Without this, `handle()` is the last use and the allocator is destroyed
    # before `free` runs.
    _ = allocator^
    assert_equal(stats[].live, 0)


def test_copies_share_one_allocator() raises -> None:
    var made = counting()
    var first = made[0]
    var stats = made[1]
    _ = made^
    var second = first
    assert_equal(first.references(), 2)
    assert_equal(Int(first.handle()), Int(second.handle()))
    _ = second^
    assert_equal(first.references(), 1)
    assert_false(stats[].destroyed)
    _ = first^
    assert_true(stats[].destroyed)


def test_system_allocator_alignment() raises -> None:
    var system = SystemAllocator()
    for shift in range(0, 8):
        var alignment = 1 << shift
        var block = system.alloc(100, alignment)
        assert_true(block)
        assert_equal(Int(block.value()) % alignment, 0)
        system.free(block.value(), 100, alignment)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
