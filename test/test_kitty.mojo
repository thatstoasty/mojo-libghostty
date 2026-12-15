from std.ffi import c_size_t
from std.testing import TestSuite, assert_equal, assert_false, assert_raises, assert_true

from libghostty_mojo import (
    KittyGraphics,
    Point,
    RenderState,
    Terminal,
    disable_png_decoding,
    enable_png_decoding,
)
from libghostty_mojo._ptr import _Out
from libghostty_mojo.c.api import ghostty_ffi
from libghostty_mojo.c.kitty_graphics import (
    GHOSTTY_KITTY_GRAPHICS_IMAGE_DATA_HEIGHT,
    GHOSTTY_KITTY_GRAPHICS_IMAGE_DATA_WIDTH,
    GHOSTTY_KITTY_IMAGE_COMPRESSION_NONE,
    GHOSTTY_KITTY_IMAGE_FORMAT_RGB,
    GHOSTTY_KITTY_IMAGE_FORMAT_RGBA,
    GhosttyKittyGraphicsImageData,
)
from libghostty_mojo.c.render import (
    GHOSTTY_IMAGE_LAYER_ABOVE_TEXT,
    GHOSTTY_IMAGE_LAYER_BELOW_BACKGROUND,
    GHOSTTY_IMAGE_LAYER_BELOW_TEXT,
    GHOSTTY_IMAGE_LAYER_MASK_ABOVE_TEXT,
    GHOSTTY_IMAGE_LAYER_MASK_BELOW_TEXT,
    GHOSTTY_IMAGE_PROTOCOL_KITTY,
    GHOSTTY_RENDER_STATE_KITTY_PLACEMENT_KIND_FIXED,
)
from libghostty_mojo.c.types import MutExternalPointer

comptime RED_RGB = "/wAA"
"""One red RGB pixel."""
comptime GREEN_RGB = "AP8A"
"""One green RGB pixel."""
comptime PNG_2X1 = "iVBORw0KGgoAAAANSUhEUgAAAAIAAAABCAYAAAD0In+KAAAAEUlEQVR4nGNgZGL+z8LK1gAABdcBlfp2Z3UAAAAASUVORK5CYII="
"""A 2x1 RGBA PNG: (1, 2, 3, 255) then (4, 5, 6, 128)."""
comptime ZLIB_RGB_2X1 = "eJzjEpHTMLIBAAI2ANM="
"""Zlib-compressed RGB pixels (10, 20, 30) and (40, 50, 60)."""
comptime RGB_4X2 = "AAECAwQFBgcICQoLDA0ODxAREhMUFRYX"
"""A 4x2 RGB image whose bytes are 0 to 23."""


def kitty(command: String, payload: String = "") -> String:
    """Wrap a Kitty graphics command in its APC escape sequence."""
    if payload.byte_length() == 0:
        return "\x1b_G" + command + "\x1b\\"
    return "\x1b_G" + command + ";" + payload + "\x1b\\"


def new_terminal() raises -> Terminal:
    var term = Terminal(cols=20, rows=5)
    term.resize(20, 5, cell_width_px=10, cell_height_px=20)
    return term^


def test_empty_storage() raises -> None:
    var term = new_terminal()
    var graphics = KittyGraphics(term)
    assert_equal(graphics.generation(), 0)
    assert_false(graphics.image(1))
    var placements = graphics.placements()
    assert_false(placements.next())


def test_rgb_image() raises -> None:
    var term = new_terminal()
    term.write(kitty("a=t,f=24,s=1,v=1,i=7,q=2", RED_RGB))
    var image = KittyGraphics(term).image(7).value()
    assert_equal(image.id(), 7)
    assert_equal(image.width(), 1)
    assert_equal(image.height(), 1)
    assert_equal(image.format(), GHOSTTY_KITTY_IMAGE_FORMAT_RGB)
    assert_equal(image.compression(), GHOSTTY_KITTY_IMAGE_COMPRESSION_NONE)
    assert_equal(image.expected_len(), 3)
    assert_true(image.generation() != 0)
    var pixels = image.pixels()
    assert_equal(pixels.value(), [UInt8(255), 0, 0])


def test_png_needs_a_decoder() raises -> None:
    var term = new_terminal()
    disable_png_decoding()
    term.write(kitty("a=t,f=100,i=1,q=2", PNG_2X1))
    assert_false(KittyGraphics(term).image(1))

    enable_png_decoding()
    term.write(kitty("a=t,f=100,i=2,q=2", PNG_2X1))
    disable_png_decoding()
    var image = KittyGraphics(term).image(2).value()
    assert_equal(image.width(), 2)
    assert_equal(image.height(), 1)
    assert_equal(image.format(), GHOSTTY_KITTY_IMAGE_FORMAT_RGBA)
    assert_equal(image.pixels().value(), [1, 2, 3, 255, 4, 5, 6, 128])


def test_zlib_payload_is_inflated() raises -> None:
    var term = new_terminal()
    term.write(kitty("a=t,f=24,o=z,s=2,v=1,i=3,q=2", ZLIB_RGB_2X1))
    var image = KittyGraphics(term).image(3).value()
    assert_equal(image.compression(), GHOSTTY_KITTY_IMAGE_COMPRESSION_NONE)
    var pixels = image.pixels()
    assert_equal(pixels.value(), [UInt8(10), 20, 30, 40, 50, 60])


def test_image_number() raises -> None:
    var term = new_terminal()
    term.write(kitty("a=t,f=24,s=1,v=1,I=42,q=2", RED_RGB))
    var placements = KittyGraphics(term).placements()
    assert_false(placements.next())  # Transmit only: no placement.
    # The terminal picks the ID; look the image up by scanning a few IDs.
    var found = False
    for id in range(1, 100):
        var image = KittyGraphics(term).image(id)
        if image and image.value().number() == 42:
            found = True
    assert_true(found)


def test_generation_tracks_changes() raises -> None:
    var term = new_terminal()
    term.write(kitty("a=t,f=24,s=1,v=1,i=1,q=2", RED_RGB))
    var first = KittyGraphics(term).generation()
    assert_true(first != 0)
    var image_generation = KittyGraphics(term).image(1).value().generation()
    term.write(kitty("a=t,f=24,s=1,v=1,i=1,q=2", GREEN_RGB))  # Replace it.
    assert_true(KittyGraphics(term).generation() != first)
    assert_true(KittyGraphics(term).image(1).value().generation() != image_generation)


def test_delete_all() raises -> None:
    var term = new_terminal()
    term.write(kitty("a=T,f=24,s=1,v=1,i=1,q=2", RED_RGB))
    term.write(kitty("a=d,d=A,q=2"))
    assert_false(KittyGraphics(term).image(1))


def test_placement_fields() raises -> None:
    var term = new_terminal()
    term.write("\x1b[2;4H")  # Row 1, column 3.
    term.write(kitty("a=T,f=24,s=4,v=2,i=5,p=9,z=3,c=2,r=1,X=2,Y=3,x=1,y=0,w=2,h=2,C=1,q=2", RGB_4X2))
    var placements = KittyGraphics(term).placements()
    assert_true(placements.next())
    assert_equal(placements.image_id(), 5)
    assert_equal(placements.placement_id(), 9)
    assert_false(placements.is_virtual())
    assert_equal(placements.z(), 3)
    assert_equal(placements.columns(), 2)
    assert_equal(placements.rows(), 1)
    assert_equal(placements.x_offset(), 2)
    assert_equal(placements.y_offset(), 3)
    var source = placements.requested_source()
    assert_equal(source[0], 1)
    assert_equal(source[2], 2)
    var geometry = placements.geometry()
    assert_equal(geometry.columns, 2)
    assert_equal(geometry.rows, 1)
    # Two 10x20 cells, less the 2 px and 3 px offset into the first cell.
    assert_equal(geometry.pixel_width, 18)
    assert_equal(geometry.pixel_height, 17)
    assert_true(geometry.visible)
    assert_equal(geometry.viewport_col, 3)
    assert_equal(geometry.viewport_row, 1)
    assert_equal(geometry.source_x, 1)
    assert_equal(geometry.source_width, 2)
    var cells = placements.cells().value()
    assert_equal(cells.start().point().value().x, 3)
    assert_equal(cells.end().point().value().x, 4)
    assert_true(cells.is_rectangle())
    assert_false(placements.next())


def test_placements_layer_filter() raises -> None:
    var term = new_terminal()
    term.write(kitty("a=T,f=24,s=1,v=1,i=1,z=-5,C=1,q=2", RED_RGB))
    term.write(kitty("a=T,f=24,s=1,v=1,i=2,z=5,C=1,q=2", GREEN_RGB))
    var above = KittyGraphics(term).placements(GHOSTTY_IMAGE_LAYER_MASK_ABOVE_TEXT)
    assert_true(above.next())
    assert_equal(above.image_id(), 2)
    assert_false(above.next())
    var both = KittyGraphics(term).placements(GHOSTTY_IMAGE_LAYER_MASK_ABOVE_TEXT | GHOSTTY_IMAGE_LAYER_MASK_BELOW_TEXT)
    var count = 0
    while both.next():
        count += 1
    assert_equal(count, 2)
    with assert_raises():
        _ = KittyGraphics(term).placements(8)  # No such layer.


def test_render_state_lists_images_in_drawing_order() raises -> None:
    var term = new_terminal()
    term.write(kitty("a=T,f=24,s=1,v=1,i=1,z=5,C=1,q=2", RED_RGB))
    term.write(kitty("a=T,f=24,s=1,v=1,i=2,z=-5,C=1,q=2", GREEN_RGB))
    term.write(kitty("a=T,f=24,s=1,v=1,i=3,z=-1073741825,C=1,q=2", RED_RGB))
    var state = RenderState()
    state.update(term)
    var placements = state.image_placements()
    assert_equal(len(placements), 3)
    assert_equal(placements[0].image_id, 3)
    assert_equal(placements[0].layer, GHOSTTY_IMAGE_LAYER_BELOW_BACKGROUND)
    assert_equal(placements[1].image_id, 2)
    assert_equal(placements[1].layer, GHOSTTY_IMAGE_LAYER_BELOW_TEXT)
    assert_equal(placements[2].image_id, 1)
    assert_equal(placements[2].layer, GHOSTTY_IMAGE_LAYER_ABOVE_TEXT)


def test_render_state_placement_geometry() raises -> None:
    var term = new_terminal()
    term.write("\x1b[3;5H")  # Row 2, column 4.
    term.write(kitty("a=T,f=24,s=4,v=2,i=4,p=6,c=3,r=2,x=1,w=2,C=1,q=2", RGB_4X2))
    var state = RenderState()
    state.update(term)
    var placements = state.image_placements()
    assert_equal(len(placements), 1)
    var placement = placements[0]
    assert_equal(placement.protocol, GHOSTTY_IMAGE_PROTOCOL_KITTY)
    assert_equal(placement.image_id, 4)
    assert_equal(placement.image_generation, KittyGraphics(term).image(4).value().generation())
    assert_equal(placement.viewport_col, 4)
    assert_equal(placement.viewport_row, 2)
    assert_equal(placement.grid_cols, 3)
    assert_equal(placement.grid_rows, 2)
    assert_equal(placement.pixel_width, 30)
    assert_equal(placement.pixel_height, 40)
    assert_equal(placement.source_x, 1)
    assert_equal(placement.source_width, 2)
    assert_equal(placement.source_height, 2)
    assert_equal(placement.kitty_placement_id, 6)
    assert_equal(placement.kitty_kind.value(), GHOSTTY_RENDER_STATE_KITTY_PLACEMENT_KIND_FIXED)


def test_render_state_placements_generation() raises -> None:
    var term = new_terminal()
    var state = RenderState()
    state.update(term)
    var empty = state.image_placements_generation()
    term.write(kitty("a=T,f=24,s=1,v=1,i=1,C=1,q=2", RED_RGB))
    state.update(term)
    var shown = state.image_placements_generation()
    assert_true(shown != empty)
    state.update(term)
    assert_equal(state.image_placements_generation(), shown)
    term.write("\r\n\r\n\r\n\r\n\r\n")  # Scroll the image off screen.
    state.update(term)
    assert_true(state.image_placements_generation() != shown)
    assert_equal(len(state.image_placements()), 0)


def test_image_iterator() raises -> None:
    var term = new_terminal()
    term.write(kitty("a=T,f=24,s=1,v=1,i=1,C=1,q=2", RED_RGB))
    var state = RenderState()
    state.update(term)
    var images = state.image_iterator()
    assert_true(images.next())
    assert_equal(images.placement().image_id, 1)
    assert_false(images.next())


def test_animation_tick() raises -> None:
    var term = new_terminal()
    assert_false(term.tick_kitty_animations(0))  # Nothing is playing.
    term.write(kitty("a=T,f=24,s=1,v=1,i=1,q=2", RED_RGB))
    term.write(kitty("a=f,f=24,s=1,v=1,i=1,z=100,q=2", GREEN_RGB))  # Frame 2, 100 ms.
    term.write(kitty("a=a,i=1,r=1,z=100,q=2"))  # Frame 1 also lasts 100 ms.
    term.write(kitty("a=a,i=1,s=3,q=2"))  # Play in a loop.
    assert_equal(term.tick_kitty_animations(0).value(), 100)
    var first = KittyGraphics(term).image(1).value().pixels()
    assert_equal(first.value(), [UInt8(255), 0, 0, 255])
    assert_equal(term.tick_kitty_animations(100).value(), 200)
    var second = KittyGraphics(term).image(1).value().pixels()
    assert_equal(second.value(), [UInt8(0), 255, 0, 255])
    with assert_raises():
        _ = term.tick_kitty_animations(-1)


def test_storage_settings() raises -> None:
    var term = new_terminal()
    assert_equal(term.kitty_image_storage_limit(), 10_000_000)
    assert_false(term.kitty_file_medium())
    assert_false(term.kitty_shared_memory_medium())
    assert_false(term.kitty_temp_file_directory())
    term.set_kitty_image_storage_limit(1000)
    term.set_kitty_file_medium(True)
    term.set_kitty_shared_memory_medium(True)
    term.set_kitty_temp_file_directory(String("/tmp"))
    assert_equal(term.kitty_image_storage_limit(), 1000)
    assert_true(term.kitty_file_medium())
    assert_true(term.kitty_shared_memory_medium())
    assert_equal(term.kitty_temp_file_directory().value(), "/tmp")
    term.set_kitty_image_storage_limit(None)
    term.set_kitty_temp_file_directory(None)
    assert_equal(term.kitty_image_storage_limit(), 10_000_000)
    assert_false(term.kitty_temp_file_directory())


def test_storage_limit_zero_turns_images_off() raises -> None:
    var term = new_terminal()
    term.set_kitty_image_storage_limit(0)
    term.write(kitty("a=t,f=24,s=1,v=1,i=1,q=2", RED_RGB))
    assert_false(KittyGraphics(term).image(1))


def test_command_size_limit() raises -> None:
    var term = new_terminal()
    term.set_kitty_max_command_bytes(8)
    term.write(kitty("a=t,f=24,s=4,v=2,i=1,q=2", RGB_4X2))
    assert_false(KittyGraphics(term).image(1))
    term.set_kitty_max_command_bytes(None)
    term.write(kitty("a=t,f=24,s=4,v=2,i=1,q=2", RGB_4X2))
    assert_true(KittyGraphics(term).image(1))


def test_image_get_multi() raises -> None:
    var term = new_terminal()
    term.write(kitty("a=t,f=24,s=4,v=2,i=1,q=2", RGB_4X2))
    var image = KittyGraphics(term).image(1).value()
    var keys: List[GhosttyKittyGraphicsImageData] = [
        GHOSTTY_KITTY_GRAPHICS_IMAGE_DATA_WIDTH,
        GHOSTTY_KITTY_GRAPHICS_IMAGE_DATA_HEIGHT,
    ]
    var slots = List[UInt32](length=2, fill=0)
    var base = slots.unsafe_ptr().unsafe_origin_cast[MutUntrackedOrigin]()
    var values: List[MutExternalPointer[NoneType]] = [
        base.unsafe_bitcast[NoneType](),
        base.unsafe_offset(1).unsafe_bitcast[NoneType](),
    ]
    var written = _Out(c_size_t(0))
    var code = ghostty_ffi()[].kitty_graphics_image_get_multi(
        image._ptr,
        c_size_t(2),
        keys.unsafe_ptr().as_imm().unsafe_origin_cast[ImmUntrackedOrigin](),
        values.unsafe_ptr().unsafe_origin_cast[MutUntrackedOrigin](),
        written.ptr(),
    )
    _ = keys^
    _ = values^
    assert_equal(code, 0)
    assert_equal(written.value(), 2)
    assert_equal(slots[0], 4)
    assert_equal(slots[1], 2)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
