"""C types and constants for the `libghostty-vt` Kitty graphics API.

The enum constants are generated from `ghostty/vt/kitty_graphics.h`
(libghostty-vt 1.1.0). Data keys note their C output type. The image layers
shared with the render state are in `c/render.mojo`.
"""

from std.ffi import c_int, c_size_t

from libghostty_mojo.c.types import MutExternalPointer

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
