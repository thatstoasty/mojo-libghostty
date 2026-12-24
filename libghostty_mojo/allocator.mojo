"""Custom allocators: run the library on memory you control.

Most programs never need this: everything uses the library's default
allocator unless given a `CustomAllocator`. Implement `Allocator`, wrap it in
a `CustomAllocator`, and pass that to constructors such as `Terminal`. Objects
a terminal or render state creates (formatters, searches, iterators and so on)
use the same allocator. Each object holds a reference to it, so the
allocator lives until the last object using it is freed.
"""

from std.ffi import c_int, c_size_t, external_call
from std.memory import Allocation, Layout, alloc, dealloc

from libghostty_mojo.ghostty.types import (
    GhosttyAllocator,
    GhosttyAllocatorAllocFn,
    GhosttyAllocatorFreeFn,
    GhosttyAllocatorRecord,
    GhosttyAllocatorRemapFn,
    GhosttyAllocatorResizeFn,
    GhosttyAllocatorVtable,
    MutExternalPointer,
)


trait Allocator(Deinitable, Movable):
    """Hands out and takes back memory for the library.

    The interface matches Zig's `std.mem.Allocator`, which the library uses
    internally. `alignment` is in bytes and always a power of two. When the
    library resizes or frees a block it passes the length and alignment it
    used to allocate it, so an allocator need not record them.

    Calls happen during library calls on the objects that use the allocator,
    on the thread making those calls.
    """

    def alloc(mut self, length: Int, alignment: Int) -> Optional[MutExternalPointer[UInt8]]:
        """Allocate a block.

        Args:
            length: Its size in bytes, greater than zero.
            alignment: Its alignment in bytes.

        Returns:
            The block, or `None` if out of memory.
        """
        ...

    def free(mut self, memory: MutExternalPointer[UInt8], length: Int, alignment: Int):
        """Free a block. The library never uses it again.

        Args:
            memory: The block.
            length: Its current size in bytes.
            alignment: Its alignment in bytes.
        """
        ...

    def resize(mut self, memory: MutExternalPointer[UInt8], length: Int, alignment: Int, new_length: Int) -> Bool:
        """Grow or shrink a block without moving it.

        The default always refuses, so the library allocates, copies and frees.

        Args:
            memory: The block.
            length: Its current size in bytes.
            alignment: Its alignment in bytes.
            new_length: The size wanted.

        Returns:
            True if the block is now `new_length` bytes at the same address.
        """
        return False

    def remap(
        mut self, memory: MutExternalPointer[UInt8], length: Int, alignment: Int, new_length: Int
    ) -> Optional[MutExternalPointer[UInt8]]:
        """Grow or shrink a block, possibly moving it, when that is cheaper than a copy.

        The default always refuses. Return `None` whenever the only way would
        be to allocate, copy and free: the library does that itself.

        Args:
            memory: The block. Invalid after a successful remap.
            length: Its current size in bytes.
            alignment: Its alignment in bytes.
            new_length: The size wanted.

        Returns:
            The block's address, holding the old contents, or `None`.
        """
        return None


@fieldwise_init
struct SystemAllocator(Allocator, ImplicitlyCopyable):
    """The C library's `posix_memalign` and `free`.

    Useful as the memory source of an allocator that wraps it, for example
    to count or limit what the library uses.
    """

    def alloc(mut self, length: Int, alignment: Int) -> Optional[MutExternalPointer[UInt8]]:
        """Allocate a block with `posix_memalign`.

        Args:
            length: Its size in bytes.
            alignment: Its alignment in bytes.

        Returns:
            The block, or `None` if out of memory.
        """
        var out = List[UInt](length=1, fill=0)
        # posix_memalign needs at least pointer alignment.
        var code = external_call["posix_memalign", c_int](
            out.unsafe_ptr(), c_size_t(max(alignment, 8)), c_size_t(length)
        )
        if code != 0 or out[0] == 0:
            return None
        return MutExternalPointer[UInt8](unsafe_from_address=Int(out[0]))

    def free(mut self, memory: MutExternalPointer[UInt8], length: Int, alignment: Int):
        """Free a block with `free`.

        Args:
            memory: The block.
            length: Its size, unused.
            alignment: Its alignment, unused.
        """
        external_call["free", NoneType](memory)


def _on_alloc[
    A: Allocator
](ctx: MutExternalPointer[NoneType], length: c_size_t, alignment: UInt8, ret_addr: UInt) abi("C") -> Optional[
    MutExternalPointer[UInt8]
]:
    """C `alloc` callback.

    Parameters:
        A: The allocator type.

    Args:
        ctx: The boxed allocator.
        length: Bytes wanted.
        alignment: Log2 of the alignment.
        ret_addr: Caller address, unused.

    Returns:
        The block, or NULL.
    """
    return ctx.unsafe_bitcast[A]()[].alloc(Int(length), 1 << Int(alignment))


def _on_resize[
    A: Allocator
](
    ctx: MutExternalPointer[NoneType],
    memory: MutExternalPointer[UInt8],
    length: c_size_t,
    alignment: UInt8,
    new_length: c_size_t,
    ret_addr: UInt,
) abi("C") -> Bool:
    """C `resize` callback.

    Parameters:
        A: The allocator type.

    Args:
        ctx: The boxed allocator.
        memory: The block.
        length: Its size.
        alignment: Log2 of the alignment.
        new_length: The size wanted.
        ret_addr: Caller address, unused.

    Returns:
        Whether it was resized in place.
    """
    return ctx.unsafe_bitcast[A]()[].resize(memory, Int(length), 1 << Int(alignment), Int(new_length))


def _on_remap[
    A: Allocator
](
    ctx: MutExternalPointer[NoneType],
    memory: MutExternalPointer[UInt8],
    length: c_size_t,
    alignment: UInt8,
    new_length: c_size_t,
    ret_addr: UInt,
) abi("C") -> Optional[MutExternalPointer[UInt8]]:
    """C `remap` callback.

    Parameters:
        A: The allocator type.

    Args:
        ctx: The boxed allocator.
        memory: The block.
        length: Its size.
        alignment: Log2 of the alignment.
        new_length: The size wanted.
        ret_addr: Caller address, unused.

    Returns:
        The block's new address, or NULL.
    """
    return ctx.unsafe_bitcast[A]()[].remap(memory, Int(length), 1 << Int(alignment), Int(new_length))


def _on_free[
    A: Allocator
](
    ctx: MutExternalPointer[NoneType],
    memory: MutExternalPointer[UInt8],
    length: c_size_t,
    alignment: UInt8,
    ret_addr: UInt,
) abi("C"):
    """C `free` callback.

    Parameters:
        A: The allocator type.

    Args:
        ctx: The boxed allocator.
        memory: The block.
        length: Its size.
        alignment: Log2 of the alignment.
        ret_addr: Caller address, unused.
    """
    ctx.unsafe_bitcast[A]()[].free(memory, Int(length), 1 << Int(alignment))


def _address[F: TrivialRegisterPassable](f: F) -> UInt:
    """Get a C function's address.

    Parameters:
        F: The `def(...) abi("C") thin` type.

    Args:
        f: The function.

    Returns:
        Its address.
    """
    var value = f
    return Pointer(to=value).unsafe_bitcast[UInt]()[]


def _drop_state[A: Allocator](state: MutExternalPointer[NoneType]):
    """Destroy and free a boxed allocator.

    Parameters:
        A: The allocator type.

    Args:
        state: The box.
    """
    var ptr = state.unsafe_bitcast[A]()
    ptr.unsafe_deinit_pointee()
    dealloc(Allocation(unsafe_owned_ptr=ptr, layout=Layout[A](length=1)))


@fieldwise_init
struct _Shared(Movable):
    """The heap block behind a `CustomAllocator`, shared by its copies.

    The C allocator record and vtable live here so their addresses never
    change, which the library relies on.
    """

    var record: GhosttyAllocatorRecord
    """What the library receives a pointer to."""
    var vtable: GhosttyAllocatorVtable
    """The callbacks for the boxed allocator's type."""
    var state: MutExternalPointer[NoneType]
    """The boxed allocator."""
    var drop_state: def(MutExternalPointer[NoneType]) thin -> None
    """Destroys the boxed allocator."""
    var references: Int
    """How many `CustomAllocator` values point here."""


struct CustomAllocator(ImplicitlyCopyable):
    """An `Allocator` the library can use, shared by every object created with it.

    Copies are cheap and share the same allocator. The allocator is destroyed
    when the last copy is, and each object created with one holds a copy, so
    it outlives everything it allocated. Not safe to share across threads.

    ```mojo
    from std.memory import ArcPointer
    from libghostty_mojo import Allocator, CustomAllocator, SystemAllocator, Terminal
    from libghostty_mojo.ghostty.types import MutExternalPointer

    struct Counting(Allocator):
        var bytes: ArcPointer[Int]
        var system: SystemAllocator

        def __init__(out self, bytes: ArcPointer[Int]):
            self.bytes = bytes
            self.system = SystemAllocator()

        def alloc(mut self, length: Int, alignment: Int) -> Optional[MutExternalPointer[UInt8]]:
            self.bytes[] += length
            return self.system.alloc(length, alignment)

        def free(mut self, memory: MutExternalPointer[UInt8], length: Int, alignment: Int):
            self.bytes[] -= length
            self.system.free(memory, length, alignment)

    def main() raises:
        var bytes = ArcPointer(0)
        var term = Terminal(cols=80, rows=24, allocator=CustomAllocator(Counting(bytes)))
        print(bytes[] > 0)  # True
    ```
    """

    var _shared: MutExternalPointer[_Shared]
    """The shared block."""

    def __init__[A: Allocator](out self, var allocator: A):
        """Box an allocator for the library to use.

        Parameters:
            A: The allocator type.

        Args:
            allocator: The allocator. It is moved onto the heap.
        """
        var state = alloc(Layout[A](length=1)).unsafe_leak()
        state.unsafe_write(allocator^)
        var shared = alloc(Layout[_Shared](length=1)).unsafe_leak()
        var on_alloc: GhosttyAllocatorAllocFn = _on_alloc[A]
        var on_resize: GhosttyAllocatorResizeFn = _on_resize[A]
        var on_remap: GhosttyAllocatorRemapFn = _on_remap[A]
        var on_free: GhosttyAllocatorFreeFn = _on_free[A]
        shared.unsafe_write(
            _Shared(
                GhosttyAllocatorRecord(UInt(Int(state)), 0),
                GhosttyAllocatorVtable(
                    _address(on_alloc), _address(on_resize), _address(on_remap), _address(on_free), 0, 0, 0, 0
                ),
                state.unsafe_bitcast[NoneType](),
                _drop_state[A],
                1,
            )
        )
        shared[].record.vtable = UInt(Int(Pointer(to=shared[].vtable)))
        self._shared = shared

    def __init__(out self, *, copy: Self):
        """Share another allocator.

        Args:
            copy: The allocator to share.
        """
        self._shared = copy._shared
        self._shared[].references += 1

    def __deinit__(deinit self):
        """Release this reference, destroying the allocator with the last one."""
        self._shared[].references -= 1
        if self._shared[].references > 0:
            return
        self._shared[].drop_state(self._shared[].state)
        self._shared.unsafe_deinit_pointee()
        dealloc(Allocation(unsafe_owned_ptr=self._shared, layout=Layout[_Shared](length=1)))

    def handle(self) -> GhosttyAllocator:
        """Get the pointer to pass to raw calls that take a `const GhosttyAllocator*`.

        Returns:
            The pointer, valid while any copy of this allocator lives. If this
            is the allocator's last use, Mojo destroys it before the raw call
            runs: end with `_ = allocator^` after the call.
        """
        return (
            Pointer(to=self._shared[].record)
            .unsafe_bitcast[NoneType]()
            .as_imm()
            .unsafe_origin_cast[ImmUntrackedOrigin]()
        )

    def references(self) -> Int:
        """Count the copies sharing this allocator, including those held by library objects.

        Returns:
            The count.
        """
        return self._shared[].references


def _handle(allocator: Optional[CustomAllocator]) -> Optional[GhosttyAllocator]:
    """Get the C pointer for an optional allocator.

    Args:
        allocator: The allocator, or None for the default.

    Returns:
        Its handle, or None.
    """
    if allocator:
        return allocator.value().handle()
    return None
