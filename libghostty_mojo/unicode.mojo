"""Measure text the way the terminal lays it out, without a terminal.

Use these to predict how many cells text will take before you write it, such
as for an IME preedit overlay. `text_width` follows grapheme clustering (mode
2027), Ghostty's recommended setting; pass `grapheme_clustering=False` for a
terminal where the program turned it off.

```mojo
from libghostty_mojo import codepoint_width, text_width

def main():
    print(codepoint_width(0x1F600))              # 2: an emoji is wide.
    print(text_width("héllo"))                   # 5
    print(text_width("👍🏽"))                      # 2: one cluster with its skin tone.
    print(text_width("👍🏽", grapheme_clustering=False))   # 4
```
"""

from std.ffi import c_size_t

from libghostty_mojo._ptr import _Out
from libghostty_mojo.c.api import ghostty_ffi


@fieldwise_init
struct GraphemeCluster(Copyable, Movable, Writable):
    """The first grapheme cluster of a codepoint sequence."""

    var length: Int
    """How many codepoints the cluster has."""
    var width: Int
    """Its width in cells: 0, 1 or 2."""


def codepoint_width(codepoint: UInt32) -> Int:
    """Measure one codepoint with the terminal's width table.

    This ignores cluster rules such as emoji variation selectors; summing it
    over a string matches the terminal only while grapheme clustering (mode
    2027) is off.

    Args:
        codepoint: The codepoint, such as `0x1F600`. Values past U+10FFFF measure 1.

    Returns:
        0 for controls, combining marks and other zero-width codepoints, 2
        for East Asian wide characters, emoji and regional indicators, and 1
        for everything else.
    """
    return Int(ghostty_ffi()[].unicode_codepoint_width(codepoint))


def codepoint_width(codepoint: Codepoint) -> Int:
    """Measure one codepoint with the terminal's width table.

    Args:
        codepoint: The codepoint.

    Returns:
        Its width in cells: 0, 1 or 2. See the `UInt32` overload.
    """
    return codepoint_width(UInt32(codepoint.to_u32()))


def first_grapheme(codepoints: Span[UInt32, _]) -> GraphemeCluster:
    """Find and measure the first grapheme cluster, as the terminal does with mode 2027 on.

    The sequence must hold the whole first cluster or end where the text
    ends: if input arrives in chunks and the cluster runs to the end of the
    chunk, wait for more before trusting the width.

    Args:
        codepoints: The codepoints.

    Returns:
        The cluster's length and width; both 0 for an empty sequence.
    """
    if len(codepoints) == 0:
        return GraphemeCluster(0, 0)
    var width = _Out(UInt8(0))
    var length = ghostty_ffi()[].unicode_grapheme_width(
        codepoints.unsafe_ptr().as_imm().unsafe_origin_cast[ImmUntrackedOrigin](),
        c_size_t(len(codepoints)),
        width.ptr(),
    )
    return GraphemeCluster(Int(length), Int(width.value()))


def text_width(text: StringSpan, grapheme_clustering: Bool = True) -> Int:
    """Measure text in cells, as the terminal would lay it out.

    Args:
        text: The text. Control characters such as newlines have no defined width.
        grapheme_clustering: Whether the terminal has grapheme clustering (mode
            2027) on, so that an emoji with a skin tone or a ZWJ sequence
            takes one wide cell.

    Returns:
        The width in cells.
    """
    var codepoints = List[UInt32]()
    for codepoint in text.codepoints():
        codepoints.append(UInt32(codepoint.to_u32()))
    var total = 0
    if not grapheme_clustering:
        for codepoint in codepoints:
            total += Int(ghostty_ffi()[].unicode_codepoint_width(codepoint))
        return total
    var start = 0
    while start < len(codepoints):
        var cluster = first_grapheme(Span(codepoints)[start:])
        total += cluster.width
        start += cluster.length
    return total
