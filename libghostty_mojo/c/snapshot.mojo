"""C types and constants for terminal snapshots (`ghostty/vt/snapshot.h`, `ghostty/vt/io.h`)."""

from std.ffi import c_int, c_size_t

from libghostty_mojo.c.effects import GhosttyUserdata
from libghostty_mojo.c.types import MutExternalPointer

comptime GhosttySnapshotDecoder = MutExternalPointer[NoneType]
"""Opaque handle to a snapshot decoder."""
comptime GhosttySnapshotDecoderOption = c_int
"""Type alias for the snapshot decoder option enumeration."""
comptime GhosttySnapshotDecoderProgressKind = c_int
"""Type alias for the snapshot decoder progress kind enumeration."""
comptime GhosttySnapshotDecoderData = c_int
"""Type alias for the snapshot decoder data enumeration."""

comptime GhosttyReaderFn = def(
    GhosttyUserdata, MutExternalPointer[UInt8], c_size_t, MutExternalPointer[c_size_t]
) abi("C") thin -> Bool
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

