import { THREE } from '../lib/three.js';
import { GameConfig } from '../config.js';
import { intersectsSolid } from './world.js';

function randomDir() {
  const v = new THREE.Vector3(Math.random() - 0.5, 0, Math.random() - 0.5);
  if (v.lengthSq() < 1e-6) return new THREE.Vector3(0, 0, 1);
  return v.normalize();
}

function applySkin(root, texture) {
  root.traverse((obj) => {
    if (!obj.isMesh) return;
    if (Array.isArray(obj.material)) {
      obj.material = obj.material.map((m) => {
        const mat = m.clone();
        mat.map = texture;
        mat.needsUpdate = true;
        return mat;
      });
    } else if (obj.material) {
      obj.material = obj.material.clone();
      obj.material.map = texture;
      obj.material.needsUpdate = true;
    }
  });
}

export function createCharacterFactory({ assets, state }) {
  const idleClip = assets.get('anim-idle')?.animations?.[0] || null;
  const runClip = assets.get('anim-run')?.animations?.[0] || null;
  const jumpClip = assets.get('anim-jump')?.animations?.[0] || null;

  function createCharacter({ skinId = 'skin-main', scale = GameConfig.player.scale, y = 0, radius = 0.5, tags = [] }) {
    const root = assets.createInstance('character-base');
    const skin = assets.createInstance(skinId);
    applySkin(root, skin);
    root.scale.setScalar(scale);
    root.position.y = y;

    const mixer = new THREE.AnimationMixer(root);
    const actions = {
      idle: idleClip ? mixer.clipAction(idleClip) : null,
      run: runClip ? mixer.clipAction(runClip) : null,
      jump: jumpClip ? mixer.clipAction(jumpClip) : null
    };

    if (actions.idle) {
      actions.idle.enabled = true;
      actions.idle.play();
    }

    state.animation.mixers.push(mixer);

    return {
      object: root,
      mixer,
      actions,
      velocity: new THREE.Vector3(),
      moveDir: randomDir(),
      turnTimer: 0.8 + Math.random() * 2,
      speed: GameConfig.npc.minSpeed + Math.random() * (GameConfig.npc.maxSpeed - GameConfig.npc.minSpeed),
      radius,
      phase: Math.random() * Math.PI * 2,
      health: 100,
      alive: true,
      ejection: null,
      tags
    };
  }

  return { createCharacter };
}

function setAction(actor, name) {
  if (!actor.actions[name]) return;
  for (const [k, act] of Object.entries(actor.actions)) {
    if (!act) continue;
    if (k === name) {
      act.enabled = true;
      act.setEffectiveWeight(1);
      if (!act.isRunning()) act.play();
    } else {
      act.fadeOut(0.14);
    }
  }
}

function randomSpawn(radius) {
  for (let i = 0; i < 80; i++) {
    const x = (Math.random() * 220) - 110;
    const z = (Math.random() * 220) - 110;
    if (Math.abs(x) < 18 && Math.abs(z) < 18) continue;
    return new THREE.Vector3(x, 0, z);
  }
  return new THREE.Vector3(60, 0, 60);
}

function avoidNearbyNpc(state, npc, radius = 1.05) {
  const out = new THREE.Vector3();
  for (const other of state.actors.npcs) {
    if (other === npc || !other.alive) continue;
    const dx = npc.object.position.x - other.object.position.x;
    const dz = npc.object.position.z - other.object.position.z;
    const dSq = dx * dx + dz * dz;
    if (dSq < 1e-6 || dSq > radius * radius) continue;
    const d = Math.sqrt(dSq);
    const strength = (radius - d) / radius;
    out.x += (dx / d) * strength;
    out.z += (dz / d) * strength;
  }
  return out;
}

export function spawnPlayer({ scene, state, factory }) {
  const actor = factory.createCharacter({
    skinId: 'skin-main',
    scale: GameConfig.player.scale,
    y: 0,
    radius: GameConfig.player.radius,
    tags: ['player']
  });

  actor.object.position.set(
    GameConfig.player.respawn.x,
    GameConfig.player.respawn.y,
    GameConfig.player.respawn.z
  );
  scene.add(actor.object);
  state.actors.player = actor;
  return actor;
}

export function spawnCivilians({ scene, state, factory }) {
  state.actors.npcs.length = 0;
  for (let i = 0; i < GameConfig.npc.count; i++) {
    const skin = i % 2 === 0 ? 'skin-main' : 'skin-criminal';
    const actor = factory.createCharacter({
      skinId: skin,
      scale: GameConfig.npc.scale,
      y: 0,
      radius: GameConfig.npc.radius,
      tags: ['civilian']
    });
    const p = randomSpawn(actor.radius);
    actor.object.position.set(p.x, 0, p.z);
    scene.add(actor.object);
    state.actors.npcs.push(actor);
  }
}

export function spawnEnemies({ scene, state, factory }) {
  for (const enemy of state.actors.enemies) scene.remove(enemy.object);
  state.actors.enemies.length = 0;

  const spots = [
    [-7, -6], [8, -5], [2, 8], [-8, 7], [0, -9]
  ];

  for (let i = 0; i < GameConfig.mission.enemyCount; i++) {
    const enemy = factory.createCharacter({
      skinId: 'skin-criminal',
      scale: GameConfig.npc.scale,
      y: 0,
      radius: 0.45,
      tags: ['enemy']
    });
    enemy.object.position.set(spots[i][0], 0, spots[i][1]);
    enemy.health = GameConfig.mission.enemyHealth;
    scene.add(enemy.object);
    state.actors.enemies.push(enemy);
  }
}

export function ejectNpcFromVehicle({ scene, state, factory, vehicle }) {
  const npc = factory.createCharacter({
    skinId: 'skin-criminal',
    scale: GameConfig.npc.scale,
    y: 0,
    radius: GameConfig.npc.radius,
    tags: ['civilian', 'ejected']
  });

  const right = new THREE.Vector3(1, 0, 0).applyQuaternion(vehicle.object.quaternion);
  const left = right.clone().multiplyScalar(-1);
  const forward = new THREE.Vector3(0, 0, 1).applyQuaternion(vehicle.object.quaternion);
  const options = [
    vehicle.object.position.clone().addScaledVector(right, vehicle.radius + 1.2),
    vehicle.object.position.clone().addScaledVector(left, vehicle.radius + 1.2),
    vehicle.object.position.clone().addScaledVector(forward, vehicle.radius + 1.4)
  ];

  let spawn = options[0];
  for (const candidate of options) {
    if (Math.abs(candidate.x) > 116 || Math.abs(candidate.z) > 116) continue;
    if (intersectsSolid(state, candidate.x, candidate.z, npc.radius)) continue;
    spawn = candidate;
    break;
  }

  npc.object.position.copy(spawn);
  const baseImpulse = spawn.clone().sub(vehicle.object.position).setY(0).normalize();
  npc.ejection = baseImpulse.multiplyScalar(GameConfig.npc.ejectionImpulse);
  npc.turnTimer = 0.25;

  scene.add(npc.object);
  state.actors.npcs.push(npc);
}

export function updateNPCs({ state, dt }) {
  const player = state.actors.player;
  if (!player) return;

  for (const npc of state.actors.npcs) {
    if (!npc.alive) continue;

    if (npc.ejection) {
      const ex = npc.object.position.x + npc.ejection.x * dt;
      const ez = npc.object.position.z + npc.ejection.z * dt;
      if (!intersectsSolid(state, ex, ez, npc.radius)) {
        npc.object.position.x = ex;
        npc.object.position.z = ez;
      }
      npc.ejection.multiplyScalar(0.88);
      if (npc.ejection.lengthSq() < 0.1) npc.ejection = null;
    }

    npc.turnTimer -= dt;
    if (npc.turnTimer <= 0) {
      npc.turnTimer = 0.8 + Math.random() * 2.8;
      npc.moveDir = randomDir();
    }

    const separation = avoidNearbyNpc(state, npc);
    if (separation.lengthSq() > 1e-4) {
      separation.normalize();
      npc.moveDir.lerp(separation, 0.08).normalize();
    }

    const nx = npc.object.position.x + npc.moveDir.x * npc.speed * dt;
    const nz = npc.object.position.z + npc.moveDir.z * npc.speed * dt;

    if (Math.abs(nx) > 114 || Math.abs(nz) > 114 || intersectsSolid(state, nx, nz, npc.radius)) {
      npc.moveDir.multiplyScalar(-1);
      setAction(npc, 'idle');
    } else {
      npc.object.position.x = nx;
      npc.object.position.z = nz;
      npc.object.rotation.y = Math.atan2(npc.moveDir.x, npc.moveDir.z);
      setAction(npc, 'run');
    }
  }
}

export function updateEnemies({ state, dt, onPlayerDamaged }) {
  const player = state.actors.player;
  if (!player) return;

  for (const enemy of state.actors.enemies) {
    if (!enemy.alive) continue;
    const dx = player.object.position.x - enemy.object.position.x;
    const dz = player.object.position.z - enemy.object.position.z;
    const dist = Math.hypot(dx, dz) || 1;

    if (dist > 1.25) {
      const ux = dx / dist;
      const uz = dz / dist;
      const nx = enemy.object.position.x + ux * GameConfig.mission.enemySpeed * dt;
      const nz = enemy.object.position.z + uz * GameConfig.mission.enemySpeed * dt;
      if (!intersectsSolid(state, nx, nz, enemy.radius)) {
        enemy.object.position.x = nx;
        enemy.object.position.z = nz;
      }
      enemy.object.rotation.y = Math.atan2(ux, uz);
      setAction(enemy, 'run');
    } else {
      enemy.turnTimer -= dt;
      if (enemy.turnTimer <= 0) {
        enemy.turnTimer = GameConfig.mission.enemyHitInterval;
        onPlayerDamaged(GameConfig.mission.enemyDamage);
      }
      setAction(enemy, 'idle');
    }
  }
}

export function playerPunch({ state }) {
  const player = state.actors.player;
  if (!player) return 0;
  const forward = new THREE.Vector3(0, 0, 1).applyAxisAngle(new THREE.Vector3(0, 1, 0), player.object.rotation.y);
  let kills = 0;

  for (const enemy of state.actors.enemies) {
    if (!enemy.alive) continue;
    const d = enemy.object.position.distanceTo(player.object.position);
    if (d > GameConfig.mission.playerPunchRange) continue;

    enemy.health -= GameConfig.mission.playerPunchDamage;
    enemy.object.position.addScaledVector(forward, 1.4);
    if (enemy.health <= 0) {
      enemy.alive = false;
      enemy.object.visible = false;
      kills++;
    }
  }

  return kills;
}

export function updateMixers(state, dt) {
  for (const mixer of state.animation.mixers) {
    mixer.update(dt);
  }
}

export function setPlayerAction(state, mode) {
  const player = state.actors.player;
  if (!player) return;
  setAction(player, mode);
}
