const ICON_COLORS = Object.freeze({
  player: '#7fd4ff',
  vehicle: '#ffffff',
  mission: '#ffd55f',
  checkpoint: '#66a7ff',
  enemy: '#ff6a6a',
  boss: '#ff2b2b',
  support: '#7eff8a',
  ally: '#8bf7ff'
});

function clamp(value, min, max) {
  return Math.min(max, Math.max(min, value));
}

export class MinimapSystem {
  constructor(canvas, { worldHalfSize, maxIcons = 40 }) {
    this.canvas = canvas;
    this.ctx = canvas.getContext('2d');
    this.worldHalfSize = worldHalfSize;
    this.maxIcons = maxIcons;
  }

  #worldToMap(origin, point, halfRange, center, radius) {
    const dx = point.x - origin.x;
    const dz = point.z - origin.z;
    const yaw = this.currentYaw ?? 0;
    const localX = ((-Math.cos(yaw) * dx) + (Math.sin(yaw) * dz)) / halfRange;
    const localForward = ((Math.sin(yaw) * dx) + (Math.cos(yaw) * dz)) / halfRange;
    const px = center + clamp(localX, -1, 1) * radius;
    const py = center - clamp(localForward, -1, 1) * radius;
    return { x: px, y: py };
  }

  update({ playerPosition, playerYaw, icons, phase, roadPolylines = [], routePath = [] }) {
    if (!this.ctx || !playerPosition) return;
    const ctx = this.ctx;
    const size = this.canvas.width;
    const center = size * 0.5;
    const radius = size * 0.45;
    const viewRange = this.worldHalfSize * 0.82;
    this.currentYaw = playerYaw;

    ctx.clearRect(0, 0, size, size);
    ctx.fillStyle = 'rgba(9, 16, 24, 0.92)';
    ctx.beginPath();
    ctx.arc(center, center, radius, 0, Math.PI * 2);
    ctx.fill();

    ctx.strokeStyle = 'rgba(255,255,255,0.16)';
    ctx.lineWidth = 1;
    ctx.beginPath();
    ctx.arc(center, center, radius, 0, Math.PI * 2);
    ctx.stroke();

    ctx.save();
    ctx.beginPath();
    ctx.arc(center, center, radius * 0.98, 0, Math.PI * 2);
    ctx.clip();
    ctx.strokeStyle = phase === 'Night' ? 'rgba(143,166,198,0.42)' : 'rgba(218,226,232,0.34)';
    ctx.lineWidth = 2.2;
    for (const road of roadPolylines) {
      ctx.beginPath();
      road.forEach((point, index) => {
        const pos = this.#worldToMap(playerPosition, point, viewRange, center, radius * 0.92);
        if (index === 0) ctx.moveTo(pos.x, pos.y); else ctx.lineTo(pos.x, pos.y);
      });
      ctx.stroke();
    }
    if (routePath.length > 1) {
      ctx.strokeStyle = '#ffd45f';
      ctx.lineWidth = 3;
      ctx.setLineDash([6, 5]);
      ctx.beginPath();
      routePath.forEach((point, index) => {
        const pos = this.#worldToMap(playerPosition, point, viewRange, center, radius * 0.92);
        if (index === 0) ctx.moveTo(pos.x, pos.y); else ctx.lineTo(pos.x, pos.y);
      });
      ctx.stroke();
      ctx.setLineDash([]);
    }

    const sortedIcons = icons
      .filter((icon) => icon.visible)
      .sort((a, b) => {
        const pDiff = (b.priority ?? 0) - (a.priority ?? 0);
        if (pDiff !== 0) return pDiff;
        const aDist = playerPosition.distanceToSquared(a.worldPos);
        const bDist = playerPosition.distanceToSquared(b.worldPos);
        return aDist - bDist;
      })
      .slice(0, this.maxIcons);

    for (const icon of sortedIcons) {
      if (!icon.visible) continue;
      const pos = this.#worldToMap(playerPosition, icon.worldPos, viewRange, center, radius * 0.92);
      ctx.fillStyle = icon.color ?? ICON_COLORS[icon.type] ?? '#ffffff';
      ctx.beginPath();
      ctx.arc(pos.x, pos.y, icon.type === 'boss' ? 4 : 3, 0, Math.PI * 2);
      ctx.fill();
    }
    ctx.restore();

    ctx.save();
    ctx.translate(center, center);
    ctx.fillStyle = ICON_COLORS.player;
    ctx.beginPath();
    ctx.moveTo(0, -7);
    ctx.lineTo(5, 5);
    ctx.lineTo(-5, 5);
    ctx.closePath();
    ctx.fill();
    ctx.restore();
  }
}
