# Neon Meridian Native Architecture

## Runtime Boundaries

- `main.gd` composes systems and owns transfer between Rook and vehicles.
- `AxisConventions` is the only direction authority: meter units, `+Y` up,
  local `-Z` forward.
- `RookController`, `ArcadeVehicle`, and `TrafficSystem` own fixed-step motion.
- `ThirdPersonCamera` follows physics-interpolated targets through a camera-only
  spring-arm probe.
- `BenchmarkDistrict` owns authored geometry and static collision for the first
  production benchmark.
- `PedestrianSystem` owns sidewalk routes; `WantedSystem` owns police responders.
- `CombatSystem` owns aim/fire/reload/melee and world-occluded hitscan.
- `MissionSystem` owns objective progression and mission markers.
- `WorldInteractionSystem` owns shops, garages, and economy mutations.
- `MapSystem` renders state but never mutates simulation state except pause.
- `SaveSystem` converts live state to and from JSON-safe `SaveGameV1` data.

## Vertical Slice Missions

1. `BLACKOUT ARRIVAL`: reach Mirage Club and collect the encrypted courier case.
2. `DEAD DROP DRIVE`: take a vehicle and clear three ordered checkpoints.
3. `VIPER'S TOLL`: return to Mirage and neutralize two faction hostiles.
4. `CLEAN EXIT`: break police sight and lose the resulting wanted heat.

## SaveGameV1

The current snapshot stores:

- schema version and current benchmark city id
- player position, yaw, and health
- simulation time
- magazine and reserve ammunition
- cash
- wanted heat and last witnessed position
- mission stage, checkpoint, and hostile objective progress

Scene nodes, RIDs, resources, and transient police/traffic instances are never
serialized.

## Gate 4 Entry Criteria

City production starts from this checkpoint only after these continue passing:

- all direction and live physics tests
- 240-frame clean startup smoke
- traffic trip and takeover tests
- combat damage and occlusion tests
- complete mission/wanted/map/save integration test
- native macOS and Windows debug exports

Gate 4 should introduce `WorldSectorDefinition`, `SectorStreamer`, and a baked
lane graph per district. It must not expand `BenchmarkDistrict` into a monolith.
