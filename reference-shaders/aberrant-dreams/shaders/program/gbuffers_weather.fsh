// ABERRANT DREAMS - gbuffers_weather.fsh : lluvia fria y nieve tenue.
/* RENDERTARGETS: 0 */
/* DRAWBUFFERS:0 */
#include "/lib/settings.glsl"
#include "/lib/common.glsl"
#include "/lib/atmo.glsl"

uniform sampler2D gtexture;
in vec2 texcoord;
in vec2 lmcoord;
in vec4 glcolor;
layout(location = 0) out vec4 o0;

void main() {
    vec4 tex = texture(gtexture, texcoord);
    if (tex.a < 0.02) discard;
    Tod t = getTod();
#ifdef WEATHER_EFFECTS
    vec3 col = tex.rgb * vec3(0.72, 0.85, 1.10) * (0.40 + 0.60 * lightLevel(t));
    {   // cada gota capta un poco del cielo, de la luz de bloque cercana y del brillo del sol / luna (aprox., no reflejo real)
        vec3 skyC = skyGradient(normalize(vec3(0.2, 0.45, 0.85)), t);
        col = mix(col, skyC * 1.6 + 0.08, 0.45);
        col += vec3(1.0, 0.62, 0.30) * pow(lmcoord.x, 3.0) * 0.55;
        vec3 vdir = normalize(viewFromDepth(gl_FragCoord.xy / vec2(viewWidth, viewHeight), gl_FragCoord.z));
        float glint = pow(saturate(dot(vdir, normalize(shadowLightPosition))), 6.0);
        vec3 lc = mix(vec3(1.0, 0.85, 0.65), vec3(0.45, 0.60, 1.0), t.night);
        col += lc * glint * 0.8 * (1.0 - 0.5 * rainStrength);
    }
    float a = tex.a * glcolor.a * 0.80;
#else
    vec3 col = tex.rgb;
    float a = tex.a * glcolor.a;
#endif
    o0 = vec4(col, a * mix(0.55, 1.0, lmcoord.y));
}
