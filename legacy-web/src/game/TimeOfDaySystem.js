import * as THREE from 'three';
import { GAME_CONFIG } from './config.js';

const PHASES = Object.freeze({
  DAY: 'Day',
  SUNSET: 'Sunset',
  NIGHT: 'Night',
  SUNRISE: 'Sunrise'
});

function lerpColor(a, b, t) {
  return a.clone().lerp(b, t);
}

function classifyPhase(minutes) {
  if (minutes >= 360 && minutes < 1020) return PHASES.DAY;
  if (minutes >= 1020 && minutes < 1200) return PHASES.SUNSET;
  if (minutes >= 1200 || minutes < 300) return PHASES.NIGHT;
  return PHASES.SUNRISE;
}

function solarLerp(minutes) {
  const dayStart = 360;
  const dayEnd = 1080;
  if (minutes < dayStart || minutes > dayEnd) return 0;
  const t = (minutes - dayStart) / (dayEnd - dayStart);
  return Math.sin(t * Math.PI);
}

export class TimeOfDaySystem {
  constructor(scene, hemisphereLight, sunLight, options = {}) {
    this.scene = scene;
    this.hemi = hemisphereLight;
    this.sun = sunLight;
    this.minutes = options.startMinutes ?? GAME_CONFIG.dayNight.startMinutes;
    this.minuteRate = options.minuteRate ?? GAME_CONFIG.dayNight.minuteRate;
    this.pointLights = [];
    this.referencePosition = new THREE.Vector3();
    this.streetLightDistance = options.streetLightDistance ?? GAME_CONFIG.dayNight.streetLightDistance;
    this.state = {
      minutes: this.minutes,
      phase: PHASES.DAY,
      sunIntensity: 2,
      ambientIntensity: 1.8,
      isNight: false,
      activeStreetLights: 0
    };
  }

  addStreetLight(position, color = 0xffe1a7) {
    const light = new THREE.PointLight(color, 0, 22, 2);
    light.position.copy(position);
    light.position.y += 4.2;
    this.scene.add(light);
    this.pointLights.push(light);
    return light;
  }

  setReferencePosition(position) {
    if (!position) return;
    this.referencePosition.copy(position);
  }

  update(dt) {
    this.minutes = (this.minutes + dt * this.minuteRate) % (24 * 60);
    const phase = classifyPhase(this.minutes);
    const solar = solarLerp(this.minutes);
    const isNight = phase === PHASES.NIGHT;

    const skyDay = new THREE.Color(0x7ca1bf);
    const skySunset = new THREE.Color(0xc48067);
    const skyNight = new THREE.Color(0x101a2b);
    const skySunrise = new THREE.Color(0xd39c72);

    let sky = skyDay;
    if (phase === PHASES.SUNSET) {
      sky = lerpColor(skyDay, skySunset, Math.min(1, (this.minutes - 1020) / 180));
    } else if (phase === PHASES.NIGHT) {
      const t = this.minutes >= 1200 ? Math.min(1, (this.minutes - 1200) / 120) : Math.min(1, this.minutes / 120);
      sky = lerpColor(skySunset, skyNight, t);
    } else if (phase === PHASES.SUNRISE) {
      sky = lerpColor(skyNight, skySunrise, Math.min(1, (this.minutes - 300) / 60));
    }

    this.scene.background = sky;
    if (this.scene.fog) this.scene.fog.color.copy(sky);

    this.sun.intensity = 0.25 + solar * 2.15;
    this.hemi.intensity = 0.42 + solar * 1.55;
    this.sun.position.set(48 * (0.35 + solar), 18 + solar * 58, 30);

    const streetIntensity = isNight ? 1.3 : (phase === PHASES.SUNSET || phase === PHASES.SUNRISE ? 0.45 : 0);
    let activeStreetLights = 0;
    const maxDistanceSq = this.streetLightDistance * this.streetLightDistance;
    for (const light of this.pointLights) {
      if (streetIntensity <= 0.001) {
        light.intensity = 0;
        continue;
      }
      const nearPlayer = light.position.distanceToSquared(this.referencePosition) <= maxDistanceSq;
      if (nearPlayer) {
        light.intensity = streetIntensity;
        activeStreetLights += 1;
      } else {
        light.intensity = 0;
      }
    }

    this.state = {
      minutes: this.minutes,
      phase,
      sunIntensity: this.sun.intensity,
      ambientIntensity: this.hemi.intensity,
      isNight,
      activeStreetLights
    };
    return this.state;
  }

  getState() {
    return this.state;
  }
}
