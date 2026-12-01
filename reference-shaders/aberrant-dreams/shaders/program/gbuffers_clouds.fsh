// ABERRANT DREAMS - gbuffers_clouds.fsh : nubes que toman el color del cielo (rosas/naranjas al atardecer, oscuras de noche).
/* RENDERTARGETS: 0 */
/* DRAWBUFFERS:0 */
#include "/lib/settings.glsl"
#include "/lib/common.glsl"
#include "/lib/atmo.glsl"

uniform sampler2D gtexture;
in vec2 texcoord;
in vec4 glcolor;
in vec3 dirW;
layout(location = 0) out vec4 o0;

void main() {
#if VOLUMETRIC_CLOUDS > 0
    discard;   // las nubes volumetricas del cielo sustituyen a las vanilla
#endif
    vec4 tex = texture(gtexture, texcoord);
    if (tex.a < 0.05) discard;
    Tod t = getTod();
    vec3 base = skyGradient(normalize(vec3(dirW.x, max(dirW.y, 0.02), dirW.z)), t);
    vec3 under = base * 0.55 + vec3(0.02, 0.015, 0.03);
    vec3 top = base * 1.55 + vec3(0.07) * (t.day + t.dusk);
    vec3 col = mix(under, top, saturate(dirW.y * 2.0 + 0.3));
    col *= mix(vec3(1.0), vec3(0.85, 0.88, 1.0), rainStrength * 0.7);
    o0 = vec4(col, tex.a * glcolor.a);
}
