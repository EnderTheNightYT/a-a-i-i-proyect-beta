# Ars Anima — implementación y validación

## Entregado en la vista web
- Juego original restaurado sobre TanStack Start, sin reemplazar su simulación ni el motor de Three.js.
- 104 recursos de imagen/audio alojados para este proyecto: se conserva el arte original y se usa la música adjunta.
- Paquete de animación incorporado: ciclo de caminar, carrera alternada, anticipación/estocada/recuperación, retroceso, salto y aterrizaje.
- Cámara por defecto a 7 unidades (antes 5); máximo 12 (antes 9). Cámara estable activada por defecto. Balanceo interno lateral 0,35 px (antes 1,1), vertical 0,2 px (antes 0,7). Sin giro, desenfoque o líneas de velocidad al caminar.
- Controles Android compactos y separados. El joystick recorre 26 px para mantenerse dentro de su base. Pantalla de inicio y menús menos saturados; reanudar sigue visible.
- Maestría por uso opcional por arma: 150 impactos válidos para la primera mejora, 300 para la siguiente; pausa de 0,4 s evita multiplicar experiencia con perdigones simultáneos. Usa las mejoras originales (+8 % multiplicador y +2 crítico por nivel, máximo +5). Fabricación y encantamientos originales conservados.
- Proyectiles enemigos y PvP comprueban el segmento recorrido y el volumen de pie/agachado, en lugar de comprobar solo el punto final.
- Se respeta el límite de FPS al dibujar la escena y se actualizan etiquetas a 10 Hz. No se afirma ninguna mejora de FPS sin medición en hardware real.
- Lovable Cloud: 13 tablas restauradas con permisos y protección del guardado; Google activado; servidor de salas existente conservado. No se han importado usuarios o registros antiguos.

## Shaders: auditoría y adaptación real
El motor tiene tres caminos: raycaster Canvas2D; postprocesado WebGL2/WGSL sobre sus buffers; escena Three.js para cámaras externas. No es un motor WebGPU de Three.js.

Se preservan sombras, iluminación PBR, niebla, reflejos, bloom y gradación originales. Se adaptó la iluminación cel de `lib/lighting.glsl` del paquete ABERRANT DREAMS a GLSL y WGSL mediante un módulo común, con cuatro bandas y mezcla suave de 0,35. También se incorpora a los materiales del escenario Three.js, sin cuantizar los sprites. Se activa/desactiva en Ajustes → ABERRANT · iluminación ilustrada.

Correcciones: las tablas de color de cada región usan su región real; caída de WebGPU a WebGL2 crea un lienzo nuevo; liberación del dispositivo ante error de compilación; resize considera ancho y alto; comprobación de framebuffer; `smoothstep` de destellos con extremos válidos.

Los shaders fuente originales permanecen separados en `reference-shaders/aberrant-dreams`. NO se portó el paquete completo: tinta/engravado/halftone, rebote difuso coloreado, cielo procedural/aurora, caústicas, LabPBR, sombras transparentes coloreadas y vegetación siguen pendientes. WebGPU conserva menos efectos que WebGL2: no hay equivalencia completa de sombras, AO, SSR, volumetría o bloom. No se presenta como integración completa.

## Comprobaciones realizadas
- Vista de inicio en 1280×800 y 844×390: recursos completos, cero errores de página y cero peticiones fallidas.
- Partida real con cuenta temporal: movimiento, creación de guardado privado y recuperación/reanudación. Forja: activar/desactivar maestría. Escritura sobre otro propietario rechazada y consulta de ese propietario vacía.
- Android emulado con identificación Android: 25 botones, ninguno fuera de pantalla ni solapado con otro botón; salto funciona y cero errores de página.
- Dos navegadores contra el servidor existente: crear sala, unir por código, iniciar, movimiento de compañero y reconexión pasan. La prueba fue como invitados: NO prueba vinculación del servidor con las nuevas cuentas Cloud ni los premios.
- 84 pruebas seleccionadas pasaron; última pasada de 72 pruebas de animación, cámara, guardado y multijugador también pasó. 33 pruebas de comodidad y reglas de mundo pasaron al repetir.
- Prueba completa: 523 pasaron, una omitida y tres fallaron. La prueba de balanceo se actualizó a los nuevos límites y pasó. La prueba de oleadas pasó al repetir (dependencia aleatoria). El bot antiguo de completar piso 1 no completó su recorrido; se mantiene sin ocultar el fallo.
- WebGL2 de Three.js se dibujó sin errores. Seleccionar WebGPU sin adaptador muestra fallback WebGL2. No se puede compilar/validar WGSL en GPU real en este entorno.

## Instaladores y pendientes concretos
No hay .exe o APK generados. Se prepararon flujos de GitHub Actions independientes para Windows/Tauri y Android/Capacitor, con URL publicada como entrada y descarga de TODOS los recursos. Todavía no se ejecutaron; su resultado no está verificado. Este entorno no tiene SDK Android/Java ni un host Windows. La publicación y la ejecución de Actions deben preceder a cualquier descarga de instaladores.

1. Publica el juego. En GitHub → Actions → Compilar ejecutable de Windows / Compilar APK Android → Run workflow, introduce la URL HTTPS publicada. Descarga los artefactos cuando terminen. Los flujos siguen pendientes de ejecución.
2. El juego local nativo está preparado, pero Google y las funciones online desde el ejecutable/APK aún necesitan retorno de autenticación y comprobación en dispositivo; no se anuncian como funcionales.
3. Para cuentas y premios online, configura el servidor de salas conservado con el nuevo proyecto Cloud, la URL publicada y el secreto compartido. No se cambió el servidor en producción. Las nuevas colisiones/maestría de servidor requieren desplegar ese código, no solo publicar la web.
4. Discord no es proveedor de inicio de sesión admitido por Lovable Cloud; solo se conserva el nombre de Discord del perfil.
5. Adjunta exportaciones CSV/JSON de tablas del juego y usuarios (correo e ID original). No adjuntes contraseñas ni claves. No hay datos antiguos en esta vista. La asociación segura por correo verificado y el primer acceso con contraseña nueva siguen pendientes hasta recibir las exportaciones.
6. FPS, latencia efectiva, sonido y comodidad no se pueden validar aquí: el navegador usa renderizado por CPU. En tu PC/Android abre Ajustes → Mostrar rendimiento, juega y compara FPS/tiempos; prueba Cámara estable y el control Lejanía. Para WebGPU utiliza un navegador con adaptador compatible y compara con WebGL2.

## Referencias técnicas
- WebGL2/Khronos: https://registry.khronos.org/webgl/specs/2.0/
- WGSL/W3C: https://www.w3.org/TR/WGSL/
- Three.js WebGPU: https://threejs.org/manual/en/webgpurenderer.html
- Google button branding: https://developers.google.com/identity/branding-guidelines

**Listo:** juego web, recursos, comodidad, controles, animación, maestría y guardado comprobado con cuenta temporal.
**Falta:** datos/usuarios antiguos; validación Google real; vinculación y despliegue servidor; integración completa de efectos; ejecutables y pruebas de GPU/dispositivo.
