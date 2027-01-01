#!/usr/bin/env bash
set -euo pipefail

BUILD_DIR="${1:-build}"
APP_RESOURCES="$BUILD_DIR/Shattered4D.app/Contents/Resources"
SHADER_SRC="shaders/MetalWireframe.metal"

mkdir -p "$BUILD_DIR/shaders" "$APP_RESOURCES"

# Compile .metal -> .air -> default.metallib (catches shader errors at build time)
xcrun -sdk macosx metal -c "$SHADER_SRC" -o "$BUILD_DIR/shaders/MetalWireframe.air"
xcrun -sdk macosx metallib "$BUILD_DIR/shaders/MetalWireframe.air" -o "$APP_RESOURCES/default.metallib"

echo "[Shattered4D] Bundled default.metallib into $APP_RESOURCES"
