"""Encoders for the reports a terminal sends to the program: focus, size, mode and color scheme.

A `Terminal` with effects answers most queries itself (see
`libghostty_mojo.effects`); these encoders are for sending a report on your
own, such as a focus event when your window gains focus or a size report
after a resize.
"""

from std.ffi import c_size_t

from libghostty_mojo.ghostty.effects import (
    ghostty_color_scheme_report_encode,
    ghostty_focus_encode,
    ghostty_mode_report_encode,
    ghostty_size_report_encode,
)
from libghostty_mojo.ghostty.types import _check
from libghostty_mojo.ghostty.effects import (
    GHOSTTY_FOCUS_GAINED,
    GHOSTTY_FOCUS_LOST,
    GhosttyColorScheme,
    GhosttyFocusEvent,
    GhosttyModeReportState,
    GhosttySizeReportSize,
    GhosttySizeReportStyle,
)
from libghostty_mojo.ghostty.modes import GhosttyMode
from libghostty_mojo.ghostty.types import GHOSTTY_OUT_OF_SPACE, GhosttyResult


def _finish(code: GhosttyResult, written: c_size_t, mut buf: List[UInt8], what: StaticString) raises -> Bool:
    """Handle the result of one encode attempt.

    Args:
        code: The result code.
        written: The bytes written, or the size needed.
        buf: The buffer. Grown when it was too small, trimmed on success.
        what: The C function name, for the error message.

    Returns:
        True when done, False to retry with the grown buffer.

    Raises:
        Error: If the call failed.
    """
    if code == GHOSTTY_OUT_OF_SPACE and Int(written) > len(buf):
        buf = List[UInt8](length=Int(written), fill=0)
        return False
    _check(code, what)
    buf.resize(Int(written), 0)
    return True


def encode_focus(gained: Bool) raises -> String:
    """Encode a focus report: `CSI I` when focus is gained, `CSI O` when lost.

    Send it only while the program has focus reporting on
    (`GHOSTTY_MODE_FOCUS_EVENT`).

    Args:
        gained: True when your window gained focus, False when it lost it.

    Returns:
        The escape sequence.

    Raises:
        Error: If encoding failed.
    """
    var event = GhosttyFocusEvent(GHOSTTY_FOCUS_GAINED if gained else GHOSTTY_FOCUS_LOST)
    var buf = List[UInt8](length=16, fill=0)
    while True:
        var written = c_size_t(0)
        var code = ghostty_focus_encode(event, buf.unsafe_ptr(), c_size_t(len(buf)), Pointer(to=written))
        if _finish(code, written, buf, "ghostty_focus_encode"):
            return String(unsafe_from_utf8=buf)


def encode_size_report(
    style: GhosttySizeReportStyle, rows: Int, columns: Int, cell_width: Int, cell_height: Int
) raises -> String:
    """Encode a terminal size report.

    Use `GHOSTTY_SIZE_REPORT_MODE_2048` after a resize while the program has
    in-band size reports on (`GHOSTTY_MODE_IN_BAND_SIZE_REPORTS`); the
    `GHOSTTY_SIZE_REPORT_CSI_*_T` styles answer XTWINOPS queries.

    Args:
        style: One of the `GHOSTTY_SIZE_REPORT_*` constants.
        rows: Rows in cells, 0 to 65535.
        columns: Columns in cells, 0 to 65535.
        cell_width: Width of one cell in pixels.
        cell_height: Height of one cell in pixels.

    Returns:
        The escape sequence.

    Raises:
        Error: If a value is out of range or encoding failed.
    """
    if rows < 0 or rows > 65535 or columns < 0 or columns > 65535:
        raise Error(t"size {columns}x{rows} is out of range")
    if cell_width < 0 or cell_height < 0:
        raise Error("cell size must not be negative")
    var size = GhosttySizeReportSize(UInt16(rows), UInt16(columns), UInt32(cell_width), UInt32(cell_height))
    var buf = List[UInt8](length=32, fill=0)
    while True:
        var written = c_size_t(0)
        var code = ghostty_size_report_encode(
            style, Pointer(to=size), buf.unsafe_ptr(), c_size_t(len(buf)), Pointer(to=written)
        )
        if _finish(code, written, buf, "ghostty_size_report_encode"):
            return String(unsafe_from_utf8=buf)


def encode_mode_report(mode: GhosttyMode, state: GhosttyModeReportState) raises -> String:
    """Encode a DECRPM mode report, the answer to a DECRQM mode query.

    Args:
        mode: The mode reported on, such as `GHOSTTY_MODE_BRACKETED_PASTE`.
        state: One of the `GHOSTTY_MODE_REPORT_*` constants.

    Returns:
        The escape sequence.

    Raises:
        Error: If encoding failed.
    """
    var buf = List[UInt8](length=16, fill=0)
    while True:
        var written = c_size_t(0)
        var code = ghostty_mode_report_encode(mode, state, buf.unsafe_ptr(), c_size_t(len(buf)), Pointer(to=written))
        if _finish(code, written, buf, "ghostty_mode_report_encode"):
            return String(unsafe_from_utf8=buf)


def encode_color_scheme_report(scheme: GhosttyColorScheme) raises -> String:
    """Encode a color scheme report.

    Send it when your light/dark appearance changes while the program has
    color scheme reports on (`GHOSTTY_MODE_REPORT_COLOR_SCHEME`).

    Args:
        scheme: `GHOSTTY_COLOR_SCHEME_LIGHT` or `GHOSTTY_COLOR_SCHEME_DARK`.

    Returns:
        The escape sequence.

    Raises:
        Error: If encoding failed.
    """
    var buf = List[UInt8](length=16, fill=0)
    while True:
        var written = c_size_t(0)
        var code = ghostty_color_scheme_report_encode(scheme, buf.unsafe_ptr(), c_size_t(len(buf)), Pointer(to=written))
        if _finish(code, written, buf, "ghostty_color_scheme_report_encode"):
            return String(unsafe_from_utf8=buf)
