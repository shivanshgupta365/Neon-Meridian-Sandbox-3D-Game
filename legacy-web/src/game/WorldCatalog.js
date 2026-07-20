export const CITY_ASSET_POOLS = Object.freeze({
  commercial: Object.freeze([
    'building-b',
    'building-d',
    'building-f',
    'building-h',
    'building-k',
    'building-m',
    'building-low-a',
    'building-low-d',
    'building-low-h',
    'building-low-wide-a'
  ]),
  towers: Object.freeze([
    'building-skyscraper-a',
    'building-skyscraper-c',
    'building-skyscraper-e',
    'modular-tower-a',
    'modular-tower-b',
    'modular-tower-c',
    'modular-tower-d'
  ]),
  suburban: Object.freeze([
    'suburban-a',
    'suburban-c',
    'suburban-e',
    'suburban-g',
    'suburban-i',
    'suburban-k',
    'suburban-m',
    'suburban-o',
    'suburban-q',
    'suburban-s',
    'suburban-u',
    'modular-house-a',
    'modular-house-b',
    'modular-house-c'
  ]),
  commercialDetails: Object.freeze([
    'commercial-awning-wide',
    'commercial-overhang-wide',
    'commercial-parasol-a',
    'commercial-parasol-b'
  ]),
  retroDetails: Object.freeze([
    'retro-bench',
    'retro-dumpster-closed',
    'retro-dumpster-open',
    'retro-awning-small',
    'retro-awning-wide',
    'retro-barrier-a',
    'retro-barrier-b',
    'retro-pallet'
  ]),
  trees: Object.freeze([
    'tree-large',
    'tree-small',
    'retro-tree-park-large',
    'retro-tree-park-pine'
  ])
});

export const PARKED_VEHICLE_IDS = Object.freeze([
  'vehicle-sedan',
  'vehicle-sedan-sports',
  'vehicle-suv-luxury',
  'vehicle-delivery',
  'vehicle-truck-flat',
  'vehicle-police',
  'vehicle-ambulance',
  'vehicle-race',
  'vehicle-kart-oobi',
  'vehicle-tractor-shovel',
  'vehicle-firetruck',
  'vehicle-garbage-truck'
]);

export const TRAFFIC_VEHICLE_IDS = Object.freeze([
  'vehicle-hatchback',
  'vehicle-taxi',
  'vehicle-sedan',
  'vehicle-suv',
  'vehicle-van',
  'vehicle-delivery',
  'vehicle-truck',
  'vehicle-police',
  'vehicle-ambulance',
  'vehicle-sedan-sports',
  'vehicle-suv-luxury',
  'vehicle-garbage-truck'
]);

export const CORE_WORLD_ASSET_IDS = Object.freeze([
  'road-straight',
  'road-crossroad',
  'traffic-light',
  'road-barrier',
  'construction-barrier',
  'construction-cone',
  'planter',
  'fence',
  'fence-low',
  'fence-1x4',
  'driveway-long',
  'driveway-short',
  'path-long',
  'path-short',
  'path-stones-long',
  'commercial-awning-wide',
  'commercial-overhang-wide',
  'commercial-parasol-a',
  'commercial-parasol-b',
  'retro-light-single',
  'retro-light-double',
  ...CITY_ASSET_POOLS.commercial,
  ...CITY_ASSET_POOLS.towers,
  ...CITY_ASSET_POOLS.suburban,
  ...CITY_ASSET_POOLS.retroDetails,
  ...CITY_ASSET_POOLS.trees
]);

export const ACTIVE_VEHICLE_IDS = Object.freeze([
  ...new Set([...PARKED_VEHICLE_IDS, ...TRAFFIC_VEHICLE_IDS])
]);
