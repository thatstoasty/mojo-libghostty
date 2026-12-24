from harness import run_suite
from std.testing import TestSuite, assert_equal, assert_true

from ghoul import build_info, version


def test_version_matches_build_info() raises -> None:
    var info = build_info()
    assert_equal(version(), info.version)
    assert_true(info.version.startswith(String(t"{info.major}.{info.minor}.{info.patch}")))


def test_targets_1_1() raises -> None:
    var info = build_info()
    assert_equal(info.major, 1)
    assert_true(info.minor >= 1)


def test_features_these_bindings_use() raises -> None:
    var info = build_info()
    assert_true(info.formatter)
    assert_true(info.selection)
    assert_true(info.search)
    assert_true(info.render_state)
    assert_true(info.input_encode)
    assert_true(info.color)
    assert_true(info.grid_introspection)


def main() raises:
    run_suite(TestSuite.discover_tests[__functions_in_module()]())
