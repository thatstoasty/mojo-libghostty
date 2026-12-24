"""Raw C bindings to the `libghostty-vt` library."""

from std import os
from std.ffi import OwnedDLHandle, RTLD, _DLCallable, c_char, c_size_t
from std.sys import CompilationTarget, get_defined_bool, get_defined_string

from ghoul.ghostty.color import GhosttyColorX11Entry
from ghoul.ghostty.kitty_graphics import GhosttyKittyGraphicsImage
from ghoul.ghostty.sys import GhosttySysLogFn
from ghoul.ghostty.mouse import GhosttyMouseAction, GhosttyMousePosition
from ghoul.ghostty.types import (
    GhosttyKey,
    GhosttyKeyAction,
    GhosttyMods,
    GhosttyOscCommand,
    GhosttyOscCommandType,
    GhosttyResult,
    GhosttyExternalString,
    ImmutExternalPointer,
    MutExternalPointer,
)


def _load_symbol[F: TrivialRegisterPassable](lib: OwnedDLHandle, name: StaticString) raises -> F:
    """Resolve a symbol in `lib` as a typed C function pointer.

    `OwnedDLHandle.get_function` returns an untyped callable, so the symbol
    address is reinterpreted as the `def(...) abi("C") thin` type instead. This
    keeps every raw binding's signature checked at compile time.

    The caller must keep `lib` loaded for as long as the result is used.

    Parameters:
        F: The `def(...) abi("C") thin` function type of the symbol.

    Args:
        lib: The loaded library.
        name: The symbol name.

    Returns:
        The function pointer.

    Raises:
        Error: If the library does not export `name`.
    """
    var symbol = lib.get_symbol[NoneType](name)
    if not symbol:
        raise Error(t"libghostty-vt does not export `{name}`")
    var address = symbol.value()
    return Pointer(to=address).unsafe_bitcast[F]()[]


def _resolve[
    T: RegisterPassable
](ref lib: OwnedDLHandle, name: StaticString) raises -> _DLCallable[T, ImmUntrackedOrigin]:
    """Resolve a symbol in `lib` as a callable that needs only its return type.

    Argument types come from each call, so pointers keep their real origins and
    Mojo knows which values C can read and write. The wrapper functions in this
    package declare the argument types. Pass a typed `Optional` for a NULL
    argument, never a bare `None`, which is not a pointer.

    The origin is widened to untracked so the callable can be stored next to
    `lib`, which lives as long as it does.

    Parameters:
        T: The C return type.

    Args:
        lib: The loaded library.
        name: The symbol name.

    Returns:
        The callable.

    Raises:
        Error: If the library does not export `name`.
    """
    return rebind[_DLCallable[T, ImmUntrackedOrigin]](lib.get_function[T](String(name)))


def _find_libghostty_vt_library() raises -> String:
    """Locate `libghostty-vt` via `$CONDA_PREFIX` (pixi).

    Returns:
        Library path string for `OwnedDLHandle`.

    Raises:
        Error: If the library path cannot be determined from either the environment variable or the conda prefix.
    """
    var path = os.getenv("GHOSTTY_VT_LIB_PATH")
    if path != "":
        return path

    var prefix = os.getenv("CONDA_PREFIX", "")
    if prefix != "":
        comptime if CompilationTarget.is_macos():
            return String(t"{prefix}/lib/libghostty-vt.dylib")
        else:
            return String(t"{prefix}/lib/libghostty-vt.so")
    else:
        raise Error(
            "The path to the libghostty-vt library is not set. Set the path as either a compilation variable with `-D"
            " GHOSTTY_VT_LIB_PATH=/path/to/libghostty-vt.dylib` or `-D"
            " GHOSTTY_VT_LIB_PATH=/path/to/libghostty-vt.so`. Or set the `GHOSTTY_VT_LIB_PATH` environment variable to"
            " the path to the libghostty-vt library like `GHOSTTY_VT_LIB_PATH=/path/to/libghostty-vt.dylib` or"
            " `GHOSTTY_VT_LIB_PATH=/path/to/libghostty-vt.so`."
        )


def _open_libghostty_vt() raises -> OwnedDLHandle:
    """Open the library, or the program itself when it is linked in.

    Compiling with `-D GHOSTTY_VT_STATIC=true` uses the copy of
    `libghostty-vt.a` linked into the program. Otherwise the shared library is
    loaded.

    Returns:
        A handle that resolves the library's symbols.

    Raises:
        Error: If the library cannot be found or loaded, or is not linked in.
    """
    comptime if get_defined_bool["GHOSTTY_VT_STATIC", False]():
        var program = OwnedDLHandle()
        if not program.check_symbol("ghostty_type_json"):
            raise Error(
                "this program was compiled with `-D GHOSTTY_VT_STATIC=true`, but libghostty-vt is not linked into it"
                " or its symbols are not exported. Build it with `mojo build` and the linker flags in the README;"
                " `mojo run` needs the shared library"
            )
        return program^
    else:
        var defined_path = get_defined_string["GHOSTTY_VT_LIB_PATH", ""]()
        if defined_path != "":
            return OwnedDLHandle(defined_path, RTLD.LAZY)
        return OwnedDLHandle(_find_libghostty_vt_library(), RTLD.LAZY)


# C `bool` is a single byte and is only guaranteed to be zero-extended in the
# low bit, so it is bound as `UInt8` at the FFI boundary and normalized to Mojo
# `Bool` one layer up by the free functions.
comptime c_bool = UInt8
"""Type alias for the C `bool` type at the FFI boundary."""


struct ghostty_vt_handle(Movable):
    """The opened `libghostty-vt` library and its function pointers.

    Prefer the free functions in this package, which call through `ghostty()`.
    """

    var lib: OwnedDLHandle
    """The `libghostty-vt` shared library, or the program it is linked into."""

    var _fn_ghostty_osc_new: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_osc_free: _DLCallable[NoneType, ImmUntrackedOrigin]
    var _fn_ghostty_osc_reset: _DLCallable[NoneType, ImmUntrackedOrigin]
    var _fn_ghostty_osc_next: _DLCallable[NoneType, ImmUntrackedOrigin]
    var _fn_ghostty_osc_end: _DLCallable[Optional[GhosttyOscCommand], ImmUntrackedOrigin]
    var _fn_ghostty_osc_command_type: _DLCallable[GhosttyOscCommandType, ImmUntrackedOrigin]
    var _fn_ghostty_osc_command_data: _DLCallable[GhosttyResult, ImmUntrackedOrigin]

    var _fn_ghostty_sgr_new: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_sgr_free: _DLCallable[NoneType, ImmUntrackedOrigin]
    var _fn_ghostty_sgr_reset: _DLCallable[NoneType, ImmUntrackedOrigin]
    var _fn_ghostty_sgr_set_params: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_sgr_next: _DLCallable[c_bool, ImmUntrackedOrigin]

    var _fn_ghostty_key_event_new: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_key_event_free: _DLCallable[NoneType, ImmUntrackedOrigin]
    var _fn_ghostty_key_event_set_action: _DLCallable[NoneType, ImmUntrackedOrigin]
    var _fn_ghostty_key_event_get_action: _DLCallable[GhosttyKeyAction, ImmUntrackedOrigin]
    var _fn_ghostty_key_event_set_key: _DLCallable[NoneType, ImmUntrackedOrigin]
    var _fn_ghostty_key_event_get_key: _DLCallable[GhosttyKey, ImmUntrackedOrigin]
    var _fn_ghostty_key_event_set_mods: _DLCallable[NoneType, ImmUntrackedOrigin]
    var _fn_ghostty_key_event_get_mods: _DLCallable[GhosttyMods, ImmUntrackedOrigin]
    var _fn_ghostty_key_event_set_consumed_mods: _DLCallable[NoneType, ImmUntrackedOrigin]
    var _fn_ghostty_key_event_get_consumed_mods: _DLCallable[GhosttyMods, ImmUntrackedOrigin]
    var _fn_ghostty_key_event_set_composing: _DLCallable[NoneType, ImmUntrackedOrigin]
    var _fn_ghostty_key_event_get_composing: _DLCallable[c_bool, ImmUntrackedOrigin]
    var _fn_ghostty_key_event_set_utf8: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_key_event_get_utf8: _DLCallable[GhosttyExternalString, ImmUntrackedOrigin]
    var _fn_ghostty_key_event_set_unshifted_codepoint: _DLCallable[NoneType, ImmUntrackedOrigin]
    var _fn_ghostty_key_event_get_unshifted_codepoint: _DLCallable[UInt32, ImmUntrackedOrigin]

    var _fn_ghostty_key_encoder_new: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_key_encoder_free: _DLCallable[NoneType, ImmUntrackedOrigin]
    var _fn_ghostty_key_encoder_set: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_key_encoder_encode: _DLCallable[GhosttyResult, ImmUntrackedOrigin]

    var _fn_ghostty_paste_is_safe: _DLCallable[c_bool, ImmUntrackedOrigin]

    var _fn_ghostty_terminal_new: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_terminal_free: _DLCallable[NoneType, ImmUntrackedOrigin]
    var _fn_ghostty_terminal_reset: _DLCallable[NoneType, ImmUntrackedOrigin]
    var _fn_ghostty_terminal_resize: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_terminal_set: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_terminal_vt_write: _DLCallable[NoneType, ImmUntrackedOrigin]
    var _fn_ghostty_terminal_scroll_viewport: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_terminal_get: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_terminal_compression_activity: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_terminal_compress: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_terminal_continuation_buf: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_formatter_terminal_new: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_formatter_free: _DLCallable[NoneType, ImmUntrackedOrigin]
    var _fn_ghostty_formatter_set: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_formatter_get: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_formatter_format_buf: _DLCallable[GhosttyResult, ImmUntrackedOrigin]

    var _fn_ghostty_mouse_event_new: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_mouse_encoder_new: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_render_state_new: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_render_state_row_iterator_new: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_render_state_row_cells_new: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_mouse_event_free: _DLCallable[NoneType, ImmUntrackedOrigin]
    var _fn_ghostty_mouse_event_set_action: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_mouse_event_get_action: _DLCallable[GhosttyMouseAction, ImmUntrackedOrigin]
    var _fn_ghostty_mouse_event_set_button: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_mouse_event_clear_button: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_mouse_event_get_button: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_mouse_event_set_mods: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_mouse_event_get_mods: _DLCallable[GhosttyMods, ImmUntrackedOrigin]
    var _fn_ghostty_mouse_event_set_position: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_mouse_event_get_position: _DLCallable[GhosttyMousePosition, ImmUntrackedOrigin]
    var _fn_ghostty_mouse_encoder_free: _DLCallable[NoneType, ImmUntrackedOrigin]
    var _fn_ghostty_mouse_encoder_set: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_mouse_encoder_set_from_terminal: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_mouse_encoder_reset: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_mouse_encoder_encode: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_render_state_free: _DLCallable[NoneType, ImmUntrackedOrigin]
    var _fn_ghostty_render_state_update: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_render_state_begin_update: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_render_state_end_update: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_render_state_clean: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_render_state_get: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_render_state_set: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_render_state_row_iterator_free: _DLCallable[NoneType, ImmUntrackedOrigin]
    var _fn_ghostty_render_state_row_iterator_next: _DLCallable[c_bool, ImmUntrackedOrigin]
    var _fn_ghostty_render_state_row_iterator_next_dirty: _DLCallable[c_bool, ImmUntrackedOrigin]
    var _fn_ghostty_render_state_row_get: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_render_state_row_set: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_render_state_row_cells_free: _DLCallable[NoneType, ImmUntrackedOrigin]
    var _fn_ghostty_render_state_row_cells_next: _DLCallable[c_bool, ImmUntrackedOrigin]
    var _fn_ghostty_render_state_row_cells_select: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_render_state_row_cells_get: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_cell_get: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_row_get: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_grid_ref_cell: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_grid_ref_row: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_grid_ref_graphemes: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_grid_ref_hyperlink_uri: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_grid_ref_style: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_style_default: _DLCallable[NoneType, ImmUntrackedOrigin]
    var _fn_ghostty_style_is_default: _DLCallable[c_bool, ImmUntrackedOrigin]
    var _fn_ghostty_tracked_grid_ref_free: _DLCallable[NoneType, ImmUntrackedOrigin]
    var _fn_ghostty_tracked_grid_ref_has_value: _DLCallable[c_bool, ImmUntrackedOrigin]
    var _fn_ghostty_tracked_grid_ref_point: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_tracked_grid_ref_set: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_tracked_grid_ref_snapshot: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_terminal_grid_ref: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_terminal_grid_ref_track: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_terminal_point_from_grid_ref: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_selection_gesture_event_new: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_selection_gesture_event_free: _DLCallable[NoneType, ImmUntrackedOrigin]
    var _fn_ghostty_selection_gesture_event_set: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_selection_gesture_event: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_selection_gesture_new: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_selection_gesture_free: _DLCallable[NoneType, ImmUntrackedOrigin]
    var _fn_ghostty_selection_gesture_reset: _DLCallable[NoneType, ImmUntrackedOrigin]
    var _fn_ghostty_selection_gesture_get: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_terminal_select_word: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_terminal_select_word_between: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_terminal_select_line: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_terminal_select_all: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_terminal_select_output: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_terminal_selection_adjust: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_terminal_selection_order: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_terminal_selection_ordered: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_terminal_selection_contains: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_terminal_selection_equal: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_search_new: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_search_free: _DLCallable[NoneType, ImmUntrackedOrigin]
    var _fn_ghostty_search_tick: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_search_feed: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_search_run: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_search_select_next: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_search_select_prev: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_search_set: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_search_get: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_focus_encode: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_paste_encode: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_size_report_encode: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_mode_report_encode: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_color_scheme_report_encode: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_key_encoder_set_from_terminal: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_terminal_paste: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_color_parse_x11: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_color_parse: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_color_parse_palette_entry: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_color_palette_default: _DLCallable[NoneType, ImmUntrackedOrigin]
    var _fn_ghostty_color_palette_generate: _DLCallable[NoneType, ImmUntrackedOrigin]
    var _fn_ghostty_color_luminance: _DLCallable[Float64, ImmUntrackedOrigin]
    var _fn_ghostty_color_perceived_luminance: _DLCallable[Float64, ImmUntrackedOrigin]
    var _fn_ghostty_color_contrast: _DLCallable[Float64, ImmUntrackedOrigin]
    var _fn_ghostty_color_x11_names: _DLCallable[ImmutExternalPointer[GhosttyColorX11Entry], ImmUntrackedOrigin]
    var _fn_ghostty_color_x11_name_count: _DLCallable[c_size_t, ImmUntrackedOrigin]
    var _fn_ghostty_unicode_codepoint_width: _DLCallable[UInt8, ImmUntrackedOrigin]
    var _fn_ghostty_unicode_grapheme_width: _DLCallable[c_size_t, ImmUntrackedOrigin]
    var _fn_ghostty_build_info: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_version: _DLCallable[ImmutExternalPointer[c_char], ImmUntrackedOrigin]
    var _fn_ghostty_kitty_graphics_get: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_kitty_graphics_animation_tick: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_kitty_graphics_image: _DLCallable[Optional[GhosttyKittyGraphicsImage], ImmUntrackedOrigin]
    var _fn_ghostty_kitty_graphics_image_get: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_kitty_graphics_image_get_multi: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_kitty_graphics_placement_iterator_new: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_kitty_graphics_placement_iterator_free: _DLCallable[NoneType, ImmUntrackedOrigin]
    var _fn_ghostty_kitty_graphics_placement_iterator_set: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_kitty_graphics_placement_next: _DLCallable[c_bool, ImmUntrackedOrigin]
    var _fn_ghostty_kitty_graphics_placement_get: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_kitty_graphics_placement_get_multi: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_kitty_graphics_placement_rect: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_kitty_graphics_placement_pixel_size: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_kitty_graphics_placement_grid_size: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_kitty_graphics_placement_viewport_pos: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_kitty_graphics_placement_source_rect: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_kitty_graphics_placement_render_info: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_render_state_image_iterator_new: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_render_state_image_iterator_free: _DLCallable[NoneType, ImmUntrackedOrigin]
    var _fn_ghostty_render_state_image_iterator_next: _DLCallable[c_bool, ImmUntrackedOrigin]
    var _fn_ghostty_render_state_image_get: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_render_state_image_get_multi: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_sys_set: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_alloc: _DLCallable[Optional[MutExternalPointer[UInt8]], ImmUntrackedOrigin]
    var _fn_ghostty_free: _DLCallable[NoneType, ImmUntrackedOrigin]
    var _fn_ghostty_sys_log_stderr: GhosttySysLogFn
    var _fn_ghostty_snapshot_encode: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_snapshot_encode_buf: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_snapshot_encode_alloc: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_snapshot_decoder_new: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_snapshot_decoder_new_buf: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_snapshot_decoder_free: _DLCallable[NoneType, ImmUntrackedOrigin]
    var _fn_ghostty_snapshot_decoder_set: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_snapshot_decoder_ready: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_snapshot_decoder_next: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_snapshot_decoder_decode: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_snapshot_decoder_get: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_snapshot_decoder_get_multi: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_terminal_vt_write_until: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_terminal_continuation_write: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_terminal_continuation_alloc: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_terminal_get_multi: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_render_state_get_multi: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_render_state_row_get_multi: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_render_state_row_cells_get_multi: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_cell_get_multi: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_row_get_multi: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_search_get_multi: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_selection_gesture_get_multi: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_formatter_format: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_formatter_format_alloc: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_osc_set: _DLCallable[GhosttyResult, ImmUntrackedOrigin]
    var _fn_ghostty_sized_init: _DLCallable[NoneType, ImmUntrackedOrigin]
    var _fn_ghostty_type_json: _DLCallable[ImmutExternalPointer[c_char], ImmUntrackedOrigin]

    def __init__(out self) raises:
        """Open `libghostty-vt` and resolve every bound symbol.

        Raises:
            Error: If the library cannot be found or loaded, or lacks a bound symbol.
        """
        try:
            self.lib = _open_libghostty_vt()
        except e:
            raise Error(t"Error loading libghostty-vt: {e}")

        self._fn_ghostty_osc_new = _resolve[GhosttyResult](self.lib, "ghostty_osc_new")
        self._fn_ghostty_osc_free = _resolve[NoneType](self.lib, "ghostty_osc_free")
        self._fn_ghostty_osc_reset = _resolve[NoneType](self.lib, "ghostty_osc_reset")
        self._fn_ghostty_osc_next = _resolve[NoneType](self.lib, "ghostty_osc_next")
        self._fn_ghostty_osc_end = _resolve[Optional[GhosttyOscCommand]](self.lib, "ghostty_osc_end")
        self._fn_ghostty_osc_command_type = _resolve[GhosttyOscCommandType](self.lib, "ghostty_osc_command_type")
        self._fn_ghostty_osc_command_data = _resolve[GhosttyResult](self.lib, "ghostty_osc_command_data")
        self._fn_ghostty_sgr_new = _resolve[GhosttyResult](self.lib, "ghostty_sgr_new")
        self._fn_ghostty_sgr_free = _resolve[NoneType](self.lib, "ghostty_sgr_free")
        self._fn_ghostty_sgr_reset = _resolve[NoneType](self.lib, "ghostty_sgr_reset")
        self._fn_ghostty_sgr_set_params = _resolve[GhosttyResult](self.lib, "ghostty_sgr_set_params")
        self._fn_ghostty_sgr_next = _resolve[c_bool](self.lib, "ghostty_sgr_next")
        self._fn_ghostty_key_event_new = _resolve[GhosttyResult](self.lib, "ghostty_key_event_new")
        self._fn_ghostty_key_event_free = _resolve[NoneType](self.lib, "ghostty_key_event_free")
        self._fn_ghostty_key_event_set_action = _resolve[NoneType](self.lib, "ghostty_key_event_set_action")
        self._fn_ghostty_key_event_get_action = _resolve[GhosttyKeyAction](self.lib, "ghostty_key_event_get_action")
        self._fn_ghostty_key_event_set_key = _resolve[NoneType](self.lib, "ghostty_key_event_set_key")
        self._fn_ghostty_key_event_get_key = _resolve[GhosttyKey](self.lib, "ghostty_key_event_get_key")
        self._fn_ghostty_key_event_set_mods = _resolve[NoneType](self.lib, "ghostty_key_event_set_mods")
        self._fn_ghostty_key_event_get_mods = _resolve[GhosttyMods](self.lib, "ghostty_key_event_get_mods")
        self._fn_ghostty_key_event_set_consumed_mods = _resolve[NoneType](
            self.lib, "ghostty_key_event_set_consumed_mods"
        )
        self._fn_ghostty_key_event_get_consumed_mods = _resolve[GhosttyMods](
            self.lib, "ghostty_key_event_get_consumed_mods"
        )
        self._fn_ghostty_key_event_set_composing = _resolve[NoneType](self.lib, "ghostty_key_event_set_composing")
        self._fn_ghostty_key_event_get_composing = _resolve[c_bool](self.lib, "ghostty_key_event_get_composing")
        self._fn_ghostty_key_event_set_utf8 = _resolve[GhosttyResult](self.lib, "ghostty_key_event_set_utf8")
        self._fn_ghostty_key_event_get_utf8 = _resolve[GhosttyExternalString](self.lib, "ghostty_key_event_get_utf8")
        self._fn_ghostty_key_event_set_unshifted_codepoint = _resolve[NoneType](
            self.lib, "ghostty_key_event_set_unshifted_codepoint"
        )
        self._fn_ghostty_key_event_get_unshifted_codepoint = _resolve[UInt32](
            self.lib, "ghostty_key_event_get_unshifted_codepoint"
        )
        self._fn_ghostty_key_encoder_new = _resolve[GhosttyResult](self.lib, "ghostty_key_encoder_new")
        self._fn_ghostty_key_encoder_free = _resolve[NoneType](self.lib, "ghostty_key_encoder_free")
        self._fn_ghostty_key_encoder_set = _resolve[GhosttyResult](self.lib, "ghostty_key_encoder_set")
        self._fn_ghostty_key_encoder_encode = _resolve[GhosttyResult](self.lib, "ghostty_key_encoder_encode")
        self._fn_ghostty_paste_is_safe = _resolve[c_bool](self.lib, "ghostty_paste_is_safe")
        self._fn_ghostty_terminal_new = _resolve[GhosttyResult](self.lib, "ghostty_terminal_new")
        self._fn_ghostty_terminal_free = _resolve[NoneType](self.lib, "ghostty_terminal_free")
        self._fn_ghostty_terminal_reset = _resolve[NoneType](self.lib, "ghostty_terminal_reset")
        self._fn_ghostty_terminal_resize = _resolve[GhosttyResult](self.lib, "ghostty_terminal_resize")
        self._fn_ghostty_terminal_set = _resolve[GhosttyResult](self.lib, "ghostty_terminal_set")
        self._fn_ghostty_terminal_vt_write = _resolve[NoneType](self.lib, "ghostty_terminal_vt_write")
        self._fn_ghostty_terminal_scroll_viewport = _resolve[GhosttyResult](
            self.lib, "ghostty_terminal_scroll_viewport"
        )
        self._fn_ghostty_terminal_get = _resolve[GhosttyResult](self.lib, "ghostty_terminal_get")
        self._fn_ghostty_terminal_compression_activity = _resolve[GhosttyResult](
            self.lib, "ghostty_terminal_compression_activity"
        )
        self._fn_ghostty_terminal_compress = _resolve[GhosttyResult](self.lib, "ghostty_terminal_compress")
        self._fn_ghostty_terminal_continuation_buf = _resolve[GhosttyResult](
            self.lib, "ghostty_terminal_continuation_buf"
        )
        self._fn_ghostty_formatter_terminal_new = _resolve[GhosttyResult](self.lib, "ghostty_formatter_terminal_new")
        self._fn_ghostty_formatter_free = _resolve[NoneType](self.lib, "ghostty_formatter_free")
        self._fn_ghostty_formatter_set = _resolve[GhosttyResult](self.lib, "ghostty_formatter_set")
        self._fn_ghostty_formatter_get = _resolve[GhosttyResult](self.lib, "ghostty_formatter_get")
        self._fn_ghostty_formatter_format_buf = _resolve[GhosttyResult](self.lib, "ghostty_formatter_format_buf")
        self._fn_ghostty_mouse_event_new = _resolve[GhosttyResult](self.lib, "ghostty_mouse_event_new")
        self._fn_ghostty_mouse_encoder_new = _resolve[GhosttyResult](self.lib, "ghostty_mouse_encoder_new")
        self._fn_ghostty_render_state_new = _resolve[GhosttyResult](self.lib, "ghostty_render_state_new")
        self._fn_ghostty_render_state_row_iterator_new = _resolve[GhosttyResult](
            self.lib, "ghostty_render_state_row_iterator_new"
        )
        self._fn_ghostty_render_state_row_cells_new = _resolve[GhosttyResult](
            self.lib, "ghostty_render_state_row_cells_new"
        )
        self._fn_ghostty_mouse_event_free = _resolve[NoneType](self.lib, "ghostty_mouse_event_free")
        self._fn_ghostty_mouse_event_set_action = _resolve[GhosttyResult](self.lib, "ghostty_mouse_event_set_action")
        self._fn_ghostty_mouse_event_get_action = _resolve[GhosttyMouseAction](
            self.lib, "ghostty_mouse_event_get_action"
        )
        self._fn_ghostty_mouse_event_set_button = _resolve[GhosttyResult](self.lib, "ghostty_mouse_event_set_button")
        self._fn_ghostty_mouse_event_clear_button = _resolve[GhosttyResult](
            self.lib, "ghostty_mouse_event_clear_button"
        )
        self._fn_ghostty_mouse_event_get_button = _resolve[GhosttyResult](self.lib, "ghostty_mouse_event_get_button")
        self._fn_ghostty_mouse_event_set_mods = _resolve[GhosttyResult](self.lib, "ghostty_mouse_event_set_mods")
        self._fn_ghostty_mouse_event_get_mods = _resolve[GhosttyMods](self.lib, "ghostty_mouse_event_get_mods")
        self._fn_ghostty_mouse_event_set_position = _resolve[GhosttyResult](
            self.lib, "ghostty_mouse_event_set_position"
        )
        self._fn_ghostty_mouse_event_get_position = _resolve[GhosttyMousePosition](
            self.lib, "ghostty_mouse_event_get_position"
        )
        self._fn_ghostty_mouse_encoder_free = _resolve[NoneType](self.lib, "ghostty_mouse_encoder_free")
        self._fn_ghostty_mouse_encoder_set = _resolve[GhosttyResult](self.lib, "ghostty_mouse_encoder_set")
        self._fn_ghostty_mouse_encoder_set_from_terminal = _resolve[GhosttyResult](
            self.lib, "ghostty_mouse_encoder_set_from_terminal"
        )
        self._fn_ghostty_mouse_encoder_reset = _resolve[GhosttyResult](self.lib, "ghostty_mouse_encoder_reset")
        self._fn_ghostty_mouse_encoder_encode = _resolve[GhosttyResult](self.lib, "ghostty_mouse_encoder_encode")
        self._fn_ghostty_render_state_free = _resolve[NoneType](self.lib, "ghostty_render_state_free")
        self._fn_ghostty_render_state_update = _resolve[GhosttyResult](self.lib, "ghostty_render_state_update")
        self._fn_ghostty_render_state_begin_update = _resolve[GhosttyResult](
            self.lib, "ghostty_render_state_begin_update"
        )
        self._fn_ghostty_render_state_end_update = _resolve[GhosttyResult](self.lib, "ghostty_render_state_end_update")
        self._fn_ghostty_render_state_clean = _resolve[GhosttyResult](self.lib, "ghostty_render_state_clean")
        self._fn_ghostty_render_state_get = _resolve[GhosttyResult](self.lib, "ghostty_render_state_get")
        self._fn_ghostty_render_state_set = _resolve[GhosttyResult](self.lib, "ghostty_render_state_set")
        self._fn_ghostty_render_state_row_iterator_free = _resolve[NoneType](
            self.lib, "ghostty_render_state_row_iterator_free"
        )
        self._fn_ghostty_render_state_row_iterator_next = _resolve[c_bool](
            self.lib, "ghostty_render_state_row_iterator_next"
        )
        self._fn_ghostty_render_state_row_iterator_next_dirty = _resolve[c_bool](
            self.lib, "ghostty_render_state_row_iterator_next_dirty"
        )
        self._fn_ghostty_render_state_row_get = _resolve[GhosttyResult](self.lib, "ghostty_render_state_row_get")
        self._fn_ghostty_render_state_row_set = _resolve[GhosttyResult](self.lib, "ghostty_render_state_row_set")
        self._fn_ghostty_render_state_row_cells_free = _resolve[NoneType](
            self.lib, "ghostty_render_state_row_cells_free"
        )
        self._fn_ghostty_render_state_row_cells_next = _resolve[c_bool](self.lib, "ghostty_render_state_row_cells_next")
        self._fn_ghostty_render_state_row_cells_select = _resolve[GhosttyResult](
            self.lib, "ghostty_render_state_row_cells_select"
        )
        self._fn_ghostty_render_state_row_cells_get = _resolve[GhosttyResult](
            self.lib, "ghostty_render_state_row_cells_get"
        )
        self._fn_ghostty_cell_get = _resolve[GhosttyResult](self.lib, "ghostty_cell_get")
        self._fn_ghostty_row_get = _resolve[GhosttyResult](self.lib, "ghostty_row_get")
        self._fn_ghostty_grid_ref_cell = _resolve[GhosttyResult](self.lib, "ghostty_grid_ref_cell")
        self._fn_ghostty_grid_ref_row = _resolve[GhosttyResult](self.lib, "ghostty_grid_ref_row")
        self._fn_ghostty_grid_ref_graphemes = _resolve[GhosttyResult](self.lib, "ghostty_grid_ref_graphemes")
        self._fn_ghostty_grid_ref_hyperlink_uri = _resolve[GhosttyResult](self.lib, "ghostty_grid_ref_hyperlink_uri")
        self._fn_ghostty_grid_ref_style = _resolve[GhosttyResult](self.lib, "ghostty_grid_ref_style")
        self._fn_ghostty_style_default = _resolve[NoneType](self.lib, "ghostty_style_default")
        self._fn_ghostty_style_is_default = _resolve[c_bool](self.lib, "ghostty_style_is_default")
        self._fn_ghostty_tracked_grid_ref_free = _resolve[NoneType](self.lib, "ghostty_tracked_grid_ref_free")
        self._fn_ghostty_tracked_grid_ref_has_value = _resolve[c_bool](self.lib, "ghostty_tracked_grid_ref_has_value")
        self._fn_ghostty_tracked_grid_ref_point = _resolve[GhosttyResult](self.lib, "ghostty_tracked_grid_ref_point")
        self._fn_ghostty_tracked_grid_ref_set = _resolve[GhosttyResult](self.lib, "ghostty_tracked_grid_ref_set")
        self._fn_ghostty_tracked_grid_ref_snapshot = _resolve[GhosttyResult](
            self.lib, "ghostty_tracked_grid_ref_snapshot"
        )
        self._fn_ghostty_terminal_grid_ref = _resolve[GhosttyResult](self.lib, "ghostty_terminal_grid_ref")
        self._fn_ghostty_terminal_grid_ref_track = _resolve[GhosttyResult](self.lib, "ghostty_terminal_grid_ref_track")
        self._fn_ghostty_terminal_point_from_grid_ref = _resolve[GhosttyResult](
            self.lib, "ghostty_terminal_point_from_grid_ref"
        )
        self._fn_ghostty_selection_gesture_event_new = _resolve[GhosttyResult](
            self.lib, "ghostty_selection_gesture_event_new"
        )
        self._fn_ghostty_selection_gesture_event_free = _resolve[NoneType](
            self.lib, "ghostty_selection_gesture_event_free"
        )
        self._fn_ghostty_selection_gesture_event_set = _resolve[GhosttyResult](
            self.lib, "ghostty_selection_gesture_event_set"
        )
        self._fn_ghostty_selection_gesture_event = _resolve[GhosttyResult](self.lib, "ghostty_selection_gesture_event")
        self._fn_ghostty_selection_gesture_new = _resolve[GhosttyResult](self.lib, "ghostty_selection_gesture_new")
        self._fn_ghostty_selection_gesture_free = _resolve[NoneType](self.lib, "ghostty_selection_gesture_free")
        self._fn_ghostty_selection_gesture_reset = _resolve[NoneType](self.lib, "ghostty_selection_gesture_reset")
        self._fn_ghostty_selection_gesture_get = _resolve[GhosttyResult](self.lib, "ghostty_selection_gesture_get")
        self._fn_ghostty_terminal_select_word = _resolve[GhosttyResult](self.lib, "ghostty_terminal_select_word")
        self._fn_ghostty_terminal_select_word_between = _resolve[GhosttyResult](
            self.lib, "ghostty_terminal_select_word_between"
        )
        self._fn_ghostty_terminal_select_line = _resolve[GhosttyResult](self.lib, "ghostty_terminal_select_line")
        self._fn_ghostty_terminal_select_all = _resolve[GhosttyResult](self.lib, "ghostty_terminal_select_all")
        self._fn_ghostty_terminal_select_output = _resolve[GhosttyResult](self.lib, "ghostty_terminal_select_output")
        self._fn_ghostty_terminal_selection_adjust = _resolve[GhosttyResult](
            self.lib, "ghostty_terminal_selection_adjust"
        )
        self._fn_ghostty_terminal_selection_order = _resolve[GhosttyResult](
            self.lib, "ghostty_terminal_selection_order"
        )
        self._fn_ghostty_terminal_selection_ordered = _resolve[GhosttyResult](
            self.lib, "ghostty_terminal_selection_ordered"
        )
        self._fn_ghostty_terminal_selection_contains = _resolve[GhosttyResult](
            self.lib, "ghostty_terminal_selection_contains"
        )
        self._fn_ghostty_terminal_selection_equal = _resolve[GhosttyResult](
            self.lib, "ghostty_terminal_selection_equal"
        )
        self._fn_ghostty_search_new = _resolve[GhosttyResult](self.lib, "ghostty_search_new")
        self._fn_ghostty_search_free = _resolve[NoneType](self.lib, "ghostty_search_free")
        self._fn_ghostty_search_tick = _resolve[GhosttyResult](self.lib, "ghostty_search_tick")
        self._fn_ghostty_search_feed = _resolve[GhosttyResult](self.lib, "ghostty_search_feed")
        self._fn_ghostty_search_run = _resolve[GhosttyResult](self.lib, "ghostty_search_run")
        self._fn_ghostty_search_select_next = _resolve[GhosttyResult](self.lib, "ghostty_search_select_next")
        self._fn_ghostty_search_select_prev = _resolve[GhosttyResult](self.lib, "ghostty_search_select_prev")
        self._fn_ghostty_search_set = _resolve[GhosttyResult](self.lib, "ghostty_search_set")
        self._fn_ghostty_search_get = _resolve[GhosttyResult](self.lib, "ghostty_search_get")
        self._fn_ghostty_focus_encode = _resolve[GhosttyResult](self.lib, "ghostty_focus_encode")
        self._fn_ghostty_paste_encode = _resolve[GhosttyResult](self.lib, "ghostty_paste_encode")
        self._fn_ghostty_size_report_encode = _resolve[GhosttyResult](self.lib, "ghostty_size_report_encode")
        self._fn_ghostty_mode_report_encode = _resolve[GhosttyResult](self.lib, "ghostty_mode_report_encode")
        self._fn_ghostty_color_scheme_report_encode = _resolve[GhosttyResult](
            self.lib, "ghostty_color_scheme_report_encode"
        )
        self._fn_ghostty_key_encoder_set_from_terminal = _resolve[GhosttyResult](
            self.lib, "ghostty_key_encoder_set_from_terminal"
        )
        self._fn_ghostty_terminal_paste = _resolve[GhosttyResult](self.lib, "ghostty_terminal_paste")
        self._fn_ghostty_color_parse_x11 = _resolve[GhosttyResult](self.lib, "ghostty_color_parse_x11")
        self._fn_ghostty_color_parse = _resolve[GhosttyResult](self.lib, "ghostty_color_parse")
        self._fn_ghostty_color_parse_palette_entry = _resolve[GhosttyResult](
            self.lib, "ghostty_color_parse_palette_entry"
        )
        self._fn_ghostty_color_palette_default = _resolve[NoneType](self.lib, "ghostty_color_palette_default")
        self._fn_ghostty_color_palette_generate = _resolve[NoneType](self.lib, "ghostty_color_palette_generate")
        self._fn_ghostty_color_luminance = _resolve[Float64](self.lib, "ghostty_color_luminance")
        self._fn_ghostty_color_perceived_luminance = _resolve[Float64](self.lib, "ghostty_color_perceived_luminance")
        self._fn_ghostty_color_contrast = _resolve[Float64](self.lib, "ghostty_color_contrast")
        self._fn_ghostty_color_x11_names = _resolve[ImmutExternalPointer[GhosttyColorX11Entry]](
            self.lib, "ghostty_color_x11_names"
        )
        self._fn_ghostty_color_x11_name_count = _resolve[c_size_t](self.lib, "ghostty_color_x11_name_count")
        self._fn_ghostty_unicode_codepoint_width = _resolve[UInt8](self.lib, "ghostty_unicode_codepoint_width")
        self._fn_ghostty_unicode_grapheme_width = _resolve[c_size_t](self.lib, "ghostty_unicode_grapheme_width")
        self._fn_ghostty_build_info = _resolve[GhosttyResult](self.lib, "ghostty_build_info")
        self._fn_ghostty_version = _resolve[ImmutExternalPointer[c_char]](self.lib, "ghostty_version")
        self._fn_ghostty_kitty_graphics_get = _resolve[GhosttyResult](self.lib, "ghostty_kitty_graphics_get")
        self._fn_ghostty_kitty_graphics_animation_tick = _resolve[GhosttyResult](
            self.lib, "ghostty_kitty_graphics_animation_tick"
        )
        self._fn_ghostty_kitty_graphics_image = _resolve[Optional[GhosttyKittyGraphicsImage]](
            self.lib, "ghostty_kitty_graphics_image"
        )
        self._fn_ghostty_kitty_graphics_image_get = _resolve[GhosttyResult](
            self.lib, "ghostty_kitty_graphics_image_get"
        )
        self._fn_ghostty_kitty_graphics_image_get_multi = _resolve[GhosttyResult](
            self.lib, "ghostty_kitty_graphics_image_get_multi"
        )
        self._fn_ghostty_kitty_graphics_placement_iterator_new = _resolve[GhosttyResult](
            self.lib, "ghostty_kitty_graphics_placement_iterator_new"
        )
        self._fn_ghostty_kitty_graphics_placement_iterator_free = _resolve[NoneType](
            self.lib, "ghostty_kitty_graphics_placement_iterator_free"
        )
        self._fn_ghostty_kitty_graphics_placement_iterator_set = _resolve[GhosttyResult](
            self.lib, "ghostty_kitty_graphics_placement_iterator_set"
        )
        self._fn_ghostty_kitty_graphics_placement_next = _resolve[c_bool](
            self.lib, "ghostty_kitty_graphics_placement_next"
        )
        self._fn_ghostty_kitty_graphics_placement_get = _resolve[GhosttyResult](
            self.lib, "ghostty_kitty_graphics_placement_get"
        )
        self._fn_ghostty_kitty_graphics_placement_get_multi = _resolve[GhosttyResult](
            self.lib, "ghostty_kitty_graphics_placement_get_multi"
        )
        self._fn_ghostty_kitty_graphics_placement_rect = _resolve[GhosttyResult](
            self.lib, "ghostty_kitty_graphics_placement_rect"
        )
        self._fn_ghostty_kitty_graphics_placement_pixel_size = _resolve[GhosttyResult](
            self.lib, "ghostty_kitty_graphics_placement_pixel_size"
        )
        self._fn_ghostty_kitty_graphics_placement_grid_size = _resolve[GhosttyResult](
            self.lib, "ghostty_kitty_graphics_placement_grid_size"
        )
        self._fn_ghostty_kitty_graphics_placement_viewport_pos = _resolve[GhosttyResult](
            self.lib, "ghostty_kitty_graphics_placement_viewport_pos"
        )
        self._fn_ghostty_kitty_graphics_placement_source_rect = _resolve[GhosttyResult](
            self.lib, "ghostty_kitty_graphics_placement_source_rect"
        )
        self._fn_ghostty_kitty_graphics_placement_render_info = _resolve[GhosttyResult](
            self.lib, "ghostty_kitty_graphics_placement_render_info"
        )
        self._fn_ghostty_render_state_image_iterator_new = _resolve[GhosttyResult](
            self.lib, "ghostty_render_state_image_iterator_new"
        )
        self._fn_ghostty_render_state_image_iterator_free = _resolve[NoneType](
            self.lib, "ghostty_render_state_image_iterator_free"
        )
        self._fn_ghostty_render_state_image_iterator_next = _resolve[c_bool](
            self.lib, "ghostty_render_state_image_iterator_next"
        )
        self._fn_ghostty_render_state_image_get = _resolve[GhosttyResult](self.lib, "ghostty_render_state_image_get")
        self._fn_ghostty_render_state_image_get_multi = _resolve[GhosttyResult](
            self.lib, "ghostty_render_state_image_get_multi"
        )
        self._fn_ghostty_sys_set = _resolve[GhosttyResult](self.lib, "ghostty_sys_set")
        self._fn_ghostty_alloc = _resolve[Optional[MutExternalPointer[UInt8]]](self.lib, "ghostty_alloc")
        self._fn_ghostty_free = _resolve[NoneType](self.lib, "ghostty_free")
        self._fn_ghostty_sys_log_stderr = _load_symbol[GhosttySysLogFn](self.lib, "ghostty_sys_log_stderr")
        self._fn_ghostty_snapshot_encode = _resolve[GhosttyResult](self.lib, "ghostty_snapshot_encode")
        self._fn_ghostty_snapshot_encode_buf = _resolve[GhosttyResult](self.lib, "ghostty_snapshot_encode_buf")
        self._fn_ghostty_snapshot_encode_alloc = _resolve[GhosttyResult](self.lib, "ghostty_snapshot_encode_alloc")
        self._fn_ghostty_snapshot_decoder_new = _resolve[GhosttyResult](self.lib, "ghostty_snapshot_decoder_new")
        self._fn_ghostty_snapshot_decoder_new_buf = _resolve[GhosttyResult](
            self.lib, "ghostty_snapshot_decoder_new_buf"
        )
        self._fn_ghostty_snapshot_decoder_free = _resolve[NoneType](self.lib, "ghostty_snapshot_decoder_free")
        self._fn_ghostty_snapshot_decoder_set = _resolve[GhosttyResult](self.lib, "ghostty_snapshot_decoder_set")
        self._fn_ghostty_snapshot_decoder_ready = _resolve[GhosttyResult](self.lib, "ghostty_snapshot_decoder_ready")
        self._fn_ghostty_snapshot_decoder_next = _resolve[GhosttyResult](self.lib, "ghostty_snapshot_decoder_next")
        self._fn_ghostty_snapshot_decoder_decode = _resolve[GhosttyResult](self.lib, "ghostty_snapshot_decoder_decode")
        self._fn_ghostty_snapshot_decoder_get = _resolve[GhosttyResult](self.lib, "ghostty_snapshot_decoder_get")
        self._fn_ghostty_snapshot_decoder_get_multi = _resolve[GhosttyResult](
            self.lib, "ghostty_snapshot_decoder_get_multi"
        )
        self._fn_ghostty_terminal_vt_write_until = _resolve[GhosttyResult](self.lib, "ghostty_terminal_vt_write_until")
        self._fn_ghostty_terminal_continuation_write = _resolve[GhosttyResult](
            self.lib, "ghostty_terminal_continuation_write"
        )
        self._fn_ghostty_terminal_continuation_alloc = _resolve[GhosttyResult](
            self.lib, "ghostty_terminal_continuation_alloc"
        )
        self._fn_ghostty_terminal_get_multi = _resolve[GhosttyResult](self.lib, "ghostty_terminal_get_multi")
        self._fn_ghostty_render_state_get_multi = _resolve[GhosttyResult](self.lib, "ghostty_render_state_get_multi")
        self._fn_ghostty_render_state_row_get_multi = _resolve[GhosttyResult](
            self.lib, "ghostty_render_state_row_get_multi"
        )
        self._fn_ghostty_render_state_row_cells_get_multi = _resolve[GhosttyResult](
            self.lib, "ghostty_render_state_row_cells_get_multi"
        )
        self._fn_ghostty_cell_get_multi = _resolve[GhosttyResult](self.lib, "ghostty_cell_get_multi")
        self._fn_ghostty_row_get_multi = _resolve[GhosttyResult](self.lib, "ghostty_row_get_multi")
        self._fn_ghostty_search_get_multi = _resolve[GhosttyResult](self.lib, "ghostty_search_get_multi")
        self._fn_ghostty_selection_gesture_get_multi = _resolve[GhosttyResult](
            self.lib, "ghostty_selection_gesture_get_multi"
        )
        self._fn_ghostty_formatter_format = _resolve[GhosttyResult](self.lib, "ghostty_formatter_format")
        self._fn_ghostty_formatter_format_alloc = _resolve[GhosttyResult](self.lib, "ghostty_formatter_format_alloc")
        self._fn_ghostty_osc_set = _resolve[GhosttyResult](self.lib, "ghostty_osc_set")
        self._fn_ghostty_sized_init = _resolve[NoneType](self.lib, "ghostty_sized_init")
        self._fn_ghostty_type_json = _resolve[ImmutExternalPointer[c_char]](self.lib, "ghostty_type_json")
