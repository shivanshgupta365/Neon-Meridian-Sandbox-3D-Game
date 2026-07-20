import { VEHICLE_SPECS } from './VehicleCatalog.js';
import { ACTIVE_VEHICLE_IDS, CORE_WORLD_ASSET_IDS } from './WorldCatalog.js';

const VEHICLE_FILE_BY_ID = Object.freeze({
  'vehicle-ambulance': 'ambulance.glb',
  'vehicle-box': 'box.glb',
  'vehicle-delivery': 'delivery.glb',
  'vehicle-delivery-flat': 'delivery-flat.glb',
  'vehicle-firetruck': 'firetruck.glb',
  'vehicle-garbage-truck': 'garbage-truck.glb',
  'vehicle-hatchback': 'hatchback-sports.glb',
  'vehicle-kart-oobi': 'kart-oobi.glb',
  'vehicle-kart-oodi': 'kart-oodi.glb',
  'vehicle-kart-ooli': 'kart-ooli.glb',
  'vehicle-kart-oopi': 'kart-oopi.glb',
  'vehicle-kart-oozi': 'kart-oozi.glb',
  'vehicle-police': 'police.glb',
  'vehicle-race-future': 'race-future.glb',
  'vehicle-race': 'race.glb',
  'vehicle-sedan': 'sedan.glb',
  'vehicle-sedan-sports': 'sedan-sports.glb',
  'vehicle-suv-luxury': 'suv-luxury.glb',
  'vehicle-suv': 'suv.glb',
  'vehicle-taxi': 'taxi.glb',
  'vehicle-tractor-police': 'tractor-police.glb',
  'vehicle-tractor-shovel': 'tractor-shovel.glb',
  'vehicle-tractor': 'tractor.glb',
  'vehicle-truck-flat': 'truck-flat.glb',
  'vehicle-truck': 'truck.glb',
  'vehicle-van': 'van.glb'
});

export const ASSETS = {
  player: [
    { id: 'character-base', type: 'fbx', path: '/kenney_animated-characters-protagonists/Model/characterMedium.fbx', targetSize: 1.8, axis: 'y' }
  ],
  animations: [
    { id: 'anim-idle', type: 'fbx', path: '/kenney_animated-characters-protagonists/Animations/idle.fbx' },
    { id: 'anim-run', type: 'fbx', path: '/kenney_animated-characters-protagonists/Animations/run.fbx' },
    { id: 'anim-jump', type: 'fbx', path: '/kenney_animated-characters-protagonists/Animations/jump.fbx' }
  ],
  weapons: [
    { id: 'weapon-blaster-a', type: 'glb', path: '/kenney_blaster-kit/Models/GLB format/blaster-a.glb', targetSize: 0.62, axis: 'z' },
    { id: 'weapon-blaster-p', type: 'glb', path: '/kenney_blaster-kit/Models/GLB format/blaster-p.glb', targetSize: 1.05, axis: 'z' },
    { id: 'weapon-crate-small', type: 'glb', path: '/kenney_blaster-kit/Models/GLB format/crate-small.glb', targetSize: 1.1, axis: 'max' },
    { id: 'weapon-crate-wide', type: 'glb', path: '/kenney_blaster-kit/Models/GLB format/crate-wide.glb', targetSize: 1.6, axis: 'max' },
    { id: 'weapon-clip-small', type: 'glb', path: '/kenney_blaster-kit/Models/GLB format/clip-small.glb', targetSize: 0.3, axis: 'max' },
    { id: 'weapon-clip-large', type: 'glb', path: '/kenney_blaster-kit/Models/GLB format/clip-large.glb', targetSize: 0.42, axis: 'max' }
  ],
  textures: [
    { id: 'skin-skater-male', type: 'texture', path: '/kenney_animated-characters-protagonists/Skins/skaterMaleA.png' },
    { id: 'skin-skater-female', type: 'texture', path: '/kenney_animated-characters-protagonists/Skins/skaterFemaleA.png' },
    { id: 'skin-criminal', type: 'texture', path: '/kenney_animated-characters-protagonists/Skins/criminalMaleA.png' },
    { id: 'skin-cyborg-female', type: 'texture', path: '/kenney_animated-characters-protagonists/Skins/cyborgFemaleA.png' }
  ],
  vehicles: [
    ...VEHICLE_SPECS.map((vehicle) => ({
      id: vehicle.id,
      type: 'glb',
      path: `/kenney_car-kit/Models/GLB format/${VEHICLE_FILE_BY_ID[vehicle.id]}`,
      targetSize: vehicle.scaleTarget,
      axis: 'z'
    }))
  ],
  roads: [
    { id: 'road-straight', type: 'glb', path: '/kenney_city-kit-roads/Models/GLB format/road-straight.glb', targetSize: 18, axis: 'x' },
    { id: 'road-crossroad', type: 'glb', path: '/kenney_city-kit-roads/Models/GLB format/road-crossroad.glb', targetSize: 18, axis: 'x' },
    { id: 'traffic-light', type: 'glb', path: '/kenney_city-kit-roads/Models/GLB format/light-square.glb', targetSize: 4, axis: 'y' },
    { id: 'road-barrier', type: 'glb', path: '/kenney_city-kit-roads/Models/GLB format/road-side-barrier.glb', targetSize: 4.8, axis: 'x' },
    { id: 'construction-barrier', type: 'glb', path: '/kenney_city-kit-roads/Models/GLB format/construction-barrier.glb', targetSize: 2.8, axis: 'x' },
    { id: 'construction-cone', type: 'glb', path: '/kenney_city-kit-roads/Models/GLB format/construction-cone.glb', targetSize: 0.7, axis: 'y' }
  ],
  buildingsCommercial: [
    { id: 'building-a', type: 'glb', path: '/kenney_city-kit-commercial_2/Models/GLB format/building-a.glb', targetSize: 12, axis: 'y' },
    { id: 'building-b', type: 'glb', path: '/kenney_city-kit-commercial_2/Models/GLB format/building-b.glb', targetSize: 14, axis: 'y' },
    { id: 'building-c', type: 'glb', path: '/kenney_city-kit-commercial_2/Models/GLB format/building-c.glb', targetSize: 15, axis: 'y' },
    { id: 'building-d', type: 'glb', path: '/kenney_city-kit-commercial_2/Models/GLB format/building-d.glb', targetSize: 16, axis: 'y' },
    { id: 'building-e', type: 'glb', path: '/kenney_city-kit-commercial_2/Models/GLB format/building-e.glb', targetSize: 16, axis: 'y' },
    { id: 'building-f', type: 'glb', path: '/kenney_city-kit-commercial_2/Models/GLB format/building-f.glb', targetSize: 18, axis: 'y' },
    { id: 'building-g', type: 'glb', path: '/kenney_city-kit-commercial_2/Models/GLB format/building-g.glb', targetSize: 18, axis: 'y' },
    { id: 'building-h', type: 'glb', path: '/kenney_city-kit-commercial_2/Models/GLB format/building-h.glb', targetSize: 17, axis: 'y' },
    { id: 'building-i', type: 'glb', path: '/kenney_city-kit-commercial_2/Models/GLB format/building-i.glb', targetSize: 15, axis: 'y' },
    { id: 'building-j', type: 'glb', path: '/kenney_city-kit-commercial_2/Models/GLB format/building-j.glb', targetSize: 15, axis: 'y' },
    { id: 'building-k', type: 'glb', path: '/kenney_city-kit-commercial_2/Models/GLB format/building-k.glb', targetSize: 15, axis: 'y' },
    { id: 'building-l', type: 'glb', path: '/kenney_city-kit-commercial_2/Models/GLB format/building-l.glb', targetSize: 16, axis: 'y' },
    { id: 'building-m', type: 'glb', path: '/kenney_city-kit-commercial_2/Models/GLB format/building-m.glb', targetSize: 14, axis: 'y' },
    { id: 'building-n', type: 'glb', path: '/kenney_city-kit-commercial_2/Models/GLB format/building-n.glb', targetSize: 14, axis: 'y' },
    { id: 'building-low-a', type: 'glb', path: '/kenney_city-kit-commercial_2/Models/GLB format/low-detail-building-a.glb', targetSize: 11, axis: 'y' },
    { id: 'building-low-b', type: 'glb', path: '/kenney_city-kit-commercial_2/Models/GLB format/low-detail-building-b.glb', targetSize: 11, axis: 'y' },
    { id: 'building-low-c', type: 'glb', path: '/kenney_city-kit-commercial_2/Models/GLB format/low-detail-building-c.glb', targetSize: 11, axis: 'y' },
    { id: 'building-low-d', type: 'glb', path: '/kenney_city-kit-commercial_2/Models/GLB format/low-detail-building-d.glb', targetSize: 12, axis: 'y' },
    { id: 'building-low-e', type: 'glb', path: '/kenney_city-kit-commercial_2/Models/GLB format/low-detail-building-e.glb', targetSize: 12, axis: 'y' },
    { id: 'building-low-f', type: 'glb', path: '/kenney_city-kit-commercial_2/Models/GLB format/low-detail-building-f.glb', targetSize: 12, axis: 'y' },
    { id: 'building-low-g', type: 'glb', path: '/kenney_city-kit-commercial_2/Models/GLB format/low-detail-building-g.glb', targetSize: 11, axis: 'y' },
    { id: 'building-low-h', type: 'glb', path: '/kenney_city-kit-commercial_2/Models/GLB format/low-detail-building-h.glb', targetSize: 11, axis: 'y' },
    { id: 'building-low-i', type: 'glb', path: '/kenney_city-kit-commercial_2/Models/GLB format/low-detail-building-i.glb', targetSize: 11, axis: 'y' },
    { id: 'building-low-j', type: 'glb', path: '/kenney_city-kit-commercial_2/Models/GLB format/low-detail-building-j.glb', targetSize: 11, axis: 'y' },
    { id: 'building-low-k', type: 'glb', path: '/kenney_city-kit-commercial_2/Models/GLB format/low-detail-building-k.glb', targetSize: 11, axis: 'y' },
    { id: 'building-low-l', type: 'glb', path: '/kenney_city-kit-commercial_2/Models/GLB format/low-detail-building-l.glb', targetSize: 11, axis: 'y' },
    { id: 'building-low-m', type: 'glb', path: '/kenney_city-kit-commercial_2/Models/GLB format/low-detail-building-m.glb', targetSize: 11, axis: 'y' },
    { id: 'building-low-n', type: 'glb', path: '/kenney_city-kit-commercial_2/Models/GLB format/low-detail-building-n.glb', targetSize: 11, axis: 'y' },
    { id: 'building-low-wide-a', type: 'glb', path: '/kenney_city-kit-commercial_2/Models/GLB format/low-detail-building-wide-a.glb', targetSize: 13, axis: 'y' },
    { id: 'building-low-wide-b', type: 'glb', path: '/kenney_city-kit-commercial_2/Models/GLB format/low-detail-building-wide-b.glb', targetSize: 13, axis: 'y' },
    { id: 'building-skyscraper-a', type: 'glb', path: '/kenney_city-kit-commercial_2/Models/GLB format/building-skyscraper-a.glb', targetSize: 26, axis: 'y' },
    { id: 'building-skyscraper-b', type: 'glb', path: '/kenney_city-kit-commercial_2/Models/GLB format/building-skyscraper-b.glb', targetSize: 28, axis: 'y' },
    { id: 'building-skyscraper-c', type: 'glb', path: '/kenney_city-kit-commercial_2/Models/GLB format/building-skyscraper-c.glb', targetSize: 28, axis: 'y' },
    { id: 'building-skyscraper-d', type: 'glb', path: '/kenney_city-kit-commercial_2/Models/GLB format/building-skyscraper-d.glb', targetSize: 27, axis: 'y' },
    { id: 'building-skyscraper-e', type: 'glb', path: '/kenney_city-kit-commercial_2/Models/GLB format/building-skyscraper-e.glb', targetSize: 29, axis: 'y' }
  ],
  buildingsSuburban: [
    { id: 'suburban-a', type: 'glb', path: '/kenney_city-kit-suburban_20/Models/GLB format/building-type-a.glb', targetSize: 8.5, axis: 'y' },
    { id: 'suburban-b', type: 'glb', path: '/kenney_city-kit-suburban_20/Models/GLB format/building-type-b.glb', targetSize: 8.6, axis: 'y' },
    { id: 'suburban-c', type: 'glb', path: '/kenney_city-kit-suburban_20/Models/GLB format/building-type-c.glb', targetSize: 8.8, axis: 'y' },
    { id: 'suburban-d', type: 'glb', path: '/kenney_city-kit-suburban_20/Models/GLB format/building-type-d.glb', targetSize: 9.5, axis: 'y' },
    { id: 'suburban-e', type: 'glb', path: '/kenney_city-kit-suburban_20/Models/GLB format/building-type-e.glb', targetSize: 9.3, axis: 'y' },
    { id: 'suburban-f', type: 'glb', path: '/kenney_city-kit-suburban_20/Models/GLB format/building-type-f.glb', targetSize: 9.0, axis: 'y' },
    { id: 'suburban-g', type: 'glb', path: '/kenney_city-kit-suburban_20/Models/GLB format/building-type-g.glb', targetSize: 9.1, axis: 'y' },
    { id: 'suburban-h', type: 'glb', path: '/kenney_city-kit-suburban_20/Models/GLB format/building-type-h.glb', targetSize: 8.9, axis: 'y' },
    { id: 'suburban-i', type: 'glb', path: '/kenney_city-kit-suburban_20/Models/GLB format/building-type-i.glb', targetSize: 8.8, axis: 'y' },
    { id: 'suburban-j', type: 'glb', path: '/kenney_city-kit-suburban_20/Models/GLB format/building-type-j.glb', targetSize: 8.8, axis: 'y' },
    { id: 'suburban-k', type: 'glb', path: '/kenney_city-kit-suburban_20/Models/GLB format/building-type-k.glb', targetSize: 8.2, axis: 'y' },
    { id: 'suburban-l', type: 'glb', path: '/kenney_city-kit-suburban_20/Models/GLB format/building-type-l.glb', targetSize: 8.9, axis: 'y' },
    { id: 'suburban-m', type: 'glb', path: '/kenney_city-kit-suburban_20/Models/GLB format/building-type-m.glb', targetSize: 8.8, axis: 'y' },
    { id: 'suburban-n', type: 'glb', path: '/kenney_city-kit-suburban_20/Models/GLB format/building-type-n.glb', targetSize: 9.1, axis: 'y' },
    { id: 'suburban-o', type: 'glb', path: '/kenney_city-kit-suburban_20/Models/GLB format/building-type-o.glb', targetSize: 9.2, axis: 'y' },
    { id: 'suburban-p', type: 'glb', path: '/kenney_city-kit-suburban_20/Models/GLB format/building-type-p.glb', targetSize: 9.2, axis: 'y' },
    { id: 'suburban-q', type: 'glb', path: '/kenney_city-kit-suburban_20/Models/GLB format/building-type-q.glb', targetSize: 9.4, axis: 'y' },
    { id: 'suburban-r', type: 'glb', path: '/kenney_city-kit-suburban_20/Models/GLB format/building-type-r.glb', targetSize: 9.1, axis: 'y' },
    { id: 'suburban-s', type: 'glb', path: '/kenney_city-kit-suburban_20/Models/GLB format/building-type-s.glb', targetSize: 9.5, axis: 'y' },
    { id: 'suburban-t', type: 'glb', path: '/kenney_city-kit-suburban_20/Models/GLB format/building-type-t.glb', targetSize: 9.0, axis: 'y' },
    { id: 'suburban-u', type: 'glb', path: '/kenney_city-kit-suburban_20/Models/GLB format/building-type-u.glb', targetSize: 9.4, axis: 'y' }
  ],
  buildingsModular: [
    { id: 'modular-house-a', type: 'glb', path: '/kenney_modular-buildings/Models/GLB format/building-sample-house-a.glb', targetSize: 8.4, axis: 'y' },
    { id: 'modular-house-b', type: 'glb', path: '/kenney_modular-buildings/Models/GLB format/building-sample-house-b.glb', targetSize: 8.8, axis: 'y' },
    { id: 'modular-house-c', type: 'glb', path: '/kenney_modular-buildings/Models/GLB format/building-sample-house-c.glb', targetSize: 8.9, axis: 'y' },
    { id: 'modular-tower-a', type: 'glb', path: '/kenney_modular-buildings/Models/GLB format/building-sample-tower-a.glb', targetSize: 18, axis: 'y' },
    { id: 'modular-tower-b', type: 'glb', path: '/kenney_modular-buildings/Models/GLB format/building-sample-tower-b.glb', targetSize: 20, axis: 'y' },
    { id: 'modular-tower-c', type: 'glb', path: '/kenney_modular-buildings/Models/GLB format/building-sample-tower-c.glb', targetSize: 22, axis: 'y' },
    { id: 'modular-tower-d', type: 'glb', path: '/kenney_modular-buildings/Models/GLB format/building-sample-tower-d.glb', targetSize: 24, axis: 'y' }
  ],
  props: [
    { id: 'planter', type: 'glb', path: '/kenney_city-kit-suburban_20/Models/GLB format/planter.glb', targetSize: 1.2, axis: 'x' },
    { id: 'fence', type: 'glb', path: '/kenney_city-kit-suburban_20/Models/GLB format/fence.glb', targetSize: 6.0, axis: 'x' },
    { id: 'fence-1x2', type: 'glb', path: '/kenney_city-kit-suburban_20/Models/GLB format/fence-1x2.glb', targetSize: 3.0, axis: 'x' },
    { id: 'fence-low', type: 'glb', path: '/kenney_city-kit-suburban_20/Models/GLB format/fence-low.glb', targetSize: 6.0, axis: 'x' },
    { id: 'fence-1x3', type: 'glb', path: '/kenney_city-kit-suburban_20/Models/GLB format/fence-1x3.glb', targetSize: 4.2, axis: 'x' },
    { id: 'fence-1x4', type: 'glb', path: '/kenney_city-kit-suburban_20/Models/GLB format/fence-1x4.glb', targetSize: 5.3, axis: 'x' },
    { id: 'fence-2x2', type: 'glb', path: '/kenney_city-kit-suburban_20/Models/GLB format/fence-2x2.glb', targetSize: 4.8, axis: 'x' }
    ,
    { id: 'fence-2x3', type: 'glb', path: '/kenney_city-kit-suburban_20/Models/GLB format/fence-2x3.glb', targetSize: 5.1, axis: 'x' },
    { id: 'fence-3x2', type: 'glb', path: '/kenney_city-kit-suburban_20/Models/GLB format/fence-3x2.glb', targetSize: 5.1, axis: 'x' },
    { id: 'fence-3x3', type: 'glb', path: '/kenney_city-kit-suburban_20/Models/GLB format/fence-3x3.glb', targetSize: 5.4, axis: 'x' },
    { id: 'driveway-long', type: 'glb', path: '/kenney_city-kit-suburban_20/Models/GLB format/driveway-long.glb', targetSize: 5.8, axis: 'x' },
    { id: 'driveway-short', type: 'glb', path: '/kenney_city-kit-suburban_20/Models/GLB format/driveway-short.glb', targetSize: 3.6, axis: 'x' },
    { id: 'path-long', type: 'glb', path: '/kenney_city-kit-suburban_20/Models/GLB format/path-long.glb', targetSize: 5.6, axis: 'x' },
    { id: 'path-short', type: 'glb', path: '/kenney_city-kit-suburban_20/Models/GLB format/path-short.glb', targetSize: 3.1, axis: 'x' },
    { id: 'path-stones-long', type: 'glb', path: '/kenney_city-kit-suburban_20/Models/GLB format/path-stones-long.glb', targetSize: 5.2, axis: 'x' },
    { id: 'path-stones-short', type: 'glb', path: '/kenney_city-kit-suburban_20/Models/GLB format/path-stones-short.glb', targetSize: 3.2, axis: 'x' },
    { id: 'commercial-awning', type: 'glb', path: '/kenney_city-kit-commercial_2/Models/GLB format/detail-awning.glb', targetSize: 2.6, axis: 'x' },
    { id: 'commercial-awning-wide', type: 'glb', path: '/kenney_city-kit-commercial_2/Models/GLB format/detail-awning-wide.glb', targetSize: 4.6, axis: 'x' },
    { id: 'commercial-overhang', type: 'glb', path: '/kenney_city-kit-commercial_2/Models/GLB format/detail-overhang.glb', targetSize: 2.6, axis: 'x' },
    { id: 'commercial-overhang-wide', type: 'glb', path: '/kenney_city-kit-commercial_2/Models/GLB format/detail-overhang-wide.glb', targetSize: 4.8, axis: 'x' },
    { id: 'commercial-parasol-a', type: 'glb', path: '/kenney_city-kit-commercial_2/Models/GLB format/detail-parasol-a.glb', targetSize: 2.4, axis: 'x' },
    { id: 'commercial-parasol-b', type: 'glb', path: '/kenney_city-kit-commercial_2/Models/GLB format/detail-parasol-b.glb', targetSize: 2.4, axis: 'x' }
  ],
  nature: [
    { id: 'tree-large', type: 'glb', path: '/kenney_city-kit-suburban_20/Models/GLB format/tree-large.glb', targetSize: 6.5, axis: 'y' },
    { id: 'tree-small', type: 'glb', path: '/kenney_city-kit-suburban_20/Models/GLB format/tree-small.glb', targetSize: 4.4, axis: 'y' }
  ],
  retro: [
    { id: 'retro-bench', type: 'glb', path: '/kenney_retro-urban-kit/Models/GLB format/detail-bench.glb', targetSize: 1.6, axis: 'x' },
    { id: 'retro-dumpster-closed', type: 'glb', path: '/kenney_retro-urban-kit/Models/GLB format/detail-dumpster-closed.glb', targetSize: 1.8, axis: 'x' },
    { id: 'retro-dumpster-open', type: 'glb', path: '/kenney_retro-urban-kit/Models/GLB format/detail-dumpster-open.glb', targetSize: 1.8, axis: 'x' },
    { id: 'retro-light-single', type: 'glb', path: '/kenney_retro-urban-kit/Models/GLB format/detail-light-single.glb', targetSize: 4.8, axis: 'y' },
    { id: 'retro-light-double', type: 'glb', path: '/kenney_retro-urban-kit/Models/GLB format/detail-light-double.glb', targetSize: 4.8, axis: 'y' },
    { id: 'retro-awning-small', type: 'glb', path: '/kenney_retro-urban-kit/Models/GLB format/detail-awning-small.glb', targetSize: 2.2, axis: 'x' },
    { id: 'retro-awning-wide', type: 'glb', path: '/kenney_retro-urban-kit/Models/GLB format/detail-awning-wide.glb', targetSize: 4.2, axis: 'x' },
    { id: 'retro-barrier-a', type: 'glb', path: '/kenney_retro-urban-kit/Models/GLB format/detail-barrier-strong-type-a.glb', targetSize: 2.6, axis: 'x' },
    { id: 'retro-barrier-b', type: 'glb', path: '/kenney_retro-urban-kit/Models/GLB format/detail-barrier-strong-type-b.glb', targetSize: 2.6, axis: 'x' },
    { id: 'retro-pallet', type: 'glb', path: '/kenney_retro-urban-kit/Models/GLB format/pallet.glb', targetSize: 1.3, axis: 'x' },
    { id: 'retro-tree-park-large', type: 'glb', path: '/kenney_retro-urban-kit/Models/GLB format/tree-park-large.glb', targetSize: 6.6, axis: 'y' },
    { id: 'retro-tree-park-pine', type: 'glb', path: '/kenney_retro-urban-kit/Models/GLB format/tree-park-pine-large.glb', targetSize: 6.8, axis: 'y' }
  ]
};

export const FLAT_ASSET_LIST = Object.entries(ASSETS).flatMap(([group, entries]) => (
  entries.map((entry) => ({ ...entry, group }))
));

const RUNTIME_CHARACTER_IDS = [
  'character-base',
  'anim-idle',
  'anim-run',
  'anim-jump',
  'skin-skater-male',
  'skin-skater-female',
  'skin-criminal',
  'skin-cyborg-female'
];

const RUNTIME_WEAPON_IDS = [
  'weapon-blaster-a',
  'weapon-blaster-p',
  'weapon-crate-small',
  'weapon-crate-wide',
  'weapon-clip-small',
  'weapon-clip-large'
];

export const REQUIRED_ASSET_IDS = [
  ...new Set([
    ...RUNTIME_CHARACTER_IDS,
    ...RUNTIME_WEAPON_IDS,
    ...ACTIVE_VEHICLE_IDS,
    ...CORE_WORLD_ASSET_IDS
  ])
];
