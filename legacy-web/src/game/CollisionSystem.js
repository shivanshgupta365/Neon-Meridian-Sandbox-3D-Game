import * as THREE from 'three';

export const COLLISION_LAYER = Object.freeze({
  PLAYER: 'player',
  VEHICLE: 'vehicle',
  TRAFFIC: 'traffic',
  BUILDING: 'building',
  PROP: 'prop',
  CAMERA_ONLY: 'cameraOnly',
  TRIGGER: 'trigger'
});

export const PHYSICAL_COLLISION_LAYERS = Object.freeze([
  COLLISION_LAYER.BUILDING,
  COLLISION_LAYER.PROP,
  COLLISION_LAYER.VEHICLE,
  COLLISION_LAYER.TRAFFIC
]);

export const CAMERA_COLLISION_LAYERS = Object.freeze([
  COLLISION_LAYER.BUILDING,
  COLLISION_LAYER.CAMERA_ONLY
]);

function toLayerSet(layers = PHYSICAL_COLLISION_LAYERS) {
  if (layers instanceof Set) return layers;
  if (Array.isArray(layers)) return new Set(layers);
  return new Set([layers]);
}

function getLayerColor(layer) {
  switch (layer) {
    case COLLISION_LAYER.BUILDING:
      return 0xffd447;
    case COLLISION_LAYER.PROP:
      return 0x79e6a4;
    case COLLISION_LAYER.VEHICLE:
    case COLLISION_LAYER.TRAFFIC:
      return 0x71c7ff;
    case COLLISION_LAYER.CAMERA_ONLY:
      return 0xff8dd8;
    case COLLISION_LAYER.TRIGGER:
      return 0xb690ff;
    default:
      return 0xffffff;
  }
}

export class CollisionSystem {
  constructor(scene) {
    this.scene = scene;
    this.colliders = [];
    this.helpers = [];
    this.debugVisible = false;
  }

  clear() {
    this.colliders.length = 0;
    this.helpers.forEach((helper) => this.scene.remove(helper));
    this.helpers.length = 0;
  }

  addBox(minX, maxX, minZ, maxZ, heightOrOptions = 4, maybeOptions = {}) {
    const options = typeof heightOrOptions === 'object'
      ? heightOrOptions
      : { ...maybeOptions, height: heightOrOptions };
    const height = options.height ?? 4;
    const layer = options.layer ?? COLLISION_LAYER.BUILDING;
    const collider = {
      id: options.id ?? `collider_${this.colliders.length}`,
      minX,
      maxX,
      minZ,
      maxZ,
      height,
      layer,
      blocksCamera: options.blocksCamera ?? (
        layer === COLLISION_LAYER.BUILDING ||
        layer === COLLISION_LAYER.PROP ||
        layer === COLLISION_LAYER.CAMERA_ONLY
      )
    };
    this.colliders.push(collider);

    const geometry = new THREE.BoxGeometry(maxX - minX, height, maxZ - minZ);
    const material = new THREE.MeshBasicMaterial({
      color: getLayerColor(layer),
      wireframe: true,
      transparent: true,
      opacity: 0.14
    });
    const helper = new THREE.Mesh(geometry, material);
    helper.position.set((minX + maxX) * 0.5, height * 0.5, (minZ + maxZ) * 0.5);
    helper.visible = this.debugVisible;
    helper.userData.colliderId = collider.id;
    helper.userData.collisionLayer = layer;
    this.scene.add(helper);
    this.helpers.push(helper);
    return collider;
  }

  addBoxFromObject(object, padding = 0.3, heightOverride = null, options = {}) {
    if (heightOverride && typeof heightOverride === 'object') {
      options = heightOverride;
      heightOverride = null;
    }
    const box = new THREE.Box3().setFromObject(object);
    if (!Number.isFinite(box.min.x)) return;
    const height = heightOverride ?? Math.max(2, box.max.y - box.min.y);
    return this.addBox(
      box.min.x - padding,
      box.max.x + padding,
      box.min.z - padding,
      box.max.z + padding,
      height,
      options
    );
  }

  intersectsCircle(x, z, radius, layers = PHYSICAL_COLLISION_LAYERS) {
    const layerSet = toLayerSet(layers);
    for (const collider of this.colliders) {
      if (!layerSet.has(collider.layer)) continue;
      if (x + radius > collider.minX && x - radius < collider.maxX && z + radius > collider.minZ && z - radius < collider.maxZ) {
        return true;
      }
    }
    return false;
  }

  containsPoint(x, z, padding = 0, layers = PHYSICAL_COLLISION_LAYERS) {
    const layerSet = toLayerSet(layers);
    for (const collider of this.colliders) {
      if (!layerSet.has(collider.layer)) continue;
      if (
        x >= collider.minX - padding &&
        x <= collider.maxX + padding &&
        z >= collider.minZ - padding &&
        z <= collider.maxZ + padding
      ) {
        return true;
      }
    }
    return false;
  }

  raycast2D(origin, direction, maxDistance, layers = [COLLISION_LAYER.BUILDING, COLLISION_LAYER.PROP]) {
    const layerSet = toLayerSet(layers);
    let closest = null;
    for (const collider of this.colliders) {
      if (!layerSet.has(collider.layer)) continue;
      const invX = Math.abs(direction.x) > 0.000001 ? 1 / direction.x : Infinity;
      const invZ = Math.abs(direction.z) > 0.000001 ? 1 / direction.z : Infinity;
      let tx1 = (collider.minX - origin.x) * invX;
      let tx2 = (collider.maxX - origin.x) * invX;
      let tz1 = (collider.minZ - origin.z) * invZ;
      let tz2 = (collider.maxZ - origin.z) * invZ;
      if (tx1 > tx2) [tx1, tx2] = [tx2, tx1];
      if (tz1 > tz2) [tz1, tz2] = [tz2, tz1];
      const entry = Math.max(tx1, tz1, 0);
      const exit = Math.min(tx2, tz2);
      if (exit < entry || entry > maxDistance) continue;
      if (!closest || entry < closest.distance) closest = { distance: entry, collider };
    }
    return closest;
  }

  getStatsByLayer() {
    return this.colliders.reduce((stats, collider) => {
      stats[collider.layer] = (stats[collider.layer] ?? 0) + 1;
      return stats;
    }, {});
  }

  setDebugVisible(visible) {
    this.debugVisible = visible;
    this.helpers.forEach((helper) => {
      helper.visible = visible;
    });
  }
}
