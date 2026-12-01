import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import { Game, emptyInput } from './engine';
import { CLASSES } from './data';
import { xpForLevel } from './xp';
import { PARIAH, pariahBonuses, rearHeadMultiplier, splitPariahDamage } from './pariah';
import { advancePariah, readPariahUnlock, writePariahUnlock } from './pariah-unlock';
import { pariahStrike, settlePariahDebt, startPariahWaves, takePariahDamage, updatePariah } from './pariah-game';
import { readRunSave } from './run-save';

const definition = (id: string) => { const c = CLASSES.find(c => c.id === id); if (!c) throw new Error('Class missing'); return c; };
const game = () => { const g = new Game(); g.start(definition('pariah')); g.restRoom = null; return g; };
const enemy = (g: Game) => {
  g.enemies = []; g.spawn('sombra', g.px + 1, g.py);
  const e = g.enemies[0]; if (!e) throw new Error('Enemy missing');
  e.def=0;e.hp=e.hpMax=100000;e.aware=true;e.z=g.pz;e.stagger=0;
  return e;
};
beforeEach(() => { localStorage.clear(); });
afterEach(() => vi.restoreAllMocks());

describe('hidden class sequence', () => {
  it('requires bench, food, drink, melee victory, merchant in order', () => {
    let s={step:0,unlocked:false};
    for(const a of ['bench','food','drink','meleeKill'] as const){s=advancePariah(s,a);expect(s.unlocked).toBe(false);}
    expect(advancePariah(s,'merchant')).toEqual({step:6,unlocked:true});
  });
  it('resets on an incorrect action and rejects earlier food', () => {
    expect(advancePariah({step:0,unlocked:false},'food').step).toBe(0);
    expect(advancePariah({step:2,unlocked:false},'merchant')).toEqual({step:0,unlocked:false});
  });
  it('persists progress and permanent unlocking through storage', () => {
    writePariahUnlock({step:3,unlocked:false});expect(readPariahUnlock()).toEqual({step:3,unlocked:false});
    writePariahUnlock({step:6,unlocked:true});expect(advancePariah(readPariahUnlock(),'wrong').unlocked).toBe(true);
  });
  it('rejects a kill after any nonmelee damage', () => {
    const g=game(),e=enemy(g);writePariahUnlock({step:3,unlocked:false});
    g.damageEnemy(e,1,0);g.damageEnemy(e,e.hpMax*2,0,{melee:true});
    expect(readPariahUnlock().step).toBe(0);
  });
  it('completes the sequence through actual existing game actions', () => {
    const g=new Game();g.start(definition('duelista'));g.restRoom=null;g.enemies=[];g.px=5;g.py=5;g.ang=0;
    g.pickups=[{x:5.6,y:5,kind:'decor',deco:'bench',bob:0}];g.interact();expect(readPariahUnlock().step).toBe(1);
    g.use('racion');expect(readPariahUnlock().step).toBe(2);g.use('agua');expect(readPariahUnlock().step).toBe(3);
    g.map.fill(0);g.spawn('sombra',6,5);const e=g.enemies[0];if(!e)throw new Error('Enemy missing');e.hp=1;e.def=0;e.kind='sombra';delete e.elite;
    vi.spyOn(Math,'random').mockReturnValue(.7);g.attackEnemy(e,g.melee,1,{noRoll:true});expect(readPariahUnlock().step).toBe(4);
    g.enemies=[];g.pickups=[{x:5.6,y:5,kind:'shop',bob:0}];g.interact();expect(readPariahUnlock().unlocked).toBe(true);
  });
});
describe('isolated Pariah mechanics', () => {
  it('uses fixed physical damage without critical amplification', () => {
    const g=game(),e=enemy(g);const damages=[];
    for(const r of [.3,.99]){vi.spyOn(Math,'random').mockReturnValue(r);g.combo=0;e.hp=100000;e.aware=false;g.attackEnemy(e,g.melee,1,{noRoll:true});damages.push(100000-e.hp);vi.restoreAllMocks();}
    expect(damages[0]).toBeGreaterThan(0);expect(damages[0]).toBeCloseTo(damages[1] ?? -1,6);expect(g.critFlash).toBe(0);
  });
  it('cannot equip weapons or armor and enforces 60% inventory', () => {
    const g=game(),w=g.makeWeapon('ESPADA');g.bag.push(w);const fist=g.melee;g.equip(w.uid);
    expect(g.melee).toBe(fist);expect(g.armor).toBeNull();expect(g.carryLimit()).toBe(1200);
    expect(g.canCarry(1201)).toBe(false);
  });
  it('requires 25% more experience without changing standard classes', () => {
    const g=game();expect(g.xpNext).toBe(Math.ceil(xpForLevel(1)*1.25));
    const other=new Game();other.start(definition('duelista'));expect(other.xpNext).toBe(xpForLevel(1));expect(other.armor).not.toBeNull();expect(other.carryLimit()).toBe(2000);
  });
  it('caps the refined temporary bonuses at 50%', () => {
    expect(pariahBonuses(10000,10000,10000,10).damage).toBe(1.5);
    expect(PARIAH.paroxysmCap).toBe(.3);expect(PARIAH.euphoriaCap).toBe(.2);
  });
  it('splits 60% deferred and 15% reflection without multiplying debt', () => {
    expect(splitPariahDamage(100,3)).toEqual({immediate:40,deferred:60,reflected:15});
    expect(splitPariahDamage(100,0)).toEqual({immediate:100,deferred:0,reflected:0});
  });
  it('pays saved debt once even in a safe room or dash', () => {
    const g=game();g.hp=100;g.pariah.deferred=20;g.combo=5;g.comboT=2;g.saveRun();
    const save=readRunSave();if(!save)throw new Error('Save missing');const resumed=new Game();resumed.resumeRun(save);
    expect(resumed.pariah.deferred).toBe(20);expect(resumed.combo).toBe(5);resumed.dashT=1;resumed.hp=100;
    settlePariahDebt(resumed);expect(resumed.hp).toBe(80);settlePariahDebt(resumed);expect(resumed.hp).toBe(80);
  });
  it('does not defer reflected damage again', () => {
    const g=game();g.combo=5;g.comboT=3;expect(takePariahDamage(g,10,'reflejo',undefined)).toBe(10);expect(g.pariah.deferred).toBe(0);
  });
  it('cannot escape deferred damage by completing a floor', () => {
    const g=game();g.hp=100;g.pariah.deferred=20;g.finishFloor();expect(g.hp).toBe(80);expect(g.pariah.deferred).toBe(0);
  });
  it('applies 2.5x only to actual rear head contacts', () => {
    expect(rearHeadMultiplier(0,-1,0,true)).toBe(2.5);expect(rearHeadMultiplier(0,-1,0,false)).toBe(1);
    expect(rearHeadMultiplier(0,1,0,true)).toBe(1);expect(rearHeadMultiplier(0,0,1,true)).toBe(1);
  });
  it('grants at most seven ruin shots after three separate waves', () => {
    const g=game(),e=enemy(g);e.x=g.px+.5;e.y=g.py;g.lumbre=10;
    vi.spyOn(g,'los').mockReturnValue(true);vi.spyOn(g,'poundFx').mockImplementation(()=>{});
    const damage=vi.spyOn(g,'damageEnemy');expect(startPariahWaves(g)).toBe(true);expect(g.lumbre).toBe(7);
    for(let i=0;i<40;i++)updatePariah(g,.05,emptyInput());
    expect(damage).toHaveBeenCalledTimes(3);expect(g.ranged.mag).toBe(7);expect(startPariahWaves(g)).toBe(false);
  });
  it('requires one second partial and 2.5 seconds full impulse, with cost', () => {
    const g=game();g.attackCd=0;g.vx=g.vy=0;
    for(let i=0;i<50;i++)updatePariah(g,.05,emptyInput());expect(g.pariah.impulse).toBeCloseTo(2.5);
    const lum=g.lumbre;updatePariah(g,.05,{...emptyInput(),dash:true});expect(g.lumbre).toBe(lum-2);expect(g.pariah.impulseCd).toBe(5);expect(g.dashT).toBe(0);
  });
  it('food and drink benefits are 150% and do not count collecting', () => {
    const g=game();g.food=g.thirst=0;g.hp=1;g.use('racion');g.use('agua');expect(g.food).toBe(67.5);expect(g.thirst).toBe(75);
  });
});