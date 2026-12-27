# Vista de bloqueo

Abre **Ajustes → Vista de bloqueo**. La vista previa ocupa toda la ventana y permite probar los controles con el ratón o la pantalla táctil. El método se cambia en **Ajustes → Desbloqueo**.

- **Deslizar** usa un gesto hacia arriba sobre el fondo. También puedes arrastrar con el ratón o pulsar el texto de entrada.
- **Botones** conserva la secuencia ← ↑ → ↓. Puedes pulsar los botones visibles o las flechas del teclado.
- El botón A del mando, la tecla A y Enter permiten entrar con una transición de zoom y desvanecimiento. En Linux, la lectura directa del mando requiere permiso de lectura sobre su dispositivo de entrada. Un mando que emita Enter también funciona mediante el teclado.
- **Esc** y el botón × cierran la vista previa en cualquier momento.
- El reproductor aparece debajo de la isla de estado. La isla muestra batería y avisos y se expande al pulsarla. Incluye Wi-Fi, silencio y volumen. El reproductor comienza compacto y se amplía al tocar el título.
- Los controles de Wi-Fi y sonido afectan al sistema cuando sus servicios están disponibles. Wi-Fi requiere `nmcli` y permisos de NetworkManager.
- La portada de MPRIS se usa como fondo desenfocado del reproductor en GPU. La vista de demostración incluye fondos preparados para el renderizador de software.
- Los acentos y superficies siguen la paleta de Matugen.
- El reproductor controla el servicio MPRIS disponible. Sin reproductor activo usa pistas de demostración, sin emitir audio.
- Las notificaciones de demostración se pueden descartar. La lista admite desplazamiento.

El fondo elegido en **Diseño → Elegir fondo** también se usa aquí. Si no hay fondo seleccionado, se muestra el paisaje incluido en `assets/lock-landscape.png`. Su fuente se genera con `assets/make_lock_wallpaper.py`.

## Notificaciones reales

La recepción de notificaciones está desactivada por defecto. Si V-Shell va a ser el servidor de notificaciones de tu sesión, puedes iniciar la shell con

```bash
ASTER_NOTIFICATIONS=1 ./dev/run-shell.sh
```

El servidor usa `org.freedesktop.Notifications`. Comprueba que otro daemon no esté usando ese nombre antes de activarlo. La vista previa muestra entonces los avisos recibidos, sin ejemplos.

## Seguridad

Esta versión es una **vista previa de diseño**. No bloquea la sesión de Wayland ni autentica usuarios. La secuencia y el gesto cierran la vista previa. Para convertirla en un bloqueo real se necesita integrar `WlSessionLock` y verificar autenticación con PAM antes de liberar la sesión, además de probar la recuperación y las pantallas múltiples.
