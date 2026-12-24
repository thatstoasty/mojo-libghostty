"""Unicode width functions from `libghostty-vt`."""

from std.ffi import c_size_t
from libghostty_mojo.ghostty.api import ghostty
from libghostty_mojo.ghostty.types import ImmutExternalPointer, MutExternalPointer


def ghostty_unicode_codepoint_width(codepoint: UInt32) -> UInt8:
    """Measure one codepoint the way the terminal does.

    Args:
        codepoint: The codepoint.

    Returns:
        Its width in cells: 0, 1 or 2.
    """
    return ghostty()._fn_ghostty_unicode_codepoint_width(codepoint)


def ghostty_unicode_grapheme_width(
    codepoints: ImmPointer[UInt32, _],
    count: c_size_t,
    out_width: MutPointer[UInt8, _],
) -> c_size_t:
    """Find and measure the first grapheme cluster, as the terminal does with mode 2027 on.

    Args:
        codepoints: The codepoints.
        count: The number of codepoints.
        out_width: Receives the cluster's width in cells: 0, 1 or 2.

    Returns:
        The number of codepoints in the cluster; 0 only when `count` is 0.
    """
    return ghostty()._fn_ghostty_unicode_grapheme_width(codepoints, count, out_width)
