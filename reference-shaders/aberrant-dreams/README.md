# ABERRANT DREAMS — v0.3.1-beta.4

Shaderpack artístico para **Minecraft Java 26.2 + Iris** (OpenGL, GLSL 330 compatibility). Una pintura oscura que respira:
fantasía medieval gótica/barroca/expresionista, atravesada por Shibuya, Y2K, retro gaming y street art.
Compatibilidad con OptiFine: **secundaria y no probada** (ver Limitaciones).

> **Estado honesto:** el código está escrito, revisado, validado estáticamente y **compilado y enlazado con el compilador GLSL de Mesa
> (234 combinaciones de programas × dimensiones × variantes, 0 fallos)**. **No se ha cargado en Minecraft/Iris ni probado en una GPU real.**
> Es una beta: espera ajustes tras tu primera prueba. Ver `TESTING.md` y `VALIDATION.md`.

## Instalación
1. Instala Iris (con Sodium) para Minecraft 26.2.
2. Copia **`ABERRANT-DREAMS_v0.3.1-beta.4.zip` sin descomprimir** a `.minecraft/shaderpacks/`.
3. En el juego: *Opciones → Video → Shader Packs* y elige ABERRANT DREAMS. El estilo inicial es **DREAMER** y el rendimiento predeterminado es **LOW**, ajustado para la RX 550.

## Perfiles
Artísticos (cambian el estilo): **DREAMER** (predeterminado), **SHIBUYA PUNK**, **GOTHIC NIGHTMARE**, **RETRO ANOMALY**, **PAINTED WORLD**.
Rendimiento (cambian sólo el coste): **POTATO, LOW, MEDIUM, HIGH**. Son aditivos: elige uno artístico y luego uno de rendimiento.
Hardware objetivo: Radeon RX 550 4 GB, Ryzen 3 3200G, 16 GB RAM y 1366×768. Empieza con **DREAMER + LOW**; si va justo, usa **POTATO**. **HIGH** conserva los valores que compartiste (AO 8, bloom 16, tinta 2, filtro de sombras 2, rayos 12, reflejos de agua 2, distancia 128 y mapa 2048).

## Qué implementa
- **Iluminación pictórica:** luz clave sol/luna con sombras dinámicas (PCF rotado, deformadas igual que el viento), ambiente hemisférico tintado por hora y bioma, luz de bloque en bandas, bolsas de luz neón (rosa/cian/verde ácido/violeta) en la oscuridad, luz de contorno por hora y por grupo de entidad, translucidez de hojas a contraluz, especular en bandas para metales/cristales/minerales y rebote local de color desde bloques emisivos. **LabPBR 1.3 opcional** en terreno y superficies translúcidas: normales, AO de material, altura como microrelieve, rugosidad, F0/metales, porosidad, SSS y emisión; nueva difusión de luz coloreada desde emisivos; necesita que el resource pack aporte mapas `_n`/`_s` y declare `format=lab-pbr/1.3`.
- **Cel shading** configurable (2–6 bandas, suavidad) con terminador pintado irregular. Las texturas originales se conservan.
- **Tinta:** contornos por profundidad (laplaciano relativo), normales y clase de material; grosor variable con la distancia, trazo discontinuo (textura de tinta seca), contornos estabilizados con antialiasing, tinta luminosa junto a emisivos, lápiz de detalle, sombreado de **grabado** (rayado/entramado anclado al mundo).
- **Pictórico:** pinceladas ancladas al mundo, papel de lienzo, textura de pinceladas, halftone, grano; el temblor de línea queda desactivado por defecto para evitar dientes y ruido cromático.
- **Mundo vivo:** viento continuo (sin grietas) para hojas, hierba, flores, enredaderas, bambú y nenúfares, con ráfagas, lluvia que lo intensifica y la misma deformación en la sombra. Se añaden **estelas blancas suaves**: trazos procedurales cortos, anclados al mundo y animados hacia `windDir`, visibles sobre fragmentos de follaje; no son entidades de partículas independientes; agua con olas reales en vértices, normales animadas, refracción, reflejos SSR + cielo, brillos y destellos mágicos cian/magenta; niebla en capas con ruido animado y bolsas sobrenaturales; partículas flotantes ancladas al mundo: polen tenue de día y luciérnagas procedurales separadas, que aparecen al atardecer, brillan de noche y se desvanecen al amanecer; brasas del Nether y motas del End.
- **Cielo propio** (sustituye al vanilla): amanecer, mañana, mediodía, atardecer, anochecer y medianoche; sol cuadrado, luna con fases y cráteres, estrellas (algunas "equivocadas" rosa/cian), nebulosa, nubes que toman el color del cielo, rayos de luz baratos, sigilo art déco en el End, humo infernal en el Nether.
- **Biomas** (del bioma donde ESTÁ EL JUGADOR): bosque, bosque oscuro, pantano, desierto/badlands, nieve, llanuras, cerezos y **Sulfur Caves**; más respaldo por temperatura/humedad.
- **Clima:** lluvia fría, charcos que reflejan, tormenta más densa, destellos sincronizados con rayos reales (`lightningBoltPosition`, sólo Iris).
- **Retro (opcionales e independientes):** PS1 (jitter de vértices, dithering, 32 niveles), pixelación, cuantización de color, dithering de Bayer, CRT, VHS, aberración cromática (desactivada por defecto para mantener contornos limpios).
- **Horror suave:** atmósfera oscura (medios tonos más profundos, nunca negro total), distorsión nocturna lenta, niebla sobrenatural, viñeta. Sin jumpscares ni flashes.
- **Dimensiones:** Overworld, Nether (rojos oxidados, brasas) y End (violeta, sigilo, nebulosa) mediante las carpetas `world-1/` y `world1/`.

## Menú (todas las opciones modifican el código)
STYLE · LIGHTING · ATMOSPHERE · RETRO · HORROR, con las opciones pedidas (CEL_SHADING, INK_OUTLINES, IRREGULAR_CONTOURS, PAINTERLY_FILTER, HALFTONE, GRAIN, DITHERING, PIXELATION, BLOOM, AMBIENT_OCCLUSION, SHADOW_QUALITY (`shadowMapResolution`), NEON_INTENSITY, RIM_LIGHTING, COLOR_GRADING, FOG_DENSITY, FOG_ANIMATION, WIND_STRENGTH, WIND_TRAILS, WIND_TRAIL_STRENGTH, WATER_DISTORTION, ATMOSPHERIC_NOISE, WEATHER_EFFECTS, PS1_MODE, VERTEX_JITTER, CRT_EFFECT, VHS_EFFECT, RETRO_COLOR_BANDING, CHROMATIC_ABERRATION, DARK_ATMOSPHERE, NIGHT_DISTORTION, SUPERNATURAL_FOG, VIGNETTE) más `EMISSIVE_BOUNCE` y `EMISSIVE_BOUNCE_STRENGTH`. Idiomas: inglés y español.

## Limitaciones conocidas (honestas)
- **No probado en Minecraft.** Puede haber diferencias de comportamiento entre el compilador de Mesa y el driver AMD, y entre el código y el parcheo de Iris. Si algo falla, usa el modo de depuración de Iris y mándame el log.
- **Bioma por jugador, no por píxel:** niebla, agua y grading cambian con el bioma donde estás (suavizado ~6 s), no píxel a píxel. Lo lejano toma la atmósfera de donde estás.
- **Sulfur Caves:** los nombres de bloques/entidad salen de los anuncios oficiales de Mojang para 26.2; los IDs exactos de registro y la constante `BIOME_SULFUR_CAVES` **no se han podido verificar contra el juego**. Si no coinciden, esos bloques se tratan como bloques normales sin romper nada.
- **Relámpagos:** sólo reaccionan cuando existe un rayo real (`lightningBoltPosition`); no hay destello inventado.
- **Entidades:** sólo estilizado (cel, contorno, rim); no se tocan las animaciones.
- **Graffiti/street art como texturas** requeriría un resource pack; el shader lo evoca con luz, neón, halftone y color, no con imágenes.
- **Agua/reflejos SSR:** sólo reflejan lo visible en pantalla; fuera de pantalla cae al cielo.  El brillo del reflejo de cielo se atenúa según la luz del cielo que recibe el jugador (aproximación: no hay luz de cielo por píxel de agua en esa etapa).
- **LabPBR:** se interpreta el formato 1.3 únicamente cuando Iris define `MC_TEXTURE_FORMAT_LAB_PBR`. Se recomienda `format=lab-pbr/1.3` en el `texture.properties` del resource pack. La altura modifica la normal mediante derivadas; no es Parallax Occlusion Mapping ni desplazamiento real. Los metales predefinidos se aproximan tintando el reflejo con el albedo, no con una tabla espectral completa.
- **Transmisión:** los rayos de luz son una aproximación screen-space basada en huecos de profundidad; no hay refracción volumétrica ni cáusticas físicamente correctas a través de vidrio/agua. La translucidez de hojas se aproxima con backlighting.
- **OptiFine:** el pack usa extensiones de Iris (uniformes de bioma personalizados, `lightningBoltPosition`); la parte restante sigue el formato OptiFine, pero **no está probada**.
- **Rendimiento:** no hay mediciones de FPS. Los perfiles reducen el coste por diseño (sombras, muestras, SSR, AO), pero no se ha medido nada.

## Estructura
`shaders/` raíz con los programas (envoltorios finos) · `shaders/program/` implementación · `shaders/lib/` módulos (`settings`, `common`, `wind`, `atmo`, `sky`, `lighting`, `pbr`) · `shaders/world-1/` Nether · `shaders/world1/` End · `shaders/textures/noise.png` (R valor, G fbm, B pinceladas, A fibras de papel; original, generada proceduralmente) · `shaders/lang/`.

Licencia: código y texturas originales de este proyecto (no se copió código de otros shaderpacks).


### Rebote de luz emisiva (beta.4)

Los bloques clasificados como emisivos aportan una máscara desde el G-buffer. La pasada `composite1` usa esa máscara para reforzar el núcleo visible y estimar luz coloreada sobre superficies cercanas mediante ocho muestras en espacio de pantalla, con halo local ampliado, atenuación por distancia, orientación de superficies y un término de wrap para iluminar suelo, caras laterales y superficies orientadas parcialmente en sentido contrario. Es un efecto aproximado: solo puede afectar superficies visibles en la pantalla y puede perder fuentes fuera de campo u ocultas. No es iluminación global ni rebote físico de múltiples superficies. El filtro de profundidad reduce, pero no elimina por completo, fugas a través de geometría.

En `Opciones de shaders > Iluminación` están `Emissive Light Bounce` y `Emissive Bounce Strength`. `POTATO` lo desactiva; `LOW` lo deja activado.


## Realismo, "RTX" y 8K: que es posible aqui (honesto)
- **Trazado de rayos real y 8K no son posibles** con una RX 550 ni con un shader de Iris/OpenGL (sin nucleos RT, 4 GB de VRAM, pantalla 1366x768).
- Lo que SI hay: perfil **HYPERREAL** (realismo pictorico) + **REALISM** (0-3), sombras de contacto, sangrado de color en pantalla, reflejos de materiales y agua en espacio de pantalla, rayos volumetricos reales con el mapa de sombras, relieve por textura, LabPBR, nitidez y suavizado de bordes. Son aproximaciones, no iluminacion global.
- El **fotorrealismo total** choca con el estilo pictorico; por eso es un control (REALISM) y un perfil, no un reemplazo. Con tu RX 550, usa HYPERREAL con rendimiento LOW/MEDIUM; HIGH/ULTRA pueden ir pesados.
