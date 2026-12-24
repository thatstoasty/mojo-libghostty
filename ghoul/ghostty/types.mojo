"""C type definitions and constants from `libghostty-vt`."""

from ghoul.ghostty.api import ghostty
from std.ffi import UnsafeUnion, c_char, c_int, c_size_t


comptime ImmutExternalPointer = Pointer[origin=ImmUntrackedOrigin, ...]
"""Type alias for immutable external pointers to untracked origin memory.

Parameters:
    T: The pointee type, inferred from usage context.
    address_space: The address space, inferred from usage context.
"""
comptime MutExternalPointer = Pointer[origin=MutUntrackedOrigin, ...]
"""Type alias for mutable external pointers to untracked origin memory.

Parameters:
    T: The pointee type, inferred from usage context.
    address_space: The address space, inferred from usage context.
"""

# Callables loaded by `_resolve` take each argument's C type from the value
# passed, and a bare `None` is not a pointer. Pass this for a NULL pointer.
comptime _NULL = Optional[ImmutExternalPointer[NoneType]](None)
"""NULL `const void*`."""

comptime GhosttyResult = c_int
"""Type alias for `libghostty-vt` result codes."""

comptime GHOSTTY_SUCCESS = 0
"""Operation completed successfully."""
comptime GHOSTTY_OUT_OF_MEMORY = -1
"""Operation failed due to a failed allocation."""
comptime GHOSTTY_INVALID_VALUE = -2
"""Operation failed due to an invalid value."""
comptime GHOSTTY_OUT_OF_SPACE = -3
"""Operation failed because the provided buffer was too small."""
comptime GHOSTTY_NO_VALUE = -4
"""The requested value has no value."""
comptime GHOSTTY_IO_ERROR = -5
"""Operation failed while reading from or writing to external I/O."""
comptime GHOSTTY_LIMIT_EXCEEDED = -6
"""Operation failed because encoded input exceeded a configured limit."""
comptime GHOSTTY_REJECTED = -7
"""Operation was rejected by a safety check. Nothing was done."""
comptime GHOSTTY_UNSUPPORTED = -8
"""The library cannot do what was asked: the key is newer than the library, or the feature was compiled out."""

comptime GhosttyAllocator = ImmutExternalPointer[NoneType]
"""Pointer to a C `GhosttyAllocator` (a `GhosttyAllocatorRecord` here).

Every `libghostty-vt` entry point that takes an allocator accepts NULL to mean
"use the default allocator". Pass `CustomAllocator.handle()` for your own.
"""

comptime GhosttyAllocatorAllocFn = def(MutExternalPointer[NoneType], c_size_t, UInt8, UInt) abi("C") thin -> Optional[
    MutExternalPointer[UInt8]
]
"""C `GhosttyAllocatorAllocFn`: `(ctx, len, log2 alignment, return address) -> memory or NULL`."""
comptime GhosttyAllocatorResizeFn = def(
    MutExternalPointer[NoneType], MutExternalPointer[UInt8], c_size_t, UInt8, c_size_t, UInt
) abi("C") thin -> Bool
"""C `GhosttyAllocatorResizeFn`: `(ctx, memory, len, log2 alignment, new len, return address) -> resized in place`."""
comptime GhosttyAllocatorRemapFn = def(
    MutExternalPointer[NoneType], MutExternalPointer[UInt8], c_size_t, UInt8, c_size_t, UInt
) abi("C") thin -> Optional[MutExternalPointer[UInt8]]
"""C `GhosttyAllocatorRemapFn`: like resize, but may return a new address; NULL if it would need a copy."""
comptime GhosttyAllocatorFreeFn = def(
    MutExternalPointer[NoneType], MutExternalPointer[UInt8], c_size_t, UInt8, UInt
) abi("C") thin -> None
"""C `GhosttyAllocatorFreeFn`: `(ctx, memory, len, log2 alignment, return address)`."""


@fieldwise_init
struct GhosttyAllocatorVtable(TrivialRegisterPassable):
    """The functions of a custom allocator. Mirrors the 64-byte C `GhosttyAllocatorVtable`.

    C allows NULL for `resize` and `remap`, but these fields cannot hold it: an
    `Optional` function is 16 bytes, not 8. Pass one that always refuses instead.
    """

    var alloc: GhosttyAllocatorAllocFn
    """Allocates a block."""
    var resize: GhosttyAllocatorResizeFn
    """Resizes a block in place, or refuses."""
    var remap: GhosttyAllocatorRemapFn
    """Resizes a block, perhaps moving it, or refuses."""
    var free: GhosttyAllocatorFreeFn
    """Frees a block."""
    var _reserved0: UInt
    """Reserved; must be 0."""
    var _reserved1: UInt
    """Reserved; must be 0."""
    var _reserved2: UInt
    """Reserved; must be 0."""
    var _reserved3: UInt
    """Reserved; must be 0."""


@fieldwise_init
struct GhosttyAllocatorRecord(TrivialRegisterPassable):
    """A custom allocator: context and vtable. Mirrors the 16-byte C `GhosttyAllocator` struct.

    The library does not copy it: it must stay at the same address for as
    long as anything allocated with it is in use.
    """

    var ctx: UInt
    """Address passed unchanged to every vtable function."""
    var vtable: UInt
    """Address of the `GhosttyAllocatorVtable`."""


# Opaque handle types. Each of these is a `struct Foo *` typedef in the C
# headers, so they are all plain pointers on the Mojo side.
comptime GhosttyOscParser = MutExternalPointer[NoneType]
"""Opaque handle for an OSC parser."""
comptime GhosttyOscCommand = MutExternalPointer[NoneType]
"""Opaque handle for a parsed OSC command. Owned by the parser that produced it."""
comptime GhosttySgrParser = MutExternalPointer[NoneType]
"""Opaque handle for an SGR parser."""
comptime GhosttyKeyEncoder = MutExternalPointer[NoneType]
"""Opaque handle for a key encoder."""
comptime GhosttyKeyEvent = MutExternalPointer[NoneType]
"""Opaque handle for a key event."""

comptime GhosttyOscCommandType = c_int
"""Type alias for the OSC command type enumeration."""
comptime GhosttyOscCommandData = c_int
"""Type alias for the OSC command data selector enumeration."""
comptime GhosttyOscOption = c_int
"""Type alias for the OSC parser option enumeration."""
comptime GhosttyOscTerminator = c_int
"""Type alias for the enumeration describing how an OSC sequence was ended."""
comptime GhosttySgrAttributeTag = c_int
"""Type alias for the SGR attribute tag enumeration."""
comptime GhosttySgrUnderline = c_int
"""Type alias for the SGR underline style enumeration."""
comptime GhosttyKeyAction = c_int
"""Type alias for the key action enumeration."""
comptime GhosttyKey = c_int
"""Type alias for the physical key enumeration."""
comptime GhosttyMods = UInt16
"""Type alias for the keyboard modifier bitmask."""
comptime GhosttyKittyKeyFlags = UInt8
"""Type alias for the Kitty keyboard protocol flag bitmask."""
comptime GhosttyKeyEncoderOption = c_int
"""Type alias for the key encoder option enumeration."""
comptime GhosttyOptionAsAlt = c_int
"""Type alias for the macOS option-as-alt enumeration."""

comptime GhosttyColorPaletteIndex = UInt8
"""Type alias for an index into the 256-color palette."""


@fieldwise_init
struct GhosttyString[origin: Origin](TrivialRegisterPassable):
    """A borrowed byte string. Mirrors the C `GhosttyString` struct.

    The memory is not owned by this struct; how long `ptr` stays valid is
    documented by the API that produces or consumes it. Empty strings produced
    by the library have a non-NULL pointer to valid storage.

    Several functions take or return this struct by value. At 16 bytes it is
    passed in two integer registers on both arm64 and x86-64, which Mojo's
    `abi("C")` lowering handles directly.

    Parameters:
        origin: The origin of the bytes: untracked for strings the library owns,
            the Mojo value's own origin for strings passed in.
    """

    var ptr: Pointer[UInt8, Self.origin]
    """Pointer to the string bytes."""
    var len: c_size_t
    """Length of the string in bytes."""

    @staticmethod
    def empty() -> Self:
        """Create an empty string.

        Returns:
            A zero-length string. Its pointer is dangling and must not be read.
        """
        return Self(Pointer[UInt8, Self.origin].unsafe_dangling(), 0)

    def untracked(self) -> GhosttyExternalString:
        """Drop the origin, for a string the library keeps or a callback returns.

        Returns:
            The same string. The caller must keep the bytes alive.
        """
        return GhosttyExternalString(
            self.ptr.as_imm().unsafe_origin_cast[ImmUntrackedOrigin](),
            self.len,
        )

    def to_string(self) -> String:
        """Copy the bytes into an owned Mojo `String`.

        The bytes must be valid UTF-8 and still alive.

        Returns:
            An owned copy, empty if `len` is zero.
        """
        if self.len == 0:
            return String()
        return String(unsafe_from_utf8=Span(unsafe_ptr=self.ptr, length=Int(self.len)))


comptime GhosttyExternalString = GhosttyString[ImmUntrackedOrigin]
"""A string whose bytes the library owns."""


def _c_str(text: StringSpan) -> GhosttyString[text.origin]:
    """View text as a C string.

    Args:
        text: The text.

    Returns:
        The view, with the origin of the text.
    """
    return _c_bytes(text.as_bytes())


def _c_bytes(data: Span[UInt8, _]) -> GhosttyString[data.origin]:
    """View bytes as a C string.

    Args:
        data: The bytes.

    Returns:
        The view, with the origin of the bytes.
    """
    if len(data) == 0:
        return GhosttyString[data.origin].empty()
    return GhosttyString[data.origin](data.unsafe_ptr(), c_size_t(len(data)))


@fieldwise_init
struct GhosttyColorRgb(Equatable, ImplicitlyCopyable, Movable, Writable):
    """A 24-bit color. Mirrors the C `GhosttyColorRgb` struct.

    The C API also exposes `ghostty_color_rgb_get` for reading one of these;
    reading the fields directly is equivalent.
    """

    var r: UInt8
    """Red component (0-255)."""
    var g: UInt8
    """Green component (0-255)."""
    var b: UInt8
    """Blue component (0-255)."""

    def __eq__(self, other: Self) -> Bool:
        """Compare two colors component-wise.

        Args:
            other: The color to compare against.

        Returns:
            True if all three components match.
        """
        return self.r == other.r and self.g == other.g and self.b == other.b

    def __ne__(self, other: Self) -> Bool:
        """Compare two colors component-wise.

        Args:
            other: The color to compare against.

        Returns:
            True if any component differs.
        """
        return not (self == other)

    def write_to(self, mut writer: Some[Writer]):
        """Write this color as `#rrggbb`.

        Args:
            writer: The writer to write to.
        """
        comptime DIGITS = "0123456789abcdef"
        writer.write("#")
        for component in [self.r, self.g, self.b]:
            writer.write(DIGITS[byte=Int(component >> 4)])
            writer.write(DIGITS[byte=Int(component & 0xF)])


struct GhosttySgrUnknown(Copyable, Movable):
    """Raw parameters of an SGR attribute that the parser did not recognize.

    Mirrors the C `GhosttySgrUnknown` struct. Read it with
    `GhosttySgrAttribute.value_unknown`. The parser owns the parameters.
    """

    var full_ptr: ImmutExternalPointer[UInt16]
    """Pointer to the full parameter sequence."""
    var full_len: c_size_t
    """Number of elements in the full parameter sequence."""
    var partial_ptr: ImmutExternalPointer[UInt16]
    """Pointer to the partial parameter sequence."""
    var partial_len: c_size_t
    """Number of elements in the partial parameter sequence."""


comptime GhosttySgrAttributeValue = UnsafeUnion[
    GhosttySgrUnknown, GhosttySgrUnderline, GhosttyColorRgb, UInt8, Array[UInt64, 8]
]
"""The value of an SGR attribute. Mirrors the C union, with one member per type: a palette index is the `UInt8`."""


struct GhosttySgrAttribute(Copyable, Defaultable, Movable):
    """A single parsed SGR attribute.

    Mirrors the C `GhosttySgrAttribute` struct: a 4-byte tag followed by a
    union whose largest member is `uint64_t _padding[8]`, giving 8-byte
    alignment and a total size of 72 bytes.

    The C API also exposes `ghostty_sgr_attribute_tag` and
    `ghostty_sgr_attribute_value` for reading this struct. Reading the fields
    directly is equivalent and is what these bindings do.
    """

    var tag: GhosttySgrAttributeTag
    """Which attribute this is. One of the `GHOSTTY_SGR_ATTR_*` constants."""
    var value: GhosttySgrAttributeValue
    """The value. `tag` says which member is set, if any."""

    def __init__(out self):
        """Initialize an empty attribute suitable for passing to `sgr_next`."""
        self.tag = GHOSTTY_SGR_ATTR_UNSET
        self.value = GhosttySgrAttributeValue(Array[UInt64, 8](fill=0))

    @always_inline
    def value_u8(self) -> UInt8:
        """Read the union as a palette index.

        Returns:
            The first byte of the value union.
        """
        return self.value.unsafe_get[UInt8]()

    @always_inline
    def value_i32(self) -> c_int:
        """Read the union as an enum value, such as an underline style.

        Returns:
            The first 4 bytes of the value union as a signed 32-bit integer.
        """
        return self.value.unsafe_get[GhosttySgrUnderline]()

    @always_inline
    def value_rgb(self) -> GhosttyColorRgb:
        """Read the union as a `GhosttyColorRgb`.

        Returns:
            The color stored in the value union.
        """
        return self.value.unsafe_get[GhosttyColorRgb]().copy()

    @always_inline
    def value_unknown(self) -> GhosttySgrUnknown:
        """Read the union as the parameters of an unrecognized attribute.

        Only for `GHOSTTY_SGR_ATTR_UNKNOWN`. The parameters belong to the
        parser: copy them before using it again or letting it go.

        Returns:
            Pointers to the parameters stored in the value union.
        """
        return self.value.unsafe_get[GhosttySgrUnknown]().copy()


# OSC command types (GhosttyOscCommandType).
comptime GHOSTTY_OSC_COMMAND_INVALID = 0
"""The parser did not produce a valid command."""
comptime GHOSTTY_OSC_COMMAND_CHANGE_WINDOW_TITLE = 1
"""OSC 0/2: change the window title."""
comptime GHOSTTY_OSC_COMMAND_CHANGE_WINDOW_ICON = 2
"""OSC 1: change the window icon name."""
comptime GHOSTTY_OSC_COMMAND_SEMANTIC_PROMPT = 3
"""OSC 133: semantic prompt marking."""
comptime GHOSTTY_OSC_COMMAND_CLIPBOARD_CONTENTS = 4
"""OSC 52: clipboard contents."""
comptime GHOSTTY_OSC_COMMAND_REPORT_PWD = 5
"""OSC 7: report the working directory."""
comptime GHOSTTY_OSC_COMMAND_MOUSE_SHAPE = 6
"""OSC 22: set the mouse cursor shape."""
comptime GHOSTTY_OSC_COMMAND_COLOR_OPERATION = 7
"""OSC 4/10/11/12 and friends: a color operation."""
comptime GHOSTTY_OSC_COMMAND_KITTY_COLOR_PROTOCOL = 8
"""OSC 21: the Kitty color protocol."""
comptime GHOSTTY_OSC_COMMAND_SHOW_DESKTOP_NOTIFICATION = 9
"""OSC 9/777: show a desktop notification."""
comptime GHOSTTY_OSC_COMMAND_HYPERLINK_START = 10
"""OSC 8: start a hyperlink."""
comptime GHOSTTY_OSC_COMMAND_HYPERLINK_END = 11
"""OSC 8: end a hyperlink."""
comptime GHOSTTY_OSC_COMMAND_CONEMU_SLEEP = 12
"""OSC 9;1: ConEmu sleep."""
comptime GHOSTTY_OSC_COMMAND_CONEMU_SHOW_MESSAGE_BOX = 13
"""OSC 9;2: ConEmu message box."""
comptime GHOSTTY_OSC_COMMAND_CONEMU_CHANGE_TAB_TITLE = 14
"""OSC 9;3: ConEmu change tab title."""
comptime GHOSTTY_OSC_COMMAND_CONEMU_PROGRESS_REPORT = 15
"""OSC 9;4: ConEmu progress report."""
comptime GHOSTTY_OSC_COMMAND_CONEMU_WAIT_INPUT = 16
"""OSC 9;5: ConEmu wait for input."""
comptime GHOSTTY_OSC_COMMAND_CONEMU_GUIMACRO = 17
"""OSC 9;6: ConEmu GUI macro."""
comptime GHOSTTY_OSC_COMMAND_CONEMU_RUN_PROCESS = 18
"""OSC 9;7: ConEmu run process."""
comptime GHOSTTY_OSC_COMMAND_CONEMU_OUTPUT_ENVIRONMENT_VARIABLE = 19
"""OSC 9;8: ConEmu output environment variable."""
comptime GHOSTTY_OSC_COMMAND_CONEMU_XTERM_EMULATION = 20
"""OSC 9;9: ConEmu xterm emulation."""
comptime GHOSTTY_OSC_COMMAND_CONEMU_COMMENT = 21
"""OSC 9;10: ConEmu comment."""
comptime GHOSTTY_OSC_COMMAND_KITTY_TEXT_SIZING = 22
"""OSC 66: the Kitty text sizing protocol."""
comptime GHOSTTY_OSC_COMMAND_KITTY_CLIPBOARD_PROTOCOL = 23
"""The Kitty clipboard protocol."""
comptime GHOSTTY_OSC_COMMAND_KITTY_DND_PROTOCOL = 24
"""The Kitty drag-and-drop protocol."""
comptime GHOSTTY_OSC_COMMAND_HIERARCHICAL_CONTEXT = 25
"""Hierarchical context signalling."""
comptime GHOSTTY_OSC_COMMAND_KITTY_DESKTOP_NOTIFICATION = 26
"""The Kitty desktop notification protocol."""
comptime GHOSTTY_OSC_COMMAND_UNKNOWN = 27
"""An OSC number the parser does not implement.

Only produced when `GHOSTTY_OSC_OPT_UNKNOWN_MAX_BYTES` is nonzero; otherwise
these sequences are `GHOSTTY_OSC_COMMAND_INVALID`.
"""
comptime GHOSTTY_OSC_COMMAND_PROGRAM_STATUS = 28
"""OSC 7501: a program status report or support query."""

# OSC command data selectors (GhosttyOscCommandData).
comptime GHOSTTY_OSC_DATA_INVALID = 0
"""Invalid data selector. Never extracts any data."""
comptime GHOSTTY_OSC_DATA_CHANGE_WINDOW_TITLE_STR = 1
"""Window title. Output type: `GhosttyString`. Valid for `GHOSTTY_OSC_COMMAND_CHANGE_WINDOW_TITLE`."""
comptime GHOSTTY_OSC_DATA_UNKNOWN_CONTENT = 2
"""Raw bytes of an unknown sequence. Output type: `GhosttyString`. Valid for `GHOSTTY_OSC_COMMAND_UNKNOWN`."""
comptime GHOSTTY_OSC_DATA_UNKNOWN_TRUNCATED = 3
"""Whether the unknown sequence was truncated. Output type: C `bool`. Valid for `GHOSTTY_OSC_COMMAND_UNKNOWN`."""
comptime GHOSTTY_OSC_DATA_UNKNOWN_TERMINATOR = 4
"""How the unknown sequence ended. Output type: `GhosttyOscTerminator`. Valid for `GHOSTTY_OSC_COMMAND_UNKNOWN`."""

# OSC parser options (GhosttyOscOption).
comptime GHOSTTY_OSC_OPT_INVALID = 0
"""Not a real option. Setting it returns `GHOSTTY_INVALID_VALUE`."""
comptime GHOSTTY_OSC_OPT_UNKNOWN_MAX_BYTES = 1
"""Bytes of each unknown sequence to keep. Takes a `c_size_t`; zero (the default) discards them."""

# How an OSC sequence was ended (GhosttyOscTerminator).
comptime GHOSTTY_OSC_TERMINATOR_ST = 0
"""The string terminator, `ESC \\`."""
comptime GHOSTTY_OSC_TERMINATOR_BEL = 1
"""The BEL character (0x07)."""

# SGR attribute tags (GhosttySgrAttributeTag).
comptime GHOSTTY_SGR_ATTR_UNSET = 0
"""No attribute is set."""
comptime GHOSTTY_SGR_ATTR_UNKNOWN = 1
"""An unrecognized attribute. The value union holds a `GhosttySgrUnknown`."""
comptime GHOSTTY_SGR_ATTR_BOLD = 2
"""Enable bold."""
comptime GHOSTTY_SGR_ATTR_RESET_BOLD = 3
"""Disable bold."""
comptime GHOSTTY_SGR_ATTR_ITALIC = 4
"""Enable italic."""
comptime GHOSTTY_SGR_ATTR_RESET_ITALIC = 5
"""Disable italic."""
comptime GHOSTTY_SGR_ATTR_FAINT = 6
"""Enable faint."""
comptime GHOSTTY_SGR_ATTR_UNDERLINE = 7
"""Set the underline style. The value union holds a `GhosttySgrUnderline`."""
comptime GHOSTTY_SGR_ATTR_UNDERLINE_COLOR = 8
"""Set the underline color from RGB. The value union holds a color."""
comptime GHOSTTY_SGR_ATTR_UNDERLINE_COLOR_256 = 9
"""Set the underline color from the palette."""
comptime GHOSTTY_SGR_ATTR_RESET_UNDERLINE_COLOR = 10
"""Reset the underline color."""
comptime GHOSTTY_SGR_ATTR_OVERLINE = 11
"""Enable overline."""
comptime GHOSTTY_SGR_ATTR_RESET_OVERLINE = 12
"""Disable overline."""
comptime GHOSTTY_SGR_ATTR_BLINK = 13
"""Enable blink."""
comptime GHOSTTY_SGR_ATTR_RESET_BLINK = 14
"""Disable blink."""
comptime GHOSTTY_SGR_ATTR_INVERSE = 15
"""Enable inverse video."""
comptime GHOSTTY_SGR_ATTR_RESET_INVERSE = 16
"""Disable inverse video."""
comptime GHOSTTY_SGR_ATTR_INVISIBLE = 17
"""Enable invisible text."""
comptime GHOSTTY_SGR_ATTR_RESET_INVISIBLE = 18
"""Disable invisible text."""
comptime GHOSTTY_SGR_ATTR_STRIKETHROUGH = 19
"""Enable strikethrough."""
comptime GHOSTTY_SGR_ATTR_RESET_STRIKETHROUGH = 20
"""Disable strikethrough."""
comptime GHOSTTY_SGR_ATTR_DIRECT_COLOR_FG = 21
"""Set the foreground from RGB. The value union holds a color."""
comptime GHOSTTY_SGR_ATTR_DIRECT_COLOR_BG = 22
"""Set the background from RGB. The value union holds a color."""
comptime GHOSTTY_SGR_ATTR_BG_8 = 23
"""Set the background from the 8-color palette."""
comptime GHOSTTY_SGR_ATTR_FG_8 = 24
"""Set the foreground from the 8-color palette."""
comptime GHOSTTY_SGR_ATTR_RESET_FG = 25
"""Reset the foreground color."""
comptime GHOSTTY_SGR_ATTR_RESET_BG = 26
"""Reset the background color."""
comptime GHOSTTY_SGR_ATTR_BRIGHT_BG_8 = 27
"""Set the background from the bright 8-color palette."""
comptime GHOSTTY_SGR_ATTR_BRIGHT_FG_8 = 28
"""Set the foreground from the bright 8-color palette."""
comptime GHOSTTY_SGR_ATTR_BG_256 = 29
"""Set the background from the 256-color palette."""
comptime GHOSTTY_SGR_ATTR_FG_256 = 30
"""Set the foreground from the 256-color palette."""

# SGR underline styles (GhosttySgrUnderline).
comptime GHOSTTY_SGR_UNDERLINE_NONE = 0
"""No underline."""
comptime GHOSTTY_SGR_UNDERLINE_SINGLE = 1
"""Single underline."""
comptime GHOSTTY_SGR_UNDERLINE_DOUBLE = 2
"""Double underline."""
comptime GHOSTTY_SGR_UNDERLINE_CURLY = 3
"""Curly underline."""
comptime GHOSTTY_SGR_UNDERLINE_DOTTED = 4
"""Dotted underline."""
comptime GHOSTTY_SGR_UNDERLINE_DASHED = 5
"""Dashed underline."""

# Key actions (GhosttyKeyAction).
comptime GHOSTTY_KEY_ACTION_RELEASE = 0
"""The key was released."""
comptime GHOSTTY_KEY_ACTION_PRESS = 1
"""The key was pressed."""
comptime GHOSTTY_KEY_ACTION_REPEAT = 2
"""The key press repeated."""

# Modifier bits (GhosttyMods).
comptime GHOSTTY_MODS_NONE: GhosttyMods = 0
"""No modifiers are held."""
comptime GHOSTTY_MODS_SHIFT: GhosttyMods = 1 << 0
"""Shift is held."""
comptime GHOSTTY_MODS_CTRL: GhosttyMods = 1 << 1
"""Control is held."""
comptime GHOSTTY_MODS_ALT: GhosttyMods = 1 << 2
"""Alt/Option is held."""
comptime GHOSTTY_MODS_SUPER: GhosttyMods = 1 << 3
"""Super/Command is held."""
comptime GHOSTTY_MODS_CAPS_LOCK: GhosttyMods = 1 << 4
"""Caps lock is active."""
comptime GHOSTTY_MODS_NUM_LOCK: GhosttyMods = 1 << 5
"""Num lock is active."""
comptime GHOSTTY_MODS_SHIFT_SIDE: GhosttyMods = 1 << 6
"""Set when the right shift is held rather than the left."""
comptime GHOSTTY_MODS_CTRL_SIDE: GhosttyMods = 1 << 7
"""Set when the right control is held rather than the left."""
comptime GHOSTTY_MODS_ALT_SIDE: GhosttyMods = 1 << 8
"""Set when the right alt is held rather than the left."""
comptime GHOSTTY_MODS_SUPER_SIDE: GhosttyMods = 1 << 9
"""Set when the right super is held rather than the left."""

# Kitty keyboard protocol flags (GhosttyKittyKeyFlags).
comptime GHOSTTY_KITTY_KEY_DISABLED: GhosttyKittyKeyFlags = 0
"""The Kitty keyboard protocol is disabled."""
comptime GHOSTTY_KITTY_KEY_DISAMBIGUATE: GhosttyKittyKeyFlags = 1 << 0
"""Disambiguate escape codes."""
comptime GHOSTTY_KITTY_KEY_REPORT_EVENTS: GhosttyKittyKeyFlags = 1 << 1
"""Report key release and repeat events."""
comptime GHOSTTY_KITTY_KEY_REPORT_ALTERNATES: GhosttyKittyKeyFlags = 1 << 2
"""Report alternate keys."""
comptime GHOSTTY_KITTY_KEY_REPORT_ALL: GhosttyKittyKeyFlags = 1 << 3
"""Report all keys as escape codes."""
comptime GHOSTTY_KITTY_KEY_REPORT_ASSOCIATED: GhosttyKittyKeyFlags = 1 << 4
"""Report associated text."""
comptime GHOSTTY_KITTY_KEY_ALL: GhosttyKittyKeyFlags = (
    GHOSTTY_KITTY_KEY_DISAMBIGUATE
    | GHOSTTY_KITTY_KEY_REPORT_EVENTS
    | GHOSTTY_KITTY_KEY_REPORT_ALTERNATES
    | GHOSTTY_KITTY_KEY_REPORT_ALL
    | GHOSTTY_KITTY_KEY_REPORT_ASSOCIATED
)
"""Every Kitty keyboard protocol flag."""

# Key encoder options (GhosttyKeyEncoderOption).
# Renumbered in libghostty-vt 1.0: `INVALID` now takes 0, so every real option
# moved up by one compared to Ghostty 1.3.1.
comptime GHOSTTY_KEY_ENCODER_OPT_INVALID = 0
"""Not a real option. Setting it returns `GHOSTTY_INVALID_VALUE`."""
comptime GHOSTTY_KEY_ENCODER_OPT_CURSOR_KEY_APPLICATION = 1
"""Cursor keys are in application mode (DEC mode 1). Takes a `Bool`."""
comptime GHOSTTY_KEY_ENCODER_OPT_KEYPAD_KEY_APPLICATION = 2
"""Keypad keys are in application mode (DEC mode 66). Takes a `Bool`."""
comptime GHOSTTY_KEY_ENCODER_OPT_IGNORE_KEYPAD_WITH_NUMLOCK = 3
"""Ignore keypad application mode while num lock is on (DEC mode 1035). Takes a `Bool`."""
comptime GHOSTTY_KEY_ENCODER_OPT_ALT_ESC_PREFIX = 4
"""Prefix alt-modified keys with ESC (DEC mode 1036). Takes a `Bool`."""
comptime GHOSTTY_KEY_ENCODER_OPT_MODIFY_OTHER_KEYS_STATE_2 = 5
"""The xterm `modifyOtherKeys` state 2 is active. Takes a `Bool`."""
comptime GHOSTTY_KEY_ENCODER_OPT_KITTY_FLAGS = 6
"""Kitty keyboard protocol flags. Takes a `GhosttyKittyKeyFlags`."""
comptime GHOSTTY_KEY_ENCODER_OPT_MACOS_OPTION_AS_ALT = 7
"""The macOS option-as-alt behavior. Takes a `GhosttyOptionAsAlt`."""
comptime GHOSTTY_KEY_ENCODER_OPT_BACKARROW_KEY_MODE = 8
"""Backarrow key mode. Takes a `Bool`: false (default) sends 0x7f for backspace, true sends 0x08."""
comptime GHOSTTY_KEY_ENCODER_OPT_WIN32_INPUT = 9
"""Encode every key as a win32-input-mode record. Takes a `Bool`. Kitty flags take precedence."""

# macOS option-as-alt behavior (GhosttyOptionAsAlt).
comptime GHOSTTY_OPTION_AS_ALT_FALSE = 0
"""Option is never treated as alt."""
comptime GHOSTTY_OPTION_AS_ALT_TRUE = 1
"""Both option keys are treated as alt."""
comptime GHOSTTY_OPTION_AS_ALT_LEFT = 2
"""Only the left option key is treated as alt."""
comptime GHOSTTY_OPTION_AS_ALT_RIGHT = 3
"""Only the right option key is treated as alt."""


def _check(code: GhosttyResult, operation: StaticString) raises:
    """Raise if a `libghostty-vt` result code indicates failure.

    Args:
        code: The result code returned by the C API.
        operation: The name of the operation, used in the error message.

    Raises:
        Error: If `code` is not `GHOSTTY_SUCCESS`.
    """
    if code == GHOSTTY_SUCCESS:
        return
    if code == GHOSTTY_OUT_OF_MEMORY:
        raise Error(t"{operation} failed: out of memory")
    if code == GHOSTTY_INVALID_VALUE:
        raise Error(t"{operation} failed: invalid value")
    if code == GHOSTTY_OUT_OF_SPACE:
        raise Error(t"{operation} failed: buffer too small")
    if code == GHOSTTY_NO_VALUE:
        raise Error(t"{operation} failed: no value")
    if code == GHOSTTY_IO_ERROR:
        raise Error(t"{operation} failed: I/O error")
    if code == GHOSTTY_LIMIT_EXCEEDED:
        raise Error(t"{operation} failed: limit exceeded")
    if code == GHOSTTY_REJECTED:
        raise Error(t"{operation} failed: rejected by a safety check")
    if code == GHOSTTY_UNSUPPORTED:
        raise Error(t"{operation} failed: unsupported by this libghostty-vt build")
    raise Error(t"{operation} failed: unknown result code {code}")


def ghostty_sized_init(ptr: Optional[MutPointer[NoneType, _]], size: c_size_t):
    """Zero a sized struct and store `size` in its `size` field, like `GHOSTTY_INIT_SIZED`.

    Args:
        ptr: The struct, or None to do nothing.
        size: The struct's size in bytes.
    """
    ghostty()._fn_ghostty_sized_init(ptr, size)


def ghostty_type_json() -> ImmutExternalPointer[c_char]:
    """Get the loaded library's C type manifest: layouts, enum values and getter key types, as JSON.

    Returns:
        A NUL-terminated string valid for the life of the process.
    """
    return ghostty()._fn_ghostty_type_json()
