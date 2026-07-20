import * as THREE from 'three';
import { getVehicleSpec } from './VehicleCatalog.js';

function tintMaterial(material, color) {
  if (!material?.color) return;
  material.color = material.color.clone().lerp(color, 0.28);
}

export class VehicleFactory {
  constructor(assetManager, scene) {
    this.assets = assetManager;
    this.scene = scene;
  }

  create({ assetId, position, rotationY = 0, color = null, castShadow = false }) {
    const spec = getVehicleSpec(assetId);
    if (!spec) throw new Error(`Missing vehicle specification: ${assetId}`);

    const root = new THREE.Group();
    const model = this.assets.spawn(assetId, {
      uniqueMaterials: true,
      castShadow,
      receiveShadow: true
    });
    model.rotation.y = spec.modelYawOffset;
    root.add(model);
    root.position.copy(position);
    root.rotation.y = rotationY;
    root.userData.vehicle = true;
    root.userData.assetId = assetId;
    const frontArrow = new THREE.ArrowHelper(
      new THREE.Vector3(0, 0, 1),
      new THREE.Vector3(0, 0.35, 0),
      Math.max(2.6, spec.wheelBase),
      0x54ff9a
    );
    frontArrow.visible = false;
    frontArrow.userData.vehicleFrontDebug = true;
    root.add(frontArrow);

    if (color) {
      const tint = new THREE.Color(color);
      model.traverse((node) => {
        if (!node.isMesh || !node.material) return;
        if (Array.isArray(node.material)) node.material.forEach((material) => tintMaterial(material, tint));
        else tintMaterial(node.material, tint);
      });
    }
    this.scene.add(root);
    return { root, model, spec, frontArrow };
  }
}
