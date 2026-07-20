export const GameMode = Object.freeze({
  FREE_ROAM: 'FREE_ROAM',
  DRIVING: 'DRIVING',
  CUTSCENE: 'CUTSCENE',
  MISSION: 'MISSION',
  FAIL: 'FAIL',
  WIN: 'WIN'
});

export const GameConfig = {
  world: {
    mapHalfSize: 120,
    tile: 20,
    roadSpacing: 40,
    roadExtent: 80,
    collisionPadding: 0.15
  },
  render: {
    maxPixelRatio: 1.5,
    maxDelta: 0.05,
    fixedStep: 1 / 60
  },
  camera: {
    minDistance: 7,
    maxDistance: 28,
    distance: 14,
    pitch: 0.35,
    minPitch: 0.14,
    maxPitch: 0.9,
    rotateSpeed: 0.005,
    pitchSpeed: 0.004,
    followLerp: 0.16,
    alignLerp: 0.05
  },
  player: {
    walkSpeed: 3.6,
    sprintSpeed: 5.8,
    radius: 0.55,
    scale: 0.013,
    respawn: { x: 0, y: 0, z: 56 }
  },
  npc: {
    count: 28,
    scale: 0.01,
    radius: 0.42,
    minSpeed: 1.0,
    maxSpeed: 1.8,
    ejectionImpulse: 4.6
  },
  vehicle: {
    count: 24,
    nearRange: 5.2,
    driveTopSpeed: 17,
    driveTopSpeedSprint: 24,
    driveAcceleration: 9.0,
    driveBrake: 10.5,
    driveDrag: 3.1,
    steerBase: 1.5,
    steerAtSpeed: 0.6
  },
  mission: {
    ringRadius: 5.2,
    enemyCount: 5,
    enemyHealth: 100,
    enemySpeed: 2.0,
    playerMaxHealth: 100,
    enemyHitInterval: 0.35,
    enemyDamage: 1,
    playerPunchDamage: 25,
    playerPunchRange: 2.7,
    cutsceneSeconds: 7.5
  },
  perf: {
    dynamicLightBudget: 28,
    aiTickRate: 30,
    farCullDistance: 220
  }
};
