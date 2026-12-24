#!/bin/sh
# Build every test with libghostty-vt linked statically (`-D GHOSTTY_VT_STATIC=true`) and run it.
#
# `mojo run` cannot link an archive, so each test is built with `mojo build`. The binaries run
# without `CONDA_PREFIX` or `GHOSTTY_VT_LIB_PATH`, so a test that still tried to load the shared
# library would fail instead of silently using it.
#
# Usage: scripts/test_static.sh [test.mojo ...]
# Set GHOSTTY_VT_STATIC_LIB to use another libghostty-vt.a, and JOBS to change how many tests
# run at once.
set -eu

lib="${GHOSTTY_VT_STATIC_LIB:-${CONDA_PREFIX:?run this through pixi, or set GHOSTTY_VT_STATIC_LIB}/lib/libghostty-vt.a}"
out=build/test-static

if [ "${1:-}" = "--one" ]; then
    name="$(basename "$2" .mojo)"
    log="$out/$name.log"
    # The whole archive must be linked and its symbols exported, because the bindings look them up
    # by name in the running program.
    case "$(uname -s)" in
        Darwin) set -- "$2" -Xlinker -force_load -Xlinker "$lib" -Xlinker -export_dynamic ;;
        *) set -- "$2" -Xlinker --whole-archive -Xlinker "$lib" -Xlinker --no-whole-archive -Xlinker --export-dynamic ;;
    esac
    if ! mojo build -D GHOSTTY_VT_STATIC=true -D ASSERT=all -I . "$@" -o "$out/$name" >"$log" 2>&1; then
        echo "FAIL $name (build)"
        cat "$log"
        exit 1
    fi
    if ! env -u CONDA_PREFIX -u GHOSTTY_VT_LIB_PATH "$out/$name" >"$log" 2>&1; then
        echo "FAIL $name"
        cat "$log"
        exit 1
    fi
    echo "ok   $name: $(grep Summary "$log" || echo "no summary")"
    rm -f "$out/$name"
    exit 0
fi

[ -f "$lib" ] || { echo "error: $lib not found" >&2; exit 2; }
mkdir -p "$out"
[ "$#" -gt 0 ] || set -- test/test_*.mojo
# xargs exits non-zero if any test failed, after running them all.
printf '%s\n' "$@" | xargs -P "${JOBS:-4}" -n 1 "$0" --one
