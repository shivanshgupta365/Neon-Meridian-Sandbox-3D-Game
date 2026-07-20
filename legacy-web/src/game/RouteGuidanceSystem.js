import * as THREE from 'three';
import { MAP_DEFINITIONS, ROAD_CENTERS } from './MapDefinitions.js';

function nearestRoad(value) {
  return ROAD_CENTERS.reduce((nearest, road) => (
    Math.abs(road - value) < Math.abs(nearest - value) ? road : nearest
  ), ROAD_CENTERS[0]);
}

export class RouteGuidanceSystem {
  constructor(currentCityId) {
    this.currentCityId = currentCityId;
    this.state = {
      destination: null,
      cityPath: [],
      localLanePath: [],
      nextTravelLink: null,
      distance: 0
    };
  }

  #findCityPath(destinationId) {
    if (destinationId === this.currentCityId) return [this.currentCityId];
    const graph = { veridia: ['vice_bay'], vice_bay: ['veridia', 'ironwood'], ironwood: ['vice_bay'] };
    const queue = [[this.currentCityId]];
    const visited = new Set([this.currentCityId]);
    while (queue.length) {
      const path = queue.shift();
      const current = path[path.length - 1];
      for (const next of graph[current] ?? []) {
        if (visited.has(next)) continue;
        const nextPath = [...path, next];
        if (next === destinationId) return nextPath;
        visited.add(next);
        queue.push(nextPath);
      }
    }
    return [];
  }

  #buildLocalPath(start, destination) {
    const startRoad = new THREE.Vector3(nearestRoad(start.x), 0, nearestRoad(start.z));
    const endRoad = new THREE.Vector3(nearestRoad(destination.x), 0, nearestRoad(destination.z));
    const horizontalFirst = Math.abs(destination.x - start.x) >= Math.abs(destination.z - start.z);
    const corner = horizontalFirst
      ? new THREE.Vector3(endRoad.x, 0, startRoad.z)
      : new THREE.Vector3(startRoad.x, 0, endRoad.z);
    return [start.clone(), startRoad, corner, endRoad, destination.clone()]
      .filter((point, index, points) => index === 0 || point.distanceToSquared(points[index - 1]) > 0.01);
  }

  setDestination(destinationCityId, localPosition, playerPosition) {
    const cityPath = this.#findCityPath(destinationCityId);
    let target = localPosition.clone();
    let nextTravelLink = null;
    if (destinationCityId !== this.currentCityId) {
      const nextCityId = cityPath[1];
      nextTravelLink = MAP_DEFINITIONS[this.currentCityId].travelLinks.find((link) => link.destination === nextCityId) ?? null;
      if (!nextTravelLink) return this.clear();
      target = new THREE.Vector3(nextTravelLink.position.x, 0, nextTravelLink.position.z);
    }
    this.state = {
      destination: { cityId: destinationCityId, position: localPosition.clone() },
      cityPath,
      localLanePath: this.#buildLocalPath(playerPosition, target),
      nextTravelLink,
      distance: playerPosition.distanceTo(target)
    };
    return this.state;
  }

  update(playerPosition) {
    const path = this.state.localLanePath;
    if (!path.length) return this.state;
    while (path.length > 1 && playerPosition.distanceTo(path[1]) < 5) path.shift();
    this.state.distance = playerPosition.distanceTo(path[path.length - 1]);
    if (this.state.distance < 3) this.clear();
    return this.state;
  }

  clear() {
    this.state = { destination: null, cityPath: [], localLanePath: [], nextTravelLink: null, distance: 0 };
    return this.state;
  }
}
