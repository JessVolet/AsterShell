# Centro del sistema

La selección de funciones de DuxShell y el plan de adaptación están en la [auditoría de configuración](auditoria-configuracion-dux.md).
El plan integral por fases para la consola está en [Configuración de AsterShell como consola](plan-configuracion-consola.md), con su [lista de tareas](../tasks/todo-configuracion-consola.md).

## Objetivo

Dar a cada herramienta esencial una pantalla completa y conservar el centro rápido para acciones frecuentes. La navegación debe funcionar con mando, teclado y puntero. La shell mantiene sus colores Material y su frame compartido.

## Plan de trabajo

1. **Mapa de tareas y navegación.** Agrupar por intención, identificar el estado vacío, errores y acciones disponibles. Definir entrada, confirmación y regreso para cada sección.
2. **Base compartida.** Crear un centro con navegación lateral, foco visible, formularios reutilizables, teclado en pantalla, escala por dispositivo y transiciones coherentes.
3. **Aplicaciones esenciales.** Conectar audio, red, energía y biblioteca con sus servicios. Incorporar la galería de capturas y conservar recientes, notas, overlay y bloqueo como superficies existentes.
4. **Configuración.** Separar preferencias de AsterShell de configuración de Dconsole. Validar cambios, informar errores y mostrar cuándo Dconsole requiere reinicio.
5. **Verificación.** Probar rutas con un backend simulado, ejecutar pruebas de escala y movimiento y revisar dispositivos reales antes de distribuir a consolas.

## Navegación

- **A / Enter** activa el elemento enfocado. En un campo de Dconsole o contraseña Wi-Fi, A abre el teclado en pantalla.
- **B / Esc** vuelve del contenido a la navegación lateral. Desde la navegación lateral cierra el centro. El teclado en pantalla y los diálogos se cierran primero.
- **Cruceta / flechas** mueven el foco. Derecha desde el lateral entra al contenido. Izquierda desde el contenido vuelve al lateral. Los deslizadores permiten ajustar con izquierda y derecha.
- El puntero y el tacto activan controles directamente. Las rutas conservan etiquetas visibles y foco contrastado.
- Desde inicio, Audio, Conexiones, Energía y Ajustes abren sus pantallas. El centro rápido conserva volumen y accesos rápidos.

## Secciones

| Sección | Funciones |
| --- | --- |
| General | Accesos a herramientas y preferencias |
| Apariencia | Tema, paleta, wallpaper y colores del fondo |
| Pantalla | Escala, pantalla completa, movimiento, frame y edición de inicio |
| Controles | Desbloqueo, vista de bloqueo y acceso a ajustes del mando |
| Audio | Volumen, silencio y selección de salida y entrada mediante PipeWire |
| Red | Estado Wi-Fi, búsqueda, activación y conexión mediante NetworkManager |
| Energía | Estado, autonomía y perfiles de energía cuando el sistema los ofrece |
| Biblioteca | Arte global, opciones individuales y fuentes de Dconsole |
| Capturas | Galería, vistas previas, favoritos y captura mediante Dconsole |
| Dconsole | Actividad, tareas, mando, capturas, biblioteca, Discord, multimedia, credenciales y hooks |

Los ajustes de Dconsole se guardan por IPC. Las credenciales se introducen en campos ocultos y se envían a sus acciones de configuración. Los hooks muestran un resumen de solo lectura porque la API de consulta omite los argumentos completos. Las estructuras complejas de biblioteca se editan como JSON validado. Los cambios que requieren reinicio se indican en la respuesta de Dconsole.

Si hay cambios sin guardar al cambiar de sección, el centro permite volver al formulario o descartarlos. La captura directa se desactiva en la sesión aislada de niri para evitar capturar la sesión anfitriona.

## Escala y movimiento

`Viewport.js` calcula una escala inicial a partir de 1280 × 720 y aplica el porcentaje elegido. La escala se limita para conservar al menos 1024 × 600 píxeles lógicos de espacio de diseño. Pantalla muestra el porcentaje efectivo. Qt maneja la densidad física de píxeles y el canvas de biblioteca conserva su resolución HiDPI.

`NavigationMotion.js` deriva las duraciones de la configuración del frame. El centro usa desplazamiento corto y fundido al cambiar de página. Los paneles usan la transición del frame y los diálogos tienen una entrada breve. Movimiento reducido elimina desplazamientos y reduce las duraciones. Las animaciones de widgets y del sistema operativo pueden tener tiempos propios.

## Arquitectura

- `SystemCenter.qml` administra rutas, foco y transiciones.
- `ShellSettings.qml` presenta preferencias locales y emite comandos hacia la shell.
- `DconsoleSettings.qml` consulta y actualiza secciones por IPC.
- `SettingAction.qml`, los controles existentes y `ControllerKeyboard.qml` se reutilizan entre formularios.
- Los adaptadores de servicios mantienen el acceso a PipeWire, UPower y NetworkManager. Dconsole conserva su configuración y sus datos.
- `StateStore.qml` guarda preferencias locales. Las rutas de arte siguen la regla de proporciones de AGENTS.md.

## Referencias

- [Xbox Accessibility Guideline 112](https://learn.microsoft.com/en-us/xbox/accessibility/xbox-accessibility-guidelines/112) para navegación consistente con varias entradas.
- [Xbox Accessibility Guideline 113](https://learn.microsoft.com/en-us/xbox/accessibility/xbox-accessibility-guidelines/113) para foco visible.
- [Material Design 3, diseño de escritorio](https://m3.material.io/foundations/desktop/components) para navegación adaptable.
- [Nielsen Norman Group, Progressive Disclosure](https://www.nngroup.com/articles/progressive-disclosure/) para separar opciones frecuentes y avanzadas.
- [John Ousterhout, A Philosophy of Software Design](https://web.stanford.edu/~ouster/cgi-bin/book.php) para reducir la complejidad mediante interfaces simples.

## Siguientes iteraciones

1. Validar foco, legibilidad, escala y teclado en mando físico y pantallas de distintas resoluciones.
2. Ampliar conexiones empresariales y Bluetooth mediante adaptadores específicos.
3. Mejorar los formularios complejos de ROM y núcleos con editores estructurados.
4. Incorporar pruebas de integración con una instancia real de Dconsole para cada sección y revisión visual de transiciones.
