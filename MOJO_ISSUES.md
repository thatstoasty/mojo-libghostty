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

### Not a Mojo bug: untracked origins hide C's reads and writes

These were first logged as three Mojo bugs: C writes to a local not being seen,
stores that only C reads being dropped, and values being destroyed before the
call that uses them. The cause is in these bindings. They cast pointers to
`ImmUntrackedOrigin` / `MutUntrackedOrigin`, which tells Mojo the pointer has
nothing to do with the value. Pointers that keep their real origin work, checked
with a small C library at `-O0` and `-O3`.

What the bindings do now:

- Raw wrapper functions take `ImmPointer[T, _]` and `MutPointer[T, _]`, and
  callers pass `Pointer(to=local)`.
- Library functions are loaded with `_resolve` as a `_DLCallable`, which fixes
  only the return type, so the origin survives up to the call. A NULL argument
  must be a typed `Optional`, never a bare `None`.
- A type that owns a C object has an `unsafe_ptr()` that returns the handle with
  the origin of `self`. This keeps the owner and all its fields alive through
  the call, in `__deinit__` too, so `_ = self._allocator^` is not needed.
- C structs that point to Mojo memory (`GhosttyString`, `GhosttyBuffer`,
  `GhosttySelectionBuffer`, `GhosttyWriter`, `GhosttyPaste` and others) have an
  `origin` parameter.

Untracked origins remain for memory the library owns and for pointers it keeps
after the call: the SGR parameters, the key event text, the snapshot reader, the
allocator record and the effects context. The effects context is a local, so
`terminal.mojo` still ends those calls with `_ = ctx^`.

Mojo rejects a list of pointers to several mutable locals, because each element
would alias all of them. Batch reads build the list untracked with `_slot` and
put the combined origin back at the call with `_slots`
(`libghostty_mojo/_ptr.mojo`).

### Not a Mojo bug: `None` for an optional output pointer

The C "pass NULL to ask for the size, then call again" pattern was dropped while
working around the stale reads above. It works with real origins and a typed
`Optional`. `Terminal.continuation` still starts with a 256-byte buffer and grows
it on `GHOSTTY_OUT_OF_SPACE`, which usually saves a call.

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
- **`OwnedDLHandle.get_function` returns an untyped callable.** It fixes only the
  return type, so nothing checks the arguments against the C signature except
  the raw wrapper functions. `_load_symbol` remains only for
  `ghostty_sys_log_stderr`, which is passed to C as a function pointer.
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
