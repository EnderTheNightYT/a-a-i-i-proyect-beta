// ABERRANT DREAMS - shadow.vsh : mapa de sombras con la MISMA deformacion de viento que el terreno.
#include "/lib/settings.glsl"
#include "/lib/common.glsl"
#include "/lib/wind.glsl"

in vec4 mc_Entity;
in vec2 mc_midTexCoord;
uniform mat4 shadowModelView;
uniform mat4 shadowModelViewInverse;

out vec2 texcoord;
out vec4 glcolor;
flat out float vWater;

void main() {
    texcoord = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    glcolor = gl_Color;
    vec4 vp = gl_ModelViewMatrix * gl_Vertex;
    int id = int(mc_Entity.x + 0.5);
    vWater = (id == 200) ? 1.0 : 0.0;
    if (isWindy(id)) {
        float top = (texcoord.y < mc_midTexCoord.y) ? 1.0 : 0.0;
        vec3 feet = (shadowModelViewInverse * vp).xyz;
        feet += windOffset(feet + cameraPosition, id, top);
        vp = shadowModelView * vec4(feet, 1.0);
    }
    vec4 clip = gl_ProjectionMatrix * vp;
    clip.xy = shadowDistort(clip.xy);
    gl_Position = clip;
}
