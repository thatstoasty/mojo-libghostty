from ghoul.ghostty.terminal import GhosttyTerminalWriteStop
from harness import run_suite
from std.sys import size_of
from std.testing import TestSuite, assert_equal, assert_false, assert_true

from ghoul import check_layouts, field_offset, type_layout, type_manifest


def test_manifest_is_json_for_this_library() raises -> None:
    var text = type_manifest()
    assert_true(text.startswith('{"schema":1,'))
    assert_true('"library_version":"1.1.0"' in text)


def test_struct_layout() raises -> None:
    var layout = type_layout("GhosttyTerminalWriteStop").value()
    assert_equal(layout.kind, "struct")
    assert_equal(layout.size, size_of[GhosttyTerminalWriteStop]())
    assert_equal(layout.align, 8)


def test_enum_and_union_layouts() raises -> None:
    var enum_layout = type_layout("GhosttyOscOption").value()
    assert_equal(enum_layout.kind, "enum")
    assert_equal(enum_layout.size, 4)
    assert_equal(type_layout("GhosttyTerminalUnknownSequenceValue").value().kind, "union")


def test_unknown_type() raises -> None:
    assert_false(type_layout("GhosttyNoSuchType"))
    assert_false(type_layout(""))


def test_field_offsets() raises -> None:
    assert_equal(field_offset("GhosttyTerminalWriteStop", "size").value(), 0)
    assert_equal(field_offset("GhosttyTerminalWriteStop", "consumed").value(), 8)
    assert_equal(field_offset("GhosttyTerminalWriteStop", "byte").value(), 32)
    assert_false(field_offset("GhosttyTerminalWriteStop", "nope"))
    assert_false(field_offset("GhosttyNoSuchType", "size"))
    # Enums have no fields.
    assert_false(field_offset("GhosttyOscOption", "size"))


def test_bindings_match_loaded_library() raises -> None:
    check_layouts()


def main() raises:
    run_suite(TestSuite.discover_tests[__functions_in_module()]())
