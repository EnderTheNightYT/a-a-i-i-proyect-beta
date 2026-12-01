# Investigación (resumen)
Fuentes consultadas en esta sesión: documentación de Iris (shaders.properties, custom textures, uniforms de bioma `biome`/`BIOME_*`, `lightningBoltPosition`, `thunderStrength`, carpetas de dimensión), OptiFine shaders docs, repos de ejemplo, y los anuncios oficiales de Mojang de las snapshots de 26.2 (Sulfur Caves: bloques sulfur, cinnabar, potent sulfur, sulfur spike; Sulfur Cube).
Hallazgos que cambiaron el diseño: (1) Iris/OptiFine cargan programas por dimensión sólo desde `world-1/` y `world1/` → envoltorios con `#define DIM_*`; (2) el bioma disponible es el del jugador → uniformes suavizados + respaldo temperatura/humedad; (3) los rayos sólo se detectan con `lightningBoltPosition` → sin destellos inventados; (4) el cielo vanilla no es controlable por pixel → se sustituye en composite donde depth==1.
Técnicas propias (no se copió código): laplaciano relativo de profundidad para contornos, partículas ancladas al mundo por celdas 3D y distancia al rayo, viento como campo continuo, cielo analítico por hora.
Descartado: SSR/TAA/volumétricos pesados (coste en RX 550), desenfoque gaussiano multi-pasada (bloom en un paso), texturas separadas de papel/pincel (empaquetadas en canales de `noise.png`).


## Investigación añadida para beta.2
- Iris PBR Standards confirma el acceso a mapas de recurso con sufijos `_n`/`_s` como `sampler2D normals` y `sampler2D specular`, y el macro `MC_TEXTURE_FORMAT_LAB_PBR` cuando el pack declara el formato.
- LabPBR 1.3: normal XY en R/G con Z reconstruido; B del normal es AO y A altura. En specular, R es smoothness perceptual (`roughness=(1-smoothness)^2`), G es F0/metales, B porosidad/SSS y A emisión. F0 en v1.3 es lineal.
- El decodificador sólo se activa con el marcador de formato de Iris, por lo que no interpreta RGB ordinario como PBR. El efecto de altura es microrelieve por derivadas, no parallax.
- Documentación oficial: https://shaders.properties/current/how-to/pbr_standards/ y https://shaders.properties/current/reference/attributes/at_tangent/ (la implementación actual reconstruye TBN con derivadas para reducir dependencia de atributos).
- Formato de ajustes/perfiles Iris: https://shaders.properties/current/reference/shadersproperties/shader_settings/
