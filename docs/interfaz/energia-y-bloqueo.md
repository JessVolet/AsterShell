# Energía y pantalla de bloqueo

## Responsabilidades

- `SleepLockService` conecta la shell con el ayudante Go por un socket Unix.
- El ayudante observa `PrepareForSleep` de logind. Con «Bloquear al suspender» activo
  solicita un inhibidor de tipo delay, lanza el locker y libera el inhibidor cuando
  Wayland confirma `WlSessionLock.secure`. El límite de espera existente es 4 s.
- El locker usa una conexión independiente y autenticación PAM. La superficie
  permanece opaca durante las animaciones. Solo se libera la sesión después
  de autenticar.
- Al reanudar, el ayudante vuelve a solicitar el inhibidor. Si la política de
  bloqueo está activa y el locker no sigue seguro, intenta abrirlo.

## Presentación

- La entrada al bloqueo y el regreso de suspensión animan reloj y formulario.
  La salida del formulario ocurre después de autenticar. El fondo de seguridad
  permanece cubierto durante toda la transición.
- El Centro de control solicita suspensión, reinicio y apagado a
  `PowerTransition`. La cortina cubre cada salida antes de ejecutar la acción
  confirmada. Al despertar se retira. Ante error o si el sistema permanece
  activo, se retira la cortina y se comunica el error cuando corresponda.
- El inicio de Aster muestra una transición breve. El firmware, el gestor de
  arranque y el arranque de Fedora controlan sus propias pantallas.
- Movimiento reducido elimina la animación espacial y reduce la espera.
  La sesión aislada y el simulador deshabilitan acciones de energía.

## Verificación

`tests/power_transition_smoke.py` usa un ejecutable systemctl simulado.
Las pruebas de logind y del ayudante se ejecutan en Go. La suspensión real,
el desbloqueo PAM y la animación del arranque físico requieren una prueba
controlada en el dispositivo.
