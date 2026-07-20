import * as THREE from 'three';

const GREEN_TIME = 8;
const YELLOW_TIME = 2;
const RED_TIME = 8;
const CYCLE_TIME = GREEN_TIME + YELLOW_TIME + RED_TIME;

function createSignalBulb(color) {
  return new THREE.Mesh(
    new THREE.SphereGeometry(0.22, 10, 10),
    new THREE.MeshStandardMaterial({
      color,
      emissive: color,
      emissiveIntensity: 0.1,
      roughness: 0.35
    })
  );
}

export class TrafficLightSystem {
  constructor(scene) {
    this.scene = scene;
    this.lights = new Map();
    this.debugGroup = new THREE.Group();
    this.debugGroup.visible = false;
    this.scene.add(this.debugGroup);
  }

  addLight(id, position, direction, cycleOffset = 0) {
    const root = new THREE.Group();
    root.position.copy(position);
    root.rotation.y = direction;

    const pole = new THREE.Mesh(
      new THREE.CylinderGeometry(0.08, 0.08, 3.2, 10),
      new THREE.MeshStandardMaterial({ color: 0x404955, roughness: 0.9 })
    );
    pole.position.y = 1.6;

    const head = new THREE.Mesh(
      new THREE.BoxGeometry(0.55, 1.35, 0.38),
      new THREE.MeshStandardMaterial({ color: 0x232833, roughness: 0.85 })
    );
    head.position.set(0, 2.5, 0);

    const red = createSignalBulb(0xff4d4d);
    const yellow = createSignalBulb(0xffcf57);
    const green = createSignalBulb(0x60ff8c);
    red.position.set(0, 2.9, 0.22);
    yellow.position.set(0, 2.5, 0.22);
    green.position.set(0, 2.1, 0.22);

    root.add(pole, head, red, yellow, green);
    this.debugGroup.add(root);

    this.lights.set(id, {
      id,
      position: position.clone(),
      direction,
      cycleOffset,
      state: 'red',
      lastState: '',
      root,
      bulbs: { red, yellow, green }
    });
  }

  update(delta) {
    const now = performance.now() * 0.001;
    for (const light of this.lights.values()) {
      const time = (now + light.cycleOffset) % CYCLE_TIME;
      let state = 'red';
      if (time < GREEN_TIME) {
        state = 'green';
      } else if (time < GREEN_TIME + YELLOW_TIME) {
        state = 'yellow';
      }

      if (state === light.lastState) continue;
      light.state = state;
      light.lastState = state;
      light.bulbs.red.material.emissiveIntensity = state === 'red' ? 2 : 0.12;
      light.bulbs.yellow.material.emissiveIntensity = state === 'yellow' ? 2 : 0.08;
      light.bulbs.green.material.emissiveIntensity = state === 'green' ? 2 : 0.08;
    }
  }

  getLightState(id) {
    return this.lights.get(id)?.state ?? 'green';
  }

  setDebugVisible(visible) {
    this.debugGroup.visible = visible;
  }

  getDebugSummary() {
    const counts = { green: 0, yellow: 0, red: 0 };
    for (const light of this.lights.values()) {
      counts[light.state] += 1;
    }
    return counts;
  }
}
