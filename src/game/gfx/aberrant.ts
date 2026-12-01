/** Adapted from ABERRANT DREAMS lib/lighting.glsl: softened four-band cel diffuse. */
export const CEL_STRENGTH = 0.35;
export const CEL_GLSL = `float adCel(float x) {
  float f = clamp(x, 0.0, 1.0) * 4.0;
  float band = min((floor(f) + smoothstep(0.35, 0.65, fract(f))) / 4.0, 1.0);
  return mix(x, band, ${CEL_STRENGTH});
}`;
export const CEL_WGSL = `fn adCel(x: f32) -> f32 {
  let f = clamp(x, 0.0, 1.0) * 4.0;
  let band = min((floor(f) + smoothstep(0.35, 0.65, fract(f))) / 4.0, 1.0);
  return mix(x, band, ${CEL_STRENGTH});
}`;