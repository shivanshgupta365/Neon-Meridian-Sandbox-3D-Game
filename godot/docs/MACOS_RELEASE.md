# Neon Meridian macOS Preview

`scripts/package_macos_dmg.sh` rebuilds the current Godot source and creates
`godot/builds/macos/Neon Meridian 0.1.1.dmg`.

The package contains the Neon Horizon game icon and a matching DMG background.
It is intentionally unsigned because this workspace has no Apple Developer
signing identity. On first launch, Control-click the app in Applications,
choose **Open**, then confirm the macOS prompt.

The 0.1.1 preview includes:

- a 12-class enterable vehicle fleet with calibrated `-Z` driving direction;
- eight lane-graph traffic trips, 20 pooled pedestrians, and non-gory impact
  feedback with knockdown/recovery behavior;
- the always-loaded Meridian Airport district, causeway, static aircraft, and
  Airport Relay delivery contract;
- `V` camera presets, `Esc` settings tabs, `F2` / `Cmd+Shift+Tab` graphics
  shortcuts, day/night modes, accessibility controls, and contextual HUD hints;
- fleet save migration, map expansion, garages, contracts, reputation, and
  camera/traffic/police stability fixes.

This refreshed build additionally includes:

- class-preserving vehicle handling: sport, SUV, van, truck, emergency, and
  service vehicles now retain their own acceleration, braking, steering, grip,
  mass, and garage-preset multipliers;
- a pilotable Meridian Regional aircraft: `E` boards at the airport, `W/S`
  manages throttle, `A/D` turns, `Space` lifts, `Ctrl` descends, and `E` exits
  only after landing and stopping;
- three compact explorable city districts: Neon Strand, Vice Bay, and
  Ironworks, with culling-aware skyline assets, landing zones, and a full map
  that shows all three by default;
- authored city-terminal fades between Neon Strand, Vice Bay, and Ironworks:
  transition travel preserves the current world context and places Rook at the
  destination's authored arrival point;
- enterable Mirage Club, Starlight Atelier, and Iron Holdout rooms, each with
  an explicit return marker, alongside mission offices, shops, garages,
  safehouses, airport terminal prompts, and civilian `F TALK` interactions;
- district-specific coastal promenade/bay and industrial reservoir scenery,
  plus Baylight Run and Foundry Holdout contracts to make city travel useful;
- 34 active citizens/mission agents with distance tiers, and an expanded
  eight-color fleet palette so traffic, service, and parked vehicles do not
  collapse into a monotone street scene;
- flight save/load protection, clear airport apron vehicle bays, controller
  descend support, and map-priority `Esc` handling.
