# Open Mojo issues

Mojo bugs and limits that these bindings work around. Checked on Mojo 1.3.0,
osx-arm64, except entries marked †, which were not retested there. Recheck each
one when moving to another version, and delete it once its workaround is gone.

## Bugs

| Issue | Where it matters | Workaround |
|---|---|---|
| [`size_of` crashes the compiler](#size_of-crashes-the-compiler) on some structs with a callback field | `check_layouts()`, on `GhosttyClipboardRead` | `GhosttyClipboardReadReplyFn` in `ghoul/ghostty/effects.mojo` takes the reply as `void*`; `_on_clipboard_read` names the exact type when it calls it |

### `size_of` crashes the compiler

Not reported to Modular yet. It needs two files:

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

It needs all of these:

- The structs are imported from another module.
- The callback names a struct with an origin parameter.
- That struct has an `Optional` pointer using the origin.

It works if `size_of[Reply[ImmUntrackedOrigin]]()` runs first, or if the pointer
is not `Optional`. That suggests the compiler reads the layout of `Reply` before
working it out, but this is a guess. In the bindings `Request` is
`GhosttyClipboardRead` and `Reply` is `GhosttyClipboardReadReply`.

## Missing features

| Limit | Workaround |
|---|---|
| A struct with an `UnsafeUnion` cannot be `TrivialRegisterPassable` | `GhosttySgrAttribute`, `GhosttyTerminalScrollViewport` and `GhosttyTerminalUnknownSequence` are copyable instead |
| A struct with an `Optional` pointer cannot be `TrivialRegisterPassable` | `GhosttyCellsView`, `GhosttySysImage`, `GhosttyClipboardReadReply`, `GhosttyPaste`, `GhosttyCodepoints` and the three `GhosttyTerminalSelect*Options` are `ImplicitlyCopyable` instead |
| An `Optional` function pointer is 16 bytes, not 8, so it cannot mirror a nullable C callback | Callback fields hold a plain typed function. C allows NULL for the allocator's `resize` and `remap` and for `GhosttyMimeReader.read`; the bindings always set them |
| A function cannot be passed as `void*`: casting `Pointer(to=f)` gives the address of the local, not of the function | `_fn_ptr` in `ghoul/effects.mojo` casts to a pointer to a pointer and loads the function's address |
| `OwnedDLHandle.get_function` does not check argument types † | The raw functions in `ghoul/ghostty/` declare them |
| A list cannot hold pointers to several mutable locals, because each would alias all of them † | `_slot` and `_slots` in `ghoul/_ptr.mojo` build the list untracked and restore the origins at the call |
| `Layout` takes its alignment from the type, not from a runtime value | `SystemAllocator` in `ghoul/allocator.mojo` calls `posix_memalign` and `free` |
| No byte string literals: `"\x89"` is UTF-8 encoded into 2 bytes | Binary test data is a `List[UInt8]` |
| No Windows target † | The win32 key event fields are not bound; see `TODO(win32)` in `ghoul/key.mojo` |

## Small friction

| Issue | Workaround |
|---|---|
| An origin keeps the owner alive but does not stop later changes to it, so a view can go stale | The docs of `RowIterator`, `RowCells` and `raw_cells()` say when they stop being valid |
| A span over C `const` memory takes the mutability of the owner's origin † | `raw_cells()` converts it to an `ImmSpan` |
| `Optional.value()` and `take()` cannot move out of a temporary | Store the `Optional` first, or use `.value().copy()` |
| A t-string is not accepted as a `StringSpan` | Wrap it in `String(...)` |
| `unsafe_deinit_pointee` needs a type that is `Deinitable` | Traits for boxed values refine `Deinitable` |
| `out` is a reserved word | C parameters named `out` are renamed |
