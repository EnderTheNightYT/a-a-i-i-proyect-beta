// ABERRANT DREAMS - composite (pasada 0): cielo propio, refraccion y reflejos de agua / charcos, AO, niebla, particulas flotantes.
/* RENDERTARGETS: 0 */
/* DRAWBUFFERS:0 */
/*
const int colortex0Format = RGBA16F;
const int colortex1Format = RGBA8;
const int colortex2Format = RGBA8;
const int colortex3Format = RGBA8;
*/
#include "/lib/settings.glsl"
#include "/lib/common.glsl"
#include "/lib/atmo.glsl"
#include "/lib/sky.glsl"
#include "/lib/wind.glsl"

uniform sampler2D colortex0;
uniform sampler2D colortex1;
uniform sampler2D colortex2;
uniform sampler2D colortex3;
uniform sampler2D depthtex0;
uniform sampler2D depthtex1;
uniform sampler2D shadowtex0;
uniform sampler2D shadowtex1;
uniform sampler2D shadowcolor0;
uniform mat4 shadowModelView;
uniform mat4 shadowProjection;
in vec2 texcoord;
layout(location = 0) out vec4 outColor;

const int SSR_N = SSR_STEPS + ((MIRROR_REFLECTIONS == 3) ? 8 : 0);   // pasos del trazado (+8 en espejo literal)
const float SSR_GROWTH = 1.20;                                                // crecimiento geometrico del paso: alcanza SSR_MAX_DISTANCE

const float MIRROR_K = float(MIRROR_REFLECTIONS) / 3.0;   // 0 = reflejos suaves, 1 = espejo literal
float fresnelPow(float ndv, float e) { return pow(1.0 - saturate(ndv), e / FRESNEL_STRENGTH); }

// ---------- silueta del jugador reflejada (capsula + cabeza), solo en primera persona ----------
float playerSilhouette(vec3 o, vec3 d) {   // o: punto de la superficie (espacio de pies, camara en el origen); d: rayo reflejado (mundo)
    float cov = 0.0;
    // cuerpo: cilindro vertical (eje en la camara) con bordes suaves
    float a = dot(d.xz, d.xz);
    if (a > 1e-5) {
        float ts = max(-dot(o.xz, d.xz) / a, 0.0);
        float h = length(o.xz + d.xz * ts);
        float y = o.y + d.y * ts;
        float yin = smoothstep(-1.75, -1.55, y) * (1.0 - smoothstep(-0.38, -0.22, y));
        cov = max(cov, (1.0 - smoothstep(0.17, 0.40, h)) * yin);
    }
    // cabeza: esfera
    vec3 hc = vec3(0.0, -0.10, 0.0);
    float th = max(dot(hc - o, d), 0.0);
    cov = max(cov, 1.0 - smoothstep(0.14, 0.34, length(o + d * th - hc)));
    return cov;
}

// ---------- cuerpo del jugador reflejado: cabeza, torso, brazos y piernas que giran con la camara y caminan al moverte ----------
// El juego NO dibuja tu cuerpo en primera persona, asi que se reconstruye con capsulas (no es tu skin real). La velocidad sale de
// cameraPosition - previousCameraPosition; el color de piel se toma de los pixeles reales de tu mano en pantalla.
float rayCapsule(vec3 o, vec3 d, vec3 a, vec3 b, float r) {
    vec3 e = b - a;
    vec3 w0 = o - a;
    float B = dot(d, e);
    float C = dot(e, e);
    float D = dot(d, w0);
    float E = dot(e, w0);
    float den = C - B * B;
    float ts = (abs(den) > 1e-4) ? clamp((E - B * D) / den, 0.0, 1.0) : 0.5;
    vec3 q = a + e * ts;
    float along = max(dot(q - o, d), 0.0);
    float dist = length(q - o - d * along);
    return 1.0 - smoothstep(r * 0.65, r * 1.5, dist);
}

vec3 playerSkin() {
    vec3 acc = vec3(0.0);
    float w = 0.0;
    for (int i = 0; i < 4; i++) {
        vec2 su = vec2(0.80 + 0.05 * float(i - (i / 2) * 2), 0.10 + 0.08 * float(i / 2));
        float cl = texture(colortex1, su).a * 15.0;
        if (abs(cl - 8.0) < 0.6) { acc += texture(colortex0, su).rgb; w += 1.0; }
    }
    return (w > 0.5) ? clamp(acc / w, vec3(0.12), vec3(1.0)) : vec3(0.62, 0.44, 0.34);
}

vec4 playerBody(vec3 o, vec3 d, Tod t) {
    if (rayCapsule(o, d, vec3(0.0, -1.75, 0.0), vec3(0.0, 0.15, 0.0), 0.75) < 0.01) return vec4(0.0);
    vec3 fw3 = (gbufferModelViewInverse * vec4(0.0, 0.0, -1.0, 0.0)).xyz;
    vec2 fw = normalize(fw3.xz + vec2(1e-4));
    vec3 F = vec3(fw.x, 0.0, fw.y);
    vec3 R = vec3(-fw.y, 0.0, fw.x);
    float speedF = smoothstep(0.004, 0.05, length((cameraPosition - previousCameraPosition).xz));
    float sw = sin(frameTimeCounter * 8.0) * 0.38 * speedF;      // zancada: al caminar, las piernas y los brazos oscilan en contrafase
    vec3 skin = playerSkin();
    vec3 shirt = vec3(0.13, 0.50, 0.58);
    vec3 pants = vec3(0.20, 0.22, 0.52);
    vec3 shoe = vec3(0.24, 0.24, 0.28);
    float best = 0.0;
    vec3 col = skin;
    float cv;
    cv = rayCapsule(o, d, vec3(0.0, -0.10, 0.0), vec3(0.0, -0.10, 0.0), 0.24);                       // cabeza
    if (cv > best) { best = cv; col = skin; }
    cv = rayCapsule(o, d, vec3(0.0, -0.38, 0.0), vec3(0.0, -0.95, 0.0), 0.21);                       // torso
    if (cv > best) { best = cv; col = shirt; }
    vec3 shL = -R * 0.33 + vec3(0.0, -0.40, 0.0);
    vec3 shR =  R * 0.33 + vec3(0.0, -0.40, 0.0);
    cv = rayCapsule(o, d, shL, shL + vec3(0.0, -0.60, 0.0) + F * sw, 0.085);                         // brazos (piel en la mano)
    if (cv > best) { best = cv; col = mix(shirt, skin, 0.5); }
    cv = rayCapsule(o, d, shR, shR + vec3(0.0, -0.60, 0.0) - F * sw, 0.085);
    if (cv > best) { best = cv; col = mix(shirt, skin, 0.5); }
    vec3 hpL = -R * 0.12 + vec3(0.0, -0.95, 0.0);
    vec3 hpR =  R * 0.12 + vec3(0.0, -0.95, 0.0);
    cv = rayCapsule(o, d, hpL, hpL + vec3(0.0, -0.67, 0.0) - F * sw, 0.095);                          // piernas
    if (cv > best) { best = cv; col = pants; }
    cv = rayCapsule(o, d, hpR, hpR + vec3(0.0, -0.67, 0.0) + F * sw, 0.095);
    if (cv > best) { best = cv; col = pants; }
    cv = rayCapsule(o, d, hpL + vec3(0.0, -0.64, 0.0) - F * sw, hpL + vec3(0.0, -0.67, 0.0) - F * sw + F * 0.05, 0.10);   // zapatos
    if (cv > best) { best = cv; col = shoe; }
    cv = rayCapsule(o, d, hpR + vec3(0.0, -0.64, 0.0) + F * sw, hpR + vec3(0.0, -0.67, 0.0) + F * sw + F * 0.05, 0.10);
    if (cv > best) { best = cv; col = shoe; }
    col *= mix(0.28, 1.0, lightLevel(t));
    return vec4(col, best);
}

// ---------- AO en espacio de pantalla (barato, con normales) ----------
float ssaoAt(vec2 uv, vec3 vp, vec3 nV) {
    float ang0 = hash12(gl_FragCoord.xy) * 6.2831853;
    float rUv = clamp(0.55 * gbufferProjection[1][1] * 0.5 / max(-vp.z, 0.5), 0.002, 0.045);
    float occ = 0.0;
    for (int i = 0; i < AO_SAMPLES; i++) {
        float fi = (float(i) + 0.5) / float(AO_SAMPLES);
        float a = ang0 + float(i) * 2.39996;
        vec2 o = vec2(cos(a), sin(a)) * rUv * sqrt(fi);
        o.x *= viewHeight / viewWidth;
        vec2 suv = uv + o;
        float sd = texture(depthtex1, suv).r;
        vec3 sp = viewFromDepth(suv, sd);
        vec3 dv = sp - vp;
        float dl = length(dv);
        float ndv = dot(nV, dv / max(dl, 1e-4));
        float range = 1.0 - smoothstep(0.35, 1.2, abs(dv.z));
        occ += max(ndv - 0.12, 0.0) * range * (1.0 - fi * 0.4);
    }
    return 1.0 - saturate(occ / float(AO_SAMPLES) * 2.2);
}

// ---------- trazado de rayos en espacio de pantalla (reflejos) ----------
vec4 ssrTrace(vec3 vp, vec3 rd, float jit, float blur) {
    float stepLen = float(SSR_MAX_DISTANCE) * (SSR_GROWTH - 1.0) / (pow(SSR_GROWTH, float(SSR_N)) - 1.0);
    vec3 pos = vp + rd * stepLen * jit;
    for (int i = 0; i < SSR_N; i++) {
        pos += rd * stepLen;
        stepLen *= SSR_GROWTH;
        vec4 pc = gbufferProjection * vec4(pos, 1.0);
        if (pc.w <= 0.0) break;
        vec2 suv = pc.xy / pc.w * 0.5 + 0.5;
        if (suv.x < 0.0 || suv.x > 1.0 || suv.y < 0.0 || suv.y > 1.0) {
            // el rayo sale de pantalla: se extiende el ultimo contenido visible del borde (difuminado) en vez de dejar solo cielo
            vec2 e = clamp(suv, 0.02, 0.98);
            if (texture(depthtex1, e).r < 1.0) {
                vec2 asp2 = vec2(viewHeight / viewWidth, 1.0);
                vec3 ec = texture(colortex0, e).rgb * 0.4 + 0.15 * (texture(colortex0, e + vec2(0.012, 0.0) * asp2).rgb + texture(colortex0, e - vec2(0.012, 0.0) * asp2).rgb
                                                                   + texture(colortex0, e + vec2(0.0, 0.012)).rgb + texture(colortex0, e - vec2(0.0, 0.012)).rgb);
                return vec4(min(ec, vec3(2.0)), 0.55);
            }
            break;
        }
        float sd = texture(depthtex1, suv).r;
        if (sd >= 1.0) continue;
        vec3 sv = viewFromDepth(suv, sd);
        float diff = sv.z - pos.z;
        if (diff > 0.0 && diff < stepLen * 1.5 + 0.3) {
#if MIRROR_REFLECTIONS >= 2
            {   // refinamiento binario: el reflejo cae donde toca, sin escalones
                vec3 lo = pos - rd * (stepLen / SSR_GROWTH);
                vec3 hi = pos;
                for (int k = 0; k < 4; k++) {
                    vec3 mid = 0.5 * (lo + hi);
                    vec4 pm = gbufferProjection * vec4(mid, 1.0);
                    vec2 sm = pm.xy / pm.w * 0.5 + 0.5;
                    float dm = texture(depthtex1, sm).r;
                    if (dm >= 1.0) { lo = mid; continue; }
                    if (viewFromDepth(sm, dm).z - mid.z > 0.0) hi = mid; else lo = mid;
                }
                vec4 ph = gbufferProjection * vec4(hi, 1.0);
                suv = ph.xy / ph.w * 0.5 + 0.5;
            }
#endif
            float fadeW = 0.02 + 0.20 * REFLECTION_FADE;
            float edge = 1.0 - smoothstep(1.0 - fadeW, 1.0, max(abs(suv.x * 2.0 - 1.0), abs(suv.y * 2.0 - 1.0)));
            float distF = 1.0 - smoothstep(0.55 * float(SSR_MAX_DISTANCE), float(SSR_MAX_DISTANCE), length(pos - vp));
            edge *= mix(1.0, distF, saturate(REFLECTION_FADE));
            vec3 hc = texture(colortex0, suv).rgb;
            if (blur > 0.001) {   // espejo borroso: el desenfoque crece con la distancia recorrida por el rayo
                float rad = blur * (0.003 + 0.012 * float(i) / float(SSR_N));
                vec2 asp = vec2(viewHeight / viewWidth, 1.0);
                hc = hc * 0.36 + 0.16 * (texture(colortex0, suv + vec2(rad, 0.0) * asp).rgb + texture(colortex0, suv - vec2(rad, 0.0) * asp).rgb
                                       + texture(colortex0, suv + vec2(0.0, rad) * asp).rgb + texture(colortex0, suv - vec2(0.0, rad) * asp).rgb);
            }
            return vec4(min(hc, vec3(4.0)), edge);
        }
    }
    return vec4(0.0);
}

vec3 reflectionColor(vec3 vp, vec3 nV, Tod t, Bio b, float outdoors, float rough, bool useSSR) {
    rough *= REFLECTION_BLUR * mix(1.0, 0.15, MIRROR_K);
    vec3 rdV = reflect(normalize(vp), nV);
    // (sin jitter aleatorio de direccion por pixel: producia puntos de ruido sobre el agua; el difuminado lo dan las muestras del impacto)
    vec3 rdW = normalize(mat3(gbufferModelViewInverse) * rdV);
    gSkyNoDiscs = true;
    vec3 sky = (rdW.y > 0.0) ? skyFull(rdW, t, b) : fogBaseColor(rdW, t, b);
    gSkyNoDiscs = false;
    sky *= mix(0.15, 1.0, smoothstep(0.2, 0.8, outdoors));
    vec4 hit = vec4(0.0);
#if WATER_REFLECTIONS > 0 || REFLECTIVE_MATERIALS > 1 || SOFT_MIRRORS > 1 || MIRROR_REFLECTIONS > 0 || defined WEATHER_EFFECTS
#ifdef SSR_ENABLED
    if (useSSR) hit = ssrTrace(vp, rdV, (MIRROR_REFLECTIONS >= 2) ? 0.5 : hash12(gl_FragCoord.xy + 17.0), rough);
#endif
#endif
    vec3 r = mix(sky, hit.rgb, hit.a);
    // ambiente: lo que no esta en pantalla (detras de la camara) se aproxima con el color medio de la escena visible
    {
        vec3 envAcc = vec3(0.0);
        float envW = 0.0;
        for (int i = 0; i < 4; i++) {
            vec2 euv = vec2((i == 0 || i == 2) ? 0.25 : 0.75, (i < 2) ? 0.35 : 0.65);
            if (texture(depthtex1, euv).r < 1.0) { envAcc += texture(colortex0, euv).rgb; envW += 1.0; }
        }
        if (envW > 0.5) r = mix(r, envAcc / envW, (1.0 - hit.a) * (0.10 + 0.22 * MIRROR_K));
    }
#ifdef PLAYER_REFLECTION
    {   // tu propia silueta (suave) en el espejo; en tercera persona el modelo real ya se refleja por pantalla
        float firstPerson = 1.0 - smoothstep(0.3, 0.8, length(eyePosition - cameraPosition));
        if (firstPerson > 0.01) {
            vec3 pf = (gbufferModelViewInverse * vec4(vp, 1.0)).xyz;
#ifdef PLAYER_BODY_ANIM
            vec4 pb = playerBody(pf, rdW, t);
            r = mix(r, pb.rgb, pb.a * firstPerson * 0.92);
#else
            float ps = playerSilhouette(pf, rdW) * firstPerson;
            vec3 bodyCol = mix(vec3(0.05, 0.045, 0.08), vec3(0.22, 0.20, 0.26), lightLevel(t));
            r = mix(r, bodyCol, ps * 0.85);
#endif
        }
    }
#endif
#ifdef CEL_SHADING
    r = mix(r, floor(r * 5.0 + 0.5) / 5.0, 0.35);
#endif
    return r;
}

// ---------- particulas flotantes ancladas al mundo (polen, luciernagas, brasas, polvo) ----------
vec3 motes(vec3 ro, vec3 rd, float sceneDist, Tod t, Bio b, float outdoors) {
    float tt = frameTimeCounter;
    vec3 colFly = vec3(0.68, 1.0, 0.34);
    vec3 colPol = mix(vec3(1.0, 0.92, 0.70), vec3(1.0, 0.70, 0.80), b.cherry);
    float fireflyAmt = 0.0;
    float pollenAmt = 0.0;
    float fireWindow = 0.0;
#if defined DIM_NETHER
    colFly = vec3(1.0, 0.30, 0.08);
    fireflyAmt = 0.0;
    pollenAmt = 0.0;
#elif defined DIM_END
    colFly = vec3(0.75, 0.35, 1.0);
    fireflyAmt = 0.35;
    fireWindow = 0.6;
    pollenAmt = 0.0;
#else
    float calm = 1.0 - saturate(rainStrength * 1.5);
    // Ventana nocturna basada en la altura REAL del sol: sube al caer el sol (atardecer) y, tras la medianoche, se apaga
    // gradualmente ANTES de que amanezca del todo. De dia pleno vale 0: no hay luciernagas (ni polen blanco) de dia.
    float evening = 1.0 - smoothstep(-0.10, 0.22, t.sunH);
    float dawnFade = 1.0 - smoothstep(-0.24, 0.0, t.sunH);
    fireWindow = (t.rising > 0.5) ? dawnFade : evening;
    float habitat = saturate(0.45 + b.forest * 0.6 + b.swamp + b.dark * 0.8 + b.plains * 0.3);
    fireflyAmt = fireWindow * outdoors * habitat * calm;
    pollenAmt = 0.0;
    colFly = mix(colFly, vec3(1.0, 0.78, 0.28), 0.25 + 0.25 * b.swamp);
#endif
    if (max(fireflyAmt, pollenAmt) < 0.01) return vec3(0.0);
    vec3 acc = vec3(0.0);
    for (int i = 0; i < 3; i++) {
        float s = (i == 0) ? 3.2 : ((i == 1) ? 5.5 : 9.0);
        float d = (i == 0) ? 5.0 : ((i == 1) ? 11.0 : 21.0);
        vec3 P = ro + rd * d;
        vec3 cell = floor(P / s);
        vec3 h = hash33(cell);
        float on = step(0.35, hash13(cell + 3.7));
        vec3 c = (cell + 0.25 + 0.5 * h) * s;
        c += vec3(sin(tt * 0.5 + h.x * 6.2832), sin(tt * 0.7 + h.y * 6.2832) * 0.6, cos(tt * 0.45 + h.z * 6.2832)) * 0.5;
        vec3 toC = c - ro;
        float along = dot(toC, rd);
        float perp = length(toC - rd * along);
        float r = 0.05 + 0.0015 * along;
        float w = 1.0 - smoothstep(0.0, s * 0.8, abs(along - d));
        float g = exp(-(perp * perp) / (r * r));
        float flick = smoothstep(0.12, 0.92, 0.5 + 0.5 * sin(tt * (1.2 + h.z * 2.5) + h.x * 20.0));
        float fireflyFlicker = mix(0.38, 1.0, flick);
        // cada luciernaga se enciende / apaga en su propio momento: aparicion procedural y suave
        float appear = smoothstep(h.z * 0.6, h.z * 0.6 + 0.35, fireWindow);
        float pollenDrift = 0.72 + 0.28 * sin(tt * 0.7 + h.y * 9.0);
        float occ = step(0.0, along) * (1.0 - smoothstep(sceneDist - 1.5, sceneDist - 0.2, along));
        float base = g * w * on * occ * (0.6 + 0.8 * h.y);
        acc += colFly * base * fireflyFlicker * fireflyAmt * appear;
        acc += colPol * base * pollenDrift * pollenAmt * 0.42;
    }
    return acc * MOTES_AMOUNT * 2.5;
}

// ---------- plancton luminoso bajo el agua (mismas celdas 3D que las particulas flotantes) ----------
vec3 planktonFx(vec3 ro, vec3 rd, float sceneDist) {
    vec3 acc = vec3(0.0);
    float tt = frameTimeCounter;
    for (int i = 0; i < 3; i++) {
        float s = (i == 0) ? 2.5 : ((i == 1) ? 4.0 : 6.0);
        float d = (i == 0) ? 3.0 : ((i == 1) ? 6.0 : 10.0);
        vec3 P = ro + rd * d;
        vec3 cell = floor(P / s);
        vec3 h = hash33(cell);
        float on = step(0.40, hash13(cell + 5.9));
        vec3 c = (cell + 0.25 + 0.5 * h) * s + vec3(sin(tt * 0.3 + h.x * 6.28), tt * 0.05 + h.y, cos(tt * 0.25 + h.z * 6.28)) * 0.4;
        vec3 toC = c - ro;
        float along = dot(toC, rd);
        float perp = length(toC - rd * along);
        float r = 0.04 + 0.002 * along;
        float w = 1.0 - smoothstep(0.0, s * 0.8, abs(along - d));
        float occ = step(0.0, along) * (1.0 - smoothstep(sceneDist - 1.0, sceneDist - 0.2, along));
        float tw = 0.6 + 0.4 * sin(tt * (1.0 + h.z * 2.0) + h.x * 20.0);
        acc += vec3(0.25, 0.95, 0.85) * exp(-(perp * perp) / (r * r)) * w * on * occ * tw;
    }
    return acc * 1.4 * MOTES_AMOUNT;
}

// ---------- cristalino / arcoiris ----------
vec3 rainbowHue(float x) { return 0.5 + 0.5 * cos(6.2831853 * (x + vec3(0.0, 0.33, 0.67))); }
// iridiscencia de pelicula fina: el tono depende del angulo de vision y de un grosor variable en el mundo
vec3 iridescence(float ndv, vec3 wpos) {
    float thick = texture(noisetex, wpos.xz * 0.35 + frameTimeCounter * 0.01).g;
    return rainbowHue(ndv * 1.6 + thick * 1.5 + 0.1);
}

// ---------- sombras de contacto: rayo corto en pantalla hacia la luz (detalles que el mapa de sombras no resuelve) ----------
float contactShadow(vec3 vp, vec3 nV) {
#if CONTACT_SHADOWS > 0
    const int STEPS = (CONTACT_SHADOWS == 1) ? 6 : ((CONTACT_SHADOWS == 2) ? 10 : 14);
    vec3 L = normalize(shadowLightPosition);
    float stepLen = 0.9 / float(STEPS);
    float jit = hash12(gl_FragCoord.xy + 9.0);
    for (int i = 0; i < STEPS; i++) {
        vec3 pos = vp + nV * 0.03 + L * ((float(i) + jit) * stepLen + 0.04);
        vec4 pc = gbufferProjection * vec4(pos, 1.0);
        if (pc.w <= 0.0) break;
        vec2 suv = pc.xy / pc.w * 0.5 + 0.5;
        if (suv.x < 0.0 || suv.x > 1.0 || suv.y < 0.0 || suv.y > 1.0) break;
        float sd = texture(depthtex1, suv).r;
        if (sd >= 1.0) continue;
        float diff = viewFromDepth(suv, sd).z - pos.z;
        if (diff > 0.02 && diff < 0.35) return 1.0;
    }
#endif
    return 0.0;
}

// ---------- estelas de viento y hojas arrastradas ----------
// Estelas blancas suaves ancladas al mundo que viajan en la direccion REAL del viento (la misma que mueve la vegetacion),
// con cabeza brillante y cola fina; aparecen donde la rafaga local (mismo campo que el viento de la vegetacion) es fuerte.
// Algunas llevan una hoja que gira y se voltea (sprite en el plano de vision) en la cabeza.
void windFx(vec3 ro, vec3 rd, float sceneDist, Tod t, Bio b, float outdoors, inout vec3 color) {
#if defined DIM_OVERWORLD
    float vis = outdoors * (1.0 - t.night * 0.8);
    if (vis < 0.02 || WIND_STRENGTH <= 0.001) return;
    float tt = frameTimeCounter;
    vec2 wd2 = windDir();
    float amt = (WIND_STREAKS == 1) ? 0.5 : ((WIND_STREAKS == 2) ? 1.0 : 1.6);
    vec3 streakCol = mix(mix(vec3(0.96, 0.98, 1.0), vec3(1.0, 0.82, 0.70), t.dusk), vec3(0.55, 0.68, 1.0), t.night);
    vec3 acc = vec3(0.0);
    const int NL = (WIND_STREAKS == 1) ? 2 : 3;      // optimizacion: 2 capas en el nivel suave
    for (int i = 0; i < NL; i++) {
        float s = (i == 0) ? 7.0 : ((i == 1) ? 12.0 : 20.0);
        float d = (i == 0) ? 6.0 : ((i == 1) ? 12.0 : 22.0);
        vec3 P = ro + rd * d;
        vec3 cell = floor(P / s);
        vec3 h = hash33(cell);
        float on = step(0.22, hash13(cell + 11.3));
        float gust = swayGust(P);
        float strength = on * smoothstep(0.12, 0.50, gust + rainStrength * 0.4);
        if (strength > 0.01) {
            float travel = 0.28 * s;
            float speed = 4.0 + 5.0 * gust + 3.0 * rainStrength;
            float life = fract(tt * speed / travel + h.x);
            float fadeL = sin(life * PI);
            vec3 wdir = normalize(vec3(wd2.x, 0.12 * sin(tt * 0.7 + h.y * 6.2832), wd2.y));
            vec3 c = (cell + 0.3 + 0.4 * h) * s;
            vec3 head = c + wdir * (life - 0.5) * travel;
            float L = s * (0.22 + 0.20 * h.z) + 1.2 * gust;   // el trazo cabe casi entero en su celda (antes se cortaba en los bordes)
            vec3 tail = head - wdir * L;
            vec3 e = head - tail;
            vec3 w0 = ro - tail;
            float B = dot(rd, e);
            float C = dot(e, e);
            float Dd = dot(rd, w0);
            float E = dot(e, w0);
            float den = C - B * B;
            float ts = (abs(den) > 1e-4) ? clamp((E - B * Dd) / den, 0.0, 1.0) : 0.5;
            vec3 q = tail + e * ts;
            vec3 relq = q / s - cell;
            float cellFade = smoothstep(0.0, 0.16, min(min(min(relq.x, 1.0 - relq.x), min(relq.z, 1.0 - relq.z)), min(relq.y, 1.0 - relq.y)));   // se desvanece en el borde de la celda: sin cortes
            float along = dot(q - ro, rd);
            float wshell = 1.0 - smoothstep(0.0, s * 0.9, abs(along - d));
            if (along > 0.0) {
                float perp = length(q - ro - rd * along);
                float r = 0.07 + 0.0022 * along;
                float g = exp(-(perp * perp) / (r * r));
                float taper = pow(ts, 1.2);
                float occ = 1.0 - smoothstep(sceneDist - 2.0, sceneDist - 0.3, along);
                acc += streakCol * g * taper * fadeL * strength * wshell * occ * cellFade;
            }
#ifdef WIND_LEAVES
            if (h.z > 0.35) {
                vec3 hd = head - ro;
                float hl = length(hd);
                vec3 dv = hd / max(hl, 0.001);
                float facing = dot(rd, dv);
                if (facing > 0.0 && hl < sceneDist - 0.3) {
                    vec3 lr, lu;
                    astroBasis(dv, lr, lu);
                    vec2 p = vec2(dot(rd, lr), dot(rd, lu)) / facing * hl;      // metros en el plano de la hoja
                    p = rot2(p, tt * (1.5 + 2.0 * h.y) + h.x * 6.2832);         // giro
                    float tumble = 0.25 + 0.75 * abs(cos(tt * (1.1 + h.z) + h.y * 6.2832));   // volteo (se afina al girar de canto)
                    p.y /= tumble;
                    vec2 q2 = p / vec2(0.24, 0.10);
                    float dd = abs(q2.y) - (1.0 - q2.x * q2.x);
                    float cov = (1.0 - smoothstep(-0.05, 0.15, dd)) * step(abs(q2.x), 1.0);
                    float rib = 1.0 - smoothstep(0.0, 0.10, abs(q2.y));
                    float pick = fract(h.x * 7.31 + h.y * 3.17);
                    vec3 lc = (pick < 0.5) ? vec3(0.30, 0.48, 0.18) : ((pick < 0.8) ? vec3(0.75, 0.58, 0.20) : vec3(0.50, 0.14, 0.18));
                    lc = mix(lc, vec3(1.0, 0.72, 0.82), b.cherry);
                    lc *= (0.25 + 0.75 * lightLevel(t)) * (1.0 - 0.3 * rib);
                    vec3 relH = head / s - cell;
                    float headFade = smoothstep(0.0, 0.16, min(min(min(relH.x, 1.0 - relH.x), min(relH.z, 1.0 - relH.z)), min(relH.y, 1.0 - relH.y)));
                    float lf = cov * fadeL * strength * vis * headFade;
                    color = mix(color, lc, saturate(lf) * saturate(amt));
                }
            }
#endif
        }
    }
    color += acc * 2.2 * amt * vis * WIND_STRENGTH;
#endif
}

// ---------- luz volumetrica real con el mapa de sombras: rayos entre hojas, a traves de vidrio (teñidos) y agua ----------
float hgPhase(float cosT, float g) {
    float g2 = g * g;
    return (1.0 - g2) / pow(max(1.0 + g2 - 2.0 * g * cosT, 0.05), 1.5) * 0.0796;
}
vec3 volumetricLight(vec3 rd, float maxDist, Tod t, Bio b, float outdoors) {
#if defined DIM_OVERWORLD
    const int STEPS = (VOLUMETRIC_LIGHT == 1) ? 5 : ((VOLUMETRIC_LIGHT == 2) ? 8 : 12);
    float k = 0.030 * FOG_DENSITY * biomeFogMul(b) * (1.0 + rainStrength * 0.8 + 0.5 * t.dusk + 0.4 * t.night);
    if (isEyeInWater == 1) k *= 2.5;
    vec3 Lw = normalize(mat3(gbufferModelViewInverse) * shadowLightPosition);
    float ph = hgPhase(dot(rd, Lw), 0.62);
    float dMax = min(maxDist, 36.0);
    float stepLen = dMax / float(STEPS);
    float jit = hash12(gl_FragCoord.xy + 71.0);
    mat4 SM = shadowProjection * shadowModelView;
    vec3 acc = vec3(0.0);
    for (int i = 0; i < STEPS; i++) {
        vec3 pos = rd * ((float(i) + jit) * stepLen);
        vec4 sp = SM * vec4(pos, 1.0);
        sp.xy = shadowDistort(sp.xy);
        sp.xyz = sp.xyz * 0.5 + 0.5;
        if (sp.x <= 0.0 || sp.x >= 1.0 || sp.y <= 0.0 || sp.y >= 1.0 || sp.z >= 1.0) continue;
        float z = sp.z - 0.0008;
        float s1 = step(z, texture(shadowtex1, sp.xy).r);
        float s0 = step(z, texture(shadowtex0, sp.xy).r);
        vec3 lit = vec3(s1);
        if (s1 > 0.5 && s0 < 0.5) {            // vidrio / agua: la luz pasa teñida
            vec4 c0 = texture(shadowcolor0, sp.xy);
            lit = mix(vec3(1.0), c0.rgb, saturate(c0.a)) * 0.9;
        }
        acc += lit * stepLen * exp(-0.02 * float(i) * stepLen);
    }
    vec3 keyCol = keyLightColor(t);
    if (isEyeInWater == 1) keyCol *= vec3(0.45, 0.85, 0.95);
    return min(keyCol * acc * k * ph * 6.0, vec3(0.40));   // tope: los rayos nunca ciegan
#else
    return vec3(0.0);
#endif
}

void main() {
    vec2 uv = texcoord;
    float d0 = texture(depthtex0, uv).r;
    float d1 = texture(depthtex1, uv).r;
    vec3 vp0 = viewFromDepth(uv, d0);
    float dist = length(vp0);
    vec3 dirV = vp0 / max(dist, 1e-4);
    vec3 dirW = normalize(mat3(gbufferModelViewInverse) * dirV);
    vec3 feet0 = (gbufferModelViewInverse * vec4(vp0, 1.0)).xyz;
    vec3 wp = feet0 + cameraPosition;
    Tod t = getTod();
    Bio b = getBio();
    float outdoors = float(eyeBrightnessSmooth.y) / 240.0;
    float flash = lightningBoltPosition.w * (0.55 + 0.45 * hash12(vec2(floor(frameTimeCounter * 20.0), 3.0)));
    vec4 tr = texture(colortex3, uv);
    float isWater = step(0.8, tr.a);
    float isTrans = step(0.3, tr.a);
    bool isSky = d0 >= 0.99999;

    // refraccion del agua: desplaza la lectura de color con la normal de la ola (solo si sigue siendo agua)
    vec2 uvc = uv;
    vec2 refrOff = vec2(0.0);
    if (isTrans > 0.5 && d1 < 0.99999) {
        vec3 nw = tr.rgb * 2.0 - 1.0;
        float kW = (isWater > 0.5) ? 0.035 * WATER_DISTORTION : 0.0;
        // facetas cristalinas: micro-desviaciones estables ancladas al mundo (vidrio / hielo / agua)
        vec2 facet = (texture(noisetex, wp.xz * 0.8 + wp.y * 0.5).rg - 0.5) * 0.020 * float(REFRACTION) * ((isWater > 0.5) ? 0.5 : 1.0);
        vec2 offR = (nw.xy * kW + facet) / (1.0 + dist * 0.04);
#if WATER_TURBULENCE > 0
        if (isWater > 0.5) {   // lo sumergido se ve turbulento: ondulacion animada que crece con la profundidad del agua
            float thickT = saturate((length(viewFromDepth(uv, d1)) - dist) * 0.15);
            vec2 tw = texture(noisetex, uv * vec2(14.0 * viewWidth / viewHeight, 14.0) + frameTimeCounter * vec2(0.05, 0.03)).rg - 0.5;
            offR += tw * 0.020 * float(WATER_TURBULENCE) * thickT / (1.0 + dist * 0.02);
        }
#endif
        vec2 uvr = uv + offR;
        float want = (isWater > 0.5) ? 0.8 : 0.3;
        if (dot(offR, offR) > 0.0 && texture(colortex3, uvr).a > want && texture(depthtex1, uvr).r < 0.99999) {
            uvc = uvr;
            refrOff = offR;
        }
    }
    vec3 color = texture(colortex0, uvc).rgb;
#if WATER_TURBULENCE > 1
    if (isWater > 0.5 && d1 < 0.99999) {   // y algo borroso con la profundidad
        float thickB = saturate((length(viewFromDepth(uv, d1)) - dist) * 0.15);
        vec2 jb = vec2(0.0035, 0.0018) * float(WATER_TURBULENCE - 1) * thickB * (0.6 + 0.8 * texture(noisetex, uv * 6.0 + frameTimeCounter * 0.02).r);   // desplazamiento suave y determinista: sin ruido por pixel
        color = (color + texture(colortex0, uvc + jb).rgb + texture(colortex0, uvc - jb).rgb) / 3.0;
    }
#endif
#if REFRACTION >= 2
    if (dot(refrOff, refrOff) > 0.0) {   // dispersion: R, G y B se doblan distinto (arcoiris en los bordes)
        float dsp = 0.35 * float(REFRACTION - 1);
        color = vec3(texture(colortex0, uv + refrOff).r, texture(colortex0, uv + refrOff * (1.0 + 0.5 * dsp)).g, texture(colortex0, uv + refrOff * (1.0 + dsp)).b);
    }
#endif

    if (isSky) {
        color = skyFull(dirW, t, b);
        color += vec3(0.45, 0.50, 0.85) * flash * 0.5;
    } else {
        vec4 n1 = texture(colortex1, uv);
        vec3 nV1 = normalize(n1.rgb * 2.0 - 1.0);
        vec2 lm = texture(colortex2, uv).rg;
        int cls = int(n1.a * 15.0 + 0.5);

        // ambient occlusion (solo superficies opacas)
#ifdef AMBIENT_OCCLUSION
        if (isTrans < 0.5 && d1 < 0.99999 && dist < 80.0) {
            float ao = ssaoAt(uv, vp0, nV1);
            vec3 occTint = vec3(0.72, 0.68, 0.92);
            color = mix(color * occTint, color, mix(1.0, ao, 0.35)) * mix(1.0, ao, 0.65 * AO_STRENGTH);
        }
#endif
        // sombras de contacto
#if CONTACT_SHADOWS > 0
        if (isTrans < 0.5 && d1 < 0.99999 && dist < 40.0) {
            float ndlC = dot(nV1, normalize(shadowLightPosition));
            if (ndlC > 0.0 && lm.y > 0.4) {
                float cs = contactShadow(vp0, nV1);
                color *= 1.0 - cs * 0.42 * saturate(ndlC * 2.0) * smoothstep(0.4, 0.9, lm.y) * (1.0 - t.night * 0.6);
            }
        }
#endif
        // reflejos de materiales: metal, cristal y minerales reflejan el mundo
#if REFLECTIVE_MATERIALS > 0
        if (isTrans < 0.5 && d1 < 0.99999 && (cls == M_METAL || cls == M_CRYSTAL || cls == M_SULFUR || cls == M_CINNABAR)) {
            vec3 reflM = reflectionColor(vp0, nV1, t, b, outdoors, (cls == M_METAL) ? 0.35 : 0.28, (REFLECTIVE_MATERIALS > 1 || MIRROR_REFLECTIONS > 0));
            float FM = mix(0.18 + 0.45 * MIRROR_K, 1.0, fresnelPow(dot(nV1, -dirV), 4.0));
            float gM = ((cls == M_METAL) ? 0.70 : 0.45) + 0.25 * MIRROR_K;
            vec3 hueM = color / max(luma(color), 0.12);
#if IRIDESCENCE > 0
            reflM = mix(reflM, reflM * (0.45 + 1.1 * iridescence(dot(nV1, -dirV), wp)), ((cls == M_METAL) ? 0.08 : 0.28) * float(IRIDESCENCE));
#endif
            color = mix(color, reflM * clamp(hueM, vec3(0.4), vec3(1.6)), saturate(FM * gM * SSR_STRENGTH));
        }
#endif
        // espejos suaves: piedra, madera, nieve y suelos reflejan el escenario muy difuminado en angulos rasantes
#if SOFT_MIRRORS > 0
        if (isTrans < 0.5 && d1 < 0.99999 && dist < 24.0 && (cls == M_STONE || cls == M_WOOD || cls == M_SNOW || cls == M_POP || cls == M_NONE)) {
            float FS = fresnelPow(dot(nV1, -dirV), 4.0);
            if (FS > 0.12) {
                float gS = (cls == M_STONE) ? 0.30 : ((cls == M_WOOD) ? 0.20 : ((cls == M_SNOW) ? 0.30 : ((cls == M_POP) ? 0.35 : 0.12)));
                vec3 reflS = reflectionColor(vp0, nV1, t, b, outdoors, 0.90, (SOFT_MIRRORS > 1));
                color = mix(color, reflS, saturate(FS * gS * 0.55 * SSR_STRENGTH) * (1.0 - smoothstep(14.0, 24.0, dist)));
            }
        }
#endif
        // suelo mojado por la lluvia: charcos que reflejan
#ifdef WEATHER_EFFECTS
        if (isTrans < 0.5 && wetness > 0.02) {
            vec3 nW1 = mat3(gbufferModelViewInverse) * nV1;
            float pud = smoothstep(0.50, 0.66, texture(noisetex, wp.xz * 0.045).g);
            float wm = wetness * step(0.8, nW1.y) * smoothstep(0.7, 0.95, lm.y) * mix(0.55, 1.0, pud);
            if (wm > 0.03) {
                vec2 rg = rainRipples(wp.xz * 0.9) + rainRipples(wp.xz * 1.7 + 17.0);   // gotas: pequenas ondas suaves que deforman el reflejo
                vec3 nRip = normalize(nV1 + (mat3(gbufferModelView) * vec3(rg.x, 0.0, rg.y)) * 0.30 * rainStrength * mix(0.4, 1.0, pud));
                vec3 refl = reflectionColor(vp0, nRip, t, b, outdoors, 0.10, true);          // suelo mojado: casi espejo, muy poco difuso
                float F = mix(0.22 + 0.35 * MIRROR_K, 1.0, fresnelPow(dot(nV1, -dirV), 3.0));
                color *= 1.0 - 0.18 * wm;                                         // el suelo mojado se oscurece y brilla
#if IRIDESCENCE > 0
                {   // pelicula arcoiris tipo aceite sobre los charcos
                    float film = smoothstep(0.35, 0.75, texture(noisetex, wp.xz * 0.2 + 0.5).r) * pud;
                    refl = mix(refl, refl * (0.40 + 1.2 * iridescence(dot(nV1, -dirV), wp)), saturate(film * 0.35 * float(IRIDESCENCE)));
                }
#endif
                color = mix(color, refl, saturate((F * wm * 0.90 + wm * pud * 0.30) * SSR_STRENGTH));
                // anillos de gotas de lluvia sobre los charcos
                vec2 rp = wp.xz * 0.7;
                vec2 rf = fract(rp) - 0.5;
                vec2 rc = floor(rp);
                float rph = fract(frameTimeCounter * 0.9 + hash12(rc));
                float rq = (length(rf) - rph * 0.45) * 14.0;
                float ring = exp(-rq * rq) * (1.0 - rph) * step(0.35, hash12(rc + 3.0));
                color += vec3(0.70, 0.80, 1.00) * ring * 0.06 * wm * pud * rainStrength;
            }
        }
#endif
        // reflejo del agua (Fresnel)
        if (isWater > 0.5) {
            vec3 nVw = normalize(tr.rgb * 2.0 - 1.0);
            vec3 refl = reflectionColor(vp0, nVw, t, b, outdoors, 0.12, (WATER_REFLECTIONS > 0 || MIRROR_REFLECTIONS > 0));
#if IRIDESCENCE > 0
            refl = mix(refl, refl * (0.45 + 1.1 * iridescence(dot(nVw, -dirV), wp)), 0.16 * float(IRIDESCENCE));
#endif
            float F = mix(0.08 + 0.35 * MIRROR_K, 1.0, fresnelPow(dot(nVw, -dirV), 4.0));
            color = mix(color, refl, saturate(F * (0.85 + 0.12 * MIRROR_K) * SSR_STRENGTH));
        } else if (isTrans > 0.5) {
            vec3 nVg = normalize(tr.rgb * 2.0 - 1.0);
            float F = fresnelPow(dot(nVg, -dirV), 4.0);
            vec3 reflG = reflectionColor(vp0, nVg, t, b, outdoors, 0.20, (WATER_REFLECTIONS > 0 || MIRROR_REFLECTIONS > 0));
#if IRIDESCENCE > 0
            reflG = mix(reflG, reflG * (0.45 + 1.1 * iridescence(dot(nVg, -dirV), wp)), 0.22 * float(IRIDESCENCE));
#endif
            color = mix(color, reflG, saturate(mix(0.06, 1.0, F) * (0.40 + 0.45 * MIRROR_K) * SSR_STRENGTH));
#if REFRACTION > 0
            {   // destellos cristalinos: red de luz con tono arcoiris dentro del vidrio / hielo
                float c1n = texture(noisetex, wp.xz * 0.38 + wp.y * 0.11 + frameTimeCounter * 0.030).r;
                float c2n = texture(noisetex, wp.xz * 0.50 + wp.y * 0.11 - frameTimeCounter * 0.041 + 0.37).r;
                float webG = pow(saturate(1.0 - abs(c1n - c2n) * 3.2), 5.0);
                color += rainbowHue(webG * 0.8 + dot(nVg, -dirV)) * webG * 0.16 * float(REFRACTION) * (0.4 + 0.6 * lightLevel(t));
            }
#endif
        }

        // ---- niebla en capas con ruido animado, alturas y bolsas sobrenaturales ----
#if defined DIM_NETHER
        float dens = 0.012;
#elif defined DIM_END
        float dens = 0.0025;
#else
        float dens = 0.0045 * biomeFogMul(b);
#endif
        dens *= FOG_DENSITY;
        dens *= 1.0 + rainStrength * 1.6 + thunderStrength * 0.6 + t.night * 0.5 + t.dusk * 0.25;
        float hf = exp(-max(wp.y - 62.0, 0.0) * 0.022);
        dens *= mix(1.0, hf, 0.6);
        vec2 fp = wp.xz * 0.035 + vec2(1.0, 0.6) * frameTimeCounter * 0.012 * FOG_ANIMATION;
        float fn = texture(noisetex, fp).g * 0.7 + texture(noisetex, fp * 2.3 + 0.37).g * 0.3;
        dens *= 1.0 + (fn - 0.5) * 1.1 * ATMOSPHERIC_NOISE;
        float caveF = 1.0 - smoothstep(0.1, 0.5, outdoors);
        dens *= 1.0 + caveF * 1.2;
        float fogAmt = 1.0 - exp(-max(dist - 8.0, 0.0) * dens);
#ifdef LAYERED_HAZE
        {   // la bruma se escalona en planos de profundidad pintados
            float fb = fogAmt * 4.0;
            float stepped = (floor(fb) + smoothstep(0.25, 0.75, fract(fb))) / 4.0;
            fogAmt = mix(fogAmt, stepped, 0.40 * (1.0 - REAL_K));
        }
#endif
        vec3 fogCol = fogBaseColor(dirW, t, b);
#if defined DIM_OVERWORLD
        vec3 caveCol = mix(vec3(0.03, 0.04, 0.07), vec3(0.20, 0.18, 0.03), b.sulfur);
        fogCol = mix(fogCol, caveCol, caveF * 0.8);
        float pk = smoothstep(0.52, 0.82, texture(noisetex, wp.xz * 0.022 + vec2(0.2, 0.7) * frameTimeCounter * 0.01 * FOG_ANIMATION).g)
                 * SUPERNATURAL_FOG * saturate(t.night * 0.9 + b.swamp * 0.6 + b.dark * 0.5 + caveF * 0.2);
        vec3 pcol = mix(vec3(0.55, 0.15, 0.75), vec3(0.10, 0.70, 0.80), texture(noisetex, wp.xz * 0.017 + 0.5).r);
        fogCol = mix(fogCol, pcol * 0.45, pk * 0.6);
        fogAmt = saturate(fogAmt + pk * 0.25 * (1.0 - exp(-dist * 0.03)));
#endif
        fogCol += vec3(0.40, 0.45, 0.80) * flash * 0.35;
        color = mix(color, fogCol, fogAmt);
        color += vec3(0.40, 0.45, 0.80) * flash * 0.25 * outdoors * (1.0 - fogAmt);
    }

    // ---- particulas flotantes ----
#ifdef AMBIENT_MOTES
    if (isEyeInWater == 0) color += motes(cameraPosition, dirW, isSky ? 1000.0 : dist, t, b, outdoors);
    else if (isEyeInWater == 1) color += planktonFx(cameraPosition, dirW, isSky ? 60.0 : dist);
#endif
#if WIND_STREAKS > 0
    if (isEyeInWater == 0) windFx(cameraPosition, dirW, isSky ? 1000.0 : dist, t, b, outdoors, color);
#endif
#if VOLUMETRIC_LIGHT > 0
    if (isEyeInWater != 2) color += volumetricLight(dirW, isSky ? 36.0 : dist, t, b, outdoors);
#endif

    // ---- medios en los que esta la camara ----
    if (isEyeInWater == 1) {
        float wd = 1.0 - exp(-(isSky ? 60.0 : dist) * 0.07);
        vec3 wfog = mix(vec3(0.02, 0.14, 0.18), vec3(0.04, 0.06, 0.04), b.swamp) * (0.25 + 0.75 * outdoors);
        wfog = mix(wfog, vec3(0.16, 0.16, 0.03), b.sulfur);
        float cs = texture(noisetex, wp.xz * 0.15 + vec2(frameTimeCounter * 0.05, 0.0)).r;
        color = mix(color * vec3(0.55, 0.85, 0.95), wfog, wd) * (0.88 + 0.24 * smoothstep(0.4, 0.7, cs) * outdoors);
    } else if (isEyeInWater == 2) {
        color = mix(color * vec3(1.0, 0.40, 0.20), vec3(0.95, 0.22, 0.02), 1.0 - exp(-(isSky ? 30.0 : dist) * 0.9));
    } else if (isEyeInWater == 3) {
        color = mix(color, vec3(0.80, 0.88, 0.95), 1.0 - exp(-(isSky ? 30.0 : dist) * 0.8));
    }
    color = mix(color, vec3(0.0), saturate(blindness) * (1.0 - exp(-(isSky ? 30.0 : dist) * 0.5)));
    outColor = vec4(color, 1.0);
}
