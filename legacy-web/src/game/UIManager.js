export class UIManager {
  constructor() {
    this.loadingOverlay = document.getElementById('loading-overlay');
    this.loadingText = document.getElementById('loading-text');
    this.pauseOverlay = document.getElementById('pause-overlay');
    this.errorLog = document.getElementById('error-log');
    this.objectiveText = document.getElementById('objective-text');
    this.modeText = document.getElementById('mode-text');
    this.speedText = document.getElementById('speed-text');
    this.missionTitleText = document.getElementById('mission-title-text');
    this.chapterStepText = document.getElementById('chapter-step-text');
    this.moneyText = document.getElementById('money-text');
    this.phaseText = document.getElementById('phase-text');
    this.buffText = document.getElementById('buff-text');
    this.cityText = document.getElementById('city-text');
    this.weaponText = document.getElementById('weapon-text');
    this.ammoText = document.getElementById('ammo-text');
    this.wantedText = document.getElementById('wanted-text');
    this.crosshair = document.getElementById('crosshair');
    this.healthFill = document.getElementById('health-fill');
    this.armorFill = document.getElementById('armor-fill');
    this.minimapCanvas = document.getElementById('minimap-canvas');
    this.entitlementText = document.getElementById('entitlement-text');
    this.phonePanel = document.getElementById('phone-panel');
    this.phoneText = document.getElementById('phone-text');
    this.interactionPanel = document.getElementById('interaction-panel');
    this.interactionText = document.getElementById('interaction-text');
    this.timeText = document.getElementById('time-text');
    this.fpsText = document.getElementById('fps-text');
    this.debugPanel = document.getElementById('debug-panel');
    this.debugText = document.getElementById('debug-text');
    this.missionToast = document.getElementById('mission-toast');
    this.toastTimer = 0;
  }

  setLoading(visible, text = '') {
    this.loadingOverlay.classList.toggle('visible', visible);
    if (text) this.loadingText.textContent = text;
  }

  setPaused(visible) {
    this.pauseOverlay.classList.toggle('visible', visible);
  }

  setError(error) {
    this.errorLog.style.display = 'block';
    this.errorLog.textContent = error?.stack || String(error);
    this.setLoading(false);
  }

  clearError() {
    this.errorLog.style.display = 'none';
    this.errorLog.textContent = '';
  }

  setObjective(text) {
    this.objectiveText.textContent = text;
  }

  setMissionTitle(text) {
    if (this.missionTitleText) this.missionTitleText.textContent = `Story: ${text}`;
  }

  setChapterStep(text) {
    if (this.chapterStepText) this.chapterStepText.textContent = text;
  }

  setMoney(amount) {
    if (this.moneyText) this.moneyText.textContent = `Money: $${Math.max(0, Math.round(amount))}`;
  }

  setPhase(text) {
    if (this.phaseText) this.phaseText.textContent = `Phase: ${text}`;
  }

  setBuff(text) {
    if (this.buffText) this.buffText.textContent = text;
  }

  setCity(text) {
    if (this.cityText) this.cityText.textContent = text;
  }

  setWeapon(state) {
    if (this.weaponText) this.weaponText.textContent = state.reloading ? `${state.label} - Reloading` : state.label;
    if (this.ammoText) this.ammoText.textContent = `${state.magazine} / ${state.reserve}`;
  }

  setWanted(level) {
    if (!this.wantedText) return;
    this.wantedText.textContent = level > 0 ? `${'★'.repeat(level)}${'☆'.repeat(5 - level)}` : 'No Heat';
    this.wantedText.classList.toggle('active', level > 0);
  }

  setAiming(active) {
    if (this.crosshair) this.crosshair.classList.toggle('visible', active);
  }

  setHealth(value, maxValue = 100) {
    if (!this.healthFill) return;
    const ratio = maxValue > 0 ? Math.max(0, Math.min(1, value / maxValue)) : 0;
    this.healthFill.style.width = `${ratio * 100}%`;
  }

  setArmor(value, maxValue = 100) {
    if (!this.armorFill) return;
    const ratio = maxValue > 0 ? Math.max(0, Math.min(1, value / maxValue)) : 0;
    this.armorFill.style.width = `${ratio * 100}%`;
  }

  setEntitlement(text) {
    if (this.entitlementText) this.entitlementText.textContent = text;
  }

  setPhoneMessage(text) {
    if (!this.phonePanel || !this.phoneText) return;
    this.phoneText.textContent = text;
    this.phonePanel.classList.toggle('hidden', !text);
  }

  setInteractionPrompt(text) {
    if (!this.interactionPanel || !this.interactionText) return;
    this.interactionText.textContent = text;
    this.interactionPanel.classList.toggle('hidden', !text);
  }

  setMode(text) {
    this.modeText.textContent = `Mode: ${text}`;
  }

  setSpeed(speed) {
    this.speedText.textContent = `Speed: ${Math.round(speed)}`;
  }

  setTime(hours, minutes) {
    this.timeText.textContent = `${String(hours).padStart(2, '0')}:${String(minutes).padStart(2, '0')}`;
  }

  setFps(fps) {
    this.fpsText.textContent = `FPS: ${fps}`;
  }

  setDebug(visible, text) {
    this.debugPanel.classList.toggle('hidden', !visible);
    this.debugText.textContent = text;
  }

  showToast(text) {
    this.missionToast.textContent = text;
    this.missionToast.classList.add('visible');
    this.toastTimer = 2;
  }

  getMinimapCanvas() {
    return this.minimapCanvas;
  }

  update(dt) {
    if (this.toastTimer <= 0) return;
    this.toastTimer -= dt;
    if (this.toastTimer <= 0) {
      this.missionToast.classList.remove('visible');
    }
  }
}
