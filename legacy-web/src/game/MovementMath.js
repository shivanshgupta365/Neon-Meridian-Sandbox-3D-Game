import * as THREE from 'three';

const WORLD_UP = new THREE.Vector3(0, 1, 0);

export function getCameraPlanarBasis(camera, outForward = new THREE.Vector3(), outRight = new THREE.Vector3()) {
  camera.getWorldDirection(outForward);
  outForward.y = 0;
  if (outForward.lengthSq() < 0.000001) outForward.set(0, 0, 1);
  outForward.normalize();
  outRight.crossVectors(outForward, WORLD_UP).normalize();
  return { forward: outForward, right: outRight };
}

export function composeCameraRelativeMove(move, forward, right, target = new THREE.Vector3()) {
  target.set(0, 0, 0);
  target.addScaledVector(forward, move.z);
  target.addScaledVector(right, move.x);
  if (target.lengthSq() > 1) target.normalize();
  return target;
}

export function dampAngle(current, target, smoothing, dt) {
  const difference = Math.atan2(Math.sin(target - current), Math.cos(target - current));
  return current + difference * (1 - Math.exp(-smoothing * dt));
}
