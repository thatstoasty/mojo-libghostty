# libghostty-mojo

Mojo FFI bindings for [`libghostty-vt`](https://ghostty.org), the standalone
terminal-emulation core extracted from the [Ghostty](https://github.com/ghostty-org/ghostty)
terminal emulator.

`libghostty-vt` depends only on libc. This repo vendors a `rattler-build` recipe
that builds it into a conda package, and wraps it in a Mojo package.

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
| `libghostty_mojo.osc` | Incremental OSC sequence parsing (window title, icon, hyperlinks, ConEmu, …); `set_unknown_max_bytes` reports OSC numbers the parser does not implement, read with `OscCommand.unknown` as an `UnknownOsc` |
| `libghostty_mojo.sgr` | SGR attribute parsing (bold, italic, underline styles, 8/256/24-bit color) |
| `libghostty_mojo.key` | Key events and encoding to terminal escape sequences, incl. the Kitty keyboard protocol; `KeyEncoder.set_from_terminal` copies a terminal's key modes into the encoder |
| `libghostty_mojo.paste` | Paste safety checks and `encode_paste` (bracketed or plain, with unsafe bytes stripped) |
| `libghostty_mojo.terminal` | `Terminal` (feed VT output; read size, cursor, modes, title, colors, scrollback; scroll the viewport; `paste` into the running program; `write_until` to stop at the start or end of an OSC, APC or DCS string or at ground, returning a `WriteStop`, and `at_ground`; Kitty image storage limit, transmission mediums and animation ticks) and `Formatter` (plain text, VT or HTML snapshots, in memory with `format`/`format_bytes` or streamed through a `ByteWriter` with `format_to`) |
| `libghostty_mojo.render` | `RenderState` (a per-frame snapshot with dirty tracking, cursor, colors, palette and overscan), `RowIterator` and `RowCells` (per-row and per-cell text and resolved colors), `RowIterator.raw_cells()` (a whole row's packed cells as a read-only `Span[Cell]` from one library call, without copying), batched `read()` calls on all three returning `RenderFrame`, `RenderRow` and `RenderCell` (one library call per frame, row or cell instead of one per value), and `image_placements` (every image to draw as an `ImagePlacement`, in drawing order: layer, cell, pixel size and source rectangle) |
| `libghostty_mojo.mouse` | `MouseEvent` and `MouseEncoder`: mouse input to X10, UTF-8, SGR, urxvt or SGR-Pixels sequences, following the terminal's tracking modes |
| `libghostty_mojo.screen` | `Point` (active, viewport, screen and history coordinates), `GridRef` (one cell: text, grapheme codepoints, style, hyperlink, position), `TrackedGridRef` (follows its cell as the terminal scrolls and reflows), and `Cell`/`Row` values (width, content, semantic prompt marks, wrap flags) |
| `libghostty_mojo.selection` | `Selection` (ranges and blocks: order, contains, adjust, copy out as text, make active) and `select_word`/`_line`/`_all`/`_output`/`_word_between`, plus `SelectionGesture` and `SelectionGestureEvent` for click counting, drag and autoscroll |
| `libghostty_mojo.search` | `Search`: case-insensitive search of the screen and scrollback, with match lists, viewport matches and next/previous selection |
| `libghostty_mojo.effects` | `TerminalEffects`: the trait whose methods the terminal calls when the program writes back to its pty, rings the bell, sets the title or working directory, queries size, colors, version or device attributes, holds rendering, asks to resize the window, posts notifications, progress or prompt marks, sends unknown sequences, or uses the clipboard |
| `libghostty_mojo.encode` | `encode_focus`, `encode_size_report`, `encode_mode_report` and `encode_color_scheme_report`: reports an app sends to the program on its own |
| `libghostty_mojo.kitty` | `KittyGraphics`: the Kitty graphics images a program stored, as `KittyImage` (size, format, decoded pixels, generation for texture caching) and `KittyPlacements` (stored placements with their IDs, z-index, geometry and covered cells) |
| `libghostty_mojo.snapshot` | `encode_snapshot`/`encode_snapshot_to` (save a terminal's complete state, in memory or streamed through a `SnapshotWriter`, another name for `ByteWriter`) and `SnapshotDecoder` (restore it from bytes or a `SnapshotReader`, in one `decode` call or as `ready` then `next` with `SnapshotProgress` for each history page and image's pixels; continuation, history compression and image storage options) |
| `libghostty_mojo.sys` | Process-wide hooks: `enable_png_decoding`/`disable_png_decoding` (lets Kitty graphics accept PNG images), `set_log_handler` with a `LogHandler`, `log_to_stderr` and `disable_logging`, and `set_secure_random` with a `SecureRandom` source / `reset_secure_random` |
| `libghostty_mojo.png` | `decode_png` and `png_size`: a PNG decoder to 8-bit RGBA (every color type and bit depth, `tRNS` transparency, Adam7 interlacing), inflating with zlib loaded at run time |
| `libghostty_mojo.color` | `parse_color` (X11 names, hex, `rgb:`/`rgbi:`), `parse_x11_color`, `parse_palette_entry` (`N=COLOR` config lines), `default_palette`, `generate_palette` (fill the 256-color cube and gray ramp around a theme), `luminance`, `perceived_luminance`, `contrast_ratio` and `x11_colors` |
| `libghostty_mojo.unicode` | `codepoint_width`, `first_grapheme` and `text_width`: cell widths with the terminal's own width table and grapheme cluster rules (mode 2027 on or off) |
| `libghostty_mojo.build_info` | `version()` and `build_info()`: the loaded library's version, optimization mode and which features it was built with |
| `libghostty_mojo.allocator` | Custom allocators: implement `Allocator` (alloc and free, optionally resize and remap), wrap it in a `CustomAllocator` and pass `allocator=` to `Terminal`, `RenderState`, `SnapshotDecoder`, the parsers, events and encoders. What a terminal or render state creates (formatters, searches, iterators, restored terminals) uses the same allocator, and every user holds a reference, so it lives until the last one is freed. `SystemAllocator` (`posix_memalign`/`free`) is a memory source to wrap |
| `libghostty_mojo.manifest` | `type_manifest()` (the loaded library's C type manifest as JSON), `type_layout` and `field_offset` (sizes, alignments and field offsets from it), and `check_layouts()`, which confirms at startup that every struct the bindings pass to C matches the installed library |

Not bound yet: the `GHOSTTY_SYS_OPT_USERDATA` option (the hooks take static
handlers instead). Some accessors are also left out on purpose:
`ghostty_color_rgb_get`, `ghostty_sgr_attribute_tag`/`_value` and
`ghostty_sgr_unknown_full`/`_partial` just read struct fields, so the bindings
read those fields directly instead (see `GhosttyColorRgb`, `GhosttySgrAttribute`
and `GhosttySgrUnknown` in `libghostty_mojo/c/types.mojo`).

Left for later: the win32 key event fields (`ghostty_key_event_set_win32`,
`_get_win32` and `GhosttyKeyEventWin32`). They only matter to apps running on
Windows, which Mojo cannot target yet; bind them once it can. Until then,
`KeyEncoder.set_win32_input(True)` encodes keys without Windows key details.

Bound only at the raw layer (`ghostty_ffi()[]` in `libghostty_mojo/c/bindings.mojo`),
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

Two Mojo nightly pitfalls to know when adding bindings, both caused by C
reading or writing a Mojo stack local through a pointer cast to an untracked
origin:

- Outputs: Mojo may keep using the old value of the local instead of what C
  wrote. Declaring the local in a caller of the function that makes the C
  call avoids this only some of the time (a loop in `Search` still read a
  stale length that way), so every value C writes, including the handles the
  `*_new` constructors return, goes through an `_Out` heap slot
  (`libghostty_mojo/_ptr.mojo`) and is read back with `value()`.
- Inputs: a local that only C reads needs `_ = local` after the call, or its
  store can be dropped. That includes a field of a register-passable `self`:
  copy it to a local first, as `GridRef` does.
- Slot lifetime: Mojo frees a value after its last use. For an `_Out` slot
  that C only reads, the last use is `ptr()`, so the slot is freed before the
  C call runs and C reads freed memory. The color functions returned wrong
  luminances this way until they ended with `_ = slot^`.

Terminal effects are passed into each call (`term.write(data, effects)`)
rather than stored on the terminal: `Terminal` has no type parameter for a
handler, so owning one would need a type-erased box like `CustomAllocator`'s.
During the call the C userdata points at a stack context, and the callbacks
are registered once per effects type and removed by any call without effects.
Clipboard reads are opt-in (`comptime READS_CLIPBOARD = True`), because
registering that callback also turns on Kitty paste events. Replies C reads
back from a callback, such as the clipboard read reply, go in `_Out` heap slots
too: with a stack local the reply arrived empty.

Avoid passing `None` for an `Optional[Pointer]` output buffer too; the buffer
helpers start with a real buffer and grow it on `GHOSTTY_OUT_OF_SPACE` instead
of doing a NULL size query.

## Usage

```mojo
from libghostty_mojo import GridRef, KeyEncoder, KeyEvent, OscParser, Point, Search, SgrParser, Terminal, TerminalEffects, is_paste_safe, select_word, OSC_TERMINATOR_BEL
from libghostty_mojo.c.keys import GHOSTTY_KEY_ARROW_UP
from libghostty_mojo.c.types import GHOSTTY_SGR_ATTR_DIRECT_COLOR_FG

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
recipe/recipe.yaml     rattler-build recipe for the libghostty-vt conda package
libghostty_mojo/
  c/types.mojo         C types, enums and constants
  c/keys.mojo          the 176-entry GhosttyKey enum (generated from event.h)
  c/terminal.mojo      terminal and formatter types and constants (generated from terminal.h, formatter.h)
  c/modes.mojo         GhosttyMode constants and helpers (generated from modes.h)
  c/render.mojo        render state types and constants, image layers and the image list keys (generated from render.h, types.h)
  c/mouse.mojo         mouse event and encoder types and constants (generated from mouse/*.h)
  c/screen.mojo        cell, row, point, grid ref and style types and constants (generated from screen.h, point.h, style.h)
  c/selection.mojo     selection, option and gesture types and constants (generated from selection.h)
  c/search.mojo        search constants (generated from search.h)
  c/kitty_graphics.mojo  Kitty graphics handles, render-info struct and constants (generated from kitty_graphics.h)
  c/snapshot.mojo      snapshot decoder handle, reader struct and constants (generated from snapshot.h)
  c/sys.mojo           system hook types, callback signatures and constants (generated from sys.h)
  c/color.mojo         palette mask, X11 table entry and named color constants (color.h)
  c/build_info.mojo    build info keys and optimization modes (generated from build_info.h)
  c/effects.mojo       callback types, effect and encoder structs, and constants (enums generated from terminal.h and the encoder headers)
  c/raw_bindings.mojo  dlopen + raw C function pointers
  c/bindings.mojo      safe wrappers over the raw bindings
  c/api.mojo           process-wide library handle
  _ptr.mojo            helpers for handing Mojo values to C (see the pitfalls above)
  osc.mojo sgr.mojo key.mojo paste.mojo terminal.mojo render.mojo mouse.mojo
  screen.mojo selection.mojo search.mojo effects.mojo encode.mojo color.mojo
  unicode.mojo build_info.mojo kitty.mojo sys.mojo png.mojo snapshot.mojo
  manifest.mojo allocator.mojo
                       idiomatic Mojo API
scripts/build-lib.sh   builds the C package into ./output
test/ examples/
```

## Building

The C library is built with Zig from the official `libghostty-vt` source and
dependency tarballs (see `PACKAGING-LIBGHOSTTY.md` in the source), then consumed
as a normal conda dependency. Build it first — `./output` is listed as a local
channel in `pixi.toml` and is where the resulting `libghostty-vt` package lands.
This step is a plain script rather than a pixi task because pixi resolves every
environment before running any task, and the default environment depends on the
package this produces:

```bash
./scripts/build-lib.sh
```

Then install and run the tests:

```bash
pixi install && pixi run tests
```

```bash
pixi run examples
```

To point the bindings at a `libghostty-vt` outside the conda prefix, set
`GHOSTTY_VT_LIB_PATH` (as an environment variable or via `-D`).

The PNG decoder loads zlib when it first decodes an image: from
`$CONDA_PREFIX/lib` when set, otherwise the system's `libz.1.dylib` or
`libz.so.1`. Set `ZLIB_LIB_PATH` to use another copy.

## Status

The package pins a Mojo nightly (`1.4.0.dev2026121417`, from the `max-nightly`
channel). Nightlies break APIs often, so bump the pin deliberately and rerun the
tests.

Only `osx-arm64` is currently in `platforms`. The `linux-64` and `linux-aarch64`
builds are wired up in `.github/workflows/build-lib.yml` but have not been run,
so no `libghostty-vt` exists for them yet and a three-platform solve fails. Widen
`platforms` in `pixi.toml` once CI has published them.

## License

MIT
