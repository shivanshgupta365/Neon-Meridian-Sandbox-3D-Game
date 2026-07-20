import * as THREE from 'three';
import { GAME_CONFIG } from './config.js';
import { composeCameraRelativeMove, dampAngle } from './MovementMath.js';

export class PlayerController {
  constructor(actor, collisionSystem) {
    this.actor = actor;
    this.collisionSystem = collisionSystem;
    this.onFoot = true;
    this.forward = new THREE.Vector3();
    this.right = new THREE.Vector3();
    this.desired = new THREE.Vector3();
    this.horizontal = new THREE.Vector3();
    this.dynamicObstacles = [];
  }

  setOnFoot(active) {
    this.onFoot = active;
    this.actor.root.visible = active;
  }

  get position() {
    return this.actor.root.position;
  }

  get followTarget() {
    return this.actor.root;
  }

  teleport(position) {
    this.actor.root.position.copy(position);
  }

  setDynamicObstacles(obstacles) {
    this.dynamicObstacles = obstacles;
  }

  #isBlocked(x, z) {
    if (this.collisionSystem.intersectsCircle(x, z, GAME_CONFIG.player.radius)) return true;
    for (const obstacle of this.dynamicObstacles) {
      const position = obstacle.root?.position ?? obstacle.model?.position ?? obstacle.position;
      if (!position) continue;
      const minDistance = GAME_CONFIG.player.radius + ((obstacle.radius ?? 1.4) * 0.72);
      const nextDistanceSq = ((x - position.x) ** 2) + ((z - position.z) ** 2);
      const currentDistanceSq = this.actor.root.position.distanceToSquared(position);
      if (nextDistanceSq < minDistance * minDistance && nextDistanceSq < currentDistanceSq) return true;
    }
    return false;
  }

  update(dt, input, cameraBasis) {
    this.actor.mixer.update(dt);
    if (!this.onFoot) return;

    const move = input.move;
    const moving = move.x !== 0 || move.z !== 0;
    const speed = input.runHeld ? GAME_CONFIG.player.runSpeed : GAME_CONFIG.player.walkSpeed;
    const forward = this.forward.copy(cameraBasis.forward);
    const right = this.right.copy(cameraBasis.right);
    const desired = this.desired.set(0, 0, 0);

    if (moving) {
      composeCameraRelativeMove(move, forward, right, desired).multiplyScalar(speed);
    }

    const horizontal = this.horizontal.set(this.actor.velocity.x, 0, this.actor.velocity.z);
    const acceleration = moving ? GAME_CONFIG.player.acceleration : GAME_CONFIG.player.deceleration;
    horizontal.lerp(desired, 1 - Math.exp(-acceleration * dt));
    this.actor.velocity.x = horizontal.x;
    this.actor.velocity.z = horizontal.z;

    if (input.consumeToggle('jumpAction') && Math.abs(this.actor.root.position.y) < 0.001) {
      this.actor.verticalVelocity = GAME_CONFIG.player.jumpVelocity;
    }

    this.actor.verticalVelocity -= GAME_CONFIG.player.gravity * dt;
    this.actor.root.position.y += this.actor.verticalVelocity * dt;
    if (this.actor.root.position.y < 0) {
      this.actor.root.position.y = 0;
      this.actor.verticalVelocity = 0;
    }

    const nextX = this.actor.root.position.x + this.actor.velocity.x * dt;
    const nextZ = this.actor.root.position.z + this.actor.velocity.z * dt;
    if (!this.#isBlocked(nextX, this.actor.root.position.z)) {
      this.actor.root.position.x = nextX;
    }
    if (!this.#isBlocked(this.actor.root.position.x, nextZ)) {
      this.actor.root.position.z = nextZ;
    }

    if (moving) {
      const facing = Math.atan2(desired.x, desired.z);
      this.actor.root.rotation.y = dampAngle(
        this.actor.root.rotation.y,
        facing,
        GAME_CONFIG.player.turnLerp,
        dt
      );
    }

    if (this.actor.root.position.y > 0.05) {
      this.actor.play('jump');
    } else if (moving) {
      this.actor.play('run');
    } else {
      this.actor.play('idle');
    }
  }
}
