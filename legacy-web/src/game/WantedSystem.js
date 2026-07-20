const LEVEL_THRESHOLDS = [0, 18, 42, 76, 118, 170];

export class WantedSystem {
  constructor(savedState = null) {
    this.heat = Math.max(0, savedState?.heat ?? 0);
    this.level = Math.max(0, Math.min(5, savedState?.level ?? 0));
    this.lastWitnessedPosition = savedState?.lastWitnessedPosition ?? null;
    this.decayDelay = 0;
  }

  reportCrime(type, position, witnessed = true) {
    if (!witnessed) return;
    const heatByCrime = { gunfire: 7, assault: 18, vehicleTheft: 22, policeAttack: 45 };
    this.heat = Math.min(220, this.heat + (heatByCrime[type] ?? 8));
    this.decayDelay = 12;
    this.lastWitnessedPosition = position ? { x: position.x, y: position.y, z: position.z } : this.lastWitnessedPosition;
    this.#updateLevel();
  }

  update(dt, policeCanSeePlayer = false) {
    this.decayDelay = Math.max(0, this.decayDelay - dt);
    if (!policeCanSeePlayer && this.decayDelay <= 0) {
      this.heat = Math.max(0, this.heat - dt * (this.level > 2 ? 1.4 : 2.2));
      this.#updateLevel();
    }
    return this.getState();
  }

  #updateLevel() {
    let nextLevel = 0;
    for (let index = 1; index < LEVEL_THRESHOLDS.length; index += 1) {
      if (this.heat >= LEVEL_THRESHOLDS[index]) nextLevel = index;
    }
    this.level = nextLevel;
  }

  getState() {
    return {
      level: this.level,
      heat: this.heat,
      lastWitnessedPosition: this.lastWitnessedPosition
    };
  }
}
