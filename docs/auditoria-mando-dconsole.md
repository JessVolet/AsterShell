# Mando y Dconsole en AsterShell

## Alcance

Se revisaron los checkouts locales de `dconsole-ui`, `dconsole` y AsterShell.
La interfaz de Dconsole sirve como referencia de interacción. Para capacidades y
mensajes prevalece el código Go del daemon. Esta revisión es estática. No se
cambió la configuración de ningún mando ni se validó hardware físico.

Dconsole nació para gestionar mandos. Su catálogo, capturas, integraciones de
Steam y RetroAchievements, Discord e historial ampliaron su alcance. AsterShell
puede presentar estas funciones en sus propias páginas sin incorporar todo el
panel de Dconsole.

## Qué pertenece al mando

| Función | Evidencia | Presentación propuesta |
| --- | --- | --- |
| Dispositivos y conexión | `status`, `select_device`, alias, ignorar y jugador | Lista de mandos conectados con estado, alias y jugador. Mostrar batería solo si hay telemetría. |
| Prueba en vivo | Eventos `controller.input` de botones y ejes | Diagrama de mando con botones, gatillos y sticks. Mostrar el dispositivo y el estado de captura. |
| Perfiles y asignación | `list_profiles`, `profile.inspect/save/delete`, `set_device_profile`, lectura y escritura de remapeos | Perfil por dispositivo, editor avanzado y restauración. Vista previa temporal con cancelar y guardar. |
| Zonas muertas y ejes | Reglas de ejes con inversión y zona muerta | Mostrar posición y zona muerta en el probador cuando haya datos de ejes disponibles. |
| Atajos | `list_shortcuts`, `set_shortcut`, eventos `controller.shortcut` | Editor de combinaciones con detección de conflictos. Respetar el uso de Guide por el sistema o Steam. |
| Háptica | `rumble` con intensidad fuerte y débil y duración | Prueba breve y ajuste de intensidad. La preferencia de respuesta de la shell es independiente. |
| Reposo y captura | `gamepad.autosleep.*`, `overlay.active`, `release` | Estado de captura y reposo. Exponer ajustes avanzados con explicación y salida segura. |

## Comportamiento y límites

- El daemon gestiona los dispositivos físicos y los perfiles virtuales.
  `overlay.active` solicita captura y cambia el enrutamiento. Al salir se
  reconcilia la captura con los perfiles y otros clientes activos.
- El servidor solo emite ejes cuando la captura del kernel está activa. Los
  botones pueden emitirse sin esa captura. Un probador de ejes debe indicar
  cuándo no dispone de datos y gestionar la captura sin interferir con un juego.
- `preview_device_remap` permite probar cambios y
  `cancel_device_remap` revertirlos. El servidor intenta cancelar la vista
  previa al desconectarse el cliente. Guardar requiere comprobar la respuesta.
- La interfaz de referencia ofrece selección de mando, visualización de ejes,
  prueba de vibración, perfiles y atajos. Sus ajustes generales incluyen
  intervalos de búsqueda, antirrebote de Guide, umbrales de pulsación y liberación
  de gatillos, reposo y valores de vibración. Reservar los parámetros técnicos
  para una sección avanzada.
- El comando configurable de apertura de overlay en la UI de referencia puede
  apuntar a DMS. Para Aster conviene usar su propio mecanismo de apertura y
  evitar ofrecer ejecución arbitraria como ajuste habitual.

## Estado de AsterShell

`GamepadInput.qml` consume botones del daemon y tiene una ruta local de
respaldo. Implementa repetición de cruceta y limpia el estado al desactivarse.
No consume ejes en ese componente ni conserva el identificador del dispositivo
en su estado de botones. Esto importa si hay varios mandos o botones mantenidos
durante una desconexión.

`SessionWindow.qml` solicita `overlay.active` al abrir el overlay de juego.
No asumir que la navegación normal de la shell ya tiene captura para ejes.
`HapticService.qml` utiliza `rumble` con control de frecuencia y maneja
errores y tiempo de espera. `DconsoleSettings.qml` expone ajustes del daemon,
pero todavía conviene una página de mando orientada a tareas.

## Plan recomendado

1. **P0** Mostrar dispositivos, estado de conexión y capacidades. Recuperar
   estado al reconectar. Filtrar navegación por mando seleccionado y limpiar
   botones y repetición al perder conexión o foco.
2. **P0** Crear un probador con botones y estado de captura. Añadir ejes cuando
   exista captura segura. Verificar que cerrar la página o perder el cliente
   libera su solicitud sin interferir con perfiles activos.
3. **P1** Añadir perfiles y remapeo por dispositivo con vista previa, cancelar,
   guardar y restaurar. Validar reglas y no aplicar dos cambios globales al
   seleccionar un perfil por dispositivo.
4. **P1** Añadir prueba háptica y editor de atajos. Mantener acceso a la
   navegación aunque una asignación cambie o el mando se desconecte.
5. **P2** Exponer calibración avanzada y reposo según capacidades. Verificar con
   dos mandos, reconexión, captura fallida, juego activo y reanudación.

La biblioteca, las capturas y las integraciones siguen en sus páginas propias.
Compartir el daemon no obliga a colocarlas en la página de mandos.

## Fuentes locales

- `dconsole-ui/qml/views/GamepadView.qml`
- `dconsole-ui/qml/views/settings/GamepadTab.qml`
- `dconsole-ui/docs/QML_CONTRACT.md`
- `dconsole/internal/ipc/handlers.go`, `server.go` y `server_test.go`
- `dconsole/internal/hardware/gamepad/manager.go`
- `AsterShell/quickshell/Services/Input/GamepadInput.qml` y `HapticService.qml`
- `AsterShell/quickshell/SessionWindow.qml`
- `AsterShell/quickshell/Modules/SystemCenter/DconsoleSettings.qml`
