import { GAME_CONFIG, GAME_MODE } from './config.js';

export const CAMERA_MODE_CONFIG = Object.freeze({
  onFoot: {
    distance: GAME_CONFIG.camera.distance,
    minDistance: GAME_CONFIG.camera.minDistance,
    maxDistance: GAME_CONFIG.camera.maxDistance,
    height: GAME_CONFIG.camera.height,
    lookHeight: GAME_CONFIG.camera.lookHeight,
    followLerp: GAME_CONFIG.camera.followLerp,
    collisionRadius: 0.28
  },
  driving: {
    distance: 10.6,
    minDistance: 8.2,
    maxDistance: 13.5,
    height: 5.2,
    lookHeight: 1.35,
    followLerp: GAME_CONFIG.camera.vehicleLerp,
    collisionRadius: 0.34
  },
  aiming: {
    distance: 5.4,
    minDistance: 4.4,
    maxDistance: 6.6,
    height: 2.25,
    lookHeight: 1.45,
    shoulderOffset: 0.9,
    followLerp: 0.18,
    collisionRadius: 0.24
  },
  cutscene: {
    distance: 13,
    minDistance: 9,
    maxDistance: 18,
    height: 7,
    lookHeight: 2,
    followLerp: 0.08,
    collisionRadius: 0.3
  },
  debug: {
    distance: 14,
    minDistance: 5,
    maxDistance: 30,
    height: 6,
    lookHeight: 1.5,
    followLerp: 0.2,
    collisionRadius: 0.25
  }
});

export function getCameraModeConfig(mode, aiming = false) {
  if (aiming && mode !== GAME_MODE.DRIVING && mode !== 'DRIVING') return CAMERA_MODE_CONFIG.aiming;
  if (mode === GAME_MODE.DRIVING || mode === 'DRIVING') return CAMERA_MODE_CONFIG.driving;
  if (mode === 'CUTSCENE') return CAMERA_MODE_CONFIG.cutscene;
  return CAMERA_MODE_CONFIG.onFoot;
}
