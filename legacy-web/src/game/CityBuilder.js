import * as THREE from 'three';
import { GAME_CONFIG } from './config.js';
import { COLLISION_LAYER } from './CollisionSystem.js';
import { RoadGridBuilder } from './world/RoadGridBuilder.js';
import { CITY_ASSET_POOLS } from './WorldCatalog.js';

const LOT_COLORS = Object.freeze({
  SUB: 0x86a978,
  PARK: 0x6fa76f,
  RETRO: 0x7a858c,
  COMM: 0x89949d,
  MIX: 0x829096,
  MOD: 0x858f98,
  MISSION: 0x77838d
});

function pick(list, seed, offset = 0) {
  return list[(seed + offset) % list.length];
}

function cellToWorld(row, col, cellSize, gridSize) {
  const offset = ((gridSize - 1) * cellSize) * 0.5;
  return new THREE.Vector3((col * cellSize) - offset, 0, (row * cellSize) - offset);
}

function createPedestrianLoop(center, inset = 7.1) {
  return [
    new THREE.Vector3(center.x - inset, 0, center.z - inset),
    new THREE.Vector3(center.x + inset, 0, center.z - inset),
    new THREE.Vector3(center.x + inset, 0, center.z + inset),
    new THREE.Vector3(center.x - inset, 0, center.z + inset)
  ];
}

function faceNearestRoad(lotRow, lotCol, seed) {
  const choices = [];
  if (lotRow > 0) choices.push(0);
  if (lotCol < 4) choices.push(Math.PI * 0.5);
  if (lotRow < 4) choices.push(Math.PI);
  if (lotCol > 0) choices.push(-Math.PI * 0.5);
  return choices[seed % choices.length];
}

function fitToFootprint(object, maxFootprint = 13.2) {
  object.updateMatrixWorld(true);
  const box = new THREE.Box3().setFromObject(object);
  const size = box.getSize(new THREE.Vector3());
  const footprint = Math.max(size.x, size.z);
  if (footprint > maxFootprint) {
    object.scale.multiplyScalar(maxFootprint / footprint);
  }
  object.updateMatrixWorld(true);
  const grounded = new THREE.Box3().setFromObject(object);
  object.position.y -= grounded.min.y;
  return object;
}

function addObject(group, object, position, rotationY = 0) {
  object.position.copy(position);
  object.rotation.y = rotationY;
  group.add(object);
  return object;
}

export class CityBuilder {
  constructor(scene, assets, collisionSystem, cityDefinition) {
    this.scene = scene;
    this.assets = assets;
    this.collisionSystem = collisionSystem;
    this.group = new THREE.Group();
    this.cityDefinition = cityDefinition;
    this.group.name = cityDefinition.name.replaceAll(' ', '');
    this.lotGeometry = new THREE.BoxGeometry(GAME_CONFIG.world.cellSize - 1.1, 0.22, GAME_CONFIG.world.cellSize - 1.1);
    this.lotMaterials = new Map();
    this.streetLightPositions = [];
    this.pedestrianRoutes = [];
  }

  build() {
    this.scene.add(this.group);
    const { gridSize, cellSize } = GAME_CONFIG.world;
    const groundSize = (gridSize * cellSize) + 18;

    const ground = new THREE.Mesh(
      new THREE.PlaneGeometry(groundSize, groundSize),
      new THREE.MeshStandardMaterial({ color: this.cityDefinition.groundColor, roughness: 1 })
    );
    ground.rotation.x = -Math.PI / 2;
    ground.position.y = -0.13;
    ground.receiveShadow = true;
    this.group.add(ground);

    const trafficLights = [];
    for (let row = 0; row < gridSize; row += 1) {
      for (let col = 0; col < gridSize; col += 1) {
        const center = cellToWorld(row, col, cellSize, gridSize);
        if (row % 2 === 1 || col % 2 === 1) {
          this.#buildRoadCell(row, col, center, trafficLights);
        } else {
          const lotRow = row / 2;
          const lotCol = col / 2;
          this.#buildLot(this.cityDefinition.layout[lotRow][lotCol], center, lotRow, lotCol);
        }
      }
    }

    this.#addWorldBoundary(groundSize * 0.5);

    const roadGrid = new RoadGridBuilder({
      gridSize,
      cellSize,
      laneOffset: GAME_CONFIG.world.roadLaneOffset
    });
    const missionRingPosition = new THREE.Vector3(0, 0, -1.2);

    return {
      missionRingPosition,
      cityId: this.cityDefinition.id,
      cityName: this.cityDefinition.name,
      playerSpawn: new THREE.Vector3(...this.cityDefinition.playerSpawn),
      parkedVehicleSpawn: new THREE.Vector3(5.8, 0, -11.8),
      parkedVehicleYaw: Math.PI * 0.5,
      trafficRoutes: roadGrid.buildTrafficRoutes(),
      trafficLights,
      pedestrianRoutes: this.pedestrianRoutes,
      checkpoints: [
        new THREE.Vector3(-18, 0, -51),
        new THREE.Vector3(51, 0, 18),
        new THREE.Vector3(-18, 0, 51)
      ],
      parkedVehicleSpots: this.#createParkingSpots(),
      streetLightPositions: this.streetLightPositions,
      interactionPoints: {
        contact: new THREE.Vector3(4.8, 0, 3.8),
        shop: new THREE.Vector3(-28, 0, -18),
        garage: new THREE.Vector3(44, 0, -36),
        repair: new THREE.Vector3(36, 0, 44),
        travel: this.cityDefinition.travelLinks.map((link) => ({ ...link, position: new THREE.Vector3(...link.position) }))
      },
      missionAnchors: {
        park: new THREE.Vector3(0, 0, 0),
        ambush: new THREE.Vector3(18, 0, -18),
        diner: new THREE.Vector3(-18, 0, 18),
        boss: new THREE.Vector3(18, 0, 18)
      }
    };
  }

  dispose() {
    this.scene.remove(this.group);
    this.group.traverse((object) => {
      object.geometry?.dispose?.();
    });
    this.lotGeometry.dispose();
    this.lotMaterials.forEach((material) => material.dispose());
  }

  #buildRoadCell(row, col, center, trafficLights) {
    const isIntersection = row % 2 === 1 && col % 2 === 1;
    if (isIntersection) {
      addObject(this.group, this.assets.spawn('road-crossroad'), center);
      this.#buildIntersection(row, col, center, trafficLights);
      return;
    }

    const vertical = col % 2 === 1;
    addObject(
      this.group,
      this.assets.spawn('road-straight'),
      center,
      vertical ? Math.PI * 0.5 : 0
    );
  }

  #buildIntersection(row, col, center, trafficLights) {
    const visuals = [
      { offset: new THREE.Vector3(6.7, 0, 6.7), rotation: Math.PI },
      { offset: new THREE.Vector3(-6.7, 0, -6.7), rotation: 0 }
    ];
    visuals.forEach(({ offset, rotation }) => {
      addObject(this.group, this.assets.spawn('traffic-light'), center.clone().add(offset), rotation);
    });

    trafficLights.push(
      {
        id: `light_${row}_${col}_EW`,
        position: center.clone(),
        direction: 0,
        axis: 'EW',
        cycleOffset: 0
      },
      {
        id: `light_${row}_${col}_NS`,
        position: center.clone(),
        direction: Math.PI * 0.5,
        axis: 'NS',
        cycleOffset: 9
      }
    );
  }

  #buildLot(type, center, lotRow, lotCol) {
    const seed = (lotRow * 11) + (lotCol * 17);
    this.#addLotSurface(center, type);
    this.pedestrianRoutes.push(createPedestrianLoop(center));

    if (type === 'MISSION') {
      this.#buildMissionPlaza(center);
      return;
    }
    if (type === 'PARK') {
      this.#buildPark(center, seed);
      return;
    }

    const facing = faceNearestRoad(lotRow, lotCol, seed);
    if (type === 'SUB') this.#buildSuburban(center, seed, facing);
    if (type === 'COMM') this.#buildCommercial(center, seed, facing, false);
    if (type === 'MOD') this.#buildCommercial(center, seed, facing, true);
    if (type === 'RETRO') this.#buildRetro(center, seed, facing);
    if (type === 'MIX') this.#buildMixed(center, seed, facing);
  }

  #addLotSurface(center, type) {
    if (!this.lotMaterials.has(type)) {
      this.lotMaterials.set(type, new THREE.MeshStandardMaterial({
        color: LOT_COLORS[type],
        roughness: 0.96
      }));
    }
    const surface = new THREE.Mesh(this.lotGeometry, this.lotMaterials.get(type));
    surface.position.copy(center);
    surface.position.y = -0.01;
    surface.receiveShadow = true;
    this.group.add(surface);
  }

  #buildSuburban(center, seed, facing) {
    const building = this.assets.spawn(pick(CITY_ASSET_POOLS.suburban, seed));
    addObject(this.group, building, center.clone().add(new THREE.Vector3(0, 0.12, -0.8)), facing);
    fitToFootprint(building, 12.7);
    this.#addBuildingCollider(building);

    const front = new THREE.Vector3(Math.sin(facing), 0, Math.cos(facing));
    const side = new THREE.Vector3(front.z, 0, -front.x);
    addObject(this.group, this.assets.spawn(seed % 2 ? 'driveway-long' : 'path-stones-long'), center.clone().addScaledVector(front, 5.8), facing);
    this.#addTree(center.clone().addScaledVector(side, 5.5).addScaledVector(front, -4.6), seed);
    this.#addProp('planter', center.clone().addScaledVector(side, -4.8).addScaledVector(front, 5.5), facing, 0.5);
  }

  #buildCommercial(center, seed, facing, modular) {
    const pool = modular ? CITY_ASSET_POOLS.towers : CITY_ASSET_POOLS.commercial;
    const building = this.assets.spawn(pick(pool, seed));
    addObject(this.group, building, center.clone().add(new THREE.Vector3(0, 0.12, 0)), facing);
    fitToFootprint(building, modular ? 13.1 : 13.4);
    this.#addBuildingCollider(building);

    const front = new THREE.Vector3(Math.sin(facing), 0, Math.cos(facing));
    const side = new THREE.Vector3(front.z, 0, -front.x);
    const detail = modular
      ? pick(CITY_ASSET_POOLS.retroDetails, seed, 2)
      : pick(CITY_ASSET_POOLS.commercialDetails, seed);
    this.#addProp(detail, center.clone().addScaledVector(front, 6.5).addScaledVector(side, seed % 2 ? 2.6 : -2.6), facing, 0.4);
    this.#addStreetLight(center.clone().addScaledVector(front, 7.2).addScaledVector(side, seed % 2 ? -6.5 : 6.5), facing);
  }

  #buildRetro(center, seed, facing) {
    const building = this.assets.spawn(pick(CITY_ASSET_POOLS.commercial, seed, 3));
    addObject(this.group, building, center.clone().add(new THREE.Vector3(0, 0.12, -0.4)), facing);
    fitToFootprint(building, 12.9);
    this.#addBuildingCollider(building);

    const front = new THREE.Vector3(Math.sin(facing), 0, Math.cos(facing));
    const side = new THREE.Vector3(front.z, 0, -front.x);
    this.#addProp(pick(CITY_ASSET_POOLS.retroDetails, seed), center.clone().addScaledVector(front, 6.1).addScaledVector(side, -3.7), facing, 0.45);
    this.#addProp('retro-pallet', center.clone().addScaledVector(front, -5.6).addScaledVector(side, 4.8), facing, 0.4);
    this.#addStreetLight(center.clone().addScaledVector(front, 7.1).addScaledVector(side, 6.4), facing);
  }

  #buildMixed(center, seed, facing) {
    const useModular = seed % 2 === 0;
    const pool = useModular ? CITY_ASSET_POOLS.suburban : CITY_ASSET_POOLS.commercial;
    const building = this.assets.spawn(pick(pool, seed, 5));
    addObject(this.group, building, center.clone().add(new THREE.Vector3(0, 0.12, 0)), facing);
    fitToFootprint(building, 12.8);
    this.#addBuildingCollider(building);
    this.#addTree(center.clone().add(new THREE.Vector3(5.8, 0, -5.4)), seed);
    this.#addProp('retro-bench', center.clone().add(new THREE.Vector3(-5.5, 0, 5.7)), facing, 0.4);
  }

  #buildPark(center, seed) {
    const path = new THREE.Mesh(
      new THREE.RingGeometry(3.4, 4.2, 32),
      new THREE.MeshStandardMaterial({ color: 0xbcc2b3, roughness: 1 })
    );
    path.rotation.x = -Math.PI / 2;
    path.position.copy(center);
    path.position.y = 0.13;
    this.group.add(path);

    [
      [-5.4, -5.3], [5.4, -5.2], [-5.2, 5.4], [5.3, 5.3]
    ].forEach(([x, z], index) => this.#addTree(center.clone().add(new THREE.Vector3(x, 0, z)), seed + index));
    this.#addProp('retro-bench', center.clone().add(new THREE.Vector3(0, 0, -5.6)), Math.PI * 0.5, 0.5);
    this.#addProp('retro-bench', center.clone().add(new THREE.Vector3(0, 0, 5.6)), -Math.PI * 0.5, 0.5);
  }

  #buildMissionPlaza(center) {
    const plaza = new THREE.Mesh(
      new THREE.CircleGeometry(6.5, 40),
      new THREE.MeshStandardMaterial({ color: 0x9aa39d, roughness: 0.9 })
    );
    plaza.rotation.x = -Math.PI / 2;
    plaza.position.copy(center);
    plaza.position.y = 0.13;
    this.group.add(plaza);

    this.#addProp('retro-bench', center.clone().add(new THREE.Vector3(-5.4, 0, 5.6)), 0, 0.45);
    this.#addProp('planter', center.clone().add(new THREE.Vector3(5.6, 0, 5.6)), 0, 0.45);
    this.#addStreetLight(center.clone().add(new THREE.Vector3(-6.8, 0, -6.8)), Math.PI);
    this.#addStreetLight(center.clone().add(new THREE.Vector3(6.8, 0, -6.8)), Math.PI);
  }

  #addBuildingCollider(building) {
    building.updateMatrixWorld(true);
    this.collisionSystem.addBoxFromObject(building, -0.15, null, {
      layer: COLLISION_LAYER.BUILDING,
      id: building.userData.assetId
    });
  }

  #addTree(position, seed) {
    const tree = this.assets.spawn(pick(CITY_ASSET_POOLS.trees, seed));
    addObject(this.group, tree, position, (seed % 4) * Math.PI * 0.5);
    this.collisionSystem.addBox(position.x - 0.55, position.x + 0.55, position.z - 0.55, position.z + 0.55, {
      height: 3.4,
      layer: COLLISION_LAYER.PROP,
      id: `tree_${seed}_${position.x}_${position.z}`
    });
  }

  #addProp(assetId, position, rotationY, radius = 0.35) {
    const prop = this.assets.spawn(assetId);
    addObject(this.group, prop, position, rotationY);
    this.collisionSystem.addBox(position.x - radius, position.x + radius, position.z - radius, position.z + radius, {
      height: 2,
      layer: COLLISION_LAYER.PROP,
      id: `${assetId}_${position.x}_${position.z}`
    });
  }

  #addStreetLight(position, rotationY) {
    addObject(this.group, this.assets.spawn('retro-light-single'), position, rotationY);
    this.streetLightPositions.push(position.clone());
  }

  #createParkingSpots() {
    return [
      { position: new THREE.Vector3(-47, 0, -54), rotationY: Math.PI * 0.5 },
      { position: new THREE.Vector3(-25, 0, -54), rotationY: Math.PI * 0.5 },
      { position: new THREE.Vector3(25, 0, -54), rotationY: Math.PI * 0.5 },
      { position: new THREE.Vector3(47, 0, -54), rotationY: Math.PI * 0.5 },
      { position: new THREE.Vector3(-47, 0, 54), rotationY: -Math.PI * 0.5 },
      { position: new THREE.Vector3(-25, 0, 54), rotationY: -Math.PI * 0.5 },
      { position: new THREE.Vector3(25, 0, 54), rotationY: -Math.PI * 0.5 },
      { position: new THREE.Vector3(47, 0, 54), rotationY: -Math.PI * 0.5 },
      { position: new THREE.Vector3(-54, 0, -47), rotationY: 0 },
      { position: new THREE.Vector3(-54, 0, 47), rotationY: Math.PI },
      { position: new THREE.Vector3(54, 0, -47), rotationY: 0 },
      { position: new THREE.Vector3(54, 0, 47), rotationY: Math.PI }
    ];
  }

  #addWorldBoundary(halfExtent) {
    const thickness = 2;
    const height = 4;
    this.collisionSystem.addBox(-halfExtent, halfExtent, -halfExtent - thickness, -halfExtent, {
      height, layer: COLLISION_LAYER.BUILDING, id: 'world_north'
    });
    this.collisionSystem.addBox(-halfExtent, halfExtent, halfExtent, halfExtent + thickness, {
      height, layer: COLLISION_LAYER.BUILDING, id: 'world_south'
    });
    this.collisionSystem.addBox(-halfExtent - thickness, -halfExtent, -halfExtent, halfExtent, {
      height, layer: COLLISION_LAYER.BUILDING, id: 'world_west'
    });
    this.collisionSystem.addBox(halfExtent, halfExtent + thickness, -halfExtent, halfExtent, {
      height, layer: COLLISION_LAYER.BUILDING, id: 'world_east'
    });
  }
}
