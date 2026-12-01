# Cómo probar v0.3.1-beta.4
1. Instala el ZIP sin descomprimir en `.minecraft/shaderpacks/` y activa **ABERRANT DREAMS**. Usa Iris para Minecraft 26.2 (la publicación `1.11.0+26.2` es la rama documentada para ese juego).
2. Comprueba primero **DREAMER + LOW** a 1366×768. Si hay margen de GPU, compara MEDIUM. HIGH coincide con los valores de configuración avanzada compartidos, pero es más pesado para RX 550.
3. En un bosque: comprueba el balanceo de hojas/plantas y sus sombras; observa los trazos blancos finos que deben moverse en la misma dirección que el viento. Cambia `WIND_TRAILS` y `WIND_TRAIL_STRENGTH` para comparar.
4. Para validar LabPBR, usa un resource pack con mapas `_n` y `_s` y una declaración `format=lab-pbr/1.3` en su `texture.properties`. Prueba una roca con height/AO, un metal con F0 metálico, madera porosa mojada y hojas con SSS/emisión. Sin mapas LabPBR, el shader conserva el sombreado estilizado de respaldo.
5. Revisa piedra, madera, metal, cristal y grietas: el relieve debe ser sutil, los reflejos controlados y las sombras de contacto visibles sin aplastar detalles.
6. Agua: prueba reflejos y olas desde la orilla y cristal/vidrio con mapas PBR. El SSR no refleja objetos fuera de pantalla.
7. Rayos: mira hacia el sol a través de copas de árboles, huecos y ventanas; son un efecto screen-space, no un sistema volumétrico físicamente correcto.
8. Comprueba entidades, mano, partículas, nubes, lluvia, interfaz, Nether y End.
9. En una zona oscura, coloca antorchas, linternas, glowstone y sea lanterns. Comprueba que cada núcleo sea visible y que su tinte llegue al suelo y a caras cercanas; usa `EMISSIVE_BOUNCE_STRENGTH` para ajustar el alcance. El rebote es screen-space, no GI real.
10. Anota FPS y cualquier log de Iris. No se ha medido FPS en esta entrega; esas mediciones deben hacerse en la RX 550 real.

## Diagnóstico
Si el pack no aparece o hay errores, activa el modo de depuración de Iris y revisa el log y `.minecraft/patched_shaders`. Comparte el primer error GLSL completo para corregirlo.

Banco de pruebas del fuente: `tools/static_check.py`, `tools/glcompile.py` y `tools/render_test.py`. El banco sintético no es una captura de Minecraft.


### Beta.4: prueba sintética de luz emisiva

`tools/render_test.py` incluye ahora un pequeño bloque dorado de prueba. La máscara sintética se escribe en el canal B de `colortex2`, igual que el contrato de emisión de los `gbuffers`, para comprobar que `composite1` genera un núcleo localizado y un halo de difusión cromática. Esta escena es una prueba de la pasada GLSL, no una captura de Minecraft ni una validación de oclusión física real.

## Pruebas especificas de beta.5
1. Contornos: mira siluetas contra el cielo y entidades; deben ser negras y continuas. Si aun ves dientes, sube OUTLINE_WIDTH a 1.5 o confirma que ANTIALIASING esta activo.
2. Luciernagas: ninguna de dia; aparecen una a una al atardecer, maximo de noche, y se apagan antes del amanecer.
3. Antorchas/lamparas/linternas: destello en estrella desde el bloque (LIGHT_FLARES) y luz coloreada alrededor y en caras opuestas visibles.
4. Bajo un arbol con sol: rayos de luz entre las hojas (VOLUMETRIC_LIGHT 1-3). Vidrio de color: el haz sale teñido. Bajo agua poco profunda: caustica en el fondo.
5. Piedra/madera de cerca: relieve en las texturas y brillo calido dentro de grietas; con el sol, un reflejo cuadrado distorsionado en superficies pulidas o mojadas.
6. Si cae el rendimiento en tu RX 550: baja VOLUMETRIC_LIGHT y LIGHT_FLARES, o usa el perfil de rendimiento LOW/POTATO.
