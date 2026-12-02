#!/bin/zsh
# Regenerates the README images in docs/screens/
set -e
cd "$(dirname "$0")/.."
mkdir -p build
swiftc -parse-as-library Sources/CupDrawing.swift tools/render-screens.swift -o build/render-screens
build/render-screens docs/screens
