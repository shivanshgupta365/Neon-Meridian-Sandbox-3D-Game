import test from 'node:test';
import assert from 'node:assert/strict';
import { RoadGridBuilder } from '../src/game/world/RoadGridBuilder.js';

const builder = new RoadGridBuilder({ gridSize: 9, cellSize: 18, laneOffset: 3.1 });
const routes = builder.buildTrafficRoutes();

test('traffic uses varied finite origin-destination routes instead of loops', () => {
  assert.ok(routes.length >= 20);
  for (const route of routes) {
    assert.ok(route.length >= 5);
    assert.notDeepEqual(route[0].toArray(), route[route.length - 1].toArray());
  }
});

test('traffic route endpoints remain on city exits', () => {
  for (const route of routes) {
    const start = route[0];
    const end = route[route.length - 1];
    assert.ok(Math.max(Math.abs(start.x), Math.abs(start.z)) > 70);
    assert.ok(Math.max(Math.abs(end.x), Math.abs(end.z)) > 70);
  }
});

test('route catalog includes both straight trips and turning trips', () => {
  const turning = routes.filter((route) => route.some((point) => point.userData?.type === 'turn'));
  const straight = routes.filter((route) => !route.some((point) => point.userData?.type === 'turn'));
  assert.ok(turning.length >= 8);
  assert.ok(straight.length >= 16);
});
