# Revisión previa al rediseño de Reloj

## Estado actual

| Área | Implementación encontrada | Trabajo propuesto |
| --- | --- | --- |
| Pantalla | `quickshell/Modules/Clock/ClockApp.qml` usa tres pestañas para Hora, Cronómetro y Alarmas. | Componer la vista única del [boceto](referencias/reloj-diseno.png), con la columna de información a la izquierda y alarmas a la derecha. |
| Esfera | `DCommon/Widgets/DAnalogClock.qml` ofrece agujas, segundos opcionales y fondo orgánico. | Evaluar su integración con colores del tema y tamaño proporcional. |
| Servicio | `Services/System/ClockService.qml` conserva cronómetro y alarmas fuera de la vista. | Mantener el servicio como dueño del estado al descargar Reloj. |
| Alarmas | `ClockLogic.js` valida ID, minuto, estado y última fecha. Las alarmas son diarias. | Incorporar edición por ID y días de repetición con lectura compatible de datos antiguos. Conservar la eliminación existente. Probar disparos, duplicados y persistencia. |
| Host | `InternalApps.js` registra Reloj como hosted. `InternalAppHost.qml` pasa el servicio y conecta el cierre. | Conservar el host y la ruta de retorno. Ubicar el título en la cabecera compartida. |
| Entrada | Reloj implementa su propio enrutamiento de pestañas con GamepadFocus. | Adaptar el foco a controles de ambas columnas y al editor. Marcar controles con gamepadFocusable según GamepadFocus.js. Restaurar el control Editar al confirmar o cancelar y desplazarlo al área visible. |

Los bocetos y capturas HTML describen el objetivo visual. La pantalla QML aún conserva su diseño actual. Los días de repetición del prototipo no existen todavía en el servicio real.

## Animación y Frame

### Lo que ya está conectado

- `Common/PanelNavigation.qml` controla el progreso de apertura y cierre. `SessionWindow.qml` aporta duración, curva y movimiento reducido.
- `Modules/InternalAppHost.qml` usa ese progreso para opacidad y escala de la app. Al cambiar de panel se reinicia el progreso. La ruta anterior y su foco se guardan en el navegador.
- `Widgets/FrameSurface.qml` y `Motion/FrameGeometry.js` dibujan el Frame y su contorno. El Frame global permanece en SessionWindow.
- Biblioteca aporta medidas de cabecera y acciones a la geometría del Frame. Esta integración sirve como referencia para una cabecera de VApp.
- `Widgets/MorphFrame.qml` interpola un rectángulo de origen y destino con progreso. Se usa en Notas como superficie transitoria. Reloj todavía no lo usa.

### Conexiones propuestas

1. **Abrir una VApp**. Usar el ciclo del host y el progreso de PanelNavigation. Decidir si la entrada de Reloj requiere un origen geométrico desde su tarjeta. Actualmente el host usa escala y opacidad generales. El morph desde una tarjeta requeriría conectar origen, destino y reversión de forma explícita.
2. **Cabecera conectada al Frame**. Definir un contrato de título y acciones medibles que el host entregue a SessionWindow. La geometría y el material siguen bajo control del Frame. La vista alojada tiene hoy margen superior y título propios, por lo que deben coordinarse ambos para evitar duplicados. Reutilizar la solución de cabecera de Biblioteca donde sea compatible.
3. **Editar una alarma**. Animar la geometría de la tarjeta dentro de la columna derecha. Capturar las posiciones antes del cambio, expandir la seleccionada y desplazar las demás. Al aceptar o cancelar, restaurar distribución y foco. Esta transición local todavía requiere implementación QML.
4. **Acciones del Frame**. Exponer acciones explícitas de cabecera y enrutar cada una por el host. `FrameSurface` dibuja la superficie y no recibe entradas por sí sola. Una acción visible necesita un control accesible y un destino definido. Las preferencias del Frame se editan mediante FrameEditor.
5. **Movimiento reducido**. Usar las preferencias de la shell. Ante cambios rápidos, cancelar o redirigir la transición en curso. Mantener el texto nítido y deshabilitar controles que estén saliendo.

## Secuencia de trabajo

1. Definir la geometría adaptable de la pantalla y el contrato mínimo de cabecera.
2. Añadir edición de alarma y días al servicio, manteniendo compatibles las alarmas diarias guardadas. Probar fechas locales y cambios de día.
3. Construir la vista de dos columnas y el editor expandido. Conectar el progreso de apertura y la animación local con las preferencias de movimiento.
4. Verificar foco A/B, teclado, tacto, lista vacía, límite de alarmas y cambios rápidos. Comprobar tema claro, oscuro y AMOLED, escalas pequeñas y movimiento reducido.
5. Ejecutar las pruebas de tests/clock.test.cjs y tests/quick/tst_clock_service.qml, ampliarlas para los días y la edición, y ejecutar lint QML. Registrar una revisión visual local y las pruebas físicas de mando que queden pendientes.

Esta revisión define el trabajo pendiente. La integración QML requiere implementación y validación propias.
