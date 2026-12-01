// ABERRANT DREAMS - pbr.glsl
// Decodificador opcional LabPBR 1.3. Iris enlaza los atlas "normals" y "specular"
// de resource packs que declaran format=lab-pbr/1.3 en texture.properties.
// Sin ese marcador, la superficie conserva el sombreado artístico de respaldo.
#ifndef AD_PBR_GLSL
#define AD_PBR_GLSL

uniform sampler2D normals;
uniform sampler2D specular;

struct ADPBRMaterial {
    vec3 normalV;
    float ao;
    float roughness;
    float f0;
    float metallic;
    float porosity;
    float subsurface;
    float emission;
};

ADPBRMaterial adReadLabPBR(vec2 uv, vec3 viewPos, vec3 geometricNormalV) {
    ADPBRMaterial m;
    m.normalV = normalize(geometricNormalV);
    m.ao = 1.0;
    m.roughness = 0.78;
    m.f0 = 0.04;
    m.metallic = 0.0;
    m.porosity = 0.0;
    m.subsurface = 0.0;
    m.emission = 0.0;

#ifdef MC_TEXTURE_FORMAT_LAB_PBR
    vec4 nTex = texture(normals, uv);
    vec4 sTex = texture(specular, uv);

    // LabPBR: normal XY en DirectX (Y-); el Z se reconstruye. B del mapa normal = AO.
    vec2 nXY = nTex.rg * 2.0 - 1.0;
    nXY.y = -nXY.y;
    float nZ = sqrt(max(1.0 - dot(nXY, nXY), 0.0001));
    vec3 nTS = normalize(vec3(nXY, nZ));

    // El alpha del normal es altura (0 = 25% de profundidad, 1 = superficie).
    // Su gradiente produce un relieve muy leve en las grietas y hendiduras, sin POM.
    float heightField = (1.0 - nTex.a) * 0.25;
    vec2 heightSlope = clamp(vec2(dFdx(heightField), dFdy(heightField)) * 14.0, vec2(-0.30), vec2(0.30));
    nTS.xy -= heightSlope;
    nTS = normalize(nTS);

    // Base tangente reconstruida con derivadas de posición/UV. No necesita un atributo
    // tangent externo y conserva una ruta de respaldo para OptiFine sin macros LabPBR.
    vec3 dpdx = dFdx(viewPos);
    vec3 dpdy = dFdy(viewPos);
    vec2 duvdx = dFdx(uv);
    vec2 duvdy = dFdy(uv);
    float det = duvdx.x * duvdy.y - duvdx.y * duvdy.x;
    if (abs(det) > 0.00001) {
        vec3 T = (dpdx * duvdy.y - dpdy * duvdx.y) / det;
        vec3 B = (-dpdx * duvdy.x + dpdy * duvdx.x) / det;
        vec3 N = normalize(geometricNormalV);
        T = normalize(T - N * dot(T, N));
        B = normalize(B - N * dot(B, N));
        if (dot(cross(T, B), N) < 0.0) B = -B;
        m.normalV = normalize(mat3(T, B, N) * nTS);
    }

    m.ao = clamp(nTex.b, 0.0, 1.0);

    // LabPBR 1.3: R = smoothness perceptual; roughness lineal = (1 - smoothness)^2.
    m.roughness = clamp(pow(1.0 - sTex.r, 2.0), 0.035, 1.0);

    // G 0..229 = F0 lineal; 230..254 = metal predefinido; 255 = metal personalizado.
    float gByte = floor(sTex.g * 255.0 + 0.5);
    m.metallic = step(230.0, gByte);
    m.f0 = (gByte < 230.0) ? clamp(sTex.g, 0.0, 0.90) : 0.04;

    // B 0..64 = porosidad; 65..255 = subsurface scattering.
    float bByte = floor(sTex.b * 255.0 + 0.5);
    m.porosity = (bByte <= 64.0) ? clamp(bByte / 64.0, 0.0, 1.0) : 0.0;
    m.subsurface = (bByte >= 65.0) ? clamp((bByte - 65.0) / 190.0, 0.0, 1.0) : 0.0;

    // A 0..254 = emisión; 255 significa "sin emisión" (alpha RGB por defecto).
    float aByte = floor(sTex.a * 255.0 + 0.5);
    m.emission = (aByte <= 254.0) ? clamp(aByte / 254.0, 0.0, 1.0) : 0.0;
#endif
    return m;
}

#endif
