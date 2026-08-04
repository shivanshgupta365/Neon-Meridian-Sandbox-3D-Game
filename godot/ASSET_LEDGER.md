# Neon Meridian Asset Ledger

This ledger records every vehicle and airport model introduced for the Neon
Strand plus Meridian Airport vertical slice. All runtime vehicle roots use
canonical `-Z` physical forward; imported visuals are children of that root.

| Runtime id | Source and license | Derived runtime asset | SHA-256 | Collider / LOD | Gameplay role |
| --- | --- | --- | --- | --- | --- |
| `sedan` | Original Neon Meridian source, `art-source/vehicles/neon_sedan.blend` | `assets/models/neon_sedan.glb` | `4a61b62ae7ac82ba6dd300533d101a256ee20f42c3a14cacce0c29b92b112a5e` | 1.82 x 0.38 x 4.08 box; LOD0 | Player hero sedan, traffic, garage |
| `sports_sedan` | Kenney Car Kit, CC0 1.0 | `assets/models/vehicles/sedan-sports.glb` | `2889c428ca1dd9c975c3ff760eb8757883490410555ab60b818f712f583826d6` | 1.86 x 0.42 x 4.35 box; LOD0 | Traffic and garage |
| `sports_hatch` | Kenney Car Kit, CC0 1.0 | `assets/models/vehicles/hatchback-sports.glb` | `bd5c9d4c3b4bdd254a66b8426563a68b1487ae7a5076df3a2488e6ffed7be64f` | 1.80 x 0.42 x 4.05 box; LOD0 | Traffic and garage |
| `suv` | Kenney Car Kit, CC0 1.0 | `assets/models/vehicles/suv-luxury.glb` | `9e2a79dc050189d4555a88d2e9da0f30ff946ba74f1d43b5b3bda3c193d1f7d7` | 2.04 x 0.52 x 4.65 box; LOD0 | Traffic, airport, garage |
| `taxi` | Kenney Car Kit, CC0 1.0 | `assets/models/vehicles/taxi.glb` | `3803539718ffd3b84b515dbce8ed6b489f1ff5be58edb1903d2c5db5c584bdc7` | 1.85 x 0.42 x 4.25 box; LOD0 | Traffic and taxi activity |
| `van` | Kenney Car Kit, CC0 1.0 | `assets/models/vehicles/van.glb` | `ed4ed56e8e5ed98db050af09ed2062b3b6bb7b93eab1e563cb6774b387b233a1` | 2.02 x 0.55 x 4.85 box; LOD0 | Traffic and airport service |
| `delivery_van` | Kenney Car Kit, CC0 1.0 | `assets/models/vehicles/delivery.glb` | `426a3e3a2c242c05c889b1445ba02ef95b2c8b7cd6f597e1275ef736a826014b` | 2.00 x 0.58 x 5.10 box; LOD0 | Traffic and Airport Relay contract |
| `truck` | Kenney Car Kit, CC0 1.0 | `assets/models/vehicles/truck.glb` | `5e1bc66c343501dd7d5734b57e672dd949bf95d7abdce680c6508cef99d374f8` | 2.22 x 0.66 x 5.85 box; LOD0 | Enterable airport service vehicle |
| `flatbed` | Kenney Car Kit, CC0 1.0 | `assets/models/vehicles/truck-flat.glb` | `4279862f2442e96c6603c514edf50bfb932707545695d8c4747611cd3796cf3b` | 2.22 x 0.66 x 5.95 box; LOD0 | Enterable airport service vehicle |
| `garbage` | Kenney Car Kit, CC0 1.0 | `assets/models/vehicles/garbage-truck.glb` | `6f2943e0ba4c6d86eb69a9243224259d6e0f169f474228439cda0579d49d3509` | 2.30 x 0.72 x 6.20 box; LOD0 | Enterable city service vehicle |
| `ambulance` | Kenney Car Kit, CC0 1.0 | `assets/models/vehicles/ambulance.glb` | `9e429e2b6202c0d78d0c38b2adbaae6b77716bb2a0f6fbb2811556e1fb31edba` | 2.08 x 0.62 x 5.35 box; LOD0 | Enterable emergency airport vehicle |
| `police` | Kenney Car Kit, CC0 1.0 | `assets/models/vehicles/police.glb` | `a617b880594f56239b7ac4cf6fd4d74ebdae3ba6c5d842e77c76a5906eff352a` | 1.88 x 0.44 x 4.32 box; LOD0 | Traffic and police response |
| `regional_aircraft` | Original Blender source, `art-source/vehicles/meridian_regional.blend` | `assets/models/airport/meridian_regional.glb` | `19f972c97bcdbfbd1f9c56703de543d0034d2b99e8d8a7265477155424ea6233` | 13.5 x 2.5 x 18.0 CharacterBody collision; canonical -Z flight root | Enterable airport aircraft with lightweight arcade flight; land and stop before exit/save |
| `harbor_helicopter` | Original Blender source, `art-source/vehicles/harbor_helicopter.blend` | `assets/models/airport/harbor_helicopter.glb` | `97b3e08b9eb892cb6cce2a150907648f76e949276dd597bbd53731f6c9d00f97` | 6.5 x 4.0 x 7.5 box; visibility tier 155 m | Static airport inspection set piece; non-drivable |

Kenney source location retained in this repository:
`legacy-web/kenney_car-kit/`, including its `License.txt`. The shared
`Textures/colormap.png` is copied next to the native vehicle GLBs so Godot can
resolve the GLB texture references without a runtime fetch.

Airport repeated details are built through `MultiMeshInstance3D` for runway
lights and distance-budgeted nodes for perimeter and terminal details. The
airport itself remains loaded while these nonessential details cull beyond
155 meters.

## Vehicle orientation calibration

The original Neon sedan is authored with `-Z` visual forward and uses no visual
rotation offset. Every imported Kenney vehicle is authored with `+Z` visual
forward; its `VehicleSpec` applies a one-time `PI` visual-child yaw correction
and a model-specific scale derived from its source GLB bounding length. Physics,
input, traffic, collisions, and save transforms remain on the unrotated root.
