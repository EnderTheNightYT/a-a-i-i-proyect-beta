/** Isolated class rules; latest refinement caps override the original draft. */
export const PARIAH = {
  damage: 1.8, strength: 1.6, resistance: 1.5, carry: .6, loot: .65,
  move: .75, jump: .7, xp: 1.25, bleedChance: .25, bleedShare: .03,
  bleedSeconds: 4, parry: 1.4, evade: 1.2, rearHead: 2.5,
  deferred: .6, reflect: .15, painCap: .4, paroxysmCap: .3,
  euphoriaCap: .2, temporaryCap: .5, ruins: 7,
  waveRadii: [2, 3.2, 4.6], waveDelay: .35, waveCost: 3, waveCooldown: 12,
  impulseCharge: 2.5, impulseMin: 1, impulseCost: 2, impulseCooldown: 5,
} as const;
export interface PariahState {
  deferred: number; moving: number; stopped: number; impulse: number;
  impulseCd: number; boostT: number; boostX: number; boostY: number;
  waveCd: number; waveT: number; waveIndex: number; waveX: number; waveY: number; waveDamage: number;
  voidCd: number; voidT: number; phantomX: number; phantomY: number;
  holding: number | null; heldKeg: boolean; grabT: number;
}
export const newPariahState = (): PariahState => ({ deferred: 0, moving: 0, stopped: 0,
  impulse: 0, impulseCd: 0, boostT: 0, boostX: 0, boostY: 0,
  waveCd: 0, waveT: 0, waveIndex: -1, waveX: 0, waveY: 0, waveDamage: 0,
  voidCd: 20, voidT: 0, phantomX: 0, phantomY: 0, holding: null, heldKeg: false, grabT: 0 });
export function pariahBonuses(hits: number, hostiles: number, debt: number, hpMax: number) {
  const paroxysm = Math.min(PARIAH.paroxysmCap, Math.floor(Math.max(0, hits) / 5) * .05);
  const euphoria = Math.min(PARIAH.euphoriaCap, Math.max(0, hostiles - 1) * .08);
  const pain = Math.min(PARIAH.painCap, debt / Math.max(1, hpMax));
  return { damage: 1 + Math.min(PARIAH.temporaryCap, paroxysm + euphoria + pain),
    rate: 1 / (1 + Math.min(.5, Math.floor(hits / 5) * .03 + Math.min(.2, Math.max(0, hostiles - 1) * .05))),
    move: 1 + Math.min(.2, Math.floor(hits / 5) * .02),
    taken: 1 / (PARIAH.resistance * (1 + Math.min(.16, Math.max(0, hostiles - 1) * .04))) };
}
export function splitPariahDamage(damage: number, combo: number) {
  const deferred = combo > 0 ? Math.max(0, damage) * PARIAH.deferred : 0;
  return { immediate: Math.max(0, damage) - deferred, deferred, reflected: combo > 0 ? Math.max(0, damage) * PARIAH.reflect : 0 };
}
export function rearHeadMultiplier(angle: number, x: number, y: number, headHit: boolean) {
  if (!headHit || Math.hypot(x, y) < .01) return 1;
  return (x * Math.cos(angle) + y * Math.sin(angle)) / Math.hypot(x, y) < -.8 ? PARIAH.rearHead : 1;
}