<p align="center">
  <img src="godot/assets/branding/neon_horizon_icon.svg" width="136" alt="Neon Horizon NM mark" />
</p>

<h1 align="center">NEON MERIDIAN</h1>

<p align="center">
  <strong>An original neon-coastal sandbox built for Mac.</strong><br />
  <sub>Three cities. A living fleet. Contracts after dark.</sub>
</p>

<p align="center">
  <a href="https://github.com/shivanshgupta365/neon-meridian/releases/tag/v0.1.1"><img src="https://img.shields.io/badge/macOS-v0.1.1-0ae0df?style=flat-square&labelColor=061522" alt="macOS release 0.1.1" /></a>
  <img src="https://img.shields.io/badge/Engine-Godot%204.7.1-75d8ff?style=flat-square&labelColor=061522" alt="Godot 4.7.1" />
  <img src="https://img.shields.io/badge/World-Three%20cities-ff705d?style=flat-square&labelColor=061522" alt="Three city world" />
  <img src="https://img.shields.io/badge/Status-Private%20source-f6c65b?style=flat-square&labelColor=061522" alt="Private source" />
</p>

<p align="center">
  <a href="https://github.com/shivanshgupta365/neon-meridian/releases/tag/v0.1.1"><strong>Download the macOS app</strong></a>
  &nbsp;&middot;&nbsp;
  <a href="#what-is-in-011"><strong>Explore the systems</strong></a>
  &nbsp;&middot;&nbsp;
  <a href="docs/ARCHITECTURE.md"><strong>Read the architecture</strong></a>
</p>

![Neon Strand - original product direction artwork](docs/media/neon-strand.svg)

> **Private commercial source.** Neon Meridian is an original native Godot
> sandbox vertical slice with driving, flight, mission progression, enterable
> spaces, contracts, civilians, and a Mac-first release workflow. It is not
> affiliated with, derived from, or a recreation of any existing game.

## The Meridian At A Glance

| **A living coast** | **Your fleet** |
| --- | --- |
| Three city identities, travel terminals, day/night phases, civilians, traffic, route guidance, interiors, and city-specific activities. | Twelve enterable vehicle classes, traffic takeovers, paint palettes, ownership state, garage access, damage feedback, and airport access. |
| **An after-dark sandbox** | **Built to ship** |
| Contacts, contracts, combat, wanted heat, checkpoints, recovery, shops, mission spaces, and repeatable city play. | Native Godot architecture, original Blender sources, asset provenance, tests, traffic soak checks, and reproducible DMG packaging. |

## Product Visuals

These are original product-direction artworks for the current systems and
creative target. They are not represented as in-engine screenshots.

| World navigation | Enterable vehicle fleet |
| --- | --- |
| ![Three-city world map product artwork](docs/media/city-atlas.svg) | ![Vehicle fleet product artwork](docs/media/vehicle-fleet.svg) |
| **Navigate three connected identities** | **Choose, claim, and customize a ride** |

| Night missions and city systems | Meridian Airport |
| --- | --- |
| ![Night mission product artwork](docs/media/night-protocol.svg) | ![Airport product artwork](docs/media/meridian-airport.svg) |
| **Contracts, heat, objectives, and recovery** | **Cargo routes, terminal access, and a city-edge landmark** |

## Download The macOS App

The current unsigned macOS application is published as a GitHub Release asset:
[Neon Meridian 0.1.1](https://github.com/shivanshgupta365/neon-meridian/releases/tag/v0.1.1).

1. Download `Neon Meridian 0.1.1.dmg` from the release.
2. Open the DMG and drag **Neon Meridian** into Applications.
3. Because this build is unsigned, Control-click the app and choose **Open** on
   first launch. A signed and notarized distribution is a future release step.

The DMG is intentionally attached to the release rather than committed to Git,
so the source repository stays cloneable while the app remains downloadable.

## What Is In 0.1.1

- Three city identities: Neon Strand, Vice Bay, and Ironworks, with terminal
  travel, city-transition fades, district markers, maps, and destination data.
- A 12-class enterable ground-vehicle catalog, mixed traffic, vehicle paint,
  ownership metadata, damage feedback, and an original static airport showcase
  plane and helicopter.
- Camera-relative on-foot controls, custom four-probe arcade vehicle handling,
  flight controls, camera modes, Mac-safe graphics presets, and optional
  day/sunset/night forcing.
- Directed traffic routes, traffic lights, pedestrian yielding, player/NPC
  collision reactions, distance-tiered civilians, and active-city budgets.
- Over-shoulder combat, wanted heat, pickups, safety-tested mission checkpoint
  recovery, contracts, contacts, civilian conversations, shops, garage access,
  and enterable mission spaces.
- A heading-up minimap, pausing `M` map, route guidance, save/load migration,
  accessibility options, and an original 120-second tour composition source.

## Controls

| Context | Action | Input |
| --- | --- | --- |
| On foot | Move / sprint / jump | `WASD` / `Shift` / `Space` |
| Vehicle | Accelerate, brake/reverse, steer, handbrake | `W/S`, `A/D`, `Space` |
| Interaction | Enter or exit / interact | `E` / `F` |
| Combat | Aim / fire / reload / melee | Right mouse / left mouse / `R` / `Q` |
| Camera | Cycle view / orbit / zoom | `V` / mouse / mouse wheel |
| World | Full map / time mode / quality shortcut | `M` / `T` / `F2` or `Cmd+Shift+Tab` |
| Persistence | Quick save / quick load | `F5` / `F9` |
| UI | Pause, settings, release pointer | `Esc` |

Runtime convention: one Godot unit is one meter and local `-Z` is forward for
all player, vehicle, aircraft, and lane-graph roots.

## Source Layout

```text
godot/                 Native Godot project, runtime assets, tests, and docs
godot/src/             Gameplay systems arranged by domain
art-source/            Original Blender source and deterministic asset scripts
legacy-web/            Archived browser prototype, excluded from native runtime
marketing/             Source for the 120-second Neon Meridian tour composition
scripts/               Native test, soak, export, and DMG packaging commands
docs/                  Architecture, product rationale, and release recovery
```

Read [architecture](docs/ARCHITECTURE.md) for system boundaries and runtime
flow, [design rationale](docs/DESIGN_RATIONALE.md) for product decisions and
creative direction, and [releasing](docs/RELEASING.md) for reproducible builds.

## Run And Verify

Godot 4.7.1 and its export templates are required. Blender is only needed to
rebuild original source models.

```sh
./scripts/run_native.sh
./scripts/test_native.sh
./scripts/soak_traffic_30m.sh --diagnostic --ticks=600
```

The native suite covers parser/import health, camera-relative movement, visible
vehicle forward alignment, driving direction, road stability, traffic trips,
map clipping, forced time modes, mission recovery, saves, accessibility,
interiors, flight, impact behavior, city travel, and population tiers.

## Package A macOS DMG

```sh
./scripts/package_macos_dmg.sh
```

The script runs native verification, exports the application, creates the DMG,
and mount-checks bundle metadata and icon resources. Generated builds remain
outside Git and belong in GitHub Releases. See
[releasing](docs/RELEASING.md) for the exact release checklist.

## Asset And Brand Boundaries

Original brand and hero-asset source is kept in `art-source/`. The project also
uses license-audited CC0 support assets; every external or derived asset must be
recorded in [the asset ledger](godot/ASSET_LEDGER.md). Do not add proprietary,
paid, or unverified assets to this repository.

## Legacy Archive

`legacy-web/` preserves the earlier browser experiment. It is not part of the
native application runtime. The current native source is the active project.
