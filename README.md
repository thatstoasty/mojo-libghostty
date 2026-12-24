# ghoul

Mojo FFI bindings for [`libghostty-vt`](https://ghostty.org), the standalone
terminal-emulation core extracted from the [Ghostty](https://github.com/ghostty-org/ghostty)
terminal emulator.

`libghostty-vt` depends only on libc, and is installed from
[conda-forge](https://conda-forge.org).

![Mojo Version](https://img.shields.io/badge/Mojo%F0%9F%94%A5-1.3.0-orange)
![Build Status](https://github.com/thatstoasty/mojo-libghostty/actions/workflows/build.yml/badge.svg)
![Test Status](https://github.com/thatstoasty/mojo-libghostty/actions/workflows/test.yml/badge.svg)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)

## Adding the `ghoul` package to your project

First, you'll need to enable the `pixi-build` preview by adding this to the `workspace` section of your `pixi.toml` file.

```bash
preview = ["pixi-build"]
```

Then, add `"https://prefix.dev/pixi-build-backends"` to the list of channels in your `pixi.toml` file. You can add it with:

```bash
pixi workspace channel add "https://prefix.dev/pixi-build-backends"
```

Next, ensure that Modular's `mojo-forge` Conda channel is included in your `Pixi` project's workspace channel list. You can add it with:

```bash
pixi workspace channel add "https://forge.mojolang.org"
```

### SOON: Installing it from `mojo-forge`

Add `ghoul` to your project's dependencies and install it from Modular's `mojo-forge` Conda channel with the following command:

```bash
pixi add ghoul && pixi install
```

This will add `ghoul` to your project's dependencies and install it along with its dependencies.

### Building it from source

There's two ways to build `ghoul` from source: directly from the Git repository or by cloning the repository locally.

#### Building from source: Git

Run the following commands in your terminal:

```bash
pixi add ghoul --git "https://github.com/thatstoasty/ghoul.git" --tag "v0.5.1" && pixi install
```

#### Building from source: Local

```bash
# Clone the repository to your local machine
git clone https://github.com/thatstoasty/ghoul.git

# Add the package to your project from the local path
pixi add -s ./path/to/ghoul && pixi install
```

## What's bound

The bindings target `libghostty-vt` 1.1.0, which is released separately from the
Ghostty app under its own `vt-X.Y.Z` tags. Since 1.0 the library is a full
terminal (screen, render state, selection, search, Kitty graphics, …); these
bindings cover the parser/encoder subset plus the terminal, its formatter, the
render state, mouse encoding, cell access, selection, search, the terminal's
callbacks (effects), the standalone report encoders, Ghostty's color rules,
Unicode width measurement, the library's build info, Kitty graphics images
with the render state's image list, the process-wide hooks for PNG
decoding, logging and secure random bytes, and terminal snapshots:

| Module | What it does |
| --- | --- |
| `ghoul.osc` | Incremental OSC sequence parsing (window title, icon, hyperlinks, ConEmu, …); `set_unknown_max_bytes` reports OSC numbers the parser does not implement, read with `OscCommand.unknown` as an `UnknownOsc` |
| `ghoul.sgr` | SGR attribute parsing (bold, italic, underline styles, 8/256/24-bit color) |
| `ghoul.key` | Key events and encoding to terminal escape sequences, incl. the Kitty keyboard protocol; `KeyEncoder.set_from_terminal` copies a terminal's key modes into the encoder |
| `ghoul.paste` | Paste safety checks and `encode_paste` (bracketed or plain, with unsafe bytes stripped) |
| `ghoul.terminal` | `Terminal` (feed VT output; read size, cursor, modes, title, colors, scrollback; scroll the viewport; `paste` into the running program; `write_until` to stop at the start or end of an OSC, APC or DCS string or at ground, returning a `WriteStop`, and `at_ground`; Kitty image storage limit, transmission mediums and animation ticks) and `Formatter` (plain text, VT or HTML snapshots, in memory with `format`/`format_bytes` or streamed through a `ByteWriter` with `format_to`) |
| `ghoul.render` | `RenderState` (a per-frame snapshot with dirty tracking, cursor, colors, palette and overscan), `RowIterator` and `RowCells` (per-row and per-cell text and resolved colors), `RowIterator.raw_cells()` (a whole row's packed cells as a read-only `Span[Cell]` from one library call, without copying), batched `read()` calls on all three returning `RenderFrame`, `RenderRow` and `RenderCell` (one library call per frame, row or cell instead of one per value), and `image_placements` (every image to draw as an `ImagePlacement`, in drawing order: layer, cell, pixel size and source rectangle) |
| `ghoul.mouse` | `MouseEvent` and `MouseEncoder`: mouse input to X10, UTF-8, SGR, urxvt or SGR-Pixels sequences, following the terminal's tracking modes |
| `ghoul.screen` | `Point` (active, viewport, screen and history coordinates), `GridRef` (one cell: text, grapheme codepoints, style, hyperlink, position), `TrackedGridRef` (follows its cell as the terminal scrolls and reflows), and `Cell`/`Row` values (width, content, semantic prompt marks, wrap flags) |
| `ghoul.selection` | `Selection` (ranges and blocks: order, contains, adjust, copy out as text, make active) and `select_word`/`_line`/`_all`/`_output`/`_word_between`, plus `SelectionGesture` and `SelectionGestureEvent` for click counting, drag and autoscroll |
| `ghoul.search` | `Search`: case-insensitive search of the screen and scrollback, with match lists, viewport matches and next/previous selection |
| `ghoul.effects` | `TerminalEffects`: the trait whose methods the terminal calls when the program writes back to its pty, rings the bell, sets the title or working directory, queries size, colors, version or device attributes, holds rendering, asks to resize the window, posts notifications, progress or prompt marks, sends unknown sequences, or uses the clipboard |
| `ghoul.encode` | `encode_focus`, `encode_size_report`, `encode_mode_report` and `encode_color_scheme_report`: reports an app sends to the program on its own |
| `ghoul.kitty` | `KittyGraphics`: the Kitty graphics images a program stored, as `KittyImage` (size, format, decoded pixels, generation for texture caching) and `KittyPlacements` (stored placements with their IDs, z-index, geometry and covered cells) |
| `ghoul.snapshot` | `encode_snapshot`/`encode_snapshot_to` (save a terminal's complete state, in memory or streamed through a `SnapshotWriter`, another name for `ByteWriter`) and `SnapshotDecoder` (restore it from bytes or a `SnapshotReader`, in one `decode` call or as `ready` then `next` with `SnapshotProgress` for each history page and image's pixels; continuation, history compression and image storage options) |
| `ghoul.sys` | Process-wide hooks: `enable_png_decoding`/`disable_png_decoding` (lets Kitty graphics accept PNG images), `set_log_handler` with a `LogHandler`, `log_to_stderr` and `disable_logging`, and `set_secure_random` with a `SecureRandom` source / `reset_secure_random` |
| `ghoul.png` | `decode_png` and `png_size`: a PNG decoder to 8-bit RGBA (every color type and bit depth, `tRNS` transparency, Adam7 interlacing), inflating with zlib loaded at run time |
| `ghoul.color` | `parse_color` (X11 names, hex, `rgb:`/`rgbi:`), `parse_x11_color`, `parse_palette_entry` (`N=COLOR` config lines), `default_palette`, `generate_palette` (fill the 256-color cube and gray ramp around a theme), `luminance`, `perceived_luminance`, `contrast_ratio` and `x11_colors` |
| `ghoul.unicode` | `codepoint_width`, `first_grapheme` and `text_width`: cell widths with the terminal's own width table and grapheme cluster rules (mode 2027 on or off) |
| `ghoul.build_info` | `version()` and `build_info()`: the loaded library's version, optimization mode and which features it was built with |
| `ghoul.allocator` | Custom allocators: implement `Allocator` (alloc and free, optionally resize and remap), wrap it in a `CustomAllocator` and pass `allocator=` to `Terminal`, `RenderState`, `SnapshotDecoder`, the parsers, events and encoders. What a terminal or render state creates (formatters, searches, iterators, restored terminals) uses the same allocator, and every user holds a reference, so it lives until the last one is freed. `SystemAllocator` (`posix_memalign`/`free`) is a memory source to wrap |
| `ghoul.manifest` | `type_manifest()` (the loaded library's C type manifest as JSON), `type_layout` and `field_offset` (sizes, alignments and field offsets from it), and `check_layouts()`, which confirms at startup that every struct the bindings pass to C matches the installed library |

Not bound yet: the `GHOSTTY_SYS_OPT_USERDATA` option (the hooks take static
handlers instead). Some accessors are also left out on purpose:
`ghostty_color_rgb_get`, `ghostty_sgr_attribute_tag`/`_value` and
`ghostty_sgr_unknown_full`/`_partial` just read struct fields, so the bindings
read those fields directly instead (see `GhosttyColorRgb`, `GhosttySgrAttribute`
and `GhosttySgrUnknown` in `ghoul/ghostty/types.mojo`).

Left for later: the win32 key event fields (`ghostty_key_event_set_win32`,
`_get_win32` and `GhosttyKeyEventWin32`). They only matter to apps running on
Windows, which Mojo cannot target yet; bind them once it can. Until then,
`KeyEncoder.set_win32_input(True)` encodes keys without Windows key details.

Bound only at the raw layer (the `ghostty_*` free functions in `ghoul/ghostty/`),
with no wrapper of their own: the batch getters for terminals, screen cells and
rows, searches, selection gestures and the snapshot decoder
(`ghostty_terminal_get_multi`, `ghostty_cell_get_multi`, `ghostty_row_get_multi`,
`ghostty_search_get_multi`, `ghostty_selection_gesture_get_multi`,
`ghostty_snapshot_decoder_get_multi`), plus `ghostty_snapshot_encode_alloc`,
`ghostty_terminal_continuation_write`/`_alloc` and `ghostty_sized_init`, which the
existing wrappers cover.
A batch read stops at the first key with no value, so put keys that may have none
last.

Small C structs passed or returned by value, such as the 16-byte
`GhosttyString`, work through Mojo's `abi("C")` lowering, as
`ghostty_key_event_set_utf8`/`_get_utf8` show; so does the 24-byte
`GhosttyTerminalScrollViewport` passed to `ghostty_terminal_scroll_viewport`,
the 24-byte `GhosttyPoint` passed to `ghostty_terminal_grid_ref` and the
selection calls, and the two-float `GhosttyMousePosition`, passed and returned
by value.

Grid references, selections and search matches are snapshots that point into
the terminal's memory and are only valid until the terminal next changes. The
Mojo types holding them (`GridRef`, `Selection`, `Search`, …) keep an immutable
`Pointer` to their `Terminal`, so the terminal outlives them, but they cannot
stop you from writing to it and then reading a stale reference.

Pointers passed to C keep the origin of the Mojo value they point to, so Mojo
keeps the value alive through the call and knows C may read or write it. When
adding bindings:

- Raw functions take `ImmPointer[T, _]` and `MutPointer[T, _]`; pass
  `Pointer(to=local)`, or `_void(local)` (`ghoul/_ptr.mojo`) for a
  `void*`. Do not cast to an untracked origin for a value C only uses during
  the call: Mojo may then destroy it early or miss what C wrote.
- Types that own a C object have an `unsafe_ptr()` that returns the handle with
  the origin of `self`. Pass that, not `self._ptr`, so the owner and its fields
  stay alive, in `__deinit__` too.
- C structs holding pointers to Mojo memory, such as `GhosttyString` and
  `GhosttyBuffer`, have an `origin` parameter.
- Untracked origins are for memory the library owns, and for pointers the
  library keeps after the call. In the second case the Mojo object that made the
  call holds the memory in a field, as `KeyEvent` does with its text.
- Symbols are loaded by return type only, so the raw functions are what checks
  argument types. Pass a typed `Optional` for NULL, never a bare `None`.
- Copy C memory with `List.extend` and a `Span`. It is safe, unlike
  `unsafe_memcpy`; revisit only if a copy shows up as slow.

[MOJO_ISSUES.md](MOJO_ISSUES.md) lists the Mojo bugs and limits the bindings work
around.

Terminal effects are passed into each call (`term.write(data, effects)`)
rather than stored on the terminal. The library has one slot per callback and one
`userdata` per terminal, so one handler is active at a time, but different calls
can use different handler types. A `Terminal[E]` would fix one type per terminal
and spread `E` to everything that points at a terminal. To send events to several
handlers, write a `TerminalEffects` that forwards to them.
During the call the C userdata points at a stack context, and the callbacks
are registered once per effects type and removed by any call without effects.
Clipboard reads are opt-in (`comptime READS_CLIPBOARD = True`), because
registering that callback also turns on Kitty paste events.

## Usage

```mojo
from ghoul import GridRef, KeyEncoder, KeyEvent, OscParser, Point, Search, SgrParser, Terminal, TerminalEffects, is_paste_safe, select_word, OSC_TERMINATOR_BEL
from ghoul.ghostty.keys import GHOSTTY_KEY_ARROW_UP
from ghoul.ghostty.types import GHOSTTY_SGR_ATTR_DIRECT_COLOR_FG

def main() raises:
    # Parse an OSC sequence.
    var osc = OscParser()
    osc.feed("0;my window title")
    var command = osc.finish(OSC_TERMINATOR_BEL)
    if command:
        print(command.value().window_title().value())   # my window title

    # Decode SGR parameters.
    var sgr = SgrParser()
    for attr in sgr.parse([38, 2, 255, 128, 0]):
        if attr.tag == GHOSTTY_SGR_ATTR_DIRECT_COLOR_FG:
            print(attr.value_rgb())                     # #ff8000

    # Encode a key press.
    var event = KeyEvent()
    event.set_key(GHOSTTY_KEY_ARROW_UP)
    print(repr(KeyEncoder().encode(event)))             # '\x1b[A'

    # Check paste safety.
    print(is_paste_safe("rm -rf /\n"))                  # False

    # Emulate a terminal and snapshot its screen.
    var term = Terminal(cols=80, rows=24)
    term.write("hello\r\n\x1b[1mworld\x1b[0m")
    print(repr(term.plain_text()))                      # 'hello\nworld'
    print(term.cursor_x(), term.cursor_y())             # 5 1

    # Read one cell, select a word and search the scrollback.
    var cell = GridRef(term, Point.active(0, 1))
    print(cell.text(), cell.style().bold())             # w True
    print(select_word(term, Point.active(2, 1)).value().text())   # world
    var search = Search(term)
    search.set_needle("WORLD")
    search.run()
    print(search.total_matches())                       # 1

    # Answer the program's queries through effects.
    var effects = Replies()
    term.write("\x1b[6n", effects)                      # Cursor position query.
    print(repr(String(from_utf8_lossy=effects.out)))   # '\x1b[2;6R'


struct Replies(TerminalEffects):
    var out: List[UInt8]

    def __init__(out self):
        self.out = []

    def write_pty(mut self, data: Span[UInt8, _]):
        self.out.extend(data)                          # Send to the program's pty.
```

See `examples/` for more.

## Layout

```
ghoul/
  ghostty/types.mojo    C types, enums and constants
  ghostty/keys.mojo     the 176-entry GhosttyKey enum (generated from event.h)
  ghostty/terminal.mojo terminal and formatter types and constants (generated from terminal.h, formatter.h)
  ghostty/modes.mojo    GhosttyMode constants and helpers (generated from modes.h)
  ghostty/render.mojo   render state types and constants, image layers and the image list keys (generated from render.h, types.h)
  ghostty/mouse.mojo    mouse event and encoder types and constants (generated from mouse/*.h)
  ghostty/screen.mojo   cell, row, point, grid ref and style types and constants (generated from screen.h, point.h, style.h)
  ghostty/selection.mojo selection, option and gesture types and constants (generated from selection.h)
  ghostty/search.mojo   search constants (generated from search.h)
  ghostty/kitty_graphics.mojo Kitty graphics handles, render-info struct and constants (generated from kitty_graphics.h)
  ghostty/snapshot.mojo snapshot decoder handle, reader struct and constants (generated from snapshot.h)
  ghostty/sys.mojo      system hook types, callback signatures and constants (generated from sys.h)
  ghostty/color.mojo    palette mask, X11 table entry and named color constants (color.h)
  ghostty/build_info.mojo build info keys and optimization modes (generated from build_info.h)
  ghostty/effects.mojo  callback types, effect and encoder structs, and constants (enums generated from terminal.h and the encoder headers)
  ghostty/handle.mojo  library loading + raw C function pointers (`ghostty_vt_handle`)
  ghostty/api.mojo     process-wide library handle (`ghostty()`)
                       (each ghostty/*.mojo topic file also holds the `ghostty_*` free functions for its area)
  ghostty/osc.mojo ghostty/sgr.mojo ghostty/unicode.mojo
                       OSC parser, SGR parser and Unicode width functions
  _ptr.mojo            helpers for handing Mojo values to C (see above)
  osc.mojo sgr.mojo key.mojo paste.mojo terminal.mojo render.mojo mouse.mojo
  screen.mojo selection.mojo search.mojo effects.mojo encode.mojo color.mojo
  unicode.mojo build_info.mojo kitty.mojo sys.mojo png.mojo snapshot.mojo
  manifest.mojo allocator.mojo
                       idiomatic Mojo API
scripts/cabi_check.py scripts/test_static.sh scripts/test_readme_examples.mojo
scripts/run_examples.sh
                       checks, run as pixi tasks (see below)
test/ examples/ benchmarks/
```

## Building

Pixi installs `libghostty-vt` along with everything else:

```bash
pixi install && pixi run tests
```

```bash
pixi run examples
```

To point the bindings at a `libghostty-vt` outside the conda prefix, set
`GHOSTTY_VT_LIB_PATH` (as an environment variable or via `-D`).

### Static linking

A program can carry its own copy of `libghostty-vt` instead of loading the shared
library. Compile it with `-D GHOSTTY_VT_STATIC=true`, link the whole archive, and
export its symbols, because the bindings look them up by name in the running
program. On macOS:

```bash
mojo build -D GHOSTTY_VT_STATIC=true \
  -Xlinker -force_load -Xlinker "$CONDA_PREFIX/lib/libghostty-vt.a" \
  -Xlinker -export_dynamic main.mojo
```

On Linux (not tested yet):

```bash
mojo build -D GHOSTTY_VT_STATIC=true \
  -Xlinker --whole-archive -Xlinker "$CONDA_PREFIX/lib/libghostty-vt.a" \
  -Xlinker --no-whole-archive -Xlinker --export-dynamic main.mojo
```

`mojo run` cannot link an archive, so it always needs the shared library. The
program still needs Mojo's own runtime library, and loads zlib to decode PNGs.

### Checks

| Task | Checks |
|---|---|
| `pixi run tests` | The tests, with the shared library |
| `pixi run tests_static` | The tests, built with `libghostty-vt` linked statically |
| `pixi run cabi_check` | Every constant and struct layout in `ghoul/ghostty` against the C headers |
| `pixi run test_readme_examples` | That the Mojo examples in this file compile |
| `pixi run lint_docs` | That everything public has a docstring |

### Benchmarks

```bash
pixi run benchmarks
```

This times writing output to a terminal, drawing frames, reading and saving the
screen, encoding input and parsing. Add `--filter TEXT` to run only the benchmarks
whose name contains TEXT, `--print-relative` to compare with the results saved in
`bench_result.txt`, or `--overwrite` to save new ones. Only compare results from
the same machine.

### Releasing

Change `version` in `pixi.toml` and merge to `main`. `release.yml` checks that the
package can be published, tags it and creates a GitHub release; `publish.yml` then
publishes it to `mojo-forge`. The check fails for now: a published package cannot
depend on EmberJson from git.

### zlib

The PNG decoder loads zlib when it first decodes an image: from
`$CONDA_PREFIX/lib` when set, otherwise the system's `libz.1.dylib` or
`libz.so.1`. Set `ZLIB_LIB_PATH` to use another copy.

## Status

The package targets stable Mojo 1.3 (`>=1.3.0,<1.4.0`, from the `max` channel).
It uses [EmberJson](https://github.com/thatstoasty/EmberJson) to read the
library's type manifest.

It is developed on `osx-arm64`. `linux-64` and `linux-aarch64` are also in
`platforms` and in the CI test matrix, and need glibc 2.34 or newer.

## License

MIT
