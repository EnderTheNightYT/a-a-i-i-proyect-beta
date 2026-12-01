// ABERRANT DREAMS - gbuffers_textured.fsh : texturas sin iluminacion (se conservan brillos propios).
/* RENDERTARGETS: 0 */
/* DRAWBUFFERS:0 */
#include "/lib/settings.glsl"
#include "/lib/common.glsl"

uniform sampler2D gtexture;
in vec2 texcoord;
in vec4 glcolor;
layout(location = 0) out vec4 o0;

void main() {
    vec4 c = texture(gtexture, texcoord) * glcolor;
    if (c.a < 0.02) discard;
    o0 = c;
}
