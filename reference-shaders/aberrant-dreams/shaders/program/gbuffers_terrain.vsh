// ABERRANT DREAMS - gbuffers_terrain.vsh : terreno, viento de vegetacion, clasificacion de material, jitter PS1 opcional.
#include "/lib/settings.glsl"
#include "/lib/common.glsl"
#include "/lib/wind.glsl"

in vec4 mc_Entity;
in vec2 mc_midTexCoord;

out vec2 texcoord;
out vec2 lmcoord;
out vec4 glcolor;
out vec3 normalV;
out vec3 feetPos;
flat out float matClass;

void main() {
    texcoord = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    vec2 lm = (gl_TextureMatrix[1] * gl_MultiTexCoord1).xy;
    lmcoord = saturate((lm - 0.03125) * 1.0322581);
    glcolor = gl_Color;
    normalV = normalize(gl_NormalMatrix * gl_Normal);
    vec4 viewPos = gl_ModelViewMatrix * gl_Vertex;
    int id = int(mc_Entity.x + 0.5);
    matClass = float(classFromId(id));
    vec3 feet = (gbufferModelViewInverse * viewPos).xyz;
    if (isWindy(id)) {
        float top = (texcoord.y < mc_midTexCoord.y) ? 1.0 : 0.0;
        feet += windOffset(feet + cameraPosition, id, top);
        viewPos = gbufferModelView * vec4(feet, 1.0);
    }
    feetPos = feet;
    gl_Position = ps1Snap(gl_ProjectionMatrix * viewPos);
}
