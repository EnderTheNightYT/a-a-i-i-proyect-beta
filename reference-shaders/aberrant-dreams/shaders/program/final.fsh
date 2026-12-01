// ABERRANT DREAMS - final: lente, retro, grading, tonemapping, grano, vineta.
#include "/lib/settings.glsl"
#include "/lib/common.glsl"
#include "/lib/atmo.glsl"

uniform sampler2D colortex0;
in vec2 texcoord;
layout(location = 0) out vec4 outColor;

vec3 samp(vec2 uv) { return texture(colortex0, uv).rgb; }

// Suavizado de bordes tipo FXAA (solo componente de subpixel): mezcla con el promedio 3x3 SOLO donde hay contraste fuerte,
// que es justo donde la tinta negra choca con cielo/luces y aparecen los dientes de sierra.
vec3 smoothEdges(vec2 uv) {
    vec2 px = 1.0 / vec2(viewWidth, viewHeight);
    vec3 cM = samp(uv);
    vec3 cN = samp(uv + vec2(0.0, -px.y));
    vec3 cS = samp(uv + vec2(0.0, px.y));
    vec3 cE = samp(uv + vec2(px.x, 0.0));
    vec3 cW = samp(uv + vec2(-px.x, 0.0));
    float lM = min(luma(cM), 2.0), lN = min(luma(cN), 2.0), lS = min(luma(cS), 2.0), lE = min(luma(cE), 2.0), lW = min(luma(cW), 2.0);
    float lmin = min(lM, min(min(lN, lS), min(lE, lW)));
    float lmax = max(lM, max(max(lN, lS), max(lE, lW)));
    float range = lmax - lmin;
    if (range < max(0.03, lmax * 0.12)) return cM;
    vec3 cNW = samp(uv + vec2(-px.x, -px.y));
    vec3 cNE = samp(uv + vec2(px.x, -px.y));
    vec3 cSW = samp(uv + vec2(-px.x, px.y));
    vec3 cSE = samp(uv + vec2(px.x, px.y));
    vec3 avg = (2.0 * (cN + cS + cE + cW) + (cNW + cNE + cSW + cSE) + 4.0 * cM) / 16.0;
    float lAvg = min(luma(avg), 2.0);
    float sub = saturate(abs(lAvg - lM) / max(range, 1e-4));
    sub = sub * sub * (3.0 - 2.0 * sub);
    return mix(cM, avg, min(sub * 1.15, 0.85));
}

// hombro suave: conserva los medios tonos y evita quemar las altas luces
vec3 shoulder(vec3 x) {
    vec3 k = vec3(0.72);
    vec3 hi = max(x - k, vec3(0.0));
    vec3 s = k + (1.0 - k) * (1.0 - exp(-hi / (1.0 - k)));
    return mix(x, s, step(k, x));
}

void main() {
    vec2 res = vec2(viewWidth, viewHeight);
    float aspect = res.x / res.y;
    float tm = frameTimeCounter;
    Tod td = getTod();
    Bio bi = getBio();
    float outdoors = float(eyeBrightnessSmooth.y) / 240.0;
    vec2 uv = texcoord;
    vec2 c0 = uv - 0.5;
    float rad = dot(c0 * vec2(aspect, 1.0), c0 * vec2(aspect, 1.0));

    // ---- deformaciones de imagen ----
#ifdef CRT_EFFECT
    uv = 0.5 + c0 * (1.0 + rad * 0.12);
#endif
    float dk = max(td.night * outdoors, (1.0 - outdoors) * 0.6);          // oscuridad "extrana": noche o cuevas
    float lensM = 0.0;
#ifdef LENS_RAIN
    {   // gotas lentas en la lente: cada celda tiene (o no) una gota que aparece, resbala y se desvanece; actua como lupa pequena
        float lensRain = saturate(rainStrength) * outdoors * float(isEyeInWater == 0);
        if (lensRain > 0.02) {
            vec2 gridN = vec2(7.0, 4.0);
            vec2 gi = floor(uv * gridN);
            vec2 hh = vec2(hash12(gi), hash12(gi + 17.0));
            float life = fract(tm * (0.04 + 0.05 * hh.x) + hh.y);
            float appear = smoothstep(0.0, 0.15, life) * (1.0 - smoothstep(0.80, 1.0, life));
            vec2 center = (gi + vec2(0.2 + 0.6 * hh.x, 0.45 + 0.35 * hh.y - life * 0.30)) / gridN;
            vec2 dd = (uv - center) * vec2(aspect, 1.0);
            float rr = 0.030 + 0.020 * hh.x;
            lensM = (1.0 - smoothstep(rr * 0.6, rr, length(dd))) * appear * step(0.55, hash12(gi + 5.0)) * lensRain;
            uv -= (uv - center) * 0.5 * lensM;
        }
    }
#endif
    uv += vec2(sin(uv.y * 7.0 + tm * 0.5), sin(uv.x * 6.0 + tm * 0.43 + 1.3)) * 0.0022 * NIGHT_DISTORTION * dk * (0.3 + rad * 4.0);
#ifdef VHS_EFFECT
    {
        float by = fract(tm * 0.07);
        float inBand = 1.0 - smoothstep(0.0, 0.06, abs(uv.y - by));
        uv.x += inBand * 0.012 * sin(uv.y * 400.0 + tm * 30.0);
        uv.x += (hash12(vec2(floor(uv.y * res.y * 0.5), floor(tm * 8.0))) - 0.5) * 0.0012;
    }
#endif
#ifdef PIXELATION
    {
        vec2 cells = res / float(PIXELATION_SIZE);
        uv = (floor(uv * cells) + 0.5) / cells;
    }
#endif
    float inside = step(0.0, uv.x) * step(uv.x, 1.0) * step(0.0, uv.y) * step(uv.y, 1.0);
    vec2 uvs = clamp(uv, 0.0005, 0.9995);

    // ---- aberracion cromatica (mas fuerte hacia los bordes) + sangrado de color VHS ----
    vec3 col;
    vec2 dir = uvs - 0.5;
    float ca = CHROMATIC_ABERRATION * 0.006 * (0.15 + rad * 5.0) * (1.0 + 0.4 * dk);
    if (CHROMATIC_ABERRATION > 0.001) {
        col = vec3(samp(uvs + dir * ca).r, samp(uvs).g, samp(uvs - dir * ca).b);
    } else {
#if defined ANTIALIASING && !defined PIXELATION
        col = smoothEdges(uvs);
#else
        col = samp(uvs);
#endif
    }
#ifdef VHS_EFFECT
    col.r = mix(col.r, samp(uvs + vec2(1.5 / res.x, 0.0)).r, 0.6);
    col.b = mix(col.b, samp(uvs - vec2(1.5 / res.x, 0.0)).b, 0.6);
#endif

    // ---- nitidez de detalle (mascara de nitidez limitada: no dibuja halos en los contornos de tinta) ----
#if IMAGE_SHARPEN > 0
    {
        vec2 spx = 1.0 / res;
        vec3 blur = (samp(uvs + vec2(spx.x, 0.0)) + samp(uvs - vec2(spx.x, 0.0)) + samp(uvs + vec2(0.0, spx.y)) + samp(uvs - vec2(0.0, spx.y))) * 0.25;
        col += clamp(col - blur, vec3(-0.12), vec3(0.12)) * (0.30 * float(IMAGE_SHARPEN));
    }
#endif

    // ---- exposicion y atmosfera oscura (medios tonos mas profundos, sombras con detalle) ----
    col *= BRIGHTNESS;
    // autoexposicion: al mirar hacia el sol / luna la imagen se oscurece suavemente para poder ver hacia delante
    {
        float sunLook = pow(saturate(dot(vec3(0.0, 0.0, -1.0), normalize(celestialLightPos(td)))), 20.0) * (td.day + td.dusk * 0.8 + td.night * 0.3);
        col *= 1.0 - 0.20 * sunLook;
    }
    // compresion de brillos extremos (evita manchas blancas enormes en pantalla)
    col = col / (1.0 + max(col - vec3(1.1), vec3(0.0)) * 0.55);
    float lum0 = luma(col);
    col = pow(max(col, vec3(0.0)), vec3(1.0 + 0.25 * DARK_ATMOSPHERE * (td.night * 0.7 + 0.3)));
    col += vec3(0.010, 0.008, 0.020) * (1.0 - saturate(lum0)) * 0.8;

#ifdef EYE_ADAPTATION
    {   // adaptacion del ojo: en cuevas y noches cerradas suben suavemente los medios tonos mas oscuros (el detalle sigue legible)
        float darkE = max((1.0 - outdoors) * 0.8, td.night * 0.5);
        col *= 1.0 + 0.30 * darkE * (1.0 - smoothstep(0.0, 0.35, luma(col)));
    }
#endif
    col *= 1.0 + 0.12 * lensM;

    // ---- tonemapping: hombro filmico ----
    col = shoulder(col);

    // ---- color grading: tintes, vibrancia, bioma, curva ----
#ifdef COLOR_GRADING
    {
        float l = luma(col);
        vec3 shT = mix(mix(vec3(0.86, 0.95, 1.10), vec3(0.95, 0.88, 1.15), td.dusk), vec3(0.85, 0.95, 1.20), td.night);
        vec3 hiT = mix(mix(vec3(1.08, 1.00, 0.88), vec3(1.15, 0.95, 0.85), td.dusk), vec3(0.95, 1.00, 1.15), td.night);
        float g = GRADE_STRENGTH * 0.6;
        col *= mix(mix(vec3(1.0), shT, g), mix(vec3(1.0), hiT, g), smoothstep(0.15, 0.75, l));
        float chroma = max(col.r, max(col.g, col.b)) - min(col.r, min(col.g, col.b));
        float satAmt = mix(0.80, 1.18, smoothstep(0.30, 0.65, chroma));     // vibrancia: apaga naturales, conserva neones
        satAmt *= mix(0.92, 1.0, td.day) * (1.0 + 0.12 * td.dusk);
        satAmt = mix(satAmt, 1.0, REAL_K * 0.7);
        col = satur(col, mix(1.0, satAmt, GRADE_STRENGTH));
        vec3 bt = vec3(1.0);
        bt = mix(bt, vec3(0.95, 1.02, 0.96), bi.forest);
        bt = mix(bt, vec3(0.98, 0.98, 1.04), bi.swamp);
        bt = mix(bt, vec3(1.05, 1.00, 0.92), bi.desert);
        bt = mix(bt, vec3(0.97, 1.00, 1.06), bi.snow);
        bt = mix(bt, vec3(1.06, 1.02, 0.88), bi.sulfur);
        col *= mix(vec3(1.0), bt, GRADE_STRENGTH);
        vec3 cc = saturate(col);
        col = mix(cc, cc * cc * (3.0 - 2.0 * cc), 0.30 * GRADE_STRENGTH);
    }
#else
    col = saturate(col);
#endif
#if GRAY_FILTER > 0
    {   // filtro gris muy leve y neutro (sin anaranjado): desatura un poco y retira el tinte calido
        float gk = 0.06 * float(GRAY_FILTER);
        col = mix(col, vec3(luma(col)), gk);
        col.r *= 1.0 - 0.012 * float(GRAY_FILTER);
        col.b *= 1.0 + 0.012 * float(GRAY_FILTER);
    }
#endif
    col = max(col, vec3(0.006, 0.005, 0.012));

    // ---- retro: cuantizacion + dithering de Bayer ----
#if defined RETRO_COLOR_BANDING || defined PS1_MODE || defined DITHERING
    {
        float lv = float(RETRO_LEVELS);
    #ifdef PS1_MODE
        lv = min(lv, 32.0);
    #endif
    #ifdef PIXELATION
        vec2 pc = floor(gl_FragCoord.xy / float(PIXELATION_SIZE));
    #else
        vec2 pc = gl_FragCoord.xy;
    #endif
    #if defined DITHERING || defined PS1_MODE
        col += (bayer8(pc) - 0.5) / lv;
    #endif
        col = floor(col * lv + 0.5) / lv;
    }
#endif

    // ---- CRT / VHS ----
#ifdef CRT_EFFECT
    {
        float sl = 0.5 + 0.5 * sin(gl_FragCoord.y * 2.094);
        col *= 0.88 + 0.12 * sl;
        vec3 m = vec3(1.0);
        int ix = int(mod(gl_FragCoord.x, 3.0));
        if (ix == 0) m.r += 0.12; else if (ix == 1) m.g += 0.12; else m.b += 0.12;
        col *= m / 1.04;
    }
#endif
#ifdef VHS_EFFECT
    col += (hash12(gl_FragCoord.xy + floor(tm * 24.0)) - 0.5) * 0.04;
#endif

    // ---- grano analogico y papel ----
#ifdef GRAIN
    {
        float gr = hash12(gl_FragCoord.xy + floor(tm * 24.0) * 17.0) - 0.5;
        float gc = hash12(gl_FragCoord.xy * 1.37 + 91.0 + floor(tm * 24.0) * 5.0) - 0.5;
        col += (vec3(gr) * 0.7 + vec3(gr, gc, -gr) * 0.3) * GRAIN_AMOUNT * (1.0 - 0.5 * REAL_K) * 0.09 * (1.0 - 0.5 * luma(col));
    }
#endif
#ifdef PAINTERLY_FILTER
    {
        float paper = texture(noisetex, gl_FragCoord.xy / 256.0).a;
        col *= 1.0 + (paper - 0.8) * 0.10 * PAINT_STRENGTH;
    }
#endif

    // ---- vineta (mas fuerte de noche y en cuevas) ----
#ifdef VIGNETTE
    {
        float v = smoothstep(0.25, 0.85, length(c0 * vec2(aspect, 1.0)));
        float amt = VIGNETTE_AMOUNT * (1.0 + 0.5 * dk) * v * (1.0 - 0.5 * REAL_K);
        col = mix(col, col * vec3(0.55, 0.45, 0.62), saturate(amt));
    }
#endif
    col *= inside;
    outColor = vec4(saturate(col), 1.0);
}
