# Validación v0.3.1-beta.16

- Control estático: 118 archivos, sin errores estáticos.
- Compilación/enlace GLSL con Mesa llvmpipe: 234 combinaciones, 0 fallos.
- Revisión beta.5: 72 opciones; compilacion/enlace en Mesa de **312 combinaciones** (13 programas x 3 dimensiones x configuraciones incl. todo-activado, valores minimos, valores maximos y LabPBR), 0 fallos; 0 errores estaticos.
- Banco sintetico beta.5: confirma contornos negros limpios sin dientes de color, ausencia de luciernagas/polen de dia, destello del bloque emisor y estelas. **El banco no tiene mapa de sombras:** rayos volumetricos, sombras de color, caustica, relieve, grietas y reflejos cuadrados estan **compilados pero NO vistos en pantalla**.
- Supuesto nuevo sin verificar en Iris: el programa `shadow` escribe 2 buffers (`shadowcolor0/1`) para las sombras de color. Si las sombras fallan, desactiva COLORED_SHADOWS.
- beta.6: 77 opciones, 312 combinaciones compiladas en Mesa (0 fallos). Sombras de contacto, sangrado de color, reflejos de materiales y nitidez estan **compilados**; solo el banco sintetico (sin mapa de sombras ni materiales reales) las ha ejercitado parcialmente. No se midieron FPS.
- beta.7: 81 opciones; 312 combinaciones compiladas en Mesa (0 fallos). Aurora nocturna y rayos art deco **vistos** en el banco sintetico. Espuma de orilla, plancton bajo el agua, parpadeo de luz y chispas de nieve estan **compilados pero no vistos** (el banco no tiene agua ni materiales reales). Sin mediciones de FPS.
- beta.8: 89 opciones; 312 combinaciones compiladas en Mesa (0 fallos). **Vistos en el banco sintetico:** nubes volumetricas, suelo mojado reflejando cajas y emisor, anillos de lluvia, aurora, rayos art deco. **Compilados pero no vistos:** rebote de luz de agua/vidrio/metal/minerales, reflejos de metal/hielo/cristal, espejos suaves de piedra/madera, halacion, manchas otoñales, sombras de nubes (el banco no tiene esos materiales ni agua). Sin FPS medidos; las nubes y el rebote suben el coste: en la RX 550 usa LOW (nubes 1, rebote 1).
- beta.9: 90 opciones; 312 combinaciones compiladas (0 fallos). **Visto en el banco sintetico (nivel 3):** una caja de metal que refleja cielo y nubes y un estanque con reflejo y luz danzante. **No visto:** reflejo de entidades y siluetas reales, hielo/vidrio/minerales reales, gotas de lluvia reflectantes. Sin FPS medidos; el nivel 3 usa hasta 32 pasos solo en pixeles reflectantes: en la RX 550 empieza en LOW (nivel 1).
- beta.10: 92 opciones; 312 combinaciones compiladas (0 fallos). **Visto en el banco sintetico:** refraccion cristalina con red de luz arcoiris en un panel de vidrio, iridiscencia en estanque y metal, cielo nocturno mirando al oeste sin costura, atardecer con sol acotado. **No visto:** hielo/vidrio reales, entidades reflejadas, el efecto de autoexposicion en juego. Sin FPS medidos.
- beta.11: 312 combinaciones compiladas (0 fallos). **Visto en el banco sintetico:** atardecer con la luz de sombras forzada a la luna (como hace Iris): un solo sol y un solo destello, centrados. **No visto:** textura de bloques emisores reales (el emisor del banco es un color plano). La causa del "sol clonado" es una hipotesis razonada (cambio de luz de sombras), no reproducida en el juego.
- beta.12: 99 opciones; 312 combinaciones compiladas (0 fallos). **Visto en el banco sintetico:** godrays radiales a traves de nubes y huecos entre cajas, reflejos con extension de borde. **No visto en pantalla:** arcoiris, gotas en la lente, luz en la mano, adaptacion del ojo (compilados), ni godrays a traves de hojas o ventanas reales. Sin FPS medidos.
- beta.13: 102 opciones; 312 combinaciones compiladas (0 fallos). **Visto en el banco sintetico:** silueta suave del jugador reflejada al mirar hacia abajo, estanque que refleja el bloque emisor y las cajas con ondulacion. **No visto:** turbulencia bajo agua real, reflejo en tercera persona, entidades reflejadas. El reflejo del jugador es una silueta analitica (cilindro + esfera), no el modelo real. Sin FPS medidos.
- beta.14: 103 opciones; 312 combinaciones compiladas (0 fallos). **Visto en el banco sintetico:** cuerpo (cabeza, torso, brazos, piernas) reflejado en una pared de metal, con las piernas en posiciones distintas en dos instantes de la zancada. **No visto:** en el juego real (velocidad real, color de mano real). Sin FPS medidos.
- beta.15: 111 opciones; 312 combinaciones compiladas (0 fallos). **Visto en el banco sintetico:** lago al atardecer con un solo sol, cajas reflejadas como espejo y estela de destellos; lago con lluvia. **No visto:** anillos de lluvia nitidos en agua real, ni la causa exacta del "doble sol" en el juego (hipotesis: reflejos del disco y cambio de luz de sombras). Sin FPS medidos.
- beta.16: 312 combinaciones compiladas (0 fallos). **Visto en el banco sintetico:** lago sin ruido de puntos, con pocas chispas suaves. El parpadeo en el juego real no se ha podido observar.
- No equivale a prueba de carga en Minecraft/Iris ni a medición en una GPU AMD real.
- Revisión beta.3: contornos con antialiasing analítico, line-boil predeterminado 0, aberración cromática predeterminada 0; luciérnagas separadas del polen con transición crepúsculo/noche/amanecer.
- Revisión beta.4: núcleo emisivo localizado + rebote de color de ocho muestras; prueba sintética incluye un bloque emisor y siete condiciones de luz/atmósfera.

# Registro de validación (nivel real alcanzado)
| Nivel | Estado |
|---|---|
| A. Código escrito | Sí: viento, trazos, PBR 1.3 opcional y perfiles LOW/HIGH integrados en los programas existentes. |
| B. Revisión/validación estática (`tools/static_check.py`) | Sí: includes, opciones usadas, perfiles↔opciones, idiomas, envoltorios y `smoothstep` con bordes válidos. 0 errores. |
| C. Compilado y enlazado (`tools/glcompile.py`, Mesa llvmpipe, GLSL 4.50 compat) | Sí: 234 combinaciones (13 programas × 3 dimensiones × 6 configuraciones/condiciones, incluida una pasada LabPBR 1.3), 0 fallos. Mesa ≠ driver AMD ≠ parcheo de Iris. |
| D. Cargado en Minecraft + Iris | **NO**. |
| E. Efectos comprobados visualmente en el juego | **NO**. El banco sintético de `tools/render_test.py` genera 7 condiciones de cielo/niebla/contorno/bloom/partículas/grading y un bloque emisor sintético para ejercitar el rebote local; no contiene hojas, mapas PBR, agua ni geometría real de Minecraft. |
| Rendimiento (FPS) | **No medido**. No se inventan cifras. |

## Configuración objetivo
- RX 550 4 GB, Ryzen 3 3200G, RAM 16 GB, 1366×768. Perfil de arranque: **DREAMER + LOW**.
- El conjunto pegado por el usuario coincide con el perfil **HIGH**: AO_SAMPLES=8, BLOOM_TAPS=16, INK_DETAIL=2, SHADOW_FILTER=2, SHAFT_SAMPLES=12, WATER_REFLECTIONS=2, shadowDistance=128 y shadowMapResolution=2048.

## Supuestos/limitaciones sin verificar en juego
- El driver AMD puede comportarse distinto de Mesa y el preprocesador/patcher de Iris puede diferir de la expansión que usa el compilador de pruebas.
- Los nombres de bloques de Sulfur Caves y `BIOME_SULFUR_CAVES` no se han confirmado dentro del juego instalado.
- LabPBR se activa cuando Iris detecta `format=lab-pbr/1.3` en el resource pack. No se prueban automáticamente atlas reales de resource packs; sin mapas, Iris devuelve valores planos y no hay microrelieve real.
- La implementación de LabPBR usa albedo para tintar metales y no contiene una tabla espectral completa de cada metal. No implementa POM, GI ni cáusticas reales.
- Las estelas son un campo de líneas procedurales sobre los fragmentos de follaje, no sprites/partículas 3D independientes.
- SSR refleja sólo lo visible en pantalla; fuera de pantalla recurre al cielo.
- Los rayos solares son screen-space y se filtran por los huecos de profundidad visibles; no simulan transporte volumétrico completo por agua/vidrio.
- OptiFine no está probado; los uniformes y macros de Iris hacen que Iris sea el objetivo primario.
