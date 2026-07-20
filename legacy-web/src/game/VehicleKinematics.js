import * as THREE from 'three';

export function approach(current, target, amount) {
  if (current < target) return Math.min(current + amount, target);
  if (current > target) return Math.max(current - amount, target);
  return target;
}

export function getVehicleForward(root, target = new THREE.Vector3()) {
  return target.set(Math.sin(root.rotation.y), 0, Math.cos(root.rotation.y));
}

export function getVehicleRight(root, target = new THREE.Vector3()) {
  return target.set(-Math.cos(root.rotation.y), 0, Math.sin(root.rotation.y));
}

export function computeDriveTarget(speed, throttle, limits) {
  if (throttle > 0) {
    return speed < -0.25 ? { targetSpeed: 0, braking: true } : {
      targetSpeed: throttle * limits.maxForwardSpeed,
      braking: false
    };
  }
  if (throttle < 0) {
    return speed > 0.25 ? { targetSpeed: 0, braking: true } : {
      targetSpeed: throttle * limits.maxReverseSpeed,
      braking: false
    };
  }
  return { targetSpeed: 0, braking: false };
}

export function updateArcadeKinematics(vehicle, input, dt, limits) {
  const handling = vehicle.handling;
  const throttle = THREE.MathUtils.clamp(input.throttle, -1, 1);
  const rawSteer = THREE.MathUtils.clamp(input.steer, -1, 1);
  const driveTarget = computeDriveTarget(vehicle.speed, throttle, limits);
  const handbrake = Boolean(input.handbrake);

  const acceleration = driveTarget.braking
    ? limits.driveBrake * 1.25
    : Math.abs(driveTarget.targetSpeed) > Math.abs(vehicle.speed)
      ? limits.driveAcceleration * handling.accel
      : limits.driveBrake;
  vehicle.speed = approach(vehicle.speed, driveTarget.targetSpeed, acceleration * dt);

  if (Math.abs(throttle) < 0.05) {
    const coastDrag = handbrake ? limits.driveBrake * 1.4 : limits.drag;
    vehicle.speed = approach(vehicle.speed, 0, coastDrag * dt);
  }
  if (handbrake) vehicle.speed = approach(vehicle.speed, 0, limits.driveBrake * 0.72 * dt);

  const steerResponse = handbrake ? 14 : 9;
  vehicle.steerInput = THREE.MathUtils.damp(vehicle.steerInput ?? 0, rawSteer, steerResponse, dt);
  const speedRatio = Math.min(1, Math.abs(vehicle.speed) / limits.maxForwardSpeed);
  const lowSpeedAuthority = 0.24 + speedRatio * 0.76;
  const highSpeedReduction = THREE.MathUtils.lerp(1, handling.grip, speedRatio);
  const handbrakeBoost = handbrake ? 1.32 : 1;
  const reverseSign = vehicle.speed < -0.05 ? -1 : 1;
  const yawDelta = vehicle.steerInput
    * handling.steeringPolarity
    * reverseSign
    * limits.steeringRate
    * handling.steer
    * handling.steeringLimit
    * lowSpeedAuthority
    * highSpeedReduction
    * handbrakeBoost
    * dt;
  vehicle.root.rotation.y += yawDelta;

  const bodyRoll = -vehicle.steerInput * speedRatio * (handbrake ? 0.09 : 0.045);
  const visualModel = vehicle.model ?? vehicle.root.children[0];
  if (visualModel) visualModel.rotation.z = THREE.MathUtils.damp(visualModel.rotation.z, bodyRoll, 8, dt);
  return { yawDelta, handbrake, braking: driveTarget.braking };
}
