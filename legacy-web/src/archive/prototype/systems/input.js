import { GameConfig } from '../config.js';

export function setupInput({ state, canvas, ui }) {
  const keys = state.keys;
  const pointerState = { x: 0, y: 0, hasLast: false };

  function clearMovementKeys() {
    const codes = [
      'KeyW', 'KeyA', 'KeyS', 'KeyD',
      'ArrowUp', 'ArrowDown', 'ArrowLeft', 'ArrowRight'
    ];
    for (const code of codes) keys[code] = false;
  }

  document.addEventListener('contextmenu', (e) => e.preventDefault());
  document.addEventListener('wheel', (e) => {
    e.preventDefault();
    const capped = Math.max(-10, Math.min(10, e.deltaY));
    const speed = e.ctrlKey ? 0.02 : 0.04;
    state.cameraDistance = Math.max(
      GameConfig.camera.minDistance,
      Math.min(GameConfig.camera.maxDistance, state.cameraDistance + capped * speed)
    );
  }, { passive: false });

  window.addEventListener('keydown', (e) => {
    if (
      e.code.startsWith('Arrow') ||
      e.code === 'KeyW' || e.code === 'KeyA' || e.code === 'KeyS' || e.code === 'KeyD' ||
      e.code === 'Space' || e.code === 'KeyE'
    ) e.preventDefault();

    keys[e.code] = true;

    if ((e.code === 'ShiftLeft' || e.code === 'ShiftRight') && !e.repeat) {
      state.sprint = !state.sprint;
      ui.updateSprint(state.sprint);
    }

    if (e.code === 'KeyE' && !e.repeat) {
      ui.bus.emit('toggleVehicle');
    }

    if ((e.code === 'Space' || e.code === 'Enter') && !e.repeat) {
      ui.bus.emit('playerPunch');
    }
  });

  window.addEventListener('keyup', (e) => {
    keys[e.code] = false;
  });

  window.addEventListener('blur', () => {
    clearMovementKeys();
    state.dragging = false;
    state.dragPointerId = null;
    pointerState.hasLast = false;
  });

  canvas.addEventListener('pointerdown', (e) => {
    canvas.focus();
    if (ui.isUIEventTarget(e.target)) return;
    state.dragging = true;
    state.dragPointerId = e.pointerId;
    pointerState.x = e.clientX;
    pointerState.y = e.clientY;
    pointerState.hasLast = true;
    canvas.setPointerCapture(e.pointerId);
  });

  canvas.addEventListener('pointerup', (e) => {
    if (state.dragPointerId === e.pointerId) {
      state.dragging = false;
      state.dragPointerId = null;
      pointerState.hasLast = false;
      if (canvas.hasPointerCapture(e.pointerId)) canvas.releasePointerCapture(e.pointerId);
    }
  });

  canvas.addEventListener('pointercancel', (e) => {
    if (state.dragPointerId === e.pointerId) {
      state.dragging = false;
      state.dragPointerId = null;
      pointerState.hasLast = false;
      if (canvas.hasPointerCapture(e.pointerId)) canvas.releasePointerCapture(e.pointerId);
    }
  });

  canvas.addEventListener('pointermove', (e) => {
    if (!state.dragging) return;
    const dx = Number.isFinite(e.movementX) && e.movementX !== 0
      ? e.movementX
      : pointerState.hasLast ? e.clientX - pointerState.x : 0;
    const dy = Number.isFinite(e.movementY) && e.movementY !== 0
      ? e.movementY
      : pointerState.hasLast ? e.clientY - pointerState.y : 0;

    pointerState.x = e.clientX;
    pointerState.y = e.clientY;
    pointerState.hasLast = true;

    state.cameraYaw -= dx * GameConfig.camera.rotateSpeed;
    state.cameraPitch -= dy * GameConfig.camera.pitchSpeed;
    state.cameraPitch = Math.max(GameConfig.camera.minPitch, Math.min(GameConfig.camera.maxPitch, state.cameraPitch));
  });
}

export function getMoveIntent(state) {
  let x = 0;
  let z = 0;
  if (state.keys.KeyW || state.keys.ArrowUp) z += 1;
  if (state.keys.KeyS || state.keys.ArrowDown) z -= 1;
  if (state.keys.KeyA || state.keys.ArrowLeft) x -= 1;
  if (state.keys.KeyD || state.keys.ArrowRight) x += 1;

  x += state.joystick.x;
  z += state.joystick.y;

  const len = Math.hypot(x, z) || 1;
  if (len > 1) {
    x /= len;
    z /= len;
  }
  return { x, z, active: Math.abs(x) > 0.0001 || Math.abs(z) > 0.0001 };
}
