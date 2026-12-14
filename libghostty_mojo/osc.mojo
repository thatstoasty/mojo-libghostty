"""OSC (Operating System Command) sequence parsing."""

from libghostty_mojo.c.api import ghostty_ffi
from libghostty_mojo.c.bindings import _check
from libghostty_mojo.c.types import (
    GHOSTTY_NO_VALUE,
    GHOSTTY_OSC_COMMAND_CHANGE_WINDOW_TITLE,
    GHOSTTY_OSC_DATA_CHANGE_WINDOW_TITLE_STR,
    GhosttyOscCommand,
    GhosttyOscCommandType,
    GhosttyOscParser,
    GhosttyString,
)

comptime OSC_TERMINATOR_NONE: UInt8 = 0
"""No terminator was seen."""
comptime OSC_TERMINATOR_BEL: UInt8 = 0x07
"""The sequence was terminated by BEL."""
comptime OSC_TERMINATOR_ST: UInt8 = 0x5C
"""The sequence was terminated by ST (the backslash of `ESC \\`)."""


@fieldwise_init
struct OscCommand[origin: Origin](Copyable, Movable):
    """A parsed OSC command.

    The command is owned by the `OscParser` that produced it. It holds a
    `Pointer` back to that parser so the parser cannot be destroyed while the
    command is still live -- without this, Mojo's eager destruction would free
    the parser as soon as `finish` returned, invalidating the command.

    The command is still invalidated by the next *mutating* call on the parser,
    so copy out anything you need (for example with `window_title`) before
    feeding more bytes.

    Parameters:
        origin: The origin of the `OscParser` that produced this command.
    """

    var _parser: Pointer[OscParser, Self.origin]
    """Keeps the producing parser alive for as long as this command exists."""
    var _ptr: GhosttyOscCommand
    """The underlying command handle, borrowed from the parser."""

    def type(self) -> GhosttyOscCommandType:
        """Get the type of this command.

        Returns:
            One of the `GHOSTTY_OSC_COMMAND_*` constants.
        """
        return ghostty_ffi()[].osc_command_type(self._ptr)

    def window_title(self) raises -> Optional[String]:
        """Get the window title, if this is a change-window-title command.

        Returns:
            An owned copy of the title, or `None` if this command carries no title.

        Raises:
            Error: If the title data could not be extracted.
        """
        if self.type() != GHOSTTY_OSC_COMMAND_CHANGE_WINDOW_TITLE:
            return None

        # The library fills in a `GhosttyString` pointing at memory the parser
        # owns. The bytes are not null-terminated, and they are only valid until
        # the next call on the parser, so they are copied out immediately.
        var title = GhosttyString.empty()
        var code = ghostty_ffi()[].osc_command_data(
            self._ptr,
            GHOSTTY_OSC_DATA_CHANGE_WINDOW_TITLE_STR,
            Pointer(to=title).unsafe_bitcast[NoneType]().unsafe_origin_cast[MutUntrackedOrigin](),
        )
        if code == GHOSTTY_NO_VALUE:
            return None
        _check(code, "ghostty_osc_command_data")
        return title.to_string()


struct OscParser(Movable):
    """An incremental parser for OSC sequences.

    Feed the bytes *between* the `ESC ]` introducer and the terminator, then
    call `finish` to get the parsed command.

    ```mojo
    from libghostty_mojo import OscParser, OSC_TERMINATOR_BEL

    def main() raises:
        var parser = OscParser()
        parser.feed("0;hello")
        var command = parser.finish(OSC_TERMINATOR_BEL)
        if command:
            print(command.value().window_title().value())
    ```
    """

    var _ptr: GhosttyOscParser
    """The underlying parser handle."""

    def __init__(out self) raises:
        """Create a new OSC parser.

        Raises:
            Error: If the parser could not be created.
        """
        self._ptr = ghostty_ffi()[].osc_new()

    def __deinit__(deinit self):
        """Free the parser."""
        ghostty_ffi()[].osc_free(self._ptr)

    def reset(mut self):
        """Reset the parser to its initial state, discarding any partial sequence."""
        ghostty_ffi()[].osc_reset(self._ptr)

    def feed_byte(mut self, byte: UInt8):
        """Feed a single byte to the parser.

        Args:
            byte: The byte to feed.
        """
        ghostty_ffi()[].osc_next(self._ptr, byte)

    def feed(mut self, data: StringSpan):
        """Feed a run of bytes to the parser.

        Args:
            data: The bytes to feed.
        """
        for byte in data.as_bytes():
            ghostty_ffi()[].osc_next(self._ptr, byte)

    def finish[
        origin: Origin, //
    ](ref[origin] self, terminator: UInt8 = OSC_TERMINATOR_NONE) -> Optional[OscCommand[origin]]:
        """Finalize the sequence and return the parsed command.

        Parameters:
            origin: The origin of this parser, inferred at the call site.

        Args:
            terminator: The byte that terminated the sequence. One of the
                `OSC_TERMINATOR_*` constants.

        Returns:
            The parsed command, or `None` if the input was not a valid OSC
            sequence.

            `ghostty_osc_end` returns NULL for input it cannot parse (an empty
            sequence, an unknown command number, arbitrary text) or for a
            cancelled sequence. Every such case is folded into `None` here,
            so callers do not need to distinguish a NULL command from one
            tagged `GHOSTTY_OSC_COMMAND_INVALID`.
        """
        var command = ghostty_ffi()[].osc_end(self._ptr, terminator)
        if not command:
            return None
        return OscCommand[origin](Pointer(to=self), command.value())
