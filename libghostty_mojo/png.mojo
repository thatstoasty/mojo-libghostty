"""A PNG decoder for Kitty graphics, with zlib loaded at run time for inflation.

`decode_png` turns PNG bytes into 8-bit RGBA pixels. It reads every color
type (gray, RGB, palette, gray with alpha, RGBA) at every bit depth PNG
allows, with `tRNS` transparency and Adam7 interlacing. Ancillary chunks
such as gamma and color profiles are ignored, as most terminals do.

`libghostty_mojo.sys.enable_png_decoding` installs it as the library's
decoder so Kitty graphics accepts PNG images.

zlib comes from `$CONDA_PREFIX/lib` when set, otherwise from the system
(`libz.1.dylib` on macOS, `libz.so.1` on Linux). Set `ZLIB_LIB_PATH` to use
another copy.
"""

from std import os
from std.ffi import OwnedDLHandle, RTLD, c_int
from std.sys import CompilationTarget

from libghostty_mojo._ptr import _Out
from libghostty_mojo.c.raw_bindings import _load_symbol
from libghostty_mojo.c.types import ImmutExternalPointer, MutExternalPointer

comptime DEFAULT_MAX_PNG_BYTES = 256 * 1024 * 1024
"""The default limit on a decoded image's RGBA size: 256 MiB."""

comptime _SIGNATURE_TAIL = "PNG\r\n\x1a\n"
"""The 7 bytes after the 0x89 byte that every PNG file starts with."""

comptime _uncompress = def(
    MutExternalPointer[UInt8], MutExternalPointer[UInt64], ImmutExternalPointer[UInt8], UInt64
) abi("C") thin -> c_int
"""zlib's `uncompress(dest, &dest_len, source, source_len)`."""


@fieldwise_init
struct DecodedImage(Movable):
    """A decoded image: 8-bit RGBA, row by row from the top left, with no row padding."""

    var width: Int
    """Width in pixels."""
    var height: Int
    """Height in pixels."""
    var rgba: List[UInt8]
    """The pixels: `width * height * 4` bytes."""


@fieldwise_init
struct _Header(ImplicitlyCopyable):
    """The fields of an `IHDR` chunk this decoder uses."""

    var width: Int
    """Width in pixels."""
    var height: Int
    """Height in pixels."""
    var depth: Int
    """Bits per sample: 1, 2, 4, 8 or 16."""
    var color_type: Int
    """0 gray, 2 RGB, 3 palette, 4 gray with alpha, 6 RGBA."""
    var interlaced: Bool
    """Whether the image uses Adam7 interlacing."""


def _zlib() raises -> OwnedDLHandle:
    """Load zlib.

    Returns:
        The library handle.

    Raises:
        Error: If no zlib could be loaded.
    """
    var candidates = List[String]()
    var override = os.getenv("ZLIB_LIB_PATH")
    if override != "":
        candidates.append(override)
    var prefix = os.getenv("CONDA_PREFIX")
    comptime if CompilationTarget.is_macos():
        if prefix != "":
            candidates.append(prefix + "/lib/libz.1.dylib")
        candidates.append("libz.1.dylib")
    else:
        if prefix != "":
            candidates.append(prefix + "/lib/libz.so.1")
        candidates.append("libz.so.1")
    for path in candidates:
        try:
            return OwnedDLHandle(path, RTLD.LAZY)
        except:
            pass
    raise Error("could not load zlib; set ZLIB_LIB_PATH to its path")


def _inflate(compressed: List[UInt8], size: Int) raises -> List[UInt8]:
    """Inflate a zlib stream whose inflated size is known.

    Args:
        compressed: The zlib stream.
        size: The exact inflated size.

    Returns:
        The inflated bytes.

    Raises:
        Error: If the stream is corrupt or not exactly `size` bytes inflated.
    """
    var lib = _zlib()
    var uncompress = _load_symbol[_uncompress](lib, "uncompress")
    var inflated = List[UInt8](length=size, fill=0)
    var inflated_len = _Out(UInt64(size))
    var code = uncompress(
        inflated.unsafe_ptr().unsafe_origin_cast[MutUntrackedOrigin](),
        inflated_len.ptr(),
        compressed.unsafe_ptr().as_imm().unsafe_origin_cast[ImmUntrackedOrigin](),
        UInt64(len(compressed)),
    )
    _ = compressed
    _ = lib^
    if code != 0:
        raise Error(t"PNG image data is corrupt (zlib error {code})")
    if Int(inflated_len.value()) != size:
        raise Error("PNG image data is shorter than its header says")
    return inflated^


def _u32(data: Span[UInt8, _], at: Int) -> Int:
    """Read a big-endian 32-bit number.

    Args:
        data: The bytes.
        at: Where the number starts. The caller checks the bounds.

    Returns:
        The number.
    """
    return (Int(data[at]) << 24) | (Int(data[at + 1]) << 16) | (Int(data[at + 2]) << 8) | Int(data[at + 3])


def _channels(color_type: Int) -> Int:
    """Count the samples per pixel of a color type.

    Args:
        color_type: The PNG color type.

    Returns:
        The number of samples, or 0 for an unknown color type.
    """
    if color_type == 0 or color_type == 3:
        return 1
    if color_type == 2:
        return 3
    if color_type == 4:
        return 2
    if color_type == 6:
        return 4
    return 0


def _valid_depth(color_type: Int, depth: Int) -> Bool:
    """Check that a bit depth is allowed for a color type.

    Args:
        color_type: The PNG color type.
        depth: Bits per sample.

    Returns:
        True if PNG allows the combination.
    """
    if color_type == 0:
        return depth == 1 or depth == 2 or depth == 4 or depth == 8 or depth == 16
    if color_type == 3:
        return depth == 1 or depth == 2 or depth == 4 or depth == 8
    return depth == 8 or depth == 16


def _row_bytes(width: Int, bits_per_pixel: Int) -> Int:
    """Count the bytes of one unfiltered scanline.

    Args:
        width: Pixels in the line.
        bits_per_pixel: Bits per pixel.

    Returns:
        The byte count, without the filter byte.
    """
    return (width * bits_per_pixel + 7) // 8


def _passes(header: _Header) -> List[Tuple[Int, Int, Int, Int]]:
    """List the passes as (x start, y start, x step, y step).

    Args:
        header: The image header.

    Returns:
        One pass for a plain image, the seven Adam7 passes for an interlaced one.
    """
    if not header.interlaced:
        return [(0, 0, 1, 1)]
    return [(0, 0, 8, 8), (4, 0, 8, 8), (0, 4, 4, 8), (2, 0, 4, 4), (0, 2, 2, 4), (1, 0, 2, 2), (0, 1, 1, 2)]


def _pass_size(header: _Header, x0: Int, y0: Int, dx: Int, dy: Int) -> Tuple[Int, Int]:
    """Get the size of a pass in pixels.

    Args:
        header: The image header.
        x0: The pass's first column.
        y0: The pass's first row.
        dx: Its column step.
        dy: Its row step.

    Returns:
        The width and height; either may be 0, and then the pass has no data.
    """
    var width = (header.width - x0 + dx - 1) // dx if header.width > x0 else 0
    var height = (header.height - y0 + dy - 1) // dy if header.height > y0 else 0
    return (width, height)


def _paeth(a: Int, b: Int, c: Int) -> Int:
    """Pick the Paeth predictor.

    Args:
        a: The byte to the left.
        b: The byte above.
        c: The byte above and to the left.

    Returns:
        Whichever of a, b and c is closest to a + b - c.
    """
    var p = a + b - c
    var pa = abs(p - a)
    var pb = abs(p - b)
    var pc = abs(p - c)
    if pa <= pb and pa <= pc:
        return a
    if pb <= pc:
        return b
    return c


def _unfilter(mut data: List[UInt8], start: Int, rows: Int, row_bytes: Int, pixel_bytes: Int) raises:
    """Undo the per-line filters of one pass in place.

    Args:
        data: The inflated image data.
        start: Where the pass starts.
        rows: Lines in the pass.
        row_bytes: Bytes per line, without the filter byte.
        pixel_bytes: Bytes per complete pixel, at least 1.

    Raises:
        Error: For an unknown filter type.
    """
    var stride = row_bytes + 1
    for y in range(rows):
        var line = start + y * stride + 1
        var prior = line - stride
        var kind = Int(data[line - 1])
        if kind == 0:
            continue
        for i in range(row_bytes):
            var left = Int(data[line + i - pixel_bytes]) if i >= pixel_bytes else 0
            var up = Int(data[prior + i]) if y > 0 else 0
            var up_left = Int(data[prior + i - pixel_bytes]) if y > 0 and i >= pixel_bytes else 0
            var predicted: Int
            if kind == 1:
                predicted = left
            elif kind == 2:
                predicted = up
            elif kind == 3:
                predicted = (left + up) // 2
            elif kind == 4:
                predicted = _paeth(left, up, up_left)
            else:
                raise Error(t"PNG line uses unknown filter {kind}")
            data[line + i] = UInt8((Int(data[line + i]) + predicted) & 0xFF)


def _sample(data: List[UInt8], line: Int, index: Int, depth: Int) -> Int:
    """Read one sample from an unfiltered line.

    Args:
        data: The image data.
        line: Where the line's samples start.
        index: The sample's index in the line.
        depth: Bits per sample.

    Returns:
        The sample's value, 0 to 2^depth - 1.
    """
    if depth == 8:
        return Int(data[line + index])
    if depth == 16:
        return (Int(data[line + 2 * index]) << 8) | Int(data[line + 2 * index + 1])
    var bit = index * depth
    var byte = Int(data[line + bit // 8])
    var shift = 8 - depth - bit % 8
    return (byte >> shift) & ((1 << depth) - 1)


def _to_8_bits(value: Int, depth: Int) -> UInt8:
    """Scale a sample to 8 bits.

    Args:
        value: The sample.
        depth: Its bits.

    Returns:
        The 8-bit value.
    """
    if depth == 8:
        return UInt8(value)
    if depth == 16:
        return UInt8(value >> 8)
    return UInt8(value * 255 // ((1 << depth) - 1))


def png_size(data: Span[UInt8, _]) raises -> Tuple[Int, Int]:
    """Read a PNG's width and height from its header without decoding it.

    Args:
        data: The PNG file's bytes.

    Returns:
        The width and height in pixels.

    Raises:
        Error: If `data` does not start with a PNG signature and header.
    """
    var header = _read_header(data)
    return (header.width, header.height)


def _read_header(data: Span[UInt8, _]) raises -> _Header:
    """Check the signature and read the `IHDR` chunk.

    Args:
        data: The PNG file's bytes.

    Returns:
        The header.

    Raises:
        Error: If the signature or header is missing or invalid.
    """
    if len(data) < 33:
        raise Error("not a PNG file: too short")
    if data[0] != 0x89 or String(unsafe_from_utf8=data[1:8]) != _SIGNATURE_TAIL:
        raise Error("not a PNG file: bad signature")
    if _u32(data, 8) != 13 or String(unsafe_from_utf8=data[12:16]) != "IHDR":
        raise Error("PNG file does not start with an IHDR chunk")
    var header = _Header(_u32(data, 16), _u32(data, 20), Int(data[24]), Int(data[25]), data[28] == 1)
    if header.width == 0 or header.height == 0 or header.width > 0x7FFFFFFF or header.height > 0x7FFFFFFF:
        raise Error("PNG image has an invalid size")
    if _channels(header.color_type) == 0 or not _valid_depth(header.color_type, header.depth):
        raise Error(t"PNG color type {header.color_type} with bit depth {header.depth} is not valid")
    if data[26] != 0 or data[27] != 0 or data[28] > 1:
        raise Error("PNG image uses an unknown compression, filter or interlace method")
    return header


def decode_png(data: Span[UInt8, _], max_bytes: Int = DEFAULT_MAX_PNG_BYTES) raises -> DecodedImage:
    """Decode a PNG file to 8-bit RGBA.

    Args:
        data: The PNG file's bytes.
        max_bytes: Refuse images whose RGBA pixels would take more bytes than this.

    Returns:
        The image.

    Raises:
        Error: If the file is not a valid PNG, is too large, or zlib is missing.
    """
    var header = _read_header(data)
    if header.width * header.height > max_bytes // 4:
        raise Error(t"PNG image is {header.width}x{header.height}, over the {max_bytes} byte limit")

    # Collect the palette, transparency and compressed data.
    var palette = List[UInt8]()
    var transparency = List[UInt8]()
    var compressed = List[UInt8]()
    var at = 8
    while at + 12 <= len(data):
        var length = _u32(data, at)
        var end = at + 12 + length
        if length > 0x7FFFFFFF or end > len(data):
            raise Error("PNG chunk runs past the end of the file")
        var kind = String(unsafe_from_utf8=data[at + 4 : at + 8])
        var body = data[at + 8 : at + 8 + length]
        if kind == "PLTE":
            palette = List[UInt8](body)
        elif kind == "tRNS":
            transparency = List[UInt8](body)
        elif kind == "IDAT":
            compressed.extend(body)
        elif kind == "IEND":
            break
        at = end
    if header.color_type == 3 and len(palette) == 0:
        raise Error("palette PNG image has no PLTE chunk")

    # Inflate every pass at once: their sizes follow from the header.
    var channels = _channels(header.color_type)
    var bits_per_pixel = channels * header.depth
    var pixel_bytes = max(1, bits_per_pixel // 8)
    var passes = _passes(header)
    var size = 0
    for p in passes:
        var pass_size = _pass_size(header, p[0], p[1], p[2], p[3])
        if pass_size[0] > 0 and pass_size[1] > 0:
            size += pass_size[1] * (_row_bytes(pass_size[0], bits_per_pixel) + 1)
    var raw = _inflate(compressed, size)

    var rgba = List[UInt8](length=header.width * header.height * 4, fill=0)
    var start = 0
    for p in passes:
        var pass_size = _pass_size(header, p[0], p[1], p[2], p[3])
        var width = pass_size[0]
        var rows = pass_size[1]
        if width == 0 or rows == 0:
            continue
        var row_bytes = _row_bytes(width, bits_per_pixel)
        _unfilter(raw, start, rows, row_bytes, pixel_bytes)
        for y in range(rows):
            var line = start + y * (row_bytes + 1) + 1
            for x in range(width):
                var at = ((p[1] + y * p[3]) * header.width + p[0] + x * p[2]) * 4
                _write_pixel(rgba, at, raw, line, x, header, palette, transparency)
        start += rows * (row_bytes + 1)
    return DecodedImage(header.width, header.height, rgba^)


def _write_pixel(
    mut rgba: List[UInt8],
    at: Int,
    raw: List[UInt8],
    line: Int,
    x: Int,
    header: _Header,
    palette: List[UInt8],
    transparency: List[UInt8],
) raises:
    """Convert one pixel to RGBA.

    Args:
        rgba: The output pixels.
        at: Where the pixel goes in `rgba`.
        raw: The unfiltered image data.
        line: Where the pixel's line starts in `raw`.
        x: The pixel's index in the line.
        header: The image header.
        palette: The `PLTE` chunk.
        transparency: The `tRNS` chunk.

    Raises:
        Error: For a palette index past the palette's end.
    """
    var depth = header.depth
    var r: UInt8
    var g: UInt8
    var b: UInt8
    var a: UInt8 = 255
    if header.color_type == 0:
        var value = _sample(raw, line, x, depth)
        r = _to_8_bits(value, depth)
        g = r
        b = r
        if len(transparency) >= 2 and value == (Int(transparency[0]) << 8 | Int(transparency[1])):
            a = 0
    elif header.color_type == 2:
        var red = _sample(raw, line, 3 * x, depth)
        var green = _sample(raw, line, 3 * x + 1, depth)
        var blue = _sample(raw, line, 3 * x + 2, depth)
        r = _to_8_bits(red, depth)
        g = _to_8_bits(green, depth)
        b = _to_8_bits(blue, depth)
        if (
            len(transparency) >= 6
            and red == (Int(transparency[0]) << 8 | Int(transparency[1]))
            and green == (Int(transparency[2]) << 8 | Int(transparency[3]))
            and blue == (Int(transparency[4]) << 8 | Int(transparency[5]))
        ):
            a = 0
    elif header.color_type == 3:
        var index = _sample(raw, line, x, depth)
        if 3 * index + 2 >= len(palette):
            raise Error(t"PNG pixel uses palette entry {index}, past the palette's end")
        r = palette[3 * index]
        g = palette[3 * index + 1]
        b = palette[3 * index + 2]
        if index < len(transparency):
            a = transparency[index]
    elif header.color_type == 4:
        r = _to_8_bits(_sample(raw, line, 2 * x, depth), depth)
        g = r
        b = r
        a = _to_8_bits(_sample(raw, line, 2 * x + 1, depth), depth)
    else:
        r = _to_8_bits(_sample(raw, line, 4 * x, depth), depth)
        g = _to_8_bits(_sample(raw, line, 4 * x + 1, depth), depth)
        b = _to_8_bits(_sample(raw, line, 4 * x + 2, depth), depth)
        a = _to_8_bits(_sample(raw, line, 4 * x + 3, depth), depth)
    rgba[at] = r
    rgba[at + 1] = g
    rgba[at + 2] = b
    rgba[at + 3] = a
