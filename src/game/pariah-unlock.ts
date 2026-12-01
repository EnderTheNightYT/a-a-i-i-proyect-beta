export const PARIAH_UNLOCK_KEY = 'ars_anima_pariah_unlock_v1';
export const PARIAH_RECOGNITION = 'Hay existencias que nunca encontraron un lugar en la creación. Sin nombre, sin propósito y sin dueño... algo acaba de reconocerte.';
export type PariahAction = 'bench' | 'food' | 'drink' | 'meleeKill' | 'merchant' | 'wrong';
export interface UnlockState { step: number; unlocked: boolean }
type Store = Pick<Storage, 'getItem' | 'setItem'>;
export function readPariahUnlock(store: Store = localStorage): UnlockState {
  try { const value = JSON.parse(store.getItem(PARIAH_UNLOCK_KEY) ?? '{}');
    return { unlocked: value.unlocked === true, step: value.unlocked === true ? 6 : Math.max(0, Math.min(4, Math.trunc(Number(value.step) || 0))) };
  } catch { return { step: 0, unlocked: false }; }
}
export function advancePariah(state: UnlockState, action: PariahAction): UnlockState {
  if (state.unlocked) return { step: 6, unlocked: true };
  const sequence: PariahAction[] = ['bench', 'food', 'drink', 'meleeKill', 'merchant'];
  if (sequence[state.step] !== action) return { step: 0, unlocked: false };
  return state.step === 4 ? { step: 6, unlocked: true } : { step: state.step + 1, unlocked: false };
}
export function writePariahUnlock(state: UnlockState, store: Store = localStorage) {
  store.setItem(PARIAH_UNLOCK_KEY, JSON.stringify(state));
}
export function grantPariah(store: Store = localStorage) { writePariahUnlock({ step: 6, unlocked: true }, store); }