"""Sit between a program and a terminal: pull out each OSC, APC and DCS string as it is parsed, and only insert your own output between sequences."""

from libghostty_mojo import Terminal
from libghostty_mojo.ghostty.terminal import (
    GHOSTTY_TERMINAL_BOUNDARY_APC_END,
    GHOSTTY_TERMINAL_BOUNDARY_APC_START,
    GHOSTTY_TERMINAL_BOUNDARY_DCS_END,
    GHOSTTY_TERMINAL_BOUNDARY_DCS_START,
    GHOSTTY_TERMINAL_BOUNDARY_GROUND,
    GHOSTTY_TERMINAL_BOUNDARY_OSC_END,
    GHOSTTY_TERMINAL_BOUNDARY_OSC_START,
    GHOSTTY_TERMINAL_STRING_END_BEL,
    GHOSTTY_TERMINAL_STRING_END_ST_ESC,
    GHOSTTY_TERMINAL_STRING_KIND_APC,
    GHOSTTY_TERMINAL_STRING_KIND_DCS,
)

comptime STARTS = (
    GHOSTTY_TERMINAL_BOUNDARY_APC_START | GHOSTTY_TERMINAL_BOUNDARY_DCS_START | GHOSTTY_TERMINAL_BOUNDARY_OSC_START
)
comptime ENDS = GHOSTTY_TERMINAL_BOUNDARY_APC_END | GHOSTTY_TERMINAL_BOUNDARY_DCS_END | GHOSTTY_TERMINAL_BOUNDARY_OSC_END


def kind_name(kind: Int32) -> String:
    if kind == GHOSTTY_TERMINAL_STRING_KIND_APC:
        return "APC"
    if kind == GHOSTTY_TERMINAL_STRING_KIND_DCS:
        return "DCS"
    return "OSC"


struct Proxy:
    """Feeds program output to a terminal and records each control string's content."""

    var term: Terminal
    var in_string: Bool
    var content: List[UInt8]

    def __init__(out self) raises:
        self.term = Terminal(cols=40, rows=5)
        self.in_string = False
        self.content = []

    def feed(mut self, data: Span[UInt8, _]) raises:
        """Process one chunk of output; strings may span chunks."""
        var at = 0
        while at < len(data):
            var stop = self.term.write_until(data[at:], ENDS if self.in_string else STARTS)
            if self.in_string:
                self.content.extend(data[at : at + stop.consumed])
            at += stop.consumed
            if not stop.stopped():
                return
            if self.in_string:
                # The stopping byte (BEL, or the ESC of ESC \) is not content.
                _ = self.content.pop()
                var ending = "ST" if stop.end == GHOSTTY_TERMINAL_STRING_END_ST_ESC else (
                    "BEL" if stop.end == GHOSTTY_TERMINAL_STRING_END_BEL else "a control byte"
                )
                print(
                    t"  {kind_name(stop.kind)} string: {repr(String(unsafe_from_utf8=self.content))} (ended by"
                    t" {ending})"
                )
                self.content.clear()
            self.in_string = not self.in_string

    def insert(mut self, text: String) raises:
        """Insert our own output, but only between the program's sequences."""
        if not self.term.at_ground():
            print(t"  not at ground: holding {repr(text)} back")
            return
        self.term.write(text)


def main() raises:
    var proxy = Proxy()
    # A program's output arriving in chunks, cut in the middle of strings.
    var chunks: List[String] = [
        "$ make\r\n\x1b]0;build",
        "ing\x07compiling\x1b_Gi=1,a=q;",
        "AAAA\x1b\\done\x1bP+q",
        "544e\x1b\\\r\n",
    ]
    for chunk in chunks:
        print(t"chunk {repr(chunk)}")
        proxy.feed(chunk.as_bytes())
        proxy.insert("[proxy]")
    print(t"title: {proxy.term.title()}")
    print(t"screen: {repr(proxy.term.plain_text())}")
