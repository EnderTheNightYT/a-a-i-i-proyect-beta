// ABERRANT DREAMS - gbuffers_weather.vsh
#include "/lib/settings.glsl"
#include "/lib/common.glsl"

out vec2 texcoord;
out vec2 lmcoord;
out vec4 glcolor;

void main() {
    texcoord = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    vec2 lm = (gl_TextureMatrix[1] * gl_MultiTexCoord1).xy;
    lmcoord = saturate((lm - 0.03125) * 1.0322581);
    glcolor = gl_Color;
    gl_Position = ftransform();
}
