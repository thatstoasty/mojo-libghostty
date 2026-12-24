"""Draw Kitty graphics images: list placements in drawing order, cache textures, and play an animation."""

from libghostty_mojo import KittyGraphics, RenderState, Terminal
from libghostty_mojo.ghostty.render import (
    GHOSTTY_IMAGE_LAYER_ABOVE_TEXT,
    GHOSTTY_IMAGE_LAYER_BELOW_BACKGROUND,
    GHOSTTY_IMAGE_LAYER_BELOW_TEXT,
)


def kitty(command: String, payload: String = "") -> String:
    """Wrap a Kitty graphics command the way a program would send it."""
    if payload.byte_length() == 0:
        return "\x1b_G" + command + "\x1b\\"
    return "\x1b_G" + command + ";" + payload + "\x1b\\"


def layer_name(layer: Int32) -> String:
    if layer == GHOSTTY_IMAGE_LAYER_BELOW_BACKGROUND:
        return "below background"
    if layer == GHOSTTY_IMAGE_LAYER_BELOW_TEXT:
        return "below text"
    if layer == GHOSTTY_IMAGE_LAYER_ABOVE_TEXT:
        return "above text"
    return "unknown"


struct TextureCache:
    """Stands in for GPU textures: remembers which (image ID, generation) pairs were uploaded."""

    var uploaded: List[String]

    def __init__(out self):
        self.uploaded = []

    def ensure(mut self, terminal: Terminal, image_id: Int, generation: UInt64) raises:
        var key = String(t"{image_id}@{generation}")
        if key in self.uploaded:
            return
        var image = KittyGraphics(terminal).image(image_id).value()
        var pixels = image.pixels()
        if not pixels:
            return  # Still arriving; try again next frame.
        print(t"  upload image {image_id}: {image.width()}x{image.height()}, {len(pixels.value())} bytes")
        self.uploaded.append(key)


def draw_frame(
    mut state: RenderState, terminal: Terminal, mut textures: TextureCache, mut last_generation: UInt64
) raises:
    state.update(terminal)
    var generation = state.image_placements_generation()
    if generation == last_generation:
        print("  placements unchanged")
    last_generation = generation
    for placement in state.image_placements():
        textures.ensure(terminal, placement.image_id, placement.image_generation)
        print(
            t"  draw image {placement.image_id} ({layer_name(placement.layer)}, z {placement.z}) at cell"
            t" {placement.viewport_col},{placement.viewport_row} as {placement.pixel_width}x{placement.pixel_height} px"
        )


def main() raises:
    var term = Terminal(cols=40, rows=10)
    term.resize(40, 10, cell_width_px=10, cell_height_px=20)
    var state = RenderState()
    var textures = TextureCache()
    var last_generation = UInt64(0)

    # A program shows a 4x2 RGB image over 3x1 cells, and a red pixel
    # stretched behind the text as a background.
    term.write("$ show-images\r\n")
    term.write(kitty("a=T,f=24,s=4,v=2,i=1,c=3,r=1,q=2", "AAECAwQFBgcICQoLDA0ODxAREhMUFRYX"))
    term.write("\x1b[1;1H")  # The background starts at the top-left cell.
    term.write(kitty("a=T,f=24,s=1,v=1,i=2,z=-1073741825,c=40,r=10,C=1,q=2", "/wAA"))
    print("frame 1")
    draw_frame(state, term, textures, last_generation)
    print("frame 2")
    draw_frame(state, term, textures, last_generation)

    # Image 2 becomes a two-frame animation, red then green, 100 ms each.
    term.write(kitty("a=f,f=24,s=1,v=1,i=2,z=100,q=2", "AP8A"))
    term.write(kitty("a=a,i=2,r=1,z=100,q=2"))
    term.write(kitty("a=a,i=2,s=3,q=2"))
    for now_ms in [0, 100, 200]:
        var next_ms = term.tick_kitty_animations(now_ms)
        print(t"frame at {now_ms} ms, next due at {next_ms.value()} ms")
        draw_frame(state, term, textures, last_generation)
