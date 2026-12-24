"""The loaded library's C type manifest: struct layouts, enum values and getter key types.

The bindings are written against one version of libghostty-vt but load
whatever library is installed. Call `check_layouts` once at startup to
confirm every struct the bindings pass to C has the size and alignment the
loaded library expects.
"""

from std.sys import align_of, size_of

from libghostty_mojo.ghostty.types import ghostty_type_json
from libghostty_mojo.ghostty.color import (
    GhosttyColorPaletteMask,
    GhosttyColorX11Entry,
)
from libghostty_mojo.ghostty.effects import (
    GhosttyClipboardContent,
    GhosttyClipboardRead,
    GhosttyClipboardReadReply,
    GhosttyClipboardWrite,
    GhosttyClipboardWriteReply,
    GhosttyMimeReader,
    GhosttyPaste,
    GhosttySizeReportSize,
    GhosttyTerminalDesktopNotification,
    GhosttyTerminalProgramStatus,
    GhosttyTerminalProgressReport,
    GhosttyTerminalResizeWindow,
    GhosttyTerminalSemanticPrompt,
    GhosttyTerminalUnknownSequence,
    GhosttyWriter,
)
from libghostty_mojo.ghostty.kitty_graphics import (
    GhosttyKittyGraphicsPlacementRenderInfo,
)
from libghostty_mojo.ghostty.mouse import (
    GhosttyMouseEncoderSize,
    GhosttyMousePosition,
)
from libghostty_mojo.ghostty.render import (
    GhosttyBuffer,
    GhosttyRenderStateCursor,
    GhosttyRenderStateOverscan,
    GhosttyRenderStateRowId,
    GhosttyRenderStateRowSelection,
)
from libghostty_mojo.ghostty.screen import (
    GhosttyCellsView,
    GhosttyGridRef,
    GhosttyPoint,
    GhosttyPointCoordinate,
    GhosttyStyle,
    GhosttyStyleColor,
)
from libghostty_mojo.ghostty.selection import (
    GhosttyCodepoints,
    GhosttySelection,
    GhosttySelectionBuffer,
    GhosttySelectionGestureBehaviors,
    GhosttySelectionGestureGeometry,
    GhosttySurfacePosition,
    GhosttyTerminalSelectLineOptions,
    GhosttyTerminalSelectWordBetweenOptions,
    GhosttyTerminalSelectWordOptions,
)
from libghostty_mojo.ghostty.snapshot import (
    GhosttyReader,
)
from libghostty_mojo.ghostty.sys import (
    GhosttySysImage,
)
from libghostty_mojo.ghostty.terminal import (
    GhosttyTerminalModeConfig,
    GhosttyTerminalScrollViewport,
    GhosttyTerminalScrollbar,
    GhosttyTerminalWriteStop,
)
from libghostty_mojo.ghostty.types import (
    GhosttyAllocatorRecord,
    GhosttyAllocatorVtable,
    GhosttyColorRgb,
    GhosttySgrAttribute,
    GhosttySgrUnknown,
    GhosttyExternalString,
)


def type_manifest() -> StaticString:
    """Get the loaded library's C type manifest as JSON.

    It describes every public type of the build that is loaded: struct
    sizes, alignments and field offsets, enum values, union arms, callback
    signatures, and for each getter or setter key the type its value
    points at. `type_layout` and `field_offset` read common parts of it.

    Returns:
        The JSON text. The library owns it for the life of the process.
    """
    var text = ghostty_type_json().unsafe_bitcast[UInt8]()
    var length = 0
    while text[unsafe_offset=length] != 0:
        length += 1
    return StaticString(
        unsafe_from_utf8=Span[UInt8, StaticString.origin](
            unsafe_ptr=text.unsafe_origin_cast[StaticString.origin](), length=length
        )
    )


@fieldwise_init
struct TypeLayout(ImplicitlyCopyable, Writable):
    """The size and alignment of a C type, from `type_layout`."""

    var kind: String
    """What it is: `struct`, `union`, `packed`, `enum`, `alias`, `opaque` or `callback`."""
    var size: Int
    """Its size in bytes."""
    var align: Int
    """Its alignment in bytes."""


def type_layout(name: StringSpan) raises -> Optional[TypeLayout]:
    """Look up a C type in the loaded library's manifest.

    ```mojo
    from libghostty_mojo import type_layout

    def main() raises:
        print(type_layout("GhosttyStyle").value().size)  # 16
    ```

    Args:
        name: The C type name, such as `"GhosttyStyle"`.

    Returns:
        Its kind, size and alignment, or `None` if the library has no such type.

    Raises:
        Error: If the manifest could not be read.
    """
    var json = type_manifest().as_bytes()
    var entry = _type_entry(json, name)
    if not entry:
        return None
    var start = entry.value()
    var kind = _member(json, start, "kind")
    var size = _member(json, start, "size")
    var align = _member(json, start, "align")
    if not kind or not size or not align:
        raise Error(t"the manifest entry for {name} has no kind, size or align")
    return TypeLayout(_string(json, kind.value()), _int(json, size.value()), _int(json, align.value()))


def field_offset(type_name: StringSpan, field: StringSpan) raises -> Optional[Int]:
    """Look up the byte offset of a struct field in the loaded library's manifest.

    Args:
        type_name: The C struct name, such as `"GhosttyTerminalWriteStop"`.
        field: The field name, such as `"consumed"`.

    Returns:
        The offset, or `None` if the library has no such type or field.

    Raises:
        Error: If the manifest could not be read.
    """
    var json = type_manifest().as_bytes()
    var entry = _type_entry(json, type_name)
    if not entry:
        return None
    var fields = _member(json, entry.value(), "fields")
    if not fields:
        return None
    var member = _member(json, fields.value(), field)
    if not member:
        return None
    var offset = _member(json, member.value(), "offset")
    if not offset:
        return None
    return _int(json, offset.value())


def check_layouts() raises:
    """Check that every C struct these bindings use matches the loaded library.

    Raises:
        Error: Listing each struct whose size or alignment differs, or that
            the library does not have, for example because a different
            version of libghostty-vt is installed than the bindings expect.
    """
    var manifest = type_manifest().as_bytes()
    var mismatches = List[String]()
    _compare[GhosttyAllocatorRecord]("GhosttyAllocator", manifest, mismatches)
    _compare[GhosttyAllocatorVtable]("GhosttyAllocatorVtable", manifest, mismatches)
    _compare[GhosttyBuffer[MutUntrackedOrigin]]("GhosttyBuffer", manifest, mismatches)
    _compare[GhosttyClipboardContent]("GhosttyClipboardContent", manifest, mismatches)
    _compare[GhosttyClipboardRead]("GhosttyClipboardRead", manifest, mismatches)
    _compare[GhosttyClipboardReadReply[MutUntrackedOrigin]]("GhosttyClipboardReadReply", manifest, mismatches)
    _compare[GhosttyClipboardWrite]("GhosttyClipboardWrite", manifest, mismatches)
    _compare[GhosttyClipboardWriteReply]("GhosttyClipboardWriteReply", manifest, mismatches)
    _compare[GhosttyCodepoints[MutUntrackedOrigin]]("GhosttyCodepoints", manifest, mismatches)
    _compare[GhosttyColorPaletteMask]("GhosttyColorPaletteMask", manifest, mismatches)
    _compare[GhosttyCellsView]("GhosttyCellsView", manifest, mismatches)
    _compare[GhosttyColorRgb]("GhosttyColorRgb", manifest, mismatches)
    _compare[GhosttyColorX11Entry]("GhosttyColorX11Entry", manifest, mismatches)
    _compare[GhosttyGridRef]("GhosttyGridRef", manifest, mismatches)
    _compare[GhosttyKittyGraphicsPlacementRenderInfo]("GhosttyKittyGraphicsPlacementRenderInfo", manifest, mismatches)
    _compare[GhosttyMimeReader[MutUntrackedOrigin]]("GhosttyMimeReader", manifest, mismatches)
    _compare[GhosttyMouseEncoderSize]("GhosttyMouseEncoderSize", manifest, mismatches)
    _compare[GhosttyMousePosition]("GhosttyMousePosition", manifest, mismatches)
    _compare[GhosttyPaste[MutUntrackedOrigin]]("GhosttyPaste", manifest, mismatches)
    _compare[GhosttyPoint]("GhosttyPoint", manifest, mismatches)
    _compare[GhosttyPointCoordinate]("GhosttyPointCoordinate", manifest, mismatches)
    _compare[GhosttyReader]("GhosttyReader", manifest, mismatches)
    _compare[GhosttyRenderStateCursor]("GhosttyRenderStateCursor", manifest, mismatches)
    _compare[GhosttyRenderStateOverscan]("GhosttyRenderStateOverscan", manifest, mismatches)
    _compare[GhosttyRenderStateRowId]("GhosttyRenderStateRowId", manifest, mismatches)
    _compare[GhosttyRenderStateRowSelection]("GhosttyRenderStateRowSelection", manifest, mismatches)
    _compare[GhosttySelection]("GhosttySelection", manifest, mismatches)
    _compare[GhosttySelectionBuffer[MutUntrackedOrigin]]("GhosttySelectionBuffer", manifest, mismatches)
    _compare[GhosttySelectionGestureBehaviors]("GhosttySelectionGestureBehaviors", manifest, mismatches)
    _compare[GhosttySelectionGestureGeometry]("GhosttySelectionGestureGeometry", manifest, mismatches)
    _compare[GhosttySgrAttribute]("GhosttySgrAttribute", manifest, mismatches)
    _compare[GhosttySgrUnknown]("GhosttySgrUnknown", manifest, mismatches)
    _compare[GhosttySizeReportSize]("GhosttySizeReportSize", manifest, mismatches)
    _compare[GhosttyExternalString]("GhosttyString", manifest, mismatches)
    _compare[GhosttyStyle]("GhosttyStyle", manifest, mismatches)
    _compare[GhosttyStyleColor]("GhosttyStyleColor", manifest, mismatches)
    _compare[GhosttySurfacePosition]("GhosttySurfacePosition", manifest, mismatches)
    _compare[GhosttySysImage]("GhosttySysImage", manifest, mismatches)
    _compare[GhosttyTerminalDesktopNotification]("GhosttyTerminalDesktopNotification", manifest, mismatches)
    _compare[GhosttyTerminalModeConfig]("GhosttyTerminalModeConfig", manifest, mismatches)
    _compare[GhosttyTerminalProgramStatus]("GhosttyTerminalProgramStatus", manifest, mismatches)
    _compare[GhosttyTerminalProgressReport]("GhosttyTerminalProgressReport", manifest, mismatches)
    _compare[GhosttyTerminalResizeWindow]("GhosttyTerminalResizeWindow", manifest, mismatches)
    _compare[GhosttyTerminalScrollViewport]("GhosttyTerminalScrollViewport", manifest, mismatches)
    _compare[GhosttyTerminalScrollbar]("GhosttyTerminalScrollbar", manifest, mismatches)
    _compare[GhosttyTerminalSelectLineOptions[MutUntrackedOrigin]](
        "GhosttyTerminalSelectLineOptions", manifest, mismatches
    )
    _compare[GhosttyTerminalSelectWordBetweenOptions[MutUntrackedOrigin]](
        "GhosttyTerminalSelectWordBetweenOptions", manifest, mismatches
    )
    _compare[GhosttyTerminalSelectWordOptions[MutUntrackedOrigin]](
        "GhosttyTerminalSelectWordOptions", manifest, mismatches
    )
    _compare[GhosttyTerminalSemanticPrompt]("GhosttyTerminalSemanticPrompt", manifest, mismatches)
    # Mirrors only the start of the C struct, and is only read through library pointers.
    _compare[GhosttyTerminalUnknownSequence]("GhosttyTerminalUnknownSequence", manifest, mismatches, prefix=True)
    _compare[GhosttyTerminalWriteStop]("GhosttyTerminalWriteStop", manifest, mismatches)
    _compare[GhosttyWriter[MutUntrackedOrigin]]("GhosttyWriter", manifest, mismatches)
    if mismatches:
        var message = String("the loaded libghostty-vt lays out these types differently from the bindings:")
        for line in mismatches:
            message += "\n  "
            message += line
        raise Error(message)


def _compare[
    T: AnyType
](name: StaticString, manifest: Span[UInt8, _], mut mismatches: List[String], prefix: Bool = False) raises:
    """Compare one binding struct with the manifest, noting any difference.

    Parameters:
        T: The binding struct.

    Args:
        name: Its C name.
        manifest: The manifest JSON.
        mismatches: Receives a line if it differs.
        prefix: The binding mirrors only the start of the C struct, so it may be smaller.
    """
    var entry = _type_entry(manifest, name)
    if not entry:
        mismatches.append(String(name, ": missing from the library"))
        return
    var size = _int(manifest, _member(manifest, entry.value(), "size").value())
    var align = _int(manifest, _member(manifest, entry.value(), "align").value())
    var size_ok = size_of[T]() <= size if prefix else size_of[T]() == size
    if not size_ok or align != align_of[T]():
        mismatches.append(
            String(
                name,
                ": library has size ",
                size,
                " align ",
                align,
                ", bindings have size ",
                size_of[T](),
                " align ",
                align_of[T](),
            )
        )


# --- A minimal JSON reader: just enough to walk objects and read numbers and plain strings ---


def _skip_space(json: Span[UInt8, _], var i: Int) -> Int:
    """Skip whitespace.

    Args:
        json: The text.
        i: Where to start.

    Returns:
        The index of the next non-space byte.
    """
    while i < len(json) and (
        json[i] == UInt8(ord(" "))
        or json[i] == UInt8(ord("\n"))
        or json[i] == UInt8(ord("\t"))
        or json[i] == UInt8(ord("\r"))
    ):
        i += 1
    return i


def _skip_string(json: Span[UInt8, _], var i: Int) raises -> Int:
    """Skip a string.

    Args:
        json: The text.
        i: The index of its opening quote.

    Returns:
        The index just past its closing quote.

    Raises:
        Error: If the string does not end.
    """
    i += 1
    while i < len(json):
        if json[i] == UInt8(ord("\\")):
            i += 2
            continue
        if json[i] == UInt8(ord('"')):
            return i + 1
        i += 1
    raise Error("type manifest: unterminated string")


def _skip_value(json: Span[UInt8, _], var i: Int) raises -> Int:
    """Skip any value: string, object, array, number or literal.

    Args:
        json: The text.
        i: The index of the value's first byte.

    Returns:
        The index just past it.

    Raises:
        Error: If the value does not end.
    """
    if json[i] == UInt8(ord('"')):
        return _skip_string(json, i)
    if json[i] == UInt8(ord("{")) or json[i] == UInt8(ord("[")):
        var depth = 0
        while i < len(json):
            var byte = json[i]
            if byte == UInt8(ord('"')):
                i = _skip_string(json, i)
                continue
            if byte == UInt8(ord("{")) or byte == UInt8(ord("[")):
                depth += 1
            elif byte == UInt8(ord("}")) or byte == UInt8(ord("]")):
                depth -= 1
                if depth == 0:
                    return i + 1
            i += 1
        raise Error("type manifest: unterminated object")
    while i < len(json) and json[i] != UInt8(ord(",")) and json[i] != UInt8(ord("}")) and json[i] != UInt8(ord("]")):
        i += 1
    return i


def _member(json: Span[UInt8, _], object: Int, key: StringSpan) raises -> Optional[Int]:
    """Find a member of an object.

    Args:
        json: The text.
        object: The index of the object's opening brace.
        key: The member name. Names with escapes are not matched.

    Returns:
        The index of the member's value, or `None` if there is no such member.

    Raises:
        Error: If the text is not well formed.
    """
    if json[object] != UInt8(ord("{")):
        return None
    var want = key.as_bytes()
    var i = _skip_space(json, object + 1)
    while i < len(json) and json[i] != UInt8(ord("}")):
        var name_end = _skip_string(json, i)
        var matches = name_end - i - 2 == len(want)
        if matches:
            for k in range(len(want)):
                if json[i + 1 + k] != want[k]:
                    matches = False
                    break
        i = _skip_space(json, name_end)
        i = _skip_space(json, i + 1)  # The colon.
        if matches:
            return i
        i = _skip_space(json, _skip_value(json, i))
        if i < len(json) and json[i] == UInt8(ord(",")):
            i = _skip_space(json, i + 1)
    return None


def _type_entry(json: Span[UInt8, _], name: StringSpan) raises -> Optional[Int]:
    """Find a type's entry in the manifest.

    Args:
        json: The manifest.
        name: The C type name.

    Returns:
        The index of the entry's opening brace, or `None`.

    Raises:
        Error: If the manifest has no `types` object or is not well formed.
    """
    var types = _member(json, _skip_space(json, 0), "types")
    if not types:
        raise Error("type manifest: no types")
    return _member(json, types.value(), name)


def _int(json: Span[UInt8, _], var i: Int) raises -> Int:
    """Read a non-negative integer.

    Args:
        json: The text.
        i: The index of its first digit.

    Returns:
        The number.

    Raises:
        Error: If there is no digit there.
    """
    if i >= len(json) or json[i] < UInt8(ord("0")) or json[i] > UInt8(ord("9")):
        raise Error("type manifest: expected a number")
    var value = 0
    while i < len(json) and json[i] >= UInt8(ord("0")) and json[i] <= UInt8(ord("9")):
        value = value * 10 + Int(json[i] - UInt8(ord("0")))
        i += 1
    return value


def _string(json: Span[UInt8, _], i: Int) raises -> String:
    """Read a string without escapes.

    Args:
        json: The text.
        i: The index of its opening quote.

    Returns:
        The string.

    Raises:
        Error: If there is no string there.
    """
    if json[i] != UInt8(ord('"')):
        raise Error("type manifest: expected a string")
    var end = _skip_string(json, i)
    return String(unsafe_from_utf8=json[i + 1 : end - 1])
