"""C types and constants for the `libghostty-vt` screen, point, grid reference and style APIs.

The enum constants are generated from `ghostty/vt/screen.h`,
`ghostty/vt/point.h` and `ghostty/vt/style.h` (libghostty-vt 1.1.0).
"""

from std.ffi import c_int, c_size_t

from libghostty_mojo.c.types import GhosttyColorRgb, ImmutExternalPointer, MutExternalPointer

comptime GhosttyCell = UInt64
"""A packed cell value. Read its fields with `ghostty_cell_get`."""
comptime GhosttyRow = UInt64
"""An opaque row value. Read its fields with `ghostty_row_get`."""
comptime GhosttyStyleId = UInt16
"""A style identifier, as read with `GHOSTTY_CELL_DATA_STYLE_ID`."""
comptime GhosttyStyleFlags = UInt16
"""Text attributes and underline style of a `GhosttyStyle`."""
comptime GhosttyTrackedGridRef = MutExternalPointer[NoneType]
"""Opaque handle to a tracked grid reference."""

comptime GhosttyCellContentTag = c_int
"""Type alias for the cell content tag enumeration."""
comptime GhosttyCellWide = c_int
"""Type alias for the cell wide enumeration."""
comptime GhosttyCellSemanticContent = c_int
"""Type alias for the cell semantic content enumeration."""
comptime GhosttyCellData = c_int
"""Type alias for the cell data key enumeration."""
comptime GhosttyRowSemanticPrompt = c_int
"""Type alias for the row semantic prompt enumeration."""
comptime GhosttyRowData = c_int
"""Type alias for the row data key enumeration."""
comptime GhosttyPointTag = c_int
"""Type alias for the point coordinate system enumeration."""
comptime GhosttyStyleColorTag = UInt8
"""Type alias for the style color tag, stored in one byte."""


@fieldwise_init
struct GhosttyCellsView(ImplicitlyCopyable):
    """A borrowed run of packed cell values. Mirrors the 16-byte C `GhosttyCellsView`."""

    var ptr: Optional[ImmutExternalPointer[GhosttyCell]]
    """The first cell, or None when there are none."""
    var len: c_size_t
    """How many cells there are."""

    @staticmethod
    def empty() -> Self:
        """An empty view, for C to fill in.

        Returns:
            The view.
        """
        return Self(None, 0)


@fieldwise_init
struct GhosttyPointCoordinate(Equatable, TrivialRegisterPassable, Writable):
    """A column and row in the terminal grid. Mirrors the C `GhosttyPointCoordinate` (8 bytes)."""

    var x: UInt16
    """Column, from 0."""
    var _pad: UInt16
    """Padding, matching the C layout."""
    var y: UInt32
    """Row, from 0. May exceed a page for the screen and history systems."""

    @staticmethod
    def of(x: UInt16, y: UInt32) -> Self:
        """Build a coordinate.

        Args:
            x: Column.
            y: Row.

        Returns:
            The coordinate.
        """
        return Self(x, 0, y)


@fieldwise_init
struct GhosttyPoint(TrivialRegisterPassable):
    """A point in one of the grid's coordinate systems. Mirrors the C `GhosttyPoint` (24 bytes).

    The C type is a tag followed by a 16-byte union whose only member is a
    `GhosttyPointCoordinate`; the union's padding is spelled out here.
    """

    var tag: GhosttyPointTag
    """One of the `GHOSTTY_POINT_TAG_*` constants."""
    var _pad0: UInt32
    """Padding before the union, matching the C layout."""
    var coordinate: GhosttyPointCoordinate
    """The column and row."""
    var _pad1: UInt64
    """Remaining union bytes, matching the C layout."""

    @staticmethod
    def of(tag: GhosttyPointTag, x: UInt16, y: UInt32) -> Self:
        """Build a point.

        Args:
            tag: One of the `GHOSTTY_POINT_TAG_*` constants.
            x: Column.
            y: Row.

        Returns:
            The point.
        """
        return Self(tag, 0, GhosttyPointCoordinate.of(x, y), 0)


@fieldwise_init
struct GhosttyGridRef(TrivialRegisterPassable):
    """An untracked reference to one cell. Mirrors the C `GhosttyGridRef` (16 bytes).

    Only the library fills these in. A reference is valid until the next call
    that changes the terminal. `x` and `y` locate the cell inside its storage
    page; they are not screen coordinates.
    """

    var node: UInt
    """Address of the storage page holding the cell, or 0 for no cell."""
    var x: UInt16
    """The cell's column within its page."""
    var y: UInt16
    """The cell's row within its page."""
    var _pad: UInt32
    """Tail padding, matching the C layout."""

    @staticmethod
    def zero() -> Self:
        """Build a reference that points at no cell, as C's `{0}` does.

        Returns:
            The empty reference.
        """
        return Self(0, 0, 0, 0)


@fieldwise_init
struct GhosttyStyleColor(Equatable, TrivialRegisterPassable):
    """A style color: unset, a palette index or RGB. Mirrors the C `GhosttyStyleColor` (4 bytes)."""

    var tag: GhosttyStyleColorTag
    """One of the `GHOSTTY_STYLE_COLOR_*` constants."""
    var v0: UInt8
    """First value byte: the palette index, or red."""
    var v1: UInt8
    """Second value byte: green, or 0 for a palette color."""
    var v2: UInt8
    """Third value byte: blue, or 0 for a palette color."""

    def is_set(self) -> Bool:
        """Whether the style chooses a color for this slot.

        Returns:
            False if the terminal's default color applies.
        """
        return self.tag != GHOSTTY_STYLE_COLOR_NONE

    def palette(self) -> Optional[UInt8]:
        """Get the palette index, for a palette color.

        Returns:
            The index, or `None` if this is not a palette color.
        """
        if self.tag != GHOSTTY_STYLE_COLOR_PALETTE:
            return None
        return self.v0

    def rgb(self) -> Optional[GhosttyColorRgb]:
        """Get the color, for a direct RGB color.

        Returns:
            The color, or `None` if this is not an RGB color.
        """
        if self.tag != GHOSTTY_STYLE_COLOR_RGB:
            return None
        return GhosttyColorRgb(self.v0, self.v1, self.v2)


@fieldwise_init
struct GhosttyStyle(Equatable, TrivialRegisterPassable):
    """The complete visual style of a cell. Mirrors the C `GhosttyStyle` (16 bytes).

    The layout is frozen and has no size field. An all-zero style is the
    default style.
    """

    var fg_color: GhosttyStyleColor
    """Foreground (text) color."""
    var bg_color: GhosttyStyleColor
    """Background color."""
    var underline_color: GhosttyStyleColor
    """Underline color."""
    var flags: GhosttyStyleFlags
    """Text attributes and underline style. See the `GHOSTTY_STYLE_FLAG_*` constants."""
    var reserved: UInt16
    """Reserved. Always zero."""

    @staticmethod
    def default() -> Self:
        """Build the default style: no colors and no attributes.

        Returns:
            The all-zero style.
        """
        var none = GhosttyStyleColor(0, 0, 0, 0)
        return Self(none, none, none, 0, 0)

    def is_default(self) -> Bool:
        """Whether no colors are set and no attributes are on.

        Returns:
            True for the default style. Reserved bits are ignored.
        """
        return (
            not self.fg_color.is_set()
            and not self.bg_color.is_set()
            and not self.underline_color.is_set()
            and self.flags == 0
        )

    def has(self, flag: GhosttyStyleFlags) -> Bool:
        """Whether an on/off attribute is set.

        Args:
            flag: One of the `GHOSTTY_STYLE_FLAG_*` constants.

        Returns:
            True if the attribute is on.
        """
        return (self.flags & flag) != 0

    def bold(self) -> Bool:
        """Whether the text is bold.

        Returns:
            True if bold.
        """
        return self.has(GHOSTTY_STYLE_FLAG_BOLD)

    def italic(self) -> Bool:
        """Whether the text is italic.

        Returns:
            True if italic.
        """
        return self.has(GHOSTTY_STYLE_FLAG_ITALIC)

    def faint(self) -> Bool:
        """Whether the text is faint (dim).

        Returns:
            True if faint.
        """
        return self.has(GHOSTTY_STYLE_FLAG_FAINT)

    def blink(self) -> Bool:
        """Whether the text blinks.

        Returns:
            True if blinking.
        """
        return self.has(GHOSTTY_STYLE_FLAG_BLINK)

    def inverse(self) -> Bool:
        """Whether the foreground and background are swapped.

        Returns:
            True if inverse.
        """
        return self.has(GHOSTTY_STYLE_FLAG_INVERSE)

    def invisible(self) -> Bool:
        """Whether the text is hidden.

        Returns:
            True if invisible.
        """
        return self.has(GHOSTTY_STYLE_FLAG_INVISIBLE)

    def strikethrough(self) -> Bool:
        """Whether the text is struck through.

        Returns:
            True if struck through.
        """
        return self.has(GHOSTTY_STYLE_FLAG_STRIKETHROUGH)

    def overline(self) -> Bool:
        """Whether the text is overlined.

        Returns:
            True if overlined.
        """
        return self.has(GHOSTTY_STYLE_FLAG_OVERLINE)

    def underline(self) -> c_int:
        """Get the underline style.

        Returns:
            One of the `GHOSTTY_SGR_UNDERLINE_*` constants; `GHOSTTY_SGR_UNDERLINE_NONE`
            (0) means no underline.
        """
        return c_int((self.flags & GHOSTTY_STYLE_UNDERLINE_MASK) >> GHOSTTY_STYLE_UNDERLINE_SHIFT)


# Style flags.
comptime GHOSTTY_STYLE_FLAG_BOLD: GhosttyStyleFlags = 1 << 0
"""Bold text."""
comptime GHOSTTY_STYLE_FLAG_ITALIC: GhosttyStyleFlags = 1 << 1
"""Italic text."""
comptime GHOSTTY_STYLE_FLAG_FAINT: GhosttyStyleFlags = 1 << 2
"""Faint (dim) text."""
comptime GHOSTTY_STYLE_FLAG_BLINK: GhosttyStyleFlags = 1 << 3
"""Blinking text."""
comptime GHOSTTY_STYLE_FLAG_INVERSE: GhosttyStyleFlags = 1 << 4
"""Inverse text, with the foreground and background swapped."""
comptime GHOSTTY_STYLE_FLAG_INVISIBLE: GhosttyStyleFlags = 1 << 5
"""Invisible (hidden) text."""
comptime GHOSTTY_STYLE_FLAG_STRIKETHROUGH: GhosttyStyleFlags = 1 << 6
"""Strikethrough text."""
comptime GHOSTTY_STYLE_FLAG_OVERLINE: GhosttyStyleFlags = 1 << 7
"""Overlined text."""
comptime GHOSTTY_STYLE_UNDERLINE_SHIFT: GhosttyStyleFlags = 8
"""The lowest bit of the underline style in `GhosttyStyleFlags`."""
comptime GHOSTTY_STYLE_UNDERLINE_MASK: GhosttyStyleFlags = 0x7 << 8
"""The bits of `GhosttyStyleFlags` that hold the underline style."""

# GhosttyStyleColorTag.
comptime GHOSTTY_STYLE_COLOR_NONE: GhosttyStyleColorTag = 0
"""No color: use the terminal's default for this slot."""
comptime GHOSTTY_STYLE_COLOR_PALETTE: GhosttyStyleColorTag = 1
"""An index into the terminal palette."""
comptime GHOSTTY_STYLE_COLOR_RGB: GhosttyStyleColorTag = 2
"""A direct RGB color."""

# GhosttyCellContentTag.
comptime GHOSTTY_CELL_CONTENT_CODEPOINT = 0
"""A single codepoint (may be zero for empty)."""
comptime GHOSTTY_CELL_CONTENT_CODEPOINT_GRAPHEME = 1
"""A codepoint that is part of a multi-codepoint grapheme cluster."""
comptime GHOSTTY_CELL_CONTENT_BG_COLOR_PALETTE = 2
"""No text; background color from palette."""
comptime GHOSTTY_CELL_CONTENT_BG_COLOR_RGB = 3
"""No text; background color as RGB."""

# GhosttyCellWide.
comptime GHOSTTY_CELL_WIDE_NARROW = 0
"""Not a wide character, cell width 1."""
comptime GHOSTTY_CELL_WIDE_WIDE = 1
"""Wide character, cell width 2."""
comptime GHOSTTY_CELL_WIDE_SPACER_TAIL = 2
"""Spacer after a wide character. Do not render it."""
comptime GHOSTTY_CELL_WIDE_SPACER_HEAD = 3
"""Spacer at end of soft-wrapped line for a wide character."""

# GhosttyCellSemanticContent.
comptime GHOSTTY_CELL_SEMANTIC_OUTPUT = 0
"""Regular output content, such as command output."""
comptime GHOSTTY_CELL_SEMANTIC_INPUT = 1
"""Content that is part of user input."""
comptime GHOSTTY_CELL_SEMANTIC_PROMPT = 2
"""Content that is part of a shell prompt."""

# GhosttyCellData.
comptime GHOSTTY_CELL_DATA_INVALID = 0
"""Invalid data type."""
comptime GHOSTTY_CELL_DATA_CODEPOINT = 1
"""The codepoint of the cell (0 if empty or bg-color-only) (uint32_t)."""
comptime GHOSTTY_CELL_DATA_CONTENT_TAG = 2
"""The content tag describing what kind of content is in the cell (GhosttyCellContentTag)."""
comptime GHOSTTY_CELL_DATA_WIDE = 3
"""The wide property of the cell (GhosttyCellWide)."""
comptime GHOSTTY_CELL_DATA_HAS_TEXT = 4
"""Whether the cell has text to render (bool)."""
comptime GHOSTTY_CELL_DATA_HAS_STYLING = 5
"""Whether the cell has non-default styling (bool)."""
comptime GHOSTTY_CELL_DATA_STYLE_ID = 6
"""The style ID for the cell (for use with style lookups) (uint16_t)."""
comptime GHOSTTY_CELL_DATA_HAS_HYPERLINK = 7
"""Whether the cell has a hyperlink (bool)."""
comptime GHOSTTY_CELL_DATA_PROTECTED = 8
"""Whether the cell is protected (bool)."""
comptime GHOSTTY_CELL_DATA_SEMANTIC_CONTENT = 9
"""The semantic content type of the cell (from OSC 133) (GhosttyCellSemanticContent)."""
comptime GHOSTTY_CELL_DATA_COLOR_PALETTE = 10
"""The palette index for the cell's background color (uint8_t)."""
comptime GHOSTTY_CELL_DATA_COLOR_RGB = 11
"""The RGB value for the cell's background color (GhosttyColorRgb)."""

# GhosttyRowSemanticPrompt.
comptime GHOSTTY_ROW_SEMANTIC_NONE = 0
"""No prompt cells in this row."""
comptime GHOSTTY_ROW_SEMANTIC_PROMPT = 1
"""Prompt cells exist and this is a primary prompt line."""
comptime GHOSTTY_ROW_SEMANTIC_PROMPT_CONTINUATION = 2
"""Prompt cells exist and this is a continuation line."""

# GhosttyRowData.
comptime GHOSTTY_ROW_DATA_INVALID = 0
"""Invalid data type."""
comptime GHOSTTY_ROW_DATA_WRAP = 1
"""Whether this row is soft-wrapped (bool)."""
comptime GHOSTTY_ROW_DATA_WRAP_CONTINUATION = 2
"""Whether this row is a continuation of a soft-wrapped row (bool)."""
comptime GHOSTTY_ROW_DATA_GRAPHEME = 3
"""Whether any cells in this row have grapheme clusters (bool)."""
comptime GHOSTTY_ROW_DATA_STYLED = 4
"""Whether any cells in this row have styling (may have false positives) (bool)."""
comptime GHOSTTY_ROW_DATA_HYPERLINK = 5
"""Whether any cells in this row have hyperlinks (may have false positives) (bool)."""
comptime GHOSTTY_ROW_DATA_SEMANTIC_PROMPT = 6
"""The semantic prompt state of this row (GhosttyRowSemanticPrompt)."""
comptime GHOSTTY_ROW_DATA_KITTY_VIRTUAL_PLACEHOLDER = 7
"""Whether this row contains a Kitty virtual placeholder (bool)."""
comptime GHOSTTY_ROW_DATA_DIRTY = 8
"""Whether this row is dirty and requires a redraw (bool)."""

# GhosttyPointTag.
comptime GHOSTTY_POINT_TAG_ACTIVE = 0
"""Active area where the cursor can move."""
comptime GHOSTTY_POINT_TAG_VIEWPORT = 1
"""Visible viewport (changes when scrolled)."""
comptime GHOSTTY_POINT_TAG_SCREEN = 2
"""Full screen including scrollback."""
comptime GHOSTTY_POINT_TAG_HISTORY = 3
"""Scrollback history only (before active area)."""

