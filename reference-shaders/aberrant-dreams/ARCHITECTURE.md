# Arquitectura
Gbuffers (terrain, water, entities, hand, textured, textured_lit, clouds, weather) iluminan en forward y escriben: colortex0 color HDR, colortex1 normal de vista + clase de material (alfa = clase/15), colortex2 lightmap + emisión; el agua escribe colortex0 (mezcla) y colortex3 (normal + bandera, sin mezcla).
Cadena de pantalla: composite (cielo propio, refracción/reflejos, AO, niebla, partículas, medios) → composite1 (bloom + rayos) → composite2 (tinta, grabado, pinceladas, halftone) → final (lente, retro, tonemap/grading, grano, viñeta).
Cada programa raíz es un envoltorio de 3 líneas (`#version 330 compatibility` + `#define DIM_*` + `#include "/program/..."`) y existe también en `world-1/` y `world1/`.
Clases de material: 1 follaje, 2 piedra, 3 madera, 4 metal, 5 emisivo, 6 cristal, 7 entidad, 8 mano, 9 azufre, 10 cinabrio, 11 nieve, 12 pop. IDs de bloque: 101–116, agua 200, portal 201. Entidades: 301 vacío, 302 no-muertos, 303 jugador, 305 sulfur cube.
Se generan con `tools/gen.py` (opciones→settings.glsl, screens, perfiles, lang, wrappers, block/entity.properties, noise.png).


## Extensiones v0.3.1-beta.2
- `lib/pbr.glsl` lee los atlas `normals` y `specular` cuando Iris activa `MC_TEXTURE_FORMAT_LAB_PBR` (LabPBR 1.3). La tangente se reconstruye en fragmentos con derivadas UV/posición, sin depender de atributos no disponibles en todos los loaders.
- El terreno integra normal map XY con Z reconstruido, AO azul, altura alfa como microrelieve derivado, smoothness→roughness, F0/metales, porosidad/SSS y emisión. El programa translúcido usa el mismo decodificador para vidrio/cristal.
- `windTrailMask()` genera cintas claras discretas en el fragment shader de terreno, condicionadas a la clase de follaje y movidas en la dirección del campo `windDir()`. Es un sustituto barato de partículas geométricas independientes.
- El ajuste inicial ahora es DREAMER + LOW: 1024 sombras, 64 bloques, 8 taps bloom, 4 taps AO, reflejos SSR y rayos volumétricos desactivados. El perfil HIGH conserva los parámetros de mayor coste indicados por el usuario.
