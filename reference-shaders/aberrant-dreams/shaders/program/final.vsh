// ABERRANT DREAMS - pasada de pantalla completa
#include "/lib/settings.glsl"
#include "/lib/common.glsl"

out vec2 texcoord;

void main() {
    texcoord = gl_MultiTexCoord0.xy;
    gl_Position = ftransform();
}
