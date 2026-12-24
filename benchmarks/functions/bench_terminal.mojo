"""Benchmarks for feeding program output to a `Terminal`.

Measures the cost of:
- Bulk writes  — 64 KiB of plain, styled, Unicode and cursor-addressed output in one call.
- Small writes — a few bytes per call, where the cost of the call itself shows.
- Effects      — the same plain output with a `TerminalEffects` handler attached.
- Creation     — making and freeing a terminal.

The terminal and the output are created once and not timed. Scrollback fills up
during the first iterations, so the bulk writes measure a terminal with full history.

These functions have no `main`; `benchmarks/run.mojo` registers and runs them.
From the workspace root::

    pixi run benchmarks
"""

from functions.data import COLS, ROWS
from std.benchmark import Bencher, keep

from ghoul import Terminal, TerminalEffects


struct _IgnoreEffects(TerminalEffects):
    """Handles every effect by doing nothing, so only the callback plumbing is measured."""

    def __init__(out self):
        pass


def bench_terminal_create(mut b: Bencher) raises:
    """Create and free a terminal."""

    def do() raises {}:
        var term = Terminal(cols=COLS, rows=ROWS)
        keep(term._effects_id)

    b.iter(do)


def bench_terminal_write(mut b: Bencher, output: String) raises:
    """Write a whole stream of output in one call."""
    var term = Terminal(cols=COLS, rows=ROWS)

    def do() raises {mut term, imm output}:
        term.write(output)

    b.iter(do)


def bench_terminal_write_effects(mut b: Bencher, output: String) raises:
    """Write a whole stream of output with an effects handler that ignores everything."""
    var term = Terminal(cols=COLS, rows=ROWS)
    var effects = _IgnoreEffects()

    def do() raises {mut term, mut effects, imm output}:
        term.write(output, effects)

    b.iter(do)


def bench_terminal_write_small(mut b: Bencher) raises:
    """Write one short word per call, as when echoing typed text."""
    var term = Terminal(cols=COLS, rows=ROWS)

    def do() raises {mut term}:
        term.write("word ")

    b.iter(do)


def bench_terminal_write_small_effects(mut b: Bencher) raises:
    """Write one short word per call with an effects handler attached."""
    var term = Terminal(cols=COLS, rows=ROWS)
    var effects = _IgnoreEffects()

    def do() raises {mut term, mut effects}:
        term.write("word ", effects)

    b.iter(do)
