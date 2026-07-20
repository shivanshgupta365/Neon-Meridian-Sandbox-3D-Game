# Neon Meridian

Native Godot 4.7.1 rebuild of the archived Three.js prototype. This repository
currently contains the foundation, benchmark-district, and four-mission vertical
slice delivery gates, not the complete 3 km city or 24-mission campaign.

## Current Milestone

- Neon-coastal benchmark district rebuilt with shared 1K CC0 PBR surfaces,
  layered Art Deco facades, reflective glazing, detailed urban props, shader
  water, shoreline treatment, reflection probes, and distant skyline LODs.
- Forward+ presentation pass with four-split soft shadows, SSAO, SSIL, filmic
  tonemapping, restrained glow, atmospheric depth, and automatic or forced
  day, sunset, and night lighting modes.
- Custom Rook benchmark character with camera-relative movement.
- Spring-arm third-person camera with independent orbit and zoom.
- Custom four-probe `RigidBody3D` arcade vehicle controller.
- Blender-authored hero sedan with visible wheels and lights.
- Directed lane-graph traffic with shortest-path trips and vehicle takeover.
- Ten sidewalk agents with civilian panic and hostile pursuit behavior.
- Original Blender-authored sidearm, over-shoulder aiming, occluded hitscan,
  reloads, melee, hit reactions, and health/ammo HUD.
- A physically enterable Mirage Club benchmark interior.
- Four linked blackout-conspiracy missions with markers and ordered checkpoints.
- Witnessed five-level wanted heat with pursuing police responders and cooldown.
- Heading-up minimap plus a pausing `M` full-district map.
- Night Market ammunition shop, Meridian Motors service bay, economy, and
  versioned quick save/load.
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
| Interact / full map | `F` / `M` |
| Cycle time mode (`AUTO` / `DAY` / `SUNSET` / `NIGHT`) | `T` |
| Quick save / quick load | `F5` / `F9` |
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
headings, visible vehicle-front alignment, throttle/reverse/steering direction,
flat-road suspension stability, non-circular traffic trips, pedestrian facing,
map clipping, forced time modes, population, enterable interiors, combat, and
firearm occlusion.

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

## Delivery Status

Completed: Gates 1–3 (foundation, benchmark district, vertical slice).

Not yet produced: streamed six-district city, full campaign, vehicle/character
catalog, rain, boats/motorcycles, property progression, release signing,
accessibility pass, controller support, and later co-op prototype. See
`godot/docs/ARCHITECTURE.md` for the tested boundaries and next gate.
