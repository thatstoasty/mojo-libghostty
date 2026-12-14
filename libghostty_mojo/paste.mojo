"""Bracketed paste safety checks."""

from std.ffi import c_char, c_size_t

from libghostty_mojo.c.api import ghostty_ffi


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
