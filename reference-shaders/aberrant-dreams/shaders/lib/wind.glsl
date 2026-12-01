// ABERRANT DREAMS - wind.glsl : viento de vegetacion y olas de agua (solo vertex shaders).
// Requiere common.glsl. El viento es una funcion CONTINUA de la posicion del mundo, asi los vertices
// compartidos entre bloques vecinos se mueven igual y no se abren grietas. El mismo codigo se usa en shadow.vsh.
#ifndef AD_WIND_GLSL
#define AD_WIND_GLSL

vec2 windDir() {
    float a = 0.55 + 0.35 * sin(frameTimeCounter * 0.045);
    return vec2(cos(a), sin(a));
}

float swayGust(vec3 wp) {
    vec2 gp = wp.xz * 0.016 + windDir() * frameTimeCounter * 0.045;
    float g = textureLod(noisetex, gp, 0.0).r;
    return g * g * (3.0 - 2.0 * g);
}

// id: 101 hojas, 102 plantas, 103 colgantes/algas, 104 bambu/cana, 107 nenufar. top: 1 mitad alta del sprite, 0 baja.
vec3 windOffset(vec3 wp, int id, float top) {
    float t = frameTimeCounter;
    float amp = WIND_STRENGTH * (1.0 + rainStrength * 0.9 + thunderStrength * 0.6);
    vec3 o = vec3(0.0);
    if (amp <= 0.001) return o;
    float g = swayGust(wp);
    vec2 wd = windDir();
    vec2 perp = vec2(-wd.y, wd.x);
    if (id == 101) {
        float ph = dot(wp, vec3(0.83, 0.57, 0.71));
        float s1 = sin(t * 1.25 + ph * 1.30);
        float s2 = sin(t * 2.90 + ph * 2.70 + 1.3);
        float s3 = sin(t * 0.80 + ph * 0.55 + 4.0);
        o.xz = wd * (0.020 + 0.050 * g) * (0.6 + 0.4 * s3) + vec2(s1, s2) * 0.014;
        o.y = s2 * 0.010 + (g - 0.4) * 0.012;
    } else if (id == 102 || id == 104) {
        float ph = wp.x * 0.71 + wp.z * 0.93;
        float lean = (0.25 + 0.95 * g) * (0.8 + 0.2 * sin(t * 0.9 + ph));
        float flut = sin(t * 2.4 + ph * 1.7) * 0.35 + sin(t * 4.1 + ph * 2.9) * 0.15;
        float h = (id == 104) ? top * 0.55 : top;
        o.xz = (wd * lean * 0.13 + perp * flut * 0.045) * h;
        o.y = -lean * 0.03 * h;
    } else if (id == 103) {
        float ph = dot(wp, vec3(0.9, 0.5, 0.8));
        o.xz = wd * (0.02 + 0.05 * g) + vec2(sin(t * 1.1 + ph), cos(t * 0.9 + ph * 1.3)) * 0.025;
    } else if (id == 107) {
        float ph = wp.x * 0.8 + wp.z * 0.6;
        o.y = sin(t * 1.3 + ph) * 0.012 + sin(t * 2.1 + ph * 1.7) * 0.006;
    }
    return o * amp;
}

bool isWindy(int id) { return id == 101 || id == 102 || id == 103 || id == 104 || id == 107; }

// Estelas finas y blancas sobre hojas: un campo de segmentos cortos, anclado al mundo.
// La fase resta tiempo, por lo que el patrón avanza en la dirección del viento y no parpadea al mover la cámara.
float windTrailMask(vec3 wp) {
#ifdef WIND_TRAILS
    vec2 d = windDir();
    vec2 side = vec2(-d.y, d.x);
    float gust = swayGust(wp);
    float laneCoord = dot(wp.xz, side) * 8.5;
    float along = dot(wp.xz, d) * 1.55 - frameTimeCounter * (0.72 + 0.42 * gust);
    float lane = floor(laneCoord);
    float segment = floor(along);
    float seed = hash12(vec2(lane + 13.0, segment + 29.0));
    float laneOffset = hash12(vec2(lane, segment + 71.0)) * 0.22;
    float lineDist = abs(fract(laneCoord + laneOffset) - 0.5);
    float line = 1.0 - smoothstep(0.018, 0.070, lineDist);
    float phase = abs(fract(along + seed * 0.73) - 0.5);
    float dashLength = mix(0.12, 0.34, hash12(vec2(lane + 5.0, segment + 3.0)));
    float dash = 1.0 - smoothstep(dashLength, dashLength + 0.075, phase);
    float sparse = step(0.70, hash12(vec2(lane + 31.0, segment + 11.0)));
    float breathe = 0.58 + 0.42 * sin(frameTimeCounter * 1.8 + seed * 6.2831853);
    return line * dash * sparse * breathe * (0.35 + 0.65 * gust);
#else
    return 0.0;
#endif
}

// ---- olas: altura y gradiente analitico (d/dx, d/dz) ----
float waveHeight(vec2 p, float t) {
    return sin(p.x * 0.85 + t * 1.05) * 0.5 + sin(p.y * 1.15 - t * 0.85 + p.x * 0.35) * 0.32 + sin((p.x - p.y) * 1.9 + t * 1.7) * 0.18;
}
vec2 waveGrad(vec2 p, float t) {
    float c1 = cos(p.x * 0.85 + t * 1.05);
    float c2 = cos(p.y * 1.15 - t * 0.85 + p.x * 0.35);
    float c3 = cos((p.x - p.y) * 1.9 + t * 1.7);
    return vec2(c1 * 0.85 * 0.5 + c2 * 0.35 * 0.32 + c3 * 1.9 * 0.18, c2 * 1.15 * 0.32 - c3 * 1.9 * 0.18);
}


// id de block.properties -> clase de material
int classFromId(int id) {
    if (id == 101 || id == 102 || id == 103 || id == 104 || id == 107) return M_FOLIAGE;
    if (id == 105) return M_SULFUR;
    if (id == 106) return M_CINNABAR;
    if (id == 110) return M_STONE;
    if (id == 111) return M_WOOD;
    if (id == 112) return M_METAL;
    if (id == 113) return M_EMISSIVE;
    if (id == 114) return M_CRYSTAL;
    if (id == 115) return M_SNOW;
    if (id == 116) return M_POP;
    return M_NONE;
}

// PS1: ajusta los vertices a una rejilla de baja resolucion en espacio de pantalla (vertices compartidos => sin grietas)
vec4 ps1Snap(vec4 p) {
#if defined VERTEX_JITTER || defined PS1_MODE
    if (p.w > 0.05) {
        vec2 g = vec2(viewWidth, viewHeight) / JITTER_RES * 0.5;
        vec2 ndc = p.xy / p.w;
        ndc = floor(ndc * g + 0.5) / g;
        p.xy = ndc * p.w;
    }
#endif
    return p;
}

#endif
