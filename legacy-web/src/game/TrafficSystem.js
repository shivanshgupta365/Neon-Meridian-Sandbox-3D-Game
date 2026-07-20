import { TrafficCar } from './TrafficCar.js';

const VEHICLE_RADIUS = {
  compact: 1.4,
  sport: 1.35,
  suv: 1.55,
  van: 1.7,
  truck: 1.9,
  kart: 1.05,
  utility: 1.65
};

export class TrafficSystem {
  constructor(scene, vehicleFactory, roadNetwork, trafficLights, collisionSystem) {
    this.scene = scene;
    this.vehicleFactory = vehicleFactory;
    this.roadNetwork = roadNetwork;
    this.trafficLights = trafficLights;
    this.collisionSystem = collisionSystem;
    this.cars = [];
    this.debugVisible = false;
    this.updateCursor = 0;
    this.routeDebugGroup = this.roadNetwork.buildDebugGeometry(scene);
  }

  spawnTrafficCar(assetId, routeId, startWaypointIndex = 0, options = {}) {
    const route = this.roadNetwork.getRoute(routeId);
    if (!route) throw new Error(`Unknown route: ${routeId}`);

    const safeStartIndex = Math.min(startWaypointIndex, route.waypoints.length - 2);
    const startWaypoint = route.waypoints[safeStartIndex];
    const nextWaypoint = route.waypoints[safeStartIndex + 1];
    const rotationY = Math.atan2(nextWaypoint.x - startWaypoint.x, nextWaypoint.z - startWaypoint.z);
    const { root } = this.vehicleFactory.create({
      assetId,
      position: { x: startWaypoint.x, y: 0, z: startWaypoint.z },
      rotationY,
      color: options.color,
      castShadow: false
    });

    const car = new TrafficCar({
      model: root,
      route,
      speed: options.speed ?? 5.2,
      maxSpeed: options.maxSpeed ?? 7,
      radius: VEHICLE_RADIUS[options.className] ?? 1.5,
      assetId,
      className: options.className ?? 'compact',
      color: options.color ?? null
    });
    car.currentWaypointIndex = safeStartIndex + 1;
    car.setDebugVisible(this.debugVisible);
    this.cars.push(car);
    return car;
  }

  findNearestEnterable(position, maxDistance) {
    let nearest = null;
    let nearestDistance = maxDistance;
    for (const car of this.cars) {
      const distance = car.model.position.distanceTo(position);
      if (distance < nearestDistance) {
        nearest = car;
        nearestDistance = distance;
      }
    }
    return nearest ? { car: nearest, distance: nearestDistance } : null;
  }

  takeoverCar(trafficCar) {
    const index = this.cars.indexOf(trafficCar);
    if (index >= 0) {
      this.cars.splice(index, 1);
    }
    trafficCar.disposeDebug();
    return trafficCar.toVehicleEntry();
  }

  reclaimVehicle(vehicleEntry) {
    if (!vehicleEntry?.root || !vehicleEntry.trafficRoute) return;
    const car = new TrafficCar({
      model: vehicleEntry.root,
      route: vehicleEntry.trafficRoute,
      speed: Math.max(2.4, Math.abs(vehicleEntry.speed ?? 0)),
      maxSpeed: 7,
      radius: vehicleEntry.radius ?? 1.5,
      assetId: vehicleEntry.assetId,
      className: vehicleEntry.className,
      color: vehicleEntry.color ?? null
    });
    car.currentWaypointIndex = vehicleEntry.trafficWaypointIndex ?? 1;
    car.setDebugVisible(this.debugVisible);
    this.cars.push(car);
  }

  setDebugVisible(visible) {
    this.debugVisible = visible;
    this.routeDebugGroup.visible = visible;
    this.cars.forEach((car) => car.setDebugVisible(visible));
  }

  update(delta, context) {
    const trafficContext = {
      cars: this.cars,
      pedestrians: context.pedestrians,
      trafficLights: this.trafficLights,
      collisionSystem: this.collisionSystem
    };
    const stride = Math.max(1, context.updateStride ?? 1);
    if (stride <= 1) {
      this.cars.forEach((car) => {
        car.update(delta, trafficContext);
        if (car.arrived && car.respawnTimer > 0.8) car.setRoute(this.roadNetwork.getRandomRoute(car.route.id));
      });
      return;
    }

    for (let index = 0; index < this.cars.length; index += 1) {
      if ((index % stride) !== this.updateCursor) continue;
      this.cars[index].update(delta * stride, trafficContext);
      const car = this.cars[index];
      if (car.arrived && car.respawnTimer > 0.8) car.setRoute(this.roadNetwork.getRandomRoute(car.route.id));
    }
    this.updateCursor = (this.updateCursor + 1) % stride;
  }

  getDebugSummary() {
    const summary = {
      total: this.cars.length,
      stoppedLight: 0,
      stoppedPedestrian: 0,
      stoppedVehicle: 0,
      blocked: 0,
      averageSpeed: 0
    };

    if (!this.cars.length) return summary;

    for (const car of this.cars) {
      summary.averageSpeed += car.speed;
      if (car.state === 'stopped_light') summary.stoppedLight += 1;
      if (car.state === 'stopped_pedestrian') summary.stoppedPedestrian += 1;
      if (car.state === 'stopped_vehicle') summary.stoppedVehicle += 1;
      if (car.state === 'blocked') summary.blocked += 1;
    }

    summary.averageSpeed /= this.cars.length;
    return summary;
  }

  getCars() {
    return this.cars;
  }
}
