"""C types and constants for terminal snapshots (`ghostty/vt/snapshot.h`, `ghostty/vt/io.h`)."""

from std.ffi import c_int, c_size_t
from libghostty_mojo.ghostty.api import ghostty
from libghostty_mojo.ghostty.effects import GhosttyUserdata, GhosttyWriter
from libghostty_mojo.ghostty.terminal import GhosttyTerminal
from libghostty_mojo.ghostty.types import (
    GhosttyAllocator,
    GhosttyResult,
    ImmutExternalPointer,
    MutExternalPointer,
    _check,
)

comptime GhosttySnapshotDecoder = MutExternalPointer[NoneType]
"""Opaque handle to a snapshot decoder."""
comptime GhosttySnapshotDecoderOption = c_int
"""Type alias for the snapshot decoder option enumeration."""
comptime GhosttySnapshotDecoderProgressKind = c_int
"""Type alias for the snapshot decoder progress kind enumeration."""
comptime GhosttySnapshotDecoderData = c_int
"""Type alias for the snapshot decoder data enumeration."""

comptime GhosttyReaderFn = def(GhosttyUserdata, MutExternalPointer[UInt8], c_size_t, MutExternalPointer[c_size_t]) abi(
    "C"
) thin -> Bool
"""C `GhosttyReaderFn`: fill a buffer and report how many bytes were read; 0 means end of input."""


@fieldwise_init
struct GhosttyReader(TrivialRegisterPassable):
    """A data source. Mirrors the 16-byte C `GhosttyReader` struct."""

    var read: UInt
    """Address of the `GhosttyReaderFn`."""
    var userdata: UInt
    """Passed to `read`."""


# GhosttySnapshotDecoderOption.
comptime GHOSTTY_SNAPSHOT_DECODER_OPT_INVALID = 0
"""Not a real option. ghostty_snapshot_decoder_set() returns GHOSTTY_INVALID_VALUE for it."""
comptime GHOSTTY_SNAPSHOT_DECODER_OPT_MAX_CONTINUATION_BYTES = 1
"""Largest non-ground continuation the decoder will accept. Input type: `size_t *`."""
comptime GHOSTTY_SNAPSHOT_DECODER_OPT_RETAIN_CONTINUATION = 2
"""Retain the decoded continuation on the returned terminal. Input type: `bool *`."""
comptime GHOSTTY_SNAPSHOT_DECODER_OPT_COMPRESS_HISTORY = 3
"""Compress scrollback history while it is restored. Input type: `bool *`."""
comptime GHOSTTY_SNAPSHOT_DECODER_OPT_KITTY_IMAGE_STORAGE_LIMIT = 4
"""Kitty graphics image storage limit, in bytes, for each restored screen. Input type: `uint64_t *`."""

# GhosttySnapshotDecoderProgressKind.
comptime GHOSTTY_SNAPSHOT_DECODER_PROGRESS_KIND_PAGE = 0
"""One history page, together with the Kitty graphics placements pinned to it."""
comptime GHOSTTY_SNAPSHOT_DECODER_PROGRESS_KIND_IMAGE = 1
"""The pixels of one Kitty graphics image or animation frame."""

# GhosttySnapshotDecoderData.
comptime GHOSTTY_SNAPSHOT_DECODER_DATA_INVALID = 0
"""Invalid data type."""
comptime GHOSTTY_SNAPSHOT_DECODER_DATA_MAX_CONTINUATION_BYTES = 1
"""Current maximum accepted continuation size. Output type: `size_t *`."""
comptime GHOSTTY_SNAPSHOT_DECODER_DATA_SOURCE_OFFSET = 2
"""Number of snapshot source bytes consumed so far. Output type: `size_t *`."""
comptime GHOSTTY_SNAPSHOT_DECODER_DATA_HISTORY_ROWS_PRIMARY = 3
"""Advisory complete logical history extent for the primary screen. Output type: `uint64_t *`."""
comptime GHOSTTY_SNAPSHOT_DECODER_DATA_HISTORY_ROWS_ALTERNATE = 4
"""Advisory complete logical history extent for the alternate screen. Output type: `uint64_t *`."""
comptime GHOSTTY_SNAPSHOT_DECODER_DATA_PROGRESS_SCREEN = 5
"""Screen associated with the most recently decoded history page or image pixels. Output type: `GhosttyTerminalScreen *`."""
comptime GHOSTTY_SNAPSHOT_DECODER_DATA_PROGRESS_ROWS = 6
"""Rows prepended by the most recently decoded history page. Output type: `size_t *`."""
comptime GHOSTTY_SNAPSHOT_DECODER_DATA_PROGRESS_REMAINING = 7
"""Page records remaining in the same screen's HISTORY sequence. Output type: `uint32_t *`."""
comptime GHOSTTY_SNAPSHOT_DECODER_DATA_RETAIN_CONTINUATION = 8
"""Whether decoded continuation tracking is retained on returned terminals. Output type: `bool *`."""
comptime GHOSTTY_SNAPSHOT_DECODER_DATA_COMPRESS_HISTORY = 9
"""Whether history is compressed while it is restored. Output type: `bool *`."""
comptime GHOSTTY_SNAPSHOT_DECODER_DATA_KITTY_IMAGE_STORAGE_LIMIT = 10
"""Kitty graphics image storage limit applied to each restored screen. Output type: `uint64_t *`."""
comptime GHOSTTY_SNAPSHOT_DECODER_DATA_PROGRESS_KIND = 11
"""What the most recent successful ghostty_snapshot_decoder_next() call decoded: a history page or the pixels of a Kitty graphics image. Output type: `GhosttySnapshotDecoderProgressKind *`."""
comptime GHOSTTY_SNAPSHOT_DECODER_DATA_PROGRESS_IMAGE_ID = 12
"""ID of the Kitty graphics image whose pixels the most recent ghostty_snapshot_decoder_next() call decoded. Output type: `uint32_t *`."""
comptime GHOSTTY_SNAPSHOT_DECODER_DATA_PROGRESS_IMAGE_FRAME = 13
"""Which frame of the image those pixels are for, numbered as the Kitty graphics protocol numbers frames. 1 is the image itself, and 2 and up are its animation frames. Output type: `uint32_t *`."""
comptime GHOSTTY_SNAPSHOT_DECODER_DATA_PROGRESS_IMAGE_BYTES = 14
"""Number of pixel bytes the most recent ghostty_snapshot_decoder_next() call attached to its image. Output type: `size_t *`."""
comptime GHOSTTY_SNAPSHOT_DECODER_DATA_KITTY_IMAGES_PRIMARY = 15
"""Number of Kitty graphics images restored for the primary screen at READY. Output type: `uint32_t *`."""
comptime GHOSTTY_SNAPSHOT_DECODER_DATA_KITTY_IMAGES_ALTERNATE = 16
"""Number of Kitty graphics images restored for the alternate screen at READY. Output type: `uint32_t *`."""
comptime GHOSTTY_SNAPSHOT_DECODER_DATA_KITTY_PENDING_BYTES_PRIMARY = 17
"""Bytes of Kitty graphics pixels for the primary screen that were still to come at READY. Output type: `uint64_t *`."""
comptime GHOSTTY_SNAPSHOT_DECODER_DATA_KITTY_PENDING_BYTES_ALTERNATE = 18
"""Bytes of Kitty graphics pixels for the alternate screen that were still to come at READY. Output type: `uint64_t *`."""


def ghostty_snapshot_encode(terminal: ImmPointer[NoneType, _], writer: GhosttyWriter[_]) -> GhosttyResult:
    """Encode a complete terminal snapshot through a writer callback.

    Args:
        terminal: The terminal. Nothing may change it during the call.
        writer: Receives the snapshot bytes, in order.

    Returns:
        The result code. `GHOSTTY_IO_ERROR` if the writer refused bytes;
        `GHOSTTY_INVALID_VALUE` if the parser is mid-sequence and
        continuation tracking was off when that input was written.
    """
    return ghostty()._fn_ghostty_snapshot_encode(terminal, writer)


def ghostty_snapshot_encode_buf(
    terminal: ImmPointer[NoneType, _],
    buf: Optional[MutPointer[UInt8, _]],
    buf_len: c_size_t,
    out_written: MutPointer[c_size_t, _],
) -> GhosttyResult:
    """Encode a complete terminal snapshot into a buffer.

    Args:
        terminal: The terminal.
        buf: The buffer, or None with `buf_len` 0 to ask for the size.
        buf_len: The buffer's capacity.
        out_written: Receives the bytes written, or the size needed when
            the result is `GHOSTTY_OUT_OF_SPACE`.

    Returns:
        The result code.
    """
    return ghostty()._fn_ghostty_snapshot_encode_buf(terminal, buf, buf_len, out_written)


def ghostty_snapshot_encode_alloc(
    terminal: ImmPointer[NoneType, _],
    allocator: Optional[GhosttyAllocator],
    out_ptr: MutPointer[Optional[MutExternalPointer[UInt8]], _],
    out_len: MutPointer[c_size_t, _],
) -> GhosttyResult:
    """Encode a complete terminal snapshot into memory the library allocates.

    Free the bytes with `ghostty_free` and the same allocator.

    Args:
        terminal: The terminal.
        allocator: The allocator, or None for the default.
        out_ptr: Receives the snapshot bytes.
        out_len: Receives their length.

    Returns:
        The result code.
    """
    return ghostty()._fn_ghostty_snapshot_encode_alloc(terminal, allocator, out_ptr, out_len)


def ghostty_snapshot_decoder_new(
    reader: GhosttyReader,
    allocator: Optional[GhosttyAllocator] = None,
) raises -> GhosttySnapshotDecoder:
    """Create a snapshot decoder that pulls bytes from a reader callback.

    Args:
        reader: The source. It must stay valid until the decoder finishes or is freed.
        allocator: The allocator, or None for the library's default.

    Returns:
        The decoder. Free it with `ghostty_snapshot_decoder_free`.

    Raises:
        Error: If the decoder could not be created.
    """
    var handle: Optional[GhosttySnapshotDecoder] = None
    _check(
        ghostty()._fn_ghostty_snapshot_decoder_new(allocator, Pointer(to=handle), reader),
        "ghostty_snapshot_decoder_new",
    )
    return handle.value()


def ghostty_snapshot_decoder_new_buf(
    data: ImmPointer[UInt8, _],
    length: c_size_t,
    allocator: Optional[GhosttyAllocator] = None,
) raises -> GhosttySnapshotDecoder:
    """Create a snapshot decoder over bytes in memory, which are not copied.

    Args:
        data: The snapshot. It must stay valid and unchanged until the decoder finishes or is freed.
        length: Its length in bytes.
        allocator: The allocator, or None for the library's default.

    Returns:
        The decoder. Free it with `ghostty_snapshot_decoder_free`.

    Raises:
        Error: If the decoder could not be created.
    """
    var handle: Optional[GhosttySnapshotDecoder] = None
    _check(
        ghostty()._fn_ghostty_snapshot_decoder_new_buf(allocator, Pointer(to=handle), data, length),
        "ghostty_snapshot_decoder_new_buf",
    )
    return handle.value()


def ghostty_snapshot_decoder_free(decoder: MutPointer[NoneType, _]):
    """Free a snapshot decoder. A terminal it returned stays yours and usable.

    Args:
        decoder: The decoder.
    """
    ghostty()._fn_ghostty_snapshot_decoder_free(decoder)


def ghostty_snapshot_decoder_set(
    decoder: MutPointer[NoneType, _],
    option: GhosttySnapshotDecoderOption,
    value: Optional[ImmPointer[NoneType, _]],
) -> GhosttyResult:
    """Set a decoder option before decoding starts.

    Args:
        decoder: The decoder.
        option: One of the `GHOSTTY_SNAPSHOT_DECODER_OPT_*` constants.
        value: A pointer to the value, or None for the default.

    Returns:
        The result code. `GHOSTTY_INVALID_VALUE` once decoding has started.
    """
    return ghostty()._fn_ghostty_snapshot_decoder_set(decoder, option, value)


def ghostty_snapshot_decoder_ready(
    decoder: MutPointer[NoneType, _],
    out_terminal: MutPointer[Optional[GhosttyTerminal], _],
) -> GhosttyResult:
    """Decode the snapshot up to the point where its terminal can be shown.

    Args:
        decoder: The decoder.
        out_terminal: Receives the terminal, which you own. Keep it alive
            until decoding finishes or the decoder is freed.

    Returns:
        The result code.
    """
    return ghostty()._fn_ghostty_snapshot_decoder_ready(decoder, out_terminal)


def ghostty_snapshot_decoder_next(decoder: MutPointer[NoneType, _]) -> GhosttyResult:
    """Decode one more history page or image's pixels into the terminal from `ready`.

    Args:
        decoder: The decoder.

    Returns:
        `GHOSTTY_SUCCESS` for one record, `GHOSTTY_NO_VALUE` once the snapshot is complete, or an error.
    """
    return ghostty()._fn_ghostty_snapshot_decoder_next(decoder)


def ghostty_snapshot_decoder_decode(
    decoder: MutPointer[NoneType, _],
    out_terminal: MutPointer[Optional[GhosttyTerminal], _],
) -> GhosttyResult:
    """Decode a whole snapshot in one call.

    Args:
        decoder: The decoder.
        out_terminal: Receives the terminal, which you own.

    Returns:
        The result code.
    """
    return ghostty()._fn_ghostty_snapshot_decoder_decode(decoder, out_terminal)


def ghostty_snapshot_decoder_get(
    decoder: ImmPointer[NoneType, _],
    data: GhosttySnapshotDecoderData,
    out_ptr: MutPointer[NoneType, _],
) -> GhosttyResult:
    """Read a value from a snapshot decoder.

    Args:
        decoder: The decoder.
        data: One of the `GHOSTTY_SNAPSHOT_DECODER_DATA_*` constants.
        out_ptr: Receives the value, of the type the constant documents.

    Returns:
        The result code. `GHOSTTY_NO_VALUE` if the value is not available now.
    """
    return ghostty()._fn_ghostty_snapshot_decoder_get(decoder, data, out_ptr)


def ghostty_snapshot_decoder_get_multi(
    decoder: ImmPointer[NoneType, _],
    count: c_size_t,
    keys: ImmPointer[GhosttySnapshotDecoderData, _],
    values: MutPointer[MutPointer[NoneType, _], _],
    out_written: Optional[MutPointer[c_size_t, _]],
) -> GhosttyResult:
    """Read several values from a snapshot decoder in one call.

    Args:
        decoder: The decoder.
        count: How many keys there are.
        keys: The `GHOSTTY_SNAPSHOT_DECODER_DATA_*` constants to read.
        values: One output pointer per key.
        out_written: Receives how many values were written, or None.

    Returns:
        The result of the first key that failed, or `GHOSTTY_SUCCESS`.
    """
    return ghostty()._fn_ghostty_snapshot_decoder_get_multi(decoder, count, keys, values, out_written)
