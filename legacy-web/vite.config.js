import { defineConfig } from 'vite';

export default defineConfig({
  server: {
    host: '127.0.0.1',
    port: 3002
  },
  preview: {
    host: '127.0.0.1',
    port: 3002
  },
  build: {
    chunkSizeWarningLimit: 900,
    rollupOptions: {
      output: {
        manualChunks: {
          three: ['three'],
          threeExtras: [
            'three/examples/jsm/loaders/GLTFLoader.js',
            'three/examples/jsm/loaders/FBXLoader.js',
            'three/examples/jsm/utils/SkeletonUtils.js',
            'three/examples/jsm/controls/OrbitControls.js'
          ]
        }
      }
    }
  }
});
