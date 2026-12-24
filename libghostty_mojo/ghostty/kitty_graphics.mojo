"""C types and constants for the `libghostty-vt` Kitty graphics API.

The enum constants are generated from `ghostty/vt/kitty_graphics.h`
(libghostty-vt 1.1.0). Data keys note their C output type. The image layers
shared with the render state are in `c/render.mojo`.
"""

from std.ffi import c_int, c_size_t
from libghostty_mojo.ghostty.api import ghostty
from libghostty_mojo.ghostty.handle import c_bool
from libghostty_mojo.ghostty.selection import GhosttySelection
from libghostty_mojo.ghostty.terminal import GhosttyTerminal
from libghostty_mojo.ghostty.types import (
    GhosttyAllocator,
    GhosttyResult,
    ImmutExternalPointer,
    MutExternalPointer,
    _check,
)

comptime GhosttyKittyGraphics = MutExternalPointer[NoneType]
"""Opaque handle to a screen's Kitty graphics image storage, borrowed from the terminal."""
comptime GhosttyKittyGraphicsImage = MutExternalPointer[NoneType]
"""Opaque handle to one stored image, borrowed from the storage."""
comptime GhosttyKittyGraphicsPlacementIterator = MutExternalPointer[NoneType]
"""Opaque handle to a placement iterator."""

comptime GhosttyKittyGraphicsData = c_int
"""Type alias for the storage data key enumeration."""
comptime GhosttyKittyGraphicsPlacementData = c_int
"""Type alias for the placement data key enumeration."""
comptime GhosttyKittyGraphicsPlacementIteratorOption = c_int
"""Type alias for the placement iterator option enumeration."""
comptime GhosttyKittyImageFormat = c_int
"""Type alias for the image pixel format enumeration."""
comptime GhosttyKittyImageCompression = c_int
"""Type alias for the image compression enumeration."""
comptime GhosttyKittyGraphicsImageData = c_int
"""Type alias for the image data key enumeration."""


@fieldwise_init
struct GhosttyKittyGraphicsPlacementRenderInfo(TrivialRegisterPassable):
    """A storage placement's geometry. Mirrors the C `GhosttyKittyGraphicsPlacementRenderInfo` (56 bytes).

    A sized struct: `size` must hold its full size, as `empty()` sets it.
    """

    var size: c_size_t
    """The size of this struct in bytes."""
    var pixel_width: UInt32
    """The width to draw the image at, in pixels."""
    var pixel_height: UInt32
    """The height to draw the image at, in pixels."""
    var grid_cols: UInt32
    """The number of columns of cells the placement covers."""
    var grid_rows: UInt32
    """The number of rows of cells the placement covers."""
    var viewport_col: Int32
    """The column of the top-left cell, 0 at the viewport's left edge."""
    var viewport_row: Int32
    """The row of the top-left cell, 0 at the viewport's top; negative when scrolled above it."""
    var viewport_visible: UInt8
    """1 when any part of the placement is in the viewport."""
    var _pad0: UInt8
    """Padding, matching the C layout."""
    var _pad1: UInt16
    """Padding, matching the C layout."""
    var source_x: UInt32
    """The left edge of the part of the image to draw, in image pixels."""
    var source_y: UInt32
    """The top edge of the part of the image to draw, in image pixels."""
    var source_width: UInt32
    """The width of the part of the image to draw, in image pixels."""
    var source_height: UInt32
    """The height of the part of the image to draw, in image pixels."""
    var _pad2: UInt32
    """Padding to 8-byte alignment."""

    @staticmethod
    def empty() -> Self:
        """Create a zeroed struct with `size` set.

        Returns:
            The struct, ready to pass to `ghostty_kitty_graphics_placement_render_info`.
        """
        return Self(56, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)


# GhosttyKittyGraphicsData.
comptime GHOSTTY_KITTY_GRAPHICS_DATA_INVALID = 0
"""Invalid / sentinel value."""
comptime GHOSTTY_KITTY_GRAPHICS_DATA_PLACEMENT_ITERATOR = 1
"""Populate a pre-allocated placement iterator with placement data from the storage. Output type: `GhosttyKittyGraphicsPlacementIterator *`."""
comptime GHOSTTY_KITTY_GRAPHICS_DATA_GENERATION = 2
"""A value that changes whenever a program sends, replaces, places or deletes an image. Output type: `uint64_t *`."""

# GhosttyKittyGraphicsPlacementData.
comptime GHOSTTY_KITTY_GRAPHICS_PLACEMENT_DATA_INVALID = 0
"""Invalid / sentinel value."""
comptime GHOSTTY_KITTY_GRAPHICS_PLACEMENT_DATA_IMAGE_ID = 1
"""The image ID this placement belongs to. Output type: `uint32_t *`."""
comptime GHOSTTY_KITTY_GRAPHICS_PLACEMENT_DATA_PLACEMENT_ID = 2
"""The placement ID. Output type: `uint32_t *`."""
comptime GHOSTTY_KITTY_GRAPHICS_PLACEMENT_DATA_IS_VIRTUAL = 3
"""Whether this is a virtual placement, which a program shows with Unicode placeholder cells. Output type: `bool *`."""
comptime GHOSTTY_KITTY_GRAPHICS_PLACEMENT_DATA_X_OFFSET = 4
"""Pixel offset from the left edge of the cell. Output type: `uint32_t *`."""
comptime GHOSTTY_KITTY_GRAPHICS_PLACEMENT_DATA_Y_OFFSET = 5
"""Pixel offset from the top edge of the cell. Output type: `uint32_t *`."""
comptime GHOSTTY_KITTY_GRAPHICS_PLACEMENT_DATA_SOURCE_X = 6
"""Source rectangle x origin in pixels. Output type: `uint32_t *`."""
comptime GHOSTTY_KITTY_GRAPHICS_PLACEMENT_DATA_SOURCE_Y = 7
"""Source rectangle y origin in pixels. Output type: `uint32_t *`."""
comptime GHOSTTY_KITTY_GRAPHICS_PLACEMENT_DATA_SOURCE_WIDTH = 8
"""Source rectangle width in pixels (0 = full image width). Output type: `uint32_t *`."""
comptime GHOSTTY_KITTY_GRAPHICS_PLACEMENT_DATA_SOURCE_HEIGHT = 9
"""Source rectangle height in pixels (0 = full image height). Output type: `uint32_t *`."""
comptime GHOSTTY_KITTY_GRAPHICS_PLACEMENT_DATA_COLUMNS = 10
"""Number of columns this placement occupies. Output type: `uint32_t *`."""
comptime GHOSTTY_KITTY_GRAPHICS_PLACEMENT_DATA_ROWS = 11
"""Number of rows this placement occupies. Output type: `uint32_t *`."""
comptime GHOSTTY_KITTY_GRAPHICS_PLACEMENT_DATA_Z = 12
"""Z-index for this placement. Output type: `int32_t *`."""

# GhosttyKittyGraphicsPlacementIteratorOption.
comptime GHOSTTY_KITTY_GRAPHICS_PLACEMENT_ITERATOR_OPT_INVALID = 0
"""Not a real option. ghostty_kitty_graphics_placement_iterator_set() returns GHOSTTY_INVALID_VALUE for it."""
comptime GHOSTTY_KITTY_GRAPHICS_PLACEMENT_ITERATOR_OPT_LAYER = 1
"""Only visit placements in the chosen layers. Input type: `const uint32_t *`."""

# GhosttyKittyImageFormat.
comptime GHOSTTY_KITTY_IMAGE_FORMAT_RGB = 0
"""24-bit RGB, 3 bytes per pixel."""
comptime GHOSTTY_KITTY_IMAGE_FORMAT_RGBA = 1
"""32-bit RGBA, 4 bytes per pixel."""
comptime GHOSTTY_KITTY_IMAGE_FORMAT_PNG = 2
"""PNG. Stored images are never in this format: PNG is decoded to RGBA."""
comptime GHOSTTY_KITTY_IMAGE_FORMAT_GRAY_ALPHA = 3
"""Gray with alpha, 2 bytes per pixel."""
comptime GHOSTTY_KITTY_IMAGE_FORMAT_GRAY = 4
"""Gray, 1 byte per pixel."""

# GhosttyKittyImageCompression.
comptime GHOSTTY_KITTY_IMAGE_COMPRESSION_NONE = 0
"""Not compressed. Stored images always report this."""
comptime GHOSTTY_KITTY_IMAGE_COMPRESSION_ZLIB_DEFLATE = 1
"""Zlib deflate. Stored images are always inflated."""

# GhosttyKittyGraphicsImageData.
comptime GHOSTTY_KITTY_GRAPHICS_IMAGE_DATA_INVALID = 0
"""Invalid / sentinel value."""
comptime GHOSTTY_KITTY_GRAPHICS_IMAGE_DATA_ID = 1
"""The image ID. Output type: `uint32_t *`."""
comptime GHOSTTY_KITTY_GRAPHICS_IMAGE_DATA_NUMBER = 2
"""The image number. Output type: `uint32_t *`."""
comptime GHOSTTY_KITTY_GRAPHICS_IMAGE_DATA_WIDTH = 3
"""Image width in pixels. Output type: `uint32_t *`."""
comptime GHOSTTY_KITTY_GRAPHICS_IMAGE_DATA_HEIGHT = 4
"""Image height in pixels. Output type: `uint32_t *`."""
comptime GHOSTTY_KITTY_GRAPHICS_IMAGE_DATA_FORMAT = 5
"""Pixel format of the image. Output type: `GhosttyKittyImageFormat *`."""
comptime GHOSTTY_KITTY_GRAPHICS_IMAGE_DATA_COMPRESSION = 6
"""Compression of the image. Output type: `GhosttyKittyImageCompression *`."""
comptime GHOSTTY_KITTY_GRAPHICS_IMAGE_DATA_PIXELS = 7
"""The image's pixel data. Output type: `GhosttyString *`."""
comptime GHOSTTY_KITTY_GRAPHICS_IMAGE_DATA_EXPECTED_LEN = 8
"""The size of the image's pixel data in bytes, which is width * height * bytes per pixel for the reported format. Output type: `size_t *`."""
comptime GHOSTTY_KITTY_GRAPHICS_IMAGE_DATA_GENERATION = 9
"""A value that changes whenever this image's pixels may have changed: when a program sends the image or replaces it, and when an animation moves to a new frame. Output type: `uint64_t *`."""


def ghostty_kitty_graphics_get(
    graphics: ImmPointer[NoneType, _],
    data: GhosttyKittyGraphicsData,
    out_ptr: MutPointer[NoneType, _],
) -> GhosttyResult:
    """Read a value from a screen's image storage.

    Args:
        graphics: The storage, from `GHOSTTY_TERMINAL_DATA_KITTY_GRAPHICS`.
        data: One of the `GHOSTTY_KITTY_GRAPHICS_DATA_*` constants.
        out_ptr: Receives the value; its type depends on `data`.

    Returns:
        The result code.
    """
    return ghostty()._fn_ghostty_kitty_graphics_get(graphics, data, out_ptr)


def ghostty_kitty_graphics_animation_tick(
    graphics: MutPointer[NoneType, _],
    now_ms: UInt64,
    out_next_ms: MutPointer[UInt64, _],
) -> GhosttyResult:
    """Advance playing animations to the frame due at `now_ms`. Invalidates image handles.

    Args:
        graphics: The storage.
        now_ms: The time in milliseconds on a clock that only moves forward.
        out_next_ms: Receives when the next frame is due, on the same clock.

    Returns:
        The result code: `GHOSTTY_NO_VALUE` if nothing is playing.
    """
    return ghostty()._fn_ghostty_kitty_graphics_animation_tick(graphics, now_ms, out_next_ms)


def ghostty_kitty_graphics_image(
    graphics: ImmPointer[NoneType, _],
    image_id: UInt32,
) -> Optional[GhosttyKittyGraphicsImage]:
    """Look up a stored image by ID.

    Args:
        graphics: The storage.
        image_id: The image ID.

    Returns:
        The image handle, or None if there is no such image.
    """
    return ghostty()._fn_ghostty_kitty_graphics_image(graphics, image_id)


def ghostty_kitty_graphics_image_get(
    image: ImmPointer[NoneType, _],
    data: GhosttyKittyGraphicsImageData,
    out_ptr: MutPointer[NoneType, _],
) -> GhosttyResult:
    """Read a value from a stored image.

    Args:
        image: The image.
        data: One of the `GHOSTTY_KITTY_GRAPHICS_IMAGE_DATA_*` constants.
        out_ptr: Receives the value; its type depends on `data`.

    Returns:
        The result code: `GHOSTTY_NO_VALUE` for pixels that have not arrived.
    """
    return ghostty()._fn_ghostty_kitty_graphics_image_get(image, data, out_ptr)


def ghostty_kitty_graphics_image_get_multi(
    image: ImmPointer[NoneType, _],
    count: c_size_t,
    keys: ImmPointer[GhosttyKittyGraphicsImageData, _],
    values: MutPointer[MutPointer[NoneType, _], _],
    out_written: Optional[MutPointer[c_size_t, _]],
) -> GhosttyResult:
    """Read several values from a stored image in one call.

    Args:
        image: The image.
        count: The number of keys.
        keys: The data keys.
        values: One output pointer for each key.
        out_written: Receives how many values were written, or None.

    Returns:
        The result code of the first key that failed, or success.
    """
    return ghostty()._fn_ghostty_kitty_graphics_image_get_multi(image, count, keys, values, out_written)


def ghostty_kitty_graphics_placement_iterator_new(
    allocator: Optional[GhosttyAllocator] = None,
) raises -> GhosttyKittyGraphicsPlacementIterator:
    """Create an empty placement iterator. Fill it with `GHOSTTY_KITTY_GRAPHICS_DATA_PLACEMENT_ITERATOR`.

    Args:
        allocator: The allocator, or None for the library's default.

    Returns:
        The new handle. The caller owns it and must free it with `ghostty_kitty_graphics_placement_iterator_free`.

    Raises:
        Error: If it could not be created.
    """
    var handle: Optional[GhosttyKittyGraphicsPlacementIterator] = None
    var code = ghostty()._fn_ghostty_kitty_graphics_placement_iterator_new(allocator, Pointer(to=handle))
    _check(code, "ghostty_kitty_graphics_placement_iterator_new")
    if not handle:
        raise Error("ghostty_kitty_graphics_placement_iterator_new succeeded but returned NULL")
    return handle.value()


def ghostty_kitty_graphics_placement_iterator_free(iterator: MutPointer[NoneType, _]):
    """Free a placement iterator.

    Args:
        iterator: The iterator.
    """
    ghostty()._fn_ghostty_kitty_graphics_placement_iterator_free(iterator)


def ghostty_kitty_graphics_placement_iterator_set(
    iterator: MutPointer[NoneType, _],
    option: GhosttyKittyGraphicsPlacementIteratorOption,
    value: Optional[ImmPointer[NoneType, _]],
) -> GhosttyResult:
    """Set a placement iterator option.

    Args:
        iterator: The iterator.
        option: One of the `GHOSTTY_KITTY_GRAPHICS_PLACEMENT_ITERATOR_OPT_*` constants.
        value: The value, or None to reset the option.

    Returns:
        The result code.
    """
    return ghostty()._fn_ghostty_kitty_graphics_placement_iterator_set(iterator, option, value)


def ghostty_kitty_graphics_placement_next(iterator: MutPointer[NoneType, _]) -> c_bool:
    """Move a placement iterator to the next placement.

    Args:
        iterator: The iterator.

    Returns:
        1 if it moved to a placement, 0 at the end.
    """
    return ghostty()._fn_ghostty_kitty_graphics_placement_next(iterator)


def ghostty_kitty_graphics_placement_get(
    iterator: ImmPointer[NoneType, _],
    data: GhosttyKittyGraphicsPlacementData,
    out_ptr: MutPointer[NoneType, _],
) -> GhosttyResult:
    """Read a value from the iterator's current placement.

    Args:
        iterator: The iterator, moved to a placement.
        data: One of the `GHOSTTY_KITTY_GRAPHICS_PLACEMENT_DATA_*` constants.
        out_ptr: Receives the value; its type depends on `data`.

    Returns:
        The result code.
    """
    return ghostty()._fn_ghostty_kitty_graphics_placement_get(iterator, data, out_ptr)


def ghostty_kitty_graphics_placement_get_multi(
    iterator: ImmPointer[NoneType, _],
    count: c_size_t,
    keys: ImmPointer[GhosttyKittyGraphicsPlacementData, _],
    values: MutPointer[MutPointer[NoneType, _], _],
    out_written: Optional[MutPointer[c_size_t, _]],
) -> GhosttyResult:
    """Read several values from the iterator's current placement in one call.

    Args:
        iterator: The iterator, moved to a placement.
        count: The number of keys.
        keys: The data keys.
        values: One output pointer for each key.
        out_written: Receives how many values were written, or None.

    Returns:
        The result code of the first key that failed, or success.
    """
    return ghostty()._fn_ghostty_kitty_graphics_placement_get_multi(iterator, count, keys, values, out_written)


def ghostty_kitty_graphics_placement_rect(
    iterator: ImmPointer[NoneType, _],
    image: ImmPointer[NoneType, _],
    terminal: ImmPointer[NoneType, _],
    out_selection: MutPointer[GhosttySelection, _],
) -> GhosttyResult:
    """Get the cells the current placement covers, as a rectangular selection.

    Args:
        iterator: The iterator, moved to a placement.
        image: The placement's image.
        terminal: The terminal.
        out_selection: Receives the rectangle.

    Returns:
        The result code: `GHOSTTY_NO_VALUE` for a virtual placement.
    """
    return ghostty()._fn_ghostty_kitty_graphics_placement_rect(iterator, image, terminal, out_selection)


def ghostty_kitty_graphics_placement_pixel_size(
    iterator: ImmPointer[NoneType, _],
    image: ImmPointer[NoneType, _],
    terminal: ImmPointer[NoneType, _],
    out_width: MutPointer[UInt32, _],
    out_height: MutPointer[UInt32, _],
) -> GhosttyResult:
    """Get the size to draw the current placement at, in pixels.

    Args:
        iterator: The iterator, moved to a placement.
        image: The placement's image.
        terminal: The terminal.
        out_width: Receives the width.
        out_height: Receives the height.

    Returns:
        The result code.
    """
    return ghostty()._fn_ghostty_kitty_graphics_placement_pixel_size(iterator, image, terminal, out_width, out_height)


def ghostty_kitty_graphics_placement_grid_size(
    iterator: ImmPointer[NoneType, _],
    image: ImmPointer[NoneType, _],
    terminal: ImmPointer[NoneType, _],
    out_cols: MutPointer[UInt32, _],
    out_rows: MutPointer[UInt32, _],
) -> GhosttyResult:
    """Get how many columns and rows the current placement covers.

    Args:
        iterator: The iterator, moved to a placement.
        image: The placement's image.
        terminal: The terminal.
        out_cols: Receives the columns.
        out_rows: Receives the rows.

    Returns:
        The result code.
    """
    return ghostty()._fn_ghostty_kitty_graphics_placement_grid_size(iterator, image, terminal, out_cols, out_rows)


def ghostty_kitty_graphics_placement_viewport_pos(
    iterator: ImmPointer[NoneType, _],
    image: ImmPointer[NoneType, _],
    terminal: ImmPointer[NoneType, _],
    out_col: MutPointer[Int32, _],
    out_row: MutPointer[Int32, _],
) -> GhosttyResult:
    """Get the current placement's top-left cell relative to the viewport.

    Args:
        iterator: The iterator, moved to a placement.
        image: The placement's image.
        terminal: The terminal.
        out_col: Receives the column.
        out_row: Receives the row, negative when scrolled above the viewport.

    Returns:
        The result code: `GHOSTTY_NO_VALUE` when it is not in the viewport or is virtual.
    """
    return ghostty()._fn_ghostty_kitty_graphics_placement_viewport_pos(iterator, image, terminal, out_col, out_row)


def ghostty_kitty_graphics_placement_source_rect(
    iterator: ImmPointer[NoneType, _],
    image: ImmPointer[NoneType, _],
    out_x: MutPointer[UInt32, _],
    out_y: MutPointer[UInt32, _],
    out_width: MutPointer[UInt32, _],
    out_height: MutPointer[UInt32, _],
) -> GhosttyResult:
    """Get the part of the image the current placement shows, clamped to the image.

    Args:
        iterator: The iterator, moved to a placement.
        image: The placement's image.
        out_x: Receives the left edge in image pixels.
        out_y: Receives the top edge in image pixels.
        out_width: Receives the width in image pixels.
        out_height: Receives the height in image pixels.

    Returns:
        The result code.
    """
    return ghostty()._fn_ghostty_kitty_graphics_placement_source_rect(
        iterator, image, out_x, out_y, out_width, out_height
    )


def ghostty_kitty_graphics_placement_render_info(
    iterator: ImmPointer[NoneType, _],
    image: ImmPointer[NoneType, _],
    terminal: ImmPointer[NoneType, _],
    out_info: MutPointer[GhosttyKittyGraphicsPlacementRenderInfo, _],
) -> GhosttyResult:
    """Get all of the current placement's geometry in one call.

    Args:
        iterator: The iterator, moved to a placement.
        image: The placement's image.
        terminal: The terminal.
        out_info: Receives the geometry. Its `size` must be set.

    Returns:
        The result code.
    """
    return ghostty()._fn_ghostty_kitty_graphics_placement_render_info(iterator, image, terminal, out_info)
