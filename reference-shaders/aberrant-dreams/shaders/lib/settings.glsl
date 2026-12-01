// ABERRANT DREAMS - opciones (generado por tools/gen.py). Los valores por defecto equivalen al estilo DREAMER + rendimiento LOW (RX 550).


// ---------------- STYLE ----------------
#define CEL_SHADING
#define CEL_BANDS 4 // [2 3 4 5 6]
#define CEL_SOFTNESS 0.35 // [0.1 0.2 0.35 0.5 0.7]
#define INK_OUTLINES
#define OUTLINE_STRENGTH 0.75 // [0.25 0.5 0.75 1.0 1.25]
#define OUTLINE_WIDTH 1.0 // [0.75 1.0 1.5 2.0]
#define IRREGULAR_CONTOURS
#define LINE_BOIL 0 // [0 1 2]
#define INK_DETAIL 1 // [0 1 2]
#define HATCHING 1 // [0 1 2 3]
#define PAINTERLY_FILTER
#define PAINT_STRENGTH 0.6 // [0.2 0.4 0.6 0.8 1.0]
//#define HALFTONE
#define HALFTONE_AMOUNT 0.45 // [0.15 0.3 0.45 0.6 0.8]
#define GRAIN
#define GRAIN_AMOUNT 0.3 // [0.1 0.2 0.3 0.45 0.6 0.8]
//#define DITHERING
//#define PIXELATION
#define PIXELATION_SIZE 3 // [2 3 4 6 8]

// ---------------- LIGHTING ----------------
#define BLOOM
#define BLOOM_AMOUNT 0.8 // [0.3 0.5 0.8 1.1 1.5]
#define BLOOM_TAPS 8 // [6 8 12 16]
#define EMISSIVE_BOUNCE
#define EMISSIVE_BOUNCE_STRENGTH 1.5 // [0.5 0.75 1.0 1.25 1.5 1.75 2.0]
#define AMBIENT_OCCLUSION
#define AO_STRENGTH 0.75 // [0.25 0.5 0.75 1.0 1.25]
#define AO_SAMPLES 4 // [4 6 8 12]
const int shadowMapResolution = 1024; // [512 1024 1536 2048 3072]
const float shadowDistance = 64.0; // [48.0 64.0 96.0 128.0 160.0]
#define SHADOW_FILTER 1 // [0 1 2]
#define NEON_INTENSITY 0.8 // [0.0 0.4 0.8 1.2 1.6 2.0 3.0]
#define NEON_AMBIENT 0.5 // [0.0 0.5 1.0 1.5 2.0 3.0]
#define RIM_LIGHTING 0.8 // [0.0 0.4 0.8 1.2 1.6]
#define COLOR_GRADING
#define GRADE_STRENGTH 1.0 // [0.5 0.75 1.0 1.25 1.5]
#define BRIGHTNESS 1.0 // [0.8 0.9 1.0 1.1 1.2 1.35]
#define LIGHT_SHAFTS 1 // [0 1]
#define GODRAY_INTENSITY 1.5 // [0.5 1.0 1.5 2.0 3.0]
#define GODRAY_REACH 0.85 // [0.5 0.7 0.85 1.0]
#define GODRAY_DECAY 0.94 // [0.88 0.92 0.94 0.97]
#define SHAFT_SAMPLES 8 // [6 8 12 16 24]

// ---------------- ATMOSPHERE ----------------
#define FOG_DENSITY 1.0 // [0.0 0.5 0.75 1.0 1.5 2.0 3.0]
#define FOG_ANIMATION 1.0 // [0.0 0.5 1.0 2.0]
#define WIND_STRENGTH 1.0 // [0.0 0.5 1.0 1.5 2.0]
#define WIND_TRAILS
#define WIND_TRAIL_STRENGTH 0.45 // [0.15 0.3 0.45 0.6 0.8]
#define WATER_DISTORTION 1.0 // [0.0 0.5 1.0 1.5 2.0]
#define WATER_REFLECTIONS 0 // [0 1 2]
#define ATMOSPHERIC_NOISE 1.0 // [0.0 0.5 1.0 1.5]
#define WEATHER_EFFECTS
#define BIOME_ATMOSPHERE
#define AMBIENT_MOTES
#define MOTES_AMOUNT 1.0 // [0.5 1.0 1.5 2.0]

// ---------------- RETRO ----------------
//#define PS1_MODE
//#define VERTEX_JITTER
#define JITTER_RES 3.0 // [2.0 3.0 4.0 6.0]
//#define CRT_EFFECT
//#define VHS_EFFECT
//#define RETRO_COLOR_BANDING
#define RETRO_LEVELS 16 // [4 6 8 12 16 24 32]
#define CHROMATIC_ABERRATION 0.0 // [0.0 0.1 0.15 0.3 0.5 0.75 1.0]

// ---------------- HORROR ----------------
#define DARK_ATMOSPHERE 0.35 // [0.0 0.2 0.35 0.5 0.7 1.0]
#define NIGHT_DISTORTION 0.4 // [0.0 0.2 0.4 0.7 1.0]
#define SUPERNATURAL_FOG 0.5 // [0.0 0.25 0.5 0.75 1.0]
#define VIGNETTE
#define VIGNETTE_AMOUNT 0.45 // [0.15 0.3 0.45 0.65 0.85]

// ---------------- STYLE ----------------
#define ANTIALIASING
#define SURFACE_RELIEF 2 // [0 1 2 3]

// ---------------- LIGHTING ----------------
#define LIGHT_GLINTS 2 // [0 1 2 3]
#define LIGHT_FLARES 1 // [0 1 2 3]
#define VOLUMETRIC_LIGHT 1 // [0 1 2 3]
#define COLORED_SHADOWS
#define WATER_CAUSTICS

// ---------------- ATMOSPHERE ----------------
#define WIND_STREAKS 1 // [0 1 2 3]
#define WIND_LEAVES

// ---------------- STYLE ----------------
#define REALISM 0 // [0 1 2 3]
#define IMAGE_SHARPEN 0 // [0 1 2 3]

// ---------------- LIGHTING ----------------
#define CONTACT_SHADOWS 0 // [0 1 2 3]
#define SCREEN_GI 0 // [0 1 2 3]
#define REFLECTIVE_MATERIALS 1 // [0 1 2]

// ---------------- ATMOSPHERE ----------------
#define NIGHT_AURORA
#define ART_DECO_SKY
#define WATER_FOAM

// ---------------- LIGHTING ----------------
#define LIGHT_FLICKER

// ---------------- ATMOSPHERE ----------------
#define CLOUD_SHADOWS
#define LEAF_VARIATION
#define LAYERED_HAZE

// ---------------- LIGHTING ----------------
#define HALATION
#define REFLECTION_BLUR 0.5 // [0.0 0.5 1.0 1.5 2.0]
#define SOFT_MIRRORS 1 // [0 1 2]
#define SURFACE_BOUNCE 1 // [0 1 2 3]

// ---------------- ATMOSPHERE ----------------
#define VOLUMETRIC_CLOUDS 1 // [0 1 2 3]

// ---------------- LIGHTING ----------------
#define MIRROR_REFLECTIONS 2 // [0 1 2 3]
#define IRIDESCENCE 1 // [0 1 2 3]
#define REFRACTION 1 // [0 1 2 3]
#define HELD_LIGHT
#define EYE_ADAPTATION

// ---------------- ATMOSPHERE ----------------
#define LENS_RAIN
#define RAINBOW

// ---------------- LIGHTING ----------------
#define PLAYER_REFLECTION
#define WATER_LIGHT_PILLARS 1 // [0 1 2 3]

// ---------------- ATMOSPHERE ----------------
#define WATER_TURBULENCE 2 // [0 1 2 3]

// ---------------- LIGHTING ----------------
#define PLAYER_BODY_ANIM
#define SSR_ENABLED
#define SSR_STRENGTH 1.0 // [0.5 0.75 1.0 1.25 1.5]
#define SSR_MAX_DISTANCE 48 // [16 32 48 64 96]
#define SSR_STEPS 16 // [12 16 24 32 48]
#define FRESNEL_STRENGTH 1.0 // [0.5 0.75 1.0 1.25 1.5]
#define REFLECTION_FADE 1.0 // [0.0 0.5 1.0 1.5]
#define GRAY_FILTER 1 // [0 1 2 3]
#define SUN_GLITTER 2 // [0 1 2 3]
