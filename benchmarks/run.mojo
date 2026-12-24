"""Runs the benchmarks.

From the workspace root:

    pixi run benchmarks [--filter TEXT] [--print-relative] [--overwrite]

- `--filter TEXT` runs only the benchmarks whose name contains TEXT.
- `--print-relative` compares the results with those saved in `bench_result.txt`.
- `--overwrite` saves the results to `bench_result.txt`.
"""

from functions.bench_input import (
    bench_check_layouts,
    bench_key_encode,
    bench_mouse_encode,
    bench_osc_parse,
    bench_paste_encode,
    bench_sgr_parse,
    bench_text_width,
)
from functions.bench_render import (
    bench_render_cells_batch,
    bench_render_cells_getters,
    bench_render_cells_raw,
    bench_render_read_frame,
    bench_render_text,
    bench_render_update_line,
    bench_render_update_screen,
)
from functions.bench_screen import (
    bench_screen_grid_ref,
    bench_screen_plain_text,
    bench_screen_search,
    bench_screen_select_word,
    bench_snapshot_decode,
    bench_snapshot_encode,
)
from functions.bench_terminal import (
    bench_terminal_create,
    bench_terminal_write,
    bench_terminal_write_effects,
    bench_terminal_write_small,
    bench_terminal_write_small_effects,
)
from functions.data import plain_output, redraw_output, styled_output, unicode_output
from std.benchmark import Bench, BenchConfig, Bencher, BenchId
from std.subprocess import run as run_command
from std.sys import CompilationTarget, argv


comptime RESULTS_PATH = "bench_result.txt"
"""Where `--overwrite` saves results, relative to the workspace root."""
comptime REPETITIONS = 5
"""How many times each benchmark is measured; the report gives the spread."""
comptime NOISE_PERCENT = 5.0
"""Changes smaller than this are not highlighted."""


@fieldwise_init
struct Options(Copyable):
    """The command line options."""

    var filter: String
    var print_relative: Bool
    var overwrite: Bool

    @staticmethod
    def parse() raises -> Self:
        var options = Self("", False, False)
        var args = argv()
        var i = 1
        while i < len(args):
            if args[i] == "--print-relative":
                options.print_relative = True
            elif args[i] == "--overwrite":
                options.overwrite = True
            elif args[i] == "--filter" and i + 1 < len(args):
                i += 1
                options.filter = String(args[i])
            else:
                raise Error("unknown or incomplete option: ", args[i])
            i += 1
        if options.overwrite and options.filter:
            raise Error("--overwrite saves every result, so it cannot be used with --filter")
        return options^


@fieldwise_init
struct Result(Copyable):
    """The time one iteration of a benchmark takes, over `REPETITIONS` measurements."""

    var name: String
    var mean: Float64
    var min: Float64
    var max: Float64
    var bytes: Int
    """How many bytes one iteration processes, or 0 if that does not apply."""


struct Suite:
    """Runs the benchmarks and keeps their results."""

    var bench: Bench
    var filter: String
    var results: List[Result]

    def __init__(out self, var filter: String) raises:
        var config = BenchConfig()
        config.num_repetitions = REPETITIONS
        config.max_iters = 1_000_000_000
        config.min_runtime_secs = 0.1
        config.max_runtime_secs = 0.2
        self.bench = Bench(config^)
        self.filter = filter^
        self.results = []

    def run[F: def(mut Bencher) raises -> None](mut self, func: F, name: String) raises:
        """Run a benchmark that needs no input."""
        if self.filter in name:
            var first = len(self.bench.info_vec)
            self.bench.bench_function(func, BenchId(name))
            self._collect(name, first, 0)

    def run_text[F: def(mut Bencher, String) raises -> None](mut self, func: F, name: String, text: String) raises:
        """Run a benchmark over `text`, reporting its throughput."""
        if self.filter in name:
            var first = len(self.bench.info_vec)
            self.bench.bench_with_input(func, BenchId(name), text)
            self._collect(name, first, text.byte_length())

    def _collect(mut self, name: String, first: Int, bytes: Int) raises:
        """Combine the repetitions of one benchmark, which `Bench` records one by one."""
        var count = len(self.bench.info_vec) - first
        var result = Result(name, 0, Float64.MAX, 0, bytes)
        for i in range(first, first + count):
            var time = self.bench.info_vec[i].result.mean("ns")
            result.mean += time / Float64(count)
            result.min = min(result.min, time)
            result.max = max(result.max, time)
        self.results.append(result^)


def _pad(text: String, width: Int, right: Bool = False) -> String:
    var fill = String(" ") * max(width - text.byte_length(), 0)
    return fill + text if right else text + fill


def _fixed(value: Float64, decimals: Int = 1) -> String:
    """Format a number with a fixed count of decimals."""
    var scale = 10**decimals
    var scaled = Int(abs(value) * Float64(scale) + 0.5)
    var out = String("-") if value < 0 and scaled > 0 else String()
    out.write(scaled // scale)
    if decimals > 0:
        out.write(".", _pad_zeros(scaled % scale, decimals))
    return out^


def _pad_zeros(value: Int, width: Int) -> String:
    var digits = String(value)
    return String("0") * max(width - digits.byte_length(), 0) + digits


def report(suite: Suite) raises -> String:
    """Write the results as a table. Times are for one iteration."""
    var out = String()
    out.write("| ", _pad("name", 30), " |    mean (ns) |     min (ns) |     max (ns) |    MiB/s |\n")
    out.write("| ", String("-") * 30, " | -----------: | -----------: | -----------: | -------: |\n")
    for result in suite.results:
        var throughput = String("-")
        if result.bytes > 0:
            throughput = _fixed(Float64(result.bytes) / result.mean * 1e9 / (1024 * 1024))
        out.write("| ", _pad(result.name, 30))
        out.write(" | ", _pad(_fixed(result.mean), 12, right=True))
        out.write(" | ", _pad(_fixed(result.min), 12, right=True))
        out.write(" | ", _pad(_fixed(result.max), 12, right=True))
        out.write(" | ", _pad(throughput, 8, right=True), " |\n")
    return out^


def saved_means() raises -> Dict[String, Float64]:
    """Read the mean times from `bench_result.txt`."""
    var means = Dict[String, Float64]()
    with open(RESULTS_PATH, "r") as f:
        for line in f.read().splitlines():
            var columns = line.split("|")
            if len(columns) < 4:
                continue
            try:
                means[String(columns[1].strip())] = Float64(String(columns[2].strip()))
            except:
                pass  # The header.
    return means^


def print_relative(suite: Suite) raises:
    """Compare the mean times with the saved ones. Lower is better."""
    var old = saved_means()
    print("Compared with", RESULTS_PATH, "(negative is faster)\n")
    print("|", _pad("name", 30), "|     old (ns) |     new (ns) |   change |")
    print("|", String("-") * 30, "| -----------: | -----------: | -------: |")
    for result in suite.results:
        var before = old.get(result.name)
        if not before:
            print(
                "|",
                _pad(result.name, 30),
                "|            - |",
                _pad(_fixed(result.mean), 12, right=True),
                "|      new |",
            )
            continue
        var percent = (result.mean - before.value()) / before.value() * 100
        var change = _pad(String("+" if percent > 0 else "", _fixed(percent), "%"), 8, right=True)
        if percent <= -NOISE_PERCENT:
            change = String("\x1b[32m", change, "\x1b[0m")
        elif percent >= NOISE_PERCENT:
            change = String("\x1b[31m", change, "\x1b[0m")
        print(
            "|",
            _pad(result.name, 30),
            "|",
            _pad(_fixed(before.value()), 12, right=True),
            "|",
            _pad(_fixed(result.mean), 12, right=True),
            "|",
            change,
            "|",
        )
    print()


def system_info() raises -> String:
    """Describe the machine, since results from different machines cannot be compared."""
    var cpu: String
    comptime if CompilationTarget.is_macos():
        cpu = run_command("sysctl -n machdep.cpu.brand_string")
    else:
        cpu = run_command("uname -m")
    return String("System: ", run_command("uname -sr").strip(), "\nCPU: ", cpu.strip(), "\n")


def main() raises:
    var options = Options.parse()
    var suite = Suite(options.filter)

    var plain = plain_output()
    var styled = styled_output()
    var unicode = unicode_output()
    var redraw = redraw_output()

    # Feeding output to a terminal
    suite.run(bench_terminal_create, "terminal_create")
    suite.run_text(bench_terminal_write, "terminal_write_plain", plain)
    suite.run_text(bench_terminal_write, "terminal_write_styled", styled)
    suite.run_text(bench_terminal_write, "terminal_write_unicode", unicode)
    suite.run_text(bench_terminal_write, "terminal_write_redraw", redraw)
    suite.run_text(bench_terminal_write_effects, "terminal_write_plain_effects", plain)
    suite.run(bench_terminal_write_small, "terminal_write_small")
    suite.run(bench_terminal_write_small_effects, "terminal_write_small_effects")

    # Drawing frames
    suite.run(bench_render_update_line, "render_update_line")
    suite.run(bench_render_update_screen, "render_update_screen")
    suite.run(bench_render_read_frame, "render_read_frame")
    suite.run(bench_render_cells_getters, "render_cells_getters")
    suite.run(bench_render_cells_batch, "render_cells_batch")
    suite.run(bench_render_cells_raw, "render_cells_raw")
    suite.run(bench_render_text, "render_text")

    # Reading and saving the screen
    suite.run(bench_screen_plain_text, "screen_plain_text")
    suite.run(bench_screen_grid_ref, "screen_grid_ref")
    suite.run(bench_screen_select_word, "screen_select_word")
    suite.run(bench_screen_search, "screen_search")
    suite.run(bench_snapshot_encode, "snapshot_encode")
    suite.run(bench_snapshot_decode, "snapshot_decode")

    # Encoding input, parsing, startup
    suite.run(bench_key_encode, "key_encode")
    suite.run(bench_mouse_encode, "mouse_encode")
    suite.run_text(bench_paste_encode, "paste_encode", plain)
    suite.run(bench_osc_parse, "osc_parse")
    suite.run(bench_sgr_parse, "sgr_parse")
    suite.run_text(bench_text_width, "text_width_plain", plain)
    suite.run_text(bench_text_width, "text_width_unicode", unicode)
    suite.run(bench_check_layouts, "check_layouts")

    if len(suite.results) == 0:
        raise Error("no benchmark name contains '", options.filter, "'")

    var results = report(suite)
    print()
    print(results)
    if options.print_relative:
        print_relative(suite)
    if options.overwrite:
        with open(RESULTS_PATH, "w") as f:
            f.write(system_info(), "\n", results)
        print("Saved to", RESULTS_PATH)
