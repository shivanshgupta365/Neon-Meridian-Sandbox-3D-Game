# Neon Meridian

Native Godot 4.7.1 rebuild of the archived Three.js prototype. This repository
currently contains the foundation and benchmark-district delivery gates, not the
complete campaign.

## Current Milestone

- Original neon-coastal benchmark district with roads, sidewalks, beach, skyline,
  Art Deco buildings, palms, lighting, and a dynamic day/night cycle.
- Custom Rook benchmark character with camera-relative movement.
- Spring-arm third-person camera with independent orbit and zoom.
- Custom four-probe `RigidBody3D` arcade vehicle controller.
- Blender-authored hero sedan with visible wheels and lights.
- Directed lane-graph traffic with shortest-path trips and vehicle takeover.
- Ten sidewalk agents with civilian panic and hostile pursuit behavior.
- Original Blender-authored sidearm, over-shoulder aiming, occluded hitscan,
  reloads, melee, hit reactions, and health/ammo HUD.
- A physically enterable Mirage Club benchmark interior.
- Native macOS universal and Windows x86_64 export presets.

## Controls

| Action | Input |
| --- | --- |
| Move / drive | `WASD` |
| Sprint | `Shift` |
| Jump / handbrake | `Space` |
| Enter or exit nearest vehicle | `E` |
| Aim / fire | Hold right mouse / left mouse |
| Reload / melee | `R` / `Q` |
| Orbit camera | Mouse movement |
| Zoom camera | Mouse wheel |
| Release mouse | `Esc` |

The runtime convention is fixed: one Godot unit is one meter and local `-Z` is
forward for every character, vehicle, and traffic route.

## Run

Requires Godot 4.7.1 on `PATH`:

```sh
./scripts/run_native.sh
```

## Verify

```sh
./scripts/test_native.sh
```

The suite checks parser/import health, camera-relative movement at multiple
headings, vehicle throttle/reverse/steering direction, non-circular traffic trip
behavior, pedestrian population, enterable interior structure, combat damage,
and firearm occlusion.

## Export

Install the Godot 4.7.1 export templates, then run:

```sh
./scripts/export_native.sh
```

Outputs are generated under `godot/builds/` and intentionally excluded from
Git. macOS exports are unsigned development builds until release signing is
configured.

## Art Pipeline

Blender source files live in `art-source/`; runtime models live in
`godot/assets/models/`. Regenerate the original benchmark vehicle and sidearm
with:

```sh
blender --background --python art-source/scripts/create_neon_sedan.py
blender --background --python art-source/scripts/create_meridian_sidearm.py
```

Commercial use requires preserving license notices and keeping
`LICENSES/ASSET_LEDGER.csv` current for every external asset.

## Legacy Archive

The previous browser prototype and its original asset packs are preserved in
`legacy-web/`. The archive baseline is tagged `legacy-web-final`; it is not part
of the native runtime.
