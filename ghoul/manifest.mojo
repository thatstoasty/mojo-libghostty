"""The loaded library's C type manifest: struct layouts, enum values and getter key types.

The bindings are written against one version of libghostty-vt but load
whatever library is installed. Call `check_layouts` once at startup to
confirm every struct the bindings pass to C has the size and alignment the
loaded library expects.
"""

from std.sys import align_of, size_of

from emberjson import DocObject, Document, from_json

from ghoul.ghostty.types import ghostty_type_json
from ghoul.ghostty.color import (
    GhosttyColorPaletteMask,
    GhosttyColorX11Entry,
)
from ghoul.ghostty.effects import (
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
    GhosttyTerminalUnknownOscSequence,
    GhosttyTerminalUnknownSequence,
    GhosttyTerminalUnknownStringSequence,
    GhosttyWriter,
)
from ghoul.ghostty.kitty_graphics import (
    GhosttyKittyGraphicsPlacementRenderInfo,
)
from ghoul.ghostty.mouse import (
    GhosttyMouseEncoderSize,
    GhosttyMousePosition,
)
from ghoul.ghostty.render import (
    GhosttyBuffer,
    GhosttyRenderStateCursor,
    GhosttyRenderStateOverscan,
    GhosttyRenderStateRowId,
    GhosttyRenderStateRowSelection,
)
from ghoul.ghostty.screen import (
    GhosttyCellsView,
    GhosttyGridRef,
    GhosttyPoint,
    GhosttyPointCoordinate,
    GhosttyStyle,
    GhosttyStyleColor,
)
from ghoul.ghostty.selection import (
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
from ghoul.ghostty.snapshot import (
    GhosttyReader,
)
from ghoul.ghostty.sys import (
    GhosttySysImage,
)
from ghoul.ghostty.terminal import (
    GhosttyTerminalModeConfig,
    GhosttyTerminalScrollViewport,
    GhosttyTerminalScrollbar,
    GhosttyTerminalWriteStop,
)
from ghoul.ghostty.types import (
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
            unsafe_ptr=text.unsafe_origin_cast[ImmStaticOrigin](), length=length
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
    from ghoul import type_layout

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
    var manifest = from_json[Document](type_manifest())
    var types = _types(manifest)
    if name not in types:
        return None
    var entry = types[name]
    return TypeLayout(entry["kind"].string(), Int(entry["size"].int()), Int(entry["align"].int()))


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
    var manifest = from_json[Document](type_manifest())
    var types = _types(manifest)
    if type_name not in types:
        return None
    var entry = types[type_name].object()
    if "fields" not in entry:
        return None
    var fields = entry["fields"].object()
    if field not in fields:
        return None
    return Int(fields[field]["offset"].int())


def check_layouts() raises:
    """Check that every C struct these bindings use matches the loaded library.

    Raises:
        Error: Listing each struct whose size or alignment differs, or that
            the library does not have, for example because a different
            version of libghostty-vt is installed than the bindings expect.
    """
    var document = from_json[Document](type_manifest())
    var types = _types(document)
    var mismatches = List[String]()
    _compare[GhosttyAllocatorRecord]("GhosttyAllocator", types, mismatches)
    _compare[GhosttyAllocatorVtable]("GhosttyAllocatorVtable", types, mismatches)
    _compare[GhosttyBuffer[MutUntrackedOrigin]]("GhosttyBuffer", types, mismatches)
    _compare[GhosttyClipboardContent]("GhosttyClipboardContent", types, mismatches)
    _compare[GhosttyClipboardRead]("GhosttyClipboardRead", types, mismatches)
    _compare[GhosttyClipboardReadReply[MutUntrackedOrigin]]("GhosttyClipboardReadReply", types, mismatches)
    _compare[GhosttyClipboardWrite]("GhosttyClipboardWrite", types, mismatches)
    _compare[GhosttyClipboardWriteReply]("GhosttyClipboardWriteReply", types, mismatches)
    _compare[GhosttyCodepoints[MutUntrackedOrigin]]("GhosttyCodepoints", types, mismatches)
    _compare[GhosttyColorPaletteMask]("GhosttyColorPaletteMask", types, mismatches)
    _compare[GhosttyCellsView]("GhosttyCellsView", types, mismatches)
    _compare[GhosttyColorRgb]("GhosttyColorRgb", types, mismatches)
    _compare[GhosttyColorX11Entry]("GhosttyColorX11Entry", types, mismatches)
    _compare[GhosttyGridRef]("GhosttyGridRef", types, mismatches)
    _compare[GhosttyKittyGraphicsPlacementRenderInfo]("GhosttyKittyGraphicsPlacementRenderInfo", types, mismatches)
    _compare[GhosttyMimeReader[MutUntrackedOrigin]]("GhosttyMimeReader", types, mismatches)
    _compare[GhosttyMouseEncoderSize]("GhosttyMouseEncoderSize", types, mismatches)
    _compare[GhosttyMousePosition]("GhosttyMousePosition", types, mismatches)
    _compare[GhosttyPaste[MutUntrackedOrigin]]("GhosttyPaste", types, mismatches)
    _compare[GhosttyPoint]("GhosttyPoint", types, mismatches)
    _compare[GhosttyPointCoordinate]("GhosttyPointCoordinate", types, mismatches)
    _compare[GhosttyReader]("GhosttyReader", types, mismatches)
    _compare[GhosttyRenderStateCursor]("GhosttyRenderStateCursor", types, mismatches)
    _compare[GhosttyRenderStateOverscan]("GhosttyRenderStateOverscan", types, mismatches)
    _compare[GhosttyRenderStateRowId]("GhosttyRenderStateRowId", types, mismatches)
    _compare[GhosttyRenderStateRowSelection]("GhosttyRenderStateRowSelection", types, mismatches)
    _compare[GhosttySelection]("GhosttySelection", types, mismatches)
    _compare[GhosttySelectionBuffer[MutUntrackedOrigin]]("GhosttySelectionBuffer", types, mismatches)
    _compare[GhosttySelectionGestureBehaviors]("GhosttySelectionGestureBehaviors", types, mismatches)
    _compare[GhosttySelectionGestureGeometry]("GhosttySelectionGestureGeometry", types, mismatches)
    _compare[GhosttySgrAttribute]("GhosttySgrAttribute", types, mismatches)
    _compare[GhosttySgrUnknown]("GhosttySgrUnknown", types, mismatches)
    _compare[GhosttySizeReportSize]("GhosttySizeReportSize", types, mismatches)
    _compare[GhosttyExternalString]("GhosttyString", types, mismatches)
    _compare[GhosttyStyle]("GhosttyStyle", types, mismatches)
    _compare[GhosttyStyleColor]("GhosttyStyleColor", types, mismatches)
    _compare[GhosttySurfacePosition]("GhosttySurfacePosition", types, mismatches)
    _compare[GhosttySysImage]("GhosttySysImage", types, mismatches)
    _compare[GhosttyTerminalDesktopNotification]("GhosttyTerminalDesktopNotification", types, mismatches)
    _compare[GhosttyTerminalModeConfig]("GhosttyTerminalModeConfig", types, mismatches)
    _compare[GhosttyTerminalProgramStatus]("GhosttyTerminalProgramStatus", types, mismatches)
    _compare[GhosttyTerminalProgressReport]("GhosttyTerminalProgressReport", types, mismatches)
    _compare[GhosttyTerminalResizeWindow]("GhosttyTerminalResizeWindow", types, mismatches)
    _compare[GhosttyTerminalScrollViewport]("GhosttyTerminalScrollViewport", types, mismatches)
    _compare[GhosttyTerminalScrollbar]("GhosttyTerminalScrollbar", types, mismatches)
    _compare[GhosttyTerminalSelectLineOptions[MutUntrackedOrigin]](
        "GhosttyTerminalSelectLineOptions", types, mismatches
    )
    _compare[GhosttyTerminalSelectWordBetweenOptions[MutUntrackedOrigin]](
        "GhosttyTerminalSelectWordBetweenOptions", types, mismatches
    )
    _compare[GhosttyTerminalSelectWordOptions[MutUntrackedOrigin]](
        "GhosttyTerminalSelectWordOptions", types, mismatches
    )
    _compare[GhosttyTerminalSemanticPrompt]("GhosttyTerminalSemanticPrompt", types, mismatches)
    _compare[GhosttyTerminalUnknownOscSequence]("GhosttyTerminalUnknownOscSequence", types, mismatches)
    _compare[GhosttyTerminalUnknownSequence]("GhosttyTerminalUnknownSequence", types, mismatches)
    _compare[GhosttyTerminalUnknownStringSequence]("GhosttyTerminalUnknownStringSequence", types, mismatches)
    _compare[GhosttyTerminalWriteStop]("GhosttyTerminalWriteStop", types, mismatches)
    _compare[GhosttyWriter[MutUntrackedOrigin]]("GhosttyWriter", types, mismatches)
    if mismatches:
        var message = String("the loaded libghostty-vt lays out these types differently from the bindings:")
        for line in mismatches:
            message += "\n  "
            message += line
        raise Error(message)


def _types(manifest: Document) raises -> DocObject[origin_of(manifest)]:
    """Get the manifest's types by name.

    Args:
        manifest: The parsed manifest.

    Returns:
        The `types` object, which borrows the manifest.

    Raises:
        Error: If the manifest has none.
    """
    return manifest.root()["types"].object()


def _compare[T: AnyType](name: StaticString, types: DocObject[_], mut mismatches: List[String]) raises:
    """Compare one binding struct with the manifest, noting any difference.

    Parameters:
        T: The binding struct.

    Args:
        name: Its C name.
        types: The manifest's types.
        mismatches: Receives a line if it differs.

    Raises:
        Error: If the manifest entry has no size or alignment.
    """
    if name not in types:
        mismatches.append(String(name, ": missing from the library"))
        return
    var size = Int(types[name]["size"].int())
    var align = Int(types[name]["align"].int())
    if size != size_of[T]() or align != align_of[T]():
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
