export const CHAPTER_MISSIONS = Object.freeze([
  {
    id: 'chapter1_turf_war',
    title: 'Turf War',
    objective: 'Clear the Black Rats from Central Park.',
    briefing: 'Chief Vance: Park is locked down by Red-Shirts. Clear them out.',
    enemyCount: 10,
    enemyType: 'goon'
  },
  {
    id: 'chapter1_ambush',
    title: 'The Ambush',
    objective: 'Survive and eliminate elite assassins at the intersection.',
    briefing: 'Chief Vance: Elite Black-Shirts are incoming. Hold the line.',
    enemyCount: 8,
    enemyType: 'elite'
  },
  {
    id: 'chapter1_night_shift',
    title: 'Night Shift',
    objective: 'Destroy weapon crates before sunrise.',
    briefing: 'Chief Vance: Hit their crate caches under darkness. Fail if sunrise breaks.',
    crateCount: 4
  },
  {
    id: 'chapter1_defend_diner',
    title: 'Defend the Diner',
    objective: 'Defend the diner from incoming waves.',
    briefing: 'Chief Vance: They are storming the diner. Support drops are live.',
    waveCount: 3,
    waveSize: 6,
    defendSeconds: 80
  },
  {
    id: 'chapter1_big_cheese',
    title: 'The Big Cheese',
    objective: 'Defeat The Big Cheese in hand-to-hand combat.',
    briefing: 'Chief Vance: Boss is stepping out. End this now.',
    bossHealth: 380
  }
]);

export const CITY_MISSION_CHAPTERS = Object.freeze({
  veridia: CHAPTER_MISSIONS,
  vice_bay: Object.freeze([
    { id: 'vice_dockside_tail', title: 'Dockside Tail', objective: 'Tail the smuggler to the marina without losing him.', type: 'chase', rewards: { money: 220 } },
    { id: 'vice_midnight_delivery', title: 'Midnight Delivery', objective: 'Deliver the sealed package before midnight.', type: 'delivery', rewards: { money: 260 } },
    { id: 'vice_pier_ambush', title: 'Pier Ambush', objective: 'Survive the pier ambush and recover the manifest.', type: 'combat', rewards: { money: 300 } },
    { id: 'vice_convoy_break', title: 'Convoy Break', objective: 'Intercept three smuggling vehicles.', type: 'vehicle_combat', rewards: { money: 360 } },
    { id: 'vice_harbor_escape', title: 'Harbor Escape', objective: 'Escape Vice Bay with a three-star wanted level.', type: 'wanted_escape', rewards: { money: 500 } }
  ]),
  ironwood: Object.freeze([
    { id: 'ironwood_yard_recon', title: 'Yard Recon', objective: 'Photograph the three marked depot entrances.', type: 'checkpoints', rewards: { money: 240 } },
    { id: 'ironwood_heavy_lift', title: 'Heavy Lift', objective: 'Steal the utility truck and reach the safe garage.', type: 'vehicle_theft', rewards: { money: 320 } },
    { id: 'ironwood_factory_defense', title: 'Factory Defense', objective: 'Defend the workers during evacuation.', type: 'defense', rewards: { money: 380 } },
    { id: 'ironwood_roadblock_run', title: 'Roadblock Run', objective: 'Break through the industrial roadblocks.', type: 'race', rewards: { money: 440 } },
    { id: 'ironwood_protocol_finale', title: 'Protocol Finale', objective: 'Stop the armored convoy and lose the police pursuit.', type: 'convoy', rewards: { money: 650 } }
  ])
});

export function getMissionByIndex(index) {
  return CHAPTER_MISSIONS[index] ?? null;
}
