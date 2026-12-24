"""Save a terminal's complete state as a snapshot and restore it later.

A snapshot holds everything: both screens with their scrollback, the cursor,
modes, colors, Kitty graphics images, and the VT parser's state, so a
program's output can continue mid-sequence after a restore. The format is
versioned separately from the library.

```mojo
from libghostty_mojo import SnapshotDecoder, Terminal, encode_snapshot

var term = Terminal(cols=20, rows=5)
term.write("\\x1b[1mhello\\x1b[0m\\r\\nworld")
var saved = encode_snapshot(term)

var restored = SnapshotDecoder(saved^).decode()
print(restored.plain_text())  # hello\\nworld
```

`SnapshotDecoder.decode` restores everything in one call. For large
scrollback, `ready` returns a terminal you can show right away and `next`
restores older history and image pixels one piece at a time.

A terminal whose input stopped in the middle of an escape sequence or UTF-8
character can only be encoded if continuation tracking was on before that
input arrived: call `Terminal.set_continuation_max_bytes` first.
"""

from std.ffi import c_size_t
from std.memory import Allocation, Layout, alloc, dealloc

from libghostty_mojo.allocator import CustomAllocator, _handle
from libghostty_mojo._ptr import _void
from libghostty_mojo.ghostty.snapshot import (
    ghostty_snapshot_decoder_decode,
    ghostty_snapshot_decoder_free,
    ghostty_snapshot_decoder_get,
    ghostty_snapshot_decoder_new,
    ghostty_snapshot_decoder_new_buf,
    ghostty_snapshot_decoder_next,
    ghostty_snapshot_decoder_ready,
    ghostty_snapshot_decoder_set,
    ghostty_snapshot_encode,
)
from libghostty_mojo.ghostty.types import _NULL
from libghostty_mojo.ghostty.types import _check
from libghostty_mojo.ghostty.effects import GhosttyUserdata
from libghostty_mojo.ghostty.snapshot import (
    GHOSTTY_SNAPSHOT_DECODER_DATA_COMPRESS_HISTORY,
    GHOSTTY_SNAPSHOT_DECODER_DATA_HISTORY_ROWS_ALTERNATE,
    GHOSTTY_SNAPSHOT_DECODER_DATA_HISTORY_ROWS_PRIMARY,
    GHOSTTY_SNAPSHOT_DECODER_DATA_KITTY_IMAGE_STORAGE_LIMIT,
    GHOSTTY_SNAPSHOT_DECODER_DATA_KITTY_IMAGES_ALTERNATE,
    GHOSTTY_SNAPSHOT_DECODER_DATA_KITTY_IMAGES_PRIMARY,
    GHOSTTY_SNAPSHOT_DECODER_DATA_KITTY_PENDING_BYTES_ALTERNATE,
    GHOSTTY_SNAPSHOT_DECODER_DATA_KITTY_PENDING_BYTES_PRIMARY,
    GHOSTTY_SNAPSHOT_DECODER_DATA_MAX_CONTINUATION_BYTES,
    GHOSTTY_SNAPSHOT_DECODER_DATA_PROGRESS_IMAGE_BYTES,
    GHOSTTY_SNAPSHOT_DECODER_DATA_PROGRESS_IMAGE_FRAME,
    GHOSTTY_SNAPSHOT_DECODER_DATA_PROGRESS_IMAGE_ID,
    GHOSTTY_SNAPSHOT_DECODER_DATA_PROGRESS_KIND,
    GHOSTTY_SNAPSHOT_DECODER_DATA_PROGRESS_REMAINING,
    GHOSTTY_SNAPSHOT_DECODER_DATA_PROGRESS_ROWS,
    GHOSTTY_SNAPSHOT_DECODER_DATA_PROGRESS_SCREEN,
    GHOSTTY_SNAPSHOT_DECODER_DATA_RETAIN_CONTINUATION,
    GHOSTTY_SNAPSHOT_DECODER_DATA_SOURCE_OFFSET,
    GHOSTTY_SNAPSHOT_DECODER_OPT_COMPRESS_HISTORY,
    GHOSTTY_SNAPSHOT_DECODER_OPT_KITTY_IMAGE_STORAGE_LIMIT,
    GHOSTTY_SNAPSHOT_DECODER_OPT_MAX_CONTINUATION_BYTES,
    GHOSTTY_SNAPSHOT_DECODER_OPT_RETAIN_CONTINUATION,
    GHOSTTY_SNAPSHOT_DECODER_PROGRESS_KIND_IMAGE,
    GhosttyReader,
    GhosttySnapshotDecoder,
    GhosttySnapshotDecoderData,
    GhosttySnapshotDecoderOption,
    GhosttySnapshotDecoderProgressKind,
)
from libghostty_mojo.ghostty.terminal import (
    GHOSTTY_TERMINAL_SCREEN_PRIMARY,
    GhosttyTerminal,
    GhosttyTerminalScreen,
)
from libghostty_mojo.ghostty.types import GHOSTTY_NO_VALUE, GHOSTTY_SUCCESS, ImmutExternalPointer, MutExternalPointer
from libghostty_mojo.terminal import ByteWriter, Terminal, _ListWriter, _writer


# --- Encoding ---


comptime SnapshotWriter = ByteWriter
"""Receives snapshot bytes as `encode_snapshot_to` produces them. The same trait as `ByteWriter`."""


def encode_snapshot_to[W: SnapshotWriter](terminal: Terminal, mut writer: W) raises:
    """Encode a snapshot of a terminal, passing the bytes to `writer` as they are produced.

    Parameters:
        W: The writer type.

    Args:
        terminal: The terminal.
        writer: Receives the snapshot. Its `write_bytes` must not use `terminal`.

    Raises:
        Error: If the writer refused bytes (I/O error), or the terminal's parser
            is mid-sequence without continuation tracking (invalid value).
    """
    _check(ghostty_snapshot_encode(terminal.unsafe_ptr(), _writer(writer)), "ghostty_snapshot_encode")


def encode_snapshot(terminal: Terminal) raises -> List[UInt8]:
    """Encode a snapshot of a terminal in memory.

    Args:
        terminal: The terminal.

    Returns:
        The snapshot.

    Raises:
        Error: If the terminal's parser is mid-sequence without continuation tracking.
    """
    var writer = _ListWriter()
    encode_snapshot_to(terminal, writer)
    return writer^.into_bytes()


# --- Decoding ---


trait SnapshotReader(Deinitable, Movable):
    """Supplies snapshot bytes to a `SnapshotDecoder`, for example from a file."""

    def read_into(mut self, buffer: Span[mut=True, UInt8, MutUntrackedOrigin]) -> Optional[Int]:
        """Fill the start of `buffer` with the next snapshot bytes.

        Args:
            buffer: Where to put them.

        Returns:
            How many bytes were read, at most `len(buffer)`; 0 means the input
            has ended for good. None reports a read error.
        """
        ...


def _on_read[
    R: SnapshotReader
](
    userdata: GhosttyUserdata,
    buffer: Optional[MutExternalPointer[UInt8]],
    capacity: c_size_t,
    out_read: MutExternalPointer[c_size_t],
) abi("C") -> Bool:
    """C reader callback that asks a `SnapshotReader` for bytes.

    Parameters:
        R: The reader type.

    Args:
        userdata: The boxed reader.
        buffer: Where to put the bytes.
        capacity: The buffer's size.
        out_read: Receives how many bytes were read.

    Returns:
        False on a read error.
    """
    if capacity == 0 or not buffer:
        out_read[] = 0
        return True
    var count = userdata.unsafe_bitcast[R]()[].read_into(Span(unsafe_ptr=buffer.value(), length=Int(capacity)))
    if not count:
        return False
    out_read[] = c_size_t(max(0, min(count.value(), Int(capacity))))
    return True


def _free_box[R: SnapshotReader](box: MutExternalPointer[NoneType]):
    """Destroy a boxed reader.

    Parameters:
        R: The reader type.

    Args:
        box: The box from `SnapshotDecoder.from_reader`.
    """
    var ptr = box.unsafe_bitcast[R]()
    ptr.unsafe_deinit_pointee()
    dealloc(Allocation(unsafe_owned_ptr=ptr, layout=Layout[R](length=1)))


def _free_nothing(box: MutExternalPointer[NoneType]):
    """Free nothing: the decoder reads from bytes it owns.

    Args:
        box: Unused.
    """
    pass


@fieldwise_init
struct SnapshotProgress(ImplicitlyCopyable, Writable):
    """What one `SnapshotDecoder.next` call restored: a history page, or the pixels of a Kitty graphics image."""

    var screen: GhosttyTerminalScreen
    """The screen it belongs to: `GHOSTTY_TERMINAL_SCREEN_PRIMARY` or `_ALTERNATE`."""
    var is_image: Bool
    """True for image pixels, False for a history page."""
    var rows: Int
    """For a page: rows added to the scrollback; 0 if it could no longer be applied."""
    var remaining: Int
    """For a page: pages still to come for the same screen."""
    var image_id: Int
    """For pixels: the image's ID."""
    var image_frame: Int
    """For pixels: 1 for the image itself, 2 and up for animation frames."""
    var image_bytes: Int
    """For pixels: bytes attached; 0 if dropped because the image was replaced, deleted or did not fit."""


struct SnapshotDecoder(Movable):
    """Restores a terminal from a snapshot.

    Set options first, then either `decode` the whole snapshot, or call
    `ready` and then `next` until it returns None. A decoder decodes one
    snapshot once.
    """

    var _ptr: GhosttySnapshotDecoder
    """The decoder handle."""
    var _source: List[UInt8]
    """The snapshot bytes, for a decoder over memory."""
    var _reader: MutExternalPointer[NoneType]
    """The boxed reader, for a decoder over a reader."""
    var _free_reader: def(MutExternalPointer[NoneType]) thin -> None
    """Destroys `_reader`."""
    var _terminal: Optional[GhosttyTerminal]
    """The terminal `ready` returned, which `next` writes into."""
    var _allocator: Optional[CustomAllocator]
    """The allocator this object and what it creates use, or None for the library's default. Holding it keeps it alive."""

    def __init__(out self, var data: List[UInt8], *, var allocator: Optional[CustomAllocator] = None) raises:
        """Create a decoder over snapshot bytes in memory.

        Args:
            data: The snapshot. Bytes after its end are ignored; see `source_offset`.
            allocator: The allocator for the decoder and the terminal it restores, or None for the library's default.

        Raises:
            Error: If the decoder could not be created.
        """
        self._source = data^
        self._ptr = ghostty_snapshot_decoder_new_buf(
            self._source.unsafe_ptr().as_imm().unsafe_origin_cast[ImmUntrackedOrigin](),
            c_size_t(len(self._source)),
            _handle(allocator),
        )
        self._allocator = allocator^
        self._reader = self._source.unsafe_ptr().unsafe_origin_cast[MutUntrackedOrigin]().unsafe_bitcast[NoneType]()
        self._free_reader = _free_nothing
        self._terminal = None

    @staticmethod
    def from_reader[
        R: SnapshotReader
    ](var reader: R, *, var allocator: Optional[CustomAllocator] = None) raises -> Self:
        """Create a decoder that reads the snapshot from `reader` as it decodes.

        Parameters:
            R: The reader type.

        Args:
            reader: The source. The decoder owns it from now on.
            allocator: The allocator for the decoder and the terminal it restores, or None for the library's default.

        Returns:
            The decoder.

        Raises:
            Error: If the decoder could not be created.
        """
        return Self(_reader=reader^, _allocator=allocator^)

    @doc_hidden
    def __init__[R: SnapshotReader](out self, *, var _reader: R, var _allocator: Optional[CustomAllocator]) raises:
        """Create a decoder over a reader. Use `from_reader`.

        Parameters:
            R: The reader type.

        Args:
            _reader: The source.
            _allocator: The allocator, or None.

        Raises:
            Error: If the decoder could not be created.
        """
        var box = alloc(Layout[R](length=1)).unsafe_leak()
        box.unsafe_write(_reader^)
        var read: def(GhosttyUserdata, Optional[MutExternalPointer[UInt8]], c_size_t, MutExternalPointer[c_size_t]) abi(
            "C"
        ) thin -> Bool = _on_read[R]
        var read_address = Pointer(to=read).unsafe_bitcast[UInt]()[]
        self._source = []
        self._reader = box.unsafe_bitcast[NoneType]()
        self._free_reader = _free_box[R]
        self._terminal = None
        self._allocator = _allocator^
        try:
            self._ptr = ghostty_snapshot_decoder_new(
                GhosttyReader(read_address, UInt(Int(box))), _handle(self._allocator)
            )
        except e:
            _free_box[R](self._reader)
            raise e^

    def __deinit__(deinit self):
        """Free the decoder. A restored terminal stays usable with the history restored so far."""
        ghostty_snapshot_decoder_free(self.unsafe_ptr())
        self._free_reader(self._reader)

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

    # --- Options ---
    def _set[
        T: Copyable & Deinitable
    ](mut self, option: GhosttySnapshotDecoderOption, value: Optional[T], name: StaticString) raises:
        """Set an option, or restore its default with None.

        Parameters:
            T: The option's C type.

        Args:
            option: The option.
            value: The value.
            name: The setter's name, for errors.

        Raises:
            Error: If decoding has started.
        """
        if not value:
            _check(ghostty_snapshot_decoder_set(self.unsafe_ptr(), option, _NULL), name)
            return
        var slot = value.value().copy()
        _check(
            ghostty_snapshot_decoder_set(
                self.unsafe_ptr(),
                option,
                Optional(_void(slot)),
            ),
            name,
        )

    def set_max_continuation_bytes(mut self, limit: Optional[Int]) raises:
        """Set the largest unfinished escape sequence the snapshot may hold.

        Args:
            limit: Bytes, 0 to accept only snapshots taken between sequences,
                or None for the default (65 MiB, the largest protocol buffer).

        Raises:
            Error: If decoding has started or `limit` is negative.
        """
        if limit and limit.value() < 0:
            raise Error("continuation limit must not be negative")
        var value = Optional(c_size_t(limit.value())) if limit else None
        self._set(GHOSTTY_SNAPSHOT_DECODER_OPT_MAX_CONTINUATION_BYTES, value, "set_max_continuation_bytes")

    def set_retain_continuation(mut self, retain: Bool) raises:
        """Keep continuation tracking on in the restored terminal, so `Terminal.continuation` works there.

        Off by default. When on, the restored terminal keeps tracking until you
        call `Terminal.set_continuation_max_bytes(0)`.

        Args:
            retain: Whether to keep it.

        Raises:
            Error: If decoding has started.
        """
        self._set(GHOSTTY_SNAPSHOT_DECODER_OPT_RETAIN_CONTINUATION, Optional(retain), "set_retain_continuation")

    def set_compress_history(mut self, compress: Bool) raises:
        """Compress scrollback as it is restored, instead of restoring it uncompressed. Off by default.

        Args:
            compress: Whether to compress it.

        Raises:
            Error: If decoding has started.
        """
        self._set(GHOSTTY_SNAPSHOT_DECODER_OPT_COMPRESS_HISTORY, Optional(compress), "set_compress_history")

    def set_kitty_image_storage_limit(mut self, limit: Optional[Int]) raises:
        """Set each restored screen's Kitty image storage limit, which snapshots do not record.

        Args:
            limit: Bytes, 0 to turn images off, or None for a new terminal's default.
                When the images do not fit, the oldest are evicted.

        Raises:
            Error: If decoding has started or `limit` is negative.
        """
        if limit and limit.value() < 0:
            raise Error("image storage limit must not be negative")
        var value = Optional(UInt64(limit.value())) if limit else None
        self._set(GHOSTTY_SNAPSHOT_DECODER_OPT_KITTY_IMAGE_STORAGE_LIMIT, value, "set_kitty_image_storage_limit")

    # --- Queries ---

    def _get[T: Copyable & Deinitable](self, data: GhosttySnapshotDecoderData, initial: T) raises -> Optional[T]:
        """Read a value, or None if it is not available now.

        Parameters:
            T: The value's C type.

        Args:
            data: What to read.
            initial: A placeholder value of the type.

        Returns:
            The value, or None.

        Raises:
            Error: If the read failed for another reason.
        """
        var slot = initial.copy()
        var code = ghostty_snapshot_decoder_get(self.unsafe_ptr(), data, Pointer(to=slot).unsafe_bitcast[NoneType]())
        if code == GHOSTTY_NO_VALUE:
            return None
        _check(code, "ghostty_snapshot_decoder_get")
        return slot^

    def max_continuation_bytes(self) raises -> Int:
        """Get the largest unfinished escape sequence the snapshot may hold.

        Returns:
            The limit in bytes.

        Raises:
            Error: If the decoder failed.
        """
        return Int(self._get(GHOSTTY_SNAPSHOT_DECODER_DATA_MAX_CONTINUATION_BYTES, c_size_t(0)).value())

    def retain_continuation(self) raises -> Bool:
        """Check whether the restored terminal keeps continuation tracking on.

        Returns:
            The setting.

        Raises:
            Error: If the decoder failed.
        """
        return self._get(GHOSTTY_SNAPSHOT_DECODER_DATA_RETAIN_CONTINUATION, False).value()

    def compress_history(self) raises -> Bool:
        """Check whether scrollback is compressed as it is restored.

        Returns:
            The setting.

        Raises:
            Error: If the decoder failed.
        """
        return self._get(GHOSTTY_SNAPSHOT_DECODER_DATA_COMPRESS_HISTORY, False).value()

    def kitty_image_storage_limit(self) raises -> Int:
        """Get each restored screen's Kitty image storage limit.

        Returns:
            The limit in bytes.

        Raises:
            Error: If the decoder failed.
        """
        return Int(self._get(GHOSTTY_SNAPSHOT_DECODER_DATA_KITTY_IMAGE_STORAGE_LIMIT, UInt64(0)).value())

    def source_offset(self) raises -> Optional[Int]:
        """Get how many snapshot bytes have been read. Once decoding finishes, the snapshot's length.

        Returns:
            The count, or None after a decoding error.

        Raises:
            Error: If the read failed for another reason.
        """
        var value = self._get(GHOSTTY_SNAPSHOT_DECODER_DATA_SOURCE_OFFSET, c_size_t(0))
        return Int(value.value()) if value else None

    def _per_screen[
        T: Copyable & Deinitable & Intable
    ](
        self,
        screen: GhosttyTerminalScreen,
        primary: GhosttySnapshotDecoderData,
        alternate: GhosttySnapshotDecoderData,
        initial: T,
    ) raises -> Optional[Int]:
        """Read a value that each screen has.

        Parameters:
            T: The value's C type.

        Args:
            screen: The screen.
            primary: The key for the primary screen.
            alternate: The key for the alternate screen.
            initial: A placeholder value of the type.

        Returns:
            The value, or None if it is not available.

        Raises:
            Error: If the read failed for another reason.
        """
        var value = self._get(primary if screen == GHOSTTY_TERMINAL_SCREEN_PRIMARY else alternate, initial)
        return Int(value.value()) if value else None

    def history_rows(self, screen: GhosttyTerminalScreen = GHOSTTY_TERMINAL_SCREEN_PRIMARY) raises -> Optional[Int]:
        """Get how many scrollback rows the snapshot holds for a screen, for sizing a scrollbar early.

        Args:
            screen: `GHOSTTY_TERMINAL_SCREEN_PRIMARY` or `_ALTERNATE`.

        Returns:
            The row count once `ready` has run, or None before that or when
            the snapshot has no alternate screen.

        Raises:
            Error: If the read failed for another reason.
        """
        return self._per_screen(
            screen,
            GHOSTTY_SNAPSHOT_DECODER_DATA_HISTORY_ROWS_PRIMARY,
            GHOSTTY_SNAPSHOT_DECODER_DATA_HISTORY_ROWS_ALTERNATE,
            UInt64(0),
        )

    def kitty_images(self, screen: GhosttyTerminalScreen = GHOSTTY_TERMINAL_SCREEN_PRIMARY) raises -> Optional[Int]:
        """Get how many Kitty graphics images were restored for a screen. Their pixels arrive through `next`.

        Args:
            screen: `GHOSTTY_TERMINAL_SCREEN_PRIMARY` or `_ALTERNATE`.

        Returns:
            The count once `ready` has run, or None before that or when the
            snapshot has no alternate screen.

        Raises:
            Error: If the read failed for another reason.
        """
        return self._per_screen(
            screen,
            GHOSTTY_SNAPSHOT_DECODER_DATA_KITTY_IMAGES_PRIMARY,
            GHOSTTY_SNAPSHOT_DECODER_DATA_KITTY_IMAGES_ALTERNATE,
            UInt32(0),
        )

    def kitty_pending_bytes(
        self, screen: GhosttyTerminalScreen = GHOSTTY_TERMINAL_SCREEN_PRIMARY
    ) raises -> Optional[Int]:
        """Get how many bytes of image pixels were still to come for a screen at `ready`, for a progress bar.

        Args:
            screen: `GHOSTTY_TERMINAL_SCREEN_PRIMARY` or `_ALTERNATE`.

        Returns:
            The byte count once `ready` has run, or None before that or when
            the snapshot has no alternate screen.

        Raises:
            Error: If the read failed for another reason.
        """
        return self._per_screen(
            screen,
            GHOSTTY_SNAPSHOT_DECODER_DATA_KITTY_PENDING_BYTES_PRIMARY,
            GHOSTTY_SNAPSHOT_DECODER_DATA_KITTY_PENDING_BYTES_ALTERNATE,
            UInt64(0),
        )

    # --- Decoding ---

    def decode(self) raises -> Terminal:
        """Restore the whole snapshot.

        Returns:
            The restored terminal.

        Raises:
            Error: If the snapshot is invalid or truncated, reading failed, or
                decoding already started. After a decoding error the decoder
                can only be dropped.
        """
        var out = Optional[GhosttyTerminal](None)
        # `_ptr`, not `unsafe_ptr()`: C changes the decoder, but it is only borrowed immutably here.
        _check(ghostty_snapshot_decoder_decode(self._ptr, Pointer(to=out)), "ghostty_snapshot_decoder_decode")
        return Terminal(unsafe_handle=out.value(), allocator=self._allocator.copy())

    def ready(mut self) raises -> Terminal:
        """Restore everything needed to show the terminal; older scrollback and image pixels follow through `next`.

        The terminal can be drawn, resized and given new input between `next` calls.

        Returns:
            The restored terminal. Pass it to every `next` call.

        Raises:
            Error: If the snapshot is invalid or truncated, reading failed, or
                decoding already started.
        """
        var out = Optional[GhosttyTerminal](None)
        _check(ghostty_snapshot_decoder_ready(self.unsafe_ptr(), Pointer(to=out)), "ghostty_snapshot_decoder_ready")
        self._terminal = out
        return Terminal(unsafe_handle=out.value(), allocator=self._allocator.copy())

    def next(mut self, mut terminal: Terminal) raises -> Optional[SnapshotProgress]:
        """Restore one more history page, or one image's pixels, into the terminal from `ready`.

        Args:
            terminal: The terminal `ready` returned. Taking it here keeps it
                alive while the decoder writes into it.

        Returns:
            What was restored, or None once the snapshot is complete.

        Raises:
            Error: If `terminal` is not the one `ready` returned, the snapshot
                is invalid or truncated, or reading failed. The terminal stays
                usable with what was restored.
        """
        if not self._terminal or Int(self._terminal.value()) != Int(terminal.unsafe_ptr()):
            raise Error("next needs the terminal that ready returned")
        var code = ghostty_snapshot_decoder_next(self.unsafe_ptr())
        if code == GHOSTTY_NO_VALUE:
            return None
        _check(code, "ghostty_snapshot_decoder_next")
        var kind = self._get(GHOSTTY_SNAPSHOT_DECODER_DATA_PROGRESS_KIND, GhosttySnapshotDecoderProgressKind(0)).value()
        var screen = self._get(GHOSTTY_SNAPSHOT_DECODER_DATA_PROGRESS_SCREEN, GhosttyTerminalScreen(0)).value()
        if kind == GHOSTTY_SNAPSHOT_DECODER_PROGRESS_KIND_IMAGE:
            return SnapshotProgress(
                screen,
                True,
                0,
                0,
                Int(self._get(GHOSTTY_SNAPSHOT_DECODER_DATA_PROGRESS_IMAGE_ID, UInt32(0)).value()),
                Int(self._get(GHOSTTY_SNAPSHOT_DECODER_DATA_PROGRESS_IMAGE_FRAME, UInt32(0)).value()),
                Int(self._get(GHOSTTY_SNAPSHOT_DECODER_DATA_PROGRESS_IMAGE_BYTES, c_size_t(0)).value()),
            )
        return SnapshotProgress(
            screen,
            False,
            Int(self._get(GHOSTTY_SNAPSHOT_DECODER_DATA_PROGRESS_ROWS, c_size_t(0)).value()),
            Int(self._get(GHOSTTY_SNAPSHOT_DECODER_DATA_PROGRESS_REMAINING, UInt32(0)).value()),
            0,
            0,
            0,
        )
