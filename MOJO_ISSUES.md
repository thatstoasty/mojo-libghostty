# Mojo issues hit while binding libghostty-vt

Gaps and bugs in Mojo that blocked parts of these bindings or forced a
workaround. Most were found on Mojo nightly `1.4.0.dev2026121417` on
osx-arm64. The package now uses Mojo 1.3.0, where the compiler crash, the two
`TrivialRegisterPassable` limits, the size of an `Optional` function and the
`Layout` gap were rechecked and still apply. Recheck each entry when moving to
another version.

Each entry says what happened, what the bindings do about it, and where.

## Blockers

### No Windows target

Mojo cannot build for Windows, so the win32 key event fields
(`ghostty_key_event_set_win32`, `_get_win32` and the `GhosttyKeyEventWin32`
struct) are not bound: nothing could use or test them. A `TODO(win32)` above
`KeyEvent` in `ghoul/key.mojo` and the README's "Left for later" note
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
after the call: the key event text, the snapshot reader, the
allocator record and the effects context. The effects context is a local, so
`terminal.mojo` still ends those calls with `_ = ctx^`.

Mojo rejects a list of pointers to several mutable locals, because each element
would alias all of them. Batch reads build the list untracked with `_slot` and
put the combined origin back at the call with `_slots`
(`ghoul/_ptr.mojo`).

### Not a Mojo bug: `None` for an optional output pointer

The C "pass NULL to ask for the size, then call again" pattern was dropped while
working around the stale reads above. It works with real origins and a typed
`Optional`. `Terminal.continuation` still starts with a 256-byte buffer and grows
it on `GHOSTTY_OUT_OF_SPACE`, which usually saves a call.

### Compiler crash on the size of a struct with a callback field

This crashes the compiler (a segfault on Mojo 1.3.0). It needs two files:

```mojo
# reqs.mojo
comptime Callback = def(Pointer[Reply[ImmUntrackedOrigin], ImmUntrackedOrigin]) abi("C") thin -> None


@fieldwise_init
struct Request(TrivialRegisterPassable):
    var reply: Callback


@fieldwise_init
struct Reply[origin: Origin](ImplicitlyCopyable):
    var data: Optional[Pointer[Int, Self.origin]]
```

```mojo
# main.mojo
from std.sys import size_of
from reqs import Request


def main():
    print(size_of[Request]())
```

It needs all of these: the structs are imported from another module, the callback
names a struct with an origin parameter, and that struct has an `Optional` pointer
using the origin. It works if `size_of[Reply[ImmUntrackedOrigin]]()` runs first,
or if the pointer is not `Optional`. That suggests the compiler reads the layout
of `Reply` before working it out, but this is a guess. Not reported yet.

Here `GhosttyClipboardRead` is `Request` and `GhosttyClipboardReadReply` is
`Reply`. The struct itself works; `check_layouts()` is what hit it. Instead,
`GhosttyClipboardReadReplyFn` in `ghoul/ghostty/effects.mojo` takes the
reply as `void*`, and `_on_clipboard_read` names the exact type when it calls it.

## Gaps that shaped the API

- **A struct with a union cannot be `TrivialRegisterPassable`.** `UnsafeUnion` in
  `std.ffi` matches the C layout and passes by value to C, but does not conform
  to that trait. `GhosttySgrAttribute`, `GhosttyTerminalScrollViewport` and
  `GhosttyTerminalUnknownSequence` use it and are copyable instead. The others
  stay plain structs: `GhosttyPoint` and `GhosttyTerminalResizeWindow` have only
  one real union member, and `GhosttyStyleColor` is four bytes with accessors
  that check the tag. `check_layouts()` in `ghoul/manifest.mojo` checks
  all of these against the loaded library.
- **An `Optional` function pointer is 16 bytes, not 8.** Optional data pointers
  use NULL for `None`, but functions do not, so a nullable C function pointer
  cannot be a typed struct field. Callback fields hold a plain typed function
  instead. Only three of them may be NULL in C: `resize` and `remap` in
  `GhosttyAllocatorVtable` and `read` in `GhosttyMimeReader`. The bindings always
  set all three.
- **Passing a function as `void*` takes an extra load.** `ghostty_terminal_set`
  and `ghostty_sys_set` take callbacks as `const void*`. Casting
  `Pointer(to=f)` to `Pointer[NoneType]` gives the address of the local holding
  the function, so `_fn_ptr` in `effects.mojo` casts to a pointer to a pointer and
  reads the function's address from it.
- **`OwnedDLHandle.get_function` returns an untyped callable.** It fixes only the
  return type, so nothing checks the arguments against the C signature except
  the raw wrapper functions. `_load_symbol` remains only for
  `ghostty_sys_log_stderr`, which is passed to C as a function pointer.
- **A struct with an `Optional` pointer field cannot be `TrivialRegisterPassable`,**
  because `Optional` is not. `GhosttyCellsView`, `GhosttySysImage`,
  `GhosttyClipboardReadReply`, `GhosttyPaste`, `GhosttyCodepoints` and the three
  `GhosttyTerminalSelect*Options` structs are `ImplicitlyCopyable` instead.
- **No byte string literals.** A non-ASCII escape such as `"\x89"` in a string
  literal is UTF-8 encoded into 2 bytes, so binary test data (PNG signatures,
  C1 control bytes) is built as `List[UInt8]`. A `String` would only work for
  bytes that are valid UTF-8.
- **`Layout` takes its alignment from the type only.** There is no way to ask
  `std.memory` for bytes at a runtime alignment, so `SystemAllocator` calls
  libc's `posix_memalign` and `free` through `external_call`.

## Design choices, not Mojo limits

- **Effects are passed into each call** (`term.write(data, effects)`), not stored
  on the terminal. ghostty has one slot per callback and one `userdata` per
  terminal, so one handler is active at a time, but different calls can use
  different handler types. `Terminal[E]` would fix one type per terminal and
  spread `E` to everything that points at a terminal. To send events to several
  handlers, write a `TerminalEffects` that forwards to them.
- **Copies use `List.extend` with a `Span`.** `std.memory` has `unsafe_memcpy`,
  but `extend` is the safe API. Revisit only if a copy shows up as slow.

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
- A t-string is not accepted where a `StringSpan` is expected; wrap it in
  `String(...)`.
- A trait used with `unsafe_deinit_pointee` must refine `Deinitable`.
- `out` is a reserved word, so C parameters named `out` are renamed.
- Breaking renames between nightlies (`UnsafePointer` merged into `Pointer`,
  `InlineArray` to `Array`, `StringSlice` to `StringSpan`, `__del__` to
  `__deinit__`, `bitcast`/`free` to `unsafe_bitcast`/`unsafe_free`) needed a
  pass over the whole package.
