// ABERRANT DREAMS - shadow.fsh : escribe la profundidad (automatica) y, para translucidos, el color de la luz que pasa.
/* RENDERTARGETS: 0,1 */
/* DRAWBUFFERS:01 */
#include "/lib/settings.glsl"
#include "/lib/common.glsl"

uniform sampler2D gtexture;
in vec2 texcoord;
in vec4 glcolor;
flat in float vWater;
layout(location = 0) out vec4 outColor;
layout(location = 1) out vec4 outFlag;

void main() {
    vec4 c = texture(gtexture, texcoord) * glcolor;
    if (c.a < 0.1) discard;
    // agua: tinte petroleo/cian (la textura vanilla es casi gris); vidrio: color de su textura
    if (vWater > 0.5) c = vec4(0.20, 0.62, 0.74, 0.62);
    outColor = c;
    outFlag = vec4(vWater, 0.0, 0.0, 1.0);
}
