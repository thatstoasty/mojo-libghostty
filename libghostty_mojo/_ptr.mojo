"""Helpers for pointing C at Mojo values.

Two `libghostty-vt` FFI pitfalls on this Mojo nightly shape how these are used:

- Out values: Mojo may reuse the old value of a stack local it handed to C
  through an untracked pointer instead of reading what C wrote. Give C an
  `_Out` heap slot instead and read the result with `value()`.
- In values: C reads through an untracked pointer that Mojo cannot see, so
  keep the local alive past the call with `_ = value`, or its store may be
  dropped.
"""

from libghostty_mojo.c.types import ImmutExternalPointer, MutExternalPointer


def _imm[T: AnyType](ref value: T) -> ImmutExternalPointer[T]:
    """Point C at a value for it to read.

    Parameters:
        T: The value's type.

    Args:
        value: The value.

    Returns:
        A typed read-only pointer to `value`.
    """
    return Pointer(to=value).as_imm().unsafe_origin_cast[ImmUntrackedOrigin]()


def _imm_any[T: AnyType](ref value: T) -> Optional[ImmutExternalPointer[NoneType]]:
    """Point C at a value for it to read, as an untyped `const void*`.

    Parameters:
        T: The value's type.

    Args:
        value: The value.

    Returns:
        An untyped read-only pointer to `value`.
    """
    return Pointer(to=value).unsafe_bitcast[NoneType]().as_imm().unsafe_origin_cast[ImmUntrackedOrigin]()


struct _Out[T: Copyable & Deinitable](Movable):
    """A heap slot for C to write a result into, or to read and update.

    Mojo may reuse the old value of a stack local it handed to C through an
    untracked pointer instead of reading what C wrote. Reading the result
    back from heap memory that C received a pointer to avoids that.

    Keep the slot alive until C is done with it: Mojo frees a value after
    its last use, which for a slot C only reads is the `ptr()` call itself.
    Read it back with `value()` after the call, or end with `_ = slot^`.

    Parameters:
        T: The C type of the value.
    """

    var _storage: List[Self.T]
    """One element holding the result."""

    def __init__(out self, initial: Self.T):
        """Create the slot.

        Args:
            initial: The starting value. For in/out parameters, this is the input.
        """
        self._storage = List[Self.T](capacity=1)
        self._storage.append(initial.copy())

    def ptr(mut self) -> MutExternalPointer[Self.T]:
        """Get a typed pointer to the slot for C to write through.

        Returns:
            The pointer, valid while the slot lives.
        """
        return self._storage.unsafe_ptr().unsafe_origin_cast[MutUntrackedOrigin]()

    def any(mut self) -> MutExternalPointer[NoneType]:
        """Get an untyped `void*` pointer to the slot for C to write through.

        Returns:
            The pointer, valid while the slot lives.
        """
        return self.ptr().unsafe_bitcast[NoneType]()

    def value(self) -> Self.T:
        """Read the slot.

        Returns:
            The value C wrote, or the initial value.
        """
        return self._storage[0].copy()
