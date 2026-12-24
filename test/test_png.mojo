from ghoul.png import decode_png, png_size
from harness import run_suite
from std.testing import TestSuite, assert_equal, assert_raises


comptime FILTERS: List[UInt8] = [137, 80, 78, 71, 13, 10, 26, 10, 0, 0, 0, 13, 73, 72, 68, 82, 0, 0, 0, 5, 0, 0, 0, 5, 8, 6, 0, 0, 0, 141, 111, 38, 229, 0, 0, 0, 45, 73, 68, 65, 84, 120, 156, 99, 96, 96, 102, 248, 175, 193, 204, 240, 45, 128, 153, 225, 109, 5, 51, 195, 147, 5, 204, 12, 183, 25, 217, 77, 25, 254, 105, 48, 112, 127, 71, 198, 76, 236, 70, 12, 255, 217, 141, 184, 129, 88, 23, 249, 204, 191, 0, 0, 0, 45, 73, 68, 65, 84, 12, 136, 21, 129, 88, 231, 63, 51, 95, 26, 67, 157, 132, 164, 216, 111, 9, 73, 25, 32, 86, 4, 98, 245, 223, 44, 96, 149, 12, 64, 149, 12, 64, 149, 12, 64, 149, 12, 58, 255, 1, 44, 42, 30, 141, 200, 70, 88, 216, 0, 0, 0, 0, 73, 69, 78, 68, 174, 66, 96, 130]
"""A 5x5 RGBA image whose rows use filters None, Sub, Up, Average and Paeth, split over two IDAT chunks."""
comptime FILTERS_RGBA: List[UInt8] = [0, 3, 0, 255, 40, 3, 0, 246, 80, 3, 0, 237, 120, 3, 0, 228, 160, 3, 0, 219, 7, 53, 0, 254, 47, 53, 11, 245, 87, 53, 22, 236, 127, 53, 33, 227, 167, 53, 44, 218, 14, 103, 0, 253, 54, 103, 22, 244, 94, 103, 44, 235, 134, 103, 66, 226, 174, 103, 88, 217, 21, 153, 0, 252, 61, 153, 33, 243, 101, 153, 66, 234, 141, 153, 99, 225, 181, 153, 132, 216, 28, 203, 0, 251, 68, 203, 44, 242, 108, 203, 88, 233, 148, 203, 132, 224, 188, 203, 176, 215]
"""The pixels `FILTERS` decodes to."""
comptime INTERLACED: List[UInt8] = [137, 80, 78, 71, 13, 10, 26, 10, 0, 0, 0, 13, 73, 72, 68, 82, 0, 0, 0, 5, 0, 0, 0, 5, 8, 6, 0, 0, 1, 250, 104, 22, 115, 0, 0, 0, 48, 73, 68, 65, 84, 120, 156, 99, 97, 96, 102, 248, 207, 178, 128, 153, 225, 54, 139, 204, 105, 134, 223, 11, 24, 54, 220, 97, 9, 96, 102, 120, 203, 152, 115, 58, 226, 37, 11, 95, 58, 195, 223, 0, 6, 157, 119, 32, 204, 162, 193, 204, 240, 228, 112, 95, 191, 0, 0, 0, 48, 73, 68, 65, 84, 45, 128, 129, 225, 29, 163, 89, 186, 216, 23, 144, 8, 19, 95, 138, 216, 63, 190, 20, 167, 127, 44, 236, 166, 12, 255, 52, 24, 184, 191, 35, 99, 70, 209, 153, 12, 127, 52, 24, 20, 191, 35, 99, 0, 221, 165, 35, 226, 30, 203, 245, 26, 0, 0, 0, 0, 73, 69, 78, 68, 174, 66, 96, 130]
"""The same image as `FILTERS`, Adam7 interlaced."""
comptime INTERLACED_RGBA: List[UInt8] = [0, 3, 0, 255, 40, 3, 0, 246, 80, 3, 0, 237, 120, 3, 0, 228, 160, 3, 0, 219, 7, 53, 0, 254, 47, 53, 11, 245, 87, 53, 22, 236, 127, 53, 33, 227, 167, 53, 44, 218, 14, 103, 0, 253, 54, 103, 22, 244, 94, 103, 44, 235, 134, 103, 66, 226, 174, 103, 88, 217, 21, 153, 0, 252, 61, 153, 33, 243, 101, 153, 66, 234, 141, 153, 99, 225, 181, 153, 132, 216, 28, 203, 0, 251, 68, 203, 44, 242, 108, 203, 88, 233, 148, 203, 132, 224, 188, 203, 176, 215]
"""The pixels `INTERLACED` decodes to."""
comptime RGB16: List[UInt8] = [137, 80, 78, 71, 13, 10, 26, 10, 0, 0, 0, 13, 73, 72, 68, 82, 0, 0, 0, 2, 0, 0, 0, 1, 16, 2, 0, 0, 0, 43, 208, 52, 158, 0, 0, 0, 10, 73, 68, 65, 84, 120, 156, 99, 16, 50, 89, 125, 246, 63, 3, 69, 62, 151, 27, 0, 0, 0, 11, 73, 68, 65, 84, 3, 99, 3, 67, 253, 127, 0, 28, 254, 4, 189, 218, 112, 70, 62, 0, 0, 0, 0, 73, 69, 78, 68, 174, 66, 96, 130]
"""A 2x1 16-bit RGB image."""
comptime RGB16_RGBA: List[UInt8] = [18, 171, 255, 255, 0, 128, 127, 255]
"""The pixels `RGB16` decodes to."""
comptime GRAY4_TRNS: List[UInt8] = [137, 80, 78, 71, 13, 10, 26, 10, 0, 0, 0, 13, 73, 72, 68, 82, 0, 0, 0, 3, 0, 0, 0, 1, 4, 0, 0, 0, 0, 251, 123, 166, 105, 0, 0, 0, 2, 116, 82, 78, 83, 0, 15, 230, 44, 208, 169, 0, 0, 0, 5, 73, 68, 65, 84, 120, 156, 99, 224, 15, 246, 232, 55, 223, 0, 0, 0, 6, 73, 68, 65, 84, 0, 0, 0, 113, 0, 96, 40, 119, 122, 255, 0, 0, 0, 0, 73, 69, 78, 68, 174, 66, 96, 130]
"""A 3x1 4-bit gray image whose white is transparent."""
comptime GRAY4_TRNS_RGBA: List[UInt8] = [0, 0, 0, 255, 255, 255, 255, 0, 85, 85, 85, 255]
"""The pixels `GRAY4_TRNS` decodes to."""
comptime GRAYA16: List[UInt8] = [137, 80, 78, 71, 13, 10, 26, 10, 0, 0, 0, 13, 73, 72, 68, 82, 0, 0, 0, 2, 0, 0, 0, 1, 16, 4, 0, 0, 0, 14, 187, 107, 66, 0, 0, 0, 8, 73, 68, 65, 84, 120, 156, 99, 112, 96, 104, 96, 248, 101, 94, 42, 195, 0, 0, 0, 9, 73, 68, 65, 84, 255, 159, 129, 1, 0, 12, 2, 2, 191, 219, 88, 142, 239, 0, 0, 0, 0, 73, 69, 78, 68, 174, 66, 96, 130]
"""A 2x1 16-bit gray and alpha image."""
comptime GRAYA16_RGBA: List[UInt8] = [64, 64, 64, 128, 255, 255, 255, 0]
"""The pixels `GRAYA16` decodes to."""
comptime PAL1: List[UInt8] = [137, 80, 78, 71, 13, 10, 26, 10, 0, 0, 0, 13, 73, 72, 68, 82, 0, 0, 0, 9, 0, 0, 0, 2, 1, 3, 0, 0, 0, 176, 152, 100, 144, 0, 0, 0, 6, 80, 76, 84, 69, 10, 20, 30, 200, 100, 50, 119, 160, 179, 156, 0, 0, 0, 2, 116, 82, 78, 83, 255, 128, 8, 15, 179, 106, 0, 0, 0, 7, 73, 68, 65, 84, 120, 156, 99, 104, 104, 96, 168, 39, 65, 155, 196, 0, 0, 0, 7, 73, 68, 65, 84, 103, 0, 0, 5, 132, 1, 128, 34, 6, 88, 64, 0, 0, 0, 0, 73, 69, 78, 68, 174, 66, 96, 130]
"""A 9x2 1-bit palette image with a half-transparent second entry."""
comptime PAL1_RGBA: List[UInt8] = [200, 100, 50, 128, 10, 20, 30, 255, 10, 20, 30, 255, 10, 20, 30, 255, 10, 20, 30, 255, 10, 20, 30, 255, 10, 20, 30, 255, 10, 20, 30, 255, 200, 100, 50, 128, 10, 20, 30, 255, 200, 100, 50, 128, 200, 100, 50, 128, 200, 100, 50, 128, 200, 100, 50, 128, 200, 100, 50, 128, 200, 100, 50, 128, 200, 100, 50, 128, 10, 20, 30, 255]
"""The pixels `PAL1` decodes to."""


def check(png: List[UInt8], width: Int, height: Int, rgba: List[UInt8]) raises:
    var image = decode_png(Span(png))
    assert_equal(image.width, width)
    assert_equal(image.height, height)
    assert_equal(image.rgba, rgba)


def test_filters() raises:
    check(materialize[FILTERS](), 5, 5, materialize[FILTERS_RGBA]())


def test_interlaced() raises:
    check(materialize[INTERLACED](), 5, 5, materialize[INTERLACED_RGBA]())


def test_16_bit_keeps_high_bytes() raises:
    check(materialize[RGB16](), 2, 1, materialize[RGB16_RGBA]())
    check(materialize[GRAYA16](), 2, 1, materialize[GRAYA16_RGBA]())


def test_low_bit_depths() raises:
    check(materialize[GRAY4_TRNS](), 3, 1, materialize[GRAY4_TRNS_RGBA]())
    check(materialize[PAL1](), 9, 2, materialize[PAL1_RGBA]())


def test_png_size() raises:
    var size = png_size(Span(materialize[INTERLACED]()))
    assert_equal(size[0], 5)
    assert_equal(size[1], 5)


def test_rejects_bad_files() raises:
    var png = materialize[FILTERS]()
    with assert_raises(contains="signature"):
        _ = decode_png(Span(png)[1:])
    with assert_raises(contains="too short"):
        _ = decode_png(Span(png)[:20])
    with assert_raises(contains="limit"):
        _ = decode_png(Span(png), max_bytes=99)
    # Cut inside the image data.
    with assert_raises():
        _ = decode_png(Span(png)[: len(png) - 30])
    # Height 0: the header's last height byte is at offset 23.
    var corrupt = List[UInt8](Span(materialize[RGB16]()))
    corrupt[23] = 0
    with assert_raises(contains="invalid size"):
        _ = decode_png(Span(corrupt))
    # A bit depth PNG does not allow.
    var bad_filter = materialize[RGB16]()
    bad_filter[24] = 7  # Bit depth 7 is not valid.
    with assert_raises(contains="bit depth"):
        _ = decode_png(Span(bad_filter))


def test_palette_index_past_end() raises:
    # PAL1 with a one-entry palette: index 1 has no color.
    var png = materialize[PAL1]()
    var short = List[UInt8](Span(png)[:33])
    short.extend([0, 0, 0, 3, 80, 76, 84, 69, 10, 20, 30, 0, 0, 0, 0])  # PLTE with one entry; bad CRC is not checked.
    var at = 33 + 12 + 6  # Skip the original PLTE chunk.
    short.extend(Span(png)[at:])
    with assert_raises(contains="palette"):
        _ = decode_png(Span(short))


def main() raises:
    run_suite(TestSuite.discover_tests[__functions_in_module()]())
