import './styles.css';
import { Game } from './game/Game.js';

const game = new Game({
  root: document.getElementById('game-root')
});

if (import.meta.env.DEV) window.__JOHNNY_GAME__ = game;
game.start();
