import { THREE } from '../lib/three.js';
import { GameConfig } from '../config.js';
import { intersectsSolid, isRoadGreenForAxis } from './world.js';

const VEHICLE_CATALOG = [
  { id: 'vehicle-sedan', className: 'compact', top: 13, radius: 1.35 },
  { id: 'vehicle-suv', className: 'suv', top: 12, radius: 1.5 },
  { id: 'vehicle-truck', className: 'truck', top: 10.2, radius: 1.75 },
  { id: 'vehicle-firetruck', className: 'truck', top: 9.5, radius: 1.9 },
  { id: 'vehicle-taxi', className: 'compact', top: 13.5, radius: 1.35 }
];

function sampleLanePoint(lane, t) {
  const points = lane.points;
  const segCount = points.length - 1;
  const scaled = t * segCount;
  const i = Math.min(segCount - 1, Math.max(0, Math.floor(scaled)));
  const f = scaled - i;
  const p = points[i].clone().lerp(points[i + 1], f);
  return p;
}

function lookAtLaneDirection(object, lane, t) {
  const p = sampleLanePoint(lane, t);
  const p2 = sampleLanePoint(lane, (t + 0.01) % 1);
  const dir = p2.sub(p);
  object.rotation.y = Math.atan2(dir.x, dir.z);
}

function addHeadlights(vehicle) {
  const l1 = new THREE.PointLight(0xffefc2, 0, 16, 2);
  const l2 = new THREE.PointLight(0xffefc2, 0, 16, 2);
  l1.position.set(-0.45, 0.8, 1.45);
  l2.position.set(0.45, 0.8, 1.45);
  vehicle.object.add(l1, l2);
  vehicle.headlights = [l1, l2];
}

function distanceToGrid(value, spacing) {
  const mod = ((value % spacing) + spacing) % spacing;
  return Math.min(mod, spacing - mod);
}

function forwardFromObject(object) {
  return new THREE.Vector3(0, 0, 1).applyQuaternion(object.quaternion);
}

function nearestLaneProjection(lane, point) {
  let bestDistSq = Number.POSITIVE_INFINITY;
  let bestLaneT = 0;
  const points = lane.points;
  const segCount = points.length - 1;

  for (let i = 0; i < segCount; i++) {
    const a = points[i];
    const b = points[i + 1];
    const ab = b.clone().sub(a);
    const ap = point.clone().sub(a);
    const abLenSq = Math.max(1e-6, ab.lengthSq());
    const f = Math.max(0, Math.min(1, ap.dot(ab) / abLenSq));
    const proj = a.clone().addScaledVector(ab, f);
    const dSq = proj.distanceToSquared(point);
    if (dSq < bestDistSq) {
      bestDistSq = dSq;
      bestLaneT = (i + f) / segCount;
    }
  }

  return { laneT: bestLaneT, distSq: bestDistSq };
}

function isPedestrianBlocking({ state, vehicle, lookAhead = 3.8 }) {
  const forward = forwardFromObject(vehicle.object);
  const center = vehicle.object.position;

  const candidates = [];
  if (!state.currentVehicleId && state.actors.player?.object?.visible) {
    candidates.push(state.actors.player);
  }
  for (const npc of state.actors.npcs) {
    if (npc?.alive && npc.object?.visible) candidates.push(npc);
  }
  for (const enemy of state.actors.enemies || []) {
    if (enemy?.alive && enemy.object?.visible) candidates.push(enemy);
  }

  for (const actor of candidates) {
    const diff = actor.object.position.clone().sub(center);
    const along = diff.dot(forward);
    if (along <= 0 || along > lookAhead) continue;
    const lateral = diff.sub(forward.clone().multiplyScalar(along)).length();
    const actorRadius = actor.radius || GameConfig.npc.radius;
    const hitRadius = vehicle.radius + actorRadius * 0.8;
    if (lateral < hitRadius) return true;
  }

  return false;
}

function hasVehicleBlocking({ state, vehicle, x, z, pad = 0.3 }) {
  for (const other of state.actors.vehicles) {
    if (other.id === vehicle.id) continue;
    const d = Math.hypot(other.object.position.x - x, other.object.position.z - z);
    if (d < other.radius + vehicle.radius + pad) return true;
  }
  return false;
}

export function spawnVehicles({ scene, state, assets, rng }) {
  state.actors.vehicles.length = 0;
  const lanes = state.world.laneGraph;

  for (let i = 0; i < GameConfig.vehicle.count; i++) {
    const choice = VEHICLE_CATALOG[Math.floor(rng() * VEHICLE_CATALOG.length)];
    const lane = lanes[Math.floor(rng() * lanes.length)];
    const t = rng();

    const object = assets.createInstance(choice.id);
    object.scale.setScalar(0.95 + rng() * 0.25);

    const pos = sampleLanePoint(lane, t);
    object.position.copy(pos);
    lookAtLaneDirection(object, lane, t);

    const vehicle = {
      id: `vehicle-${i}`,
      object,
      assetId: choice.id,
      className: choice.className,
      radius: choice.radius * object.scale.x,
      lane,
      laneT: t,
      baseSpeed: choice.top,
      speed: choice.top * (0.75 + rng() * 0.4),
      driveSpeed: 0,
      aiPaused: false,
      occupiedByPlayer: false,
      hasDriver: true,
      headlights: []
    };

    addHeadlights(vehicle);
    scene.add(object);
    state.actors.vehicles.push(vehicle);
  }
}

export function nearestVehicle(state, maxDistance) {
  const player = state.actors.player;
  if (!player) return null;
  let best = null;
  let dist = maxDistance;

  for (const vehicle of state.actors.vehicles) {
    if (vehicle.occupiedByPlayer) continue;
    const d = vehicle.object.position.distanceTo(player.object.position);
    if (d < dist) {
      dist = d;
      best = vehicle;
    }
  }
  return best;
}

export function updateTrafficVehicles({ state, dt }) {
  for (const vehicle of state.actors.vehicles) {
    if (vehicle.aiPaused || vehicle.occupiedByPlayer) continue;
    if (!vehicle.lane) continue;

    const lane = vehicle.lane;
    const axis = lane.axis;
    let targetSpeed = vehicle.speed;

    if (!isRoadGreenForAxis(state, axis)) {
      const p = sampleLanePoint(lane, vehicle.laneT);
      const nearIntersection = axis === 'x'
        ? distanceToGrid(p.x, GameConfig.world.roadSpacing) < 3.6
        : distanceToGrid(p.z, GameConfig.world.roadSpacing) < 3.6;
      if (nearIntersection) targetSpeed = 0;
    }

    for (const other of state.actors.vehicles) {
      if (other === vehicle || !other.lane || other.lane.id !== lane.id) continue;
      const ahead = other.laneT - vehicle.laneT;
      const wrappedAhead = ahead < 0 ? ahead + 1 : ahead;
      if (wrappedAhead > 0 && wrappedAhead < 0.07) {
        const brakeFactor = Math.max(0, wrappedAhead / 0.07);
        targetSpeed = Math.min(targetSpeed, other.speed * brakeFactor);
      }
    }

    if (isPedestrianBlocking({ state, vehicle })) {
      targetSpeed = 0;
    }

    vehicle.speed += (targetSpeed - vehicle.speed) * Math.min(1, dt * 2.8);
    vehicle.laneT = (vehicle.laneT + (vehicle.speed * dt) / 220) % 1;

    const p = sampleLanePoint(lane, vehicle.laneT);
    if (!hasVehicleBlocking({ state, vehicle, x: p.x, z: p.z, pad: 0.05 })) {
      vehicle.object.position.copy(p);
      lookAtLaneDirection(vehicle.object, lane, vehicle.laneT);
    }
  }
}

export function updateDrivenVehicle({ state, dt, intent }) {
  const id = state.currentVehicleId;
  if (!id) return;
  const vehicle = state.actors.vehicles.find((v) => v.id === id);
  if (!vehicle) return;

  const throttle = intent.z;
  const steer = intent.x;

  const maxSpeed = state.sprint ? GameConfig.vehicle.driveTopSpeedSprint : GameConfig.vehicle.driveTopSpeed;
  const desired = throttle * maxSpeed;

  const accel = Math.abs(throttle) > 0.001
    ? GameConfig.vehicle.driveAcceleration
    : GameConfig.vehicle.driveBrake;
  const diff = desired - vehicle.driveSpeed;
  const step = Math.sign(diff) * Math.min(Math.abs(diff), accel * dt);
  vehicle.driveSpeed += step;

  if (Math.abs(throttle) < 0.001) {
    vehicle.driveSpeed *= Math.max(0, 1 - GameConfig.vehicle.driveDrag * dt);
  }

  const steerScale = (GameConfig.vehicle.steerBase + GameConfig.vehicle.steerAtSpeed * Math.min(1, Math.abs(vehicle.driveSpeed) / maxSpeed));
  vehicle.object.rotation.y += steer * steerScale * dt;

  const forward = new THREE.Vector3(0, 0, 1).applyQuaternion(vehicle.object.quaternion);
  const nx = vehicle.object.position.x + forward.x * vehicle.driveSpeed * dt;
  const nz = vehicle.object.position.z + forward.z * vehicle.driveSpeed * dt;
  const blockedByPedestrian = isPedestrianBlocking({ state, vehicle, lookAhead: 2.5 });
  const blockedByVehicle = hasVehicleBlocking({ state, vehicle, x: nx, z: nz, pad: 0.2 });

  if (!blockedByPedestrian && !blockedByVehicle && Math.abs(nx) < 118 && Math.abs(nz) < 118 && !intersectsSolid(state, nx, nz, vehicle.radius)) {
    vehicle.object.position.x = nx;
    vehicle.object.position.z = nz;
  } else {
    vehicle.driveSpeed *= -0.2;
  }

  const player = state.actors.player;
  if (player) {
    player.object.position.set(vehicle.object.position.x, player.object.position.y, vehicle.object.position.z);
    player.object.rotation.y = vehicle.object.rotation.y;
  }
}

export function setNightHeadlights(state) {
  const intensity = state.world.nightBlend > 0.48 ? (state.world.nightBlend - 0.48) * 4 : 0;
  for (const vehicle of state.actors.vehicles) {
    for (const light of vehicle.headlights) light.intensity = intensity;
  }
}

export function syncVehicleToNearestLane(state, vehicle) {
  if (!vehicle || !Array.isArray(state.world.laneGraph) || state.world.laneGraph.length === 0) return;
  let bestLane = null;
  let bestLaneT = 0;
  let bestDistSq = Number.POSITIVE_INFINITY;
  const point = vehicle.object.position;

  for (const lane of state.world.laneGraph) {
    const projection = nearestLaneProjection(lane, point);
    if (projection.distSq < bestDistSq) {
      bestDistSq = projection.distSq;
      bestLane = lane;
      bestLaneT = projection.laneT;
    }
  }

  if (!bestLane) return;
  vehicle.lane = bestLane;
  vehicle.laneT = bestLaneT;
  vehicle.speed = Math.max(0, Math.min(vehicle.baseSpeed || vehicle.speed, Math.abs(vehicle.driveSpeed) || vehicle.speed));
  lookAtLaneDirection(vehicle.object, bestLane, bestLaneT);
}
