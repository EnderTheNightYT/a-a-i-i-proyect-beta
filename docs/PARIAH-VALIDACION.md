# P.A.R.I.A.H — alcance y comprobaciones

## Incorporado
- Canje al final del menú: comprobación del código en servidor, sin valor incluido en archivos públicos, mensajes o pruebas.
- Clase oculta antes del desbloqueo, tanto en selección local como en el lobby.
- Secuencia persistente: banca, alimento, bebida, victoria exclusivamente cuerpo a cuerpo y conversación real con el mercader. Las acciones incompatibles reinician el progreso; no hay indicador de avance.
- Pista narrativa en el reverso de una nota existente del tercer piso; no contiene el código de canje.
- Retrato y cuatro poses de manos generados y ajustados usando el arte existente como referencia.
- Daño físico fijo sin críticos, sangrado propio, restricciones de equipamiento, mochila al 60%, botín reducido, experiencia requerida +25%.
- Bonos acotados según la revisión más reciente: Paroxismo +30%, Euforia +20%, combinado +50%.
- Dolor diferido y reflejo con protección de recursión; deuda guardada y cobrada al romper la cadena o terminar el piso.
- Tres ondas independientes con radios 2 / 3,2 / 4,6 y daño base constante; recarga de siete fragmentos mediante el cargador existente.
- Impulso parcial desde 1 s y completo a 2,5 s, con coste de Lumbre, recuperación y colisiones existentes, sin usar la invulnerabilidad del dash estándar.
- Devolución de proyectiles físicos y vulnerabilidad posterior de cabeza basada en la altura del contacto de proyectil.
- Lanzamiento de armas recogidas y barriles con multiplicador exclusivo.
- Hambre/sed reducidas, consumo mejorado, supresión de penalizaciones personales de pactos conservando sus costes.
- Campo visual y profundidad reducidos; apariciones exclusivamente visuales y opción de reducir efectos intensos mediante Cámara estable.
- Heridas separadas en brazos/piernas y persistencia de heridas críticas hasta tratamiento.

## Verificado
- Navegador: código inválido rechazado; canje correcto; clase aparece; partida, movimiento, recursos de manos y reanudación local funcionan.
- Capturas revisadas en PC 1280×800 y Android horizontal 844×390; campo de código dentro de pantalla y arte visible.
- Sin errores de página en el flujo comprobado.
- Pruebas enfocadas conservadas en `src/game/pariah.test.ts`, incluidas secuencia con acciones reales, reglas de combate, límites, deuda y guardado.

## Adaptaciones y límites
- El motor existente resuelve ataques mediante d20 y modificadores derivados de atributos D120; no se reemplazó ni se añadió otro dado.
- Puños/ruinas se representan internamente mediante ranuras existentes para conservar compatibilidad; no se agregaron objetos a las tablas generales.
- El ataque enemigo cuerpo a cuerpo no proporciona un punto anatómico de impacto: no se inventa una lesión de nuca a partir de un crítico o de cualquier daño de espalda. El multiplicador anatómico está verificado para contactos de proyectil y necesita contacto equivalente para golpes enemigos cuerpo a cuerpo.
- Heridas críticas utilizan los registros existentes con duración prolongada y tratamiento. La escala completa de severidad y todos los efectos específicos de cada extremidad no equivalen todavía a un sistema anatómico completo.
- Las manos usan poses generadas y animación de movimiento existente; no hay una animación nueva de cuerpo completo en ocho direcciones.
- Falta validar la clase en el servidor de salas desplegado; cambiar este proyecto no redepliega ese servidor externo.
- No se importaron puntuaciones antiguas: faltan exportaciones de los datos originales.
- APK y ejecutable Windows no existen todavía. Los flujos conservados requieren URL publicada y ejecutores CI Windows/Android; este entorno no tiene credenciales CI ni herramientas nativas para ejecutarlos.
- El canje privado necesita conexión al servidor; no se incluye el secreto en paquetes offline.
- No se ha probado Google nativo, rendimiento real o comportamiento de instalables en dispositivos.

## Información comunitaria
Los rankings, comentarios, wiki y actividad multijugador siguen públicos por decisión expresa. No se cambiaron sus permisos ni se marcaron sus alertas como corregidas.