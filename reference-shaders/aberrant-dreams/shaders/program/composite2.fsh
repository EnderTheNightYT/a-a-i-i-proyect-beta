// ABERRANT DREAMS - composite2 (pasada 2): tinta (silueta / arista / material / lapiz), sombreado de grabado, pinceladas y halftone.
// Los contornos usan profundidad OPACA (depthtex1) + normales + clase de material; se descartan donde hay agua delante.
/* RENDERTARGETS: 0 */
/* DRAWBUFFERS:0 */
#include "/lib/settings.glsl"
#include "/lib/common.glsl"
#include "/lib/atmo.glsl"

uniform sampler2D colortex0;
uniform sampler2D colortex1;
uniform sampler2D colortex3;
uniform sampler2D depthtex0;
uniform sampler2D depthtex1;
in vec2 texcoord;
layout(location = 0) out vec4 outColor;

void main() {
    vec2 res = vec2(viewWidth, viewHeight);
    vec2 px = 1.0 / res;
    vec2 uv = texcoord;
    Tod t = getTod();
    Bio bi = getBio();

    // ---- temblor: ruido espacial, congelado a 8 fps (efecto de dibujo animado a mano) ----
    float tq = floor(frameTimeCounter * 8.0);
    float boilAmp = (LINE_BOIL == 0) ? 0.0 : ((LINE_BOIL == 1) ? 0.7 : 1.3);
    vec2 tOff = (LINE_BOIL == 0) ? vec2(0.0) : vec2(tq * 0.173, tq * 0.291);
    vec4 nz = texture(noisetex, gl_FragCoord.xy / 97.0 + tOff);
    vec2 jit = vec2(0.0);
#ifdef IRREGULAR_CONTOURS
    jit += (nz.rg - 0.5) * 2.0 * boilAmp * px;
#endif
    // El color base SE LEE SIN DESPLAZAR: desplazarlo con ruido por pixel era lo que rompia las siluetas en dientes
    // blancos / de colores. Solo la mascara de linea puede temblar (LINE_BOIL), nunca el color de fondo.
    vec2 uvj = uv + jit;
    vec3 color = texture(colortex0, uv).rgb;

    float dC1 = texture(depthtex1, uvj).r;
    bool isSky = dC1 >= 0.99999;
    vec4 n1 = texture(colortex1, uvj);
    int cls = int(n1.a * 15.0 + 0.5);
    vec3 vpO = viewFromDepth(uvj, dC1);
    float distO = length(vpO);
    float trans = texture(colortex3, uv).a;
    float waterVeil = 1.0 - 0.65 * step(0.3, trans);            // las lineas bajo agua / vidrio se atenuan
    float frontFade = (texture(depthtex0, uv).r < dC1 - 1e-6) ? 0.5 : 1.0;

#ifdef INK_OUTLINES
    {
        float dC = linearDepth(dC1);
        // grosor variable: mas fino con la distancia y modulado por ruido
        float ww = OUTLINE_WIDTH * mix(1.25, 0.65, smoothstep(10.0, 120.0, dC)) * (0.75 + 0.5 * nz.b);
        vec2 o = px * ww;
        float dR1 = texture(depthtex1, uvj + vec2(o.x, 0.0)).r;
        float dL1 = texture(depthtex1, uvj - vec2(o.x, 0.0)).r;
        float dU1 = texture(depthtex1, uvj + vec2(0.0, o.y)).r;
        float dD1 = texture(depthtex1, uvj - vec2(0.0, o.y)).r;
        float dR = linearDepth(dR1), dL = linearDepth(dL1), dU = linearDepth(dU1), dD = linearDepth(dD1);
        // diagonales: cierran los escalones de las lineas oblicuas (menos agujeros y dientes)
        float dRU = linearDepth(texture(depthtex1, uvj + o).r);
        float dLD = linearDepth(texture(depthtex1, uvj - o).r);
        float dRD = linearDepth(texture(depthtex1, uvj + vec2(o.x, -o.y)).r);
        float dLU = linearDepth(texture(depthtex1, uvj + vec2(-o.x, o.y)).r);
        // laplaciano relativo: ~0 en planos (incluso rasantes), alto en siluetas y pliegues de profundidad
        float lapC = (abs(dL + dR - 2.0 * dC) + abs(dU + dD - 2.0 * dC)) / max(dC, 0.5);
        float lapX = (abs(dLD + dRU - 2.0 * dC) + abs(dLU + dRD - 2.0 * dC)) / max(dC, 0.5);
        float lap = max(lapC, lapX * 0.9);
        // Umbral con antialiasing analitico: evita dientes blancos/coloridos en diagonales.
        float edgeAA = max(fwidth(lap) * 1.35, 0.004);
        float sil = smoothstep(0.045 - edgeAA, 0.085 + edgeAA, lap);

        vec4 nR = texture(colortex1, uvj + vec2(o.x, 0.0));
        vec4 nL = texture(colortex1, uvj - vec2(o.x, 0.0));
        vec4 nU = texture(colortex1, uvj + vec2(0.0, o.y));
        vec4 nD = texture(colortex1, uvj - vec2(0.0, o.y));
        vec3 nC = normalize(n1.rgb * 2.0 - 1.0);
        float farLim = far * 0.95;
        float okR = step(dR, farLim) * step(dC, farLim);
        float okL = step(dL, farLim) * step(dC, farLim);
        float okU = step(dU, farLim) * step(dC, farLim);
        float okD = step(dD, farLim) * step(dC, farLim);
        float cr = max(max((1.0 - dot(nC, normalize(nR.rgb * 2.0 - 1.0))) * okR, (1.0 - dot(nC, normalize(nL.rgb * 2.0 - 1.0))) * okL),
                       max((1.0 - dot(nC, normalize(nU.rgb * 2.0 - 1.0))) * okU, (1.0 - dot(nC, normalize(nD.rgb * 2.0 - 1.0))) * okD));
        float creaseAA = max(fwidth(cr) * 1.25, 0.015);
        float crease = smoothstep(0.42 - creaseAA, 0.72 + creaseAA, cr);

        // fronteras de material: entidades / mano se separan del fondo con trazo grueso
        float cR = nR.a * 15.0, cL = nL.a * 15.0, cU = nU.a * 15.0, cD = nD.a * 15.0, cC = n1.a * 15.0;
        float entC = step(6.5, cC);
        float entN = max(max(step(6.5, cR) * step(cR, 8.5), step(6.5, cL) * step(cL, 8.5)), max(step(6.5, cU) * step(cU, 8.5), step(6.5, cD) * step(cD, 8.5)));
        entC *= step(cC, 8.5);
        float matEdge = abs(entC - entN);
        float emisC = step(4.5, cC) * step(cC, 5.5);
        float emisN = max(max(step(4.5, cR) * step(cR, 5.5), step(4.5, cL) * step(cL, 5.5)), max(step(4.5, cU) * step(cU, 5.5), step(4.5, cD) * step(cD, 5.5)));
        float emisNear = max(emisC, emisN);

        float foliageDamp = (cls == M_FOLIAGE) ? 0.25 : 1.0;
        float handDamp = (cls == M_HAND) ? 0.6 : 1.0;
        float line = max(sil, max(crease * 0.65 * foliageDamp, matEdge * 0.9)) * handDamp;

        // lineas discontinuas con textura de tinta seca (canal B = pinceladas)
        float dry = texture(noisetex, gl_FragCoord.xy / 53.0 + tOff * 0.7).b;
#ifdef IRREGULAR_CONTOURS
        // La tinta conserva irregularidad organica sin romperse en puntos aislados.
        line *= mix(1.0, smoothstep(0.16, 0.78, dry), 0.22);
#endif
        float distMin = min(min(dC, dL), min(dR, min(dU, dD)));
        float fade = 1.0 - smoothstep(35.0, 140.0, distMin);
        line *= OUTLINE_STRENGTH * (1.0 - 0.75 * REAL_K) * fade * waterVeil * frontFade;
        // Suavizado final de cobertura para contornos finos a resoluciones bajas.
        line = smoothstep(0.08, 0.92, line);

        // detalle interior a lapiz: contraste de luminosidad entre vecinos (no en vegetacion)
#if INK_DETAIL > 0
        float lR = luma(texture(colortex0, uvj + vec2(px.x, 0.0)).rgb);
        float lL = luma(texture(colortex0, uvj - vec2(px.x, 0.0)).rgb);
        float lU = luma(texture(colortex0, uvj + vec2(0.0, px.y)).rgb);
        float lD = luma(texture(colortex0, uvj - vec2(0.0, px.y)).rgb);
        float le = abs(lL - lR) + abs(lU - lD);
        float det = smoothstep(0.22, 0.50, le) * 0.25 * float(INK_DETAIL) * (1.0 - line) * foliageDamp * fade * waterVeil;
        color *= 1.0 - det * 0.7;
#endif
        // color de tinta: indigo-violeta oscuro; luminosa (tono del propio color) junto a emisivos
        // tinta SIEMPRE oscura (negro azulado): sin lineas de color cerca de emisivos, que eran las que se veian como dientes de colores
        vec3 ink = mix(vec3(0.020, 0.012, 0.028), vec3(0.010, 0.010, 0.022), t.night);
        ink = mix(ink, vec3(0.06, 0.07, 0.12), bi.snow * 0.6);
        if (!isSky || sil > 0.0) color = mix(color, ink, saturate(line) * 0.96);
    }
#endif

    // ---- mundo de coordenadas para grabado y pinceladas ----
    vec3 feetO = (gbufferModelViewInverse * vec4(vpO, 1.0)).xyz;
    vec3 wpO = feetO + cameraPosition;
    vec3 nWO = mat3(gbufferModelViewInverse) * normalize(n1.rgb * 2.0 - 1.0);
    float lumC = luma(color);

#if HATCHING > 0
    // derivadas fuera de control de flujo no uniforme
    float hc1 = (wpO.x + wpO.z + wpO.y * 1.5) * 6.0;
    float hc2 = (wpO.x - wpO.z + wpO.y) * 6.0;
    float aa = fwidth(hc1);
    if (!isSky && cls != M_HAND && distO < 80.0) {
        float dark = 1.0 - smoothstep(0.08, 0.38, lumC);
        float l1 = 1.0 - smoothstep(0.18 - aa, 0.34 + aa, abs(fract(hc1) - 0.5));
        float hatch = l1;
    #if HATCHING >= 2
        float l2 = 1.0 - smoothstep(0.18 - aa, 0.34 + aa, abs(fract(hc2) - 0.5));
        hatch = max(l1, l2 * (1.0 - smoothstep(0.0, 0.55, lumC)) * float(HATCHING - 1) * 0.5);
    #endif
        float hfade = (1.0 - smoothstep(25.0, 70.0, distO)) * (1.0 - smoothstep(0.35, 0.70, aa)) * waterVeil;
        float h = hatch * dark * float(HATCHING) * 0.20 * hfade * (1.0 - REAL_K);
        color = mix(color, color * 0.35 + vec3(0.02, 0.01, 0.04), saturate(h));
    }
#endif

#ifdef PAINTERLY_FILTER
    if (!isSky && cls != M_HAND && distO < 80.0) {
        vec2 puv = (abs(nWO.y) > 0.7) ? wpO.xz : ((abs(nWO.x) > 0.7) ? wpO.zy : wpO.xy);
        float br = texture(noisetex, puv / 9.0).b * 0.6 + texture(noisetex, puv / 3.0 + 0.2).b * 0.4;
        float fadeP = (1.0 - smoothstep(30.0, 90.0, distO));
        color *= 1.0 + (br - 0.5) * 0.28 * PAINT_STRENGTH * fadeP * (1.0 - 0.8 * REAL_K);
    }
#endif

#ifdef HALFTONE
    {
        float cell = 5.0 * viewHeight / 768.0;
        vec2 g = rot2(gl_FragCoord.xy, 0.7853982) / cell;
        vec2 cuv = fract(g) - 0.5;
        float r = length(cuv) * 1.4142;
        float tone = 1.0 - smoothstep(0.15, 0.75, luma(color));
        float rad = sqrt(tone) * 0.95;
        float dotm = 1.0 - smoothstep(rad - 0.12, rad + 0.04, r);
        color = mix(color, color * 0.42 + vec3(0.03, 0.015, 0.05), dotm * HALFTONE_AMOUNT * tone * (isSky ? 0.4 : 1.0));
    }
#endif
    outColor = vec4(color, 1.0);
}
