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
bindings currently cover the parser/encoder subset of it:

| Module | What it does |
| --- | --- |
| `libghostty_mojo.osc` | Incremental OSC sequence parsing (window title, icon, hyperlinks, ConEmu, …) |
| `libghostty_mojo.sgr` | SGR attribute parsing (bold, italic, underline styles, 8/256/24-bit color) |
| `libghostty_mojo.key` | Key events and encoding to terminal escape sequences, incl. the Kitty keyboard protocol |
| `libghostty_mojo.paste` | Bracketed-paste safety checks |

The terminal, render-state, mouse, formatter, selection, search, snapshot and
Kitty graphics APIs are not bound yet. Some accessors are also left out on
purpose: `ghostty_color_rgb_get`, `ghostty_sgr_attribute_tag`/`_value` and
`ghostty_sgr_unknown_full`/`_partial` just read struct fields, so the bindings
read those fields directly instead (see `GhosttyColorRgb`, `GhosttySgrAttribute`
and `GhosttySgrUnknown` in `libghostty_mojo/c/types.mojo`).

Small C structs passed or returned by value, such as the 16-byte
`GhosttyString`, work through Mojo's `abi("C")` lowering, as
`ghostty_key_event_set_utf8`/`_get_utf8` show.

## Usage

```mojo
from libghostty_mojo import KeyEncoder, KeyEvent, OscParser, SgrParser, is_paste_safe, OSC_TERMINATOR_BEL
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
```

See `examples/` for more.

## Layout

```
recipe/recipe.yaml     rattler-build recipe for the libghostty-vt conda package
libghostty_mojo/
  c/types.mojo         C types, enums and constants
  c/keys.mojo          the 176-entry GhosttyKey enum (generated from event.h)
  c/raw_bindings.mojo  dlopen + raw C function pointers
  c/bindings.mojo      safe wrappers over the raw bindings
  c/api.mojo           process-wide library handle
  osc.mojo sgr.mojo key.mojo paste.mojo    idiomatic Mojo API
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
