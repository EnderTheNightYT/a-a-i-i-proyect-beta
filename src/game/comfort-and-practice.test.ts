import { describe, expect, it } from 'vitest';
import { CAMERA_DIST, loadCamera } from './camera-view';
import { walkSway } from './walk-sway';
import { practiceWeapon } from './weapon-practice';
import { sweptPlayerContact } from './combat-hitbox';
import type { Item } from './data';

const weapon = (): Item => ({ uid: 1, kind: 'weapon', name: 'Espada', rarity: 0, dmgMult: 1, crit: 0 });
describe('requested comfort and weapon progression', () => {
  it('starts farther away and permits a wider distance range', () => {
    localStorage.removeItem('ars_anima_camera');
    expect(loadCamera()).toEqual({ mode: 'shoulder', distance: 7 });
    expect(CAMERA_DIST.max).toBe(12);
  });
  it('walking never rotates, blurs or adds speed lines', () => {
    for (const t of [0.1, 0.4, 1.1]) {
      const motion = walkSway(t, 6);
      expect(motion.rot).toBe(0); expect(motion.blur).toBe(0); expect(motion.lines).toBe(0);
    }
  });
  it('requires 150 successful separated hits for the first practice upgrade', () => {
    const item = weapon();
    for (let i = 0; i < 149; i++) expect(practiceWeapon(item, i)).toBe(false);
    expect(item.wlvl).toBeUndefined();
    expect(practiceWeapon(item, 149)).toBe(true);
    expect(item.wlvl).toBe(1); expect(item.dmgMult).toBe(1.08);
  });
  it('does not reward multiple pellets at once or an opted-out weapon', () => {
    const item = weapon(); practiceWeapon(item, 1); practiceWeapon(item, 1.1);
    expect(item.practiceXp).toBe(1);
    item.practiceEnabled = false; practiceWeapon(item, 2);
    expect(item.practiceXp).toBe(1);
  });
  it('fast shots crossing a standing body hit even when their endpoint misses', () => {
    expect(sweptPlayerContact({x:0,y:0,z:.5},{x:4,y:0,z:.5},{x:2,y:0,z:0},false)).toBe(.5);
    expect(sweptPlayerContact({x:0,y:0,z:.6},{x:4,y:0,z:.6},{x:2,y:0,z:0},true)).toBeNull();
    expect(sweptPlayerContact({x:0,y:1,z:.5},{x:4,y:1,z:.5},{x:2,y:0,z:0},false)).toBeNull();
  });
});