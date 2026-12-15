# Mojo issues hit while binding libghostty-vt

Gaps and bugs in Mojo that blocked parts of these bindings or forced a
workaround. They were found on Mojo nightly `1.4.0.dev2026121417` (see
`pixi.toml`) on osx-arm64; recheck each one when moving to a newer Mojo.

Each entry says what happened, what the bindings do about it, and where.

## Blockers

### No Windows target

Mojo cannot build for Windows, so the win32 key event fields
(`ghostty_key_event_set_win32`, `_get_win32` and the `GhosttyKeyEventWin32`
struct) are not bound: nothing could use or test them. A `TODO(win32)` above
`KeyEvent` in `libghostty_mojo/key.mojo` and the README's "Left for later" note
track it. `KeyEncoder.set_win32_input(True)` still works, without Windows key
details.

## Bugs that needed workarounds

### C writes through a pointer to a stack local are not seen

When a function passes a pointer to its own local (cast to an untracked
origin) to a C call and then reads the local, Mojo may keep using the old
value instead of what C wrote. Python ctypes confirmed the library did write
it. Moving the local into a caller fixed it only some of the time: a loop in
`Search` still read a stale length.

Workaround: every value C writes, including the handles the `*_new`
constructors return, goes through an `_Out` heap slot
(`libghostty_mojo/_ptr.mojo`) and is read back with `value()`.

### Stores to a local that only C reads can be dropped

A local whose only reader is C, through an untracked pointer, can have its
store removed, because Mojo cannot see the read. This silently ignored key
encoder options and left the render row walk empty. It also hits a field of a
register-passable `self`.

Workaround: `_ = local` after the call, and copy `self` fields to a local
first (as `GridRef` does).

### Values are destroyed before a C call that uses them

Mojo destroys a value right after its last use. When that last use is taking
a pointer or a raw handle for a C call, the value is destroyed before the call
runs:

- An `_Out` slot that C only reads was freed before the call, so C read freed
  memory. The color luminance functions returned 0.38 for white this way.
- Passing `term._ptr` as a terminal's last use freed the terminal before
  `ghostty_terminal_continuation_alloc` ran, which then returned zeroed bytes.
  A C repro showed the library was fine.

- A `__deinit__` destroys any field its body does not use *before* the body
  runs. A type that freed its C object in `__deinit__` released its
  `CustomAllocator` first, so the library freed memory into an allocator that
  no longer existed, and the program crashed.

Workaround: end the scope with `_ = slot^` or `_ = term^`, and end each
`__deinit__` that frees C memory with `_ = self._allocator^`. Wrapper types that
borrow a C object (`OscCommand`, `Formatter`, `GridRef`, `Selection`, `Search`
and others) hold a `Pointer` back to their owner so it stays alive.

### Passing `None` for an optional output pointer

The C "pass NULL to ask for the size, then call again" pattern was dropped
while working around the stale-read bug above, and the README advises against
passing `None` for an `Optional[Pointer]` output buffer.

Instead: the buffer helpers (`_read_buffer` in
`libghostty_mojo/terminal.mojo`) start with a real 256-byte buffer and grow it
on `GHOSTTY_OUT_OF_SPACE`.

## Gaps that shaped the API

- **A terminal cannot hold an effects handler of any type.** Effects are passed
  into each call (`term.write(data, effects)`) rather than stored on the
  terminal. This was first blamed on the nightly having no way to build a value
  of a generic type in heap memory. That turned out to be wrong:
  `alloc(Layout[T](length=1)).unsafe_leak()` plus `unsafe_write` does it, and
  `SnapshotDecoder.from_reader` and `CustomAllocator` box values that way. What
  remains is that `Terminal` has no type parameter for its handler, so it would
  need a type-erased box with a function pointer to destroy it, as
  `CustomAllocator` uses. Storing effects that way is possible future work.
- **No unions.** C tagged unions (`GhosttyPoint`, `GhosttyTerminalScrollViewport`,
  `GhosttySgrAttribute`, `GhosttyStyleColor`) are mirrored as a tag plus padding
  or raw storage, with accessor methods that reinterpret the bytes.
  `GhosttyTerminalUnknownSequence` mirrors only the first 40 of its 136 bytes and
  is only read through library pointers. `check_layouts()` in
  `libghostty_mojo/manifest.mojo` now verifies all of these against the loaded
  library.
- **No direct way to take a function's address as an integer.** C callbacks
  are `abi("C")` functions stored in a local and converted with
  `Pointer(to=fn_var).unsafe_bitcast[UInt]()[]` (`_writer` in `terminal.mojo`,
  `_fn_ptr` in `effects.mojo`). `abi("C")` functions cannot capture state, so all
  state goes through the userdata address.
- **`OwnedDLHandle.get_function` returns an untyped callable.** `_load_symbol`
  in `libghostty_mojo/c/raw_bindings.mojo` restores each function's exact
  signature and raises a clear error for a missing symbol.
- **A struct with an `Optional` pointer field cannot be `TrivialRegisterPassable`.**
  Such structs are `ImplicitlyCopyable` instead.
- **`Codepoint` cannot be built from an integer.** `codepoint_width` also takes a
  plain `UInt32`.
- **No byte string literals.** A non-ASCII escape such as `"\x89"` in a string
  literal is UTF-8 encoded into 2 bytes, so binary test data (PNG signatures,
  C1 control bytes) is built as `List[UInt8]`.
- **No `memcpy` in `std.memory`.** Copies use `List.extend` with a `Span`.
- **`Layout` takes its alignment from the type only.** There is no way to ask
  `std.memory` for bytes at a runtime alignment, so `SystemAllocator` calls
  libc's `posix_memalign` and `free` through `external_call`.
- **No JSON reader in the standard library.** `libghostty_mojo/manifest.mojo`
  has a minimal one to read the library's type manifest.

## Smaller friction

- An origin keeps a borrowed value alive but does not stop the owner from being
  mutated in a later statement. A `RowIterator`, `RowCells` or `raw_cells()`
  span can outlive a `RenderState.update()` that invalidates it, and the
  compiler accepts it; the docs say so instead.
- A span over memory that C owns as `const` takes the mutability of the
  owner's origin, so `raw_cells()` builds it with the owner's origin and then
  converts it to an `ImmSpan`.

- `Optional.value()` on a temporary of a non-`ImplicitlyCopyable` type cannot be
  moved out, so callers write `.value().copy()` (for example on `UnknownOsc`).
- `ord("x")` returns `Int`, which does not compare with a `UInt8` byte without
  `UInt8(ord("x"))`.
- The static origin is not exported under a name; `StaticString.origin` works.
- A t-string is not accepted where a `StringSpan` is expected; wrap it in
  `String(...)`.
- A trait used with `unsafe_deinit_pointee` must refine `Deinitable`.
- `out` is a reserved word, so C parameters named `out` are renamed.
- Breaking renames between nightlies (`UnsafePointer` merged into `Pointer`,
  `InlineArray` to `Array`, `StringSlice` to `StringSpan`, `__del__` to
  `__deinit__`, `bitcast`/`free` to `unsafe_bitcast`/`unsafe_free`) needed a
  pass over the whole package.
