"""Paste safety checks and paste encoding.

To paste into a `Terminal`, which picks bracketed paste or a Kitty paste
event from the program's modes for you, use `Terminal.paste` instead.
"""

from std.ffi import c_char, c_size_t

from libghostty_mojo._ptr import _Out
from libghostty_mojo.c.api import ghostty_ffi
from libghostty_mojo.c.bindings import _check
from libghostty_mojo.c.types import GHOSTTY_OUT_OF_SPACE


def is_paste_safe(data: StringSpan) -> Bool:
    """Check whether pasted data is safe to send to the terminal unbracketed.

    Data is unsafe when it contains something that a shell would act on without
    the user pressing enter, such as a newline.

    Args:
        data: The pasted text.

    Returns:
        True if the data is safe to paste.
    """
    return ghostty_ffi()[].paste_is_safe(
        data.unsafe_ptr().unsafe_bitcast[c_char]().unsafe_origin_cast[ImmUntrackedOrigin](),
        c_size_t(data.byte_length()),
    )


def encode_paste(text: StringSpan, bracketed: Bool) raises -> String:
    """Encode pasted text for writing to the pty.

    Unsafe control bytes (NUL, ESC, DEL and others) become spaces. With
    `bracketed`, the text is wrapped in bracketed-paste markers; without,
    newlines become carriage returns. Check `is_paste_safe` first when not
    bracketed, and ask before pasting unsafe text.

    Args:
        text: The pasted text.
        bracketed: Whether the program has bracketed paste on
            (`GHOSTTY_MODE_BRACKETED_PASTE`).

    Returns:
        The bytes to write to the pty.

    Raises:
        Error: If encoding failed.
    """
    # C rewrites the input in place, so give it a copy.
    var data = List[UInt8](text.as_bytes())
    var buf = List[UInt8](length=len(data) + 16, fill=0)
    while True:
        var written = _Out(c_size_t(0))
        var code = ghostty_ffi()[].paste_encode(
            data.unsafe_ptr().unsafe_bitcast[c_char]().unsafe_origin_cast[MutUntrackedOrigin](),
            c_size_t(len(data)),
            bracketed,
            buf.unsafe_ptr().unsafe_origin_cast[MutUntrackedOrigin](),
            c_size_t(len(buf)),
            written.ptr(),
        )
        if code == GHOSTTY_OUT_OF_SPACE and Int(written.value()) > len(buf):
            buf = List[UInt8](length=Int(written.value()), fill=0)
            continue
        _check(code, "ghostty_paste_encode")
        buf.resize(Int(written.value()), 0)
        _ = data^
        return String(unsafe_from_utf8=buf)
