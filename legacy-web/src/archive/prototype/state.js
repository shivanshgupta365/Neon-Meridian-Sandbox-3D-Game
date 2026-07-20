import { GameMode, GameConfig } from './config.js';

export function createGameState() {
  return {
    mode: GameMode.FREE_ROAM,
    now: performance.now(),
    accumulator: 0,
    sprint: false,
    cameraYaw: 0,
    cameraPitch: GameConfig.camera.pitch,
    cameraDistance: GameConfig.camera.distance,
    dragging: false,
    dragPointerId: null,
    joystick: { x: 0, y: 0, active: false },
    keys: Object.create(null),
    playerHealth: GameConfig.mission.playerMaxHealth,
    missionKills: 0,
    ringActive: true,
    ringHiddenPermanently: false,
    cutsceneTime: 0,
    cutsceneCommitted: false,
    broadcastUntil: 0,
    currentVehicleId: null,
    nearbyVehicleId: null,
    aiTickAccumulator: 0,
    trafficTimer: 0,
    trafficPhase: 'xGreen',
    dayTimer: 0,
    actors: {
      player: null,
      npcs: [],
      vehicles: [],
      enemies: []
    },
    world: {
      roadGraph: null,
      laneGraph: [],
      solidColliders: [],
      nightBlend: 0,
      yellowRing: null
    },
    animation: {
      mixers: []
    }
  };
}
