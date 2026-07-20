import { getCityDefinition } from './CityDefinitions.js';

export class CityManager {
  constructor({ saveGame, ui }) {
    this.saveGame = saveGame;
    this.ui = ui;
    this.currentCityId = saveGame.state.currentCityId ?? 'veridia';
    this.currentCity = getCityDefinition(this.currentCityId);
    this.cityResourceOwner = null;
  }

  loadCity(id = this.currentCityId) {
    this.currentCityId = getCityDefinition(id).id;
    this.currentCity = getCityDefinition(id);
    return this.currentCity;
  }

  unloadCurrentCity() {
    this.cityResourceOwner?.dispose?.();
    this.cityResourceOwner = null;
  }

  setResourceOwner(owner) {
    this.cityResourceOwner = owner;
  }

  travelTo(id, playerPosition) {
    const destination = getCityDefinition(id);
    if (destination.id === this.currentCityId) return false;
    const positions = this.saveGame.state.cityPositions ?? {};
    positions[this.currentCityId] = {
      x: playerPosition.x,
      y: playerPosition.y,
      z: playerPosition.z
    };
    this.saveGame.state.cityPositions = positions;
    this.saveGame.state.currentCityId = destination.id;
    this.saveGame.save();
    this.ui.setLoading(true, `Traveling to ${destination.name}...`);
    window.setTimeout(() => window.location.reload(), 320);
    return true;
  }
}
