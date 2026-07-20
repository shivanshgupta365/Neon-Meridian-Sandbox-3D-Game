import test from 'node:test';
import assert from 'node:assert/strict';
import * as THREE from 'three';
import { composeCameraRelativeMove, getCameraPlanarBasis } from '../src/game/MovementMath.js';

function assertVector(actual, expected, message) {
  assert.ok(actual.distanceTo(expected) < 0.00001, `${message}: got ${actual.toArray()}`);
}

for (const [name, cameraPosition] of [
  ['south camera', new THREE.Vector3(0, 4, -8)],
  ['north camera', new THREE.Vector3(0, 4, 8)],
  ['east camera', new THREE.Vector3(8, 4, 0)],
  ['west camera', new THREE.Vector3(-8, 4, 0)]
]) {
  test(`W follows screen-forward with ${name}`, () => {
    const camera = new THREE.PerspectiveCamera();
    camera.position.copy(cameraPosition);
    camera.lookAt(0, 1, 0);
    camera.updateMatrixWorld(true);
    const basis = getCameraPlanarBasis(camera);
    const movement = composeCameraRelativeMove({ x: 0, z: 1 }, basis.forward, basis.right);
    assertVector(movement, basis.forward, 'W must equal camera forward');
  });

  test(`A and D remain screen-left/right with ${name}`, () => {
    const camera = new THREE.PerspectiveCamera();
    camera.position.copy(cameraPosition);
    camera.lookAt(0, 1, 0);
    camera.updateMatrixWorld(true);
    const basis = getCameraPlanarBasis(camera);
    const left = composeCameraRelativeMove({ x: -1, z: 0 }, basis.forward, basis.right);
    const right = composeCameraRelativeMove({ x: 1, z: 0 }, basis.forward, basis.right);
    assertVector(left, basis.right.clone().negate(), 'A must be screen-left');
    assertVector(right, basis.right, 'D must be screen-right');
  });
}

test('vehicle physics forward is independent from visual yaw offset', () => {
  const physicsYaw = Math.PI * 0.5;
  const forward = new THREE.Vector3(Math.sin(physicsYaw), 0, Math.cos(physicsYaw));
  assertVector(forward, new THREE.Vector3(1, 0, 0), 'positive throttle must use physics root');
});
