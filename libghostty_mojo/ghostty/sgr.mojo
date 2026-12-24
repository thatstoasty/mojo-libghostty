"""SGR parser functions from `libghostty-vt`."""

from std.ffi import c_char, c_size_t
from libghostty_mojo.ghostty.api import ghostty
from libghostty_mojo.ghostty.types import (
    GhosttyAllocator,
    GhosttyResult,
    GhosttySgrAttribute,
    GhosttySgrParser,
    ImmutExternalPointer,
    MutExternalPointer,
    _check,
)


def ghostty_sgr_new(allocator: Optional[GhosttyAllocator] = None) raises -> GhosttySgrParser:
    """Create a new SGR parser using the given or default allocator.

    Args:
        allocator: The allocator, or None for the library's default.

    Returns:
        The new parser. The caller owns it and must free it with `ghostty_sgr_free`.

    Raises:
        Error: If the parser could not be created.
    """
    var handle: Optional[GhosttySgrParser] = None
    var code = ghostty()._fn_ghostty_sgr_new(allocator, Pointer(to=handle))
    _check(code, "ghostty_sgr_new")
    if not handle:
        raise Error("ghostty_sgr_new succeeded but returned NULL")
    return handle.value()


def ghostty_sgr_free(parser: MutPointer[NoneType, _]):
    """Free an SGR parser.

    Args:
        parser: The parser to free.
    """
    ghostty()._fn_ghostty_sgr_free(parser)


def ghostty_sgr_reset(parser: MutPointer[NoneType, _]):
    """Reset an SGR parser to its initial state.

    Args:
        parser: The parser to reset.
    """
    ghostty()._fn_ghostty_sgr_reset(parser)


def ghostty_sgr_set_params(
    parser: MutPointer[NoneType, _],
    params: ImmPointer[UInt16, _],
    separators: ImmPointer[c_char, _],
    length: c_size_t,
) -> GhosttyResult:
    """Load a parameter sequence into an SGR parser.

    Args:
        parser: The parser to load into.
        params: The SGR parameters.
        separators: One byte per parameter: 0 for `;`, 1 for `:`.
        length: The number of parameters.

    Returns:
        The result code.
    """
    return ghostty()._fn_ghostty_sgr_set_params(parser, params, separators, length)


def ghostty_sgr_next(parser: MutPointer[NoneType, _], attr: MutPointer[GhosttySgrAttribute, _]) -> Bool:
    """Advance an SGR parser to the next attribute.

    Args:
        parser: The parser to advance.
        attr: Where to write the next attribute.

    Returns:
        True if an attribute was written, False when the sequence is exhausted.
    """
    return ghostty()._fn_ghostty_sgr_next(parser, attr) != 0
