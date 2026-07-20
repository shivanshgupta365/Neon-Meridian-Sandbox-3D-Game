export class InputManager {
  constructor(canvas, onPauseToggle) {
    this.canvas = canvas;
    this.onPauseToggle = onPauseToggle;
    this.keys = new Set();
    this.lookDelta = { x: 0, y: 0 };
    this.dragging = false;
    this.dragButton = -1;
    this.lastPointer = null;
    this.zoomDelta = 0;
    this.toggles = {
      debug: false,
      interact: false,
      enterExitVehicle: false,
      jumpAction: false,
      melee: false,
      reload: false,
      weapon1: false,
      weapon2: false,
      mapToggle: false
    };

    this.#bind();
  }

  consumeLookDelta() {
    const delta = { ...this.lookDelta };
    this.lookDelta.x = 0;
    this.lookDelta.y = 0;
    return delta;
  }

  consumeZoomDelta() {
    const delta = this.zoomDelta;
    this.zoomDelta = 0;
    return delta;
  }

  consumeToggle(name) {
    const active = this.toggles[name];
    this.toggles[name] = false;
    return active;
  }

  get move() {
    let x = 0;
    let z = 0;
    if (this.keys.has('KeyA') || this.keys.has('ArrowLeft')) x -= 1;
    if (this.keys.has('KeyD') || this.keys.has('ArrowRight')) x += 1;
    if (this.keys.has('KeyW') || this.keys.has('ArrowUp')) z += 1;
    if (this.keys.has('KeyS') || this.keys.has('ArrowDown')) z -= 1;
    return { x, z };
  }

  get runHeld() {
    return this.keys.has('ShiftLeft') || this.keys.has('ShiftRight');
  }

  get aimHeld() {
    return this.keys.has('MouseRight');
  }

  get fireHeld() {
    return this.keys.has('MouseLeft');
  }

  get handbrakeHeld() {
    return this.keys.has('Space');
  }

  #bind() {
    document.addEventListener('contextmenu', (event) => event.preventDefault());
    document.addEventListener('wheel', (event) => {
      event.preventDefault();
      const capped = Math.max(-10, Math.min(10, event.deltaY));
      this.zoomDelta += capped * (event.ctrlKey ? 0.02 : 0.045);
    }, { passive: false });

    window.addEventListener('keydown', (event) => {
      if (['Space', 'KeyW', 'KeyA', 'KeyS', 'KeyD', 'KeyE', 'KeyF', 'KeyM', 'KeyQ', 'KeyR', 'Digit1', 'Digit2'].includes(event.code) || event.code.startsWith('Arrow')) {
        event.preventDefault();
      }
      this.keys.add(event.code);
      if (event.code === 'Backquote' && !event.repeat) this.toggles.debug = true;
      if (event.code === 'KeyE' && !event.repeat) this.toggles.enterExitVehicle = true;
      if (event.code === 'KeyF' && !event.repeat) this.toggles.interact = true;
      if (event.code === 'Space' && !event.repeat) this.toggles.jumpAction = true;
      if (event.code === 'KeyQ' && !event.repeat) this.toggles.melee = true;
      if (event.code === 'KeyR' && !event.repeat) this.toggles.reload = true;
      if (event.code === 'Digit1' && !event.repeat) this.toggles.weapon1 = true;
      if (event.code === 'Digit2' && !event.repeat) this.toggles.weapon2 = true;
      if (event.code === 'KeyM' && !event.repeat) this.toggles.mapToggle = true;
      if (event.code === 'Escape' && !event.repeat && this.onPauseToggle) this.onPauseToggle();
    });

    window.addEventListener('keyup', (event) => {
      this.keys.delete(event.code);
    });

    window.addEventListener('blur', () => {
      this.keys.clear();
      this.dragging = false;
      this.dragButton = -1;
      this.lastPointer = null;
      this.keys.delete('MouseLeft');
      this.keys.delete('MouseRight');
    });

    this.canvas.addEventListener('pointerdown', (event) => {
      this.dragging = true;
      this.dragButton = event.button;
      if (event.button === 0) this.keys.add('MouseLeft');
      if (event.button === 2) this.keys.add('MouseRight');
      this.lastPointer = { x: event.clientX, y: event.clientY };
      this.canvas.setPointerCapture(event.pointerId);
    });

    this.canvas.addEventListener('pointerup', (event) => {
      if (event.button === 0) this.keys.delete('MouseLeft');
      if (event.button === 2) this.keys.delete('MouseRight');
      this.dragging = false;
      this.dragButton = -1;
      this.lastPointer = null;
      if (this.canvas.hasPointerCapture(event.pointerId)) {
        this.canvas.releasePointerCapture(event.pointerId);
      }
    });

    this.canvas.addEventListener('pointercancel', (event) => {
      this.dragging = false;
      this.dragButton = -1;
      this.lastPointer = null;
      this.keys.delete('MouseLeft');
      this.keys.delete('MouseRight');
      if (this.canvas.hasPointerCapture(event.pointerId)) {
        this.canvas.releasePointerCapture(event.pointerId);
      }
    });

    this.canvas.addEventListener('pointermove', (event) => {
      if (!this.dragging || !this.lastPointer) return;
      const dx = event.clientX - this.lastPointer.x;
      const dy = event.clientY - this.lastPointer.y;
      this.lastPointer = { x: event.clientX, y: event.clientY };
      this.lookDelta.x += dx;
      this.lookDelta.y += dy;
    });
  }
}
