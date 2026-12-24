"""Encode key events the way a terminal would send them."""

from libghostty_mojo import KeyEncoder, KeyEvent
from libghostty_mojo.ghostty.keys import (
    GHOSTTY_KEY_A,
    GHOSTTY_KEY_ARROW_LEFT,
    GHOSTTY_KEY_ARROW_UP,
    GHOSTTY_KEY_ENTER,
    GHOSTTY_KEY_ESCAPE,
    GHOSTTY_KEY_F1,
)
from libghostty_mojo.ghostty.types import GHOSTTY_KITTY_KEY_DISAMBIGUATE, GHOSTTY_MODS_CTRL


def show(mut encoder: KeyEncoder, label: String, key: Int32, mods: UInt16 = 0) raises:
    var event = KeyEvent()
    event.set_key(key)
    if mods != 0:
        event.set_mods(mods)
        # Control sequences are derived from the unshifted codepoint, so letters
        # need it set for `ctrl+a` and friends to encode correctly.
        event.set_unshifted_codepoint(97)
    print(label, "->", repr(encoder.encode(event)))


def main() raises:
    var encoder = KeyEncoder()

    print("# default")
    show(encoder, "arrow up", GHOSTTY_KEY_ARROW_UP)
    show(encoder, "arrow left", GHOSTTY_KEY_ARROW_LEFT)
    show(encoder, "enter", GHOSTTY_KEY_ENTER)
    show(encoder, "escape", GHOSTTY_KEY_ESCAPE)
    show(encoder, "f1", GHOSTTY_KEY_F1)
    show(encoder, "ctrl+a", GHOSTTY_KEY_A, GHOSTTY_MODS_CTRL)

    print("\n# cursor keys in application mode")
    var app = KeyEncoder()
    app.set_cursor_key_application(True)
    show(app, "arrow up", GHOSTTY_KEY_ARROW_UP)

    print("\n# kitty keyboard protocol, disambiguate")
    var kitty = KeyEncoder()
    kitty.set_kitty_flags(GHOSTTY_KITTY_KEY_DISAMBIGUATE)
    show(kitty, "escape", GHOSTTY_KEY_ESCAPE)
    show(kitty, "ctrl+a", GHOSTTY_KEY_A, GHOSTTY_MODS_CTRL)
