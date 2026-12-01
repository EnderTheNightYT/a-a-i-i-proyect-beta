// ABERRANT DREAMS - lighting.glsl : sombras, iluminacion pictorica, cel shading y materiales (solo fragment shaders).
// Requiere settings.glsl + common.glsl + atmo.glsl.
#ifndef AD_LIGHTING_GLSL
#define AD_LIGHTING_GLSL

uniform sampler2D shadowtex0;
uniform sampler2D shadowtex1;
uniform sampler2D shadowcolor0;
uniform sampler2D shadowcolor1;
uniform mat4 shadowModelView;
uniform mat4 shadowProjection;

// ---------------- cel shading ----------------
float celBand(float x, float bands, float soft) {
    x = saturate(x);
    float f = x * bands;
    float i = floor(f);
    float s = smoothstep(0.5 - soft * 0.5, 0.5 + soft * 0.5, f - i);
    return min((i + s) / bands, 1.0);
}
float celLight(float x) {
#ifdef CEL_SHADING
    return mix(celBand(x, float(CEL_BANDS), CEL_SOFTNESS), saturate(x), 0.85 * REAL_K);
#else
    return saturate(x);
#endif
}

// ---------------- sombras con PCF rotado ----------------
const vec2 PDISK[8] = vec2[8](vec2(0.00, 0.00), vec2(0.70, 0.10), vec2(-0.45, 0.62), vec2(-0.30, -0.70), vec2(0.40, -0.65), vec2(0.95, -0.35), vec2(-0.92, 0.12), vec2(0.15, 0.95));

// color de la luz que atraviesa vidrio/agua y bandera de agua (los escribe shadowAt; los lee shadeSurface)
vec3 gShadowTint = vec3(1.0);
float gShadowWater = 0.0;

float shadowAt(vec3 feet, vec3 nW, float ndl, vec2 fc, float lmY) {
#if defined DIM_NETHER || defined DIM_END
    return 1.0;
#else
    gShadowTint = vec3(1.0);
    gShadowWater = 0.0;
    float fade = smoothstep(0.80, 1.0, length(feet.xz) / shadowDistance);
    vec3 p = feet + nW * (0.07 + 0.12 * (1.0 - saturate(ndl)));
    vec4 sp = shadowProjection * (shadowModelView * vec4(p, 1.0));
    sp.xy = shadowDistort(sp.xy);
    sp.xyz = sp.xyz * 0.5 + 0.5;
    float lit = 1.0;
    if (sp.x > 0.0 && sp.x < 1.0 && sp.y > 0.0 && sp.y < 1.0 && sp.z < 1.0) {
        float d = length(sp.xy * 2.0 - 1.0);
        float bias = 0.0004 + 0.0012 * d * d;
        float z = sp.z - bias;
        float texel = 1.0 / float(shadowMapResolution);
    #ifdef COLORED_SHADOWS
        {
            float s1c = step(z, texture(shadowtex1, sp.xy).r);
            float s0c = step(z, texture(shadowtex0, sp.xy).r);
            if (s1c - s0c > 0.5) {   // solo un translucido (vidrio, agua) bloquea la luz: la tiñe
                vec4 c0 = texture(shadowcolor0, sp.xy);
                gShadowTint = mix(vec3(1.0), c0.rgb, saturate(c0.a)) * 0.95;
                gShadowWater = texture(shadowcolor1, sp.xy).r;
            }
        }
    #endif
    #if SHADOW_FILTER == 0
        lit = step(z, texture(shadowtex1, sp.xy).r);
    #else
        float a = hash12(fc) * 6.2831853;
        float ca = cos(a), sa = sin(a);
        mat2 R = mat2(ca, sa, -sa, ca);
        #if SHADOW_FILTER == 1
        const int TAPS = 4; float rad = 1.4;
        #else
        const int TAPS = 8; float rad = 1.9;
        #endif
        float acc = 0.0;
        for (int i = 0; i < TAPS; i++) {
            vec2 o = R * PDISK[i] * texel * rad;
            acc += step(z, texture(shadowtex1, sp.xy + o).r);
        }
        lit = acc / float(TAPS);
    #endif
    }
    return mix(lit, smoothstep(0.35, 0.9, lmY), fade);
#endif
}

// ---------------- luces de color (neon) ----------------
vec3 neonHue(float n) {
    vec3 a = vec3(1.00, 0.16, 0.52); // rosa electrico
    vec3 b = vec3(0.05, 0.85, 1.00); // cian
    vec3 c = vec3(0.58, 1.00, 0.10); // verde acido
    vec3 d = vec3(0.55, 0.18, 1.00); // violeta
    float s = fract(n) * 4.0;
    if (s < 1.0) return mix(a, b, s);
    if (s < 2.0) return mix(b, c, s - 1.0);
    if (s < 3.0) return mix(c, d, s - 2.0);
    return mix(d, a, s - 3.0);
}

// Luz de bloque: calida por defecto; en bolsas de baja frecuencia derivan hacia neon, sobre todo de noche / en interiores.
vec3 blockLightColor(vec3 wp, float sk, Tod t) {
    vec3 warm = vec3(1.00, 0.60, 0.28);
    float rn = texture(noisetex, wp.xz * 0.010 + wp.y * 0.006 + vec2(0.37, 0.11)).r;
    float rh = texture(noisetex, wp.zx * 0.007 - wp.y * 0.004 + vec2(0.71, 0.23)).g;
    float gate = 1.0 - t.day * sk;
    float m = NEON_AMBIENT * smoothstep(0.50, 0.75, rn) * 0.45 * gate;
    return mix(warm, neonHue(rh * 1.3) * 1.15, saturate(m));
}

// grupo de entidad -> color de luz de contorno
vec3 entityRim(int eid, Tod t) {
    if (eid == 301) return vec3(0.95, 0.20, 0.95);
    if (eid == 302) return vec3(0.55, 1.00, 0.20);
    if (eid == 303) return vec3(0.30, 0.90, 1.00);
    if (eid == 305) return vec3(1.00, 0.85, 0.20);
    return mix(vec3(1.0, 0.75, 0.50), vec3(0.35, 0.55, 1.0), t.night);
}

// Tratamiento de albedo por clase de material (pintura, grabado, mineral).
vec3 treatAlbedo(vec3 a, int cls, vec3 wp, vec3 nW, Bio b) {
#ifdef PAINTERLY_FILTER
    vec2 puv = (abs(nW.y) > 0.7) ? wp.xz : ((abs(nW.x) > 0.7) ? wp.zy : wp.xy);
    float br = texture(noisetex, puv / 12.0).b * 0.6 + texture(noisetex, puv / 4.0 + 0.5).b * 0.4;
    float amt = 0.14;
    if (cls == M_STONE || cls == M_CINNABAR) amt = 0.30;
    else if (cls == M_WOOD) amt = 0.22;
    else if (cls == M_FOLIAGE) amt = 0.25;
    a *= 1.0 + (br - 0.5) * amt * 2.0 * PAINT_STRENGTH;
#endif
    if (cls == M_FOLIAGE) {
#ifdef LEAF_VARIATION
        {
            float vn = texture(noisetex, wp.xz * 0.015 + 0.3).r;
            float au = smoothstep(0.66, 0.82, vn) * 0.42 * (1.0 - b.swamp * 0.7) * (1.0 - b.snow);
            vec3 tintA = mix(vec3(1.15, 0.85, 0.40), vec3(1.0, 0.45, 0.40), smoothstep(0.2, 0.8, texture(noisetex, wp.xz * 0.011 + 0.7).g));
            a *= mix(vec3(1.0), tintA, au);
        }
#endif
        a *= vec3(0.84, 0.97, 0.78);
        a = satur(a, 0.90);
        a *= mix(vec3(1.0), vec3(0.90, 0.85, 0.98), b.swamp);
    } else if (cls == M_STONE) {
        a = satur(a, 0.85) * vec3(0.95, 0.97, 1.03);
    } else if (cls == M_WOOD) {
        a *= vec3(1.05, 0.95, 0.84);
    } else if (cls == M_METAL) {
        a = satur(a, 1.10);
    } else if (cls == M_SULFUR) {
        a = satur(a, 1.25) * vec3(1.05, 1.0, 0.80);
    } else if (cls == M_CINNABAR) {
        a = satur(a, 1.20) * vec3(1.05, 0.90, 0.90);
    } else if (cls == M_POP) {
        a = satur(a, 1.12);
    }
    return a;
}

// ---------------- sombreado principal ----------------
// albedo: color de textura * tinte; nV/nW: normal vista/mundo; lm: lightmap remapeado (x bloque, y cielo);
// viewPos: posicion en vista; wp: posicion para ruido pictorico; sh: factor de sombra 0..1; eid: id de entidad (0 si no aplica)
vec3 shadeSurface(vec3 albedoIn, int cls, vec3 nV, vec3 nW, vec2 lm, vec3 viewPos, vec3 wp, float sh, vec2 fc, int eid, out float emission) {
    Tod t = getTod();
    Bio b = getBio();
    vec3 albedo = treatAlbedo(albedoIn, cls, wp, nW, b);
#ifdef WEATHER_EFFECTS
    albedo *= 1.0 - 0.16 * wetness * lm.y * (0.5 + 0.5 * saturate(nW.y));
#endif
    vec3 V = -normalize(viewPos);
    vec3 Lv = normalize(shadowLightPosition);
    float sk = lm.y;
    float bl = lm.x;
    vec2 puvG = (abs(nW.y) > 0.7) ? wp.xz : ((abs(nW.x) > 0.7) ? wp.zy : wp.xy);

    // ---- relieve pseudo-3D: el contraste de la textura se convierte en altura (pixel-art en relieve) ----
#if SURFACE_RELIEF > 0
    float hgt = luma(albedoIn);
    vec3 dpdx = dFdx(viewPos);
    vec3 dpdy = dFdy(viewPos);
    float dhx = dFdx(hgt);
    float dhy = dFdy(hgt);
    vec3 r1 = cross(dpdy, nV);
    vec3 r2 = cross(nV, dpdx);
    float det = dot(dpdx, r1);
    vec3 slope = sign(det) * (dhx * r1 + dhy * r2) / max(abs(det), 1e-10);
    float slopeLen = length(slope);
    slope *= min(slopeLen, 14.0) / max(slopeLen, 1e-5);
    float reliefFade = 1.0 - smoothstep(10.0, 34.0, length(viewPos));
    vec3 nB = normalize(nV - slope * (0.010 * float(SURFACE_RELIEF)) * reliefFade);
    float crackDark = (1.0 - smoothstep(0.08, 0.30, luma(albedoIn))) * ((cls == M_FOLIAGE) ? 0.25 : 1.0) * reliefFade;
#else
    vec3 nB = nV;
    float crackDark = 0.0;
#endif
    float ndl = dot(nB, Lv);

    // luz clave: sol / luna segun la hora
    vec3 keyCol = keyLightColor(t);
    float direct;
#if defined DIM_NETHER
    keyCol = vec3(1.0, 0.45, 0.22) * 0.55;
    sk = 1.0;
    direct = saturate(dot(nW, normalize(vec3(0.25, 0.85, 0.35))));
#elif defined DIM_END
    keyCol = vec3(0.55, 0.30, 0.95) * 0.50;
    sk = 1.0;
    direct = saturate(dot(nW, normalize(vec3(-0.3, 0.8, 0.2))));
#else
    direct = saturate(ndl) * sh * smoothstep(0.30, 0.85, sk);
#endif
#ifdef PAINTERLY_FILTER
    {
        vec2 puv = (abs(nW.y) > 0.7) ? wp.xz : ((abs(nW.x) > 0.7) ? wp.zy : wp.xy);
        float pn = texture(noisetex, puv / 6.0).g;
        direct = saturate(direct + (pn - 0.5) * 0.22 * PAINT_STRENGTH * smoothstep(0.0, 0.2, direct) * (1.0 - smoothstep(0.5, 0.9, direct)));
    }
#endif
#if defined CLOUD_SHADOWS && defined DIM_OVERWORLD
    if (cls != M_HAND) {   // manchas de luz/sombra de nubes que se desplazan despacio (solo con cielo despejado)
        float cn = texture(noisetex, wp.xz * 0.010 + vec2(frameTimeCounter * 0.0030, frameTimeCounter * 0.0014)).g;
        direct *= mix(1.0, 0.50, smoothstep(0.52, 0.72, cn) * smoothstep(0.25, 0.9, sk) * (t.day + 0.4 * t.dusk) * (1.0 - 0.7 * saturate(rainStrength)));
    }
#endif
    direct = celLight(direct);

    // ambiente (hemisferico, tintado por bioma) con minimo en cuevas
    vec3 amb = ambientSky(nW, t, b);
#if defined DIM_NETHER
    amb = mix(vec3(0.22, 0.07, 0.05), vec3(0.50, 0.22, 0.14), nW.y * 0.5 + 0.5);
#elif defined DIM_END
    amb = mix(vec3(0.07, 0.04, 0.14), vec3(0.24, 0.13, 0.40), nW.y * 0.5 + 0.5);
#endif
    float skA = sk * sk;
    vec3 caveAmb = vec3(0.050, 0.055, 0.080) * (1.0 - 0.55 * DARK_ATMOSPHERE);
    caveAmb = mix(caveAmb, vec3(0.10, 0.09, 0.02), b.sulfur);
    vec3 ambient = amb * skA + caveAmb * (1.0 - skA);
    ambient *= mix(1.0, 1.0 - 0.45 * DARK_ATMOSPHERE, t.night);

    // luz de bloque en bandas pintadas
    float blc = pow(bl, 2.2) * 1.35;
#ifdef CEL_SHADING
    blc = celBand(blc / 1.35, 5.0, 0.45) * 1.35;
#endif
    blc *= mix(1.0, 0.35, t.day * sk);
#ifdef HELD_LIGHT
    {   // luz de la mano: lo que sostienes (antorcha, linterna...) ilumina a su alrededor, mas fuerte en las caras que te miran
        float held = float(max(heldBlockLightValue, heldBlockLightValue2)) / 15.0;
        if (held > 0.01 && cls != M_HAND) {
            float hd = length(viewPos);
            float att = pow(saturate(1.0 - hd / (3.0 + 11.0 * held)), 2.0);
            float face = saturate(dot(nB, -normalize(viewPos)) * 0.6 + 0.4);
            blc += held * att * face * 1.1 * mix(1.0, 0.5, t.day * sk);
        }
    }
#endif
#ifdef LIGHT_FLICKER
    blc *= 0.90 + 0.20 * texture(noisetex, wp.xz * 0.07 + wp.y * 0.05 + vec2(frameTimeCounter * 0.35, frameTimeCounter * 0.23)).r;
#endif
    vec3 blCol = blockLightColor(wp, sk, t);

    vec3 keyLit = keyCol * gShadowTint;
#ifdef WATER_CAUSTICS
    if (gShadowWater > 0.5) {
        vec2 cp = wp.xz * 0.38 + wp.y * 0.11;
        float n1 = texture(noisetex, cp + frameTimeCounter * 0.030).r;
        float n2 = texture(noisetex, cp * 1.31 - frameTimeCounter * 0.041 + 0.37).r;
        float web = pow(saturate(1.0 - abs(n1 - n2) * 3.2), 5.0);
        keyLit *= 0.45 + 2.0 * web;
    }
#endif
    float hot = pow(bl, 8.0);                     // zona pegada a la fuente de luz: halo mas marcado
    vec3 lit = ambient + keyLit * direct * 1.15 + blCol * blc * 1.25 + blCol * hot * 0.55 * (0.6 + 0.4 * NEON_INTENSITY);
    vec3 color = albedo * lit;

    // ---- grietas y marcas oscuras: la luz se cuela dentro (calida con sol, del color de la fuente con luz de bloque) ----
    if (crackDark > 0.001) {
        color += (keyLit * direct * 0.22 + blCol * blc * 0.28) * crackDark * float(SURFACE_RELIEF) * 0.5;
        color *= 1.0 - crackDark * 0.20 * (1.0 - direct);
    }

    // translucidez de hojas a contraluz
    if (cls == M_FOLIAGE) {
        float back = saturate(-dot(V, Lv));
        color += albedo * keyCol * back * 0.45 * smoothstep(0.3, 0.9, sk) * mix(1.0, sh, 0.5);
    }
    // metales / cristales / minerales: brillo especular en bandas + reflejo de cielo falso
    if (cls == M_METAL || cls == M_CRYSTAL || cls == M_SULFUR || cls == M_CINNABAR) {
        vec3 R = reflect(-Lv, nV);
        float sp = smoothstep(0.35, 0.60, pow(saturate(dot(R, V)), (cls == M_METAL) ? 36.0 : 24.0));
        vec3 tint = (cls == M_METAL) ? mix(vec3(1.0), albedo * 1.6, 0.7) : vec3(1.0, 0.95, 0.85);
        color += keyCol * tint * sp * direct * ((cls == M_METAL) ? 1.1 : 0.6);
        vec3 Vw = normalize(mat3(gbufferModelViewInverse) * viewPos);
        vec3 Rw = reflect(Vw, nW);
        float fres = pow(1.0 - saturate(dot(nV, V)), 3.0);
        color += skyGradient(Rw, t) * satur(albedo, 1.3) * mix(0.10, 0.45, fres) * smoothstep(0.2, 0.9, sk);
        if (cls == M_CRYSTAL) {
            vec3 iri = 0.5 + 0.5 * cos(6.2831853 * (dot(nV, V) * 0.8 + vec3(0.0, 0.33, 0.67)));
            color = mix(color, color * (0.7 + 0.6 * iri), 0.30);
        }
    }
    // luz de contorno (separa del fondo; mas fuerte en entidades)
#if defined DIM_OVERWORLD
    vec3 rimCol = mix(vec3(1.0, 0.75, 0.50), vec3(0.35, 0.55, 1.0), t.night);
    rimCol = mix(rimCol, vec3(1.0, 0.35, 0.55), t.dusk * 0.7);
#elif defined DIM_NETHER
    vec3 rimCol = vec3(1.0, 0.40, 0.20);
#else
    vec3 rimCol = vec3(0.70, 0.30, 1.00);
#endif
    if (cls == M_ENTITY) rimCol = entityRim(eid, t);
    float rf = pow(1.0 - saturate(dot(nV, V)), 3.0);
    float rimAmt = RIM_LIGHTING * ((cls == M_ENTITY) ? 0.55 : 0.12) * (0.4 + 0.6 * saturate(0.5 - 0.5 * ndl));
    color += rimCol * rf * rimAmt * (0.35 + 0.65 * saturate(sk * 0.6 + 0.4));

    // ---- reflejos de luz: silueta cuadrada del sol/luna, rota y distorsionada, sobre las texturas iluminadas ----
#if LIGHT_GLINTS > 0
    {
        float gloss = 0.07;
        if (cls == M_METAL) gloss = 0.9;
        else if (cls == M_CRYSTAL) gloss = 0.85;
        else if (cls == M_SULFUR) gloss = 0.6;
        else if (cls == M_CINNABAR) gloss = 0.5;
        else if (cls == M_STONE) gloss = 0.20;
        else if (cls == M_WOOD) gloss = 0.10;
        else if (cls == M_SNOW) gloss = 0.28;
        else if (cls == M_POP) gloss = 0.35;
        else if (cls == M_FOLIAGE) gloss = 0.0;
        gloss += wetness * sk * 0.45;
        if (gloss > 0.02) {
            vec3 Rr = reflect(-V, nB);
            float csr = dot(Rr, Lv);
            if (csr > 0.05 && direct > 0.02) {
                vec3 gr, gu;
                astroBasis(Lv, gr, gu);
                vec2 gp = vec2(dot(Rr, gr), dot(Rr, gu)) / csr;
                gp += (texture(noisetex, puvG * 0.8 + vec2(0.31, 0.17)).rg - 0.5) * 0.50;     // distorsion
                float gsq = max(abs(gp.x), abs(gp.y));
                float gg = 1.0 - smoothstep(0.16, 0.30, gsq);
                color += keyLit * gg * gloss * float(LIGHT_GLINTS) * 0.30 * direct;
            }
            if (cls == M_SNOW) {   // chispas de nieve: posiciones fijas que titilan suavemente (sin destellos bruscos)
                float hs = hash12(floor(puvG * 12.0));
                float tw = smoothstep(0.6, 1.0, 0.5 + 0.5 * sin(frameTimeCounter * 1.4 + hs * 60.0));
                color += keyLit * step(0.975, hs) * tw * direct * 0.9;
            }
            float fresG = pow(1.0 - saturate(dot(nB, V)), 2.0);
            float sheen = gloss * blc * fresG * smoothstep(0.55, 0.85, texture(noisetex, puvG * 0.6 + nB.xy * 1.5).g);
            color += blCol * sheen * float(LIGHT_GLINTS) * 0.45;
        }
    }
#endif

    // emision y neon
    emission = 0.0;
    if (cls == M_EMISSIVE) {
        float em = smoothstep(0.32, 0.72, luma(albedoIn));
        float hot = em * em;                       // los texeles mas claros de la textura emiten mas: se ve DE DONDE sale la luz
        vec3 eAlb = satur(albedo, 1.0 + 0.35 * NEON_INTENSITY) * (1.0 + (0.75 + 0.35 * NEON_INTENSITY) * hot);   // sin quemar: la textura se conserva
        color = mix(color, eAlb, em);
        emission = em * (0.45 + 0.55 * hot);
    } else if (cls == M_SULFUR || cls == M_CINNABAR) {
        color += albedo * 0.10 * (1.0 - sk);
        emission = 0.10;
    }
    return color;
}

// Reflejos LabPBR: especular microfacet aproximado y reflejo de cielo con Fresnel.
// Conserva el tratamiento pictorico; no intenta ser path tracing ni GI.
vec3 adApplyLabPBR(vec3 baseLit, vec3 albedo, vec3 nV, vec3 viewPos,
                   float roughness, float f0, float metallic, float ao,
                   float porosity, float subsurface, float emission, float sh) {
    Tod t = getTod();
    vec3 N = normalize(nV);
    vec3 V = normalize(-viewPos);
    vec3 L = normalize(shadowLightPosition);
    vec3 H = normalize(V + L);
    float wetPorosity = saturate(wetness * porosity);
    float rough = clamp(roughness + wetPorosity * 0.28, 0.035, 1.0);
    vec3 F0 = mix(vec3(clamp(f0, 0.0, 0.90)), albedo, metallic);
    float ndv = saturate(dot(N, V));
    float ndl = saturate(dot(N, L));
    float ndh = saturate(dot(N, H));
    float exponent = mix(180.0, 5.0, rough * rough);
    float lobe = pow(max(ndh, 0.0001), exponent) * (1.0 - rough * 0.78);
    vec3 keyCol = mix(vec3(1.0, 0.86, 0.64), vec3(0.38, 0.47, 0.86), t.night);
    keyCol = mix(keyCol, vec3(1.0, 0.42, 0.22), t.dusk * 0.55);

    // El metal devuelve el albedo en el reflejo y pierde casi todo el término difuso.
    vec3 color = baseLit * (1.0 - 0.72 * metallic);
    color += keyCol * F0 * lobe * ndl * sh * 0.72;

    vec3 reflectedV = reflect(-V, N);
    vec3 reflectedW = normalize(mat3(gbufferModelViewInverse) * reflectedV);
    vec3 env = skyGradient(reflectedW, t);
    vec3 fresnel = F0 + (vec3(1.0) - F0) * pow(1.0 - ndv, 5.0);
    float envWeight = (1.0 - rough) * (0.10 + 0.26 * (1.0 - rough));
    color += env * fresnel * envWeight * mix(1.0, 0.72, wetPorosity);

    // Porosidad: la lluvia oscurece el material y reduce el brillo especular.
    color *= 1.0 - wetPorosity * 0.16;

    // SSS moderado para hojas, pétalos, pieles y materiales que lo declaren.
    float backLight = pow(saturate(dot(-N, L)), 1.6) * sh;
    color += albedo * keyCol * backLight * subsurface * 0.24;

    // Emisión LabPBR entra en bloom pero no intenta iluminar otras superficies (sin GI).
    color += albedo * emission * (1.0 + 0.25 * NEON_INTENSITY);

    // AO del material preserva cierta legibilidad incluso en valores cercanos a cero.
    color *= mix(0.38, 1.0, ao);
    return color;
}

// iluminacion simple para particulas (sin normal fiable)
vec3 simpleLit(vec3 albedo, vec2 lm, vec3 wp) {
    Tod t = getTod();
    Bio b = getBio();
    vec3 amb = ambientSky(vec3(0.0, 1.0, 0.0), t, b);
    float skA = lm.y * lm.y;
    vec3 caveAmb = vec3(0.07, 0.07, 0.10);
    vec3 ambient = amb * skA + caveAmb * (1.0 - skA);
    float blc = pow(lm.x, 2.2) * 1.35 * mix(1.0, 0.35, t.day * lm.y);
    return albedo * (ambient + blockLightColor(wp, lm.y, t) * blc * 1.25);
}

#endif
