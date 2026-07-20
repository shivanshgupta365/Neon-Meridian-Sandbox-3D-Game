#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
DEST="$ROOT/godot/assets/textures/polyhaven"
mkdir -p "$DEST"

fetch() {
  local name="$1"
  local url="$2"
  local expected_md5="$3"
  local target="$DEST/$name"

  curl -LfsS --retry 3 "$url" -o "$target"
  local actual_md5
  actual_md5="$(md5 -q "$target")"
  if [[ "$actual_md5" != "$expected_md5" ]]; then
    echo "Checksum mismatch for $name: $actual_md5" >&2
    exit 1
  fi
}

fetch asphalt_02_diff_1k.jpg https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k/asphalt_02/asphalt_02_diff_1k.jpg fa19772d4817754c3efab708c651f5a8
fetch asphalt_02_nor_gl_1k.jpg https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k/asphalt_02/asphalt_02_nor_gl_1k.jpg 338da8de636ea36133170578cac82e8e
fetch asphalt_02_arm_1k.jpg https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k/asphalt_02/asphalt_02_arm_1k.jpg 33820445f43af5e5ee484674b6939271

fetch concrete_floor_02_diff_1k.jpg https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k/concrete_floor_02/concrete_floor_02_diff_1k.jpg 1cfee53d2f82fa59726ab7ae6a2e8c09
fetch concrete_floor_02_nor_gl_1k.jpg https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k/concrete_floor_02/concrete_floor_02_nor_gl_1k.jpg c2065fd81f571f4e39163ea5661128fb
fetch concrete_floor_02_arm_1k.jpg https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k/concrete_floor_02/concrete_floor_02_arm_1k.jpg 5995ee8efda4e7966a277b3d9049eb2b

fetch coast_sand_01_diff_1k.jpg https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k/coast_sand_01/coast_sand_01_diff_1k.jpg a1e243fc8635806381505c7dc44b192a
fetch coast_sand_01_nor_gl_1k.jpg https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k/coast_sand_01/coast_sand_01_nor_gl_1k.jpg 38bbe6863249a3d20d8417c9db207780
fetch coast_sand_01_arm_1k.jpg https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k/coast_sand_01/coast_sand_01_arm_1k.jpg f044891a328d284c9e7cd46da12fa45d

fetch white_plaster_02_diff_1k.jpg https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k/white_plaster_02/white_plaster_02_diff_1k.jpg 7b10c2686bcfd76d1f309a20fd06b57e
fetch white_plaster_02_nor_gl_1k.jpg https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k/white_plaster_02/white_plaster_02_nor_gl_1k.jpg 55fc03203ebf1dc703a380fde93ff502
fetch white_plaster_02_arm_1k.jpg https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k/white_plaster_02/white_plaster_02_arm_1k.jpg 4a5a080e2421fac4fa602680bef4c8b1

echo "Verified 12 Poly Haven CC0 material maps in $DEST"
