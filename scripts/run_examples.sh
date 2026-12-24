#!/bin/sh
# Build every example, then, if they all compiled, run them one at a time.
#
# Usage: scripts/run_examples.sh [example.mojo ...]
# Set JOBS to change how many examples are built at once.
set -eu

out=build/examples

case "${1:-}" in
    --build)
        exec mojo build -D ASSERT=all -I . "$2" -o "$out/$(basename "$2" .mojo)"
        ;;
    --run)
        name="$(basename "$2" .mojo)"
        echo "=== $name"
        "$out/$name" || { echo "FAIL $name" >&2; exit 1; }
        exit 0
        ;;
esac

mkdir -p "$out"
[ "$#" -gt 0 ] || set -- examples/*.mojo
# xargs exits non-zero if any example failed, after going through them all.
printf '%s\n' "$@" | xargs -P "${JOBS:-4}" -n 1 sh "$0" --build
printf '%s\n' "$@" | xargs -n 1 sh "$0" --run
