// ABERRANT DREAMS - atmo.glsl : hora del dia, bioma del jugador, paletas de cielo/niebla/luz.
// Requiere settings.glsl + common.glsl.
#ifndef AD_ATMO_GLSL
#define AD_ATMO_GLSL

struct Tod { float day; float dusk; float night; float sunH; float rising; vec3 sunW; vec3 moonW; };

Tod getTod() {
    Tod t;
    t.sunW = normalize(mat3(gbufferModelViewInverse) * sunPosition);
    t.moonW = normalize(mat3(gbufferModelViewInverse) * moonPosition);
    t.sunH = t.sunW.y;
    t.day = smoothstep(0.03, 0.40, t.sunH);
    t.night = 1.0 - smoothstep(-0.30, -0.03, t.sunH);
    t.dusk = clamp(1.0 - t.day - t.night, 0.0, 1.0);
    t.rising = (worldTime >= 18000 || worldTime < 6000) ? 1.0 : 0.0;
    return t;
}

// Posicion (en vista) del astro que se VE: sol si esta sobre el horizonte, luna si no. Se usa para destellos y rayos de pantalla,
// asi el brillo siempre queda centrado en el disco dibujado (antes seguia a la luz de sombras de Iris, que cambia a la luna
// al atardecer mientras el sol aun se ve: de ahi el "sol clonado" en el lado contrario).
vec3 celestialLightPos(Tod t) { return (t.sunH > -0.06) ? sunPosition : moonPosition; }

// Color de la luz clave segun la luz que Iris usa de verdad para las sombras (sol o luna), no segun la hora aparente.
vec3 keyLightColor(Tod t) {
    float isSun = step(0.0, dot(normalize(shadowLightPosition), normalize(sunPosition)));
    vec3 sunCol = mix(vec3(1.0, 0.86, 0.64), mix(vec3(1.0, 0.40, 0.18), vec3(0.95, 0.55, 0.55), t.rising), t.dusk);
    float sunI = smoothstep(-0.10, 0.12, t.sunH);
    vec3 c = mix(vec3(0.30, 0.38, 0.80) * 0.30, sunCol * (0.95 + 0.40 * t.dusk) * sunI, isSun);
    return c * (1.0 - 0.75 * rainStrength);
}

// 0 = muy oscuro, 1 = pleno dia: sirve para escalar tintes que no deben brillar de noche
float lightLevel(Tod t) { return t.day + t.dusk * 0.55 + t.night * 0.10; }

// ---- bioma del JUGADOR (no del pixel). Iris: uniformes custom + respaldo por temperatura/humedad ----
struct Bio { float forest; float dark; float swamp; float desert; float snow; float plains; float sulfur; float cherry; };

Bio getBio() {
    Bio b;
#ifdef BIOME_ATMOSPHERE
    float snowFB = 1.0 - smoothstep(0.0, 0.20, temperature);
    float desFB = smoothstep(1.5, 1.9, temperature) * (1.0 - smoothstep(0.0, 0.3, rainfall));
    float forFB = smoothstep(0.70, 0.90, rainfall) * (1.0 - snowFB);
    b.snow = saturate(max(biomeSnow, snowFB));
    b.desert = saturate(max(biomeDesert, desFB));
    b.forest = saturate(max(biomeForest, forFB * 0.6));
    b.dark = saturate(biomeDark + biomePale);
    b.swamp = saturate(biomeSwamp + biomeMangrove);
    b.plains = saturate(biomePlains);
    b.sulfur = saturate(biomeSulfur);
    b.cherry = saturate(biomeCherry);
#else
    b = Bio(0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0);
#endif
    return b;
}

// Tinte de niebla/ambiente del bioma (peso en .w)
vec4 biomeTint(Bio b) {
    vec3 c = vec3(0.0); float w = 0.0;
    c += vec3(0.30, 0.44, 0.34) * b.forest; w += b.forest;
    c += vec3(0.16, 0.22, 0.22) * b.dark;   w += b.dark;
    c += vec3(0.34, 0.30, 0.40) * b.swamp;  w += b.swamp;
    c += vec3(0.82, 0.62, 0.40) * b.desert; w += b.desert;
    c += vec3(0.62, 0.70, 0.82) * b.snow;   w += b.snow;
    c += vec3(0.78, 0.60, 0.46) * b.plains * 0.6; w += b.plains * 0.6;
    c += vec3(0.80, 0.55, 0.62) * b.cherry; w += b.cherry;
    c += vec3(0.72, 0.64, 0.16) * b.sulfur; w += b.sulfur;
    return vec4(c / max(w, 0.001), saturate(w));
}

float biomeFogMul(Bio b) {
    return 1.0 + b.forest * 0.35 + b.dark * 0.6 + b.swamp * 1.4 + b.snow * 0.5 + b.sulfur * 1.0 + b.cherry * 0.3 - b.desert * 0.35 - b.plains * 0.15;
}

// ---- paleta del cielo ----
const vec3 Z_DAY   = vec3(0.17, 0.30, 0.45);
const vec3 H_DAY   = vec3(0.68, 0.66, 0.58);
const vec3 Z_DUSK  = vec3(0.16, 0.07, 0.26);
const vec3 M_DUSK  = vec3(0.62, 0.12, 0.30);
const vec3 H_DUSK  = vec3(1.00, 0.46, 0.18);
const vec3 Z_DAWN  = vec3(0.10, 0.15, 0.30);
const vec3 M_DAWN  = vec3(0.55, 0.28, 0.45);
const vec3 H_DAWN  = vec3(0.95, 0.60, 0.45);
const vec3 Z_NIGHT = vec3(0.020, 0.025, 0.070);
const vec3 H_NIGHT = vec3(0.110, 0.090, 0.200);

vec3 skyGradient(vec3 dir, Tod t) {
    float h = dir.y;
    float hz = 1.0 - clamp(h, 0.0, 1.0);
    float low = pow(hz, 5.0);
    float mid = pow(hz, 2.0);
    vec3 cDay = mix(Z_DAY, H_DAY, pow(hz, 2.4));
    vec3 Zd = mix(Z_DUSK, Z_DAWN, t.rising);
    vec3 Md = mix(M_DUSK, M_DAWN, t.rising);
    vec3 Hd = mix(H_DUSK, H_DAWN, t.rising);
    vec3 cDusk = mix(mix(Zd, Md, smoothstep(0.1, 0.85, mid)), Hd, low);
    vec3 cNight = mix(Z_NIGHT, H_NIGHT, pow(hz, 3.0));
    vec3 c = cDay * t.day + cDusk * t.dusk + cNight * t.night;
    // brillo alrededor del sol (calido / magenta al amanecer) y de la luna (frio)
    float sd = max(dot(dir, t.sunW), 0.0);
    float glow = pow(sd, 3.0) * 0.25 + pow(sd, 14.0) * 0.75;
    vec3 glowCol = mix(vec3(1.0, 0.80, 0.55), mix(vec3(1.0, 0.40, 0.16), vec3(1.0, 0.55, 0.50), t.rising), t.dusk);
    c += glowCol * glow * (t.day * 0.30 + t.dusk * 0.95);
    float md = max(dot(dir, t.moonW), 0.0);
    c += vec3(0.35, 0.42, 0.85) * (pow(md, 18.0) * 0.45 + pow(md, 4.0) * 0.06) * t.night;
    // lluvia / tormenta: gris violaceo
    float r = saturate(rainStrength * 0.85 + thunderStrength * 0.15);
    vec3 gray = vec3(luma(c)) * vec3(0.80, 0.84, 0.95) * 0.75;
    c = mix(c, gray, r * 0.8);
    return c;
}

// color de niebla en una direccion: cielo del horizonte + tinte de bioma
vec3 fogBaseColor(vec3 dir, Tod t, Bio b) {
#if defined DIM_NETHER
    return mix(vec3(0.22, 0.06, 0.04), fogColor * vec3(1.1, 0.8, 0.8), 0.6);
#elif defined DIM_END
    return vec3(0.075, 0.030, 0.125);
#else
    vec3 c = skyGradient(vec3(dir.x, max(dir.y, 0.0) * 0.5, dir.z), t);
    vec4 bt = biomeTint(b);
    c = mix(c, bt.rgb * (0.12 + 0.88 * lightLevel(t)), bt.w * 0.42);
    return c;
#endif
}

// luz ambiental hemisferica (normal en mundo)
vec3 ambientSky(vec3 nW, Tod t, Bio b) {
    vec3 up = vec3(0.36, 0.42, 0.50) * t.day + mix(vec3(0.30, 0.30, 0.46), vec3(0.42, 0.22, 0.36), 1.0 - t.rising) * t.dusk + vec3(0.07, 0.08, 0.17) * t.night;
    vec3 down = vec3(0.24, 0.19, 0.17) * (t.day + t.dusk * 0.6) + vec3(0.03, 0.03, 0.06) * t.night;
    vec4 bt = biomeTint(b);
    up = mix(up, up * (0.6 + bt.rgb), bt.w * 0.45);
    float r = saturate(rainStrength);
    up = mix(up, vec3(luma(up)) * vec3(0.85, 0.9, 1.05) * 0.85, r * 0.6);
    return mix(down, up, nW.y * 0.5 + 0.5);
}

#endif
