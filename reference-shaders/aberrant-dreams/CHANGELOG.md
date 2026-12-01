## v0.3.1-beta.16 (agua sin ruido de puntos)
- **Puntos aleatorios parpadeando en el agua corregidos:** la estela de destellos del sol se volvia a sortear 5 veces por segundo (miles de puntos); ahora hay pocas chispas, suaves y en sitios fijos que titilan despacio. Se eliminaron ademas dos fuentes de ruido por pixel: el desplazamiento aleatorio de la turbulencia bajo el agua (ahora suave y determinista) y el jitter aleatorio de direccion y de inicio en los reflejos (el difuminado lo dan las muestras del impacto). Estable al mover la camara.
- 111 opciones; 312 combinaciones compiladas en Mesa, 0 fallos.

## v0.3.1-beta.15 (SSR configurable, un solo sol, ondas de lluvia, filtro gris)
- **SSR configurable** (referencias: espejos nitidos de agua, metal, vidrio y bloques): `SSR_ENABLED`, `SSR_STRENGTH`, `SSR_MAX_DISTANCE`, `SSR_STEPS`, `FRESNEL_STRENGTH`, `REFLECTION_FADE`, ademas de `MIRROR_REFLECTIONS` (calidad 0-3) y `REFLECTION_BLUR` (rugosidad/difuminado). Por defecto los reflejos son mas nitidos y fuertes (MIRROR 2, blur 0.5, 16 pasos en LOW).
- **Un solo sol:** los reflejos ya no repiten el disco del sol ni de la luna (era el "segundo sol" en agua y metal); el brillo del astro en el agua es ahora una **estela de destellos** (`SUN_GLITTER`) bajo el sol/luna, como en las referencias. La luna desaparece de dia. Destello y godrays centrados en el astro visible.
- **Gotas de lluvia en el agua, no solo en el suelo:** pequenas ondas suaves que nacen y se expanden en el agua (deforman el reflejo y dejan anillos de brillo) y en los charcos del suelo mojado (deforman el reflejo).
- **Filtro gris suave** (`GRAY_FILTER`, 0-3): velo gris neutro muy ligero, sin tinte anaranjado.
- 111 opciones; 312 combinaciones compiladas en Mesa, 0 fallos.

## v0.3.1-beta.14 (cuerpo reflejado en movimiento)
- **Reflejo del cuerpo animado** (`PLAYER_BODY_ANIM`): al acercarte a agua, metal, hielo, vidrio, minerales o suelo mojado se ve un cuerpo completo (cabeza, torso, brazos, piernas, zapatos) que **gira con tu camara** y **camina cuando te mueves** (zancada con piernas y brazos en contrafase; la velocidad sale de `cameraPosition - previousCameraPosition`; quieto = postura estatica). El color de piel se toma de los pixeles reales de tu mano en pantalla.
- **Limite honesto:** el juego no dibuja tu cuerpo en primera persona, asi que este cuerpo se reconstruye con capsulas (aspecto tipo Steve), no es tu skin real ni tus animaciones reales (no copia agacharse, saltar ni objetos que llevas). En tercera persona (F5) se refleja tu modelo real por pantalla y este cuerpo se apaga solo.
- 103 opciones; 312 combinaciones compiladas en Mesa, 0 fallos.

## v0.3.1-beta.13 (espejos con tu silueta, estelas verticales y agua turbulenta)
- **Reflejo del jugador** (`PLAYER_REFLECTION`): el agua, el metal, el hielo, el vidrio, los minerales y el suelo mojado muestran una silueta suave y difuminada de ti (cuerpo + cabeza, analitica) cuando los miras desde arriba. Solo primera persona: en tercera persona se refleja el modelo real por pantalla. Usa `eyePosition` de Iris; en OptiFine se desactiva sola.
- **Reflejos de entidades, estructuras y bloques** con difuminacion (ya por pantalla): se mantienen y la lluvia (ya dibujada) tambien se refleja en charcos y suelo mojado.
- **Reflejos verticales de luz en el agua** (`WATER_LIGHT_PILLARS`): la luz de arriba deja una estela debajo de ella y la luz bajo el agua sube hacia la superficie; ondulan con las olas.
- **Turbulencia bajo el agua** (`WATER_TURBULENCE`, 0-3): lo sumergido visto desde arriba se ondula y se difumina mas cuanto mas profundo.
- 102 opciones; 312 combinaciones compiladas en Mesa, 0 fallos.

## v0.3.1-beta.12 (godrays visibles y mas detalles)
- **Godrays reescritos (postproceso en pantalla):** se calcula la posicion del sol/luna en espacio de pantalla y se marcha radialmente hacia ella; cada paso comprueba el **depth buffer** (bloques y hojas bloquean) y el **brillo del cielo** (las nubes translucidas atenuan), el vidrio deja pasar la luz teñida. Atenuacion por angulo y por distancia, jitter por pixel y modulacion de niebla/ruido para evitar bordes duros, mezcla semitransparente en `composite`. Parametros: `LIGHT_SHAFTS` (on/off), `GODRAY_INTENSITY`, `GODRAY_REACH` (alcance), `GODRAY_DECAY` (caida) y `SHAFT_SAMPLES` (6-24). Ya estan activos por defecto (antes venian apagados en el perfil inicial). Se suman a los rayos volumetricos reales con el mapa de sombras (`VOLUMETRIC_LIGHT`).
- **Reflejos mas "camara":** cuando el rayo sale de pantalla se extiende el contenido visible del borde (difuminado) y lo que no se ve (detras de la camara) se aproxima con el color medio de la escena. Sigue siendo espacio de pantalla: un espejo real de 360 grados no es posible con shaders de Iris.
- **Luz en la mano** (`HELD_LIGHT`), **adaptacion del ojo** (`EYE_ADAPTATION`), **gotas de lluvia en la lente** (`LENS_RAIN`) y **arcoiris tras la lluvia** (`RAINBOW`).
- 99 opciones; 312 combinaciones compiladas en Mesa, 0 fallos.

## v0.3.1-beta.11 (sol unico y centrado, fuentes de luz legibles)
- **Sol "clonado" corregido:** los rayos de pantalla, el destello y la autoexposicion seguian a la luz de sombras de Iris, que al atardecer cambia a la luna mientras el sol aun se ve, y dibujaban un segundo brillo en el lado contrario. Ahora usan el astro que se VE (sol si esta sobre el horizonte, luna si no) y quedan **centrados en el disco**. La luz clave de los bloques usa el color de la luz real de sombras. La luna casi no se ve mientras hay sol.
- **Fuentes de luz legibles de lejos:** los bloques emisores conservan su textura, silueta y forma: los texeles mas claros emiten mas (se ve de que parte del bloque sale la luz) sin quemarse; el bloom, la halacion y el destello ya no se suman encima del propio bloque, solo a su alrededor. El brillo y el rebote lejanos se mantienen.
- 92 opciones; 312 combinaciones compiladas en Mesa, 0 fallos.

## v0.3.1-beta.10 (cristalino, arcoiris y correcciones)
- **Cristalino / arcoiris:** `REFRACTION` (0-3): vidrio, hielo y agua doblan lo que hay detras con facetas de cristal; desde el nivel 2 separan los colores (dispersion). `IRIDESCENCE` (0-3): brillo arcoiris de pelicula fina en agua, charcos de lluvia (pelicula tipo aceite), hielo, vidrio, cristales y reflejos de metal. Destellos cristalinos con tono arcoiris dentro del vidrio.
- **Correccion de iluminacion exagerada / sol que cegaba:** disco solar menos brillante, bloom con tope y muestras limitadas, godrays y rayos volumetricos con tope, destellos de emisores con tope, compresion de brillos extremos y **autoexposicion**: al mirar hacia el sol/luna la imagen se oscurece suavemente para poder ver hacia delante.
- **Aurora y cielo nocturno sin cortes:** habia una costura en el acimut (oeste) por frecuencias no enteras en la aurora y la nebulosa; ahora casan exactamente. Las estelas de viento se cortaban en los bordes de sus celdas (se veian como lineas entrecortadas sobre la aurora): ahora son mas cortas, caben en su celda y se desvanecen en el borde, y de noche son mucho mas tenues.
- 92 opciones; 312 combinaciones compiladas en Mesa, 0 fallos.

## v0.3.1-beta.9 (espejos literales y gotas reflectantes)
- **`MIRROR_REFLECTIONS` (0-3):** agua, metal/hierro, minerales, hielo, vidrio y suelo mojado reflejan formas, siluetas y entidades como espejos. El nivel 3 es el mas literal: reflectancia base mas alta, mucho menos desenfoque, hasta 32 pasos y refinamiento binario del impacto (sin escalones). `REFLECTION_BLUR` admite ahora 0.
- **Gotas de lluvia** que captan el color del cielo, la luz de bloque cercana (tono calido) y el brillo del sol/luna (aproximacion, no reflejo real por gota).
- **Limite honesto:** los espejos son en espacio de pantalla: solo reflejan lo que se ve en pantalla; lo que esta detras de la camara (y tu propio cuerpo en primera persona) cae al cielo/niebla.
- 90 opciones; 312 combinaciones compiladas en Mesa, 0 fallos.

## v0.3.1-beta.8 (espejos, rebotes, nubes, godrays)
- **Espejos borrosos:** reflejos difusos para agua, vidrio, hielo, metal/hierro y minerales (`REFLECTION_BLUR`); `SOFT_MIRRORS`: piedra, madera, nieve y suelos reflejan el escenario muy difuminado en angulos rasantes.
- **Rebote de luz** de agua, vidrio, hielo, metal y minerales sobre lo cercano (`SURFACE_BOUNCE`): el agua lanza luz danzante (caustica animada), el vidrio su tinte, el metal su brillo. Hielo compacto y azul se tratan como cristal.
- **Suelo mojado por lluvia** casi como espejo: se oscurece, brilla y refleja el escenario (usa reflejos en pantalla incluso en LOW, solo mientras esta mojado), con anillos de gotas en los charcos.
- **Nubes volumetricas translucidas con forma** (`VOLUMETRIC_CLOUDS` 1-3): autosombra hacia el sol, borde plateado, color de atardecer/noche/tormenta; sustituyen a las nubes vanilla (0 = vanilla).
- **Godrays** mas visibles (el perfil LOW ya los activa) ademas de los rayos volumetricos reales.
- **Detalles de estilo:** cielo pictorico arremolinado, sombras de nubes a la deriva (`CLOUD_SHADOWS`), manchas de hojas otoñales (`LEAF_VARIATION`), bruma en capas (`LAYERED_HAZE`), halacion de pelicula (`HALATION`).
- Incluye todo lo de beta.7 (aurora, art deco, espuma, plancton, parpadeo, chispas de nieve). 89 opciones; 312 combinaciones compiladas en Mesa, 0 fallos.

## v0.3.1-beta.7 (detalles de estilo y recortes de coste)
- **Aurora nocturna** (`NIGHT_AURORA`): cortinas suaves verde azulado/magenta en cielos despejados de noche.
- **Cielo art deco** (`ART_DECO_SKY`): abanico geometrico de rayos al atardecer y anillo fino de halo alrededor de la luna.
- **Espuma de orilla** (`WATER_FOAM`) donde el agua toca el suelo; **plancton luminoso** bajo el agua (usa AMBIENT_MOTES).
- **Parpadeo de luz viva** (`LIGHT_FLICKER`) en la luz de bloque; **chispas de nieve** que titilan suavemente (LIGHT_GLINTS).
- Recortes de coste: AO solo a menos de 80 bloques, sombras de contacto a menos de 40, grabado/pinceladas solo cerca, 2 capas de estelas de viento en el nivel suave. No se midieron FPS: son reducciones de trabajo, no mediciones.
- Perfiles: GOTHIC_NIGHTMARE sin aurora; HYPERREAL sin sol art deco. 81 opciones, 312 combinaciones compiladas en Mesa, 0 fallos.

## v0.3.1-beta.6 (realismo)
- **REALISM (0-3)** y perfil artistico **HYPERREAL**: mezcla la estilizacion (tinta, bandas, grabado, pintura, saturacion, vineta, grano) hacia un aspecto natural conservando paleta, cielo, niebla y atmosfera. 0 = estilo artistico completo (por defecto).
- **Aproximaciones en espacio de pantalla** (no es trazado de rayos real): sombras de contacto (`CONTACT_SHADOWS`), sangrado de color tipo GI ligero (`SCREEN_GI`), reflejos de metal/cristal/minerales (`REFLECTIVE_MATERIALS`, 1 cielo / 2 pantalla), nitidez de detalle (`IMAGE_SHARPEN`).
- Perfil de rendimiento **ULTRA** (no pensado para GPUs debiles). POTATO/LOW/MEDIUM/HIGH incluyen los nuevos costes.
- Validacion: 312 combinaciones compiladas en Mesa, 0 fallos; banco sintetico del perfil HYPERREAL revisado (contornos casi ausentes, cielo conservado).

## v0.3.1-beta.5
Basada en tu beta.4 (se conservan LabPBR, rebote emisivo, estelas sobre follaje y tu configuracion HIGH).
- **Contornos limpios:** el color de fondo ya no se lee con desplazamiento por ruido (era lo que partia las siluetas en dientes blancos/de colores); tinta siempre oscura (sin lineas de color junto a emisivos); taps diagonales que cierran los escalones oblicuos; **suavizado de bordes** `ANTIALIASING` (tipo FXAA, solo donde hay contraste fuerte).
- **Luciernagas:** ventana basada en la altura real del sol: aparecen una a una (proceduralmente) del atardecer a la noche y se apagan gradualmente al amanecer; **cero de dia**. Se elimino el polen blanco diurno.
- **Fuentes de luz mas obvias:** nucleo emisivo mas intenso, **destello en estrella** (`LIGHT_FLARES`) que nace exactamente en el bloque emisor, halo pegado a la fuente en las superficies cercanas y rebote de color de 12 muestras con mas alcance y relleno en caras opuestas (sigue siendo solo geometria visible en pantalla).
- **Relieve y grietas** (`SURFACE_RELIEF`): el contraste de la textura se vuelve altura (pixel-art en relieve) y las marcas oscuras reciben la luz del sol / de la fuente.
- **Reflejos de luz** (`LIGHT_GLINTS`): silueta cuadrada del sol/luna, rota y distorsionada, sobre texturas iluminadas; brillo de luces cercanas.
- **Luz a traves de hojas, vidrio y agua:** rayos volumetricos reales con el mapa de sombras (`VOLUMETRIC_LIGHT`), sombras de color por vidrio teñido y agua (`COLORED_SHADOWS`) y caustica animada (`WATER_CAUSTICS`).
- **Estelas de viento ancladas al mundo** (`WIND_STREAKS`) con **hojas que giran** arrastradas (`WIND_LEAVES`; petalos en cerezos).
- Perfiles POTATO/LOW/MEDIUM/HIGH actualizados con los nuevos costes. Validacion: 312 combinaciones compiladas en Mesa, 0 fallos.

## v0.3.1-beta.4
- Realce localizado de los bloques emisivos a partir de la máscara de emisión del G-buffer, con núcleo más definido.
- Nuevo rebote difuso de color en espacio de pantalla: ocho muestras de bajo coste, halo más amplio, atenuación por distancia y difusión con wrap para alcanzar suelo, caras laterales y superficies parcialmente orientadas en sentido contrario.
- Filtro por profundidad para reducir fugas a través de paredes; efecto aproximado, limitado a geometría visible en pantalla (no es GI ni ray tracing).
- Opción `EMISSIVE_BOUNCE` y control `EMISSIVE_BOUNCE_STRENGTH`; el perfil POTATO puede desactivarlo y LOW lo conserva activado.
- Pendiente validar visualmente dentro de Minecraft/Iris en GPU AMD real.

## v0.3.1-beta.3
- Contornos de tinta estabilizados: se desactiva el line-boil en el perfil predeterminado y la aberracion cromatica queda apagada para evitar halos RGB en diagonales.
- Antialiasing analitico en bordes de profundidad y normales; menor ruptura de tinta por ruido para conservar siluetas negras limpias.
- Luciernagas separadas del polen: aparicion procedural progresiva al atardecer, maximo nocturno y desaparicion gradual al amanecer; sin luciernagas durante el dia pleno.
- Polen diurno mantenido como particula tenue e independiente de las luciernagas.
- Pendiente validar visualmente dentro de Minecraft/Iris en GPU AMD real.

# Changelog
## v0.3.1-beta.2
- Estelas de viento blanco frío, cortas y suaves, animadas en la dirección del viento y ligadas a los fragmentos de follaje.
- Soporte opcional LabPBR 1.3 en terreno y superficies translúcidas: normal maps, AO de material, altura como relieve sutil, roughness, F0/metales, porosidad, SSS y emisión.
- Reflejos de entorno y especularidad modulados por roughness/Fresnel para materiales con mapas PBR; vidrio conserva el tratamiento de reflexión screen-space.
- Perfil inicial reducido a DREAMER + LOW para RX 550 4 GB / 1366×768. HIGH mantiene los valores de configuración avanzados aportados (2048/128/8/16/2/12/2).
- Validación GLSL ampliada: 234 combinaciones enlazadas en Mesa, incluyendo ruta LabPBR 1.3.
- Sigue pendiente la prueba de carga/imagen en Minecraft con Iris y GPU AMD reales.

## v0.3.0-beta.1
Reescritura completa respecto a v0.2.0-alpha-1.
- Arquitectura modular (`program/` + `lib/`) con envoltorios por dimensión (Overworld, Nether, End).
- Sombras dinámicas realmente aplicadas (en v0.2 el mapa se renderizaba y no se leía), con viento coherente en la sombra.
- Perfiles artísticos y de rendimiento que cambian opciones reales (en v0.2 apuntaban a opciones inexistentes).
- Cielo propio, sol/luna/estrellas, atardeceres y noches con paleta propia; niebla en capas; clima y charcos; partículas ancladas al mundo.
- Contornos por profundidad+normales+material (antes sólo profundidad), grabado, pinceladas, halftone.
- Agua con olas, refracción y reflejos SSR; vegetación con viento continuo.
- Biomas (jugador), Sulfur Caves, grupos de entidades, Nether y End.
- Eliminadas texturas y documentación duplicada de v0.2.
