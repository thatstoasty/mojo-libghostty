"""Kitty graphics: the images a program stores in the terminal, their pixels and placements.

Programs send images with the
[Kitty graphics protocol](https://sw.kovidgoyal.net/kitty/graphics-protocol/).
The terminal inflates zlib payloads and keeps the images in a per-screen
storage. PNG images need a decoder: call `enable_png_decoding` once at
startup, or the library rejects them. `KittyGraphics` reads that storage: each image's size,
format and pixels, and each placement. To draw images, use
`RenderState.image_placements`, which positions every image on screen; this
module is where you get the pixels for each image ID it reports.

Image storage needs the cell size in pixels, so give the terminal one with
`Terminal.resize`.

```mojo
from ghoul import KittyGraphics, Terminal

def main() raises:
    var term = Terminal(cols=80, rows=24)
    term.resize(80, 24, cell_width_px=10, cell_height_px=20)
    # A 1x1 red RGB image with ID 7, shown at the cursor.
    term.write("\\x1b_Ga=T,f=24,s=1,v=1,i=7;/wAA\\x1b\\\\")
    var image = KittyGraphics(term).image(7).value()
    print(image.width(), image.height(), image.pixels().value())   # 1 1 [255, 0, 0]
```

Like grid references, these are snapshots: images, pixels and placements are
only valid until the terminal next changes.
"""

from std.ffi import c_size_t

from ghoul.allocator import CustomAllocator, _handle
from ghoul._ptr import _void
from ghoul.ghostty.kitty_graphics import (
    ghostty_kitty_graphics_get,
    ghostty_kitty_graphics_image,
    ghostty_kitty_graphics_image_get,
    ghostty_kitty_graphics_placement_get,
    ghostty_kitty_graphics_placement_iterator_free,
    ghostty_kitty_graphics_placement_iterator_new,
    ghostty_kitty_graphics_placement_iterator_set,
    ghostty_kitty_graphics_placement_next,
    ghostty_kitty_graphics_placement_rect,
    ghostty_kitty_graphics_placement_render_info,
)
from ghoul.ghostty.terminal import ghostty_terminal_get
from ghoul.ghostty.types import _check
from ghoul.ghostty.kitty_graphics import (
    GHOSTTY_KITTY_GRAPHICS_DATA_GENERATION,
    GHOSTTY_KITTY_GRAPHICS_DATA_PLACEMENT_ITERATOR,
    GHOSTTY_KITTY_GRAPHICS_IMAGE_DATA_COMPRESSION,
    GHOSTTY_KITTY_GRAPHICS_IMAGE_DATA_EXPECTED_LEN,
    GHOSTTY_KITTY_GRAPHICS_IMAGE_DATA_FORMAT,
    GHOSTTY_KITTY_GRAPHICS_IMAGE_DATA_GENERATION,
    GHOSTTY_KITTY_GRAPHICS_IMAGE_DATA_HEIGHT,
    GHOSTTY_KITTY_GRAPHICS_IMAGE_DATA_ID,
    GHOSTTY_KITTY_GRAPHICS_IMAGE_DATA_NUMBER,
    GHOSTTY_KITTY_GRAPHICS_IMAGE_DATA_PIXELS,
    GHOSTTY_KITTY_GRAPHICS_IMAGE_DATA_WIDTH,
    GHOSTTY_KITTY_GRAPHICS_PLACEMENT_DATA_COLUMNS,
    GHOSTTY_KITTY_GRAPHICS_PLACEMENT_DATA_IMAGE_ID,
    GHOSTTY_KITTY_GRAPHICS_PLACEMENT_DATA_IS_VIRTUAL,
    GHOSTTY_KITTY_GRAPHICS_PLACEMENT_DATA_PLACEMENT_ID,
    GHOSTTY_KITTY_GRAPHICS_PLACEMENT_DATA_ROWS,
    GHOSTTY_KITTY_GRAPHICS_PLACEMENT_DATA_SOURCE_HEIGHT,
    GHOSTTY_KITTY_GRAPHICS_PLACEMENT_DATA_SOURCE_WIDTH,
    GHOSTTY_KITTY_GRAPHICS_PLACEMENT_DATA_SOURCE_X,
    GHOSTTY_KITTY_GRAPHICS_PLACEMENT_DATA_SOURCE_Y,
    GHOSTTY_KITTY_GRAPHICS_PLACEMENT_DATA_X_OFFSET,
    GHOSTTY_KITTY_GRAPHICS_PLACEMENT_DATA_Y_OFFSET,
    GHOSTTY_KITTY_GRAPHICS_PLACEMENT_DATA_Z,
    GHOSTTY_KITTY_GRAPHICS_PLACEMENT_ITERATOR_OPT_LAYER,
    GhosttyKittyGraphics,
    GhosttyKittyGraphicsImage,
    GhosttyKittyGraphicsImageData,
    GhosttyKittyGraphicsPlacementData,
    GhosttyKittyGraphicsPlacementIterator,
    GhosttyKittyGraphicsPlacementRenderInfo,
    GhosttyKittyImageCompression,
    GhosttyKittyImageFormat,
)
from ghoul.ghostty.handle import c_bool
from ghoul.ghostty.selection import GhosttySelection
from ghoul.ghostty.terminal import GHOSTTY_TERMINAL_DATA_KITTY_GRAPHICS
from ghoul.ghostty.types import GHOSTTY_NO_VALUE, GhosttyExternalString, MutExternalPointer
from ghoul.selection import Selection
from ghoul.terminal import Terminal


def _storage(terminal: Terminal) raises -> GhosttyKittyGraphics:
    """Get a terminal's image storage handle for its active screen.

    Args:
        terminal: The terminal.

    Returns:
        The handle, valid until the terminal next changes.

    Raises:
        Error: If the library was built without Kitty graphics.
    """
    var out = Optional[GhosttyKittyGraphics](None)
    _check(
        ghostty_terminal_get(terminal.unsafe_ptr(), GHOSTTY_TERMINAL_DATA_KITTY_GRAPHICS, _void(out)),
        "ghostty_terminal_get",
    )
    if not out:
        raise Error("the terminal has no Kitty graphics storage")
    return out.value()


struct KittyGraphics[origin: ImmOrigin](TrivialRegisterPassable):
    """The Kitty graphics images and placements of a terminal's active screen.

    Parameters:
        origin: The origin of the `Terminal`.
    """

    var _terminal: Pointer[Terminal, Self.origin]
    """Keeps the terminal alive while the storage is read."""
    var _ptr: GhosttyKittyGraphics
    """The storage handle."""

    def __init__(out self, ref[Self.origin] terminal: Terminal) raises:
        """Read the image storage of a terminal's active screen.

        Args:
            terminal: The terminal.

        Raises:
            Error: If the library was built without Kitty graphics.
        """
        self._terminal = Pointer(to=terminal)
        self._ptr = _storage(terminal)

    def unsafe_ptr(self) -> Pointer[NoneType, Self.origin]:
        """Get the handle to pass to raw calls.

        The pointer carries the origin of the terminal, so it stays alive until
        the call returns.

        Returns:
            The handle.
        """
        return self._ptr.unsafe_mut_cast[Self.origin.mut]().unsafe_origin_cast[Self.origin]()

    def generation(self) raises -> UInt64:
        """Get a value that changes whenever a program sends, replaces, places or deletes an image.

        It does not change when placements only move by scrolling; use
        `RenderState.image_placements_generation` to know when to redraw.

        Returns:
            The value. 0 means nothing has been stored yet.

        Raises:
            Error: If the read failed.
        """
        var out = UInt64(0)
        _check(
            ghostty_kitty_graphics_get(self._ptr, GHOSTTY_KITTY_GRAPHICS_DATA_GENERATION, _void(out)),
            "ghostty_kitty_graphics_get",
        )
        return out

    def image(self, id: Int) -> Optional[KittyImage[Self.origin]]:
        """Look up an image by its ID.

        Args:
            id: The image ID, as `RenderState` placements and `KittyPlacements` report it.

        Returns:
            The image, or None if there is no image with that ID.
        """
        if id < 0 or id > Int(UInt32.max):
            return None
        var handle = ghostty_kitty_graphics_image(self._ptr, UInt32(id))
        if not handle:
            return None
        return KittyImage[Self.origin](self._terminal, handle.value())

    def placements(self, layers: UInt32 = 0) raises -> KittyPlacements[Self.origin]:
        """Iterate over the stored placements, including virtual ones.

        This is for inspecting the storage. To draw, use
        `RenderState.image_placements`, which positions every placement on
        screen.

        Args:
            layers: Only visit placements in these layers: `|` together
                `GHOSTTY_IMAGE_LAYER_MASK_*` constants. 0 visits all.

        Returns:
            An iterator positioned before the first placement. Call `next` to move onto it.

        Raises:
            Error: If the iterator could not be created or `layers` has an unknown bit.
        """
        return KittyPlacements[Self.origin](self, layers)


struct KittyImage[origin: ImmOrigin](TrivialRegisterPassable):
    """One stored image. Get one with `KittyGraphics.image`.

    Parameters:
        origin: The origin of the `Terminal`.
    """

    var _terminal: Pointer[Terminal, Self.origin]
    """Keeps the terminal alive while the image is read."""
    var _ptr: GhosttyKittyGraphicsImage
    """The image handle."""

    def __init__(out self, terminal: Pointer[Terminal, Self.origin], ptr: GhosttyKittyGraphicsImage):
        """Wrap an image handle.

        Args:
            terminal: The terminal the image is stored in.
            ptr: The image handle.
        """
        self._terminal = terminal
        self._ptr = ptr

    def unsafe_ptr(self) -> Pointer[NoneType, Self.origin]:
        """Get the handle to pass to raw calls.

        The pointer carries the origin of the terminal, so it stays alive until
        the call returns.

        Returns:
            The handle.
        """
        return self._ptr.unsafe_mut_cast[Self.origin.mut]().unsafe_origin_cast[Self.origin]()

    def _get[T: Copyable & Deinitable](self, data: GhosttyKittyGraphicsImageData, initial: T) raises -> Optional[T]:
        """Read one data key.

        Parameters:
            T: The C output type documented for `data`.

        Args:
            data: One of the `GHOSTTY_KITTY_GRAPHICS_IMAGE_DATA_*` constants.
            initial: The value to start from.

        Returns:
            The value, or None if it has none.

        Raises:
            Error: If the read failed.
        """
        var out = initial.copy()
        var code = ghostty_kitty_graphics_image_get(self._ptr, data, _void(out))
        if code == GHOSTTY_NO_VALUE:
            return None
        _check(code, "ghostty_kitty_graphics_image_get")
        return out^

    def _u32(self, data: GhosttyKittyGraphicsImageData) raises -> Int:
        """Read a `uint32_t` key.

        Args:
            data: The data key.

        Returns:
            The value.

        Raises:
            Error: If the read failed.
        """
        return Int(self._get(data, UInt32(0)).or_else(0))

    def id(self) raises -> Int:
        """Get the image ID.

        Returns:
            The ID.

        Raises:
            Error: If the read failed.
        """
        return self._u32(GHOSTTY_KITTY_GRAPHICS_IMAGE_DATA_ID)

    def number(self) raises -> Int:
        """Get the image number a program gave instead of an ID, or 0.

        Returns:
            The number.

        Raises:
            Error: If the read failed.
        """
        return self._u32(GHOSTTY_KITTY_GRAPHICS_IMAGE_DATA_NUMBER)

    def width(self) raises -> Int:
        """Get the width in pixels.

        Returns:
            The width.

        Raises:
            Error: If the read failed.
        """
        return self._u32(GHOSTTY_KITTY_GRAPHICS_IMAGE_DATA_WIDTH)

    def height(self) raises -> Int:
        """Get the height in pixels.

        Returns:
            The height.

        Raises:
            Error: If the read failed.
        """
        return self._u32(GHOSTTY_KITTY_GRAPHICS_IMAGE_DATA_HEIGHT)

    def format(self) raises -> GhosttyKittyImageFormat:
        """Get the pixel format. Decoded PNG images are stored as RGBA.

        Returns:
            One of the `GHOSTTY_KITTY_IMAGE_FORMAT_*` constants other than PNG.

        Raises:
            Error: If the read failed.
        """
        return self._get(GHOSTTY_KITTY_GRAPHICS_IMAGE_DATA_FORMAT, GhosttyKittyImageFormat(0)).or_else(0)

    def compression(self) raises -> GhosttyKittyImageCompression:
        """Get the compression. Stored images are always inflated.

        Returns:
            `GHOSTTY_KITTY_IMAGE_COMPRESSION_NONE`.

        Raises:
            Error: If the read failed.
        """
        return self._get(GHOSTTY_KITTY_GRAPHICS_IMAGE_DATA_COMPRESSION, GhosttyKittyImageCompression(0)).or_else(0)

    def expected_len(self) raises -> Int:
        """Get the size of the pixel data in bytes: width x height x bytes per pixel.

        Known before the pixels arrive.

        Returns:
            The size.

        Raises:
            Error: If the read failed.
        """
        return Int(self._get(GHOSTTY_KITTY_GRAPHICS_IMAGE_DATA_EXPECTED_LEN, c_size_t(0)).or_else(0))

    def generation(self) raises -> UInt64:
        """Get a value that changes whenever the pixels may have changed, including animation frames.

        Use it, with the image ID, as a texture cache key. It is never 0.

        Returns:
            The value.

        Raises:
            Error: If the read failed.
        """
        return self._get(GHOSTTY_KITTY_GRAPHICS_IMAGE_DATA_GENERATION, UInt64(0)).or_else(0)

    def pixels(self) raises -> Optional[List[UInt8]]:
        """Copy the decoded pixels of the current frame, row by row from the top left.

        Returns:
            The pixels in `format()`, or None if they have not arrived yet.

        Raises:
            Error: If the read failed.
        """
        var value = self._get(GHOSTTY_KITTY_GRAPHICS_IMAGE_DATA_PIXELS, GhosttyExternalString.empty())
        if not value:
            return None
        var raw = value.value()
        var pixels = List[UInt8](capacity=Int(raw.len))
        if raw.len > 0:
            pixels.extend(Span(unsafe_ptr=raw.ptr, length=Int(raw.len)))
        return pixels^


@fieldwise_init
struct KittyPlacementGeometry(ImplicitlyCopyable, Movable, Writable):
    """Where and how big a stored placement is drawn. Read it with `KittyPlacements.geometry`."""

    var pixel_width: Int
    """The width to draw the image at, in pixels."""
    var pixel_height: Int
    """The height to draw the image at, in pixels."""
    var columns: Int
    """The number of columns of cells it covers."""
    var rows: Int
    """The number of rows of cells it covers."""
    var viewport_col: Int
    """The column of its top-left cell, 0 at the viewport's left edge. Only meaningful when `visible`."""
    var viewport_row: Int
    """The row of its top-left cell; negative when its top scrolled above the viewport. Only meaningful when `visible`."""
    var visible: Bool
    """Whether any part is in the viewport. Always False for virtual placements and ones relative to them."""
    var source_x: Int
    """The left edge of the part of the image to draw, in image pixels."""
    var source_y: Int
    """The top edge of the part of the image to draw, in image pixels."""
    var source_width: Int
    """The width of the part of the image to draw, in image pixels."""
    var source_height: Int
    """The height of the part of the image to draw, in image pixels."""


struct KittyPlacements[origin: ImmOrigin](Movable):
    """A cursor over the stored placements. Create one with `KittyGraphics.placements`.

    It starts before the first placement: call `next` and read the placement
    while it returns True.

    Parameters:
        origin: The origin of the `Terminal`.
    """

    var _graphics: KittyGraphics[Self.origin]
    """The storage being read."""
    var _ptr: GhosttyKittyGraphicsPlacementIterator
    """The iterator handle."""

    def __init__(out self, graphics: KittyGraphics[Self.origin], layers: UInt32) raises:
        """Create an iterator over a storage's placements.

        Args:
            graphics: The storage.
            layers: A `GHOSTTY_IMAGE_LAYER_MASK_*` mask, or 0 for all layers.

        Raises:
            Error: If the iterator could not be created or the mask is invalid.
        """
        self._graphics = graphics
        self._ptr = ghostty_kitty_graphics_placement_iterator_new(_handle(graphics._terminal[]._allocator))
        if layers != 0:
            var mask = layers
            var code = ghostty_kitty_graphics_placement_iterator_set(
                self._ptr, GHOSTTY_KITTY_GRAPHICS_PLACEMENT_ITERATOR_OPT_LAYER, Optional(_void(mask))
            )
            _check(code, "ghostty_kitty_graphics_placement_iterator_set")
        # C reads the handle through this pointer and fills in the iterator.
        var handle = self._ptr
        _check(
            ghostty_kitty_graphics_get(graphics._ptr, GHOSTTY_KITTY_GRAPHICS_DATA_PLACEMENT_ITERATOR, _void(handle)),
            "ghostty_kitty_graphics_get",
        )

    def __deinit__(deinit self):
        """Free the iterator."""
        ghostty_kitty_graphics_placement_iterator_free(self.unsafe_ptr())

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

    def next(mut self) -> Bool:
        """Move to the next placement.

        Returns:
            True if there is a placement to read, False at the end.
        """
        return ghostty_kitty_graphics_placement_next(self.unsafe_ptr()) != 0

    def _get[T: Copyable & Deinitable](self, data: GhosttyKittyGraphicsPlacementData, initial: T) raises -> T:
        """Read one data key of the current placement.

        Parameters:
            T: The C output type documented for `data`.

        Args:
            data: One of the `GHOSTTY_KITTY_GRAPHICS_PLACEMENT_DATA_*` constants.
            initial: The value to start from.

        Returns:
            The value.

        Raises:
            Error: If the read failed, for example before the first `next`.
        """
        var out = initial.copy()
        _check(
            ghostty_kitty_graphics_placement_get(self.unsafe_ptr(), data, _void(out)),
            "ghostty_kitty_graphics_placement_get",
        )
        return out^

    def _u32(self, data: GhosttyKittyGraphicsPlacementData) raises -> Int:
        """Read a `uint32_t` key of the current placement.

        Args:
            data: The data key.

        Returns:
            The value.

        Raises:
            Error: If the read failed.
        """
        return Int(self._get(data, UInt32(0)))

    def image_id(self) raises -> Int:
        """Get the ID of the placement's image.

        Returns:
            The image ID.

        Raises:
            Error: If the read failed.
        """
        return self._u32(GHOSTTY_KITTY_GRAPHICS_PLACEMENT_DATA_IMAGE_ID)

    def placement_id(self) raises -> Int:
        """Get the placement ID as stored.

        When the program gave none, the storage may number the placement
        itself, while `ImagePlacement.kitty_placement_id` reports 0.

        Returns:
            The placement ID.

        Raises:
            Error: If the read failed.
        """
        return self._u32(GHOSTTY_KITTY_GRAPHICS_PLACEMENT_DATA_PLACEMENT_ID)

    def is_virtual(self) raises -> Bool:
        """Whether this is a virtual placement, shown through Unicode placeholder cells.

        Returns:
            True for a virtual placement.

        Raises:
            Error: If the read failed.
        """
        return self._get(GHOSTTY_KITTY_GRAPHICS_PLACEMENT_DATA_IS_VIRTUAL, c_bool(0)) != 0

    def x_offset(self) raises -> Int:
        """Get the requested offset from the cell's left edge, in pixels.

        Returns:
            The offset.

        Raises:
            Error: If the read failed.
        """
        return self._u32(GHOSTTY_KITTY_GRAPHICS_PLACEMENT_DATA_X_OFFSET)

    def y_offset(self) raises -> Int:
        """Get the requested offset from the cell's top edge, in pixels.

        Returns:
            The offset.

        Raises:
            Error: If the read failed.
        """
        return self._u32(GHOSTTY_KITTY_GRAPHICS_PLACEMENT_DATA_Y_OFFSET)

    def columns(self) raises -> Int:
        """Get the columns the program asked for, or 0 to size from the image.

        Returns:
            The columns.

        Raises:
            Error: If the read failed.
        """
        return self._u32(GHOSTTY_KITTY_GRAPHICS_PLACEMENT_DATA_COLUMNS)

    def rows(self) raises -> Int:
        """Get the rows the program asked for, or 0 to size from the image.

        Returns:
            The rows.

        Raises:
            Error: If the read failed.
        """
        return self._u32(GHOSTTY_KITTY_GRAPHICS_PLACEMENT_DATA_ROWS)

    def z(self) raises -> Int:
        """Get the z-index, which picks the layer and orders images within it.

        Returns:
            The z-index.

        Raises:
            Error: If the read failed.
        """
        return Int(self._get(GHOSTTY_KITTY_GRAPHICS_PLACEMENT_DATA_Z, Int32(0)))

    def requested_source(self) raises -> Tuple[Int, Int, Int, Int]:
        """Get the source rectangle as the program asked for it: 0 width or height means the full image.

        Returns:
            The x, y, width and height in image pixels. See `geometry` for
            the rectangle clamped to the image.

        Raises:
            Error: If the read failed.
        """
        return (
            self._u32(GHOSTTY_KITTY_GRAPHICS_PLACEMENT_DATA_SOURCE_X),
            self._u32(GHOSTTY_KITTY_GRAPHICS_PLACEMENT_DATA_SOURCE_Y),
            self._u32(GHOSTTY_KITTY_GRAPHICS_PLACEMENT_DATA_SOURCE_WIDTH),
            self._u32(GHOSTTY_KITTY_GRAPHICS_PLACEMENT_DATA_SOURCE_HEIGHT),
        )

    def _image(self) raises -> GhosttyKittyGraphicsImage:
        """Look up the current placement's image.

        Returns:
            The image handle.

        Raises:
            Error: If the image is missing.
        """
        var image = self._graphics.image(self.image_id())
        if not image:
            raise Error("the placement's image is not stored")
        return image.value()._ptr

    def geometry(self) raises -> KittyPlacementGeometry:
        """Compute the current placement's size, viewport position and source rectangle.

        Returns:
            The geometry.

        Raises:
            Error: If it could not be computed.
        """
        var info = GhosttyKittyGraphicsPlacementRenderInfo.empty()
        _check(
            ghostty_kitty_graphics_placement_render_info(
                self.unsafe_ptr(), self._image(), self._graphics._terminal[]._ptr, Pointer(to=info)
            ),
            "ghostty_kitty_graphics_placement_render_info",
        )
        var v = info
        return KittyPlacementGeometry(
            Int(v.pixel_width),
            Int(v.pixel_height),
            Int(v.grid_cols),
            Int(v.grid_rows),
            Int(v.viewport_col),
            Int(v.viewport_row),
            v.viewport_visible != 0,
            Int(v.source_x),
            Int(v.source_y),
            Int(v.source_width),
            Int(v.source_height),
        )

    def cells(self) raises -> Optional[Selection[Self.origin]]:
        """Get the cells the current placement covers, as a rectangular selection.

        Returns:
            The rectangle, or None for a virtual placement, which has no fixed cells.

        Raises:
            Error: If it could not be computed.
        """
        var out = GhosttySelection.zero()
        var code = ghostty_kitty_graphics_placement_rect(
            self.unsafe_ptr(), self._image(), self._graphics._terminal[]._ptr, Pointer(to=out)
        )
        if code == GHOSTTY_NO_VALUE:
            return None
        _check(code, "ghostty_kitty_graphics_placement_rect")
        return Selection[Self.origin](self._graphics._terminal, out)
