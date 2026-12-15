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
render state and mouse encoding:

| Module | What it does |
| --- | --- |
| `libghostty_mojo.osc` | Incremental OSC sequence parsing (window title, icon, hyperlinks, ConEmu, …) |
| `libghostty_mojo.sgr` | SGR attribute parsing (bold, italic, underline styles, 8/256/24-bit color) |
| `libghostty_mojo.key` | Key events and encoding to terminal escape sequences, incl. the Kitty keyboard protocol |
| `libghostty_mojo.paste` | Bracketed-paste safety checks |
| `libghostty_mojo.terminal` | `Terminal` (feed VT output; read size, cursor, modes, title, colors, scrollback; scroll the viewport) and `Formatter` (plain text, VT or HTML snapshots) |
| `libghostty_mojo.render` | `RenderState` (a per-frame snapshot with dirty tracking, cursor, colors, palette and overscan), `RowIterator` and `RowCells` (per-row and per-cell text and resolved colors) |
| `libghostty_mojo.mouse` | `MouseEvent` and `MouseEncoder`: mouse input to X10, UTF-8, SGR, urxvt or SGR-Pixels sequences, following the terminal's tracking modes |

Not bound yet: the terminal's callback options (`WRITE_PTY`, bell, clipboard,
…), grid refs and points, `ghostty_terminal_vt_write_until`, the writer-callback
and allocating variants (`ghostty_formatter_format`, `_format_alloc`), the
render state's image iterator, raw `GhosttyRow`/`GhosttyCell` values and full
cell styles (these belong with the screen API), the `*_get_multi` batch getters,
and the selection, search, snapshot and Kitty graphics APIs. Some accessors are also left out on
purpose: `ghostty_color_rgb_get`, `ghostty_sgr_attribute_tag`/`_value` and
`ghostty_sgr_unknown_full`/`_partial` just read struct fields, so the bindings
read those fields directly instead (see `GhosttyColorRgb`, `GhosttySgrAttribute`
and `GhosttySgrUnknown` in `libghostty_mojo/c/types.mojo`).

Small C structs passed or returned by value, such as the 16-byte
`GhosttyString`, work through Mojo's `abi("C")` lowering, as
`ghostty_key_event_set_utf8`/`_get_utf8` show; so does the 24-byte
`GhosttyTerminalScrollViewport` passed to `ghostty_terminal_scroll_viewport`
and the two-float `GhosttyMousePosition`, passed and returned by value.

One Mojo nightly pitfall to know when adding bindings: when a function declares
a stack local, casts its address to an untracked origin and passes it straight
to a raw C function pointer, Mojo may not see the C write and keeps the old
value. Declare the local in the caller and pass its pointer into a wrapper
method instead, as `Terminal._get` and `_read_buffer` in
`libghostty_mojo/terminal.mojo` do. Avoid passing `None` for an
`Optional[Pointer]` output buffer too; the buffer helpers start with a real
buffer and grow it on `GHOSTTY_OUT_OF_SPACE` instead of doing a NULL size query.
The reverse holds for inputs: a local that only C reads through such a pointer
needs `_ = local` after the call, or its store can be dropped.

## Usage

```mojo
from libghostty_mojo import KeyEncoder, KeyEvent, OscParser, SgrParser, Terminal, is_paste_safe, OSC_TERMINATOR_BEL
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
  c/render.mojo        render state types and constants (generated from render.h)
  c/mouse.mojo         mouse event and encoder types and constants (generated from mouse/*.h)
  c/raw_bindings.mojo  dlopen + raw C function pointers
  c/bindings.mojo      safe wrappers over the raw bindings
  c/api.mojo           process-wide library handle
  osc.mojo sgr.mojo key.mojo paste.mojo terminal.mojo render.mojo mouse.mojo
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
