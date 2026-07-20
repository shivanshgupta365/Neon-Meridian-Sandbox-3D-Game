import { THREE } from '../lib/three.js';
import { GameConfig } from '../config.js';

function seededNoise(x, z, seed = 0) {
  const n = Math.sin((x * 127.1) + (z * 311.7) + (seed * 74.7)) * 43758.5453123;
  return n - Math.floor(n);
}

function pushCollider(state, object, inflate = 0) {
  const box = new THREE.Box3().setFromObject(object);
  if (!Number.isFinite(box.min.x) || !Number.isFinite(box.max.x)) return;
  state.world.solidColliders.push({
    minX: box.min.x - inflate,
    maxX: box.max.x + inflate,
    minZ: box.min.z - inflate,
    maxZ: box.max.z + inflate
  });
}

function pushAabb(state, minX, maxX, minZ, maxZ) {
  state.world.solidColliders.push({ minX, maxX, minZ, maxZ });
}

export function intersectsSolid(state, x, z, radius) {
  for (const c of state.world.solidColliders) {
    if (x + radius > c.minX && x - radius < c.maxX && z + radius > c.minZ && z - radius < c.maxZ) {
      return true;
    }
  }
  return false;
}

function addRoadTile(scene, assets, id, x, z, rot = 0) {
  const tile = assets.createInstance(id);
  tile.position.set(x, 0, z);
  tile.rotation.y = rot;
  scene.add(tile);
  return tile;
}

function gridCoords(extent, spacing) {
  const coords = [];
  for (let v = -extent; v <= extent; v += spacing) coords.push(v);
  return coords;
}

function roadTileCoords(extent, tile) {
  const coords = [];
  for (let v = -extent; v <= extent; v += tile) coords.push(v);
  return coords;
}

function createRoadGraph(intersections, spacing) {
  const graph = [];
  for (const x of intersections) {
    for (const z of intersections) {
      const node = {
        id: `ix-${x}-${z}`,
        x,
        z,
        type: 'intersection',
        links: []
      };

      if (x - spacing >= intersections[0]) node.links.push(`ix-${x - spacing}-${z}`);
      if (x + spacing <= intersections[intersections.length - 1]) node.links.push(`ix-${x + spacing}-${z}`);
      if (z - spacing >= intersections[0]) node.links.push(`ix-${x}-${z - spacing}`);
      if (z + spacing <= intersections[intersections.length - 1]) node.links.push(`ix-${x}-${z + spacing}`);

      graph.push(node);
    }
  }
  return graph;
}

function createLaneGraph(intersections) {
  const lanes = [];
  const laneOffset = 3.2;

  for (const z of intersections) {
    lanes.push({
      id: `lane-x-pos-${z}`,
      axis: 'x',
      dir: 1,
      speedMul: 1,
      points: intersections.map((x) => new THREE.Vector3(x, 0, z + laneOffset))
    });
    lanes.push({
      id: `lane-x-neg-${z}`,
      axis: 'x',
      dir: -1,
      speedMul: 1,
      points: [...intersections].reverse().map((x) => new THREE.Vector3(x, 0, z - laneOffset))
    });
  }

  for (const x of intersections) {
    lanes.push({
      id: `lane-z-pos-${x}`,
      axis: 'z',
      dir: 1,
      speedMul: 1,
      points: intersections.map((z) => new THREE.Vector3(x - laneOffset, 0, z))
    });
    lanes.push({
      id: `lane-z-neg-${x}`,
      axis: 'z',
      dir: -1,
      speedMul: 1,
      points: [...intersections].reverse().map((z) => new THREE.Vector3(x + laneOffset, 0, z))
    });
  }

  return lanes;
}

function createBlockZones(intersections, inset) {
  const blocks = [];
  for (let xi = 0; xi < intersections.length - 1; xi++) {
    for (let zi = 0; zi < intersections.length - 1; zi++) {
      const x0 = intersections[xi];
      const x1 = intersections[xi + 1];
      const z0 = intersections[zi];
      const z1 = intersections[zi + 1];

      const minX = x0 + inset;
      const maxX = x1 - inset;
      const minZ = z0 + inset;
      const maxZ = z1 - inset;
      const centerX = (x0 + x1) * 0.5;
      const centerZ = (z0 + z1) * 0.5;
      const centerDist = Math.hypot(centerX, centerZ);

      blocks.push({
        id: `block-${xi}-${zi}`,
        x0,
        x1,
        z0,
        z1,
        minX,
        maxX,
        minZ,
        maxZ,
        centerX,
        centerZ,
        centerDist,
        zone: centerDist < 55 ? 'commercial' : 'suburban',
        density: 0.5 + seededNoise(centerX, centerZ, 11) * 0.45
      });
    }
  }
  return blocks;
}

function lotFacing(block, x, z) {
  const dLeft = Math.abs(x - block.minX);
  const dRight = Math.abs(block.maxX - x);
  const dTop = Math.abs(block.maxZ - z);
  const dBottom = Math.abs(z - block.minZ);

  const min = Math.min(dLeft, dRight, dTop, dBottom);
  if (min === dTop) return 0;
  if (min === dRight) return Math.PI * 1.5;
  if (min === dBottom) return Math.PI;
  return Math.PI * 0.5;
}

function pickFrom(catalog, x, z, seed) {
  const idx = Math.floor(seededNoise(x, z, seed) * catalog.length);
  return catalog[Math.max(0, Math.min(catalog.length - 1, idx))];
}

function placeDeterministicBuildings(scene, state, assets, blocks) {
  const commercialNear = ['commercial-a', 'commercial-b', 'commercial-d', 'commercial-f'];
  const commercialFar = ['commercial-low-a', 'commercial-low-d'];
  const suburbanNear = ['suburban-a', 'suburban-d', 'suburban-k', 'suburban-p'];
  const suburbanFar = ['suburban-d', 'suburban-k'];

  const createdLots = [];

  for (const block of blocks) {
    const lotStep = 10;
    const startX = block.minX + 5;
    const startZ = block.minZ + 5;

    for (let x = startX; x <= block.maxX - 2; x += lotStep) {
      for (let z = startZ; z <= block.maxZ - 2; z += lotStep) {
        const tierMul = block.centerDist < 55 ? 1 : (block.centerDist < 85 ? 0.72 : 0.52);
        const spawnChance = Math.min(0.9, block.density * tierMul);
        if (seededNoise(x, z, 31) > spawnChance) continue;

        const near = block.centerDist < 70;
        const catalog = block.zone === 'commercial'
          ? (near ? commercialNear : commercialFar)
          : (near ? suburbanNear : suburbanFar);

        const assetId = pickFrom(catalog, x, z, 41);
        const building = assets.createInstance(assetId);
        const scale = 0.88 + seededNoise(x, z, 57) * (near ? 0.34 : 0.2);

        building.scale.setScalar(scale);
        building.position.set(x, 0, z);
        building.rotation.y = lotFacing(block, x, z);

        scene.add(building);
        pushCollider(state, building, GameConfig.world.collisionPadding + 0.04);

        createdLots.push({ x, z, block });
      }
    }
  }

  return createdLots;
}

function placeRoadProps(scene, state, assets, intersections) {
  const lights = [];

  for (const x of intersections) {
    for (const z of intersections) {
      const tl = assets.createInstance('traffic-light');
      tl.position.set(x + 6.5, 0, z + 6.5);
      tl.scale.setScalar(0.95);
      scene.add(tl);

      lights.push({ object: tl, axis: 'x' });

      if (seededNoise(x, z, 89) > 0.72) {
        const cone = assets.createInstance('cone');
        cone.position.set(x - 5.5, 0, z + 5.5);
        scene.add(cone);
      }

      if (seededNoise(x, z, 93) > 0.84) {
        const barricade = assets.createInstance('construction-barrier');
        barricade.position.set(x + 5.8, 0, z - 5.8);
        barricade.rotation.y = Math.PI * 0.5;
        scene.add(barricade);
        pushCollider(state, barricade, 0.1);
      }
    }
  }

  const edge = GameConfig.world.mapHalfSize - 2;
  for (let i = -edge + 10; i <= edge - 10; i += 20) {
    const n = assets.createInstance('barrier');
    n.position.set(i, 0, -edge);
    scene.add(n);
    pushCollider(state, n, 0.05);

    const s = assets.createInstance('barrier');
    s.position.set(i, 0, edge);
    s.rotation.y = Math.PI;
    scene.add(s);
    pushCollider(state, s, 0.05);

    const w = assets.createInstance('barrier');
    w.position.set(-edge, 0, i);
    w.rotation.y = Math.PI * 0.5;
    scene.add(w);
    pushCollider(state, w, 0.05);

    const e = assets.createInstance('barrier');
    e.position.set(edge, 0, i);
    e.rotation.y = Math.PI * 1.5;
    scene.add(e);
    pushCollider(state, e, 0.05);
  }

  return lights;
}

function placeBlockProps(scene, state, assets, lots) {
  const maxTrees = 70;
  const maxFences = 48;
  const maxPlanters = 42;
  let treeCount = 0;
  let fenceCount = 0;
  let planterCount = 0;

  for (const lot of lots) {
    const { x, z, block } = lot;
    const dist = block.centerDist;
    const budgetMul = dist < 55 ? 1 : (dist < 85 ? 0.7 : 0.45);

    if (treeCount < maxTrees && seededNoise(x, z, 121) > (0.46 + (1 - budgetMul) * 0.25)) {
      const tree = assets.createInstance(seededNoise(x, z, 133) > 0.55 ? 'tree-large' : 'tree-small');
      const ox = (seededNoise(x, z, 137) - 0.5) * 4;
      const oz = (seededNoise(x, z, 139) - 0.5) * 4;
      const px = x + ox;
      const pz = z + oz;
      if (!intersectsSolid(state, px, pz, 0.7)) {
        tree.position.set(px, 0, pz);
        tree.scale.setScalar(0.85 + seededNoise(px, pz, 141) * 0.45);
        scene.add(tree);
        pushCollider(state, tree, 0.08);
        treeCount++;
      }
    }

    if (planterCount < maxPlanters && seededNoise(x, z, 149) > (0.74 + (1 - budgetMul) * 0.2)) {
      const planter = assets.createInstance('planter');
      const px = x + (seededNoise(x, z, 151) - 0.5) * 3;
      const pz = z + (seededNoise(x, z, 153) - 0.5) * 3;
      if (!intersectsSolid(state, px, pz, 0.5)) {
        planter.position.set(px, 0, pz);
        planter.rotation.y = Math.floor(seededNoise(px, pz, 155) * 4) * (Math.PI * 0.5);
        scene.add(planter);
        pushCollider(state, planter, 0.06);
        planterCount++;
      }
    }

    if (fenceCount < maxFences && seededNoise(x, z, 163) > (0.78 + (1 - budgetMul) * 0.1)) {
      const fence = assets.createInstance(seededNoise(x, z, 167) > 0.5 ? 'fence-low' : 'fence-1x3');
      const side = Math.floor(seededNoise(x, z, 169) * 4);
      const offset = 1.8;
      let px = x;
      let pz = z;
      if (side === 0) pz += offset;
      if (side === 1) px += offset;
      if (side === 2) pz -= offset;
      if (side === 3) px -= offset;

      if (!intersectsSolid(state, px, pz, 0.5)) {
        fence.position.set(px, 0, pz);
        fence.rotation.y = side % 2 === 0 ? 0 : Math.PI * 0.5;
        scene.add(fence);
        pushCollider(state, fence, 0.04);
        fenceCount++;
      }
    }
  }
}

function createMissionPark(scene, state, assets) {
  const park = new THREE.Mesh(
    new THREE.PlaneGeometry(30, 30),
    new THREE.MeshStandardMaterial({ color: 0x4daf57 })
  );
  park.rotation.x = -Math.PI / 2;
  park.position.y = 0.04;
  scene.add(park);

  const ring = new THREE.Mesh(
    new THREE.TorusGeometry(GameConfig.mission.ringRadius, 0.32, 16, 36),
    new THREE.MeshStandardMaterial({ color: 0xffdc49, emissive: 0x301f00 })
  );
  ring.rotation.x = -Math.PI / 2;
  ring.position.set(0, 0.45, 0);
  scene.add(ring);
  state.world.yellowRing = ring;

  const fenceOffsets = [-12, -6, 0, 6, 12];
  for (const x of fenceOffsets) {
    if (x === 0) continue;
    const north = assets.createInstance('fence');
    north.position.set(x, 0, -15.5);
    scene.add(north);
    pushCollider(state, north, 0.04);

    const south = assets.createInstance('fence');
    south.position.set(x, 0, 15.5);
    scene.add(south);
    pushCollider(state, south, 0.04);
  }

  for (const z of fenceOffsets) {
    if (z === 0) continue;
    const west = assets.createInstance('fence');
    west.position.set(-15.5, 0, z);
    west.rotation.y = Math.PI * 0.5;
    scene.add(west);
    pushCollider(state, west, 0.04);

    const east = assets.createInstance('fence');
    east.position.set(15.5, 0, z);
    east.rotation.y = Math.PI * 0.5;
    scene.add(east);
    pushCollider(state, east, 0.04);
  }
}

export function buildWorld({ scene, state, assets }) {
  scene.fog = new THREE.Fog(0x8cbaf0, 90, 260);
  scene.background = new THREE.Color(0x8cbaf0);

  state.world.solidColliders.length = 0;

  const ground = new THREE.Mesh(
    new THREE.PlaneGeometry(260, 260),
    new THREE.MeshStandardMaterial({ color: 0x3f9a4f })
  );
  ground.rotation.x = -Math.PI / 2;
  ground.position.y = 0;
  scene.add(ground);

  const intersections = gridCoords(GameConfig.world.roadExtent, GameConfig.world.roadSpacing);
  const tileCoords = roadTileCoords(GameConfig.world.roadExtent, GameConfig.world.tile);

  for (const x of intersections) {
    for (const z of intersections) {
      addRoadTile(scene, assets, 'road-crossroad', x, z, 0);
    }
  }

  for (const z of intersections) {
    for (const x of tileCoords) {
      if (intersections.includes(x)) continue;
      addRoadTile(scene, assets, 'road-straight', x, z, Math.PI * 0.5);
    }
  }

  for (const x of intersections) {
    for (const z of tileCoords) {
      if (intersections.includes(z)) continue;
      addRoadTile(scene, assets, 'road-straight', x, z, 0);
    }
  }

  const blocks = createBlockZones(intersections, 7.2);
  const lots = placeDeterministicBuildings(scene, state, assets, blocks);
  placeBlockProps(scene, state, assets, lots);

  const trafficLights = placeRoadProps(scene, state, assets, intersections);
  createMissionPark(scene, state, assets);

  state.world.roadGraph = createRoadGraph(intersections, GameConfig.world.roadSpacing);
  state.world.laneGraph = createLaneGraph(intersections);
  state.world.trafficLights = trafficLights;

  const bounds = GameConfig.world.mapHalfSize + 2;
  pushAabb(state, -bounds, bounds, -bounds - 2, -bounds + 1.2);
  pushAabb(state, -bounds, bounds, bounds - 1.2, bounds + 2);
  pushAabb(state, -bounds - 2, -bounds + 1.2, -bounds, bounds);
  pushAabb(state, bounds - 1.2, bounds + 2, -bounds, bounds);
}

export function updateDayNight({ scene, ambientLight, sunLight, state }, dt) {
  state.dayTimer = (state.dayTimer + dt * 0.022) % 1;
  const t = state.dayTimer;

  const day = new THREE.Color(0x8abcf5);
  const dusk = new THREE.Color(0xf08e66);
  const night = new THREE.Color(0x071021);
  const dawn = new THREE.Color(0x6f94ca);

  let c0;
  let c1;
  let f;
  if (t < 0.25) {
    c0 = day; c1 = dusk; f = t / 0.25;
  } else if (t < 0.5) {
    c0 = dusk; c1 = night; f = (t - 0.25) / 0.25;
  } else if (t < 0.75) {
    c0 = night; c1 = dawn; f = (t - 0.5) / 0.25;
  } else {
    c0 = dawn; c1 = day; f = (t - 0.75) / 0.25;
  }

  const sky = c0.clone().lerp(c1, f);
  scene.background.copy(sky);
  scene.fog.color.copy(sky.clone().offsetHSL(0, -0.05, -0.05));

  const sun = Math.cos(t * Math.PI * 2);
  const daylight = Math.max(0, sun * 0.95 + 0.25);
  state.world.nightBlend = 1 - Math.min(1, daylight);

  ambientLight.intensity = 0.23 + daylight * 0.68;
  sunLight.intensity = 0.08 + daylight * 1.05;
  sunLight.position.set(Math.sin(t * Math.PI * 2) * 85, 55 + daylight * 35, Math.cos(t * Math.PI * 2) * 85);
}

export function updateTrafficPhase(state, dt) {
  state.trafficTimer = (state.trafficTimer + dt) % 12;
  if (state.trafficTimer < 5) state.trafficPhase = 'xGreen';
  else if (state.trafficTimer < 6) state.trafficPhase = 'xYellow';
  else if (state.trafficTimer < 11) state.trafficPhase = 'zGreen';
  else state.trafficPhase = 'zYellow';
}

export function isRoadGreenForAxis(state, axis) {
  return (axis === 'x' && state.trafficPhase === 'xGreen') || (axis === 'z' && state.trafficPhase === 'zGreen');
}
