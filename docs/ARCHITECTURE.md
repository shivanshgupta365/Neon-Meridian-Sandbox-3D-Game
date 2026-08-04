# Neon Meridian Architecture

## Intent

Neon Meridian is structured as a native Godot sandbox vertical slice rather
than one large scene script. The architecture keeps deterministic simulation,
visual presentation, asset ownership, interaction state, and persistence
separate so new districts do not destabilize existing movement or vehicle
systems.

## Runtime Flow

```mermaid
flowchart LR
  I[Input commands] --> P[Player, vehicle, or flight controller]
  P --> C[Collision and movement resolution]
  C --> W[World state]
  W --> T[Traffic and pedestrians]
  W --> M[Missions, contracts, and wanted heat]
  W --> X[Interactions, interiors, and city travel]
  T --> H[HUD, minimap, full map]
  M --> H
  X --> H
  W --> S[Versioned save state]
  W --> R[Presentation: camera, lights, effects]
```

`godot/src/main.gd` is the composition root. It creates and connects domain
systems; it should not own hidden gameplay rules. Runtime modules communicate
through typed state, callbacks, and explicit signals rather than finding and
mutating unrelated scene nodes.

## Project Boundaries

| Area | Ownership | Primary responsibility |
| --- | --- | --- |
| `core/` | Global runtime services | input, settings, accessibility, state conventions |
| `camera/` | Presentation | camera modes, spring-arm behavior, obstruction response |
| `vehicles/` | Drivable entities | factory, class specs, arcade handling, impact feedback, flight |
| `traffic/` | Autonomous road users | lane routes, signals, spacing, destination trips, recovery |
| `npc/` | Civilian and hostile agents | tiers, schedules, reactions, local dialogue anchors |
| `world/` | Geography | city definitions, district activation, day/night, airport, interiors |
| `missions/` | Structured objectives | checkpoints, fail/retry rules, enemy restoration, rewards |
| `sandbox/` | Repeatable play | contacts, contracts, garages, shops, activities, reputation |
| `map/` | Navigation surfaces | minimap, full map, icons, route guidance, bounds clipping |
| `persistence/` | Durable player state | versioned save/migration, vehicle state, settings, checkpoints |
| `ui/` | Player feedback | contextual controls, HUD, pause/settings, failure reasons |

## World And Streaming Model

The active design consists of three named city identities:

- **Neon Strand**: coastal commercial and nightlife benchmark district.
- **Vice Bay**: retro waterfront, contracts, and service activity.
- **Ironworks**: industrial freight, heavier traffic, and holdout activity.

`CityDefinition` declares arrival points, travel terminals, landmarks, and
district styles. `CityManager` owns the current city selection. The transition
system fades presentation during city movement, while `CityDistrict` applies
distance-based detail and simulation activation. The current slice uses
explicit city identities and budgeted district content; later production should
extend that model into sector-owned streamed scenes, never one unbounded world
node.

Airport geometry is always available as a landmark district but uses distance
tiers for runway lights, barriers, props, and presentation nodes. Static
aircraft are showcase/interactions, not flight content unless represented by a
`FlyableAircraft` controller.

## Spatial Conventions

- One world unit equals one meter.
- Godot local `-Z` is the physical forward axis.
- Physics orientation belongs to the entity root.
- Imported visual meshes are corrected once in a visual child, never by
  per-frame input sign changes.
- Player movement is camera-projected onto the horizontal plane.
- Lane graphs use directed edges and lane-center waypoints. Traffic moves using
  its visible forward vector and smooth turn anticipation.

These rules are regression-tested because reversing one imported asset must not
invert the input model for every vehicle.

## Entity Lifecycles

### Player, Vehicle, And Aircraft

The player owns on-foot state until an enterable `VehicleFactory` instance is
claimed. A vehicle preserves its `VehicleSpec` handling, paint, ownership, and
physical root during traffic takeover. Exiting restores the player at a safe
side position. `VehicleImpactSystem` applies rate-limited non-gory effects,
integrity loss, slowdown, and knockdown events. Aircraft are represented by a
separate controller and should not inherit ground-vehicle steering logic.

### Traffic And NPCs

Traffic chooses destination trips from the directed road network rather than
looping a rectangle. It brakes for stop lines, vehicles, and pedestrians, and
uses controlled recovery only after a proven blocked/stuck interval. Pedestrians
use active, reduced, and dormant tiers based on distance and active city. New
population features must be added through tiers and spatial partitioning before
increasing the active budget.

### Interactions And Missions

`WorldInteractionSystem` resolves the nearest valid terminal, building,
contract, shop, garage, or civilian talk target. Mission state owns objective
ordering, failure reason, checkpoint snapshots, restoration of mission actors,
and retry. Sandbox contracts are intentionally separate from chapter missions
so repeatable activities cannot corrupt story prerequisites.

## Presentation And Performance

`ThirdPersonCamera` has independent walking, driving, and flight preferences.
Camera collision uses presentation-only probes rather than general gameplay
colliders to reduce wall-pull jitter. `DayNightSystem` publishes ambient,
sun, fog, emissive, and phase state. Graphics quality changes update both
rendering cost and simulation budgets.

Performance rules:

- Activate NPC/traffic/props by district and distance tier.
- Reuse meshes/materials and batch repeated airport/street detail.
- Keep heavyweight collisions limited to nearby, interactable geometry.
- Keep debug instrumentation separate from normal HUD.
- Measure frame time, physics time, node count, memory, and errors in traffic
  soak tests before raising density or map scale.

## Persistence And Compatibility

`SaveSystem` stores versioned game state: player transform/health/velocity,
vehicle instance data, camera preferences, current city, mission checkpoints,
world state, inventory, wanted state, and sandbox progression. Migrations must
be additive and tested from the prior save version. Checkpoint reloads clear or
restore motion intentionally so a player cannot resume falling or inherit stale
vehicle velocity.

## Verification And Distribution

`scripts/test_native.sh` runs parser/import and targeted gameplay regression
tests. `scripts/soak_traffic_30m.sh` provides bounded traffic diagnostics.
`scripts/package_macos_dmg.sh` runs verification, performs the native export,
creates a branded DMG, and mount-checks its contents. Build artifacts are not
committed; signed or unsigned DMGs are attached to GitHub Releases.
