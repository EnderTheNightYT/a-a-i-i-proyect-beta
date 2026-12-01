import { segmentContact } from './ricochet';
import { playerHitbox } from './world-rules';

export interface Point3 { x: number; y: number; z: number }
/** Same crouch/stand volume in solo and PvP, tested over the entire travelled segment. */
export function sweptPlayerContact(from: Point3, to: Point3, body: Point3, low: boolean) {
  const box = playerHitbox(low);
  return segmentContact(from.x, from.y, from.z, to.x, to.y, to.z,
    body.x, body.y, body.z + box.height / 2, box.radius, box.height / 2 + 0.08);
}