"""Accept Kitty graphics PNG images by installing the PNG decoder, and route the library's log messages."""

from libghostty_mojo import (
    KittyGraphics,
    LogHandler,
    LogLevel,
    Terminal,
    disable_logging,
    enable_png_decoding,
    set_log_handler,
)

comptime CHECKERBOARD = "iVBORw0KGgoAAAANSUhEUgAAAAIAAAACCAAAAABX3VL4AAAADElEQVR4nGNg+A+EAAYAAf+T0eSJAAAAAElFTkSuQmCC"
"""A 2x2 gray PNG: black, white / white, black."""


struct PrefixedLog(LogHandler):
    """Prints the library's log messages with an app-specific prefix."""

    @staticmethod
    def log(level: LogLevel, scope: StringSpan, message: StringSpan):
        print(t"[ghostty {level}] {scope}: {message}")


def kitty(command: String, payload: String) -> String:
    """Wrap a Kitty graphics command the way a program would send it."""
    return "\x1b_G" + command + ";" + payload + "\x1b\\"


def main() raises:
    set_log_handler[PrefixedLog]()
    var term = Terminal(cols=40, rows=10)
    term.resize(40, 10, cell_width_px=10, cell_height_px=20)

    print("Without a decoder:")
    term.write(kitty("a=T,f=100,i=1", CHECKERBOARD))
    print("  image stored:", Bool(KittyGraphics(term).image(1)))

    enable_png_decoding()
    print("With the decoder:")
    term.write(kitty("a=T,f=100,i=1,q=2", CHECKERBOARD))
    var image = KittyGraphics(term).image(1).value()
    print(t"  image stored: {image.width()}x{image.height()} RGBA {image.pixels().value()}")
    disable_logging()
