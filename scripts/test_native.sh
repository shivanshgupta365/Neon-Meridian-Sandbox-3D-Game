#!/bin/sh
set -eu

ROOT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
PROJECT_DIR="$ROOT_DIR/godot"

godot --headless --path "$PROJECT_DIR" --editor --quit
godot --headless --path "$PROJECT_DIR" --script res://tests/test_direction.gd
godot --headless --path "$PROJECT_DIR" --script res://tests/test_runtime_controls.gd
godot --headless --path "$PROJECT_DIR" --script res://tests/test_traffic_system.gd
