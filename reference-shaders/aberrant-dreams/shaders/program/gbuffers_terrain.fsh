// ABERRANT DREAMS - gbuffers_terrain.fsh : iluminacion pictorica del terreno.
/* RENDERTARGETS: 0,1,2 */
/* DRAWBUFFERS:012 */
#include "/lib/settings.glsl"
#include "/lib/common.glsl"
#include "/lib/atmo.glsl"
#include "/lib/lighting.glsl"
#include "/lib/pbr.glsl"
#include "/lib/wind.glsl"

uniform sampler2D gtexture;
in vec2 texcoord;
in vec2 lmcoord;
in vec4 glcolor;
in vec3 normalV;
in vec3 feetPos;
flat in float matClass;
layout(location = 0) out vec4 o0;
layout(location = 1) out vec4 o1;
layout(location = 2) out vec4 o2;

void main() {
    vec4 tex = texture(gtexture, texcoord);
    if (tex.a < 0.1) discard;
    vec3 albedo = tex.rgb * glcolor.rgb;
    int cls = int(matClass + 0.5);
    vec3 nV = normalize(normalV);
    vec3 viewPos = (gbufferModelView * vec4(feetPos, 1.0)).xyz;
    vec3 wp = feetPos + cameraPosition;
    ADPBRMaterial pbr = adReadLabPBR(texcoord, viewPos, nV);
    nV = pbr.normalV;
    vec3 nW = normalize(mat3(gbufferModelViewInverse) * nV);
    if (cls == M_FOLIAGE) {            // normales base suavizadas; se conserva relieve LabPBR si el pack lo proporciona
        vec3 smoothN = normalize(mix(normalize(mat3(gbufferModelViewInverse) * normalV), vec3(0.0, 1.0, 0.0), 0.7));
        nW = normalize(mix(smoothN, nW, 0.42));
        nV = normalize(mat3(gbufferModelView) * nW);
    }
    float ndl = dot(nV, normalize(shadowLightPosition));
    float sh = shadowAt(feetPos, nW, ndl, gl_FragCoord.xy, lmcoord.y);
    // AO del mapa de material atenúa las hendiduras; el AO de pantalla se suma después.
    sh *= mix(0.55, 1.0, pbr.ao);
    float em;
    vec3 col = shadeSurface(albedo, cls, nV, nW, lmcoord, viewPos, wp, sh, gl_FragCoord.xy, 0, em);
    col = adApplyLabPBR(col, albedo, nV, viewPos, pbr.roughness, pbr.f0, pbr.metallic,
                        pbr.ao, pbr.porosity, pbr.subsurface, pbr.emission, sh);
    em = max(em, pbr.emission);
#ifdef WIND_TRAILS
    if (cls == M_FOLIAGE) {
        float trail = windTrailMask(wp) * WIND_TRAIL_STRENGTH * WIND_STRENGTH;
        vec3 trailTint = vec3(0.90, 0.96, 1.0); // blanco frío; evita una segunda muestra de ruido por fragmento
        col = mix(col, trailTint, clamp(trail * 0.32, 0.0, 0.24));
    }
#endif
    o0 = vec4(col, 1.0);
    o1 = vec4(nV * 0.5 + 0.5, float(cls) / 15.0);
    o2 = vec4(lmcoord, em, 1.0);
}
