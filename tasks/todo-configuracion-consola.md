# Configuración de consola

## Estado de entrega

Las rutas de configuración y sus adaptadores están implementados en la shell.
La disponibilidad de operaciones del sistema depende de los servicios y permisos
de Astra OS. La validación física en RP5 sigue abierta. No publicar como validada
en hardware hasta completar C26 y C27.

| Fase | Tareas | Estado |
| --- | --- | --- |
| 0 | C01–C03 | Inventario, auditoría y referencia en docs. |
| 1 | C04–C06 | Navegación, búsqueda, controles y persistencia integrados. Recorrido automatizado con proveedores simulados. |
| 2 | C07–C10 | Superficies, accesibilidad, OSD de volumen, brillo y perfil, reglas de notificaciones y orden de actividades de la isla. |
| 3 | C11–C14 | Identidad, prueba temporal, remapeo, perfiles personalizados por copia, háptica y atajos. Requiere prueba física de captura y recuperación. |
| 4 | C15–C18 | Modos Niri con reversión, brillo mediante logind, energía, inventario y espacio de rutas ROM, Wi-Fi, Ethernet, VPN y Bluetooth. Escrituras condicionadas al proveedor. |
| 5 | C19–C22 | Audio y MPRIS, bloqueo, cuenta local de solo lectura, formatos de reloj y zona horaria del sistema, versión y diagnóstico. |
| 6 | C23–C25 | Fuentes ROM, sincronización, galería, controles de captura y sesión e integraciones voluntarias. |
| 7 | C26–C28 | Pruebas locales y documentación disponibles. Validación de campo y medidas en RP5 pendientes. |

## Límites de los proveedores

- Los modos de Niri son temporales para la sesión. La prueba se revierte al vencer
  el plazo, cancelar o perder la conexión de la interfaz.
- El brillo requiere una retroiluminación de Linux y una sesión local activa
  autorizada por logind. Pantallas externas sin retroiluminación compatible no
  muestran un ajuste de brillo.
- La política de inactividad de logind se muestra en modo lectura. Cambiarla
  requiere configuración del sistema y un mecanismo autorizado de Astra OS.
- El bloqueo y la autenticación conservan el proveedor del sistema. La cuenta
  actual es informativa. La administración de cuentas requiere un proveedor
  autorizado y pruebas de autenticación.
- El montaje y desmontaje de volúmenes extraíbles usa UDisks y requiere autorización.
  Se protegen los montajes del sistema. No se ofrece apagado del dispositivo físico.
- La zona horaria depende de timedatectl y de la autorización del sistema.
- Los perfiles de mando se copian desde un perfil existente. Dconsole valida
  el perfil al guardarlo. Los cambios temporales del dispositivo usan el
  flujo de remapeo con confirmación.

## Verificación local

- Pruebas Go de inventario, modos y otros servicios.
- Pruebas Node de navegación, reglas de notificaciones y actividades.
- `tests/system_center_smoke.py` recorre las rutas con Dconsole simulado y
  verifica la captura y el remapeo por socket local.
- El paquete de Quickshell del equipo de prueba informa que fue compilado
  contra Qt 6.11.2 y ejecutado con Qt 6.11.3. La prueba local no valida Wayland
  ni sustituye la reconstrucción del paquete si se reproducen fallos.

## Pendiente en RP5

Probar navegación táctil y mando a 720p, dos mandos, desconexión durante una
prueba de remapeo, suspensión y reanudación con bloqueo real, batería baja,
audio al desconectar auriculares, Wi-Fi y Bluetooth, salida externa y
reversión de modo. Medir apertura, memoria y respuesta de listas. Comprobar
recuperación al reiniciar Dconsole y la shell, y registrar resultados.

Consultar [el plan](../docs/plan-configuracion-consola.md) y
[la guía de entrega](../docs/entrega-configuracion-consola.md).
