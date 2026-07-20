#!/bin/sh
set -eu

ROOT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
PROJECT_DIR="$ROOT_DIR/godot"

mkdir -p "$PROJECT_DIR/builds/macos" "$PROJECT_DIR/builds/windows"
godot --headless --path "$PROJECT_DIR" --export-debug "macOS Apple Silicon"
godot --headless --path "$PROJECT_DIR" --export-debug "Windows x86_64"

printf '%s\n' \
  "macOS: $PROJECT_DIR/builds/macos/Neon Meridian.app" \
  "Windows: $PROJECT_DIR/builds/windows/NeonMeridian.exe"
