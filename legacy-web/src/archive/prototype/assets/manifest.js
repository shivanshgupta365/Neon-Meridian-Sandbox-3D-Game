/** @typedef {{id:string,type:'glb'|'fbx'|'texture',path:string,scale:number,colliderType?:'none'|'box'|'capsule',tags:string[]}} AssetManifestEntry */

/** @type {AssetManifestEntry[]} */
export const AssetManifest = [
  { id: 'road-straight', type: 'glb', path: './kenney_city-kit-roads/Models/GLB format/road-straight.glb', scale: 1, colliderType: 'box', tags: ['road'] },
  { id: 'road-crossroad', type: 'glb', path: './kenney_city-kit-roads/Models/GLB format/road-crossroad.glb', scale: 1, colliderType: 'box', tags: ['road'] },
  { id: 'road-curve', type: 'glb', path: './kenney_city-kit-roads/Models/GLB format/road-curve.glb', scale: 1, colliderType: 'box', tags: ['road'] },
  { id: 'traffic-light', type: 'glb', path: './kenney_city-kit-roads/Models/GLB format/light-square.glb', scale: 1, colliderType: 'none', tags: ['prop', 'traffic'] },
  { id: 'barrier', type: 'glb', path: './kenney_city-kit-roads/Models/GLB format/road-side-barrier.glb', scale: 1, colliderType: 'box', tags: ['prop'] },
  { id: 'construction-barrier', type: 'glb', path: './kenney_city-kit-roads/Models/GLB format/construction-barrier.glb', scale: 1, colliderType: 'box', tags: ['prop', 'traffic'] },
  { id: 'cone', type: 'glb', path: './kenney_city-kit-roads/Models/GLB format/construction-cone.glb', scale: 1, colliderType: 'none', tags: ['prop', 'traffic'] },

  { id: 'commercial-a', type: 'glb', path: './kenney_city-kit-commercial_2/Models/GLB format/building-a.glb', scale: 1, colliderType: 'box', tags: ['building', 'commercial'] },
  { id: 'commercial-b', type: 'glb', path: './kenney_city-kit-commercial_2/Models/GLB format/building-b.glb', scale: 1, colliderType: 'box', tags: ['building', 'commercial'] },
  { id: 'commercial-d', type: 'glb', path: './kenney_city-kit-commercial_2/Models/GLB format/building-d.glb', scale: 1, colliderType: 'box', tags: ['building', 'commercial'] },
  { id: 'commercial-f', type: 'glb', path: './kenney_city-kit-commercial_2/Models/GLB format/building-f.glb', scale: 1, colliderType: 'box', tags: ['building', 'commercial'] },
  { id: 'commercial-skyscraper-a', type: 'glb', path: './kenney_city-kit-commercial_2/Models/GLB format/building-skyscraper-a.glb', scale: 1, colliderType: 'box', tags: ['building', 'commercial'] },
  { id: 'commercial-low-a', type: 'glb', path: './kenney_city-kit-commercial_2/Models/GLB format/low-detail-building-a.glb', scale: 1, colliderType: 'box', tags: ['building', 'commercial', 'lod'] },
  { id: 'commercial-low-d', type: 'glb', path: './kenney_city-kit-commercial_2/Models/GLB format/low-detail-building-d.glb', scale: 1, colliderType: 'box', tags: ['building', 'commercial', 'lod'] },

  { id: 'suburban-a', type: 'glb', path: './kenney_city-kit-suburban_20/Models/GLB format/building-type-a.glb', scale: 1, colliderType: 'box', tags: ['building', 'suburban'] },
  { id: 'suburban-d', type: 'glb', path: './kenney_city-kit-suburban_20/Models/GLB format/building-type-d.glb', scale: 1, colliderType: 'box', tags: ['building', 'suburban'] },
  { id: 'suburban-k', type: 'glb', path: './kenney_city-kit-suburban_20/Models/GLB format/building-type-k.glb', scale: 1, colliderType: 'box', tags: ['building', 'suburban'] },
  { id: 'suburban-p', type: 'glb', path: './kenney_city-kit-suburban_20/Models/GLB format/building-type-p.glb', scale: 1, colliderType: 'box', tags: ['building', 'suburban'] },
  { id: 'tree-large', type: 'glb', path: './kenney_city-kit-suburban_20/Models/GLB format/tree-large.glb', scale: 1, colliderType: 'box', tags: ['prop', 'nature'] },
  { id: 'tree-small', type: 'glb', path: './kenney_city-kit-suburban_20/Models/GLB format/tree-small.glb', scale: 1, colliderType: 'box', tags: ['prop', 'nature'] },
  { id: 'planter', type: 'glb', path: './kenney_city-kit-suburban_20/Models/GLB format/planter.glb', scale: 1, colliderType: 'box', tags: ['prop', 'street'] },
  { id: 'fence', type: 'glb', path: './kenney_city-kit-suburban_20/Models/GLB format/fence.glb', scale: 1, colliderType: 'box', tags: ['prop', 'fence'] },
  { id: 'fence-low', type: 'glb', path: './kenney_city-kit-suburban_20/Models/GLB format/fence-low.glb', scale: 1, colliderType: 'box', tags: ['prop', 'fence'] },
  { id: 'fence-1x3', type: 'glb', path: './kenney_city-kit-suburban_20/Models/GLB format/fence-1x3.glb', scale: 1, colliderType: 'box', tags: ['prop', 'fence'] },

  { id: 'vehicle-sedan', type: 'glb', path: './kenney_car-kit/Models/GLB format/sedan.glb', scale: 1, colliderType: 'box', tags: ['vehicle', 'compact'] },
  { id: 'vehicle-suv', type: 'glb', path: './kenney_car-kit/Models/GLB format/suv.glb', scale: 1, colliderType: 'box', tags: ['vehicle', 'suv'] },
  { id: 'vehicle-truck', type: 'glb', path: './kenney_car-kit/Models/GLB format/truck.glb', scale: 1, colliderType: 'box', tags: ['vehicle', 'truck'] },
  { id: 'vehicle-firetruck', type: 'glb', path: './kenney_car-kit/Models/GLB format/firetruck.glb', scale: 1, colliderType: 'box', tags: ['vehicle', 'truck'] },
  { id: 'vehicle-taxi', type: 'glb', path: './kenney_car-kit/Models/GLB format/taxi.glb', scale: 1, colliderType: 'box', tags: ['vehicle', 'compact'] },

  { id: 'character-base', type: 'fbx', path: './kenney_animated-characters-protagonists/Model/characterMedium.fbx', scale: 1, colliderType: 'capsule', tags: ['character'] },
  { id: 'anim-idle', type: 'fbx', path: './kenney_animated-characters-protagonists/Animations/idle.fbx', scale: 1, colliderType: 'none', tags: ['animation'] },
  { id: 'anim-run', type: 'fbx', path: './kenney_animated-characters-protagonists/Animations/run.fbx', scale: 1, colliderType: 'none', tags: ['animation'] },
  { id: 'anim-jump', type: 'fbx', path: './kenney_animated-characters-protagonists/Animations/jump.fbx', scale: 1, colliderType: 'none', tags: ['animation'] },
  { id: 'skin-main', type: 'texture', path: './kenney_animated-characters-protagonists/Skins/skaterMaleA.png', scale: 1, colliderType: 'none', tags: ['character', 'skin'] },
  { id: 'skin-criminal', type: 'texture', path: './kenney_animated-characters-protagonists/Skins/criminalMaleA.png', scale: 1, colliderType: 'none', tags: ['character', 'skin'] }
];

export const EssentialAssetIds = AssetManifest.map((a) => a.id);
