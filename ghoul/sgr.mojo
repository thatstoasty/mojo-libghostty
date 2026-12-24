"""SGR (Select Graphic Rendition) attribute parsing."""

from std.ffi import c_char, c_size_t

from ghoul.allocator import CustomAllocator, _handle
from ghoul.ghostty.sgr import (
    ghostty_sgr_free,
    ghostty_sgr_new,
    ghostty_sgr_next,
    ghostty_sgr_reset,
    ghostty_sgr_set_params,
)
from ghoul.ghostty.types import _check
from ghoul.ghostty.types import (
    GhosttySgrAttribute,
    GhosttySgrParser,
)

comptime SGR_SEPARATOR_SEMICOLON: UInt8 = 0x3B
"""A `;` follows the parameter, or it is the last one."""
comptime SGR_SEPARATOR_COLON: UInt8 = 0x3A
"""A `:` follows the parameter, joining it to the next one."""


struct SgrParser(Movable):
    """A parser for SGR parameter sequences.

    Load a parameter sequence with `set_params`, then pull attributes out of it
    with `next_attribute` until it returns `None`.

    ```mojo
    from ghoul import SgrParser
    from ghoul.ghostty.types import GHOSTTY_SGR_ATTR_BOLD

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

    def __init__(out self, *, var allocator: Optional[CustomAllocator] = None) raises:
        """Create a new SGR parser.

        Args:
            allocator: The allocator for this object and what it creates, or None for the library's default.

        Raises:
            Error: If the parser could not be created.
        """
        self._ptr = ghostty_sgr_new(_handle(allocator))
        self._allocator = allocator^

    def __deinit__(deinit self):
        """Free the parser."""
        ghostty_sgr_free(self.unsafe_ptr())

    def unsafe_ptr[self_origin: Origin, //](ref[self_origin] self) -> Pointer[NoneType, self_origin]:
        """Get the handle to pass to raw calls.

        The pointer carries the origin of this object, so it and everything it
        holds stay alive until the call returns.

        Parameters:
            self_origin: The origin of this object.

        Returns:
            The handle.
        """
        return self._ptr.unsafe_mut_cast[self_origin.mut]().unsafe_origin_cast[self_origin]()

    def reset(mut self):
        """Reset the parser to its initial state."""
        ghostty_sgr_reset(self.unsafe_ptr())

    def set_params(mut self, params: List[UInt16]) raises:
        """Load a parameter sequence in which every parameter is `;`-separated.

        Args:
            params: The SGR parameters, for example `[1, 31]` for bold red.

        Raises:
            Error: If the parameters could not be loaded.
        """
        var separators = List[UInt8](length=len(params), fill=SGR_SEPARATOR_SEMICOLON)
        self.set_params(params, separators)

    def set_params(mut self, params: List[UInt16], separators: List[UInt8]) raises:
        """Load a parameter sequence with explicit separators.

        The library copies both lists. For `4:3`, a curly underline, pass
        `[4, 3]` with `[SGR_SEPARATOR_COLON, SGR_SEPARATOR_SEMICOLON]`.

        Args:
            params: The SGR parameters.
            separators: One entry per parameter, `SGR_SEPARATOR_SEMICOLON` or
                `SGR_SEPARATOR_COLON`, for what follows that parameter. The last
                parameter takes `SGR_SEPARATOR_SEMICOLON`. The library treats any
                other value as a semicolon.

        Raises:
            Error: If the lengths differ or the parameters could not be loaded.
        """
        if len(params) != len(separators):
            raise Error(t"params and separators must be the same length, got {len(params)} and {len(separators)}")

        var code = ghostty_sgr_set_params(
            self.unsafe_ptr(),
            params.unsafe_ptr(),
            separators.unsafe_ptr().unsafe_bitcast[c_char](),
            c_size_t(len(params)),
        )
        _check(code, "ghostty_sgr_set_params")

    def next_attribute(mut self) -> Optional[GhosttySgrAttribute]:
        """Advance to the next attribute in the loaded sequence.

        Returns:
            The next attribute, or `None` once the sequence is exhausted.
            For `GHOSTTY_SGR_ATTR_UNKNOWN` the value union holds pointers into
            the parser, so it is only valid until the next call.
        """
        var attr = GhosttySgrAttribute()
        var has_next = ghostty_sgr_next(self.unsafe_ptr(), Pointer(to=attr))
        if not has_next:
            return None
        return attr^

    def parse(mut self, params: List[UInt16]) raises -> List[GhosttySgrAttribute]:
        """Load a `;`-separated parameter sequence and collect every attribute.

        Args:
            params: The SGR parameters.

        Returns:
            Every attribute in the sequence.

        Raises:
            Error: If the parameters could not be loaded.
        """
        self.set_params(params)
        var result = List[GhosttySgrAttribute]()
        while True:
            var attr = self.next_attribute()
            if not attr:
                break
            result.append(attr.value().copy())
        return result^
