import * as THREE from 'three';

function applySkin(root, texture) {
  root.traverse((node) => {
    if (!node.isMesh) return;
    if (Array.isArray(node.material)) {
      node.material = node.material.map((material) => {
        const clone = material.clone();
        clone.map = texture;
        clone.color = new THREE.Color(0xffffff);
        clone.transparent = false;
        clone.side = THREE.DoubleSide;
        clone.skinning = true;
        clone.needsUpdate = true;
        return clone;
      });
      return;
    }
    if (!node.material) return;
    node.material = node.material.clone();
    node.material.map = texture;
    node.material.color = new THREE.Color(0xffffff);
    node.material.transparent = false;
    node.material.side = THREE.DoubleSide;
    node.material.skinning = true;
    node.material.needsUpdate = true;
  });
}

export class CharacterFactory {
  constructor(assetManager) {
    this.assets = assetManager;
    this.idleClip = this.assets.get('anim-idle')?.animations?.[0] ?? null;
    this.runClip = this.assets.get('anim-run')?.animations?.[0] ?? null;
    this.jumpClip = this.assets.get('anim-jump')?.animations?.[0] ?? null;
  }

  createCharacter({ skinId = 'skin-skater-male' } = {}) {
    const root = new THREE.Group();
    const model = this.assets.spawn('character-base');
    const texture = this.assets.spawn(skinId);
    applySkin(model, texture);
    model.updateMatrixWorld(true);
    const groundedBox = new THREE.Box3().setFromObject(model);
    model.position.y -= groundedBox.min.y;
    model.position.y += 0.06;
    root.add(model);
    const bones = {};
    model.traverse((node) => {
      if (node.isBone && node.name) bones[node.name] = node;
    });

    const mixer = new THREE.AnimationMixer(model);
    const actions = {
      idle: this.idleClip ? mixer.clipAction(this.idleClip) : null,
      run: this.runClip ? mixer.clipAction(this.runClip) : null,
      jump: this.jumpClip ? mixer.clipAction(this.jumpClip) : null
    };

    if (actions.idle) actions.idle.play();

    const actor = {
      root,
      model,
      mixer,
      actions,
      velocity: new THREE.Vector3(),
      verticalVelocity: 0,
      currentAction: 'idle',
      radius: 0.45,
      bones,
      visualYawOffset: 0
    };

    actor.play = (name) => {
      if (actor.currentAction === name || !actor.actions[name]) return;
      const next = actor.actions[name];
      const prev = actor.actions[actor.currentAction];
      if (prev) prev.fadeOut(0.16);
      next.reset().fadeIn(0.16).play();
      actor.currentAction = name;
    };

    return actor;
  }
}
