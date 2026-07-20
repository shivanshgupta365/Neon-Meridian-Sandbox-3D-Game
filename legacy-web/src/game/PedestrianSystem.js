import * as THREE from 'three';
import { GAME_CONFIG } from './config.js';

export class PedestrianSystem {
  constructor(characterFactory, scene, collisionSystem = null) {
    this.characterFactory = characterFactory;
    this.scene = scene;
    this.collisionSystem = collisionSystem;
    this.pedestrians = [];
    this._positionCache = [];
    this._updateCursor = 0;
    this._tmpDelta = new THREE.Vector3();
    this._tmpNext = new THREE.Vector3();
  }

  spawnPedestrians(routes, skinIds) {
    routes.forEach((route, index) => {
      const actor = this.characterFactory.createCharacter({
        skinId: skinIds[index % skinIds.length]
      });
      actor.root.position.copy(route[0]);
      actor.root.scale.setScalar(0.94);
      actor.route = route;
      actor.routeIndex = 1;
      actor.speed = GAME_CONFIG.traffic.pedestrianSpeed + (index * 0.1);
      actor.blockedTime = 0;
      this.scene.add(actor.root);
      this.pedestrians.push(actor);
    });
  }

  getPedestrians() {
    this._positionCache.length = 0;
    for (const actor of this.pedestrians) {
      this._positionCache.push(actor.root.position);
    }
    return this._positionCache;
  }

  update(dt, playerPosition = null) {
    const farDistanceSq = GAME_CONFIG.traffic.pedestrianFarDistance * GAME_CONFIG.traffic.pedestrianFarDistance;
    const farStride = Math.max(1, GAME_CONFIG.traffic.pedestrianFarStride);

    for (let index = 0; index < this.pedestrians.length; index += 1) {
      const actor = this.pedestrians[index];
      const isFar = playerPosition
        ? actor.root.position.distanceToSquared(playerPosition) > farDistanceSq
        : false;
      if (isFar && farStride > 1 && (index % farStride) !== this._updateCursor) {
        continue;
      }

      const localDt = isFar ? dt * farStride : dt;
      actor.mixer.update(localDt);
      const target = actor.route[actor.routeIndex % actor.route.length];
      this._tmpDelta.copy(target).sub(actor.root.position);
      this._tmpDelta.y = 0;
      const distance = this._tmpDelta.length();
      if (distance < 0.6) {
        actor.routeIndex += 1;
        continue;
      }

      const targetAngle = Math.atan2(this._tmpDelta.x, this._tmpDelta.z);
      const angleDiff = Math.atan2(
        Math.sin(targetAngle - actor.root.rotation.y),
        Math.cos(targetAngle - actor.root.rotation.y)
      );
      actor.root.rotation.y += angleDiff * (1 - Math.exp(-6 * localDt));
      const step = Math.min(distance, actor.speed * localDt);
      this._tmpNext.copy(actor.root.position).addScaledVector(this._tmpDelta.normalize(), step);
      const blocked = this.collisionSystem?.intersectsCircle(this._tmpNext.x, this._tmpNext.z, 0.36) ?? false;
      if (!blocked) {
        actor.root.position.copy(this._tmpNext);
        actor.blockedTime = 0;
      } else {
        actor.blockedTime += localDt;
        if (actor.blockedTime > 1.2) {
          actor.routeIndex += 1;
          actor.blockedTime = 0;
        }
      }
      actor.play('run');
    }

    if (farStride > 1) {
      this._updateCursor = (this._updateCursor + 1) % farStride;
    }
  }
}
