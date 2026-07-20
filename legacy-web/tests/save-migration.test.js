import test from 'node:test';
import assert from 'node:assert/strict';
import { migrateSave, SAVE_VERSION } from '../src/game/SaveGame.js';

test('version 1 progression migrates without loss', () => {
  const migrated = migrateSave({
    version: 1,
    economy: { money: 425 },
    vehicles: { ownedVehicleIds: ['vehicle-race'] },
    collectibles: { collectedIds: ['cash_pickup_1'] },
    missionProgress: { currentMissionId: 'chapter1_ambush', completedMissionIds: ['chapter1_turf_war'] }
  });
  assert.equal(migrated.version, SAVE_VERSION);
  assert.equal(migrated.economy.money, 425);
  assert.deepEqual(migrated.vehicles.ownedVehicleIds, ['vehicle-race']);
  assert.deepEqual(migrated.collectibles.collectedIds, ['cash_pickup_1']);
  assert.deepEqual(migrated.missionProgress.completedMissionIds, ['chapter1_turf_war']);
  assert.equal(migrated.currentCityId, 'veridia');
  assert.equal(migrated.inventory.weapons.equipped, 'pistol');
});
