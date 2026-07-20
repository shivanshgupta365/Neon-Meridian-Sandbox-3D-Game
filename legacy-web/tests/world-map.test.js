import test from 'node:test';
import assert from 'node:assert/strict';
import * as THREE from 'three';
import { MAP_DEFINITIONS, REGIONAL_LINKS } from '../src/game/MapDefinitions.js';
import { RouteGuidanceSystem } from '../src/game/RouteGuidanceSystem.js';

test('regional map exposes all three cities and their authored layers', () => {
  assert.deepEqual(Object.keys(MAP_DEFINITIONS).sort(), ['ironwood', 'veridia', 'vice_bay']);
  assert.equal(REGIONAL_LINKS.length, 2);
  for (const city of Object.values(MAP_DEFINITIONS)) {
    assert.equal(city.roadPolylines.length, 8);
    assert.equal(city.districts.length, 25);
    assert.ok(city.landmarks.length >= 4);
    assert.ok(city.travelLinks.length >= 1);
  }
});

test('remote waypoint routes through the next required city terminal', () => {
  const guidance = new RouteGuidanceSystem('veridia');
  const state = guidance.setDestination('ironwood', new THREE.Vector3(10, 0, 10), new THREE.Vector3(0, 0, 0));
  assert.deepEqual(state.cityPath, ['veridia', 'vice_bay', 'ironwood']);
  assert.equal(state.nextTravelLink.destination, 'vice_bay');
  assert.ok(state.localLanePath.length >= 3);
});

test('local waypoint builds road-aligned guidance without city travel', () => {
  const guidance = new RouteGuidanceSystem('vice_bay');
  const state = guidance.setDestination('vice_bay', new THREE.Vector3(70, 0, -40), new THREE.Vector3(-60, 0, 50));
  assert.deepEqual(state.cityPath, ['vice_bay']);
  assert.equal(state.nextTravelLink, null);
  assert.ok(state.localLanePath.length >= 4);
});
