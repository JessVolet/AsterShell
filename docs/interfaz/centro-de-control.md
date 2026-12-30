# Centro de control

El centro se despliega desde la isla de estado superior. Una superficie
continua une la isla al menú, alineado a su borde derecho. La pantalla
anterior permanece visible debajo. El menú usa el color de superficie del
tema y un desenfoque del fondo cuando el renderizador lo permite. Las tarjetas
y los controles conservan sus propios colores de tema.

## Apertura y navegación

- Pulsa el botón de controles de la barra superior o F10. Desde Inicio también
  se puede abrir con Y del mando.
- En pantalla táctil, desliza desde los 28 × 28 píxeles de la esquina
  superior derecha hacia el interior. El contenido sigue el gesto. Al soltar
  después del umbral, o con un movimiento rápido, termina de abrirse con un
  resorte. Un gesto corto vuelve a cerrarse.
- El gesto requiere que el compositor entregue el toque inicial a la ventana
  de AsterShell. La captura táctil continúa dentro de esa ventana aunque el
  dedo salga de la esquina. No registra un gesto global en otras ventanas.
- L1/R1 cambia de pestaña. A activa el control enfocado y X abre sus detalles.
  Cada tarjeta tiene también una zona de detalles a la derecha.
- Y abre la edición. A toma y suelta una tarjeta y la cruceta cambia su posición.
  El orden se guarda en las preferencias. Con tacto se puede arrastrar.
- B vuelve o cierra. La flecha hacia abajo cierra el centro y recupera la
  pantalla anterior. El teclado admite flechas, Enter, X, Y, Q/E y Escape.
- La batería abre Energía. La fila inferior permite activar ventanas de Niri
  y consultar la lista completa de ventanas disponibles.

## Integraciones

`ControlCenterController.qml` adapta los servicios de AsterShell. El volumen y
las salidas usan PipeWire, los perfiles usan PowerProfiles y la batería usa
UPower. Red utiliza NetworkManager y Bluetooth utiliza bluetoothctl.
El brillo requiere brightnessctl y permisos sobre la retroiluminación.
La luz nocturna requiere gammastep y soporte de control de gamma.
El modo avión requiere rfkill y permisos sobre sus dispositivos. Al desactivarlo
se restauran los radios que el panel consiguió bloquear durante esta sesión.

No molestar oculta temporalmente las notificaciones de la bandeja de AsterShell
cuando está activo su servidor de notificaciones. El ventilador y el brillo
automático aparecen como no disponibles hasta contar con un proveedor compatible.
Los perfiles de energía corresponden a PowerProfiles y no establecen vatios TDP.
Las ventanas se consultan con la IPC de Niri. La sesión aislada desactiva esta
consulta y la activación de ventanas del host.

## Verificación

`make quick-test` comprueba navegación, foco, deslizadores, pestañas, edición,
arrastre y el gesto táctil fuera de la esquina. La entrega del toque por el
compositor y el hardware requieren una sesión Wayland compatible.
