import * as THREE from 'three';
import { GLTFLoader } from 'three/examples/jsm/loaders/GLTFLoader.js';
import { FBXLoader } from 'three/examples/jsm/loaders/FBXLoader.js';
import { clone as cloneSkinned } from 'three/examples/jsm/utils/SkeletonUtils.js';

function deepCloneMaterial(material) {
  if (!material) return material;
  if (Array.isArray(material)) return material.map((entry) => deepCloneMaterial(entry));
  return material.clone();
}

export class AssetManager {
  constructor(manifest, onProgress = null) {
    this.manifest = manifest;
    this.onProgress = onProgress;
    this.entries = new Map(manifest.map((entry) => [entry.id, entry]));
    this.assets = new Map();
    this.loadingManager = new THREE.LoadingManager();
    this.loadingManager.onProgress = (_url, loaded, total) => {
      if (this.onProgress) this.onProgress({ loaded, total });
    };
    this.gltfLoader = new GLTFLoader(this.loadingManager);
    this.fbxLoader = new FBXLoader(this.loadingManager);
    this.textureLoader = new THREE.TextureLoader(this.loadingManager);
  }

  get loadedCount() {
    return this.assets.size;
  }

  entry(id) {
    const entry = this.entries.get(id);
    if (!entry) throw new Error(`Unknown asset id: ${id}`);
    return entry;
  }

  async loadRequired(ids, concurrency = 6) {
    let cursor = 0;
    const workerCount = Math.max(1, Math.min(concurrency, ids.length));
    const workers = Array.from({ length: workerCount }, async () => {
      while (cursor < ids.length) {
        const index = cursor;
        cursor += 1;
        await this.load(ids[index]);
      }
    });
    await Promise.all(workers);
  }

  async loadGroup(groupName) {
    const group = this.manifest.filter((entry) => entry.group === groupName);
    await Promise.all(group.map((entry) => this.load(entry.id)));
  }

  async load(id) {
    if (this.assets.has(id)) return this.assets.get(id);
    const entry = this.entry(id);
    const asset = await this.#loadEntry(entry);
    this.assets.set(id, asset);
    return asset;
  }

  get(id) {
    return this.assets.get(id);
  }

  spawn(id, options = {}) {
    const entry = this.entry(id);
    const asset = this.get(id);
    if (!asset) throw new Error(`Asset not loaded: ${id}`);

    const uniqueMaterials = Boolean(options.uniqueMaterials);
    const castShadow = Boolean(options.castShadow);
    const receiveShadow = options.receiveShadow ?? true;

    let instance;
    if (entry.type === 'glb') {
      instance = asset.scene.clone(true);
    } else if (entry.type === 'fbx') {
      instance = cloneSkinned(asset);
    } else if (entry.type === 'texture') {
      return asset.clone();
    } else {
      throw new Error(`Unsupported asset type: ${entry.type}`);
    }

    instance.userData.assetId = id;
    instance.traverse((node) => {
      if (!node.isMesh) return;
      if (uniqueMaterials) {
        node.material = deepCloneMaterial(node.material);
      }
      node.castShadow = castShadow;
      node.receiveShadow = receiveShadow;
      if (Array.isArray(node.material)) {
        node.material.forEach((material) => {
          if (material?.map) material.map.colorSpace = THREE.SRGBColorSpace;
        });
      } else if (node.material?.map) {
        node.material.map.colorSpace = THREE.SRGBColorSpace;
      }
    });

    if (options.position) instance.position.copy(options.position);
    if (options.rotation) instance.rotation.set(options.rotation.x, options.rotation.y, options.rotation.z);
    if (options.scaleOverride) instance.scale.multiplyScalar(options.scaleOverride);
    return instance;
  }

  normalizeModelToSize(model, targetSize, axis = 'y') {
    const box = new THREE.Box3().setFromObject(model);
    const size = new THREE.Vector3();
    box.getSize(size);

    let current = size.y || 1;
    if (axis === 'x') current = size.x || 1;
    if (axis === 'z') current = size.z || 1;
    if (axis === 'max') current = Math.max(size.x, size.y, size.z) || 1;

    const scale = targetSize / current;
    model.scale.multiplyScalar(scale);

    const groundedBox = new THREE.Box3().setFromObject(model);
    model.position.y -= groundedBox.min.y;
    return model;
  }

  async #loadEntry(entry) {
    if (entry.type === 'glb') {
      const gltf = await this.gltfLoader.loadAsync(entry.path);
      this.#prepareModel(gltf.scene, entry);
      return gltf;
    }
    if (entry.type === 'fbx') {
      const model = await this.fbxLoader.loadAsync(entry.path);
      this.#prepareModel(model, entry);
      return model;
    }
    if (entry.type === 'texture') {
      const texture = await this.textureLoader.loadAsync(entry.path);
      texture.colorSpace = THREE.SRGBColorSpace;
      return texture;
    }
    throw new Error(`Unsupported asset type: ${entry.type}`);
  }

  #prepareModel(model, entry) {
    model.updateMatrixWorld(true);
    if (entry.targetSize) {
      this.normalizeModelToSize(model, entry.targetSize, entry.axis || 'y');
    }
    model.traverse((node) => {
      if (!node.isMesh) return;
      node.castShadow = false;
      node.receiveShadow = true;
      if (Array.isArray(node.material)) {
        node.material.forEach((material) => {
          if (material?.map) material.map.colorSpace = THREE.SRGBColorSpace;
        });
      } else if (node.material?.map) {
        node.material.map.colorSpace = THREE.SRGBColorSpace;
      }
    });
  }
}
