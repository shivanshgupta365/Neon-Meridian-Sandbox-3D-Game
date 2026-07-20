import * as THREE from 'three';
import { GAME_CONFIG } from './config.js';
import { CITY_MISSION_CHAPTERS, getMissionByIndex } from './MissionRegistry.js';

const SUPPORT_TYPES = Object.freeze(['medical', 'armor', 'weapon', 'backup']);

function randomInRadius(center, radius) {
  const angle = Math.random() * Math.PI * 2;
  const r = Math.random() * radius;
  return center.clone().add(new THREE.Vector3(Math.cos(angle) * r, 0, Math.sin(angle) * r));
}

function createRing() {
  const ring = new THREE.Group();
  const torus = new THREE.Mesh(
    new THREE.TorusGeometry(2.25, 0.22, 18, 40),
    new THREE.MeshStandardMaterial({ color: 0xffdf57, emissive: 0x6b4d00 })
  );
  torus.rotation.x = Math.PI / 2;
  const beam = new THREE.Mesh(
    new THREE.CylinderGeometry(0.35, 0.55, 7.5, 16, 1, true),
    new THREE.MeshBasicMaterial({ color: 0xffdf57, transparent: true, opacity: 0.16 })
  );
  beam.position.y = 3.6;
  ring.add(torus, beam);
  ring.position.y = 0.35;
  return ring;
}

function createCrate(type) {
  const color = type === 'medical'
    ? 0x3cff70
    : type === 'armor'
      ? 0x4f9eff
      : type === 'weapon'
        ? 0xff5353
        : 0x8cf5ff;
  const mesh = new THREE.Mesh(
    new THREE.BoxGeometry(1.1, 1.1, 1.1),
    new THREE.MeshStandardMaterial({
      color,
      emissive: color,
      emissiveIntensity: 0.28
    })
  );
  mesh.position.y = 0.65;
  return mesh;
}

function createEnemyMarker(color = 0xff5050) {
  const marker = new THREE.Mesh(
    new THREE.ConeGeometry(0.22, 0.45, 12),
    new THREE.MeshStandardMaterial({ color, emissive: color, emissiveIntensity: 0.65 })
  );
  marker.position.y = 2.3;
  marker.rotation.x = Math.PI;
  return marker;
}

export class MissionSystem {
  constructor(scene, { saveGame = null, entitlement = null, characterFactory = null, collisionSystem = null, cityId = 'veridia' } = {}) {
    this.scene = scene;
    this.saveGame = saveGame;
    this.entitlement = entitlement;
    this.characterFactory = characterFactory;
    this.collisionSystem = collisionSystem;
    this.cityId = cityId;
    this.missionList = CITY_MISSION_CHAPTERS[cityId] ?? CITY_MISSION_CHAPTERS.veridia;

    this.ring = createRing();
    this.scene.add(this.ring);
    this.ringVisible = true;
    this.ringPosition = new THREE.Vector3();

    this.chapterIndex = 0;
    this.stage = 'FREE_ROAM';
    this.objectiveText = 'Enter the yellow ring to initiate Johnny\'s Protocol.';
    this.playerHealth = GAME_CONFIG.combat.playerMaxHealth;
    this.playerArmor = 0;
    this.weaponBuffUntil = 0;
    this.attackCooldown = 0;
    this.nextSupportDropAt = 0;
    this.time = 0;
    this.currentWave = 0;
    this.waveTimer = 0;
    this.defendTimer = 0;
    this.chapterKills = 0;
    this.lastToast = '';

    this.enemies = [];
    this.allies = [];
    this.drops = [];
    this.crates = [];
    this.boss = null;

    this.parkCenter = new THREE.Vector3(0, 0, 0);
    this.ambushCenter = new THREE.Vector3(18, 0, -16);
    this.dinerCenter = new THREE.Vector3(-26, 0, 26);
    this.bossCenter = new THREE.Vector3(20, 0, 8);

    this.mapIcons = [];
    this.genericCheckpoints = [];
    this.genericCheckpointMeshes = [];
    this.genericCheckpointIndex = 0;
    this.genericSawWanted = false;
  }

  get currentMission() {
    return this.cityId === 'veridia'
      ? getMissionByIndex(this.chapterIndex)
      : this.missionList[this.chapterIndex] ?? null;
  }

  setRingPosition(position) {
    this.ringPosition.copy(position);
    this.parkCenter.copy(position);
    this.ring.position.copy(position);
  }

  setMissionAnchors(anchors = {}) {
    if (anchors.park) this.parkCenter.copy(anchors.park);
    if (anchors.ambush) this.ambushCenter.copy(anchors.ambush);
    if (anchors.diner) this.dinerCenter.copy(anchors.diner);
    if (anchors.boss) this.bossCenter.copy(anchors.boss);
  }

  #safeRandomPosition(center, minRadius = 5, maxRadius = 12) {
    for (let attempt = 0; attempt < 14; attempt += 1) {
      const angle = Math.random() * Math.PI * 2;
      const radius = minRadius + Math.random() * (maxRadius - minRadius);
      const candidate = center.clone().add(new THREE.Vector3(
        Math.cos(angle) * radius,
        0,
        Math.sin(angle) * radius
      ));
      if (!this.collisionSystem?.intersectsCircle(candidate.x, candidate.z, 0.55)) return candidate;
    }
    return center.clone();
  }

  setupCheckpoints(points) {
    this.genericCheckpoints = points.map((point) => point.clone());
    if (this.cityId === 'veridia') return;
    this.genericCheckpointMeshes = this.genericCheckpoints.map((point, index) => {
      const mesh = new THREE.Mesh(
        new THREE.TorusGeometry(2.4, 0.18, 14, 34),
        new THREE.MeshStandardMaterial({ color: 0x54dfff, emissive: 0x126b88, emissiveIntensity: 0.55 })
      );
      mesh.rotation.x = Math.PI / 2;
      mesh.position.copy(point).setY(0.45);
      mesh.visible = false;
      this.scene.add(mesh);
      return mesh;
    });
  }

  getCurrentObjectiveText() {
    return this.objectiveText;
  }

  getHudState() {
    return {
      health: this.playerHealth,
      armor: this.playerArmor,
      chapter: this.chapterIndex + 1,
      chapterTitle: this.currentMission?.title ?? 'Free Roam',
      buffActive: this.weaponBuffUntil > this.time,
      buffSeconds: Math.max(0, this.weaponBuffUntil - this.time)
    };
  }

  getMapIcons() {
    return this.mapIcons;
  }

  getCombatants() {
    return this.enemies.filter((enemy) => enemy.health > 0 && enemy.root.visible);
  }

  applyWeaponHit(enemy, damage, direction) {
    if (!enemy || !this.enemies.includes(enemy) || enemy.health <= 0) return false;
    enemy.health = Math.max(0, enemy.health - damage);
    enemy.root.position.addScaledVector(direction.clone().setY(0).normalize(), enemy.profile === 'boss' ? 0.25 : 0.55);
    if (enemy.health <= 0) {
      enemy.root.visible = false;
      this.chapterKills += 1;
    }
    return true;
  }

  damagePlayer(amount) {
    this.#applyDamage(amount);
  }

  getStoryFeed() {
    const mission = this.currentMission;
    if (!mission) return 'Veridia Heights stabilizing.';
    return mission.briefing;
  }

  #setObjective(text) {
    this.objectiveText = text;
    return { objective: text };
  }

  #spawnEnemy(position, profile = 'goon') {
    if (!this.characterFactory) return null;
    const enemy = this.characterFactory.createCharacter({ skinId: 'skin-criminal' });
    enemy.root.position.copy(position);
    enemy.root.scale.setScalar(profile === 'boss' ? 1.08 : profile === 'elite' ? 1.0 : 0.95);
    enemy.health = profile === 'boss' ? GAME_CONFIG.combat.bossHealth : (profile === 'elite' ? 130 : 100);
    enemy.maxHealth = enemy.health;
    enemy.profile = profile;
    enemy.attackTimer = 0;
    enemy.speed = profile === 'boss' ? 1.75 : (profile === 'elite' ? GAME_CONFIG.combat.enemySpeed * 1.2 : GAME_CONFIG.combat.enemySpeed);
    const marker = createEnemyMarker(profile === 'boss' ? 0xff2e2e : (profile === 'elite' ? 0x131313 : 0xff5050));
    enemy.root.add(marker);
    enemy.marker = marker;
    this.scene.add(enemy.root);
    this.enemies.push(enemy);
    return enemy;
  }

  #spawnEnemiesAround(center, count, profile) {
    for (let i = 0; i < count; i += 1) {
      const pos = this.#safeRandomPosition(center, 5.5, 13);
      this.#spawnEnemy(pos, profile);
    }
  }

  #clearEnemies() {
    for (const enemy of this.enemies) {
      this.scene.remove(enemy.root);
    }
    this.enemies.length = 0;
  }

  #clearDropsAndCrates() {
    this.drops.forEach((drop) => this.scene.remove(drop.mesh));
    this.drops.length = 0;
    this.crates.forEach((crate) => this.scene.remove(crate.mesh));
    this.crates.length = 0;
  }

  #clearAllies() {
    for (const ally of this.allies) {
      this.scene.remove(ally.root);
    }
    this.allies.length = 0;
  }

  #spawnSupportDrop(type, position) {
    const mesh = createCrate(type);
    mesh.position.copy(position);
    this.scene.add(mesh);
    this.drops.push({
      type,
      mesh,
      ttl: GAME_CONFIG.support.dropLifeSeconds
    });
  }

  #spawnCrate(position) {
    const mesh = createCrate('weapon');
    mesh.scale.setScalar(1.2);
    mesh.position.copy(position);
    this.scene.add(mesh);
    this.crates.push({ mesh, alive: true });
  }

  #spawnBackup() {
    if (!this.characterFactory) return;
    for (let i = 0; i < 2; i += 1) {
      const ally = this.characterFactory.createCharacter({ skinId: i % 2 === 0 ? 'skin-skater-male' : 'skin-skater-female' });
      ally.root.position.copy(randomInRadius(this.parkCenter, 4));
      ally.root.scale.setScalar(0.95);
      ally.health = 120;
      ally.ttl = GAME_CONFIG.support.backupDuration;
      this.scene.add(ally.root);
      this.allies.push(ally);
    }
  }

  #startMission(index) {
    const mission = this.cityId === 'veridia' ? getMissionByIndex(index) : this.missionList[index] ?? null;
    if (!mission) {
      this.stage = 'COMPLETE';
      this.objectiveText = 'Chapter 1 complete. Veridia Heights secured.';
      return { objective: this.objectiveText, toast: 'Chapter 1 Complete.' };
    }

    this.chapterIndex = index;
    this.stage = 'MISSION';
    this.chapterKills = 0;
    this.lastToast = '';
    this.#clearEnemies();
    this.#clearDropsAndCrates();
    this.#clearAllies();
    this.genericCheckpointIndex = 0;
    this.genericSawWanted = false;
    this.genericCheckpointMeshes.forEach((mesh, meshIndex) => { mesh.visible = meshIndex === 0; });

    if (this.cityId !== 'veridia') {
      if (['combat', 'defense', 'vehicle_combat', 'convoy'].includes(mission.type)) {
        const profile = mission.type === 'convoy' ? 'elite' : 'goon';
        this.#spawnEnemiesAround(this.parkCenter, mission.type === 'defense' ? 9 : 6, profile);
      }
      this.objectiveText = mission.objective;
      return { objective: this.objectiveText, toast: `${mission.title}: ${mission.objective}` };
    }

    if (mission.id === 'chapter1_turf_war') {
      this.#spawnEnemiesAround(this.parkCenter, mission.enemyCount, 'goon');
      this.objectiveText = mission.objective;
    }

    if (mission.id === 'chapter1_ambush') {
      this.#spawnEnemiesAround(this.ambushCenter, mission.enemyCount, 'elite');
      this.objectiveText = mission.objective;
    }

    if (mission.id === 'chapter1_night_shift') {
      this.objectiveText = 'Wait for nightfall, then destroy weapon crates before sunrise.';
    }

    if (mission.id === 'chapter1_defend_diner') {
      this.currentWave = 0;
      this.waveTimer = 0;
      this.defendTimer = mission.defendSeconds;
      this.nextSupportDropAt = this.time + 8;
      this.objectiveText = mission.objective;
    }

    if (mission.id === 'chapter1_big_cheese') {
      this.#spawnEnemy(this.bossCenter.clone(), 'boss');
      this.objectiveText = mission.objective;
    }

    return {
      objective: this.objectiveText,
      toast: mission.briefing
    };
  }

  #advanceMission() {
    this.saveGame?.addMoney(120 + (this.chapterIndex * 40));
    return this.#startMission(this.chapterIndex + 1);
  }

  #applyDamage(amount) {
    if (this.playerArmor > 0) {
      const absorbed = Math.min(this.playerArmor, amount);
      this.playerArmor -= absorbed;
      amount -= absorbed;
    }
    if (amount > 0) this.playerHealth = Math.max(0, this.playerHealth - amount);
  }

  #handleAttack(playerPosition, playerYaw) {
    if (this.attackCooldown > 0) return;
    this.attackCooldown = GAME_CONFIG.combat.punchCooldown;
    const forward = new THREE.Vector3(Math.sin(playerYaw), 0, Math.cos(playerYaw)).normalize();
    const damage = GAME_CONFIG.combat.punchDamage * (this.weaponBuffUntil > this.time ? 2 : 1);
    const range = GAME_CONFIG.combat.punchRange * (this.weaponBuffUntil > this.time ? 1.5 : 1);

    for (const enemy of this.enemies) {
      if (enemy.health <= 0) continue;
      const distance = enemy.root.position.distanceTo(playerPosition);
      if (distance > range) continue;
      enemy.health -= damage;
      enemy.root.position.addScaledVector(forward, enemy.profile === 'boss' ? 0.8 : 1.35);
      if (enemy.health <= 0) {
        enemy.root.visible = false;
        this.chapterKills += 1;
      }
    }
  }

  #updateEnemies(dt, playerPosition, currentMode) {
    for (const enemy of this.enemies) {
      if (enemy.health <= 0) continue;
      enemy.mixer.update(dt);
      const toPlayer = playerPosition.clone().sub(enemy.root.position);
      toPlayer.y = 0;
      const distance = toPlayer.length();
      const direction = distance > 0.01 ? toPlayer.normalize() : new THREE.Vector3();

      if (distance > 1.45) {
        const speedScale = currentMode === 'DRIVING' ? 0.6 : 1;
        const candidate = enemy.root.position.clone().addScaledVector(direction, enemy.speed * dt * speedScale);
        if (!this.collisionSystem || !this.collisionSystem.intersectsCircle(candidate.x, candidate.z, 0.45)) {
          enemy.root.position.copy(candidate);
        }
        enemy.root.rotation.y = THREE.MathUtils.lerp(enemy.root.rotation.y, Math.atan2(direction.x, direction.z), Math.min(1, dt * 7));
        enemy.play('run');
      } else {
        enemy.attackTimer -= dt;
        if (enemy.attackTimer <= 0) {
          enemy.attackTimer = GAME_CONFIG.combat.enemyHitInterval;
          this.#applyDamage(enemy.profile === 'boss' ? GAME_CONFIG.combat.enemyDamage * 1.8 : GAME_CONFIG.combat.enemyDamage);
        }
        enemy.play('idle');
      }

      if (enemy.marker) {
        enemy.marker.rotation.y += dt * 2.8;
        enemy.marker.position.y = 2.25 + Math.sin(this.time * 4.4) * 0.12;
      }
    }
  }

  #updateAllies(dt) {
    for (const ally of this.allies) {
      ally.mixer.update(dt);
      ally.ttl -= dt;
      if (ally.ttl <= 0 || ally.health <= 0) {
        ally.root.visible = false;
        continue;
      }
      const target = this.enemies.find((enemy) => enemy.health > 0);
      if (!target) continue;
      const delta = target.root.position.clone().sub(ally.root.position);
      delta.y = 0;
      const dist = delta.length();
      if (dist > 1.3) {
        ally.root.position.addScaledVector(delta.normalize(), 2.8 * dt);
        ally.play('run');
      } else {
        target.health -= 7 * dt;
        ally.play('idle');
      }
    }
    this.allies = this.allies.filter((ally) => ally.root.visible);
  }

  #updateDrops(dt, playerPosition) {
    for (const drop of this.drops) {
      drop.ttl -= dt;
      drop.mesh.rotation.y += dt;
      if (drop.ttl <= 0) {
        drop.mesh.visible = false;
        continue;
      }
      if (drop.mesh.position.distanceTo(playerPosition) < 1.6) {
        if (drop.type === 'medical') this.playerHealth = GAME_CONFIG.combat.playerMaxHealth;
        if (drop.type === 'armor') this.playerArmor = GAME_CONFIG.combat.playerMaxArmor;
        if (drop.type === 'weapon') this.weaponBuffUntil = this.time + GAME_CONFIG.support.buffDuration;
        if (drop.type === 'backup') this.#spawnBackup();
        drop.mesh.visible = false;
      }
    }
    this.drops = this.drops.filter((drop) => drop.mesh.visible);
  }

  #failMission(reason) {
    this.playerHealth = GAME_CONFIG.combat.playerMaxHealth;
    this.playerArmor = 0;
    this.weaponBuffUntil = 0;
    return {
      ...this.#startMission(this.chapterIndex),
      toast: `Mission failed: ${reason}. Retrying...`
    };
  }

  #updateChapterState(dt, context) {
    const mission = this.currentMission;
    if (!mission) return null;

    if (this.cityId !== 'veridia') {
      if (['combat', 'defense', 'vehicle_combat', 'convoy'].includes(mission.type)) {
        const living = this.enemies.filter((enemy) => enemy.health > 0).length;
        this.objectiveText = `${mission.objective} Targets: ${living}`;
        if (living === 0) return this.#advanceMission();
        return null;
      }

      if (mission.type === 'vehicle_theft') {
        this.objectiveText = context.currentMode === 'DRIVING'
          ? 'Vehicle secured. Reach the marked garage.'
          : mission.objective;
        if (context.currentMode !== 'DRIVING') return null;
      }

      if (mission.type === 'wanted_escape') {
        if ((context.wantedLevel ?? 0) >= 3) this.genericSawWanted = true;
        this.objectiveText = this.genericSawWanted
          ? `Lose the police pursuit. Wanted: ${context.wantedLevel ?? 0}`
          : 'Raise a three-star wanted level near the harbor.';
        if (this.genericSawWanted && (context.wantedLevel ?? 0) === 0) return this.#advanceMission();
        return null;
      }

      const needsVehicle = ['chase', 'delivery', 'race'].includes(mission.type);
      if (needsVehicle && context.currentMode !== 'DRIVING') {
        this.objectiveText = `Enter a vehicle. ${mission.objective}`;
        return null;
      }
      const checkpoint = this.genericCheckpoints[this.genericCheckpointIndex];
      if (!checkpoint) return this.#advanceMission();
      this.genericCheckpointMeshes.forEach((mesh, index) => { mesh.visible = index === this.genericCheckpointIndex; });
      const actorPosition = context.vehiclePosition ?? context.playerPosition;
      this.objectiveText = `${mission.objective} Checkpoint ${this.genericCheckpointIndex + 1}/${this.genericCheckpoints.length}`;
      if (actorPosition.distanceTo(checkpoint) < 3.5) {
        this.genericCheckpointMeshes[this.genericCheckpointIndex].visible = false;
        this.genericCheckpointIndex += 1;
        if (this.genericCheckpointIndex >= this.genericCheckpoints.length) return this.#advanceMission();
      }
      return null;
    }

    if (mission.id === 'chapter1_turf_war' || mission.id === 'chapter1_ambush') {
      const living = this.enemies.filter((enemy) => enemy.health > 0).length;
      this.objectiveText = `${mission.objective} Remaining: ${living}`;
      if (living === 0) return this.#advanceMission();
      return null;
    }

    if (mission.id === 'chapter1_night_shift') {
      if (!context.timeOfDay?.isNight && this.crates.length === 0) {
        this.objectiveText = 'Wait for nightfall, then destroy weapon crates before sunrise.';
        return null;
      }

      if (this.crates.length === 0 && context.timeOfDay?.isNight) {
        for (let i = 0; i < mission.crateCount; i += 1) {
          this.#spawnCrate(this.#safeRandomPosition(this.parkCenter, 4, 13));
        }
      }

      for (const crate of this.crates) {
        crate.mesh.rotation.y += dt * 0.9;
        if (crate.alive && crate.mesh.position.distanceTo(context.playerPosition) < 2.1 && context.attackPressed) {
          crate.alive = false;
          crate.mesh.visible = false;
        }
      }
      this.crates = this.crates.filter((crate) => crate.alive);
      this.objectiveText = `Destroy crates before sunrise. Remaining: ${this.crates.length}`;

      if (!context.timeOfDay?.isNight && this.crates.length > 0 && context.timeOfDay?.phase === 'Sunrise') {
        return this.#failMission('Sunrise reached');
      }
      if (this.crates.length === 0 && context.timeOfDay?.isNight) {
        return this.#advanceMission();
      }
      return null;
    }

    if (mission.id === 'chapter1_defend_diner') {
      this.waveTimer -= dt;
      this.defendTimer -= dt;
      if (this.waveTimer <= 0 && this.currentWave < mission.waveCount) {
        this.currentWave += 1;
        this.waveTimer = 16;
        this.#spawnEnemiesAround(this.dinerCenter, mission.waveSize, this.currentWave >= mission.waveCount ? 'elite' : 'goon');
      }

      if (this.time >= this.nextSupportDropAt) {
        const type = SUPPORT_TYPES[Math.floor(Math.random() * SUPPORT_TYPES.length)];
        this.#spawnSupportDrop(type, randomInRadius(context.playerPosition, 6));
        this.nextSupportDropAt = this.time + GAME_CONFIG.support.dropIntervalMin + Math.random() * (GAME_CONFIG.support.dropIntervalMax - GAME_CONFIG.support.dropIntervalMin);
      }

      this.objectiveText = `Defend the diner ${Math.ceil(this.defendTimer)}s | Wave ${this.currentWave}/${mission.waveCount}`;
      if (this.defendTimer <= 0) {
        this.#clearEnemies();
        return this.#advanceMission();
      }
      return null;
    }

    if (mission.id === 'chapter1_big_cheese') {
      const boss = this.enemies.find((enemy) => enemy.profile === 'boss' && enemy.health > 0);
      if (!boss) return this.#advanceMission();
      this.objectiveText = `Defeat The Big Cheese. Boss HP: ${Math.max(0, Math.ceil(boss.health))}`;
      return null;
    }

    return null;
  }

  #buildMapIcons() {
    this.mapIcons = [];
    if (this.ringVisible) {
      this.mapIcons.push({
        id: 'mission_ring',
        type: 'mission',
        worldPos: this.ring.position,
        priority: 10,
        visible: true
      });
    }

    this.enemies.forEach((enemy, index) => {
      if (enemy.health <= 0) return;
      this.mapIcons.push({
        id: `enemy_${index}`,
        type: enemy.profile === 'boss' ? 'boss' : 'enemy',
        worldPos: enemy.root.position,
        priority: enemy.profile === 'boss' ? 9 : 7,
        visible: true
      });
    });

    this.drops.forEach((drop, index) => {
      this.mapIcons.push({
        id: `support_${index}`,
        type: 'support',
        worldPos: drop.mesh.position,
        priority: 8,
        visible: true
      });
    });

    this.allies.forEach((ally, index) => {
      this.mapIcons.push({
        id: `ally_${index}`,
        type: 'ally',
        worldPos: ally.root.position,
        priority: 6,
        visible: true
      });
    });

    this.crates.forEach((crate, index) => {
      this.mapIcons.push({
        id: `crate_${index}`,
        type: 'mission',
        worldPos: crate.mesh.position,
        priority: 8,
        visible: true
      });
    });
    if (this.cityId !== 'veridia') {
      const checkpoint = this.genericCheckpoints[this.genericCheckpointIndex];
      if (checkpoint) this.mapIcons.push({ id: 'city_story_checkpoint', type: 'mission', worldPos: checkpoint, priority: 10, visible: true });
    }
  }

  update(dt, context) {
    this.time += dt;
    this.attackCooldown = Math.max(0, this.attackCooldown - dt);
    this.ring.rotation.y += dt;
    this.ring.position.y = 0.35 + Math.sin(this.time * 1.5) * 0.06;

    if (!this.entitlement?.canAccessStory()) {
      this.objectiveText = 'Free roam demo. Story missions require Story tier.';
      this.#buildMapIcons();
      return { objective: this.objectiveText };
    }

    if (this.stage === 'FREE_ROAM' && this.ringVisible && context.playerPosition.distanceTo(this.ring.position) < 3.1) {
      this.ringVisible = false;
      this.ring.visible = false;
      this.playerHealth = GAME_CONFIG.combat.playerMaxHealth;
      this.playerArmor = 0;
      return this.#startMission(0);
    }

    if (this.stage === 'MISSION') {
      this.#updateEnemies(dt, context.playerPosition, context.currentMode);
      this.#updateAllies(dt);
      this.#updateDrops(dt, context.playerPosition);

      if (context.attackPressed && context.currentMode !== 'DRIVING') {
        this.#handleAttack(context.playerPosition, context.playerYaw);
      }

      if (this.playerHealth <= 0) {
        return this.#failMission('Johnny down');
      }

      const chapterResult = this.#updateChapterState(dt, context);
      if (chapterResult) {
        this.lastToast = chapterResult.toast ?? '';
        this.#buildMapIcons();
        return chapterResult;
      }
    }

    this.#buildMapIcons();
    return { objective: this.objectiveText };
  }
}
