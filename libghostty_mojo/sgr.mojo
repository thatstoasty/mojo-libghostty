"""SGR (Select Graphic Rendition) attribute parsing."""

from std.ffi import c_char, c_size_t

from libghostty_mojo.allocator import CustomAllocator, _handle
from libghostty_mojo._ptr import _Out
from libghostty_mojo.c.api import ghostty_ffi
from libghostty_mojo.c.bindings import _check
from libghostty_mojo.c.types import (
    GhosttySgrAttribute,
    GhosttySgrParser,
)

comptime SGR_SEPARATOR_SEMICOLON: UInt8 = 0
"""The parameter was separated from the previous one by `;`."""
comptime SGR_SEPARATOR_COLON: UInt8 = 1
"""The parameter was separated from the previous one by `:`."""


struct SgrParser(Movable):
    """A parser for SGR parameter sequences.

    Load a parameter sequence with `set_params`, then pull attributes out of it
    with `next_attribute` until it returns `None`.

    ```mojo
    from libghostty_mojo import SgrParser
    from libghostty_mojo.c.types import GHOSTTY_SGR_ATTR_BOLD

    def main() raises:
        var parser = SgrParser()
        parser.set_params([1, 31])
        while True:
            var attr = parser.next_attribute()
            if not attr:
                break
            print(attr.value().tag)
    ```
    """

    var _ptr: GhosttySgrParser
    """The underlying parser handle."""
    var _allocator: Optional[CustomAllocator]
    """The allocator this object and what it creates use, or None for the library's default. Holding it keeps it alive."""
    var _params: List[UInt16]
    """Owned copy of the loaded parameters. `libghostty-vt` borrows these."""
    var _separators: List[UInt8]
    """Owned copy of the loaded separators. `libghostty-vt` borrows these."""

    def __init__(out self, *, var allocator: Optional[CustomAllocator] = None) raises:
        """Create a new SGR parser.

        Args:
            allocator: The allocator for this object and what it creates, or None for the library's default.

        Raises:
            Error: If the parser could not be created.
        """
        self._ptr = ghostty_ffi()[].sgr_new(_handle(allocator))
        self._allocator = allocator^
        self._params = []
        self._separators = []

    def __deinit__(deinit self):
        """Free the parser."""
        ghostty_ffi()[].sgr_free(self._ptr)
        # Last: freeing above may call into the allocator, and Mojo would
        # otherwise destroy this unused field before the body runs.
        _ = self._allocator^
    def reset(mut self):
        """Reset the parser to its initial state."""
        ghostty_ffi()[].sgr_reset(self._ptr)

    def set_params(mut self, var params: List[UInt16]) raises:
        """Load a parameter sequence in which every parameter is `;`-separated.

        Args:
            params: The SGR parameters, for example `[1, 31]` for bold red.

        Raises:
            Error: If the parameters could not be loaded.
        """
        var separators = List[UInt8](length=len(params), fill=SGR_SEPARATOR_SEMICOLON)
        self.set_params(params^, separators^)

    def set_params(mut self, var params: List[UInt16], var separators: List[UInt8]) raises:
        """Load a parameter sequence with explicit separators.

        `libghostty-vt` borrows both buffers rather than copying them, so the
        parser keeps its own copy alive for as long as it is loaded.

        Args:
            params: The SGR parameters.
            separators: One entry per parameter, `SGR_SEPARATOR_SEMICOLON` or
                `SGR_SEPARATOR_COLON`, describing how it was separated from the
                previous parameter.

        Raises:
            Error: If the lengths differ or the parameters could not be loaded.
        """
        if len(params) != len(separators):
            raise Error(t"params and separators must be the same length, got {len(params)} and {len(separators)}")

        self._params = params^
        self._separators = separators^
        var code = ghostty_ffi()[].sgr_set_params(
            self._ptr,
            self._params.unsafe_ptr().as_imm().unsafe_origin_cast[ImmUntrackedOrigin](),
            self._separators.unsafe_ptr().unsafe_bitcast[c_char]().as_imm().unsafe_origin_cast[ImmUntrackedOrigin](),
            c_size_t(len(self._params)),
        )
        _check(code, "ghostty_sgr_set_params")

    def next_attribute(mut self) -> Optional[GhosttySgrAttribute]:
        """Advance to the next attribute in the loaded sequence.

        Returns:
            The next attribute, or `None` once the sequence is exhausted.
            For `GHOSTTY_SGR_ATTR_UNKNOWN` the value union holds pointers into
            the parser, so it is only valid until the next call.
        """
        var attr = _Out(GhosttySgrAttribute())
        var has_next = ghostty_ffi()[].sgr_next(self._ptr, attr.ptr())
        if not has_next:
            return None
        return attr.value()

    def parse(mut self, var params: List[UInt16]) raises -> List[GhosttySgrAttribute]:
        """Load a `;`-separated parameter sequence and collect every attribute.

        Args:
            params: The SGR parameters.

        Returns:
            Every attribute in the sequence.

        Raises:
            Error: If the parameters could not be loaded.
        """
        self.set_params(params^)
        var result = List[GhosttySgrAttribute]()
        while True:
            var attr = self.next_attribute()
            if not attr:
                break
            result.append(attr.value().copy())
        return result^
