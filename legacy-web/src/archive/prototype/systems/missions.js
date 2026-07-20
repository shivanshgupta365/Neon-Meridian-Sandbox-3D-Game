import { GameConfig, GameMode } from '../config.js';

export function resetMissionState(state) {
  state.playerHealth = GameConfig.mission.playerMaxHealth;
  state.missionKills = 0;
}

export function updateMissionClockUI(state, ui) {
  const cityHours = (state.dayTimer * 24 + 6) % 24;
  const hour = Math.floor(cityHours);
  const minute = Math.floor((cityHours - hour) * 60);
  ui.updateClock(hour, minute);
}

export function maybeTriggerMission(state, ui) {
  const player = state.actors.player;
  if (!player || !state.world.yellowRing || !state.ringActive) return false;
  if (state.mode !== GameMode.FREE_ROAM) return false;

  const d = player.object.position.distanceTo(state.world.yellowRing.position);
  if (d > GameConfig.mission.ringRadius) return false;

  state.mode = GameMode.CUTSCENE;
  state.cutsceneTime = 0;
  state.cutsceneCommitted = false;
  ui.setMode(GameMode.CUTSCENE);
  ui.setCutscene(true);
  ui.setMissionHUD(false);
  ui.setObjective('Cutscene: Black Rats takeover briefing');
  return true;
}

export function updateCutscene({ state, dt, ui, onStartMission }) {
  if (state.mode !== GameMode.CUTSCENE) return;
  state.cutsceneTime += dt;
  if (!state.cutsceneCommitted && state.cutsceneTime >= GameConfig.mission.cutsceneSeconds) {
    state.cutsceneCommitted = true;
    onStartMission();
  }
}

export function startMission({ state, ui, spawnEnemies }) {
  if (state.mode === GameMode.MISSION) return;
  resetMissionState(state);
  state.mode = GameMode.MISSION;
  state.ringActive = false;
  state.cutsceneCommitted = false;
  if (state.world.yellowRing) state.world.yellowRing.visible = false;
  ui.setMode(GameMode.MISSION);
  ui.setCutscene(false);
  ui.setMissionHUD(true);
  ui.updateHealth(state.playerHealth);
  ui.updateKills(state.missionKills, GameConfig.mission.enemyCount);
  ui.setObjective('Mission: Defeat all Black Rats in the park');
  spawnEnemies();
}

export function handleMissionDamage({ state, ui, amount, onLose }) {
  state.playerHealth = Math.max(0, state.playerHealth - amount);
  ui.updateHealth(state.playerHealth);
  if (state.playerHealth <= 0) onLose();
}

export function handleMissionPunchResult({ state, ui, kills, onWin }) {
  if (!kills) return;
  state.missionKills += kills;
  ui.updateKills(state.missionKills, GameConfig.mission.enemyCount);
  if (state.missionKills >= GameConfig.mission.enemyCount) onWin();
}

export function missionLose({ state, ui }) {
  state.mode = GameMode.FAIL;
  state.cutsceneCommitted = false;
  state.mode = GameMode.FREE_ROAM;
  state.ringActive = !state.ringHiddenPermanently;
  if (state.world.yellowRing) state.world.yellowRing.visible = state.ringActive;
  state.playerHealth = GameConfig.mission.playerMaxHealth;
  state.missionKills = 0;
  ui.setMode(GameMode.FREE_ROAM);
  ui.setCutscene(false);
  ui.setMissionHUD(false);
  ui.updateHealth(state.playerHealth);
  ui.updateKills(state.missionKills, GameConfig.mission.enemyCount);
  ui.setObjective('Objective: Re-enter the yellow ring to retry mission');
  ui.broadcast('YOU LOST', 2400);
}

export function missionWin({ state, ui }) {
  state.mode = GameMode.WIN;
  state.cutsceneCommitted = false;
  state.mode = GameMode.FREE_ROAM;
  state.ringActive = false;
  state.ringHiddenPermanently = true;
  if (state.world.yellowRing) state.world.yellowRing.visible = false;
  ui.setMode(GameMode.FREE_ROAM);
  ui.setCutscene(false);
  ui.setMissionHUD(false);
  ui.setObjective('District secured. Continue free roam.');
  ui.broadcast('YOU WON', 2600);
}
