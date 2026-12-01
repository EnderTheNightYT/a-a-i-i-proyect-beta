// ABERRANT DREAMS - sky.glsl : cielo completo dibujado en composite (sustituye al cielo vanilla donde depth == 1).
// Requiere settings + common + atmo.
#ifndef AD_SKY_GLSL
#define AD_SKY_GLSL

vec3 starField(vec3 dir, float amount) {
    vec3 sp = dir * 70.0;
    vec3 cell = floor(sp);
    vec3 h = hash33(cell);
    vec3 c = cell + 0.25 + 0.5 * h;
    float d = length(sp - c);
    float on = step(0.965, hash13(cell + 7.0));
    float tw = 0.65 + 0.35 * sin(frameTimeCounter * (0.8 + h.x * 2.2) + h.y * 40.0);
    float s = on * (1.0 - smoothstep(0.0, 0.20, d)) * tw * (0.35 + 0.65 * h.z);
    vec3 col = mix(vec3(0.85, 0.90, 1.0), vec3(1.0, 0.75, 0.55), h.x);
    float odd = step(0.93, h.y);                     // estrellas "equivocadas": rosa / cian
    col = mix(col, mix(vec3(1.0, 0.25, 0.6), vec3(0.2, 0.9, 1.0), h.z), odd);
    return col * s * amount * 2.2;
}

vec2 skyUV(vec3 dir) { return vec2(atan(dir.z, dir.x) * (3.0 / 6.2831853), dir.y * 1.4); }

vec3 nebula(vec3 dir, float amount) {
    vec2 uv = skyUV(dir);
    // multiplicadores ENTEROS en el acimut: el ruido casa exactamente en la costura (antes habia un corte visible)
    float n = texture(noisetex, uv * vec2(1.0, 0.9) + vec2(0.13, 0.07)).g;
    float n2 = texture(noisetex, uv * vec2(2.0, 2.1) + vec2(0.55, 0.31)).g;
    float band = exp(-pow(dot(dir, normalize(vec3(0.30, 0.25, -0.90))) * 2.6, 2.0));
    float k = band * smoothstep(0.35, 0.85, n) * (0.5 + 0.5 * n2);
    vec3 col = mix(vec3(0.35, 0.10, 0.55), vec3(0.05, 0.35, 0.45), n2);
    return col * k * amount * 0.85;
}

// ---------- nubes volumetricas translucidas con forma (sustituyen a las vanilla) ----------
float cloudDensity(vec2 uv, float cov) {
    float warp = texture(noisetex, uv * 0.07 + 0.31).r;
    float shape = texture(noisetex, uv * 0.12 + (warp - 0.5) * 0.35 + 0.17).g * 0.68 + texture(noisetex, uv * 0.34 + (warp - 0.5) * 0.5).g * 0.32;
    return smoothstep(cov, cov + 0.20, shape);
}

vec4 cloudLayer(vec3 dir, Tod t, Bio b) {
    float h = dir.y;
    if (h < 0.015) return vec4(0.0);
    const int NS = (VOLUMETRIC_CLOUDS == 1) ? 2 : ((VOLUMETRIC_CLOUDS == 2) ? 3 : 4);
    vec2 p = dir.xz / (h + 0.10);
    vec2 uv = p * 0.55 + vec2(0.55, 0.25) * frameTimeCounter * 0.010 * (1.0 + 2.0 * rainStrength);
    float cov = mix(0.60, 0.40, saturate(0.25 + rainStrength * 0.9 + thunderStrength * 0.4 + b.swamp * 0.3 + b.dark * 0.2));
    float dens = cloudDensity(uv, cov);
    if (dens < 0.003) return vec4(0.0);
    vec3 Lc = normalize(mix(t.sunW, t.moonW, t.night));
    vec2 ls = normalize(Lc.xz + vec2(1e-4)) * 0.045 * (1.0 - clamp(Lc.y, 0.0, 1.0) * 0.5);
    float occ = 0.0;
    for (int i = 1; i <= NS; i++) occ += cloudDensity(uv + ls * float(i), cov);
    occ /= float(NS);
    float lit = 1.0 - occ * 0.85;                                  // autosombra: lo que queda del lado opuesto al sol
    float rim = dens * (1.0 - dens) * 4.0;                         // borde fino = zona translucida
    float silver = rim * pow(saturate(dot(dir, Lc)), 3.0);         // borde plateado contra el sol
    vec3 sunCol = mix(vec3(1.0, 0.92, 0.80), mix(vec3(1.0, 0.45, 0.25), vec3(1.0, 0.62, 0.58), t.rising), t.dusk);
    vec3 lightCol = sunCol * (1.0 - t.night) + vec3(0.40, 0.48, 0.85) * 0.35 * t.night;
    vec3 base = skyGradient(dir, t);
    vec3 shadCol = base * 0.55 + vec3(0.03, 0.02, 0.05);
    vec3 litCol = lightCol * (0.30 + 0.70 * lightLevel(t)) + base * 0.5;
    vec3 col = mix(shadCol, litCol, lit) + lightCol * silver * 0.8;
    col = mix(col, vec3(luma(col)) * 0.55, saturate(rainStrength) * 0.8);
    float alpha = dens * 0.85 * smoothstep(0.02, 0.30, h);
    return vec4(col, alpha);
}

bool gSkyNoDiscs = false;   // los reflejos NO repiten el disco del sol/luna (evita el "segundo sol" en agua y metal; el brillo lo da el destello especular)

vec3 skyFull(vec3 dir, Tod t, Bio b) {
#if defined DIM_NETHER
    float h = dir.y;
    vec3 base = mix(vec3(0.24, 0.045, 0.03), fogColor * vec3(1.0, 0.7, 0.7) * 0.9, 0.55);
    vec2 uvn = dir.xz / (abs(dir.y) + 0.45) * 0.3 + frameTimeCounter * 0.004;
    float smoke = 0.85 + 0.30 * texture(noisetex, uvn).g;
    return base * mix(0.65, 1.30, pow(1.0 - saturate(abs(h)), 2.0)) * smoke;
#elif defined DIM_END
    float h = dir.y * 0.5 + 0.5;
    vec3 col = mix(vec3(0.060, 0.025, 0.105), vec3(0.012, 0.005, 0.030), smoothstep(0.2, 1.0, h));
    col += nebula(dir, 1.6);
    col += starField(dir, 1.4);
    // sigilo geometrico (art deco): anillos concentricos y radios que giran muy despacio
    vec3 c = normalize(vec3(0.18, 0.85, 0.28));
    float cd = dot(dir, c);
    float th = acos(clamp(cd, -1.0, 1.0));
    float ring = (1.0 - smoothstep(0.0, 0.012, abs(th - 0.30))) + (1.0 - smoothstep(0.0, 0.008, abs(th - 0.46))) * 0.7 + (1.0 - smoothstep(0.0, 0.006, abs(th - 0.60))) * 0.5;
    vec3 tg = normalize(cross(c, vec3(0.0, 0.0, 1.0)));
    vec3 bt = cross(c, tg);
    float ang = atan(dot(dir, bt), dot(dir, tg)) + frameTimeCounter * 0.02;
    float spoke = (1.0 - smoothstep(0.0, 0.035, 0.5 - abs(fract(ang * (12.0 / 6.2831853)) - 0.5))) * step(th, 0.60) * step(0.14, th);
    float sig = saturate(ring + spoke * 0.6) * smoothstep(0.0, 0.2, cd);
    col += vec3(0.65, 0.25, 0.95) * sig * 0.55;
    return col;
#else
    vec3 sdir = dir;
#ifdef PAINTERLY_FILTER
    float azP = atan(dir.z, dir.x) * (3.0 / 6.2831853);
    {   // cielo expresionista: las bandas de color ondulan como pinceladas arremolinadas
        float sw = texture(noisetex, vec2(azP * 2.0 + frameTimeCounter * 0.004, dir.y * 1.5)).g;
        sdir = normalize(vec3(dir.x, dir.y + (sw - 0.5) * 0.05 * PAINT_STRENGTH * (1.0 - REAL_K), dir.z));
    }
#endif
    vec3 c = skyGradient(sdir, t);
#ifdef PAINTERLY_FILTER
    c *= 1.0 + (texture(noisetex, vec2(azP * 6.0, dir.y * 3.0 + 0.2)).b - 0.5) * 0.10 * PAINT_STRENGTH * (1.0 - REAL_K);
#endif
    vec4 bt = biomeTint(b);
    c = mix(c, bt.rgb * (0.12 + 0.88 * lightLevel(t)), bt.w * 0.30 * pow(1.0 - saturate(dir.y), 3.0));
    float clear = 1.0 - saturate(rainStrength * 1.2 + thunderStrength);
    // estrellas y nebulosa de noche
    float nightAmt = t.night * clear;
    c += starField(dir, nightAmt);
    c += nebula(dir, nightAmt);
#ifdef NIGHT_AURORA
    {
        float au = t.night * clear * smoothstep(0.08, 0.35, dir.y);
        if (au > 0.01) {
            float tt = frameTimeCounter * 0.02;
            float th = atan(dir.z, dir.x);
            float az = th * (3.0 / 6.2831853);                          // acimut: 3 repeticiones EXACTAS del ruido
            float curtain = texture(noisetex, vec2(az + tt, dir.y * 0.35 + 0.3 * sin(th * 4.0 + tt * 3.0))).g;
            float bandY = (dir.y - 0.32 - 0.10 * sin(th * 6.0 + tt * 4.0)) * 4.5;
            float band = exp(-bandY * bandY);
            float ray = smoothstep(0.35, 0.80, curtain);
            vec3 acol = mix(vec3(0.10, 0.95, 0.55), vec3(0.75, 0.20, 0.95), smoothstep(0.2, 0.8, texture(noisetex, vec2(az * (2.0 / 3.0), dir.y * 0.5) + 0.7).r));
            c += acol * band * ray * au * 0.50;
        }
    }
#endif
    // sol: cuadrado, como en Minecraft
    vec3 r, u;
    astroBasis(t.sunW, r, u);
    float cs = dot(dir, t.sunW);
    if (!gSkyNoDiscs && cs > 0.0) {
        vec2 p = vec2(dot(dir, r), dot(dir, u)) / cs;
        float sq = max(abs(p.x), abs(p.y));
        float disc = 1.0 - smoothstep(0.085, 0.092, sq);
        vec3 sc = mix(vec3(1.0, 0.90, 0.70), vec3(1.0, 0.45, 0.25), t.dusk);
        c += sc * disc * mix(1.10, 1.55, t.dusk) * (1.0 - 0.85 * saturate(rainStrength));
#ifdef ART_DECO_SKY
        {   // sol naciente art deco: abanico de rayos escalonados alrededor del sol
            float rr = length(p);
            float angS = atan(p.y, p.x);
            float fan = smoothstep(0.35, 0.65, 0.5 + 0.5 * cos(angS * 16.0 + frameTimeCounter * 0.03));
            float fall = exp(-rr * 3.0) * smoothstep(0.09, 0.16, rr);
            c += sc * fan * fall * (t.dusk * 0.35 + t.day * 0.06) * (1.0 - saturate(rainStrength));
        }
#endif
    }
    // luna redonda con fase y crateres
    astroBasis(t.moonW, r, u);
    float cm = dot(dir, t.moonW);
    if (!gSkyNoDiscs && cm > 0.0) {
#ifdef ART_DECO_SKY
        {   // anillo de halo fino alrededor de la luna
            vec2 hp = vec2(dot(dir, r), dot(dir, u)) / cm;
            float ring = 1.0 - smoothstep(0.0, 0.014, abs(length(hp) - 0.42));
            c += vec3(0.55, 0.65, 1.0) * ring * t.night * clear * 0.10;
        }
#endif
        vec2 q = vec2(dot(dir, r), dot(dir, u)) / cm / 0.075;
        float rr = dot(q, q);
        if (rr < 1.0) {
            vec3 nrm = vec3(q, sqrt(1.0 - rr));
            float ph = float(moonPhase) * 0.785398;
            vec3 l = vec3(sin(ph), 0.0, cos(ph));
            float lit = smoothstep(-0.05, 0.20, dot(nrm, l));
            float crater = 0.78 + 0.22 * texture(noisetex, q * 0.35 + 0.5).g;
            float edge = 1.0 - smoothstep(0.90, 1.0, rr);
            c = mix(c, vec3(0.86, 0.88, 0.80) * 1.5 * crater * lit + vec3(0.05, 0.06, 0.10), edge * clear * smoothstep(0.0, 0.40, t.night));
        }
    }
#ifdef RAINBOW
    {   // arcoiris: arco a ~42 grados del punto antisolar, solo con el suelo aun mojado, poca lluvia y sol bajo
        float rb = saturate(wetness * 1.4) * (1.0 - saturate(rainStrength * 1.6)) * smoothstep(0.02, 0.30, t.sunH) * (1.0 - smoothstep(0.50, 0.80, t.sunH));
        if (rb > 0.01 && dir.y > -0.05) {
            float ang = acos(clamp(dot(dir, -t.sunW), -1.0, 1.0));
            float x = (ang - 0.66) / 0.075;                    // 0 interior (violeta) ... 1 exterior (rojo)
            if (x > -0.2 && x < 1.2) {
                float prof = smoothstep(-0.2, 0.1, x) * (1.0 - smoothstep(0.9, 1.2, x));
                vec3 spec = vec3(smoothstep(0.50, 1.0, x), max(1.0 - abs(x - 0.5) * 2.4, 0.0), 1.0 - smoothstep(0.0, 0.50, x));
                c += spec * prof * rb * 0.38 * saturate(dir.y * 4.0 + 0.3);
            }
        }
    }
#endif
#if VOLUMETRIC_CLOUDS > 0
    {
        vec4 cl = cloudLayer(dir, t, b);
        c = mix(c, cl.rgb, cl.a);
    }
#endif
    return c;
#endif
}

#endif
