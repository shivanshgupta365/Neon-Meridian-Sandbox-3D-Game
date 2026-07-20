import { CITY_DEFINITIONS } from './CityDefinitions.js';

const ROAD_CENTERS = Object.freeze([-54, -18, 18, 54]);
const ROAD_EXTENT = 79.5;

function createRoadPolylines() {
  const roads = [];
  for (const center of ROAD_CENTERS) {
    roads.push([{ x: -ROAD_EXTENT, z: center }, { x: ROAD_EXTENT, z: center }]);
    roads.push([{ x: center, z: -ROAD_EXTENT }, { x: center, z: ROAD_EXTENT }]);
  }
  return roads;
}

function createDistricts(layout) {
  const centers = [-72, -36, 0, 36, 72];
  return layout.flatMap((row, rowIndex) => row.map((type, colIndex) => ({
    id: `${rowIndex}_${colIndex}`,
    type,
    center: { x: centers[colIndex], z: centers[rowIndex] },
    size: 17
  })));
}

const REGIONAL_POSITIONS = Object.freeze({
  veridia: { x: -235, z: -120 },
  vice_bay: { x: -55, z: 170 },
  ironwood: { x: 255, z: -30 }
});

const LANDMARKS = Object.freeze({
  veridia: [
    { id: 'central_park', type: 'park', label: 'Central Park', position: { x: 0, z: 0 } },
    { id: 'vh_diner', type: 'shop', label: 'Downtown Diner', position: { x: -18, z: 18 } },
    { id: 'vh_police', type: 'police', label: 'VHPD', position: { x: 54, z: -18 } },
    { id: 'vh_garage', type: 'garage', label: 'Veridia Garage', position: { x: 44, z: -36 } }
  ],
  vice_bay: [
    { id: 'vice_marina', type: 'activity', label: 'Vice Marina', position: { x: -54, z: 54 } },
    { id: 'vice_club', type: 'shop', label: 'Neon Row', position: { x: 18, z: -18 } },
    { id: 'vice_race', type: 'activity', label: 'Coastal Race', position: { x: 54, z: 18 } },
    { id: 'vice_garage', type: 'garage', label: 'Vice Customs', position: { x: -18, z: 54 } }
  ],
  ironwood: [
    { id: 'iron_depot', type: 'activity', label: 'Truck Depot', position: { x: -54, z: 18 } },
    { id: 'iron_factory', type: 'mission', label: 'Foundry', position: { x: 18, z: 18 } },
    { id: 'iron_yard', type: 'activity', label: 'Construction Yard', position: { x: 54, z: -54 } },
    { id: 'iron_garage', type: 'garage', label: 'Heavy Works', position: { x: 36, z: 54 } }
  ]
});

export const MAP_DEFINITIONS = Object.freeze(Object.fromEntries(
  Object.entries(CITY_DEFINITIONS).map(([id, city]) => [id, Object.freeze({
    id,
    name: city.name,
    regionalPosition: REGIONAL_POSITIONS[id],
    bounds: { halfSize: 86 },
    roadPolylines: createRoadPolylines(),
    districts: createDistricts(city.layout),
    landmarks: LANDMARKS[id],
    travelLinks: city.travelLinks.map((link) => ({
      ...link,
      position: { x: link.position[0], z: link.position[2] }
    }))
  })])
));

export const REGIONAL_LINKS = Object.freeze([
  ['veridia', 'vice_bay'],
  ['vice_bay', 'ironwood']
]);

export { ROAD_CENTERS };
