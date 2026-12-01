// ABERRANT DREAMS - gbuffers_entities.fsh : cel shading, rim de color por grupo y flash de dano.
/* RENDERTARGETS: 0,1,2 */
/* DRAWBUFFERS:012 */
#include "/lib/settings.glsl"
#include "/lib/common.glsl"
#include "/lib/atmo.glsl"
#include "/lib/lighting.glsl"

uniform sampler2D gtexture;
uniform vec4 entityColor;
uniform int entityId;
in vec2 texcoord;
in vec2 lmcoord;
in vec4 glcolor;
in vec3 normalV;
in vec3 feetPos;
layout(location = 0) out vec4 o0;
layout(location = 1) out vec4 o1;
layout(location = 2) out vec4 o2;

void main() {
    vec4 tex = texture(gtexture, texcoord);
    if (tex.a < 0.1) discard;
    vec3 albedo = tex.rgb * glcolor.rgb;
    albedo = mix(albedo, entityColor.rgb, entityColor.a);
    vec3 nV = normalize(normalV);
    vec3 nW = normalize(mat3(gbufferModelViewInverse) * nV);
    vec3 viewPos = (gbufferModelView * vec4(feetPos, 1.0)).xyz;
    vec3 wp = feetPos + cameraPosition;
    float ndl = dot(nV, normalize(shadowLightPosition));
    float sh = shadowAt(feetPos, nW, ndl, gl_FragCoord.xy, lmcoord.y);
    float em;
    vec3 col = shadeSurface(albedo, M_ENTITY, nV, nW, lmcoord, viewPos, wp, sh, gl_FragCoord.xy, entityId, em);
    col = mix(col, entityColor.rgb * 1.2, entityColor.a * 0.5);
    o0 = vec4(col, tex.a * glcolor.a);
    o1 = vec4(nV * 0.5 + 0.5, float(M_ENTITY) / 15.0);
    o2 = vec4(lmcoord, em, 1.0);
}
