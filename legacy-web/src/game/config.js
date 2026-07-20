export const GAME_CONFIG = {
  render: {
    pixelRatioMax: 1.5,
    shadowsEnabled: false,
    fixedStep: 1 / 60,
    maxDelta: 0.05
  },
  world: {
    cellSize: 18,
    gridSize: 9,
    lotInset: 2.3,
    boundaryPadding: 10,
    roadLaneOffset: 3.1,
    halfSize: 86
  },
  player: {
    radius: 0.45,
    walkSpeed: 4.6,
    runSpeed: 7.1,
    acceleration: 24,
    deceleration: 18,
    jumpVelocity: 5.4,
    gravity: 16,
    turnLerp: 12
  },
  camera: {
    distance: 8.8,
    minDistance: 6.8,
    maxDistance: 11.5,
    height: 4.25,
    lookHeight: 1.45,
    yawSpeed: 0.005,
    pitchSpeed: 0.004,
    minPitch: 0.15,
    maxPitch: 0.65,
    followLerp: 0.11,
    vehicleLerp: 0.14
  },
  vehicles: {
    enterDistance: 3.2,
    driveAcceleration: 12.5,
    driveBrake: 15,
    drag: 2.1,
    maxForwardSpeed: 17,
    maxReverseSpeed: 6.5,
    steeringRate: 1.55
  },
  traffic: {
    count: 12,
    speed: 6.8,
    spacing: 6.2,
    pedestrianCount: 18,
    pedestrianSpeed: 1.6,
    updateStride: 2,
    pedestrianFarDistance: 58,
    pedestrianFarStride: 2
  },
  combat: {
    playerMaxHealth: 100,
    playerMaxArmor: 100,
    punchDamage: 18,
    punchRange: 3.2,
    punchCooldown: 0.34,
    enemyDamage: 6,
    enemyHitInterval: 0.95,
    enemySpeed: 2.15,
    bossHealth: 380
  },
  support: {
    dropIntervalMin: 20,
    dropIntervalMax: 32,
    dropLifeSeconds: 26,
    buffDuration: 28,
    backupDuration: 26
  },
  dayNight: {
    minuteRate: 2.1,
    startMinutes: 13 * 60,
    streetLightBudget: 16,
    streetLightDistance: 64
  },
  minimap: {
    refreshHz: 8,
    maxIcons: 44
  }
};

export const GAME_MODE = Object.freeze({
  ON_FOOT: 'ON_FOOT',
  DRIVING: 'DRIVING',
  MISSION_FIND_RING: 'MISSION_FIND_RING',
  MISSION_ENTER_CAR: 'MISSION_ENTER_CAR',
  MISSION_CHECKPOINTS: 'MISSION_CHECKPOINTS',
  MISSION_COMPLETE: 'MISSION_COMPLETE',
  PAUSED: 'PAUSED'
});
