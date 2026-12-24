"""Draw a terminal frame from a render state, and turn mouse clicks into input for the program."""

from libghostty_mojo import MouseEncoder, MouseEvent, RenderState, Terminal
from libghostty_mojo.ghostty.mouse import (
    GHOSTTY_MOUSE_ACTION_RELEASE,
    GHOSTTY_MOUSE_BUTTON_LEFT,
    GhosttyMouseEncoderSize,
)
from libghostty_mojo.ghostty.render import GHOSTTY_RENDER_STATE_DIRTY_FALSE

comptime CELL_W = 10
comptime CELL_H = 20


def draw(mut state: RenderState) raises:
    """Print each row that needs a redraw, marking where the foreground color changes."""
    if state.dirty() == GHOSTTY_RENDER_STATE_DIRTY_FALSE:
        print("(nothing to redraw)")
        return
    var rows = state.row_iterator()
    while True:
        var y = rows.next_dirty()
        if not y:
            break
        var line = String()
        var color = String("default")
        var cells = rows.cells()
        while cells.next():
            var fg = cells.foreground_color()
            var cell_color = String(fg.value()) if fg else String("default")
            if cell_color != color:
                line += String(t"{{{cell_color}}}")
                color = cell_color
            var text = cells.text()
            line += text if text.byte_length() > 0 else " "
        print(y.value(), "|", line)
    var cursor = state.cursor()
    print("cursor at", cursor.viewport_x, cursor.viewport_y)


def main() raises:
    var term = Terminal(cols=24, rows=3)
    var state = RenderState()

    # A program draws a two-button menu and turns on SGR mouse reporting.
    term.write("Pick one:\r\n \x1b[32m[ OK ]\x1b[0m  \x1b[31m[Quit]\x1b[0m")
    term.write("\x1b[?1000h\x1b[?1006h")

    print("--- first frame ---")
    state.update(term)
    draw(state)
    state.clean()

    print("--- second frame: no changes ---")
    state.update(term)
    draw(state)

    # The user clicks [Quit]: column 11, row 1 (0-based), in a 24x3 cell window.
    var encoder = MouseEncoder()
    encoder.set_from_terminal(term)  # Picks up the modes the program enabled.
    encoder.set_size(GhosttyMouseEncoderSize.of(24 * CELL_W, 3 * CELL_H, CELL_W, CELL_H))

    var click = MouseEvent()
    click.set_button(GHOSTTY_MOUSE_BUTTON_LEFT)
    click.set_position(Float32(11 * CELL_W + 4), Float32(1 * CELL_H + 4))
    print("--- bytes to send to the program ---")
    print("press:  ", repr(encoder.encode(click)))
    click.set_action(GHOSTTY_MOUSE_ACTION_RELEASE)
    print("release:", repr(encoder.encode(click)))
