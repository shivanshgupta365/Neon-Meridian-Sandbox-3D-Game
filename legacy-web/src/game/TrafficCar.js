import * as THREE from 'three';
import { getVehicleForward } from './VehicleKinematics.js';

function approach(current, target, amount) {
  if (current < target) return Math.min(current + amount, target);
  if (current > target) return Math.max(current - amount, target);
  return target;
}

function normalizeAngle(angle) {
  return Math.atan2(Math.sin(angle), Math.cos(angle));
}

function copyWaypoint(target, waypoint) {
  return target.set(waypoint.x, waypoint.y ?? 0, waypoint.z);
}

function createLabelSprite() {
  const canvas = document.createElement('canvas');
  canvas.width = 256;
  canvas.height = 64;
  const context = canvas.getContext('2d');
  const texture = new THREE.CanvasTexture(canvas);
  const material = new THREE.SpriteMaterial({ map: texture, transparent: true, depthWrite: false });
  const sprite = new THREE.Sprite(material);
  sprite.scale.set(4.2, 1.1, 1);
  sprite.position.set(0, 2.9, 0);
  sprite.userData = { canvas, context, texture, lastText: '' };
  return sprite;
}

function updateLabel(sprite, text) {
  if (!sprite || sprite.userData.lastText === text) return;
  const { canvas, context, texture } = sprite.userData;
  context.clearRect(0, 0, canvas.width, canvas.height);
  context.fillStyle = 'rgba(14, 20, 28, 0.84)';
  context.fillRect(0, 0, canvas.width, canvas.height);
  context.fillStyle = '#f5fbff';
  context.font = '22px sans-serif';
  context.textAlign = 'center';
  context.textBaseline = 'middle';
  context.fillText(text, canvas.width * 0.5, canvas.height * 0.5);
  texture.needsUpdate = true;
  sprite.userData.lastText = text;
}

export class TrafficCar {
  constructor({ model, route, speed = 5.2, maxSpeed = 7, radius = 1.5, assetId = '', className = 'compact', color = null }) {
    this.model = model;
    this.route = route;
    this.assetId = assetId;
    this.className = className;
    this.color = color;
    this.currentWaypointIndex = 1;
    this.speed = 0;
    this.cruiseSpeed = speed;
    this.maxSpeed = maxSpeed;
    this.acceleration = 3.5;
    this.braking = 10;
    this.turnSpeed = 2.7;
    this.intersectionSpeed = 2.7;
    this.radius = radius;
    this.state = 'driving';
    this.stopReason = '';
    this.stuckTimer = 0;
    this.lastPosition = this.model.position.clone();
    this.debugVisible = false;
    this.debugLabel = null;
    this.debugLine = null;
    this.forward = new THREE.Vector3();
    this.toTarget = new THREE.Vector3();
    this.targetPoint = new THREE.Vector3();
    this.prevPoint = new THREE.Vector3();
    this.nextPoint = new THREE.Vector3();
    this.directionA = new THREE.Vector3();
    this.directionB = new THREE.Vector3();
    this.steerPoint = new THREE.Vector3();
    this.nextPosition = new THREE.Vector3();
    this.toObstacle = new THREE.Vector3();
    this.arrived = false;
    this.respawnTimer = 0;
  }

  setRoute(route) {
    this.route = route;
    this.currentWaypointIndex = 1;
    this.arrived = false;
    this.respawnTimer = 0;
    const start = route.waypoints[0];
    const next = route.waypoints[1];
    this.model.position.set(start.x, start.y ?? 0, start.z);
    this.model.rotation.y = Math.atan2(next.x - start.x, next.z - start.z);
    this.lastPosition.copy(this.model.position);
    this.speed = Math.min(this.speed, this.cruiseSpeed * 0.45);
  }

  toVehicleEntry() {
    return {
      root: this.model,
      assetId: this.assetId,
      className: this.className,
      radius: this.radius,
      speed: this.speed,
      color: this.color,
      source: 'traffic',
      trafficRoute: this.route,
      trafficWaypointIndex: this.currentWaypointIndex
    };
  }

  getForwardVector(target = this.forward) {
    return getVehicleForward(this.model, target);
  }

  setDebugVisible(visible) {
    this.debugVisible = visible;
    if (visible && !this.debugLabel) {
      this.debugLabel = createLabelSprite();
      this.debugLine = new THREE.ArrowHelper(
        new THREE.Vector3(0, 0, 1),
        new THREE.Vector3(0, 0.25, 0),
        7,
        0xffcc55
      );
      this.model.add(this.debugLabel, this.debugLine);
    }
    if (this.debugLabel) this.debugLabel.visible = visible;
    if (this.debugLine) this.debugLine.visible = visible;
  }

  disposeDebug() {
    if (this.debugLabel) {
      this.model.remove(this.debugLabel);
      this.debugLabel.material.map.dispose();
      this.debugLabel.material.dispose();
      this.debugLabel = null;
    }
    if (this.debugLine) {
      this.model.remove(this.debugLine);
      this.debugLine.dispose?.();
      this.debugLine = null;
    }
  }

  #getTurnAngle() {
    this.directionA.subVectors(this.targetPoint, this.prevPoint).setY(0).normalize();
    this.directionB.subVectors(this.nextPoint, this.targetPoint).setY(0).normalize();
    return this.directionA.angleTo(this.directionB);
  }

  #detectVehicleAhead(context, desiredSpeed) {
    let limitedSpeed = desiredSpeed;
    const forward = this.getForwardVector();
    for (const other of context.cars) {
      if (other === this) continue;
      this.toObstacle.subVectors(other.model.position, this.model.position);
      const distance = this.toObstacle.length();
      if (distance < 0.01 || distance > 18) continue;
      const forwardDistance = this.toObstacle.dot(forward);
      if (forwardDistance <= 0) continue;
      const lateralSq = Math.max(0, this.toObstacle.lengthSq() - (forwardDistance * forwardDistance));
      const laneWidth = this.radius + other.radius + 0.8;
      if (lateralSq > laneWidth * laneWidth) continue;

      const safeDistance = Math.max(5.2, this.speed * 1.25) + other.radius;
      if (distance < safeDistance) return { stop: true, speed: 0, reason: 'vehicle' };
      if (distance < safeDistance * 1.8) limitedSpeed = Math.min(limitedSpeed, other.speed);
    }
    return { stop: false, speed: limitedSpeed, reason: '' };
  }

  #detectPedestrianAhead(pedestrians) {
    const forward = this.getForwardVector();
    for (const pedestrianPosition of pedestrians) {
      this.toObstacle.subVectors(pedestrianPosition, this.model.position);
      const distance = this.toObstacle.length();
      if (distance < 0.01 || distance > 8) continue;
      const forwardDistance = this.toObstacle.dot(forward);
      if (forwardDistance <= 0) continue;
      const lateralSq = Math.max(0, this.toObstacle.lengthSq() - (forwardDistance * forwardDistance));
      if (lateralSq < 2.2 * 2.2) return true;
    }
    return false;
  }

  #mustStopForLight(waypoint, distance, trafficLights) {
    if (!waypoint.trafficLightId) return false;
    const state = trafficLights.getLightState(waypoint.trafficLightId);
    if (state === 'red') return distance < 11 && distance > 3.5;
    if (state === 'yellow') return distance > 5.5 && distance < 12;
    return false;
  }

  update(delta, context) {
    const waypoints = this.route.waypoints;
    if (waypoints.length < 3) return;
    if (this.arrived) {
      this.speed = approach(this.speed, 0, this.braking * delta);
      this.respawnTimer += delta;
      return;
    }

    let targetWaypoint = waypoints[this.currentWaypointIndex % waypoints.length];
    copyWaypoint(this.targetPoint, targetWaypoint);
    this.toTarget.subVectors(this.targetPoint, this.model.position).setY(0);
    let distanceToTarget = this.toTarget.length();

    if (distanceToTarget < 1.7) {
      this.currentWaypointIndex += 1;
      if (this.currentWaypointIndex >= waypoints.length) {
        this.arrived = true;
        this.state = 'arrived';
        return;
      }
      targetWaypoint = waypoints[this.currentWaypointIndex];
      copyWaypoint(this.targetPoint, targetWaypoint);
      this.toTarget.subVectors(this.targetPoint, this.model.position).setY(0);
      distanceToTarget = this.toTarget.length();
    }

    const prevWaypoint = waypoints[Math.max(0, this.currentWaypointIndex - 1)];
    const nextWaypoint = waypoints[Math.min(waypoints.length - 1, this.currentWaypointIndex + 1)];
    copyWaypoint(this.prevPoint, prevWaypoint);
    copyWaypoint(this.nextPoint, nextWaypoint);

    const turnAngle = this.#getTurnAngle();
    const turnAhead = turnAngle > THREE.MathUtils.degToRad(28);
    this.steerPoint.copy(this.targetPoint);
    if (turnAhead && distanceToTarget < 9) this.steerPoint.lerp(this.nextPoint, 0.28);

    this.toTarget.subVectors(this.steerPoint, this.model.position).setY(0).normalize();
    const targetAngle = Math.atan2(this.toTarget.x, this.toTarget.z);
    const angleDifference = normalizeAngle(targetAngle - this.model.rotation.y);
    const turnRate = this.turnSpeed * Math.max(0.38, Math.min(1, 4.5 / Math.max(1.5, this.speed)));
    this.model.rotation.y += THREE.MathUtils.clamp(angleDifference, -turnRate * delta, turnRate * delta);

    let desiredSpeed = this.cruiseSpeed;
    this.state = 'driving';
    this.stopReason = '';
    if (turnAhead && distanceToTarget < 13) {
      desiredSpeed = Math.min(desiredSpeed, this.intersectionSpeed);
      this.state = 'turning';
    }

    let shouldStop = false;
    if (this.#mustStopForLight(targetWaypoint, distanceToTarget, context.trafficLights)) {
      shouldStop = true;
      this.state = 'stopped_light';
      this.stopReason = 'light';
    }

    const vehicleResult = this.#detectVehicleAhead(context, desiredSpeed);
    desiredSpeed = Math.min(desiredSpeed, vehicleResult.speed);
    if (vehicleResult.stop) {
      shouldStop = true;
      this.state = 'stopped_vehicle';
      this.stopReason = vehicleResult.reason;
    }

    if (!shouldStop && this.#detectPedestrianAhead(context.pedestrians)) {
      shouldStop = true;
      this.state = 'stopped_pedestrian';
      this.stopReason = 'pedestrian';
    }

    const targetSpeed = shouldStop ? 0 : Math.min(desiredSpeed, this.maxSpeed);
    const rate = targetSpeed < this.speed ? this.braking : this.acceleration;
    this.speed = approach(this.speed, targetSpeed, rate * delta);

    const forward = this.getForwardVector();
    this.nextPosition.copy(this.model.position).addScaledVector(forward, this.speed * delta);
    this.nextPosition.y = 0;
    const worldBlocked = context.collisionSystem.intersectsCircle(
      this.nextPosition.x,
      this.nextPosition.z,
      this.radius * 0.48
    );

    if (!worldBlocked) {
      this.model.position.copy(this.nextPosition);
    } else {
      this.speed = approach(this.speed, 0, this.braking * delta);
      this.state = 'blocked';
      this.stopReason = 'world';
    }
    this.model.position.y = 0;

    const movedDistance = this.model.position.distanceTo(this.lastPosition);
    const legitimatelyStopped = this.state.startsWith('stopped_');
    if (movedDistance < 0.015 && this.speed < 0.2 && !legitimatelyStopped) {
      this.stuckTimer += delta;
      if (this.stuckTimer > 6) {
        const recoveryIndex = Math.min(this.currentWaypointIndex + 1, waypoints.length - 1);
        copyWaypoint(this.model.position, waypoints[recoveryIndex]);
        this.currentWaypointIndex = Math.min(recoveryIndex + 1, waypoints.length - 1);
        this.speed = this.cruiseSpeed * 0.3;
        this.stuckTimer = 0;
      }
    } else {
      this.stuckTimer = 0;
    }
    this.lastPosition.copy(this.model.position);

    if (this.debugVisible) {
      this.debugLine.setDirection(forward);
      this.debugLine.setLength(Math.max(3.5, 3.5 + this.speed * 0.7));
      updateLabel(this.debugLabel, `${this.state}${this.stopReason ? `:${this.stopReason}` : ''}`);
    }
  }
}
