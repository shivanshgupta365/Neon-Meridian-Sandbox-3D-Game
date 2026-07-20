import * as THREE from 'three';
import { GAME_CONFIG, GAME_MODE } from './config.js';
import { FLAT_ASSET_LIST, REQUIRED_ASSET_IDS } from './AssetManifest.js';
import { getVehicleSpec } from './VehicleCatalog.js';
import { PARKED_VEHICLE_IDS, TRAFFIC_VEHICLE_IDS } from './WorldCatalog.js';
import { AssetManager } from './AssetManager.js';
import { CollisionSystem } from './CollisionSystem.js';
import { CharacterFactory } from './CharacterFactory.js';
import { InputManager } from './InputManager.js';
import { CameraController } from './CameraController.js';
import { CameraCollisionProbe } from './CameraCollisionProbe.js';
import { PlayerController } from './PlayerController.js';
import { VehicleController } from './VehicleController.js';
import { TrafficSystem } from './TrafficSystem.js';
import { PedestrianSystem } from './PedestrianSystem.js';
import { RoadNetwork } from './RoadNetwork.js';
import { TrafficLightSystem } from './TrafficLightSystem.js';
import { MissionSystem } from './MissionSystem.js';
import { UIManager } from './UIManager.js';
import { CityBuilder } from './CityBuilder.js';
import { SaveGame } from './SaveGame.js';
import { EntitlementSystem } from './EntitlementSystem.js';
import { InteractionSystem } from './InteractionSystem.js';
import { AudioSystem } from './AudioSystem.js';
import { SimulationEventLog } from './SimulationEventLog.js';
import { TimeOfDaySystem } from './TimeOfDaySystem.js';
import { MinimapSystem } from './MinimapSystem.js';
import { WeaponSystem } from './WeaponSystem.js';
import { WantedSystem } from './WantedSystem.js';
import { CityManager } from './CityManager.js';
import { PoliceSystem } from './PoliceSystem.js';
import { VehicleFactory } from './VehicleFactory.js';
import { WorldMapSystem } from './WorldMapSystem.js';
import { RouteGuidanceSystem } from './RouteGuidanceSystem.js';
import { MAP_DEFINITIONS } from './MapDefinitions.js';

const PLAYER_SKIN_ID = 'skin-skater-male';
const NPC_SKIN_IDS = [
  'skin-skater-female',
  'skin-criminal',
  'skin-cyborg-female',
  'skin-skater-male'
];

const VEHICLE_COLORS = Object.freeze([
  '#83d2ff',
  '#f59f8d',
  '#8ae0a0',
  '#d8c8ff',
  '#7cb5ff',
  '#ffca70',
  '#ffffff',
  '#db8dff',
  '#83f0d1',
  '#84d48b'
]);

function createTrafficRouteIds(count) {
  return Array.from({ length: count }, (_unused, index) => `route_${index}`);
}

function toClock(minutesTotal) {
  const total = ((minutesTotal % (24 * 60)) + (24 * 60)) % (24 * 60);
  const hours = Math.floor(total / 60);
  const minutes = Math.floor(total % 60);
  return { hours, minutes };
}

function pickStreetLightAnchors(trafficLights, origin, budget) {
  if (!trafficLights.length || budget <= 0) return [];
  const deduped = [];
  const seen = new Set();
  for (const light of trafficLights) {
    const key = `${Math.round(light.position.x)}:${Math.round(light.position.z)}`;
    if (seen.has(key)) continue;
    seen.add(key);
    deduped.push(light);
  }
  const sorted = deduped
    .sort((a, b) => a.position.distanceToSquared(origin) - b.position.distanceToSquared(origin));
  const stride = Math.max(1, Math.floor(sorted.length / budget));
  const result = [];
  for (let i = 0; i < sorted.length && result.length < budget; i += stride) {
    result.push(sorted[i]);
  }
  return result;
}

export class Game {
  constructor({ root }) {
    this.root = root;
    this.ui = new UIManager();
    this.clock = new THREE.Clock();
    this.renderer = null;
    this.scene = null;
    this.camera = null;
    this.hemiLight = null;
    this.sunLight = null;
    this.assetManager = null;
    this.characterFactory = null;
    this.collisionSystem = null;
    this.input = null;
    this.cameraController = null;
    this.cameraCollisionProbe = null;
    this.playerController = null;
    this.vehicleController = null;
    this.vehicleFactory = null;
    this.trafficSystem = null;
    this.pedestrianSystem = null;
    this.roadNetwork = null;
    this.trafficLightSystem = null;
    this.missionSystem = null;
    this.saveGame = null;
    this.entitlementSystem = null;
    this.interactionSystem = null;
    this.audioSystem = null;
    this.eventLog = null;
    this.timeOfDaySystem = null;
    this.minimapSystem = null;
    this.weaponSystem = null;
    this.wantedSystem = null;
    this.cityManager = null;
    this.policeSystem = null;
    this.policeState = { canSeePlayer: false, units: 0, roadblocks: 0 };
    this.cityDefinition = null;
    this.worldMapSystem = null;
    this.routeGuidanceSystem = null;
    this.routeState = { localLanePath: [], destination: null, distance: 0 };
    this.persistenceTimer = 0;
    this.eventTimer = 0;
    this.fixedAccumulator = 0;
    this.fpsFrameCounter = 0;
    this.fpsTimer = 0;
    this.modeRef = { current: GAME_MODE.ON_FOOT };
    this.debugEnabled = false;
    this.isPaused = false;
    this.timeState = null;
    this.minimapTimer = 0;
    this.trafficPedestrians = [];
    this.mapIcons = [];
    this.dynamicVehicleObstacles = [];
  }

  async start() {
    try {
      this.#createRenderer();
      this.#createScene();

      this.assetManager = new AssetManager(FLAT_ASSET_LIST, ({ loaded, total }) => {
        const percent = total ? Math.round((loaded / total) * 100) : 0;
        this.ui.setLoading(true, `Loading assets... ${percent}%`);
      });

      await this.assetManager.loadRequired(REQUIRED_ASSET_IDS);

      this.saveGame = new SaveGame();
      this.cityManager = new CityManager({ saveGame: this.saveGame, ui: this.ui });
      const cityDefinition = this.cityManager.loadCity();
      this.cityDefinition = cityDefinition;
      this.entitlementSystem = new EntitlementSystem();
      this.audioSystem = new AudioSystem();
      this.eventLog = new SimulationEventLog();
      this.collisionSystem = new CollisionSystem(this.scene);
      const cityBuilder = new CityBuilder(this.scene, this.assetManager, this.collisionSystem, cityDefinition);
      this.cityManager.setResourceOwner(cityBuilder);
      const worldData = cityBuilder.build();
      const routeIds = createTrafficRouteIds(worldData.trafficRoutes.length);

      this.roadNetwork = new RoadNetwork();
      worldData.trafficRoutes.forEach((route, index) => {
        this.roadNetwork.addPathRoute(routeIds[index], route, worldData.trafficLights, false);
      });

      this.trafficLightSystem = new TrafficLightSystem(this.scene);
      worldData.trafficLights.forEach((light) => {
        this.trafficLightSystem.addLight(light.id, light.position, light.direction, light.cycleOffset);
      });

      this.characterFactory = new CharacterFactory(this.assetManager);
      const playerActor = this.characterFactory.createCharacter({ skinId: PLAYER_SKIN_ID });
      this.scene.add(playerActor.root);
      this.playerController = new PlayerController(playerActor, this.collisionSystem);
      const savedCityPosition = this.saveGame.state.cityPositions?.[cityDefinition.id];
      this.playerController.teleport(savedCityPosition
        ? new THREE.Vector3(savedCityPosition.x, savedCityPosition.y, savedCityPosition.z)
        : worldData.playerSpawn);

      this.vehicleFactory = new VehicleFactory(this.assetManager, this.scene);
      this.vehicleController = new VehicleController(this.vehicleFactory, this.collisionSystem);
      const allParkingSpots = [
        { position: worldData.parkedVehicleSpawn, rotationY: worldData.parkedVehicleYaw },
        ...worldData.parkedVehicleSpots
      ];

      PARKED_VEHICLE_IDS.forEach((assetId, index) => {
        const spec = getVehicleSpec(assetId);
        const spot = allParkingSpots[index];
        if (!spec || !spot) return;
        this.vehicleController.createVehicle({
          assetId: spec.id,
          className: spec.className,
          position: spot.position,
          rotationY: spot.rotationY,
          color: VEHICLE_COLORS[index % VEHICLE_COLORS.length],
          handling: spec.handling,
          enterable: spec.enterable
        });
      });

      this.trafficSystem = new TrafficSystem(
        this.scene,
        this.vehicleFactory,
        this.roadNetwork,
        this.trafficLightSystem,
        this.collisionSystem
      );
      const cpuThreads = navigator.hardwareConcurrency ?? 8;
      const lowSpecDevice = cpuThreads <= 8;
      const configuredTraffic = Math.min(GAME_CONFIG.traffic.count, cityDefinition.trafficBudget);
      const trafficCount = lowSpecDevice
        ? Math.max(8, Math.floor(configuredTraffic * 0.82))
        : configuredTraffic;
      for (let i = 0; i < trafficCount; i += 1) {
        const spec = getVehicleSpec(TRAFFIC_VEHICLE_IDS[i % TRAFFIC_VEHICLE_IDS.length]);
        if (!spec) continue;
        const routeId = routeIds[i % routeIds.length];
        const route = this.roadNetwork.getRoute(routeId);
        const startWaypointIndex = 0;
        this.trafficSystem.spawnTrafficCar(spec.id, routeId, startWaypointIndex, {
          className: spec.className,
          color: VEHICLE_COLORS[(i + 2) % VEHICLE_COLORS.length],
          speed: 4.6 + ((i % 4) * 0.55),
          maxSpeed: 7.1 + ((i % 3) * 0.28)
        });
      }

      this.pedestrianSystem = new PedestrianSystem(this.characterFactory, this.scene, this.collisionSystem);
      const pedestrianCount = lowSpecDevice
        ? Math.max(12, Math.floor(cityDefinition.pedestrianBudget * 0.82))
        : cityDefinition.pedestrianBudget;
      const pedestrianRoutes = Array.from({ length: pedestrianCount }, (_unused, index) => {
        const baseRoute = worldData.pedestrianRoutes[index % worldData.pedestrianRoutes.length];
        return baseRoute.map((point) => point.clone());
      });
      this.pedestrianSystem.spawnPedestrians(
        pedestrianRoutes,
        NPC_SKIN_IDS
      );

      this.interactionSystem = new InteractionSystem(
        this.scene,
        worldData.missionRingPosition.clone(),
        worldData.interactionPoints
      );

      this.missionSystem = new MissionSystem(this.scene, {
        saveGame: this.saveGame,
        entitlement: this.entitlementSystem,
        characterFactory: this.characterFactory,
        collisionSystem: this.collisionSystem,
        cityId: cityDefinition.id
      });
      this.missionSystem.setRingPosition(worldData.missionRingPosition);
      this.missionSystem.setMissionAnchors(worldData.missionAnchors);
      this.missionSystem.setupCheckpoints(worldData.checkpoints);

      this.input = new InputManager(this.renderer.domElement, () => this.#togglePause());
      this.cameraCollisionProbe = new CameraCollisionProbe(this.collisionSystem);
      this.cameraController = new CameraController(this.camera, this.renderer.domElement, this.cameraCollisionProbe);
      this.weaponSystem = new WeaponSystem({
        scene: this.scene,
        camera: this.camera,
        assetManager: this.assetManager,
        collisionSystem: this.collisionSystem,
        actor: playerActor,
        savedState: this.saveGame.state.inventory?.weapons
      });
      this.wantedSystem = new WantedSystem(this.saveGame.state.wanted);
      this.policeSystem = new PoliceSystem({
        scene: this.scene,
        characterFactory: this.characterFactory,
        collisionSystem: this.collisionSystem,
        vehicleController: this.vehicleController
      });

      this.timeOfDaySystem = new TimeOfDaySystem(this.scene, this.hemiLight, this.sunLight, {
        startMinutes: GAME_CONFIG.dayNight.startMinutes,
        minuteRate: GAME_CONFIG.dayNight.minuteRate,
        streetLightDistance: GAME_CONFIG.dayNight.streetLightDistance
      });
      const streetLightSource = worldData.streetLightPositions?.length
        ? worldData.streetLightPositions.map((position, index) => ({ id: `street_${index}`, position }))
        : worldData.trafficLights;
      const streetLightAnchors = pickStreetLightAnchors(streetLightSource, worldData.playerSpawn, GAME_CONFIG.dayNight.streetLightBudget);
      streetLightAnchors.forEach((light) => {
        this.timeOfDaySystem.addStreetLight(light.position);
      });
      this.timeState = this.timeOfDaySystem.getState();

      this.minimapSystem = new MinimapSystem(this.ui.getMinimapCanvas(), {
        worldHalfSize: GAME_CONFIG.world.halfSize,
        maxIcons: GAME_CONFIG.minimap.maxIcons
      });
      this.routeGuidanceSystem = new RouteGuidanceSystem(cityDefinition.id);
      this.worldMapSystem = new WorldMapSystem({
        overlay: document.getElementById('world-map-overlay'),
        canvas: document.getElementById('world-map-canvas'),
        currentCityId: cityDefinition.id,
        onWaypoint: (destinationCityId, localPosition) => {
          this.routeState = this.routeGuidanceSystem.setDestination(
            destinationCityId,
            localPosition,
            this.playerController.position
          );
          const destinationName = MAP_DEFINITIONS[destinationCityId].name;
          const routeText = destinationCityId === cityDefinition.id
            ? `Waypoint set in ${destinationName}.`
            : `Route set to the ${this.routeState.nextTravelLink?.label ?? destinationName} terminal.`;
          this.ui.showToast(routeText);
        }
      });

      this.ui.setObjective(this.missionSystem.getCurrentObjectiveText());
      const hud = this.missionSystem.getHudState();
      this.ui.setMissionTitle(hud.chapterTitle);
      this.ui.setChapterStep(`Chapter ${cityDefinition.chapter} - Step ${Math.min(5, hud.chapter)}/5`);
      this.ui.setPhoneMessage(this.missionSystem.getStoryFeed());
      this.ui.setMoney(this.saveGame.state.economy.money);
      this.ui.setEntitlement(this.entitlementSystem.getSummary());
      this.ui.setMode('On Foot');
      this.ui.setSpeed(0);
      this.ui.setHealth(hud.health, GAME_CONFIG.combat.playerMaxHealth);
      this.ui.setArmor(hud.armor, GAME_CONFIG.combat.playerMaxArmor);
      this.ui.setBuff('Buff: None');
      this.ui.setCity(cityDefinition.name);
      this.ui.setWeapon(this.weaponSystem.getState());
      this.ui.setWanted(this.wantedSystem.level);
      this.ui.setLoading(false);

      window.addEventListener('resize', () => this.#handleResize());
      this.renderer.setAnimationLoop(() => this.#frame());
    } catch (error) {
      this.ui.setError(error);
      console.error(error);
    }
  }

  #createRenderer() {
    const rendererProfiles = [
      {
        antialias: true,
        alpha: false,
        powerPreference: 'high-performance'
      },
      {
        antialias: false,
        alpha: false,
        powerPreference: 'default',
        precision: 'mediump'
      },
      {
        antialias: false,
        alpha: false,
        powerPreference: 'low-power',
        precision: 'lowp'
      }
    ];

    let lastError = null;
    for (const profile of rendererProfiles) {
      try {
        const renderer = new THREE.WebGLRenderer(profile);
        if (!renderer.getContext()) {
          throw new Error('WebGL context unavailable');
        }
        this.renderer = renderer;
        break;
      } catch (error) {
        lastError = error;
      }
    }

    if (!this.renderer) {
      const details = lastError?.message ? ` (${lastError.message})` : '';
      throw new Error(
        `Unable to initialize WebGL renderer${details}. Close heavy tabs/apps and reopen this page.`
      );
    }

    this.renderer.domElement.addEventListener('webglcontextlost', (event) => {
      event.preventDefault();
      this.ui.setError(new Error('WebGL context lost. Reload the page to continue.'));
    });

    this.renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, GAME_CONFIG.render.pixelRatioMax));
    this.renderer.setSize(window.innerWidth, window.innerHeight);
    this.renderer.outputColorSpace = THREE.SRGBColorSpace;
    this.renderer.toneMapping = THREE.ACESFilmicToneMapping;
    this.renderer.toneMappingExposure = 1.08;
    this.renderer.shadowMap.enabled = GAME_CONFIG.render.shadowsEnabled;
    if (GAME_CONFIG.render.shadowsEnabled) {
      this.renderer.shadowMap.type = THREE.PCFSoftShadowMap;
    }
    this.root.appendChild(this.renderer.domElement);
  }

  #createScene() {
    this.scene = new THREE.Scene();
    this.scene.background = new THREE.Color(0x7ca1bf);
    this.scene.fog = new THREE.Fog(0x7ca1bf, 120, 300);
    this.camera = new THREE.PerspectiveCamera(60, window.innerWidth / window.innerHeight, 0.1, 420);

    this.hemiLight = new THREE.HemisphereLight(0xbfdfff, 0x51604b, 1.8);
    this.sunLight = new THREE.DirectionalLight(0xfff0d5, 2.1);
    this.sunLight.position.set(48, 62, 30);
    this.sunLight.castShadow = GAME_CONFIG.render.shadowsEnabled;
    if (GAME_CONFIG.render.shadowsEnabled) {
      this.sunLight.shadow.mapSize.set(1024, 1024);
      this.sunLight.shadow.camera.left = -140;
      this.sunLight.shadow.camera.right = 140;
      this.sunLight.shadow.camera.top = 140;
      this.sunLight.shadow.camera.bottom = -140;
    }
    this.scene.add(this.hemiLight, this.sunLight);
  }

  #frame() {
    const rawDt = Math.min(GAME_CONFIG.render.maxDelta, this.clock.getDelta());
    if (this.input?.consumeToggle('mapToggle')) this.worldMapSystem?.toggle();
    if (this.worldMapSystem?.isOpen) {
      this.ui.update(rawDt);
      this.renderer.render(this.scene, this.camera);
      return;
    }
    if (this.isPaused) {
      this.cameraController.update(this.input, this.playerController.followTarget, this.modeRef.current, rawDt, this.input.aimHeld);
      this.renderer.render(this.scene, this.camera);
      return;
    }

    this.fixedAccumulator += rawDt;
    while (this.fixedAccumulator >= GAME_CONFIG.render.fixedStep) {
      this.#updateSimulation(GAME_CONFIG.render.fixedStep);
      this.fixedAccumulator -= GAME_CONFIG.render.fixedStep;
    }

    const followTarget = this.vehicleController.currentVehicle
      ? this.vehicleController.currentVehicle.root
      : this.playerController.followTarget;
    const drivingState = this.vehicleController.currentVehicle
      ? { speed: this.vehicleController.currentVehicle.speed, steerInput: this.vehicleController.currentVehicle.steerInput }
      : null;
    this.cameraController.update(this.input, followTarget, this.modeRef.current, rawDt, this.input.aimHeld, drivingState);
    this.ui.update(rawDt);
    this.renderer.render(this.scene, this.camera);

    this.fpsFrameCounter += 1;
    this.fpsTimer += rawDt;
    if (this.fpsTimer >= 0.5) {
      this.ui.setFps(Math.round(this.fpsFrameCounter / this.fpsTimer));
      this.fpsFrameCounter = 0;
      this.fpsTimer = 0;
    }
  }

  #handleVehicleInteract() {
    if (this.vehicleController.currentVehicle) {
      const exited = this.vehicleController.exitVehicle(this.playerController, this.modeRef);
      if (exited?.source === 'traffic') {
        this.trafficSystem.reclaimVehicle(exited);
      }
      this.ui.showToast('Exited vehicle.');
      this.audioSystem.playUiBlip();
      return true;
    }

    const parked = this.vehicleController.getNearestEnterable(this.playerController.position, GAME_CONFIG.vehicles.enterDistance);
    const traffic = this.trafficSystem.findNearestEnterable(this.playerController.position, GAME_CONFIG.vehicles.enterDistance);
    const chooseTraffic = traffic && (!parked || traffic.distance < parked.distance);

    if (chooseTraffic) {
      const taken = this.trafficSystem.takeoverCar(traffic.car);
      const spec = getVehicleSpec(taken.assetId);
      this.vehicleController.attachExternalVehicle({
        ...taken,
        className: spec?.className ?? taken.className,
        handling: spec ? { ...spec, ...spec.handling } : null,
        modelYawOffset: spec?.modelYawOffset ?? 0
      }, this.playerController, this.modeRef);
      this.ui.showToast('Traffic vehicle seized.');
      this.wantedSystem.reportCrime('vehicleTheft', this.playerController.position, true);
      this.audioSystem.playUiBlip();
      return true;
    }

    if (parked?.vehicle) {
      this.vehicleController.enterVehicle(parked.vehicle, this.playerController, this.modeRef);
      this.ui.showToast('Vehicle engaged.');
      this.audioSystem.playUiBlip();
      return true;
    }

    this.ui.showToast('No vehicle in range.');
    return false;
  }

  #updateSimulation(dt) {
    if (this.input.consumeToggle('debug')) {
      this.debugEnabled = !this.debugEnabled;
      this.collisionSystem.setDebugVisible(this.debugEnabled);
      this.vehicleController.setDebugVisible(this.debugEnabled);
      this.cameraController.setDebugEnabled(this.debugEnabled, this.playerController.position);
      this.trafficSystem.setDebugVisible(this.debugEnabled);
      this.trafficLightSystem.setDebugVisible(this.debugEnabled);
    }

    const wantsVehicleInteract = this.input.consumeToggle('enterExitVehicle');
    const wantsWorldInteract = this.input.consumeToggle('interact');
    const meleePressed = this.input.consumeToggle('melee');
    if (wantsVehicleInteract || wantsWorldInteract || meleePressed || this.input.fireHeld) {
      this.audioSystem.ensureStarted();
    }

    if (wantsVehicleInteract) {
      this.#handleVehicleInteract();
    }

    this.dynamicVehicleObstacles.length = 0;
    this.dynamicVehicleObstacles.push(...this.vehicleController.vehicles);
    this.dynamicVehicleObstacles.push(...this.trafficSystem.getCars());
    this.playerController.setDynamicObstacles(this.dynamicVehicleObstacles);
    this.vehicleController.setDynamicObstacles(this.dynamicVehicleObstacles);

    this.playerController.update(dt, this.input, this.cameraController.getPlanarBasis());
    this.vehicleController.updatePlayerVehicle(dt, this.input, this.playerController, this.modeRef);
    const weaponResult = this.weaponSystem.update(dt, this.input, {
      combatants: this.missionSystem.getCombatants(),
      canFire: !this.vehicleController.currentVehicle
    });
    if (weaponResult?.fired) {
      this.audioSystem.ensureStarted();
      this.wantedSystem.reportCrime('gunfire', this.playerController.position, true);
      if (weaponResult.hitCombatant) {
        this.missionSystem.applyWeaponHit(weaponResult.hitCombatant, weaponResult.damage, weaponResult.direction);
        this.wantedSystem.reportCrime('assault', this.playerController.position, true);
      }
    }
    this.trafficLightSystem.update(dt);
    const playerPosition = this.playerController.position;
    this.routeState = this.routeGuidanceSystem.update(playerPosition);
    this.pedestrianSystem.update(dt, playerPosition);
    const pedestrianPositions = this.pedestrianSystem.getPedestrians();
    this.trafficPedestrians.length = 0;
    this.trafficPedestrians.push(playerPosition);
    this.trafficPedestrians.push(...pedestrianPositions);

    this.trafficSystem.update(dt, {
      playerPosition,
      pedestrians: this.trafficPedestrians,
      updateStride: GAME_CONFIG.traffic.updateStride
    });

    const interactionUpdate = this.interactionSystem.update(dt, {
      playerPosition,
      vehiclePosition: this.vehicleController.currentVehicle?.root.position ?? null,
      currentMode: this.modeRef.current,
      interactPressed: wantsWorldInteract,
      saveGame: this.saveGame
    });
    if (interactionUpdate?.toast) {
      this.ui.showToast(interactionUpdate.toast);
      this.audioSystem.playUiBlip();
    } else if (wantsWorldInteract) {
      this.ui.showToast('No interaction in range.');
    }
    if (interactionUpdate?.interaction?.type === 'travel') {
      this.cityManager.travelTo(interactionUpdate.interaction.destination, this.playerController.position);
      return;
    }
    this.ui.setInteractionPrompt(this.interactionSystem.getPrompt());

    this.timeOfDaySystem.setReferencePosition(playerPosition);
    this.timeState = this.timeOfDaySystem.update(dt);
    const clock = toClock(this.timeState.minutes);
    this.ui.setTime(clock.hours, clock.minutes);
    this.ui.setPhase(this.timeState.phase);

    const missionUpdate = this.missionSystem.update(dt, {
      playerPosition,
      currentMode: this.modeRef.current,
      vehiclePosition: this.vehicleController.currentVehicle?.root.position ?? null,
      playerYaw: this.playerController.actor.root.rotation.y,
      attackPressed: meleePressed,
      interaction: interactionUpdate?.interaction ?? null,
      timeOfDay: this.timeState,
      wantedLevel: this.wantedSystem.level
    });
    if (missionUpdate) {
      if (missionUpdate.objective) this.ui.setObjective(missionUpdate.objective);
      if (missionUpdate.toast) this.ui.showToast(missionUpdate.toast);
      if (missionUpdate.toast) {
        this.audioSystem.playMissionStinger();
      }
    }

    const hud = this.missionSystem.getHudState();
    this.ui.setMissionTitle(hud.chapterTitle);
    this.ui.setChapterStep(`Chapter ${this.cityDefinition.chapter} - Step ${Math.min(5, hud.chapter)}/5`);
    this.ui.setPhoneMessage(this.missionSystem.getStoryFeed());
    this.ui.setHealth(hud.health, GAME_CONFIG.combat.playerMaxHealth);
    this.ui.setArmor(hud.armor, GAME_CONFIG.combat.playerMaxArmor);
    this.ui.setBuff(hud.buffActive ? `Buff: Nightstick/Taser ${Math.ceil(hud.buffSeconds)}s` : 'Buff: None');
    const weaponState = this.weaponSystem.getState();
    this.ui.setWeapon(weaponState);
    this.ui.setAiming(this.input.aimHeld && !this.vehicleController.currentVehicle);
    const wantedBeforePolice = this.wantedSystem.getState();
    this.policeState = this.policeSystem.update(dt, {
      wantedLevel: wantedBeforePolice.level,
      playerPosition,
      damagePlayer: (amount) => this.missionSystem.damagePlayer(amount)
    });
    const wantedState = this.wantedSystem.update(dt, this.policeState.canSeePlayer);
    this.ui.setWanted(wantedState.level);

    const playerSpeed = this.vehicleController.currentVehicle
      ? Math.abs(this.vehicleController.currentVehicle.speed)
      : this.playerController.actor.velocity.length();
    this.ui.setSpeed(playerSpeed * 6);
    this.ui.setMode(this.vehicleController.currentVehicle ? 'Driving' : 'On Foot');
    this.ui.setMoney(this.saveGame.state.economy.money);
    this.ui.setEntitlement(this.entitlementSystem.getSummary());
    this.audioSystem.updateEngine(this.vehicleController.currentVehicle?.speed ?? 0, Boolean(this.vehicleController.currentVehicle));

    this.minimapTimer += dt;
    if (this.minimapTimer >= (1 / GAME_CONFIG.minimap.refreshHz)) {
      this.mapIcons.length = 0;

      for (const vehicle of this.vehicleController.vehicles) {
        if (vehicle.root.position.distanceToSquared(playerPosition) > 115 * 115) continue;
        this.mapIcons.push({
          id: `parked_${vehicle.assetId}_${vehicle.root.id}`,
          type: 'vehicle',
          worldPos: vehicle.root.position,
          priority: 3,
          visible: true
        });
      }

      const trafficCars = this.trafficSystem.getCars();
      for (let index = 0; index < trafficCars.length; index += 1) {
        const car = trafficCars[index];
        if (car.model.position.distanceToSquared(playerPosition) > 125 * 125) continue;
        this.mapIcons.push({
          id: `traffic_${index}`,
          type: 'vehicle',
          worldPos: car.model.position,
          priority: 2,
          visible: true
        });
      }

      this.mapIcons.push(...this.missionSystem.getMapIcons());
      this.mapIcons.push(...this.policeSystem.getMapIcons());
      if (this.routeState.destination && this.routeState.localLanePath.length) {
        this.mapIcons.push({
          id: 'custom_waypoint',
          type: 'checkpoint',
          worldPos: this.routeState.localLanePath[this.routeState.localLanePath.length - 1],
          priority: 12,
          visible: true
        });
      }
      this.minimapSystem.update({
        playerPosition,
        playerYaw: this.playerController.actor.root.rotation.y,
        icons: this.mapIcons,
        phase: this.timeState.phase,
        roadPolylines: MAP_DEFINITIONS[this.cityDefinition.id].roadPolylines,
        routePath: this.routeState.localLanePath
      });
      this.worldMapSystem.update({ playerPosition, icons: this.mapIcons });
      this.minimapTimer = 0;
    }

    this.persistenceTimer += dt;
    if (this.persistenceTimer >= 1) {
      this.saveGame.setPlayerSnapshot(this.playerController.position, this.modeRef.current);
      this.saveGame.state.inventory = { weapons: this.weaponSystem.getState() };
      this.saveGame.state.wanted = this.wantedSystem.getState();
      this.saveGame.save();
      this.persistenceTimer = 0;
    }

    this.eventTimer += dt;
    if (this.eventTimer >= 0.5) {
      this.eventLog.record('player_snapshot', {
        mode: this.modeRef.current,
        x: Number(this.playerController.position.x.toFixed(2)),
        z: Number(this.playerController.position.z.toFixed(2)),
        driving: Boolean(this.vehicleController.currentVehicle)
      });
      this.eventTimer = 0;
    }

    if (this.debugEnabled) {
      const position = this.playerController.position;
      const trafficSummary = this.trafficSystem.getDebugSummary();
      const lightSummary = this.trafficLightSystem.getDebugSummary();
      const cameraDebug = this.cameraController.getDebugInfo();
      const collisionStats = this.collisionSystem.getStatsByLayer();
      this.ui.setDebug(true, [
        `Mode: ${this.modeRef.current}`,
        `Mission: ${this.missionSystem.currentMission?.id ?? 'complete'}`,
        `Player: ${position.x.toFixed(1)}, ${position.z.toFixed(1)}`,
        `Camera Hit: ${cameraDebug.hit ? 'yes' : 'no'} / ${cameraDebug.distance.toFixed(1)}m`,
        `Phase: ${this.timeState.phase}`,
        `Assets: ${this.assetManager.loadedCount}`,
        `Colliders: ${JSON.stringify(collisionStats)}`,
        `Parked Vehicles: ${this.vehicleController.vehicles.length}`,
        `Traffic Cars: ${trafficSummary.total}`,
        `Stopped Light: ${trafficSummary.stoppedLight}`,
        `Stopped Vehicle: ${trafficSummary.stoppedVehicle}`,
        `Stopped Pedestrian: ${trafficSummary.stoppedPedestrian}`,
        `Traffic Avg Speed: ${trafficSummary.averageSpeed.toFixed(1)}`,
        `Pedestrians: ${this.pedestrianSystem.pedestrians.length}`,
        `Lights G/Y/R: ${lightSummary.green}/${lightSummary.yellow}/${lightSummary.red}`,
        `Streetlights Active: ${this.timeState.activeStreetLights ?? 0}`,
        `HP/Armor: ${hud.health}/${hud.armor}`,
        `Police Units/Roadblocks: ${this.policeState.units}/${this.policeState.roadblocks}`,
        `Wanted Heat: ${wantedState.heat.toFixed(1)}`,
        `Money: $${this.saveGame.state.economy.money}`
      ].join('\n'));
    } else {
      this.ui.setDebug(false, '');
    }
  }

  #togglePause() {
    if (this.worldMapSystem?.isOpen) {
      this.worldMapSystem.close();
      return;
    }
    this.isPaused = !this.isPaused;
    this.ui.setPaused(this.isPaused);
  }

  #handleResize() {
    this.camera.aspect = window.innerWidth / window.innerHeight;
    this.camera.updateProjectionMatrix();
    this.renderer.setSize(window.innerWidth, window.innerHeight);
    this.renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, GAME_CONFIG.render.pixelRatioMax));
  }
}
