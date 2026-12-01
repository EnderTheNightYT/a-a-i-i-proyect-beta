// ABERRANT DREAMS - common.glsl : uniformes compartidos, utilidades matematicas y hashes.
// Todos los uniformes comunes se declaran AQUI (una sola vez por programa) para evitar redefiniciones.
#ifndef AD_COMMON_GLSL
#define AD_COMMON_GLSL

#if !defined DIM_NETHER && !defined DIM_END
  #define DIM_OVERWORLD
#endif

// clases de material (se guardan en el alfa de colortex1 como clase/15)
#define M_NONE 0
#define M_FOLIAGE 1
#define M_STONE 2
#define M_WOOD 3
#define M_METAL 4
#define M_EMISSIVE 5
#define M_CRYSTAL 6
#define M_ENTITY 7
#define M_HAND 8
#define M_SULFUR 9
#define M_CINNABAR 10
#define M_SNOW 11
#define M_POP 12

const float PI = 3.14159265359;
const float REAL_K = float(REALISM) / 3.0;   // 0 = estilo artistico completo, 1 = lo mas natural posible

uniform float frameTimeCounter;
uniform float rainStrength;
uniform float thunderStrength;
uniform float wetness;
uniform float viewWidth;
uniform float viewHeight;
uniform float near;
uniform float far;
uniform float blindness;
uniform float temperature;
uniform float rainfall;
uniform int worldTime;
uniform int moonPhase;
uniform int isEyeInWater;
uniform int heldBlockLightValue;
uniform int heldBlockLightValue2;
uniform ivec2 eyeBrightnessSmooth;
uniform vec3 sunPosition;
uniform vec3 moonPosition;
uniform vec3 shadowLightPosition;
uniform vec3 cameraPosition;
uniform vec3 previousCameraPosition;
uniform vec3 eyePosition;      // Iris: ojos del jugador en el mundo (en OptiFine vale 0 => se desactiva el reflejo propio)
uniform vec3 fogColor;
uniform vec4 lightningBoltPosition;
uniform mat4 gbufferModelView;
uniform mat4 gbufferModelViewInverse;
uniform mat4 gbufferProjection;
uniform mat4 gbufferProjectionInverse;
uniform sampler2D noisetex;
// uniformes de bioma personalizados (shaders.properties). Sin Iris valen 0.
uniform float biomeForest;
uniform float biomeDark;
uniform float biomePale;
uniform float biomeSwamp;
uniform float biomeMangrove;
uniform float biomeDesert;
uniform float biomeSnow;
uniform float biomePlains;
uniform float biomeCherry;
uniform float biomeSulfur;

float saturate(float x) { return clamp(x, 0.0, 1.0); }
vec2 saturate(vec2 x) { return clamp(x, 0.0, 1.0); }
vec3 saturate(vec3 x) { return clamp(x, 0.0, 1.0); }

float luma(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }
vec3 satur(vec3 c, float s) { return mix(vec3(luma(c)), c, s); }
vec2 rot2(vec2 v, float a) { float s = sin(a), c = cos(a); return vec2(c * v.x - s * v.y, s * v.x + c * v.y); }

// base ortonormal alrededor de un vector (astros, reflejos de la luz, hojas del viento)
void astroBasis(vec3 s, out vec3 r, out vec3 u) {
    vec3 up = (abs(s.y) < 0.95) ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0);
    r = normalize(cross(up, s));
    u = cross(s, r);
}

// ---- hashes enteros (PCG) ----
uint pcg(uint v) {
    uint state = v * 747796405u + 2891336653u;
    uint word = ((state >> ((state >> 28u) + 4u)) ^ state) * 277803737u;
    return (word >> 22u) ^ word;
}
const float INV_U32 = 1.0 / 4294967295.0;
float hash12(vec2 p) {
    ivec2 i = ivec2(floor(p));
    return float(pcg(uint(i.x) + pcg(uint(i.y)))) * INV_U32;
}
float hash13(vec3 p) {
    ivec3 i = ivec3(floor(p));
    return float(pcg(uint(i.x) + pcg(uint(i.y) + pcg(uint(i.z))))) * INV_U32;
}
vec3 hash33(vec3 p) {
    ivec3 i = ivec3(floor(p));
    uint h = pcg(uint(i.x) + pcg(uint(i.y) + pcg(uint(i.z))));
    uint h2 = pcg(h);
    uint h3 = pcg(h2);
    return vec3(float(h), float(h2), float(h3)) * INV_U32;
}

// ondas suaves de gotas de lluvia: devuelve la direccion/amplitud del gradiente (x,z) de pequenos anillos que nacen y se expanden
vec2 rainRipples(vec2 p) {
    vec2 cell = floor(p);
    vec2 f = fract(p);
    float id = hash12(cell);
    vec2 c = vec2(0.3 + 0.4 * hash12(cell + 7.1), 0.3 + 0.4 * hash12(cell + 13.7));
    float ph = fract(frameTimeCounter * (0.9 + 0.4 * id) + id * 5.0);
    vec2 d = f - c;
    float r = length(d);
    float rr = ph * 0.46;
    float env = exp(-pow((r - rr) * 13.0, 2.0)) * (1.0 - ph) * step(0.30, hash12(cell + 3.0));
    return normalize(d + vec2(1e-4)) * env * cos((r - rr) * 38.0);
}

// ---- dithering de Bayer (0..1) ----
float bayer2(vec2 a) { a = floor(a); return fract(a.x / 2.0 + a.y * a.y * 0.75); }
float bayer4(vec2 a) { return bayer2(0.5 * a) * 0.25 + bayer2(a); }
float bayer8(vec2 a) { return bayer4(0.5 * a) * 0.25 + bayer2(a); }

// ---- sombras: distorsion (debe coincidir en shadow.vsh y en lighting.glsl) ----
vec2 shadowDistort(vec2 p) {
    const float B = 0.85;
    float d = length(p) * B + (1.0 - B);
    return p / d;
}

// ---- profundidad ----
float linearDepth(float d) { return 2.0 * near * far / (far + near - (2.0 * d - 1.0) * (far - near)); }
vec3 viewFromDepth(vec2 uv, float d) {
    vec4 p = gbufferProjectionInverse * vec4(uv * 2.0 - 1.0, d * 2.0 - 1.0, 1.0);
    return p.xyz / p.w;
}

// ---- ruido muestreado de la textura propia ----
float noiseR(vec2 p) { return texture(noisetex, p).r; }
float noiseG(vec2 p) { return texture(noisetex, p).g; }

#endif
