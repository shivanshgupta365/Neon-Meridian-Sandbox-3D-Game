import * as THREE from 'three';
import { OrbitControls } from 'three/examples/jsm/controls/OrbitControls.js';
import { GAME_CONFIG } from './config.js';
import { getCameraModeConfig } from './CameraModeConfig.js';
import { getCameraPlanarBasis } from './MovementMath.js';

function dampAngle(current, target, smoothing, dt) {
  const difference = Math.atan2(Math.sin(target - current), Math.cos(target - current));
  return current + difference * (1 - Math.exp(-smoothing * dt));
}

export class CameraController {
  constructor(camera, canvas, cameraCollisionProbe) {
    this.camera = camera;
    this.canvas = canvas;
    this.cameraCollisionProbe = cameraCollisionProbe;
    this.distance = GAME_CONFIG.camera.distance;
    this.yaw = Math.PI;
    this.pitch = 0.36;
    this.targetPosition = new THREE.Vector3();
    this.smoothedPosition = new THREE.Vector3();
    this.lookAt = new THREE.Vector3();
    this.desiredLookAt = new THREE.Vector3();
    this.desiredPosition = new THREE.Vector3();
    this.manualLookTimer = 0;
    this.basisForward = new THREE.Vector3(0, 0, 1);
    this.basisRight = new THREE.Vector3(-1, 0, 0);
    this.driveLookAhead = new THREE.Vector3();
    this.debugControls = new OrbitControls(camera, canvas);
    this.debugControls.enabled = false;
    this.debugControls.enablePan = false;
    this.debugControls.enableDamping = true;
    this.debugControls.minDistance = 5;
    this.debugControls.maxDistance = 25;
  }

  setDebugEnabled(enabled, focusTarget = null) {
    this.debugControls.enabled = enabled;
    if (enabled && focusTarget) {
      this.debugControls.target.copy(focusTarget);
    }
  }

  update(input, followTarget, mode, dt, aiming = false, drivingState = null) {
    if (this.debugControls.enabled) {
      if (followTarget) this.debugControls.target.copy(followTarget.position);
      this.debugControls.update();
      return;
    }

    const look = input.consumeLookDelta();
    const zoom = input.consumeZoomDelta();
    const modeConfig = getCameraModeConfig(mode, aiming);

    this.yaw -= look.x * GAME_CONFIG.camera.yawSpeed;
    this.pitch -= look.y * GAME_CONFIG.camera.pitchSpeed;
    this.pitch = Math.max(GAME_CONFIG.camera.minPitch, Math.min(GAME_CONFIG.camera.maxPitch, this.pitch));
    this.distance = Math.max(modeConfig.minDistance, Math.min(modeConfig.maxDistance, this.distance + zoom));

    if (Math.abs(look.x) + Math.abs(look.y) > 0.01) {
      this.manualLookTimer = 1.15;
    } else {
      this.manualLookTimer = Math.max(0, this.manualLookTimer - dt);
    }

    if (mode === 'DRIVING' && this.manualLookTimer <= 0) {
      this.yaw = dampAngle(this.yaw, followTarget.rotation.y, 2.25, dt);
    }

    if (mode === 'DRIVING' && drivingState) {
      const speedRatio = Math.min(1, Math.abs(drivingState.speed ?? 0) / GAME_CONFIG.vehicles.maxForwardSpeed);
      const targetDistance = 9.4 + speedRatio * 2.6;
      this.distance = THREE.MathUtils.damp(this.distance, targetDistance, 3.4, dt);
    }

    const followLerp = modeConfig.followLerp;
    this.desiredLookAt.copy(followTarget.position);
    this.desiredLookAt.y += modeConfig.lookHeight;
    if (mode === 'DRIVING' && drivingState) {
      const speedRatio = Math.min(1, Math.abs(drivingState.speed ?? 0) / GAME_CONFIG.vehicles.maxForwardSpeed);
      this.driveLookAhead.set(Math.sin(followTarget.rotation.y), 0, Math.cos(followTarget.rotation.y));
      this.desiredLookAt.addScaledVector(this.driveLookAhead, 1.1 + speedRatio * 2.2);
    }
    if (aiming) {
      const basis = this.getPlanarBasis();
      this.desiredLookAt.addScaledVector(basis.right, modeConfig.shoulderOffset ?? 0);
    }
    if (this.lookAt.lengthSq() === 0) this.lookAt.copy(this.desiredLookAt);
    const targetSmoothing = mode === 'DRIVING' ? 9 : 13;
    this.lookAt.lerp(this.desiredLookAt, 1 - Math.exp(-targetSmoothing * dt));

    const desired = this.desiredPosition.set(
      this.lookAt.x - Math.sin(this.yaw) * Math.cos(this.pitch) * this.distance,
      this.lookAt.y + modeConfig.height + Math.sin(this.pitch) * this.distance * 0.6,
      this.lookAt.z - Math.cos(this.yaw) * Math.cos(this.pitch) * this.distance
    );

    if (this.smoothedPosition.lengthSq() === 0) {
      this.smoothedPosition.copy(desired);
    }

    const resolved = this.cameraCollisionProbe.resolve(this.lookAt, desired, modeConfig.collisionRadius, dt);

    this.smoothedPosition.lerp(resolved, 1 - Math.pow(1 - followLerp, dt * 60));
    this.camera.position.copy(this.smoothedPosition);
    this.camera.lookAt(this.lookAt);
  }

  getPlanarBasis() {
    return getCameraPlanarBasis(this.camera, this.basisForward, this.basisRight);
  }

  getDebugInfo() {
    return this.cameraCollisionProbe.getDebugInfo();
  }
}
