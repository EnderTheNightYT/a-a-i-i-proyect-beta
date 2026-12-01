// ABERRANT DREAMS - gbuffers_hand.fsh : mano e items en primera persona (sin mapa de sombras).
/* RENDERTARGETS: 0,1,2 */
/* DRAWBUFFERS:012 */
#include "/lib/settings.glsl"
#include "/lib/common.glsl"
#include "/lib/atmo.glsl"
#include "/lib/lighting.glsl"

uniform sampler2D gtexture;
in vec2 texcoord;
in vec2 lmcoord;
in vec4 glcolor;
in vec3 normalV;
in vec3 viewPosV;
layout(location = 0) out vec4 o0;
layout(location = 1) out vec4 o1;
layout(location = 2) out vec4 o2;

void main() {
    vec4 tex = texture(gtexture, texcoord);
    if (tex.a < 0.1) discard;
    vec3 albedo = tex.rgb * glcolor.rgb;
    vec3 nV = normalize(normalV);
    vec3 nW = normalize(mat3(gbufferModelViewInverse) * nV);
    float sh = smoothstep(0.35, 0.9, lmcoord.y);
    float em;
    vec3 col = shadeSurface(albedo, M_HAND, nV, nW, lmcoord, viewPosV, viewPosV * 2.0, sh, gl_FragCoord.xy, 0, em);
    o0 = vec4(col, tex.a * glcolor.a);
    o1 = vec4(nV * 0.5 + 0.5, float(M_HAND) / 15.0);
    o2 = vec4(lmcoord, em, 1.0);
}
