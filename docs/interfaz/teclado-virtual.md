# Teclado virtual

## Uso

Los formularios de Aster abren el editor de texto compartido desde sus acciones
de escritura. En Configuración, el icono de teclado junto a Buscar sección
también lo abre con un toque. El editor conserva el texto hasta Aceptar y permite
cancelar sin modificar el campo. Los campos secretos muestran puntos.

Para una aplicación externa, abrir **Acciones de ventana → Teclado virtual**.
También está disponible mediante `quickshell ipc … call virtualKeyboard toggle`
y el gesto de tres dedos cuando el servicio de gestos está habilitado.
El teclado flotante conserva el foco de la aplicación de destino. Requiere
`wtype` y que el compositor permita el protocolo de teclado virtual.

## Mando y tacto

| Acción | Mando |
| --- | --- |
| Mover el foco | Cruceta o palanca izquierda |
| Escribir | A |
| Borrar | X |
| Mayúsculas | Y |
| Cambiar entre letras, símbolos y acentos | LB / RB |
| Mover el teclado | Select, cruceta y A para confirmar |
| Cancelar movimiento o cerrar | B |
| Aceptar formulario | Start |

Las letras y los botones se pueden tocar directamente. Arrastrar la cabecera
mueve el teclado. El teclado flotante guarda su posición en preferencias.
El editor de formularios incluye controles táctiles para mover el cursor,
aceptar y cancelar. La posición del editor se conserva mientras vive la vista.
El teclado flotante envía Intro a la aplicación activa.

## Implementación y verificación

La distribución y navegación por centros de tecla viven en
`Services/Input/KeyboardLayout.js`. El editor de formularios usa
`Modules/SystemCenter/ControllerKeyboard.qml`, también en la pantalla de bloqueo.
La capa Wayland está en `Modules/Island/VirtualKeyboardWindow.qml`.
El envío externo se encola para mantener el orden de las teclas.

Las pruebas de distribución y del editor se encuentran en
`tests/keyboard-layout.test.cjs` y `tests/quick/tst_controller_keyboard.qml`.
Queda pendiente verificar físicamente el tacto, el mando y la inyección Wayland
en cada compositor de destino.

Referencias de diseño

- [Dux virtualkeyboard](https://github.com/sitolam/dux-plugins/tree/main/plugins/virtualkeyboard)
- [Kimboard](https://github.com/LilFishyChan/dms-inline-keyboard)

Kimboard se distribuye bajo GPL-3.0. La implementación de Aster utiliza sus
propios componentes y el backend existente de `wtype`.
