import * as THREE from 'three';
import { MAP_DEFINITIONS, REGIONAL_LINKS } from './MapDefinitions.js';

const DISTRICT_COLORS = Object.freeze({
  SUB: '#74936e', PARK: '#4f9c68', RETRO: '#65717d', COMM: '#75818c', MIX: '#687982', MOD: '#566879', MISSION: '#8a7953'
});

const ICON_COLORS = Object.freeze({
  mission: '#ffd45f', shop: '#8ee56f', garage: '#5fd8ff', police: '#72a8ff', activity: '#ff9c62', park: '#73df8d', travel: '#d88cff'
});

export class WorldMapSystem {
  constructor({ overlay, canvas, currentCityId, onOpenChange, onWaypoint }) {
    this.overlay = overlay;
    this.canvas = canvas;
    this.ctx = canvas.getContext('2d');
    this.currentCityId = currentCityId;
    this.onOpenChange = onOpenChange;
    this.onWaypoint = onWaypoint;
    this.state = { open: false, zoom: 1, pan: { x: 0, y: 0 }, selectedCityId: currentCityId, waypoint: null, filters: {} };
    this.dynamicIcons = [];
    this.playerPosition = new THREE.Vector3();
    this.dragStart = null;
    this.pointerDown = null;
    this.#bind();
    this.draw();
  }

  #bind() {
    this.canvas.addEventListener('wheel', (event) => {
      event.preventDefault();
      const delta = Math.max(-10, Math.min(10, event.deltaY));
      this.state.zoom = THREE.MathUtils.clamp(this.state.zoom - delta * 0.025, 0.7, 3);
      this.draw();
    }, { passive: false });
    this.canvas.addEventListener('pointerdown', (event) => {
      this.canvas.setPointerCapture(event.pointerId);
      this.dragStart = { x: event.clientX, y: event.clientY, panX: this.state.pan.x, panY: this.state.pan.y };
      this.pointerDown = { x: event.clientX, y: event.clientY };
    });
    this.canvas.addEventListener('pointermove', (event) => {
      if (!this.dragStart) return;
      this.state.pan.x = this.dragStart.panX + (event.clientX - this.dragStart.x) / this.state.zoom;
      this.state.pan.y = this.dragStart.panY + (event.clientY - this.dragStart.y) / this.state.zoom;
      this.draw();
    });
    this.canvas.addEventListener('pointerup', (event) => {
      if (this.pointerDown && Math.hypot(event.clientX - this.pointerDown.x, event.clientY - this.pointerDown.y) < 6) {
        this.#setWaypointFromScreen(event.offsetX, event.offsetY);
      }
      this.dragStart = null;
      this.pointerDown = null;
      if (this.canvas.hasPointerCapture(event.pointerId)) this.canvas.releasePointerCapture(event.pointerId);
    });
    document.getElementById('map-close')?.addEventListener('click', () => this.close());
    document.getElementById('map-reset')?.addEventListener('click', () => {
      this.state.zoom = 1;
      this.state.pan = { x: 0, y: 0 };
      this.draw();
    });
  }

  get isOpen() { return this.state.open; }

  toggle() { this.state.open ? this.close() : this.open(); }
  open() {
    this.state.open = true;
    this.overlay.classList.add('visible');
    this.onOpenChange?.(true);
    this.draw();
  }
  close() {
    this.state.open = false;
    this.overlay.classList.remove('visible');
    this.onOpenChange?.(false);
  }

  update({ playerPosition, icons }) {
    this.playerPosition.copy(playerPosition);
    this.dynamicIcons = icons;
    if (this.state.open) this.draw();
  }

  #resize() {
    const dpr = Math.min(window.devicePixelRatio || 1, 1.5);
    const width = Math.max(640, this.canvas.clientWidth);
    const height = Math.max(420, this.canvas.clientHeight);
    if (this.canvas.width !== Math.round(width * dpr) || this.canvas.height !== Math.round(height * dpr)) {
      this.canvas.width = Math.round(width * dpr);
      this.canvas.height = Math.round(height * dpr);
    }
    this.ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    return { width, height };
  }

  #toScreen(cityId, localPosition, size) {
    const city = MAP_DEFINITIONS[cityId];
    const scale = 0.72;
    return {
      x: size.width * 0.5 + (city.regionalPosition.x + localPosition.x * scale + this.state.pan.x) * this.state.zoom,
      y: size.height * 0.5 + (city.regionalPosition.z + localPosition.z * scale + this.state.pan.y) * this.state.zoom
    };
  }

  #regionalToScreen(position, size) {
    return {
      x: size.width * 0.5 + (position.x + this.state.pan.x) * this.state.zoom,
      y: size.height * 0.5 + (position.z + this.state.pan.y) * this.state.zoom
    };
  }

  #setWaypointFromScreen(x, y) {
    const size = { width: this.canvas.clientWidth, height: this.canvas.clientHeight };
    let selected = null;
    let selectedDistance = Infinity;
    for (const city of Object.values(MAP_DEFINITIONS)) {
      const center = this.#regionalToScreen(city.regionalPosition, size);
      const distance = Math.hypot(x - center.x, y - center.y);
      if (distance < selectedDistance && distance < 105 * this.state.zoom) {
        selected = city;
        selectedDistance = distance;
      }
    }
    if (!selected) return;
    const regionalX = (x - size.width * 0.5) / this.state.zoom - this.state.pan.x;
    const regionalZ = (y - size.height * 0.5) / this.state.zoom - this.state.pan.y;
    const local = new THREE.Vector3(
      THREE.MathUtils.clamp((regionalX - selected.regionalPosition.x) / 0.72, -79, 79),
      0,
      THREE.MathUtils.clamp((regionalZ - selected.regionalPosition.z) / 0.72, -79, 79)
    );
    this.state.selectedCityId = selected.id;
    this.state.waypoint = { cityId: selected.id, position: local };
    this.onWaypoint?.(selected.id, local);
    this.draw();
  }

  draw() {
    if (!this.ctx) return;
    const size = this.#resize();
    const ctx = this.ctx;
    ctx.clearRect(0, 0, size.width, size.height);
    const gradient = ctx.createLinearGradient(0, 0, 0, size.height);
    gradient.addColorStop(0, '#0b1c28');
    gradient.addColorStop(1, '#071017');
    ctx.fillStyle = gradient;
    ctx.fillRect(0, 0, size.width, size.height);

    ctx.lineWidth = 7 * this.state.zoom;
    ctx.strokeStyle = '#354d5b';
    for (const [fromId, toId] of REGIONAL_LINKS) {
      const from = this.#regionalToScreen(MAP_DEFINITIONS[fromId].regionalPosition, size);
      const to = this.#regionalToScreen(MAP_DEFINITIONS[toId].regionalPosition, size);
      ctx.beginPath(); ctx.moveTo(from.x, from.y); ctx.lineTo(to.x, to.y); ctx.stroke();
    }

    for (const city of Object.values(MAP_DEFINITIONS)) {
      const center = this.#regionalToScreen(city.regionalPosition, size);
      const half = 75 * this.state.zoom;
      ctx.fillStyle = city.id === this.currentCityId ? '#263e46' : '#1b303a';
      ctx.strokeStyle = city.id === this.state.selectedCityId ? '#ffd45f' : '#4c6c79';
      ctx.lineWidth = city.id === this.state.selectedCityId ? 3 : 1.5;
      ctx.beginPath(); ctx.roundRect(center.x - half, center.y - half, half * 2, half * 2, 13); ctx.fill(); ctx.stroke();

      for (const district of city.districts) {
        const pos = this.#toScreen(city.id, district.center, size);
        const districtSize = 11.5 * this.state.zoom;
        ctx.fillStyle = DISTRICT_COLORS[district.type] ?? '#68747c';
        ctx.globalAlpha = 0.7;
        ctx.fillRect(pos.x - districtSize * 0.5, pos.y - districtSize * 0.5, districtSize, districtSize);
      }
      ctx.globalAlpha = 1;
      ctx.strokeStyle = '#b6c3c8';
      ctx.lineWidth = Math.max(1, 2.2 * this.state.zoom);
      for (const road of city.roadPolylines) {
        ctx.beginPath();
        road.forEach((point, index) => {
          const pos = this.#toScreen(city.id, point, size);
          if (index === 0) ctx.moveTo(pos.x, pos.y); else ctx.lineTo(pos.x, pos.y);
        });
        ctx.stroke();
      }
      for (const landmark of city.landmarks) {
        const pos = this.#toScreen(city.id, landmark.position, size);
        ctx.fillStyle = ICON_COLORS[landmark.type] ?? '#fff';
        ctx.beginPath(); ctx.arc(pos.x, pos.y, Math.max(3, 4 * this.state.zoom), 0, Math.PI * 2); ctx.fill();
      }
      for (const link of city.travelLinks) {
        const pos = this.#toScreen(city.id, link.position, size);
        ctx.fillStyle = ICON_COLORS.travel;
        ctx.fillRect(pos.x - 4, pos.y - 4, 8, 8);
      }
      ctx.fillStyle = '#eff8fb';
      ctx.font = `700 ${Math.max(12, 14 * this.state.zoom)}px Trebuchet MS`;
      ctx.textAlign = 'center';
      ctx.fillText(city.name.toUpperCase(), center.x, center.y - half - 10);
    }

    const player = this.#toScreen(this.currentCityId, this.playerPosition, size);
    ctx.fillStyle = '#78d8ff';
    ctx.beginPath(); ctx.arc(player.x, player.y, 5, 0, Math.PI * 2); ctx.fill();

    for (const icon of this.dynamicIcons) {
      if (!icon.visible || !icon.worldPos) continue;
      const pos = this.#toScreen(this.currentCityId, icon.worldPos, size);
      ctx.fillStyle = ICON_COLORS[icon.type] ?? (icon.type === 'enemy' || icon.type === 'boss' ? '#ff6363' : '#ffffff');
      ctx.beginPath(); ctx.arc(pos.x, pos.y, icon.type === 'boss' ? 5 : 3, 0, Math.PI * 2); ctx.fill();
    }
    if (this.state.waypoint) {
      const waypoint = this.#toScreen(this.state.waypoint.cityId, this.state.waypoint.position, size);
      ctx.strokeStyle = '#ffd45f';
      ctx.lineWidth = 2;
      ctx.beginPath(); ctx.arc(waypoint.x, waypoint.y, 8, 0, Math.PI * 2); ctx.stroke();
      ctx.beginPath(); ctx.moveTo(waypoint.x - 11, waypoint.y); ctx.lineTo(waypoint.x + 11, waypoint.y); ctx.moveTo(waypoint.x, waypoint.y - 11); ctx.lineTo(waypoint.x, waypoint.y + 11); ctx.stroke();
    }
  }
}
