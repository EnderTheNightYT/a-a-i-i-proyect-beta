// ABERRANT DREAMS - composite1 (pasada 1): bloom selectivo en un solo paso + rayos de luz baratos.
/* RENDERTARGETS: 0 */
/* DRAWBUFFERS:0 */
#include "/lib/settings.glsl"
#include "/lib/common.glsl"
#include "/lib/atmo.glsl"

uniform sampler2D colortex0;
uniform sampler2D colortex1;
uniform sampler2D colortex2;
uniform sampler2D colortex3;
uniform sampler2D depthtex0;
uniform sampler2D depthtex1;
in vec2 texcoord;
layout(location = 0) out vec4 outColor;

// ruido de gradiente entrelazado: reparte el error de muestreo de forma mas suave que un hash blanco
float ign(vec2 p) { return fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715)))); }

// Rebote local de emisivos en espacio de pantalla.
// La máscara colortex2.b procede de la emisión calculada en gbuffers; por eso
// el halo nace en la texela/bloque que realmente emite y no en cualquier píxel brillante.
vec3 emissiveLightBounce(vec2 uv, vec2 res, float targetDepth) {
    if (targetDepth >= 0.99999) return vec3(0.0);

    vec3 targetPos = viewFromDepth(uv, targetDepth);
    vec3 targetN = normalize(texture(colortex1, uv).rgb * 2.0 - 1.0);
    vec3 bounced = vec3(0.0);
    float pxScale = viewHeight / 768.0;

    // Doce muestras en tres coronas (cerca / medio / lejos): el tinte alcanza suelo, techo, paredes y caras que miran
    // en sentido contrario al emisor (relleno con wrap). Sigue siendo SOLO geometria visible en pantalla.
    for (int i = 0; i < 12; ++i) {
        int ring = i / 4;
        float jh = ign(gl_FragCoord.xy + float(i) * 3.7);          // jitter por pixel: evita copias fantasma cuadradas del emisor
        float ang = float(i - ring * 4) * 1.5707963 + float(ring) * 0.61 + jh * 1.5707963;
        float rad = ((ring == 0) ? 10.0 : ((ring == 1) ? 26.0 : 56.0)) * (0.75 + 0.5 * fract(jh * 7.3));
        vec2 suv = uv + vec2(cos(ang), sin(ang)) * (rad * pxScale) / res;
        if (suv.x <= 0.001 || suv.x >= 0.999 || suv.y <= 0.001 || suv.y >= 0.999) continue;

        float sourceMask = texture(colortex2, suv).b;       // mascara de emision escrita por los gbuffers
        if (sourceMask < 0.025) continue;

        float sourceDepth = texture(depthtex1, suv).r;
        if (sourceDepth >= 0.99999) continue;
        vec3 sourcePos = viewFromDepth(suv, sourceDepth);
        vec3 delta = targetPos - sourcePos;
        float distanceToSource = length(delta);
        if (distanceToSource < 0.08 || distanceToSource > 24.0) continue;

        vec3 toTarget = delta / max(distanceToSource, 0.001);
        vec3 sourceColor = max(texture(colortex0, suv).rgb, vec3(0.0));
        float sourceLuma = clamp(luma(sourceColor), 0.0, 3.5);

        float receiverWrap = 0.50 + 0.50 * max(dot(targetN, -toTarget), 0.0);
        float attenuation = 1.0 / (1.0 + 0.010 * distanceToSource * distanceToSource);
        float depthGap = abs(delta.z);
        float depthGuard = 0.40 + 0.60 * (1.0 - smoothstep(2.0, 10.0, depthGap));
        float energy = sourceMask * (0.50 + sourceLuma * 0.55) * receiverWrap * attenuation * depthGuard;
        vec3 hue = sourceColor / max(sourceLuma, 0.08);
        bounced += hue * energy;
    }
    return min(bounced * (0.55 * EMISSIVE_BOUNCE_STRENGTH), vec3(1.30));
}


// Destello en estrella (cruz + diagonales) que nace EXACTAMENTE en los texeles emisores: cada pixel mira a lo largo de
// las direcciones del destello y acumula la emision que encuentra. Solo usa la mascara de emision de los gbuffers.
vec3 emissiveFlare(vec2 uv, vec2 res) {
#if LIGHT_FLARES > 0
    float pxScale = viewHeight / 768.0;
    const int NDIR = (LIGHT_FLARES == 1) ? 4 : 8;
    const int NR = (LIGHT_FLARES == 3) ? 5 : 3;
    vec3 acc = vec3(0.0);
    for (int d = 0; d < NDIR; d++) {
        float jh = ign(gl_FragCoord.xy + float(d) * 5.1 + 29.0);
        float a = float(d) * (6.2831853 / float(NDIR)) + (jh - 0.5) * 0.10;
        vec2 dir = vec2(cos(a), sin(a));
        float armW = ((d & 1) == 0 || NDIR == 4) ? 1.0 : 0.55;
        for (int r = 0; r < NR; r++) {
            float dist = ((r == 0) ? 7.0 : ((r == 1) ? 17.0 : ((r == 2) ? 32.0 : ((r == 3) ? 50.0 : 72.0)))) * pxScale * (0.75 + 0.5 * fract(jh * 11.7 + float(r) * 0.37));
            vec2 suv = uv + dir * dist / res;
            if (suv.x <= 0.001 || suv.x >= 0.999 || suv.y <= 0.001 || suv.y >= 0.999) continue;
            float m = texture(colortex2, suv).b;
            if (m < 0.03) continue;
            vec3 c = min(texture(colortex0, suv).rgb, vec3(3.0));
            float falloff = 1.0 / (1.0 + dist * dist / (pxScale * pxScale * 260.0));
            acc += c * m * falloff * armW;
        }
    }
    return min(acc * (0.22 + 0.10 * float(LIGHT_FLARES)) * (1.0 / float(NR)) * 2.0, vec3(1.0));
#else
    return vec3(0.0);
#endif
}

// Sangrado de color en pantalla (GI ligero): cada superficie recibe el TONO de las superficies iluminadas cercanas
// (energia neutra: solo se anade la diferencia de croma, no brillo). No es iluminacion global real.
vec3 colorBleed(vec2 uv, vec2 res, float depth) {
#if SCREEN_GI > 0
    if (depth >= 0.99999) return vec3(0.0);
    const int NT = (SCREEN_GI == 1) ? 6 : ((SCREEN_GI == 2) ? 8 : 12);
    float pxScale = viewHeight / 768.0;
    vec3 p0 = viewFromDepth(uv, depth);
    vec3 n0 = normalize(texture(colortex1, uv).rgb * 2.0 - 1.0);
    float j = ign(gl_FragCoord.xy + 41.0);
    vec3 acc = vec3(0.0);
    float wsum = 0.0;
    for (int i = 0; i < NT; i++) {
        float fi = (float(i) + 0.5) / float(NT);
        float a = (float(i) + j) * 2.39996;
        float rad = (10.0 + 70.0 * fi) * pxScale;
        vec2 suv = uv + vec2(cos(a), sin(a)) * rad / res;
        if (suv.x <= 0.001 || suv.x >= 0.999 || suv.y <= 0.001 || suv.y >= 0.999) continue;
        float sd = texture(depthtex1, suv).r;
        if (sd >= 0.99999) continue;
        vec3 sp = viewFromDepth(suv, sd);
        float dd = length(sp - p0);
        float w = exp(-dd * dd / 14.0);
        vec3 nS = normalize(texture(colortex1, suv).rgb * 2.0 - 1.0);
        w *= 0.35 + 0.65 * max(dot(n0, normalize(p0 - sp + n0 * 0.01)), 0.0) * 0.5 + 0.5 * (1.0 - max(dot(n0, nS), 0.0) * 0.5);
        acc += min(texture(colortex0, suv).rgb, vec3(1.5)) * w;
        wsum += w;
    }
    if (wsum < 0.02) return vec3(0.0);
    vec3 bled = acc / wsum;
    return (bled - vec3(luma(bled))) * (0.28 * float(SCREEN_GI));
#else
    return vec3(0.0);
#endif
}

// Rebote de luz de superficies brillantes en pantalla: el agua lanza luz DANZANTE (caustica animada) sobre lo que tiene cerca,
// el vidrio / hielo lanza su tinte y el metal / minerales lanzan su brillo. Solo geometria visible (no es GI real).
vec3 surfaceBounce(vec2 uv, vec2 res, float depth) {
#if SURFACE_BOUNCE > 0
    if (depth >= 0.99999) return vec3(0.0);
    const int NT = (SURFACE_BOUNCE == 1) ? 6 : ((SURFACE_BOUNCE == 2) ? 8 : 10);
    float pxScale = viewHeight / 768.0;
    vec3 p0 = viewFromDepth(uv, depth);
    vec3 n0 = normalize(texture(colortex1, uv).rgb * 2.0 - 1.0);
    vec3 wp0 = (gbufferModelViewInverse * vec4(p0, 1.0)).xyz + cameraPosition;
    float tt = frameTimeCounter;
    float n1 = texture(noisetex, wp0.xz * 0.38 + wp0.y * 0.11 + tt * 0.030).r;
    float n2 = texture(noisetex, wp0.xz * 0.50 + wp0.y * 0.11 - tt * 0.041 + 0.37).r;
    float web = pow(saturate(1.0 - abs(n1 - n2) * 3.2), 5.0);
    float j = ign(gl_FragCoord.xy + 83.0);
    vec3 acc = vec3(0.0);
    for (int i = 0; i < NT; i++) {
        float fi = (float(i) + 0.5) / float(NT);
        float a = (float(i) + j) * 2.39996;
        float rad = (8.0 + 78.0 * fi) * pxScale;
        vec2 suv = uv + vec2(cos(a), sin(a)) * rad / res;
        if (suv.x <= 0.001 || suv.x >= 0.999 || suv.y <= 0.001 || suv.y >= 0.999) continue;
        vec4 tr = texture(colortex3, suv);
        float isW = step(0.8, tr.a);
        float isG = step(0.3, tr.a) * (1.0 - isW);
        float cl = texture(colortex1, suv).a * 15.0;
        float isS = step(3.5, cl) * step(cl, 4.5) + step(5.5, cl) * step(cl, 6.5) + step(8.5, cl) * step(cl, 10.5);
        if (isW + isG + isS < 0.5) continue;
        float sd = texture(depthtex0, suv).r;
        if (sd >= 0.99999) continue;
        vec3 sp = viewFromDepth(suv, sd);
        vec3 delta = p0 - sp;
        float dd = length(delta);
        if (dd < 0.10 || dd > 20.0) continue;
        vec3 toT = delta / dd;
        vec3 sc = min(texture(colortex0, suv).rgb, vec3(2.5));
        float sl = luma(sc);
        vec3 hue = sc / max(sl, 0.08);
        float wrap = 0.45 + 0.55 * max(dot(n0, -toT), 0.0);
        float att = 1.0 / (1.0 + 0.016 * dd * dd);
        float energy;
        if (isW > 0.5) energy = (0.10 + 0.9 * web) * smoothstep(0.25, 0.8, sl) * 0.8;
        else if (isG > 0.5) energy = 0.22 * smoothstep(0.2, 0.7, sl);
        else energy = 0.55 * smoothstep(0.35, 1.0, sl) * max(sl, 0.5);
        acc += hue * energy * wrap * att;
    }
    return min(acc * (0.22 * float(SURFACE_BOUNCE)), vec3(0.9));
#else
    return vec3(0.0);
#endif
}

// Reflejos verticales de las fuentes de luz en el agua: la luz de ARRIBA deja una estela debajo de ella (su reflejo) y la luz
// que esta BAJO el agua sube hacia la superficie; la estela ondula con las olas. Solo usa la mascara de emision de los gbuffers.
vec3 waterLightPillars(vec2 uv, vec2 res) {
#if WATER_LIGHT_PILLARS > 0
    if (texture(colortex3, uv).a < 0.8) return vec3(0.0);
    const int NT = (WATER_LIGHT_PILLARS == 1) ? 3 : ((WATER_LIGHT_PILLARS == 2) ? 4 : 5);
    float pxScale = viewHeight / 768.0;
    float tt = frameTimeCounter;
    vec3 acc = vec3(0.0);
    for (int i = 0; i < NT; i++) {
        float dy = (6.0 + 22.0 * float(i)) * pxScale;
        float wob = sin(tt * 2.0 + float(i) * 1.7 + uv.y * 40.0) * 2.5 * pxScale;
        float fall = 1.0 / (1.0 + (dy / pxScale) * (dy / pxScale) / 3600.0);
        for (int s = 0; s < 2; s++) {
            float dirY = (s == 0) ? 1.0 : -1.0;   // +1: la fuente esta arriba en pantalla (su reflejo cae aqui), -1: luz bajo el agua
            vec2 suv = uv + vec2(wob, dirY * dy) / res;
            if (suv.x <= 0.001 || suv.x >= 0.999 || suv.y <= 0.001 || suv.y >= 0.999) continue;
            float m = texture(colortex2, suv).b;
            if (m < 0.03) continue;
            acc += min(texture(colortex0, suv).rgb, vec3(2.5)) * m * fall * ((s == 0) ? 1.0 : 0.85);
        }
    }
    return min(acc * 0.20 * float(WATER_LIGHT_PILLARS), vec3(0.8));
#else
    return vec3(0.0);
#endif
}

// Estela de brillo del sol / luna sobre el agua: columna de destellos bajo el astro (el reflejo especular del disco, repartido en
// chispas por las olas). Es un REFLEJO sobre el agua, no un segundo sol: el disco no se repite en los reflejos.
vec3 sunGlitter(vec2 uv, vec2 res, Tod t) {
#if SUN_GLITTER > 0
    if (texture(colortex3, uv).a < 0.8) return vec3(0.0);
    vec3 Ld = (t.sunH > -0.06) ? t.sunW : t.moonW;
    if (Ld.y < 0.02) return vec3(0.0);
    vec3 vm = mat3(gbufferModelView) * vec3(Ld.x, -Ld.y, Ld.z);           // astro reflejado en el plano del agua
    vec3 vh = mat3(gbufferModelView) * normalize(vec3(Ld.x, 0.0, Ld.z));  // horizonte en el acimut del astro
    if (vm.z >= 0.0 || vh.z >= 0.0) return vec3(0.0);
    vec4 pm = gbufferProjection * vec4(vm, 1.0);
    vec4 ph = gbufferProjection * vec4(vh, 1.0);
    vec2 rs = pm.xy / pm.w * 0.5 + 0.5;
    float yh = ph.y / ph.w * 0.5 + 0.5;
    float dx = (uv.x - rs.x) * (res.x / res.y);
    float below = max(yh - uv.y, 0.0);
    float width = 0.03 + 0.55 * below;                                      // la estela se ensancha hacia el observador
    float path = exp(-(dx * dx) / (width * width)) * smoothstep(0.0, 0.04, below);
    // chispas ESCASAS y ESTABLES: cada una tiene un sitio fijo y titila suavemente en su lugar (antes se re-sorteaban 5 veces por segundo:
    // eran miles de puntos aleatorios parpadeando sobre el agua)
    float cs = 4.0 * viewHeight / 768.0;
    vec2 cellP = floor(gl_FragCoord.xy / cs);
    float sh = hash12(cellP);
    float tw = smoothstep(0.35, 1.0, 0.5 + 0.5 * sin(frameTimeCounter * (1.2 + 1.5 * hash12(cellP + 5.0)) + sh * 40.0));
    float spark = smoothstep(0.985, 1.0, sh) * tw * 3.0 * (1.0 - smoothstep(0.15, 0.5, length(fract(gl_FragCoord.xy / cs) - 0.5)));
    vec3 lc = mix(vec3(1.0, 0.85, 0.65), vec3(1.0, 0.45, 0.30), t.dusk);
    lc = mix(lc, vec3(0.50, 0.65, 1.00), t.night);
    return min(lc * path * (0.20 + spark) * 0.28 * float(SUN_GLITTER) * (1.0 - 0.8 * rainStrength), vec3(0.8));
#else
    return vec3(0.0);
#endif
}

void main() {
    vec2 uv = texcoord;
    vec2 res = vec2(viewWidth, viewHeight);
    vec3 color = texture(colortex0, uv).rgb;
    Tod t = getTod();
    float srcMaskHere = texture(colortex2, uv).b;     // mascara de emision de ESTE pixel: el brillo no se suma encima de la fuente

#ifdef BLOOM
    {
        float R = 30.0 * viewHeight / 768.0;
        float ang0 = hash12(gl_FragCoord.xy + 5.0) * 6.2831853;
        vec3 acc = vec3(0.0);
        float wsum = 0.0;
        for (int i = 0; i < BLOOM_TAPS; i++) {
            float fi = (float(i) + 0.5) / float(BLOOM_TAPS);
            float a = ang0 + float(i) * 2.39996;
            vec2 o = vec2(cos(a), sin(a)) * sqrt(fi) * R / res;
            vec3 c = min(texture(colortex0, uv + o).rgb, vec3(1.7));   // limita el brillo de cada muestra: menos ruido alrededor del sol
            float k = smoothstep(0.95, 1.70, luma(c));
            float w = exp(-2.5 * fi);
            acc += c * k * w;
            wsum += w;
        }
        acc /= wsum;
        vec3 tint = mix(vec3(1.0), vec3(0.75, 0.60, 1.10), t.night);   // bloom "inquietante": violeta de noche
        color += min(acc * BLOOM_AMOUNT * 1.6 * tint, vec3(0.70)) * (1.0 - 0.75 * srcMaskHere);   // tope: el resplandor nunca tapa la imagen
#ifdef HALATION
        color += min(acc * vec3(0.55, 0.12, 0.04) * BLOOM_AMOUNT * 0.9, vec3(0.30)) * (1.0 - 0.75 * srcMaskHere);   // halacion: borde rojizo de las luces fuertes
#endif
    }
#endif

#ifdef EMISSIVE_BOUNCE
    {
        float sceneDepth = texture(depthtex1, uv).r;
        float sourceHere = texture(colortex2, uv).b;
        // Núcleo localizado: el bloque emisor conserva un destello más claro
        // y definido, sin convertir toda la escena en un bloom blanco.
        if (sourceHere > 0.025) {
            color += color * sourceHere * (0.06 * EMISSIVE_BOUNCE_STRENGTH);
        }
        color += emissiveFlare(uv, res) * (1.0 - 0.85 * srcMaskHere);
        color += colorBleed(uv, res, sceneDepth);
        color += surfaceBounce(uv, res, sceneDepth);
        color += waterLightPillars(uv, res);
        // La difusión cromática solo se calcula para píxeles de geometría.
        if (sceneDepth < 0.99999) {
            color += emissiveLightBounce(uv, res, sceneDepth);
        }
    }
#endif

#if LIGHT_SHAFTS > 0
    {   // GODRAYS: posicion del astro en pantalla -> marcha radial hacia el, comprobando profundidad y brillo del cielo
        vec3 cpos = celestialLightPos(t);                       // mismo astro que se dibuja en el cielo
        vec4 sp = gbufferProjection * vec4(cpos, 1.0);
        if (sp.w > 0.0 && cpos.z < 0.0) {
            vec2 su = sp.xy / sp.w * 0.5 + 0.5;                 // sol/luna en espacio de pantalla
            vec2 toSun = su - uv;
            float distSun = length(toSun * vec2(res.x / res.y, 1.0));
            vec2 delta = toSun * (GODRAY_REACH / float(SHAFT_SAMPLES));
            vec2 c = uv + delta * ign(gl_FragCoord.xy + 31.0);  // inicio con jitter por pixel: sin bandas ni bordes duros
            float acc = 0.0;
            vec3 tintAcc = vec3(0.0);
            float decay = 1.0;
            for (int i = 0; i < SHAFT_SAMPLES; i++) {
                c += delta;
                vec2 cc = clamp(c, 0.001, 0.999);
                float lightv = 0.0;
                if (texture(depthtex1, cc).r >= 0.99999) {      // cielo: la luz pasa; nubes (mas oscuras / translucidas) la atenuan
                    lightv = 0.30 + 0.70 * smoothstep(0.10, 0.90, luma(texture(colortex0, cc).rgb));
                }                                               // bloque u hoja opacos: bloquean (lightv = 0)
                vec3 tcol = vec3(1.0);
                if (texture(colortex3, cc).a > 0.3) tcol = mix(vec3(1.0), saturate(texture(colortex0, cc).rgb * 1.6), 0.6);   // vidrio: deja pasar la luz teñida
                acc += lightv * decay;
                tintAcc += tcol * lightv * decay;
                decay *= GODRAY_DECAY;                          // caida (fade) a lo largo del recorrido
            }
            float shaft = acc / float(SHAFT_SAMPLES);
            vec3 shaftTint = tintAcc / max(acc, 1e-3);
            shaft *= 0.75 + 0.50 * texture(noisetex, uv * 3.0 + frameTimeCounter * 0.01).g;      // niebla / ruido: evita bordes duros
            vec3 vdir = normalize(vec3((uv * 2.0 - 1.0) * vec2(res.x / res.y, 1.0), -1.0));
            float toward = pow(saturate(dot(vdir, normalize(cpos))), 2.0);                       // atenuacion por angulo
            float distAtt = smoothstep(0.03, 0.16, distSun) * (1.0 - 0.7 * smoothstep(0.3, 1.3, distSun));   // por distancia; sin cegar junto al sol
            vec3 lc = mix(vec3(1.0, 0.80, 0.55), vec3(1.0, 0.45, 0.30), t.dusk);
            lc = mix(lc, vec3(0.35, 0.45, 0.95), t.night);
            float amt = (t.day * 0.30 + t.dusk * 0.60 + t.night * 0.12) * (1.0 - 0.75 * rainStrength) * GODRAY_INTENSITY;
            color += min(lc * shaftTint * shaft * toward * distAtt * amt, vec3(0.65));
        }
    }
#endif
    color += sunGlitter(uv, res, t);
    outColor = vec4(color, 1.0);
}
