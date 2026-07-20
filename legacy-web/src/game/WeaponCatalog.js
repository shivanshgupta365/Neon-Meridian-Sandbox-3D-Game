export const WEAPON_SPECS = Object.freeze({
  pistol: Object.freeze({
    id: 'pistol',
    label: 'Blaster A',
    assetId: 'weapon-blaster-a',
    damage: 34,
    fireMode: 'semi',
    range: 68,
    magazineSize: 12,
    reserveAmmo: 72,
    fireInterval: 0.27,
    spread: 0.006,
    reloadDuration: 1.15,
    modelScale: 1,
    handPosition: [0.02, 0.02, 0.08],
    handRotation: [0, Math.PI, -Math.PI * 0.5]
  }),
  repeater: Object.freeze({
    id: 'repeater',
    label: 'Repeater P',
    assetId: 'weapon-blaster-p',
    damage: 15,
    fireMode: 'auto',
    range: 82,
    magazineSize: 30,
    reserveAmmo: 150,
    fireInterval: 0.095,
    spread: 0.014,
    reloadDuration: 1.55,
    modelScale: 1,
    handPosition: [0.01, 0.02, 0.08],
    handRotation: [0, Math.PI, -Math.PI * 0.5]
  })
});

export const DEFAULT_WEAPON_STATE = Object.freeze({
  equipped: 'pistol',
  magazines: { pistol: 12, repeater: 30 },
  reserves: { pistol: 72, repeater: 150 }
});
