"""Global `libghostty-vt` FFI handle."""

from std import os
from std.ffi import _get_global
from std.memory import Allocation, Layout, alloc, dealloc
from std.sys import stderr

from libghostty_mojo.ghostty.handle import ghostty_vt_handle
from libghostty_mojo.ghostty.types import MutExternalPointer


def _init_global() -> Optional[MutExternalPointer[NoneType]]:
    """Load `libghostty-vt` once for the lifetime of the process.

    Returns:
        An opaque pointer to the loaded library handle.
    """
    var ptr = alloc(Layout[ghostty_vt_handle](length=1)).unsafe_leak()
    try:
        ptr.unsafe_write(ghostty_vt_handle())
    except e:
        # Aborting keeps `ghostty` non-raising; a missing shared library is
        # not something a caller can recover from anyway.
        print("Failed to load libghostty-vt:", e, file=stderr)
        os.abort()

    return ptr.unsafe_bitcast[NoneType]()


def _destroy_global(lib: Optional[MutExternalPointer[NoneType]]):
    """Release the loaded library handle.

    Args:
        lib: The handle returned by `_init_global`.
    """
    if not lib:
        return
    var ptr = lib.value().unsafe_bitcast[ghostty_vt_handle]()
    ptr.unsafe_deinit_pointee()
    dealloc(Allocation(unsafe_owned_ptr=ptr, layout=Layout[ghostty_vt_handle](length=1)))


@always_inline
def ghostty() -> ref[MutUntrackedOrigin] ghostty_vt_handle:
    """Initialize or get the global `libghostty-vt` handle.

    The handle is freed automatically on program exit.

    Returns:
        A reference to the global handle.
    """
    return _get_global["ghostty_vt", _init_global, _destroy_global]().value().unsafe_bitcast[ghostty_vt_handle]()[]
