import { CHAPTER_MISSIONS } from './MissionRegistry.js';

const SAVE_KEY = 'mini-action-city-save-v2';
const LEGACY_SAVE_KEY = 'mini-action-city-save-v1';
export const SAVE_VERSION = 2;

function createMemoryStorage() {
  const data = new Map();
  return {
    getItem: (key) => data.get(key) ?? null,
    setItem: (key, value) => data.set(key, String(value)),
    removeItem: (key) => data.delete(key)
  };
}

function getSafeStorage() {
  try {
    const testKey = `${SAVE_KEY}-test`;
    window.localStorage.setItem(testKey, '1');
    window.localStorage.removeItem(testKey);
    return window.localStorage;
  } catch {
    return createMemoryStorage();
  }
}

export function createDefaultSave() {
  return {
    version: SAVE_VERSION,
    currentCityId: 'veridia',
    cityPositions: {},
    player: { x: 0, y: 0, z: 0, mode: 'ON_FOOT' },
    missionProgress: { currentMissionId: CHAPTER_MISSIONS[0].id, completedMissionIds: [] },
    vehicles: { ownedVehicleIds: [] },
    unlockedDistricts: ['plaza'],
    unlockedCities: ['veridia', 'vice_bay', 'ironwood'],
    economy: { money: 0 },
    collectibles: { collectedIds: [] },
    inventory: {
      weapons: {
        equipped: 'pistol',
        magazines: { pistol: 12, repeater: 30 },
        reserves: { pistol: 72, repeater: 150 }
      }
    },
    wanted: { level: 0, heat: 0, lastWitnessedPosition: null },
    activities: {},
    updatedAt: new Date().toISOString()
  };
}

function safeParse(raw) {
  try { return JSON.parse(raw); } catch { return null; }
}

export function migrateSave(stored) {
  const defaults = createDefaultSave();
  if (!stored) return defaults;
  return {
    ...defaults,
    ...stored,
    version: SAVE_VERSION,
    currentCityId: stored.currentCityId ?? 'veridia',
    player: { ...defaults.player, ...(stored.player ?? {}) },
    missionProgress: { ...defaults.missionProgress, ...(stored.missionProgress ?? {}) },
    vehicles: { ...defaults.vehicles, ...(stored.vehicles ?? {}) },
    economy: { ...defaults.economy, ...(stored.economy ?? {}) },
    collectibles: { ...defaults.collectibles, ...(stored.collectibles ?? {}) },
    inventory: {
      ...defaults.inventory,
      ...(stored.inventory ?? {}),
      weapons: { ...defaults.inventory.weapons, ...(stored.inventory?.weapons ?? {}) }
    },
    wanted: { ...defaults.wanted, ...(stored.wanted ?? {}) }
  };
}

export class SaveGame {
  constructor(storage = getSafeStorage()) {
    this.storage = storage;
    this.state = this.#load();
  }

  #load() {
    const current = safeParse(this.storage.getItem(SAVE_KEY));
    const legacy = safeParse(this.storage.getItem(LEGACY_SAVE_KEY));
    return migrateSave(current ?? legacy);
  }

  save() {
    this.state.version = SAVE_VERSION;
    this.state.updatedAt = new Date().toISOString();
    this.storage.setItem(SAVE_KEY, JSON.stringify(this.state));
  }

  completeMission(mission) {
    const completed = new Set(this.state.missionProgress.completedMissionIds);
    const alreadyCompleted = completed.has(mission.id);
    completed.add(mission.id);
    this.state.missionProgress.completedMissionIds = [...completed];
    if (!alreadyCompleted) {
      const rewards = mission.rewards ?? {};
      if (rewards.money) this.state.economy.money += rewards.money;
      if (rewards.unlockDistricts) this.state.unlockedDistricts = [...new Set([...this.state.unlockedDistricts, ...rewards.unlockDistricts])];
      if (rewards.ownedVehicles) this.state.vehicles.ownedVehicleIds = [...new Set([...this.state.vehicles.ownedVehicleIds, ...rewards.ownedVehicles])];
    }
    this.save();
  }

  setCurrentMission(id) { this.state.missionProgress.currentMissionId = id; this.save(); }
  addMoney(amount) { this.state.economy.money += amount; this.save(); }

  collect(id, reward = 5) {
    if (this.state.collectibles.collectedIds.includes(id)) return false;
    this.state.collectibles.collectedIds.push(id);
    this.state.economy.money += reward;
    this.save();
    return true;
  }

  setPlayerSnapshot(position, mode) {
    this.state.player = {
      x: Number(position.x.toFixed(3)), y: Number(position.y.toFixed(3)), z: Number(position.z.toFixed(3)), mode
    };
    this.state.cityPositions[this.state.currentCityId] = { ...this.state.player };
  }
}
