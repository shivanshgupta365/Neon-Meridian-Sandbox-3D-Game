import { THREE, GLTFLoader, FBXLoader } from '../lib/three.js';

function encodePath(path) {
  return encodeURI(path);
}

export class AssetManager {
  constructor(manifest, progressCb) {
    this.manifest = manifest;
    this.progressCb = progressCb;
    this.assets = new Map();

    this.loadingManager = new THREE.LoadingManager();
    this.loadingManager.onProgress = (_url, loaded, total) => {
      if (this.progressCb) this.progressCb(loaded, total);
    };

    this.gltfLoader = new GLTFLoader(this.loadingManager);
    this.fbxLoader = new FBXLoader(this.loadingManager);
    this.textureLoader = new THREE.TextureLoader(this.loadingManager);
  }

  entry(id) {
    const entry = this.manifest.find((x) => x.id === id);
    if (!entry) throw new Error(`Unknown asset id: ${id}`);
    return entry;
  }

  async loadAsset(entry) {
    const url = encodePath(entry.path);
    if (entry.type === 'glb') {
      const gltf = await this.gltfLoader.loadAsync(url);
      this.assets.set(entry.id, gltf);
      return;
    }
    if (entry.type === 'fbx') {
      const fbx = await this.fbxLoader.loadAsync(url);
      this.assets.set(entry.id, fbx);
      return;
    }
    if (entry.type === 'texture') {
      const tex = await this.textureLoader.loadAsync(url);
      this.assets.set(entry.id, tex);
      return;
    }
    throw new Error(`Unsupported asset type: ${entry.type}`);
  }

  async preload(ids) {
    const entries = ids.map((id) => this.entry(id));
    const results = await Promise.allSettled(entries.map((entry) => this.loadAsset(entry)));

    let criticalError = null;
    for (let i = 0; i < results.length; i++) {
      const result = results[i];
      const entry = entries[i];
      if (result.status === 'fulfilled') continue;

      if (entry.tags.includes('prop')) {
        console.warn(`Non-critical asset failed: ${entry.id}`, result.reason);
        continue;
      }

      // Character and animation assets can gracefully fall back to primitive rigs.
      if (entry.tags.includes('character') || entry.tags.includes('animation')) {
        console.warn(`Character asset failed, using fallback rig: ${entry.id}`, result.reason);
        continue;
      }

      criticalError = result.reason || new Error(`Failed loading critical asset: ${entry.id}`);
      break;
    }

    if (criticalError) throw criticalError;
  }

  get(id) {
    return this.assets.get(id);
  }

  createInstance(id) {
    const entry = this.entry(id);
    const asset = this.get(id);
    if (!asset) throw new Error(`Asset not loaded: ${id}`);

    if (entry.type === 'glb') {
      const instance = asset.scene.clone(true);
      instance.traverse((obj) => {
        if (obj.isMesh) {
          obj.castShadow = false;
          obj.receiveShadow = true;
          if (obj.material?.map) obj.material.map.colorSpace = THREE.SRGBColorSpace;
        }
      });
      return instance;
    }
    if (entry.type === 'fbx') {
      return asset.clone(true);
    }
    if (entry.type === 'texture') {
      return asset.clone();
    }
    throw new Error(`Unsupported clone type for ${id}`);
  }
}
