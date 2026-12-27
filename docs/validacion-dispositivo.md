# Validación en Retroid Pocket 5

Estas pruebas requieren Astra OS y la interacción del propietario. Las pruebas
virtuales de Qt y PAM no sustituyen la comprobación del dispositivo.

## Entrada y navegación

1. Abre Inicio y navega por las páginas con la cruceta. Comprueba que A abre
   el elemento enfocado y B vuelve a la pantalla anterior.
2. En Biblioteca cambia de plataforma, abre una ficha y vuelve a la lista.
   Repite con teclado, tacto y ratón cuando estén disponibles.
3. Edita un widget, cambia su tamaño, muévelo y abre sus ajustes. Reinicia
   la shell y comprueba que conserva la disposición.
4. Abre y cierra el centro rápido y el reproductor. Comprueba el foco y
   que cada acción abre su propia pantalla.

## Bloqueo y suspensión

Lee primero [bloqueo](bloqueo.md). Ten disponible el mecanismo de recuperación
del compositor desde otra consola de confianza. Haz estas pruebas en una sesión
de prueba autorizada y guarda antes el trabajo abierto.

1. Comprueba que la vista previa responde al tacto y al mando.
2. En la sesión de prueba, inicia el bloqueo real desde Controles. Introduce
   personalmente la contraseña y verifica que la sesión se desbloquea.
   No incluyas contraseñas en registros o capturas.
3. Comprueba la disponibilidad del inhibidor en Controles. Si está activo,
   habilita el bloqueo al suspender y suspende desde el menú del dispositivo.
4. Al reanudar, comprueba que se solicita autenticación y que la entrada
   vuelve a funcionar después de desbloquear. Desactiva la opción si la prueba falla.

Registra la versión de Astra OS, compositor, resolución, escala y resultado de
cada paso. Anota cualquier fallo y el paso que lo reproduce.
