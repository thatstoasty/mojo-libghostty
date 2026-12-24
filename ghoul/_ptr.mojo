"""Helpers for pointing C at Mojo values.

The pointers carry the origin of the value they point to. That keeps the value
alive until the call returns and tells Mojo that C may read or write it. With an
untracked origin Mojo sees neither, and may destroy the value before the call or
reuse its old contents after it.
"""

from ghoul.ghostty.types import MutExternalPointer


def _void[T: AnyType, origin: Origin, //](ref[origin] value: T) -> Pointer[NoneType, origin]:
    """Point C at a value, as the `void*` that get and set calls take.

    The pointer keeps the origin of the value, so Mojo knows C reads or writes it.

    Parameters:
        T: The value's type.
        origin: The origin of the value.

    Args:
        value: The value.

    Returns:
        An untyped pointer to `value`.
    """
    return Pointer(to=value).unsafe_bitcast[NoneType]()


def _slot[T: AnyType](mut value: T) -> MutExternalPointer[NoneType]:
    """Point C at one output of a batch read.

    Mojo cannot build a list of pointers to several mutable locals, so this
    drops the origin. `_slots` puts it back at the call.

    Parameters:
        T: The value's type.

    Args:
        value: The output. Name it in the `outputs` of `_slots` too.

    Returns:
        An untyped pointer to `value`.
    """
    return _void(value).unsafe_origin_cast[MutUntrackedOrigin]()


def _slots[
    outputs: MutOrigin
](mut values: List[MutExternalPointer[NoneType]]) -> Pointer[Pointer[NoneType, outputs], origin_of(values)]:
    """Point C at the output pointers of a batch read.

    Parameters:
        outputs: The combined origin of every output, `origin_of(a, b, ...)`,
            so Mojo knows the call writes them.

    Args:
        values: The pointers, from `_slot`.

    Returns:
        A pointer to the first one.
    """
    return values.unsafe_ptr().unsafe_bitcast[Pointer[NoneType, outputs]]().unsafe_origin_cast[origin_of(values)]()


def _slots[
    count: Int, //, outputs: MutOrigin
](mut values: Array[MutExternalPointer[NoneType], count]) -> Pointer[Pointer[NoneType, outputs], origin_of(values)]:
    """Point C at the output pointers of a batch read, without a heap allocation.

    Parameters:
        count: The number of outputs.
        outputs: The combined origin of every output, `origin_of(a, b, ...)`,
            so Mojo knows the call writes them.

    Args:
        values: The pointers, from `_slot`.

    Returns:
        A pointer to the first one.
    """
    return values.unsafe_ptr().unsafe_bitcast[Pointer[NoneType, outputs]]().unsafe_origin_cast[origin_of(values)]()
