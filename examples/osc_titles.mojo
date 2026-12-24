"""Parse OSC sequences out of a stream of terminal output."""

from libghostty_mojo import OSC_TERMINATOR_BEL, OscParser
from libghostty_mojo.ghostty.types import (
    GHOSTTY_OSC_COMMAND_CHANGE_WINDOW_ICON,
    GHOSTTY_OSC_COMMAND_CHANGE_WINDOW_TITLE,
)


def main() raises:
    # The payloads of `ESC ] ... BEL` sequences, without introducer or terminator.
    var sequences = ["0;~/src/libghostty-mojo", "1;ghostty", "2;build running", "0;"]

    var parser = OscParser()
    for sequence in sequences:
        parser.reset()
        parser.feed(sequence)

        var command = parser.finish(OSC_TERMINATOR_BEL)
        if not command:
            print(repr(sequence), "-> not a valid OSC sequence")
            continue

        var kind = command.value().type()
        if kind == GHOSTTY_OSC_COMMAND_CHANGE_WINDOW_TITLE:
            print(repr(sequence), "-> set title to", repr(command.value().window_title().value()))
        elif kind == GHOSTTY_OSC_COMMAND_CHANGE_WINDOW_ICON:
            print(repr(sequence), "-> set icon")
        else:
            print(repr(sequence), "-> command type", kind)
