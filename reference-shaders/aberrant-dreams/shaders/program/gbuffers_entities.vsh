// ABERRANT DREAMS - gbuffers_entities.vsh
#include "/lib/settings.glsl"
#include "/lib/common.glsl"
#include "/lib/wind.glsl"

out vec2 texcoord;
out vec2 lmcoord;
out vec4 glcolor;
out vec3 normalV;
out vec3 feetPos;

void main() {
    texcoord = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    vec2 lm = (gl_TextureMatrix[1] * gl_MultiTexCoord1).xy;
    lmcoord = saturate((lm - 0.03125) * 1.0322581);
    glcolor = gl_Color;
    normalV = normalize(gl_NormalMatrix * gl_Normal);
    vec4 viewPos = gl_ModelViewMatrix * gl_Vertex;
    feetPos = (gbufferModelViewInverse * viewPos).xyz;
    gl_Position = ps1Snap(gl_ProjectionMatrix * viewPos);
}
