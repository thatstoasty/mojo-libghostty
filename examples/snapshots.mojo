"""Save a terminal to a file and restore it, showing the screen first and loading older scrollback after."""

from std.os import remove
from std.tempfile import gettempdir

from libghostty_mojo import SnapshotDecoder, SnapshotReader, SnapshotWriter, Terminal, encode_snapshot_to


struct FileWriter(SnapshotWriter):
    """Streams snapshot bytes into a file."""

    var file: FileHandle

    def __init__(out self, path: String) raises:
        self.file = open(path, "w")

    def write_bytes(mut self, data: Span[UInt8, _]) -> Bool:
        self.file.write_bytes(data)
        return True


struct FileReader(SnapshotReader):
    """Reads snapshot bytes from a file as the decoder asks for them."""

    var file: FileHandle

    def __init__(out self, path: String) raises:
        self.file = open(path, "r")

    def read_into(mut self, buffer: Span[mut=True, UInt8, MutUntrackedOrigin]) -> Optional[Int]:
        try:
            var chunk = self.file.read_bytes(len(buffer))
            for i in range(len(chunk)):
                buffer[i] = chunk[i]
            return len(chunk)
        except:
            return None


def main() raises:
    var path = gettempdir().value() + "/libghostty-mojo-example.snapshot"

    # A session with a lot of scrollback (the default limit keeps the newest
    # ~1500 lines here), stopped in the middle of an escape
    # sequence: continuation tracking lets the snapshot carry that state.
    var term = Terminal(cols=40, rows=6)
    term.set_continuation_max_bytes(1024)
    for i in range(5000):
        term.write(String(t"build step {i}: ok\r\n"))
    term.write("\x1b[32mdone\x1b[0m\r\n$ \x1b[1")

    var writer = FileWriter(path)
    encode_snapshot_to(term, writer)
    _ = writer^  # Closes the file.

    var decoder = SnapshotDecoder.from_reader(FileReader(path))
    var restored = decoder.ready()
    print(t"Ready to draw with {restored.total_rows()} of {decoder.history_rows().value() + restored.rows()} rows")

    var pages = 0
    while True:
        var progress = decoder.next(restored)
        if not progress:
            break
        pages += 1
        print(t"  page {pages}: +{progress.value().rows} rows, {progress.value().remaining} pages to go")
    print(t"Restored all {restored.total_rows()} rows")

    # The program's output continues exactly where it stopped: "m" finishes
    # the bold sequence that was cut off.
    restored.write("mready")
    var text = restored.plain_text()
    print(repr(text[byte = text.find("done") :]))
    remove(path)
