// @ts-nocheck -- Uses the retained vanilla simulation's dynamic actor records.
import type { Game, Input } from './engine';
import { PARIAH, pariahBonuses, splitPariahDamage, rearHeadMultiplier } from './pariah';
import { advancePariah, readPariahUnlock, writePariahUnlock, PARIAH_RECOGNITION } from './pariah-unlock';
import { gfxStore } from './gfx/settings';

export const isPariah = (g: Game) => g.cls?.id === 'pariah';
export function pariahAction(g: Game, action: string) {
  const previous = readPariahUnlock();
  const next = advancePariah(previous, action);
  writePariahUnlock(next);
  if (next.unlocked && !previous.unlocked) { g.msg(PARIAH_RECOGNITION); g.onSound('level'); g.onUI(); }
  if (next.step !== previous.step) { g.saveRun(); g.onSave(); }
}
export function pariahFx(g: Game) {
  return pariahBonuses(g.combo, g.enemies.filter(e => !e.dead && e.aware && Math.hypot(e.x-g.px,e.y-g.py)<8).length, g.pariah.deferred, g.hpMax);
}
/** Dedicated fixed-damage physical hit, with the game's existing hit resolution. */
export function pariahStrike(g: Game, e, multiplier = 1, precision = false) {
  if (e.dead) return false;
  // Preserve existing D120-derived FUE/defence modifiers; no damage dice or crits.
  const success = precision || e.stagger > 0 || 1 + Math.floor(Math.random()*20) + g.mod('FUE') + g.mod('SUE') + 2 >= e.def;
  if (!success) { g.float('FALLO', '#888'); return false; }
  const bonuses = pariahFx(g);
  const reference = 7.5 + Math.max(0,g.mod('FUE'))*2*PARIAH.strength;
  const arm = Math.max(g.wounds.BRAZO_IZQ??0,g.wounds.BRAZO_DER??0,g.wounds.BRAZO??0);
  const damage = reference * PARIAH.damage * g.levelDamage() * g.needFx().damage * Math.min(1.5, bonuses.damage + Math.max(0,g.buff().damage-1)) * multiplier * (arm>0 ? 1-Math.min(.5,arm/240) : 1);
  g.combo++; g.comboT = 3; g.sinceHit = 0;
  g.track('hits',1,'impacto físico',{critical:false,ranged:false});
  g.track('comboRecord',g.combo,'ataques consecutivos');
  if (g.combo%5===0) { g.onSound('combo'); g.score.gain('attackCombo',Math.min(4,g.combo/5)); }
  g.damageEnemy(e,damage,precision ? 7 : 3,{melee:true,critical:false,style:'punch'});
  if (!e.dead && Math.random()<PARIAH.bleedChance) { e.bleed=Math.max(e.bleed,PARIAH.bleedSeconds); e.pariahBleed=true; }
  g.gainXp(2+Math.min(6,Math.floor(g.combo/3)),'combo');
  return true;
}
export function settlePariahDebt(g: Game) {
  const debt = g.pariah.deferred;
  if (!(debt>0)) return;
  g.pariah.deferred=0;
  // Already mitigated debt: bypass fresh shields/dashes/reflection, never pay twice.
  g.hp-=debt; g.score.damage(debt); g.floorDamage+=debt;
  g.announceHurt(debt,'dolor diferido');
  if(g.hp<=0) g.die();
}
export function takePariahDamage(g: Game, damage: number, source: string, from) {
  const physical = !['veneno','fuego','hambre','sed','reflejo'].includes(source.toLowerCase());
  if (physical) damage*=pariahFx(g).taken;
  damage*=from ? rearHeadMultiplier(g.ang,from.x-g.px,from.y-g.py,from.head===true) : 1;
  g.pariah.impulse=0;
  if (source==='reflejo') return damage;
  const split=splitPariahDamage(damage,g.comboT>0 ? g.combo : 0);
  g.pariah.deferred+=split.deferred;
  if(split.reflected>0 && from){const attacker=g.enemies.find(e=>!e.dead && Math.hypot(e.x-from.x,e.y-from.y)<.6);
    if(attacker){ g.pariahReflecting=true; try {g.damageEnemy(attacker,split.reflected,0);} finally {g.pariahReflecting=false;} }}
  return split.immediate;
}
export function startPariahWaves(g: Game) {
  const p=g.pariah;
  if(p.waveCd>0 || p.waveIndex>=0 || g.lumbre<PARIAH.waveCost || g.playerStagger>0 || g.pz>g.floorHeight()+.1)return false;
  g.lumbre-=PARIAH.waveCost; p.waveCd=PARIAH.waveCooldown; p.waveIndex=0; p.waveT=.55; p.waveX=g.px;p.waveY=g.py;
  g.attackAlternate=true; g.swingT=g.swingMax=.55;g.attackCd=1.65;g.onSound('chargeReady');
  p.waveDamage=(7.5+Math.max(0,g.mod('FUE'))*2*PARIAH.strength)*PARIAH.damage*g.levelDamage()*g.needFx().damage*pariahFx(g).damage;
  return true;
}
export function throwPariahObject(g: Game) {
  const p=g.pariah, cos=Math.cos(g.ang),sin=Math.sin(g.ang);
  if(p.heldKeg) {
    g.projs.push({x:g.px,y:g.py,z:g.pz+.6,dx:cos*9,dy:sin*9,dz:3,life:1.8,dmg:0,friendly:true,color:'#ffb14a',bomb:true,lob:true,pariahKeg:true,sprite:'orb'});
    p.heldKeg=false;g.onSound('swing');return true;
  }
  const item=g.bag.find(it=>it.uid===p.holding && it.kind==='weapon');
  if(!item)return false;
  const dice=item.base?.dice ?? [1,6];
  const damage=(dice[0]*(dice[1]+1)/2+Math.max(0,g.mod('FUE'))*2+3)*(item.dmgMult??1)*.7;
  g.projs.push({x:g.px,y:g.py,z:g.pz+.6,dx:cos*13,dy:sin*13,dz:Math.sin(g.pitch)*13,life:1.4,dmg:damage,friendly:true,color:item.base?.color??'#999',sprite:'arrow',size:.18});
  g.bag=g.bag.filter(it=>it.uid!==item.uid);p.holding=null;g.onSound('swing');return true;
}
export function updatePariah(g: Game, dt: number, input: Input) {
  if(!isPariah(g))return;
  const p=g.pariah,pressed=k=>input[k]&&!g.prev[k];
  p.grabT=Math.max(0,p.grabT-dt);p.waveCd=Math.max(0,p.waveCd-dt);p.impulseCd=Math.max(0,p.impulseCd-dt);
  const moving=Math.hypot(input.mx,input.my)>.1;
  p.moving=moving?Math.min(5,p.moving+dt):p.moving;
  p.stopped=moving?0:p.stopped+dt;if(p.stopped>1)p.moving=Math.max(0,p.moving-dt*5);
  const compatible=!moving && Math.hypot(g.vx,g.vy)<.3 && g.playerStagger<=0 && g.attackCd<=0 && !input.attack && !input.alternate && p.waveIndex<0;
  // Activation direction is sampled before voluntary movement cancels the charge.
  if((pressed('dash') || pressed('skill') && g.classSkill()?.id==='impulso') && p.impulse>=PARIAH.impulseMin && p.impulseCd<=0 && g.lumbre>=PARIAH.impulseCost){
    const charge=Math.min(1,p.impulse/PARIAH.impulseCharge),vb=g.camera.mode!=='fp'?g.viewBasis:null;
    const x=moving?(vb?vb.fx*input.my+vb.rx*input.mx:Math.cos(g.ang)*input.my-Math.sin(g.ang)*input.mx):Math.cos(g.ang);
    const y=moving?(vb?vb.fy*input.my+vb.ry*input.mx:Math.sin(g.ang)*input.my+Math.cos(g.ang)*input.mx):Math.sin(g.ang),len=Math.hypot(x,y)||1;
    p.boostX=x/len*(9+charge*7);p.boostY=y/len*(9+charge*7);p.boostT=.2+charge*.25;
    if(g.pz>g.floorHeight()+.1)g.vz=4+charge*3;
    p.impulse=0;p.impulseCd=PARIAH.impulseCooldown;g.lumbre-=PARIAH.impulseCost;g.motionFx('dash',6);g.onSound('dash');
  } else p.impulse=compatible?Math.min(PARIAH.impulseCharge,p.impulse+dt):0;
  if(pressed('skill') && g.classSkill()?.id!=='impulso')startPariahWaves(g);
  g.skillCharge=g.classSkill()?.id==='impulso'?p.impulse:Math.max(0,12-p.waveCd);
  if(p.waveIndex>=0){p.waveT-=dt;if(p.waveT<=0){
    const radius=PARIAH.waveRadii[p.waveIndex];
    if(radius){g.poundFx(radius);g.waves.push({x:p.waveX,y:p.waveY,z:g.floorHeight(p.waveX,p.waveY),t:0,r:radius});
      for(const e of [...g.enemies])if(!e.dead && Math.hypot(e.x-p.waveX,e.y-p.waveY)<=radius && Math.abs(e.z-g.pz)<1.3 && g.los(p.waveX,p.waveY,e.x,e.y,g.pz+.2,e.z+.2)){
        g.damageEnemy(e,p.waveDamage,6,{melee:true,critical:false,style:'punch'});
        if(e.kind!=='librero'){const a=Math.atan2(e.y-p.waveY,e.x-p.waveX),push=e.miniBoss?1.2:2.5; e.kx+=Math.cos(a)*push;e.ky+=Math.sin(a)*push;}
      }
      g.onSound('land');g.shake=Math.max(g.shake,.12+p.waveIndex*.05);
    }
    p.waveIndex++;p.waveT=PARIAH.waveDelay;
    if(p.waveIndex>=3){p.waveIndex=-1;g.ranged.mag=PARIAH.ruins;g.attackCd=Math.max(g.attackCd,.5);g.saveRun();}
  }}
  if(pressed('grab') && !g.shieldEnemy){
    if(p.heldKeg || p.holding!==null)throwPariahObject(g);
    else {const keg=g.pickups.find(k=>!k.used && k.deco==='powder' && Math.hypot(k.x-g.px,k.y-g.py)<1.5);
      if(keg){keg.used=true;p.heldKeg=true;p.grabT=.6;}
      else {const item=g.bag.find(it=>it.kind==='weapon');if(item){p.holding=item.uid;p.grabT=.6;}}
    }
  }
  if(g.playerStagger<=0 && g.attackCd<=0 && p.waveIndex<0){
    if(g.slot===1 && input.attack){
      if(!throwPariahObject(g) && g.ranged.mag>0){g.ranged.mag--;const a=g.ang,sp=13;
        g.projs.push({x:g.px,y:g.py,z:g.pz+.6,dx:Math.cos(a)*sp,dy:Math.sin(a)*sp,dz:Math.sin(g.pitch)*sp,life:1.3,dmg:12*PARIAH.damage*g.levelDamage(),friendly:true,color:['#92918a','#d0c8b5','#737a7a','#71665b'][g.ranged.mag%4],sprite:'pellet',size:.17});g.onSound('shot');}
      g.attackCd=.4;
    } else if(g.slot===0){
      if(input.alternate)g.chargeT=Math.min(.75,g.chargeT+dt);
      const heavy=!input.alternate&&g.prev.alternate&&g.chargeT>=.75;
      if(pressed('attack') || heavy || pressed('kick')){
        g.attackAlternate=heavy;g.attackCd=(heavy?.7:.32)*pariahFx(g).rate;g.swingT=g.swingMax=heavy?.6:.3;g.onSound(heavy?'charged':'swing','punch');
        const targets=g.enemies.filter(e=>!e.dead && Math.abs(e.z-g.pz)<1.3 && Math.hypot(e.x-g.px,e.y-g.py)<(heavy?2.2:1.8) && Math.abs(Math.atan2(Math.sin(Math.atan2(e.y-g.py,e.x-g.px)-g.ang),Math.cos(Math.atan2(e.y-g.py,e.x-g.px)-g.ang)))<1 && g.los(g.px,g.py,e.x,e.y,g.pz+.5,e.z+.5));
        for(const e of targets.slice(0,heavy?3:1)){pariahStrike(g,e,heavy?1.7:1);g.meleeFx(e.x,e.y,e.z+.5,'punch',g.ang,12);}
        if(!targets.length){g.combo=0;g.environmentImpact(g.px+Math.cos(g.ang)*1.6,g.py+Math.sin(g.ang)*1.6,g.pz+.5,heavy);}
        g.chargeT=0;
      }
      if(!input.alternate)g.chargeT=0;
    }
  }
  if(g.combo<=0 || g.comboT<=0)settlePariahDebt(g);
  p.voidT=Math.max(0,p.voidT-dt);p.voidCd-=dt;
  if(p.voidCd<=0){p.voidCd=20+Math.random()*20;
    const stress=(g.fatigue>60 || g.food<30 || g.thirst<30 || g.wounds.CABEZA || g.hp<g.hpMax*.3)?1.5:1;
    if(!g.isSafe() && Math.random()<.1*1.5*stress){p.voidT=3*1.25;const a=g.ang+.5+Math.random();p.phantomX=g.px+Math.cos(a)*5;p.phantomY=g.py+Math.sin(a)*5;
      if(!gfxStore.get().comfortMode){if(!g.solid(p.phantomX,p.phantomY))g.phantoms.push({x:p.phantomX,y:p.phantomY,kind:'sombra',t:p.voidT,pariah:true});g.onSound('enemy','sombra');}}
  }
}
export function drawPariahHands(g: Game, ctx: CanvasRenderingContext2D) {
  const image=g.sprites.pariahHands;if(!image)return;
  const p=g.pariah,held=p.heldKeg || p.holding!==null;
  const attack=g.swingT>0,heavy=g.attackAlternate || g.chargeT>0;
  const cell=held?3:heavy?2:attack?1:0,cw=image.width/2,ch=image.height/2;
  const progress=attack?Math.sin(Math.PI*(1-g.swingT/Math.max(.01,g.swingMax))):0;
  const w=heavy?170:120,h=heavy?130:110,x=heavy?75:190-progress*60,y=94+progress*(heavy?35:-20);
  ctx.drawImage(image,cell%2*cw,Math.floor(cell/2)*ch,cw,ch,x,y,w,h);
  if(held){const item=g.bag.find(it=>it.uid===p.holding);const key=p.heldKeg?'powder':item?.base?.ranged?'revolver':'sword',sprite=g.sprites[key];if(sprite)ctx.drawImage(sprite,x+22,y-22,52,52);}
}

/** Presentation only: never adds combat entities or UI labels. */
export function drawPariahPerception(g: Game, ctx: CanvasRenderingContext2D) {
  if(!isPariah(g) || g.mode==='title')return;
  const reduced=gfxStore.get().comfortMode;
  ctx.save();
  const pulse=g.pariah.voidT>0 ? Math.sin(Math.PI*Math.min(1,g.pariah.voidT/3.75)) : 0;
  ctx.fillStyle=`rgba(24,18,29,${.06+(reduced?0:pulse*.12)})`;ctx.fillRect(0,0,320,200);
  if(!reduced && pulse>0){ctx.globalAlpha=.1*pulse;ctx.drawImage(ctx.canvas,2,0);ctx.globalAlpha=1;}
  const vignette=ctx.createRadialGradient(160,100,65,160,100,170);
  vignette.addColorStop(0,'rgba(12,9,16,0)');vignette.addColorStop(1,`rgba(12,9,16,${.18+(reduced?0:pulse*.15)})`);
  ctx.fillStyle=vignette;ctx.fillRect(0,0,320,200);ctx.restore();
}