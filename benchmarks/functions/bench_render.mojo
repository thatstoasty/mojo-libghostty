"""Benchmarks for drawing frames from a `RenderState`.

Measures the cost of:
- Updating      — copying one changed line, or a whole changed screen, out of the terminal.
- Reading cells — visiting every cell of a styled screen in three ways: one getter per value
  (`RowCells.style` and friends), one batch read per cell (`RowCells.read`), and one
  read per row (`RowIterator.raw_cells`).

The three cell reads visit the same `COLS` x `ROWS` cells, but `raw_cells` gives only the
packed cell, without resolved colors or styles.

The update benchmarks include the write that changes the terminal; without a change
there would be nothing to update.

These functions have no `main`; `benchmarks/run.mojo` registers and runs them.
From the workspace root::

    pixi run benchmarks
"""

from functions.data import COLS, ROWS, styled_output
from std.benchmark import Bencher, keep

from ghoul import RenderState, Terminal


def _styled_state() raises -> RenderState:
    """A render state showing a full screen of styled text."""
    var term = Terminal(cols=COLS, rows=ROWS)
    term.write(styled_output())
    var state = RenderState()
    state.update(term)
    return state^


def bench_render_update_line(mut b: Bencher) raises:
    """Change one line and update the state."""
    var term = Terminal(cols=COLS, rows=ROWS)
    var state = RenderState()
    state.update(term)

    def do() raises {mut term, mut state}:
        term.write("\x1b[10;1Hchanged line")
        state.update(term)
        state.clean()

    b.iter(do)


def bench_render_update_screen(mut b: Bencher) raises:
    """Change every line and update the state."""
    var term = Terminal(cols=COLS, rows=ROWS)
    var state = RenderState()
    state.update(term)
    var frame = String()
    for row in range(ROWS):
        frame.write("\x1b[", row + 1, ";1Hrow ", row, "\x1b[K")

    def do() raises {mut term, mut state, imm frame}:
        term.write(frame)
        state.update(term)
        state.clean()

    b.iter(do)


def bench_render_read_frame(mut b: Bencher) raises:
    """Read the size, cursor and colors of a frame."""
    var state = _styled_state()

    def do() raises {imm state}:
        keep(state.read().cols)

    b.iter(do)


def bench_render_cells_getters(mut b: Bencher) raises:
    """Read every value of every cell with one call for each value, the same values as the batch read."""
    var state = _styled_state()

    def do() raises {imm state}:
        var rows = state.row_iterator()
        while rows.next():
            var cells = rows.cells()
            while cells.next():
                keep(cells.cell().raw)
                keep(cells.style().flags)
                keep(cells.grapheme_len())
                keep(cells.selected())
                keep(cells.has_styling())
                keep(Bool(cells.foreground_color()))
                keep(Bool(cells.background_color()))

    b.iter(do)


def bench_render_cells_batch(mut b: Bencher) raises:
    """Read every value of every cell with one batch call for each cell."""
    var state = _styled_state()

    def do() raises {imm state}:
        var rows = state.row_iterator()
        while rows.next():
            var cells = rows.cells()
            while cells.next():
                var cell = cells.read()
                keep(cell.cell.raw)
                keep(cell.style.flags)
                keep(cell.grapheme_len)
                keep(cell.selected)
                keep(cell.has_styling)
                keep(Bool(cell.foreground))
                keep(Bool(cell.background))

    b.iter(do)


def bench_render_cells_raw(mut b: Bencher) raises:
    """Read the packed value of every cell with one call for each row."""
    var state = _styled_state()

    def do() raises {imm state}:
        var rows = state.row_iterator()
        while rows.next():
            for cell in rows.raw_cells():
                keep(cell.raw)

    b.iter(do)


def bench_render_text(mut b: Bencher) raises:
    """Read the text of every row."""
    var state = _styled_state()

    def do() raises {imm state}:
        var rows = state.row_iterator()
        while rows.next():
            keep(rows.text().byte_length())

    b.iter(do)
