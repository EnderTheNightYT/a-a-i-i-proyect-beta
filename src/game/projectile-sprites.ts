import arrowAsset from "@/assets/projectiles/arrow.png.asset.json";
const arrow = arrowAsset.url;
import bulletAsset from "@/assets/projectiles/bullet.png.asset.json";
const bullet = bulletAsset.url;
import pelletAsset from "@/assets/projectiles/pellet.png.asset.json";
const pellet = pelletAsset.url;
import orbAsset from "@/assets/projectiles/orb.png.asset.json";
const orb = orbAsset.url;

const SOURCES: Record<string, string> = { arrow, bullet, pellet, orb };
export async function loadProjectileSprites() {
  const out: Record<string, HTMLImageElement> = {};
  await Promise.all(Object.entries(SOURCES).map(async ([k, src]) => { const i = new Image(); i.src = src; await i.decode(); out[k] = i; }));
  return out;
}
