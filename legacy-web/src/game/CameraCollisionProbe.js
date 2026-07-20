import * as THREE from 'three';
import { CAMERA_COLLISION_LAYERS } from './CollisionSystem.js';

const DEFAULT_OPTIONS = Object.freeze({
  sampleCount: 12,
  nearTargetClearance: 1.7,
  smoothing: 0.28,
  recoverySmoothing: 0.08
});

export class CameraCollisionProbe {
  constructor(collisionSystem, options = {}) {
    this.collisionSystem = collisionSystem;
    this.options = { ...DEFAULT_OPTIONS, ...options };
    this.layers = options.layers ?? CAMERA_COLLISION_LAYERS;
    this.lastResolved = new THREE.Vector3();
    this.offset = new THREE.Vector3();
    this.direction = new THREE.Vector3();
    this.candidate = new THREE.Vector3();
    this.resolved = new THREE.Vector3();
    this.debug = { hit: false, pullIn: 0, distance: 0 };
  }

  resolve(lookAt, desired, radius, dt) {
    this.offset.subVectors(desired, lookAt);
    const fullDistance = this.offset.length();
    if (fullDistance <= 0.001) {
      this.debug.hit = false;
      this.debug.pullIn = 0;
      this.debug.distance = 0;
      this.lastResolved.copy(desired);
      return this.lastResolved;
    }

    this.direction.copy(this.offset).multiplyScalar(1 / fullDistance);
    this.resolved.copy(desired);
    let hit = false;
    const steps = this.options.sampleCount;
    const nearT = Math.min(0.95, this.options.nearTargetClearance / fullDistance);

    for (let index = 1; index <= steps; index += 1) {
      const t = nearT + (((1 - nearT) * index) / steps);
      this.candidate.copy(lookAt).addScaledVector(this.offset, t);
      if (!this.collisionSystem.intersectsCircle(this.candidate.x, this.candidate.z, radius, this.layers)) continue;
      const safeDistance = Math.max(
        this.options.nearTargetClearance,
        fullDistance * (t - (1 / steps))
      );
      this.resolved.copy(lookAt).addScaledVector(this.direction, safeDistance);
      hit = true;
      break;
    }

    if (this.lastResolved.lengthSq() === 0) {
      this.lastResolved.copy(this.resolved);
    } else {
      const smoothing = hit ? this.options.smoothing : this.options.recoverySmoothing;
      this.lastResolved.lerp(this.resolved, 1 - Math.pow(1 - smoothing, dt * 60));
    }

    const resolvedDistance = lookAt.distanceTo(this.lastResolved);
    this.debug.hit = hit;
    this.debug.pullIn = hit ? Math.max(0, fullDistance - resolvedDistance) : 0;
    this.debug.distance = resolvedDistance;
    return this.lastResolved;
  }

  getDebugInfo() {
    return { ...this.debug };
  }
}
