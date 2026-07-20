import { GameMode } from '../config.js';

export function createUI(bus) {
  const el = {
    loading: document.getElementById('loading-overlay'),
    loadingText: document.getElementById('loading-text'),
    error: document.getElementById('error-log'),
    objective: document.getElementById('objective-chip'),
    clock: document.getElementById('clock-chip'),
    missionHUD: document.getElementById('mission-hud'),
    health: document.getElementById('health-bar'),
    kills: document.getElementById('kill-counter'),
    broadcast: document.getElementById('broadcast'),
    controls: document.getElementById('controls-layer'),
    sprintBtn: document.getElementById('sprint-btn'),
    carBtn: document.getElementById('car-btn'),
    punchBtn: document.getElementById('punch-btn'),
    cutscene: document.getElementById('cutscene'),
    skipCutscene: document.getElementById('skip-cutscene'),
    joystick: document.getElementById('joystick'),
    joystickStick: document.getElementById('joystick-stick')
  };

  const ui = {
    bus,
    setLoading(visible, text) {
      el.loading.style.display = visible ? 'flex' : 'none';
      if (text) el.loadingText.textContent = text;
    },
    setError(err) {
      el.error.style.display = 'block';
      el.error.textContent = err?.stack || String(err);
    },
    hideError() {
      el.error.style.display = 'none';
      el.error.textContent = '';
    },
    updateHealth(hp) {
      el.health.style.width = `${Math.max(0, Math.min(100, hp))}%`;
    },
    updateKills(k, total = 5) {
      el.kills.textContent = `Kills ${k}/${total}`;
    },
    updateClock(hour, minute) {
      el.clock.textContent = `Time ${String(hour).padStart(2, '0')}:${String(minute).padStart(2, '0')}`;
    },
    setMissionHUD(visible) {
      el.missionHUD.style.display = visible ? 'block' : 'none';
      el.punchBtn.style.display = visible ? 'block' : 'none';
    },
    setObjective(text) {
      el.objective.textContent = text;
    },
    setCarButton(mode) {
      if (mode === 'hidden') {
        el.carBtn.style.display = 'none';
      } else if (mode === 'enter') {
        el.carBtn.style.display = 'block';
        el.carBtn.textContent = 'Enter Car (E)';
      } else {
        el.carBtn.style.display = 'block';
        el.carBtn.textContent = 'Exit Car (E)';
      }
    },
    setCutscene(visible) {
      el.cutscene.style.display = visible ? 'flex' : 'none';
    },
    broadcast(text, ms = 2000) {
      el.broadcast.textContent = text;
      el.broadcast.style.opacity = '1';
      window.setTimeout(() => {
        el.broadcast.style.opacity = '0';
      }, ms);
    },
    updateSprint(active) {
      el.sprintBtn.textContent = active ? 'Mode: Sprint' : 'Mode: Walk';
    },
    setMode(mode) {
      const isCutscene = mode === GameMode.CUTSCENE;
      el.controls.classList.toggle('hidden-ui', isCutscene);
      el.objective.classList.toggle('hidden-ui', isCutscene);
      el.clock.classList.toggle('hidden-ui', isCutscene);
    },
    isUIEventTarget(target) {
      return target === el.sprintBtn || target === el.carBtn || target === el.punchBtn || target === el.skipCutscene || el.joystick.contains(target);
    }
  };

  el.sprintBtn.addEventListener('click', () => bus.emit('toggleSprint'));
  el.carBtn.addEventListener('click', () => bus.emit('toggleVehicle'));
  el.punchBtn.addEventListener('click', () => bus.emit('playerPunch'));
  el.skipCutscene.addEventListener('click', () => bus.emit('skipCutscene'));

  const joystick = { x: 0, y: 0, active: false };
  function applyStick(ev) {
    const r = el.joystick.getBoundingClientRect();
    const cx = r.left + r.width / 2;
    const cy = r.top + r.height / 2;
    const dx = ev.clientX - cx;
    const dy = ev.clientY - cy;
    const maxR = r.width * 0.35;
    const len = Math.hypot(dx, dy) || 1;
    const cl = Math.min(maxR, len);
    const nx = (dx / len) * cl;
    const ny = (dy / len) * cl;
    joystick.x = nx / maxR;
    joystick.y = -ny / maxR;
    el.joystickStick.style.transform = `translate(${nx}px, ${ny}px)`;
  }

  el.joystick.addEventListener('pointerdown', (e) => {
    e.preventDefault();
    joystick.active = true;
    el.joystick.setPointerCapture(e.pointerId);
    applyStick(e);
    bus.emit('joystick', { ...joystick });
  });

  el.joystick.addEventListener('pointermove', (e) => {
    if (!joystick.active) return;
    applyStick(e);
    bus.emit('joystick', { ...joystick });
  });

  function resetStick() {
    joystick.active = false;
    joystick.x = 0;
    joystick.y = 0;
    el.joystickStick.style.transform = 'translate(0px, 0px)';
    bus.emit('joystick', { ...joystick });
  }

  el.joystick.addEventListener('pointerup', resetStick);
  el.joystick.addEventListener('pointercancel', resetStick);

  return ui;
}
