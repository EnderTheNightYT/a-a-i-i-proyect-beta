// ABERRANT DREAMS - gbuffers_textured_lit.fsh : particulas teñidas por el ambiente y la luz de bloque.
/* RENDERTARGETS: 0 */
/* DRAWBUFFERS:0 */
#include "/lib/settings.glsl"
#include "/lib/common.glsl"
#include "/lib/atmo.glsl"
#include "/lib/lighting.glsl"

uniform sampler2D gtexture;
in vec2 texcoord;
in vec2 lmcoord;
in vec4 glcolor;
in vec3 feetPos;
layout(location = 0) out vec4 o0;

void main() {
    vec4 c = texture(gtexture, texcoord) * glcolor;
    if (c.a < 0.02) discard;
    o0 = vec4(simpleLit(c.rgb, lmcoord, feetPos + cameraPosition), c.a);
}
