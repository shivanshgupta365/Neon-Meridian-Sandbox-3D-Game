import * as THREE from 'three';
import { GAME_CONFIG } from './config.js';
import { getVehicleForward, updateArcadeKinematics } from './VehicleKinematics.js';

const VEHICLE_RADIUS = Object.freeze({
  compact: 1.4,
  sport: 1.35,
  suv: 1.55,
  van: 1.7,
  truck: 1.9,
  kart: 1.05,
  utility: 1.65
});

function defaultHandling() {
  return {
    accel: 1,
    steer: 1,
    steeringPolarity: -1,
    steeringLimit: 1,
    grip: 0.84,
    handbrakeGrip: 0.5,
    wheelBase: 2.6
  };
}

export class VehicleController {
  constructor(vehicleFactory, collisionSystem) {
    this.factory = vehicleFactory;
    this.collisionSystem = collisionSystem;
    this.vehicles = [];
    this.currentVehicle = null;
    this.forward = new THREE.Vector3();
    this.nextPosition = new THREE.Vector3();
    this.exitOffset = new THREE.Vector3();
    this.exitPosition = new THREE.Vector3();
    this.dynamicObstacles = [];
    this.debugVisible = false;
  }

  createVehicle({ assetId, className, position, rotationY = 0, color = null, handling = null, enterable = true }) {
    const created = this.factory.create({ assetId, position, rotationY, color, castShadow: true });
    const { root, model, spec } = created;

    const vehicle = {
      root,
      model,
      assetId,
      className,
      radius: VEHICLE_RADIUS[className] ?? 1.5,
      speed: 0,
      occupied: false,
      enterable,
      source: 'parked',
      handling: { ...defaultHandling(), ...spec, ...(handling ?? {}) },
      modelYawOffset: spec.modelYawOffset,
      steerInput: 0
    };

    this.vehicles.push(vehicle);
    root.children.forEach((child) => {
      if (child.userData.vehicleFrontDebug) child.visible = this.debugVisible;
    });
    return vehicle;
  }

  setDebugVisible(visible) {
    this.debugVisible = visible;
    const vehicles = this.currentVehicle && !this.vehicles.includes(this.currentVehicle)
      ? [...this.vehicles, this.currentVehicle]
      : this.vehicles;
    vehicles.forEach((vehicle) => vehicle.root.children.forEach((child) => {
      if (child.userData.vehicleFrontDebug) child.visible = visible;
    }));
  }

  getNearestEnterable(position, maxDistance = GAME_CONFIG.vehicles.enterDistance) {
    let nearest = null;
    let nearestDistance = maxDistance;
    for (const vehicle of this.vehicles) {
      if (!vehicle.enterable || vehicle.occupied) continue;
      const distance = vehicle.root.position.distanceTo(position);
      if (distance < nearestDistance) {
        nearest = vehicle;
        nearestDistance = distance;
      }
    }
    return nearest ? { vehicle: nearest, distance: nearestDistance } : null;
  }

  setDynamicObstacles(obstacles) {
    this.dynamicObstacles = obstacles;
  }

  #hitsDynamicObstacle(vehicle, nextPosition) {
    for (const obstacle of this.dynamicObstacles) {
      const root = obstacle.root ?? obstacle.model;
      const position = root?.position ?? obstacle.position;
      if (!position || root === vehicle.root) continue;
      const minDistance = (vehicle.radius * 0.78) + ((obstacle.radius ?? 1.4) * 0.78);
      const nextDistanceSq = nextPosition.distanceToSquared(position);
      const currentDistanceSq = vehicle.root.position.distanceToSquared(position);
      if (nextDistanceSq < minDistance * minDistance && nextDistanceSq < currentDistanceSq) return true;
    }
    return false;
  }

  enterVehicle(vehicle, player, modeRef) {
    if (!vehicle) return false;
    vehicle.occupied = true;
    this.currentVehicle = vehicle;
    vehicle.root.children.forEach((child) => {
      if (child.userData.vehicleFrontDebug) child.visible = this.debugVisible;
    });
    player.setOnFoot(false);
    modeRef.current = 'DRIVING';
    return true;
  }

  tryToggleVehicle(player, modeRef, candidate = null) {
    if (this.currentVehicle) {
      this.exitVehicle(player, modeRef);
      return true;
    }

    const nearest = candidate ?? this.getNearestEnterable(player.position)?.vehicle ?? null;
    if (!nearest) return false;
    return this.enterVehicle(nearest, player, modeRef);
  }

  attachExternalVehicle(vehicleEntry, player, modeRef) {
    const visualModel = vehicleEntry.model ?? vehicleEntry.root.children[0] ?? null;
    const vehicle = {
      ...vehicleEntry,
      model: visualModel,
      occupied: true,
      enterable: true,
      handling: vehicleEntry.handling ? { ...defaultHandling(), ...vehicleEntry.handling } : defaultHandling(),
      steerInput: vehicleEntry.steerInput ?? 0
    };
    this.currentVehicle = vehicle;
    vehicle.root.children.forEach((child) => {
      if (child.userData.vehicleFrontDebug) child.visible = this.debugVisible;
    });
    player.setOnFoot(false);
    modeRef.current = 'DRIVING';
    return vehicle;
  }

  exitVehicle(player, modeRef) {
    if (!this.currentVehicle) return null;
    const vehicle = this.currentVehicle;
    vehicle.occupied = false;
    const side = vehicle.radius + GAME_CONFIG.player.radius + 0.65;
    const exitOffset = this.exitOffset.set(side, 0, 0).applyAxisAngle(
      new THREE.Vector3(0, 1, 0),
      vehicle.root.rotation.y
    );
    const nextPos = this.exitPosition.copy(vehicle.root.position).add(exitOffset);
    if (this.collisionSystem.intersectsCircle(nextPos.x, nextPos.z, GAME_CONFIG.player.radius)) {
      nextPos.copy(vehicle.root.position).sub(exitOffset);
    }
    player.teleport(nextPos);
    player.actor.root.rotation.y = vehicle.root.rotation.y;
    player.setOnFoot(true);
    this.currentVehicle = null;
    modeRef.current = 'ON_FOOT';
    return vehicle;
  }

  updatePlayerVehicle(dt, input, player, modeRef) {
    const vehicle = this.currentVehicle;
    if (!vehicle) return;

    const move = input.move;
    input.consumeToggle('jumpAction');
    updateArcadeKinematics(vehicle, {
      throttle: move.z,
      steer: move.x,
      handbrake: input.handbrakeHeld
    }, dt, GAME_CONFIG.vehicles);
    const forward = getVehicleForward(vehicle.root, this.forward);
    const next = this.nextPosition.copy(vehicle.root.position).addScaledVector(forward, vehicle.speed * dt);
    const blocked = this.collisionSystem.intersectsCircle(next.x, next.z, vehicle.radius)
      || this.#hitsDynamicObstacle(vehicle, next);

    if (!blocked) {
      vehicle.root.position.copy(next);
    } else {
      vehicle.speed *= -0.12;
    }

    player.actor.root.position.copy(vehicle.root.position);
    player.actor.root.position.y = 0;
    player.actor.root.rotation.y = vehicle.root.rotation.y;
    modeRef.current = 'DRIVING';
  }
}
