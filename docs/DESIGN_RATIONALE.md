# Neon Meridian Product Context And Design Rationale

## Purpose Of This Document

This is an accountable record of product goals, creative direction, and
engineering tradeoffs. It intentionally documents decisions and constraints,
not private step-by-step reasoning.

## Product Context

Neon Meridian is an original low-poly-to-semi-real sandbox concept built for
native macOS and Windows. The near-term product is a polished vertical slice:
enough city, driving, combat, activity, and mission depth to prove the core
loop before attempting a giant open world or multiplayer service.

The target feeling is a readable 1990s-inspired coastal crime sandbox with
bright, distinctive districts and responsive arcade controls. Inspiration is
used only at the level of genre conventions such as city exploration, vehicle
ownership, mission contacts, and police pressure. Maps, names, characters,
art, dialogue, missions, UI, music, and brands remain original.

## Creative Pillars

1. **A city with a mood**: coral sunset, cyan water, Art Deco silhouettes,
   industrial night lighting, and a recognizable Neon Horizon brand rather
   than a generic gray test environment.
2. **Clear arcade control**: every visible front must match physical forward;
   camera-relative walking and a fixed vehicle convention are more valuable
   than complicated simulation.
3. **Dense reasons to stop**: garages, contacts, shops, interiors, contracts,
   civilian conversation, missions, collectibles, and airport landmarks should
   make a compact city feel inhabited.
4. **Escalation with legibility**: wanted heat, missions, traffic behavior,
   combat feedback, and failure/retry flow tell the player what happened and
   what to do next.
5. **Native quality without waste**: visual richness must remain compatible
   with Mac performance budgets, asset provenance, and reproducible packages.

## Major Decisions

### Three city identities before one massive map

The project uses Neon Strand, Vice Bay, and Ironworks as distinct city
identities. This provides travel variety, mission framing, and visual contrast
without requiring all content to update at once. Each identity can own an
activity set, destination pool, landmark palette, and performance budget.
Future world expansion must use streamed sectors and distance activation rather
than increasing the always-active node count.

### Canonical axes over per-asset control fixes

All physical roots face local `-Z`. Import corrections stay inside visual
children. This removes the class of defects where `W` accelerates a car
backward, traffic moves visually in reverse, or a mesh-specific yaw offset
leaks into input logic.

### Custom arcade driving over a stock vehicle body

The game uses a four-probe arcade controller because it can explicitly tune
braking-to-reverse, speed-sensitive steering, grip, impact slowdown, camera
follow, and a stable road height. It is optimized for player readability rather
than realistic tire simulation.

### Destination traffic over decorative loops

Traffic should travel from an origin to a destination through a lane graph,
then select another valid trip or despawn at a boundary. This feels more
credible than repeated circles, makes signals/roadblocks meaningful, and gives
missions reliable route data.

### Original and auditable art pipeline

Brand marks, signature models, and Blender sources are original. Support
assets must have a recorded commercial-safe license. The asset ledger captures
source, modifications, gameplay role, collider, and LOD intent so the project
can be packaged, reviewed, and eventually sold without undocumented content.

### Mobile-scale systems, not full-scope promises

The vertical slice prioritizes reliable actions: explore, talk, enter vehicles,
complete contacts/contracts, survive missions, evade heat, customize/repair
cars, and travel. Co-op, large-scale networking, subscriptions, and campaign
scale stay outside the current release until single-player state, performance,
and save behavior are proven.

## Current Creative Direction

The **Neon Horizon** identity combines a coral sun, cyan waterline, dark
coastal skyline, and NM monogram. Vehicle colors use curated paint palettes to
avoid monotone streets. Interiors use gameplay roles rather than novelty:
clubs host contacts, shops provide supplies, garages change ownership/handling,
and holdouts create defensible mission spaces.

The airport is a readable edge-of-city landmark: a place for cargo contracts,
vehicle service, civilian ambience, a static regional plane, and a static
helicopter. It deliberately does not promise a full flight simulation in every
build.

## Follow-On Priorities

1. Finish real district activation with collision, AI, traffic, and process
   deactivation outside the player radius.
2. Expand mission chains around chase, defense, delivery, escape, and
   investigation rather than growing map size first.
3. Add controller support, accessibility validation, camera/aim presets, and
   clear input remapping.
4. Add richer NPC schedules, faction reputation, business loops, and owned
   vehicle garage rosters.
5. Profile the Mac baseline at every density increase and build signed,
   notarized macOS releases only after stability gates pass.
