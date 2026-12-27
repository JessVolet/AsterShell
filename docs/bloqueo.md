# Bloqueo y vista previa

## Bloqueo de sesión

En **Ajustes → Controles**, pulsa **Bloquear sesión** para iniciar el bloqueo real. Activa **Bloquear al suspender** para solicitarlo automáticamente al suspender o hibernar. La opción está desactivada inicialmente.

V-Shell utiliza `WlSessionLock` en un proceso independiente. El desbloqueo requiere autenticación mediante PAM con el servicio `login`. El gesto de la vista previa no desbloquea una sesión real. El teclado en pantalla admite tacto y navegación con cruceta y A. B cancela la edición del teclado o borra el campo de contraseña.

Al iniciar desde el supervisor, el proceso de bloqueo utiliza el mismo runtime Dux que la shell. El lanzamiento directo de Quickshell queda disponible para desarrollo de QML.

Para la suspensión se requiere systemd-logind y `python-dbus-next` para el Python que ejecuta la shell. Quickshell debe incluir los módulos Wayland y PAM y el compositor debe implementar `ext-session-lock-v1`. En **Controles** aparece «Protección de suspensión activa» cuando logind ha concedido el inhibidor. Si falta alguno de estos servicios, el bloqueo automático puede no funcionar.

El servicio solicita un inhibidor de tipo `delay` y lo libera al recibir la confirmación de bloqueo de Wayland o al agotarse el plazo de espera. Logind también limita ese plazo. Un fallo de inicio o un compositor incompatible puede impedir que la sesión quede bloqueada antes de suspender. Comprueba el funcionamiento en una sesión aislada antes de depender de esta protección. Evita activar simultáneamente otros bloqueadores automáticos.

Si el proceso de bloqueo falla después de que Wayland haya bloqueado la sesión, el compositor puede mantenerla bloqueada. Usa el mecanismo de recuperación de tu compositor desde otra consola de confianza. No se fuerza un desbloqueo sin PAM.

## Vista previa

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

La recepción de notificaciones está desactivada por defecto. En **Sistema → General → Servidor de notificaciones** puedes habilitarla y reiniciar V-Shell. Desactiva primero cualquier otro servidor de avisos en tu sesión. También puedes iniciarla con

```bash
ASTER_NOTIFICATIONS=1 ./dev/run-shell.sh
```

El servidor usa `org.freedesktop.Notifications`. Comprueba que otro daemon no esté usando ese nombre antes de activarlo. La vista previa muestra entonces los avisos recibidos, sin ejemplos.

La vista previa es una demostración visual. No bloquea Wayland ni autentica usuarios.
