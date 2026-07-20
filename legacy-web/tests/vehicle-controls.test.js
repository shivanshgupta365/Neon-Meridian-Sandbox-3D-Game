import test from 'node:test';
import assert from 'node:assert/strict';
import * as THREE from 'three';
import { GAME_CONFIG } from '../src/game/config.js';
import { VEHICLE_SPECS } from '../src/game/VehicleCatalog.js';
import { getVehicleForward, getVehicleRight, updateArcadeKinematics } from '../src/game/VehicleKinematics.js';

function createVehicle(yaw = 0, speed = 0) {
  const spec = VEHICLE_SPECS[0];
  const root = new THREE.Group();
  const model = new THREE.Group();
  root.add(model);
  root.rotation.y = yaw;
  model.rotation.y = spec.modelYawOffset;
  return {
    root,
    model,
    speed,
    steerInput: 0,
    handling: { ...spec, ...spec.handling }
  };
}

test('all vehicle meshes face the same +Z direction as their physics roots', () => {
  for (const spec of VEHICLE_SPECS) {
    assert.equal(spec.modelYawOffset, 0, `${spec.id} has reversed visual forward`);
    assert.equal(spec.steeringPolarity, -1);
  }
});

for (const yaw of [0, Math.PI * 0.5, Math.PI, -Math.PI * 0.5]) {
  test(`W accelerates along visible forward at yaw ${yaw}`, () => {
    const vehicle = createVehicle(yaw);
    const initialForward = getVehicleForward(vehicle.root).clone();
    for (let step = 0; step < 60; step += 1) {
      updateArcadeKinematics(vehicle, { throttle: 1, steer: 0, handbrake: false }, 1 / 60, GAME_CONFIG.vehicles);
      vehicle.root.position.addScaledVector(getVehicleForward(vehicle.root), vehicle.speed / 60);
    }
    assert.ok(vehicle.speed > 0);
    assert.ok(vehicle.root.position.dot(initialForward) > 1);
  });
}

test('S brakes forward motion before engaging reverse', () => {
  const vehicle = createVehicle(0, 7);
  const first = updateArcadeKinematics(vehicle, { throttle: -1, steer: 0, handbrake: false }, 1 / 60, GAME_CONFIG.vehicles);
  assert.equal(first.braking, true);
  assert.ok(vehicle.speed >= 0);
  for (let step = 0; step < 90; step += 1) {
    updateArcadeKinematics(vehicle, { throttle: -1, steer: 0, handbrake: false }, 1 / 60, GAME_CONFIG.vehicles);
  }
  assert.ok(vehicle.speed < 0);
});

test('A turns toward vehicle-local left and D toward vehicle-local right', () => {
  const leftVehicle = createVehicle(0, 8);
  const originalForward = getVehicleForward(leftVehicle.root).clone();
  const localRight = getVehicleRight(leftVehicle.root).clone();
  updateArcadeKinematics(leftVehicle, { throttle: 1, steer: -1, handbrake: false }, 0.2, GAME_CONFIG.vehicles);
  const leftTurnDelta = getVehicleForward(leftVehicle.root).sub(originalForward);
  assert.ok(leftTurnDelta.dot(localRight) < 0, 'A must move nose toward local left');

  const rightVehicle = createVehicle(0, 8);
  updateArcadeKinematics(rightVehicle, { throttle: 1, steer: 1, handbrake: false }, 0.2, GAME_CONFIG.vehicles);
  const rightTurnDelta = getVehicleForward(rightVehicle.root).sub(originalForward);
  assert.ok(rightTurnDelta.dot(localRight) > 0, 'D must move nose toward local right');
});

test('handbrake reduces speed faster than ordinary coasting', () => {
  const coasting = createVehicle(0, 10);
  const braking = createVehicle(0, 10);
  updateArcadeKinematics(coasting, { throttle: 0, steer: 0, handbrake: false }, 0.25, GAME_CONFIG.vehicles);
  updateArcadeKinematics(braking, { throttle: 0, steer: 0, handbrake: true }, 0.25, GAME_CONFIG.vehicles);
  assert.ok(braking.speed < coasting.speed);
});
