#!/usr/bin/env bash
# Build the vendored libghostty-vt conda package into ./output.
#
# This is deliberately NOT a pixi task: pixi.toml lists ./output as a local
# channel, and pixi resolves every environment before running any task, so a
# pixi-driven build could never run before the package it produces exists.
# Run this once, then `pixi install`.
set -euo pipefail

cd "$(dirname "$0")/.."

if ! command -v rattler-build >/dev/null 2>&1; then
    echo "rattler-build not found. Install it with one of:" >&2
    echo "  brew install rattler-build" >&2
    echo "  pixi global install rattler-build" >&2
    exit 1
fi

exec rattler-build build --recipe recipe/recipe.yaml --output-dir ./output "$@"
