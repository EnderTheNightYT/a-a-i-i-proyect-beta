// ABERRANT DREAMS - gbuffers_water.fsh : agua ligeramente magica (color por profundidad, brillos, destellos) y vidrio.
/* RENDERTARGETS: 0,3 */
/* DRAWBUFFERS:03 */
#include "/lib/settings.glsl"
#include "/lib/common.glsl"
#include "/lib/atmo.glsl"
#include "/lib/lighting.glsl"
#include "/lib/wind.glsl"
#include "/lib/pbr.glsl"

uniform sampler2D gtexture;
uniform sampler2D depthtex1;
in vec2 texcoord;
in vec2 lmcoord;
in vec4 glcolor;
in vec3 normalV;
in vec3 feetPos;
flat in float vId;
layout(location = 0) out vec4 o0;
layout(location = 1) out vec4 o3;

void main() {
    int id = int(vId + 0.5);
    vec4 tex = texture(gtexture, texcoord);
    Tod t = getTod();
    Bio b = getBio();
    vec3 viewPos = (gbufferModelView * vec4(feetPos, 1.0)).xyz;
    vec3 wp = feetPos + cameraPosition;
    vec3 V = -normalize(viewPos);
    vec3 nV = normalize(normalV);
    vec3 nW0 = normalize(mat3(gbufferModelViewInverse) * nV);
    float em;

    if (id == 200) {
        float tt = frameTimeCounter;
        vec2 g = waveGrad(wp.xz, tt);
        vec2 rip = (texture(noisetex, wp.xz * 0.11 + vec2(tt * 0.012, -tt * 0.009)).rg - 0.5) * 0.55
                 + (texture(noisetex, wp.xz * 0.31 - vec2(tt * 0.02, tt * 0.015)).rg - 0.5) * 0.30;
        vec3 nWave = normalize(vec3(-g.x * 0.10 - rip.x * 0.5, 1.0, -g.y * 0.10 - rip.y * 0.5) * vec3(WATER_DISTORTION, 1.0, WATER_DISTORTION) + vec3(0.0, 0.0, 0.0));
        float rippleGlint = 0.0;
#ifdef WEATHER_EFFECTS
        {   // gotas de lluvia: pequenas ondas suaves sobre el agua (deforman el reflejo y dejan anillos de brillo)
            vec2 rg = rainRipples(wp.xz * 0.9) + rainRipples(wp.xz * 1.7 + 17.0);
            nWave = normalize(nWave + vec3(rg.x, 0.0, rg.y) * 0.28 * rainStrength);
            rippleGlint = pow(saturate(length(rg)), 1.5) * rainStrength;
        }
#endif
        vec3 nW = normalize(mix(nW0, nWave, step(0.5, nW0.y)));
        nV = normalize(mat3(gbufferModelView) * nW);

        // grosor de la columna de agua -> color y opacidad
        vec2 suv = gl_FragCoord.xy / vec2(viewWidth, viewHeight);
        float dOpq = texture(depthtex1, suv).r;
        float surfDist = length(viewPos);
        float optDist = (dOpq >= 1.0) ? 64.0 : length(viewFromDepth(suv, dOpq));
        float thick = clamp((optDist - surfDist) * 0.18, 0.0, 1.0);

        vec3 shallow = vec3(0.12, 0.46, 0.50);
        vec3 deep = vec3(0.012, 0.075, 0.150);
        shallow = mix(shallow, vec3(0.20, 0.28, 0.16), b.swamp * 0.8);
        deep = mix(deep, vec3(0.05, 0.04, 0.09), b.swamp * 0.8);
        shallow = mix(shallow, vec3(0.55, 0.60, 0.20), b.sulfur * 0.7);
        deep = mix(deep, vec3(0.20, 0.20, 0.05), b.sulfur * 0.7);
        vec3 wcol = mix(shallow, deep, sqrt(thick));
        wcol *= 0.80 + 0.5 * luma(tex.rgb);

        float ndl = dot(nV, normalize(shadowLightPosition));
        float sh = shadowAt(feetPos, nW, ndl, gl_FragCoord.xy, lmcoord.y);
        vec3 col = shadeSurface(wcol, M_NONE, nV, nW, lmcoord, viewPos, wp, sh, gl_FragCoord.xy, 0, em);

        // brillo especular del sol / luna en bandas
        vec3 Lv = normalize(shadowLightPosition);
        vec3 R = reflect(-Lv, nV);
        float sp = smoothstep(0.25, 0.60, pow(saturate(dot(R, V)), 120.0)) * sh * smoothstep(0.4, 0.9, lmcoord.y);
        vec3 keyCol = mix(vec3(1.0, 0.85, 0.60), vec3(0.45, 0.65, 1.0), t.night);
        col += keyCol * sp * 2.0 * (1.0 - 0.8 * rainStrength);
        // destellos magicos: tono que oscila entre cian y magenta, suave (sin parpadeos bruscos)
        float sn = texture(noisetex, wp.xz * 0.43 + vec2(tt * 0.03, tt * 0.021)).r;
        float sp2 = smoothstep(0.86, 0.97, sn) * (0.5 + 0.5 * sin(tt * 1.7 + wp.x * 2.0 + wp.z * 3.0));
        vec3 hue = mix(vec3(0.15, 0.90, 1.00), vec3(1.00, 0.25, 0.75), 0.5 + 0.5 * sin(tt * 0.4 + wp.x * 0.2));
        col += hue * sp2 * (0.30 + 0.5 * b.swamp + 0.6 * b.sulfur) * (1.0 - t.day * 0.5) * smoothstep(0.2, 0.8, lmcoord.y + lmcoord.x);
        col += vec3(0.80, 0.90, 1.00) * rippleGlint * 0.30 * (0.30 + 0.70 * lightLevel(t));
        float alpha = mix(0.38, 0.90, sqrt(thick));
#ifdef WATER_FOAM
        {
            float foamN = texture(noisetex, wp.xz * 0.9 + vec2(tt * 0.05, -tt * 0.04)).g;
            float foam = (1.0 - smoothstep(0.0, 0.10, thick)) * smoothstep(0.42, 0.62, foamN + 0.15 * sin(tt * 1.5 + wp.x * 3.0 + wp.z * 2.0)) * step(0.5, nW0.y);
            col = mix(col, vec3(0.82, 0.92, 0.96) * (0.45 + 0.55 * lightLevel(t)), foam * 0.75);
            alpha = mix(alpha, 0.95, foam);
        }
#endif
        o0 = vec4(col, alpha);
        o3 = vec4(nV * 0.5 + 0.5, 1.0);
    } else {
        vec4 c = tex * glcolor;
        if (c.a < 0.01) discard;
        vec3 nW = nW0;
        ADPBRMaterial pbr = adReadLabPBR(texcoord, viewPos, nV);
        nV = pbr.normalV;
        nW = normalize(mat3(gbufferModelViewInverse) * nV);
        float ndl = dot(nV, normalize(shadowLightPosition));
        float sh = shadowAt(feetPos, nW, ndl, gl_FragCoord.xy, lmcoord.y);
        sh *= mix(0.55, 1.0, pbr.ao);
        vec3 col = shadeSurface(c.rgb, M_NONE, nV, nW, lmcoord, viewPos, wp, sh, gl_FragCoord.xy, 0, em);
        if (id == 201) {   // portal del Nether: emisivo y palpitante
            col = c.rgb * (1.5 + 0.35 * sin(frameTimeCounter * 1.3 + wp.x + wp.z));
        } else {
            col = adApplyLabPBR(col, c.rgb, nV, viewPos, pbr.roughness, pbr.f0, pbr.metallic,
                                pbr.ao, pbr.porosity, pbr.subsurface, pbr.emission, sh);
        }
        o0 = vec4(col, c.a);
        o3 = vec4(nV * 0.5 + 0.5, 0.6);
    }
}
