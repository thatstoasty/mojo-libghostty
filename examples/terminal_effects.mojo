"""Answer a program's queries, mirror its title and clipboard, and paste into it."""

from libghostty_mojo import (
    ClipboardRead,
    ClipboardReadReply,
    ClipboardWrite,
    ClipboardWriteReply,
    Terminal,
    TerminalEffects,
)
from libghostty_mojo.ghostty.effects import GHOSTTY_COLOR_SCHEME_DARK, GhosttyColorScheme, GhosttySizeReportSize


struct App(TerminalEffects):
    """A pretend terminal app: a window title, a clipboard and a pty."""

    comptime READS_CLIPBOARD = True
    """Let programs read the clipboard (OSC 52 `?`)."""

    var to_pty: List[UInt8]
    """Bytes waiting to be written to the program's pty."""
    var title: String
    """The window title."""
    var clipboard: String
    """The system clipboard."""
    var bells: Int
    """How many times the bell rang."""

    def __init__(out self):
        """Creates an app with an empty clipboard."""
        self.to_pty = []
        self.title = ""
        self.clipboard = ""
        self.bells = 0

    def write_pty(mut self, data: Span[UInt8, _]):
        """Queues bytes for the program.

        Args:
            data: The bytes the terminal sends back.
        """
        self.to_pty.extend(data)

    def bell(mut self):
        """Counts a bell."""
        self.bells += 1

    def title_changed(mut self, title: String):
        """Updates the window title.

        Args:
            title: The new title.
        """
        self.title = title

    def xtversion(mut self) -> String:
        """Names this app for XTVERSION queries.

        Returns:
            The name and version.
        """
        return "demo-term 0.1"

    def size(mut self) -> Optional[GhosttySizeReportSize]:
        """Reports the window size.

        Returns:
            Rows, columns and the cell size in pixels.
        """
        return GhosttySizeReportSize(24, 80, 10, 20)

    def color_scheme(mut self) -> Optional[GhosttyColorScheme]:
        """Reports a dark theme.

        Returns:
            The color scheme.
        """
        return GhosttyColorScheme(GHOSTTY_COLOR_SCHEME_DARK)

    def clipboard_write(mut self, request: ClipboardWrite) -> ClipboardWriteReply:
        """Copies program text to the clipboard.

        Args:
            request: What the program wants to copy.

        Returns:
            Whether the copy happened.
        """
        var text = request.text()
        if not text:
            return ClipboardWriteReply.denied()
        self.clipboard = text.value()
        return ClipboardWriteReply.done()

    def clipboard_read(mut self, request: ClipboardRead) -> ClipboardReadReply:
        """Gives the clipboard to the program. A real app should ask the user first.

        Args:
            request: What the program wants to read.

        Returns:
            The clipboard text.
        """
        return ClipboardReadReply.text(self.clipboard)

    def take_reply(mut self) -> String:
        """Takes the queued pty bytes as text.

        Returns:
            The bytes, as printable text.
        """
        var text = String(from_utf8_lossy=self.to_pty)
        self.to_pty.clear()
        return repr(text)


def main() raises:
    var term = Terminal(cols=80, rows=24)
    var app = App()

    # Program output that queries the terminal: cursor position, version,
    # text area size in characters, and the color scheme.
    term.write("$ \x1b[6n\x1b[>q\x1b[18t\x1b[?996n", app)
    print("replies:", app.take_reply())

    # Notifications: a title and a bell.
    term.write("\x1b]2;build: running\x07\x07", app)
    print("title:", app.title, "| bells:", app.bells)

    # OSC 52: the program copies "hello", then reads the clipboard back.
    term.write("\x1b]52;c;aGVsbG8=\x07", app)
    print("clipboard:", app.clipboard)
    term.write("\x1b]52;c;?\x07", app)
    print("clipboard reply:", app.take_reply())

    # Without bracketed paste mode, text that could run a command needs the
    # user's confirmation; newlines are sent as Enter (CR).
    _ = term.paste("echo hi", app)
    print("paste:", app.take_reply())
    try:
        _ = term.paste("rm -rf build\n", app)
    except e:
        print("refused:", e)
    _ = term.paste("rm -rf build\n", app, allow_unsafe=True)
    print("confirmed paste:", app.take_reply())

    # Once the program turns on bracketed paste, the shell can tell pasted
    # text from typing, so the same text goes through as is.
    term.write("\x1b[?2004h", app)
    _ = term.paste("rm -rf build\n", app)
    print("bracketed paste:", app.take_reply())
