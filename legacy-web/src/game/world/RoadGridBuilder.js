import * as THREE from 'three';

function cellToWorldAxis(index, cellSize, gridSize) {
  const offset = ((gridSize - 1) * cellSize) * 0.5;
  return (index * cellSize) - offset;
}

function createRoadCenterValues(gridSize, cellSize) {
  const values = [];
  for (let index = 1; index < gridSize; index += 2) values.push(cellToWorldAxis(index, cellSize, gridSize));
  return values;
}

function point(x, z, type = 'straight') {
  const value = new THREE.Vector3(x, 0, z);
  value.userData = { type };
  return value;
}

function horizontalTrip(z, direction, lane, extent) {
  const laneZ = z + (direction > 0 ? lane : -lane);
  const start = direction > 0 ? -extent : extent;
  const end = -start;
  return [point(start, laneZ), point(start * 0.5, laneZ), point(0, laneZ), point(end * 0.5, laneZ), point(end, laneZ)];
}

function verticalTrip(x, direction, lane, extent) {
  const laneX = x + (direction > 0 ? -lane : lane);
  const start = direction > 0 ? -extent : extent;
  const end = -start;
  return [point(laneX, start), point(laneX, start * 0.5), point(laneX, 0), point(laneX, end * 0.5), point(laneX, end)];
}

function eastToNorth(z, x, lane, extent) {
  const incomingZ = z + lane;
  const outgoingX = x - lane;
  return [
    point(-extent, incomingZ),
    point(x - 10, incomingZ),
    point(x - 4.5, incomingZ, 'turn'),
    point(outgoingX, z + 4.5, 'turn'),
    point(outgoingX, z + 11),
    point(outgoingX, extent)
  ];
}

function westToSouth(z, x, lane, extent) {
  const incomingZ = z - lane;
  const outgoingX = x + lane;
  return [
    point(extent, incomingZ),
    point(x + 10, incomingZ),
    point(x + 4.5, incomingZ, 'turn'),
    point(outgoingX, z - 4.5, 'turn'),
    point(outgoingX, z - 11),
    point(outgoingX, -extent)
  ];
}

function northToWest(x, z, lane, extent) {
  const incomingX = x - lane;
  const outgoingZ = z - lane;
  return [
    point(incomingX, -extent),
    point(incomingX, z - 10),
    point(incomingX, z - 4.5, 'turn'),
    point(x - 4.5, outgoingZ, 'turn'),
    point(x - 11, outgoingZ),
    point(-extent, outgoingZ)
  ];
}

function southToEast(x, z, lane, extent) {
  const incomingX = x + lane;
  const outgoingZ = z + lane;
  return [
    point(incomingX, extent),
    point(incomingX, z + 10),
    point(incomingX, z + 4.5, 'turn'),
    point(x + 4.5, outgoingZ, 'turn'),
    point(x + 11, outgoingZ),
    point(extent, outgoingZ)
  ];
}

export class RoadGridBuilder {
  constructor({ gridSize, cellSize, laneOffset }) {
    this.gridSize = gridSize;
    this.cellSize = cellSize;
    this.laneOffset = laneOffset;
    this.roadCenters = createRoadCenterValues(gridSize, cellSize);
  }

  buildTrafficRoutes() {
    const roads = this.roadCenters;
    if (roads.length < 4) return [];
    const lane = this.laneOffset;
    const extent = ((this.gridSize * this.cellSize) * 0.5) - 1.5;
    const routes = [];

    for (const road of roads) {
      routes.push(horizontalTrip(road, 1, lane, extent));
      routes.push(horizontalTrip(road, -1, lane, extent));
      routes.push(verticalTrip(road, 1, lane, extent));
      routes.push(verticalTrip(road, -1, lane, extent));
    }

    routes.push(eastToNorth(roads[0], roads[1], lane, extent));
    routes.push(eastToNorth(roads[2], roads[3], lane, extent));
    routes.push(westToSouth(roads[3], roads[2], lane, extent));
    routes.push(westToSouth(roads[1], roads[0], lane, extent));
    routes.push(northToWest(roads[0], roads[2], lane, extent));
    routes.push(northToWest(roads[2], roads[1], lane, extent));
    routes.push(southToEast(roads[3], roads[1], lane, extent));
    routes.push(southToEast(roads[1], roads[3], lane, extent));
    return routes;
  }
}
