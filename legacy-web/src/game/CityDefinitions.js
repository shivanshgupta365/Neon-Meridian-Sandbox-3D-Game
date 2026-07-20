const VERIDIA_LAYOUT = Object.freeze([
  ['SUB', 'SUB', 'PARK', 'SUB', 'SUB'],
  ['RETRO', 'COMM', 'COMM', 'COMM', 'MIX'],
  ['RETRO', 'COMM', 'MISSION', 'COMM', 'MOD'],
  ['RETRO', 'COMM', 'PARK', 'MOD', 'MOD'],
  ['SUB', 'MIX', 'SUB', 'SUB', 'SUB']
]);

const VICE_BAY_LAYOUT = Object.freeze([
  ['PARK', 'RETRO', 'RETRO', 'COMM', 'SUB'],
  ['RETRO', 'COMM', 'COMM', 'RETRO', 'SUB'],
  ['RETRO', 'COMM', 'MISSION', 'COMM', 'PARK'],
  ['COMM', 'RETRO', 'COMM', 'RETRO', 'SUB'],
  ['PARK', 'RETRO', 'MIX', 'SUB', 'SUB']
]);

const IRONWOOD_LAYOUT = Object.freeze([
  ['RETRO', 'MOD', 'MOD', 'RETRO', 'MIX'],
  ['MOD', 'COMM', 'MOD', 'COMM', 'RETRO'],
  ['MOD', 'COMM', 'MISSION', 'MOD', 'MOD'],
  ['RETRO', 'MOD', 'COMM', 'MOD', 'RETRO'],
  ['MIX', 'RETRO', 'MOD', 'RETRO', 'PARK']
]);

export const CITY_DEFINITIONS = Object.freeze({
  veridia: Object.freeze({
    id: 'veridia',
    name: 'Veridia Heights',
    chapter: 1,
    layout: VERIDIA_LAYOUT,
    groundColor: 0x566b61,
    playerSpawn: [-3.8, 0, 4.8],
    travelLinks: [
      { id: 'to_vice_bay', destination: 'vice_bay', label: 'Travel to Vice Bay', position: [72, 0, -54] }
    ],
    trafficBudget: 12,
    pedestrianBudget: 18
  }),
  vice_bay: Object.freeze({
    id: 'vice_bay',
    name: 'Vice Bay',
    chapter: 2,
    layout: VICE_BAY_LAYOUT,
    groundColor: 0x526c69,
    playerSpawn: [-65, 0, -54],
    travelLinks: [
      { id: 'to_veridia', destination: 'veridia', label: 'Travel to Veridia Heights', position: [-72, 0, -54] },
      { id: 'to_ironwood', destination: 'ironwood', label: 'Travel to Ironwood City', position: [72, 0, 54] }
    ],
    trafficBudget: 11,
    pedestrianBudget: 20
  }),
  ironwood: Object.freeze({
    id: 'ironwood',
    name: 'Ironwood City',
    chapter: 3,
    layout: IRONWOOD_LAYOUT,
    groundColor: 0x5d6261,
    playerSpawn: [65, 0, 54],
    travelLinks: [
      { id: 'to_vice_bay', destination: 'vice_bay', label: 'Travel to Vice Bay', position: [72, 0, 54] }
    ],
    trafficBudget: 14,
    pedestrianBudget: 16
  })
});

export function getCityDefinition(id) {
  return CITY_DEFINITIONS[id] ?? CITY_DEFINITIONS.veridia;
}
