import * as THREE from 'three';
import { WEAPON_SPECS, DEFAULT_WEAPON_STATE } from './WeaponCatalog.js';

const CENTER = new THREE.Vector2(0, 0);

function raySphereDistance(origin, direction, center, radius) {
  const toCenter = center.clone().sub(origin);
  const projected = toCenter.dot(direction);
  if (projected < 0) return null;
  const closestSq = toCenter.lengthSq() - projected * projected;
  const radiusSq = radius * radius;
  if (closestSq > radiusSq) return null;
  return projected - Math.sqrt(Math.max(0, radiusSq - closestSq));
}

export class WeaponSystem {
  constructor({ scene, camera, assetManager, collisionSystem, actor, savedState = null }) {
    this.scene = scene;
    this.camera = camera;
    this.assets = assetManager;
    this.collisionSystem = collisionSystem;
    this.actor = actor;
    this.raycaster = new THREE.Raycaster();
    this.cooldown = 0;
    this.reloadTimer = 0;
    this.recoil = 0;
    this.triggerWasHeld = false;
    this.weaponModel = null;
    this.equipped = savedState?.equipped ?? DEFAULT_WEAPON_STATE.equipped;
    this.magazines = { ...DEFAULT_WEAPON_STATE.magazines, ...(savedState?.magazines ?? {}) };
    this.reserves = { ...DEFAULT_WEAPON_STATE.reserves, ...(savedState?.reserves ?? {}) };
    this.flash = new THREE.PointLight(0xffd27a, 0, 4.5, 2);
    this.tracers = [];
    this.actor.bones.RightHand?.add(this.flash);
    this.#equipModel();
  }

  get spec() {
    return WEAPON_SPECS[this.equipped];
  }

  select(id) {
    if (!WEAPON_SPECS[id] || id === this.equipped) return;
    this.equipped = id;
    this.reloadTimer = 0;
    this.#equipModel();
  }

  #equipModel() {
    if (this.weaponModel?.parent) this.weaponModel.parent.remove(this.weaponModel);
    const hand = this.actor.bones.RightHand;
    if (!hand) return;
    const spec = this.spec;
    this.weaponModel = this.assets.spawn(spec.assetId, { uniqueMaterials: false, castShadow: false });
    this.weaponModel.position.fromArray(spec.handPosition);
    this.weaponModel.rotation.fromArray(spec.handRotation);
    this.weaponModel.scale.multiplyScalar(spec.modelScale);
    hand.add(this.weaponModel);
    this.flash.position.set(0, 0, 0.55);
  }

  reload() {
    const spec = this.spec;
    const missing = spec.magazineSize - this.magazines[this.equipped];
    if (missing <= 0 || this.reserves[this.equipped] <= 0 || this.reloadTimer > 0) return false;
    this.reloadTimer = spec.reloadDuration;
    return true;
  }

  #finishReload() {
    const spec = this.spec;
    const needed = spec.magazineSize - this.magazines[this.equipped];
    const amount = Math.min(needed, this.reserves[this.equipped]);
    this.magazines[this.equipped] += amount;
    this.reserves[this.equipped] -= amount;
  }

  #poseActor(aiming) {
    if (!aiming) return;
    const facing = new THREE.Vector3();
    this.camera.getWorldDirection(facing);
    facing.y = 0;
    if (facing.lengthSq() > 0.001) this.actor.root.rotation.y = Math.atan2(facing.x, facing.z);
    const spine = this.actor.bones.Spine;
    const arm = this.actor.bones.RightArm;
    const forearm = this.actor.bones.RightForeArm;
    if (spine) spine.rotation.x -= 0.08;
    if (arm) {
      arm.rotation.x -= 0.75;
      arm.rotation.z -= 0.28;
    }
    if (forearm) forearm.rotation.x -= 0.45;
  }

  #createTracer(origin, end) {
    const geometry = new THREE.BufferGeometry().setFromPoints([origin, end]);
    const line = new THREE.Line(geometry, new THREE.LineBasicMaterial({ color: 0xffdf82, transparent: true, opacity: 0.9 }));
    this.scene.add(line);
    this.tracers.push({ line, ttl: 0.055 });
  }

  #shoot(combatants) {
    const spec = this.spec;
    this.magazines[this.equipped] -= 1;
    this.cooldown = spec.fireInterval;
    this.recoil = Math.min(1, this.recoil + (spec.fireMode === 'auto' ? 0.18 : 0.35));
    this.flash.intensity = 4.5;

    this.raycaster.setFromCamera(CENTER, this.camera);
    const origin = this.raycaster.ray.origin.clone();
    const direction = this.raycaster.ray.direction.clone();
    direction.x += (Math.random() - 0.5) * spec.spread;
    direction.y += (Math.random() - 0.5) * spec.spread;
    direction.z += (Math.random() - 0.5) * spec.spread;
    direction.normalize();

    const flatDirection = new THREE.Vector3(direction.x, 0, direction.z).normalize();
    const worldHit = this.collisionSystem.raycast2D(origin, flatDirection, spec.range);
    let hitDistance = worldHit?.distance ?? spec.range;
    let hitCombatant = null;

    for (const combatant of combatants) {
      if (!combatant?.root?.visible || combatant.health <= 0) continue;
      const center = combatant.root.position.clone().add(new THREE.Vector3(0, 1, 0));
      const distance = raySphereDistance(origin, direction, center, combatant.profile === 'boss' ? 0.85 : 0.62);
      if (distance !== null && distance > 0 && distance < hitDistance) {
        hitDistance = distance;
        hitCombatant = combatant;
      }
    }

    const end = origin.clone().addScaledVector(direction, hitDistance);
    this.#createTracer(origin, end);
    return { hitCombatant, damage: spec.damage, direction, origin, end };
  }

  update(dt, input, { combatants = [], canFire = true } = {}) {
    this.cooldown = Math.max(0, this.cooldown - dt);
    this.flash.intensity = Math.max(0, this.flash.intensity - dt * 45);
    this.recoil = Math.max(0, this.recoil - dt * 5.5);
    this.#poseActor(input.aimHeld && canFire);

    for (const tracer of this.tracers) {
      tracer.ttl -= dt;
      tracer.line.material.opacity = Math.max(0, tracer.ttl / 0.055);
      if (tracer.ttl <= 0) {
        this.scene.remove(tracer.line);
        tracer.line.geometry.dispose();
        tracer.line.material.dispose();
      }
    }
    this.tracers = this.tracers.filter((tracer) => tracer.ttl > 0);

    if (input.consumeToggle('weapon1')) this.select('pistol');
    if (input.consumeToggle('weapon2')) this.select('repeater');
    if (input.consumeToggle('reload')) this.reload();

    if (this.reloadTimer > 0) {
      const previous = this.reloadTimer;
      this.reloadTimer = Math.max(0, this.reloadTimer - dt);
      if (previous > 0 && this.reloadTimer === 0) this.#finishReload();
      this.triggerWasHeld = input.fireHeld;
      return null;
    }

    const semiAllowed = this.spec.fireMode === 'auto' || !this.triggerWasHeld;
    const wantsShot = canFire && input.aimHeld && input.fireHeld && semiAllowed;
    this.triggerWasHeld = input.fireHeld;
    if (!wantsShot || this.cooldown > 0) return null;
    if (this.magazines[this.equipped] <= 0) {
      this.reload();
      return { fired: false, empty: true };
    }
    return { fired: true, ...this.#shoot(combatants) };
  }

  getState() {
    return {
      equipped: this.equipped,
      label: this.spec.label,
      magazine: this.magazines[this.equipped],
      reserve: this.reserves[this.equipped],
      reloading: this.reloadTimer > 0,
      reloadProgress: this.reloadTimer > 0 ? 1 - (this.reloadTimer / this.spec.reloadDuration) : 1,
      magazines: { ...this.magazines },
      reserves: { ...this.reserves }
    };
  }
}
