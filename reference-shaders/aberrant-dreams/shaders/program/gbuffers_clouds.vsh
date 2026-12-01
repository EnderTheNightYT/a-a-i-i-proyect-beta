// ABERRANT DREAMS - gbuffers_clouds.vsh
#include "/lib/settings.glsl"
#include "/lib/common.glsl"

out vec2 texcoord;
out vec4 glcolor;
out vec3 dirW;

void main() {
    texcoord = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    glcolor = gl_Color;
    vec4 viewPos = gl_ModelViewMatrix * gl_Vertex;
    dirW = normalize((gbufferModelViewInverse * viewPos).xyz);
    gl_Position = gl_ProjectionMatrix * viewPos;
}
