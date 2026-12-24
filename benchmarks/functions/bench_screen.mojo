"""Benchmarks for reading a terminal's screen and saving it.

Measures the cost of:
- Formatting — the screen and scrollback as plain text.
- Lookup     — one cell through a `GridRef`, and the word around a cell.
- Search     — finding every match of a word in the scrollback.
- Snapshots  — encoding a terminal, and restoring it.

Every benchmark reads a terminal that was filled with 64 KiB of plain log lines
before timing starts.

These functions have no `main`; `benchmarks/run.mojo` registers and runs them.
From the workspace root::

    pixi run benchmarks
"""

from functions.data import COLS, ROWS, plain_output
from std.benchmark import Bencher, keep

from ghoul import GridRef, Point, Search, SnapshotDecoder, Terminal, encode_snapshot, select_word


def _filled_terminal() raises -> Terminal:
    var term = Terminal(cols=COLS, rows=ROWS)
    term.write(plain_output())
    return term^


def bench_screen_plain_text(mut b: Bencher) raises:
    """Format the screen and scrollback as plain text."""
    var term = _filled_terminal()

    def do() raises {imm term}:
        keep(term.plain_text().byte_length())

    b.iter(do)


def bench_screen_grid_ref(mut b: Bencher) raises:
    """Look up one cell and read its text."""
    var term = _filled_terminal()

    def do() raises {imm term}:
        keep(GridRef(term, Point.active(20, 5)).text().byte_length())

    b.iter(do)


def bench_screen_select_word(mut b: Bencher) raises:
    """Find the word around a cell, as a double click does."""
    var term = _filled_terminal()

    def do() raises {imm term}:
        keep(Bool(select_word(term, Point.active(22, 5))))

    b.iter(do)


def bench_screen_search(mut b: Bencher) raises:
    """Search the scrollback for a word that is on every line."""
    var term = _filled_terminal()

    def do() raises {imm term}:
        var search = Search(term)
        search.set_needle("processed")
        search.run()
        keep(search.total_matches())

    b.iter(do)


def bench_snapshot_encode(mut b: Bencher) raises:
    """Encode the terminal as a snapshot."""
    var term = _filled_terminal()

    def do() raises {imm term}:
        keep(len(encode_snapshot(term)))

    b.iter(do)


def bench_snapshot_decode(mut b: Bencher) raises:
    """Restore a terminal from a snapshot, including copying the snapshot's bytes."""
    var snapshot = encode_snapshot(_filled_terminal())

    def do() raises {imm snapshot}:
        var term = SnapshotDecoder(snapshot.copy()).decode()
        keep(term._effects_id)

    b.iter(do)
