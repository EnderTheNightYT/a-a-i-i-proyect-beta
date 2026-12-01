import type { Item } from './data';
import { canUpgrade, upgrade } from './weapon-wear';

export const PRACTICE = { firstLevelHits: 150, hitCooldown: 0.4 } as const;
export const practiceNeeded = (level: number) => PRACTICE.firstLevelHits * (Math.max(0, level) + 1);

/** Only successful combat hits count; pellets in one instant do not multiply progress. */
export function practiceWeapon(item: Item, time: number): boolean {
  if (!canUpgrade(item) || item.practiceEnabled === false || !Number.isFinite(time)) return false;
  if (item.practiceAt !== undefined && time >= item.practiceAt && time - item.practiceAt < PRACTICE.hitCooldown) return false;
  item.practiceAt = time;
  item.practiceXp = Math.max(0, item.practiceXp ?? 0) + 1;
  const need = practiceNeeded(item.wlvl ?? 0);
  if (item.practiceXp < need) return false;
  item.practiceXp -= need;
  return upgrade(item);
}