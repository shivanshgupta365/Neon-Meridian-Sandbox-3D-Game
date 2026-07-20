import * as THREE from 'three';

const ZONE_COLORS = Object.freeze({
  garage: 0x5fd8ff,
  shop: 0x90e060,
  npc: 0xffb15f,
  repair: 0xff7f7f,
  travel: 0xd88cff
});

function createMarker(color) {
  const group = new THREE.Group();
  const ring = new THREE.Mesh(
    new THREE.TorusGeometry(1.25, 0.12, 14, 28),
    new THREE.MeshStandardMaterial({
      color,
      emissive: color,
      emissiveIntensity: 0.35
    })
  );
  ring.rotation.x = Math.PI / 2;
  const beam = new THREE.Mesh(
    new THREE.CylinderGeometry(0.22, 0.38, 4.5, 12, 1, true),
    new THREE.MeshBasicMaterial({ color, transparent: true, opacity: 0.13 })
  );
  beam.position.y = 2.3;
  group.add(ring, beam);
  return group;
}

function createCollectible() {
  const coin = new THREE.Mesh(
    new THREE.TorusGeometry(0.34, 0.08, 12, 20),
    new THREE.MeshStandardMaterial({
      color: 0xffd95f,
      emissive: 0x6b4500,
      roughness: 0.55
    })
  );
  coin.rotation.x = Math.PI / 2;
  return coin;
}

export class InteractionSystem {
  constructor(scene, basePosition, interactionPoints = null) {
    this.scene = scene;
    this.zones = [];
    this.collectibles = [];
    this.nearestZone = null;
    this.lastInteraction = null;
    this.#createZones(basePosition, interactionPoints);
    this.#createCollectibles(basePosition);
  }

  #createZones(basePosition, interactionPoints) {
    const points = interactionPoints ?? {
      garage: basePosition.clone().add(new THREE.Vector3(18, 0, -18)),
      shop: basePosition.clone().add(new THREE.Vector3(-18, 0, 18)),
      contact: basePosition.clone().add(new THREE.Vector3(-6, 0, -7)),
      repair: basePosition.clone().add(new THREE.Vector3(21, 0, -12))
    };
    const zoneDefs = [
      {
        id: 'garage_plaza',
        type: 'garage',
        label: 'Garage',
        prompt: 'Press F to open the repair garage.',
        position: points.garage.clone().setY(0.08),
        radius: 2.8
      },
      {
        id: 'corner_shop',
        type: 'shop',
        label: 'Corner Shop',
        prompt: 'Press F to buy a city snack.',
        position: points.shop.clone().setY(0.08),
        radius: 2.6
      },
      {
        id: 'plaza_contact',
        type: 'npc',
        label: 'Mission Contact',
        prompt: 'Press F to talk.',
        position: points.contact.clone().setY(0.08),
        radius: 2.5
      },
      {
        id: 'quick_repair',
        type: 'repair',
        label: 'Repair Pad',
        prompt: 'Press F to service the current car.',
        position: points.repair.clone().setY(0.08),
        radius: 2.4
      }
    ];
    for (const travel of points.travel ?? []) {
      zoneDefs.push({
        id: travel.id,
        type: 'travel',
        destination: travel.destination,
        label: travel.label,
        prompt: `Press F to ${travel.label.toLowerCase()}.`,
        position: travel.position.clone().setY(0.08),
        radius: 3.2
      });
    }

    this.zones = zoneDefs.map((zone) => {
      const marker = createMarker(ZONE_COLORS[zone.type] ?? 0xffffff);
      marker.position.copy(zone.position);
      this.scene.add(marker);
      return { ...zone, marker };
    });
  }

  #createCollectibles(basePosition) {
    const positions = [
      [-9.5, -18],
      [9.5, 18],
      [-18, 9.5],
      [18, -9.5],
      [-54, -9.5],
      [54, 9.5]
    ];

    this.collectibles = positions.map(([x, z], index) => {
      const mesh = createCollectible();
      mesh.position.set(x, 0.85, z);
      this.scene.add(mesh);
      return {
        id: `cash_pickup_${index + 1}`,
        mesh,
        reward: 10,
        collected: false
      };
    });
  }

  update(dt, { playerPosition, vehiclePosition, currentMode, interactPressed, saveGame }) {
    this.nearestZone = null;
    let nearestDistance = Infinity;
    const actorPosition = currentMode === 'DRIVING' && vehiclePosition ? vehiclePosition : playerPosition;

    for (const zone of this.zones) {
      zone.marker.rotation.y += dt * 0.8;
      const distance = actorPosition.distanceTo(zone.position);
      const isNear = distance <= zone.radius;
      zone.marker.visible = distance < 46;
      zone.marker.scale.setScalar(isNear ? 1.18 : 1);
      if (isNear && distance < nearestDistance) {
        nearestDistance = distance;
        this.nearestZone = zone;
      }
    }

    for (const collectible of this.collectibles) {
      if (collectible.collected || saveGame.state.collectibles.collectedIds.includes(collectible.id)) {
        collectible.collected = true;
        collectible.mesh.visible = false;
        continue;
      }
      collectible.mesh.rotation.y += dt * 2.4;
      if (playerPosition.distanceTo(collectible.mesh.position) < 1.25) {
        collectible.collected = true;
        collectible.mesh.visible = false;
        if (saveGame.collect(collectible.id, collectible.reward)) {
          return { toast: `Picked up $${collectible.reward}.`, interaction: { type: 'pickup', id: collectible.id } };
        }
      }
    }

    if (!interactPressed || !this.nearestZone) return null;
    this.lastInteraction = {
      type: this.nearestZone.type,
      id: this.nearestZone.id,
      label: this.nearestZone.label,
      destination: this.nearestZone.destination ?? null
    };

    if (this.nearestZone.type === 'shop') {
      saveGame.addMoney(-Math.min(10, saveGame.state.economy.money));
      return { toast: 'Shop visited. Snack purchased.', interaction: this.lastInteraction };
    }

    return { toast: `${this.nearestZone.label} interaction complete.`, interaction: this.lastInteraction };
  }

  getPrompt() {
    return this.nearestZone?.prompt ?? '';
  }

  consumeLastInteraction() {
    const interaction = this.lastInteraction;
    this.lastInteraction = null;
    return interaction;
  }
}
