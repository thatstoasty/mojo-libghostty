"""OSC parser functions from `libghostty-vt`."""

from libghostty_mojo.ghostty.api import ghostty
from libghostty_mojo.ghostty.types import (
    GhosttyAllocator,
    GhosttyOscCommand,
    GhosttyOscCommandData,
    GhosttyOscCommandType,
    GhosttyOscOption,
    GhosttyOscParser,
    GhosttyResult,
    ImmutExternalPointer,
    MutExternalPointer,
    _check,
)


def ghostty_osc_new(allocator: Optional[GhosttyAllocator] = None) raises -> GhosttyOscParser:
    """Create a new OSC parser using the given or default allocator.

    Args:
        allocator: The allocator, or None for the library's default.

    Returns:
        The new parser. The caller owns it and must free it with `ghostty_osc_free`.

    Raises:
        Error: If the parser could not be created.
    """
    var handle: Optional[GhosttyOscParser] = None
    var code = ghostty()._fn_ghostty_osc_new(allocator, Pointer(to=handle))
    _check(code, "ghostty_osc_new")
    if not handle:
        raise Error("ghostty_osc_new succeeded but returned NULL")
    return handle.value()


def ghostty_osc_free(parser: MutPointer[NoneType, _]):
    """Free an OSC parser.

    Args:
        parser: The parser to free.
    """
    ghostty()._fn_ghostty_osc_free(parser)


def ghostty_osc_reset(parser: MutPointer[NoneType, _]):
    """Reset an OSC parser to its initial state.

    Args:
        parser: The parser to reset.
    """
    ghostty()._fn_ghostty_osc_reset(parser)


def ghostty_osc_next(parser: MutPointer[NoneType, _], byte: UInt8):
    """Feed a single byte to an OSC parser.

    Args:
        parser: The parser to feed.
        byte: The byte to feed.
    """
    ghostty()._fn_ghostty_osc_next(parser, byte)


def ghostty_osc_end(parser: MutPointer[NoneType, _], terminator: UInt8) -> Optional[GhosttyOscCommand]:
    """Finalize parsing and return the parsed command, if any.

    Args:
        parser: The parser to finalize.
        terminator: The terminating byte (`0x07` for BEL, `0x5C` for ST, or `0` for none).

    Returns:
        The parsed command, owned by the parser, or `None` if no valid command was parsed.
    """
    return ghostty()._fn_ghostty_osc_end(parser, terminator)


def ghostty_osc_command_type(command: ImmPointer[NoneType, _]) -> GhosttyOscCommandType:
    """Get the type of a parsed OSC command.

    Args:
        command: The command to inspect.

    Returns:
        One of the `GHOSTTY_OSC_COMMAND_*` constants.
    """
    return ghostty()._fn_ghostty_osc_command_type(command)


def ghostty_osc_command_data(
    command: ImmPointer[NoneType, _],
    data: GhosttyOscCommandData,
    out_ptr: MutPointer[NoneType, _],
) -> GhosttyResult:
    """Extract data from a parsed OSC command.

    Args:
        command: The command to extract from.
        data: Which piece of data to extract.
        out_ptr: Where to write the extracted data. The pointee type depends on `data`.

    Returns:
        `GHOSTTY_SUCCESS` if the data was written, `GHOSTTY_NO_VALUE` if the
        command carries no data of this kind, or another error code.
    """
    return ghostty()._fn_ghostty_osc_command_data(command, data, out_ptr)


def ghostty_osc_set(
    parser: MutPointer[NoneType, _],
    option: GhosttyOscOption,
    value: Optional[ImmPointer[NoneType, _]],
) -> GhosttyResult:
    """Set an option on an OSC parser. Options survive `ghostty_osc_reset`.

    Args:
        parser: The parser.
        option: One of the `GHOSTTY_OSC_OPT_*` constants.
        value: The option's input value, or None to restore its default.

    Returns:
        The result code. `GHOSTTY_UNSUPPORTED` for an option this library does not know.
    """
    return ghostty()._fn_ghostty_osc_set(parser, option, value)
