from ghoul.ghostty.terminal import GHOSTTY_TERMINAL_SCREEN_ALTERNATE, GHOSTTY_TERMINAL_SCREEN_PRIMARY
from harness import run_suite
from std.testing import TestSuite, assert_equal, assert_false, assert_raises, assert_true

from ghoul import (
    KittyGraphics,
    SnapshotDecoder,
    SnapshotReader,
    SnapshotWriter,
    Terminal,
    encode_snapshot,
    encode_snapshot_to,
)


def terminal_with_history(lines: Int) raises -> Terminal:
    var term = Terminal(cols=20, rows=5)
    term.resize(20, 5, cell_width_px=10, cell_height_px=20)
    for i in range(lines):
        term.write(String(t"line {i}\r\n"))
    return term^


struct Chunks(SnapshotReader):
    """Hands out a snapshot a few bytes at a time, optionally failing partway."""

    var data: List[UInt8]
    var at: Int
    var fail_at: Int

    def __init__(out self, var data: List[UInt8], fail_at: Int = -1):
        self.data = data^
        self.at = 0
        self.fail_at = fail_at

    def read_into(mut self, buffer: Span[mut=True, UInt8, MutUntrackedOrigin]) -> Optional[Int]:
        if self.fail_at >= 0 and self.at >= self.fail_at:
            return None
        var count = min(len(buffer), len(self.data) - self.at, 7)
        for i in range(count):
            buffer[i] = self.data[self.at + i]
        self.at += count
        return count


struct Collect(SnapshotWriter):
    """Collects the snapshot in pieces, refusing bytes past a limit."""

    var bytes: List[UInt8]
    var calls: Int
    var limit: Int

    def __init__(out self, limit: Int = Int.max):
        self.bytes = []
        self.calls = 0
        self.limit = limit

    def write_bytes(mut self, data: Span[UInt8, _]) -> Bool:
        if len(self.bytes) + len(data) > self.limit:
            return False
        self.calls += 1
        self.bytes.extend(data)
        return True


def test_round_trip() raises:
    var term = Terminal(cols=20, rows=5)
    term.write("\x1b[1mhello\x1b[0m\r\nworld\x1b[?25l")
    var restored = SnapshotDecoder(encode_snapshot(term)).decode()
    assert_equal(restored.plain_text(), "hello\nworld")
    assert_equal(restored.cols(), 20)
    assert_equal(restored.rows(), 5)
    assert_equal(restored.cursor_x(), 5)
    assert_equal(restored.cursor_y(), 1)
    assert_false(restored.cursor_visible())


def test_alternate_screen_is_restored() raises:
    var term = Terminal(cols=20, rows=5)
    term.write("primary\x1b[?1049h\x1b[Halternate")
    var restored = SnapshotDecoder(encode_snapshot(term)).decode()
    assert_equal(restored.plain_text(), "alternate")
    assert_equal(restored.active_screen(), GHOSTTY_TERMINAL_SCREEN_ALTERNATE)
    restored.write("\x1b[?1049l")
    assert_equal(restored.plain_text(), "primary")


def test_streaming_encode_matches() raises:
    var term = terminal_with_history(500)
    var writer = Collect()
    encode_snapshot_to(term, writer)
    assert_true(writer.calls > 1)
    assert_equal(writer.bytes, encode_snapshot(term))


def test_writer_refusing_bytes_fails() raises:
    var term = terminal_with_history(500)
    var writer = Collect(limit=100)
    with assert_raises(contains="I/O error"):
        encode_snapshot_to(term, writer)


def test_incremental_decode() raises:
    var term = terminal_with_history(3000)
    var decoder = SnapshotDecoder(encode_snapshot(term))
    assert_false(decoder.history_rows())

    var restored = decoder.ready()
    assert_equal(decoder.history_rows().value(), 2996)
    assert_false(decoder.history_rows(GHOSTTY_TERMINAL_SCREEN_ALTERNATE))
    var visible_rows = restored.total_rows()
    assert_true(visible_rows < 3001)
    # The newest rows are there; the oldest come through next.
    assert_true(restored.plain_text().endswith("line 2998\nline 2999"))
    assert_false(restored.plain_text().startswith("line 0\n"))

    var added = 0
    while True:
        var progress = decoder.next(restored)
        if not progress:
            break
        assert_false(progress.value().is_image)
        assert_equal(progress.value().screen, GHOSTTY_TERMINAL_SCREEN_PRIMARY)
        added += progress.value().rows
    assert_equal(restored.total_rows(), 3001)
    assert_equal(visible_rows + added, 3001)
    assert_true(restored.plain_text().startswith("line 0\nline 1\n"))
    # Finished: next keeps returning None.
    assert_false(decoder.next(restored))


def test_next_needs_the_ready_terminal() raises:
    var decoder = SnapshotDecoder(encode_snapshot(terminal_with_history(10)))
    var other = Terminal(cols=5, rows=2)
    with assert_raises(contains="ready"):
        _ = decoder.next(other)
    var restored = decoder.ready()
    with assert_raises(contains="ready"):
        _ = decoder.next(other)
    _ = decoder.next(restored)


def test_kitty_pixels_arrive_through_next() raises:
    var term = terminal_with_history(10)
    term.write("\x1b_Ga=T,f=24,s=1,v=1,i=7,q=2;/wAA\x1b\\")
    var decoder = SnapshotDecoder(encode_snapshot(term))
    var restored = decoder.ready()
    assert_equal(decoder.kitty_images().value(), 1)
    assert_equal(decoder.kitty_pending_bytes().value(), 3)
    assert_false(KittyGraphics(restored).image(7).value().pixels())

    var image_bytes = 0
    while True:
        var progress = decoder.next(restored)
        if not progress:
            break
        if progress.value().is_image:
            assert_equal(progress.value().image_id, 7)
            assert_equal(progress.value().image_frame, 1)
            image_bytes += progress.value().image_bytes
    assert_equal(image_bytes, 3)
    assert_equal(KittyGraphics(restored).image(7).value().pixels().value(), [255, 0, 0])


def test_kitty_image_storage_limit() raises:
    var term = terminal_with_history(10)
    term.write("\x1b_Ga=T,f=24,s=1,v=1,i=7,q=2;/wAA\x1b\\")
    var decoder = SnapshotDecoder(encode_snapshot(term))
    decoder.set_kitty_image_storage_limit(0)
    assert_equal(decoder.kitty_image_storage_limit(), 0)
    var restored = decoder.decode()
    assert_false(KittyGraphics(restored).image(7))


def test_reader_decode() raises:
    var term = terminal_with_history(1000)
    var decoder = SnapshotDecoder.from_reader(Chunks(encode_snapshot(term)))
    var restored = decoder.decode()
    assert_equal(restored.total_rows(), 1001)
    assert_equal(restored.plain_text(), term.plain_text())


def test_reader_failure() raises:
    var decoder = SnapshotDecoder.from_reader(Chunks(encode_snapshot(terminal_with_history(100)), fail_at=50))
    with assert_raises(contains="I/O error"):
        _ = decoder.decode()


def test_mid_sequence_needs_tracking() raises:
    var untracked = Terminal(cols=20, rows=5)
    untracked.write("abc\x1b[3")
    with assert_raises(contains="invalid value"):
        _ = encode_snapshot(untracked)

    var tracked = Terminal(cols=20, rows=5)
    tracked.set_continuation_max_bytes(64)
    tracked.write("abc\x1b[3")
    var decoder = SnapshotDecoder(encode_snapshot(tracked))
    decoder.set_retain_continuation(True)
    assert_true(decoder.retain_continuation())
    var restored = decoder.decode()
    assert_equal(restored.continuation(), List[UInt8](Span("\x1b[3".as_bytes())))
    # The restored parser finishes the sequence: "1m" ends SGR 31.
    restored.write("1mX")
    assert_equal(restored.plain_text(), "abcX")


def test_continuation_limit_zero_rejects_mid_sequence() raises:
    var tracked = Terminal(cols=20, rows=5)
    tracked.set_continuation_max_bytes(64)
    tracked.write("abc\x1b[3")
    var decoder = SnapshotDecoder(encode_snapshot(tracked))
    decoder.set_max_continuation_bytes(0)
    assert_equal(decoder.max_continuation_bytes(), 0)
    with assert_raises():
        _ = decoder.decode()


def test_options_and_defaults() raises:
    var decoder = SnapshotDecoder(encode_snapshot(terminal_with_history(10)))
    assert_equal(decoder.max_continuation_bytes(), 65 * 1024 * 1024)
    assert_false(decoder.retain_continuation())
    assert_false(decoder.compress_history())
    decoder.set_compress_history(True)
    assert_true(decoder.compress_history())
    decoder.set_max_continuation_bytes(10)
    decoder.set_max_continuation_bytes(None)
    assert_equal(decoder.max_continuation_bytes(), 65 * 1024 * 1024)
    decoder.set_kitty_image_storage_limit(None)
    with assert_raises(contains="negative"):
        decoder.set_kitty_image_storage_limit(-1)

    _ = decoder.decode()
    with assert_raises(contains="invalid value"):
        decoder.set_compress_history(False)


def test_trailing_bytes_are_left() raises:
    var snapshot = encode_snapshot(terminal_with_history(10))
    var size = len(snapshot)
    var data = snapshot.copy()
    data.extend([1, 2, 3])
    var decoder = SnapshotDecoder(data^)
    assert_equal(decoder.source_offset().value(), 0)
    _ = decoder.decode()
    assert_equal(decoder.source_offset().value(), size)


def test_invalid_snapshots() raises:
    with assert_raises(contains="invalid value"):
        _ = SnapshotDecoder([1, 2, 3]).decode()
    var snapshot = encode_snapshot(terminal_with_history(100))
    var cut = List[UInt8](Span(snapshot)[: len(snapshot) // 2])
    with assert_raises(contains="invalid value"):
        _ = SnapshotDecoder(cut^).decode()


def main() raises:
    run_suite(TestSuite.discover_tests[__functions_in_module()]())
