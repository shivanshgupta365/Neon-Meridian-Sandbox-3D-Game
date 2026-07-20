import * as THREE from 'three';

const FOOT_SPAWNS = [
  [-54, -18], [54, 18], [-18, 54], [18, -54], [-54, 54], [54, -54]
];

const ROADBLOCK_SPAWNS = [
  { position: [-18, 0, -54], rotationY: Math.PI * 0.5 },
  { position: [54, 0, 18], rotationY: 0 },
  { position: [18, 0, 54], rotationY: Math.PI * 0.5 }
];

export class PoliceSystem {
  constructor({ scene, characterFactory, collisionSystem, vehicleController }) {
    this.scene = scene;
    this.characterFactory = characterFactory;
    this.collisionSystem = collisionSystem;
    this.vehicleController = vehicleController;
    this.units = [];
    this.roadblocks = [];
    this.attackCooldown = 0;
    this.visibleTarget = false;
    this.tmpDirection = new THREE.Vector3();
  }

  #spawnUnit(index, playerPosition) {
    const actor = this.characterFactory.createCharacter({ skinId: 'skin-cyborg-female' });
    const spawn = FOOT_SPAWNS[index % FOOT_SPAWNS.length];
    actor.root.position.set(spawn[0], 0, spawn[1]);
    if (actor.root.position.distanceToSquared(playerPosition) < 24 * 24) actor.root.position.multiplyScalar(-1);
    actor.root.scale.setScalar(0.98);
    actor.health = 140;
    actor.profile = 'police';
    this.scene.add(actor.root);
    this.units.push(actor);
  }

  #syncRoadblocks(level) {
    const desired = level >= 4 ? 3 : level >= 3 ? 1 : 0;
    while (this.roadblocks.length < desired) {
      const spawn = ROADBLOCK_SPAWNS[this.roadblocks.length];
      const vehicle = this.vehicleController.createVehicle({
        assetId: 'vehicle-police',
        className: 'compact',
        position: new THREE.Vector3(...spawn.position),
        rotationY: spawn.rotationY,
        handling: { accel: 1.04, steer: 1.04 },
        enterable: true
      });
      vehicle.source = 'policeRoadblock';
      this.roadblocks.push(vehicle);
    }
    while (this.roadblocks.length > desired) {
      const vehicle = this.roadblocks.pop();
      if (vehicle.occupied) continue;
      this.scene.remove(vehicle.root);
      const index = this.vehicleController.vehicles.indexOf(vehicle);
      if (index >= 0) this.vehicleController.vehicles.splice(index, 1);
    }
  }

  update(dt, { wantedLevel, playerPosition, damagePlayer }) {
    const desiredUnits = wantedLevel === 0 ? 0 : Math.min(6, wantedLevel + 1);
    while (this.units.length < desiredUnits) this.#spawnUnit(this.units.length, playerPosition);
    while (this.units.length > desiredUnits) {
      const unit = this.units.pop();
      this.scene.remove(unit.root);
    }
    this.#syncRoadblocks(wantedLevel);

    this.visibleTarget = false;
    this.attackCooldown = Math.max(0, this.attackCooldown - dt);
    for (const unit of this.units) {
      unit.mixer.update(dt);
      this.tmpDirection.subVectors(playerPosition, unit.root.position).setY(0);
      const distance = this.tmpDirection.length();
      const direction = distance > 0.01 ? this.tmpDirection.normalize() : this.tmpDirection.set(0, 0, 1);
      const blocker = this.collisionSystem.raycast2D(unit.root.position, direction, distance);
      const canSee = distance < 42 && (!blocker || blocker.distance >= distance - 0.8);
      this.visibleTarget ||= canSee;

      if (distance > 1.6) {
        const next = unit.root.position.clone().addScaledVector(direction, (canSee ? 3.4 : 1.8) * dt);
        if (!this.collisionSystem.intersectsCircle(next.x, next.z, 0.42)) unit.root.position.copy(next);
        unit.root.rotation.y = Math.atan2(direction.x, direction.z);
        unit.play('run');
      } else {
        unit.play('idle');
        if (this.attackCooldown <= 0) {
          damagePlayer(4 + wantedLevel);
          this.attackCooldown = 0.8;
        }
      }
    }
    return { canSeePlayer: this.visibleTarget, units: this.units.length, roadblocks: this.roadblocks.length };
  }

  getMapIcons() {
    return this.units.map((unit, index) => ({
      id: `police_${index}`,
      type: 'ally',
      worldPos: unit.root.position,
      priority: 8,
      visible: true
    }));
  }
}
