# Biblioteca XMB

La biblioteca se dibuja en un único `Canvas` de Qt Quick. El lienzo se integra en el frame de V-Shell con un carrusel horizontal de plataformas, una lista vertical de juegos y una vista previa lateral. El lienzo usa la densidad de pantalla y no crea barras de desplazamiento externas.

## Navegación

- Izquierda y derecha cambian de plataforma o de pestaña en la ficha.
- Arriba y abajo recorren los juegos o desplazan los logros.
- Enter o espacio abre la ficha del juego enfocado. En la ficha solicita jugar.
- Escape y Backspace regresan. F alterna favorito y P solicita jugar.
- En el mando, la cruceta navega, A confirma, B vuelve y X alterna favorito en la ficha.
- El puntero enfoca con un clic y abre la ficha al pulsar el juego enfocado. La rueda desplaza la lista y los gestos deslizados navegan por los ejes.

## Datos

`DconsoleClient.refreshCatalog()` obtiene todas las páginas de `library.list`. Las carpetas se construyen con los datos recibidos. Recientes usa las últimas sesiones, con un máximo de cinco. Favoritos usa `is_favorite` y cada plataforma recibe su carpeta.

Las imágenes admiten `iconUrl`, `bannerUrl`, `bgUrl` y `themeColor`, además de `cover_path` y `hero_path` de Dconsole. La sinopsis admite `summary`, `synopsis` o `description`. Si falta arte se dibuja una ilustración procedural con la paleta activa. Dconsole actualmente no devuelve sinopsis ni versión en su registro básico, por lo que esos campos muestran un estado vacío hasta que el proveedor los suministre.

La ficha consulta `library.detail` y usa los logros en caché cuando están disponibles. Para juegos asociados a RetroAchievements solicita el progreso mediante `ra.game_achievements`. Favoritos y lanzamiento utilizan los comandos de Dconsole. Las restricciones de lanzamiento de la sesión niri aislada siguen vigentes.

## Archivos

- `quickshell/Modules/Library/LibraryModel.js` agrupa y normaliza el catálogo.
- `quickshell/Modules/Library/LibraryCanvas.js` dibuja las vistas y devuelve las zonas de interacción del fotograma.
- `quickshell/Modules/Library/LibraryView.qml` controla la navegación, animación, carga de imágenes y conexión al servicio.

Para abrirla por IPC con la shell activa

```bash
quickshell ipc --path "$PWD/AsterShell" call vshell library
```

Las pruebas se ejecutan con `node --test AsterShell/tests/*.test.cjs`. La prueba de IPC se ejecuta con `python3 AsterShell/tests/dconsole_ipc_test.py`.

## Proporciones del arte

La biblioteca conserva la relación de aspecto de cada imagen. Los iconos usan ajuste proporcional y los banners usan recorte centrado proporcional. El lienzo consulta las dimensiones originales antes de dibujar. La regla de proyecto está en `AGENTS.md`.

## Añadir y scrapear

Los botones de la cabecera abren el gestor de biblioteca. También se puede usar M para añadir y S para scrapear. En el mando, Y abre el gestor.

- **Importar Steam** sincroniza los juegos detectados por Dconsole.
- **Añadir carpeta de ROMs** conserva las carpetas configuradas, guarda la nueva y sincroniza la fuente de emulación.
- **Añadir juego manual** registra un título, plataforma y ruta o URI de lanzamiento.
- **Scrapear** descarga portadas y banners faltantes mediante Dconsole. Se puede elegir fuente y límite por ejecución. El gestor consulta `sgdb.status` y reutiliza la clave de SteamGridDB que ya tenga Dconsole. Si falta, se puede validar y guardar desde la pantalla de configuración del gestor mediante `sgdb.configure`. La clave permanece en la configuración de Dconsole y no se guarda en AsterShell.

## Arte personalizado

Enfoca un juego y pulsa **E** o abre su ficha y selecciona **Editar arte**. En mando, usa el botón norte (Y) desde la ficha. Puedes elegir un icono, banner y fondo mediante un archivo local o una URL HTTP(S), y restaurar cada imagen al original.

El tamaño del icono se configura por juego y adapta la altura de su fila. Los banners y fondos permiten ajustar la imagen completa o llenar el espacio con recorte proporcional. Ninguna opción estira el arte.

Los cambios se guardan en las preferencias locales de AsterShell. Dconsole conserva los archivos y metadatos originales. Las rutas seleccionadas deben seguir disponibles para que las imágenes se muestren.

En **Ajustes → Arte de la biblioteca** puedes definir valores para toda la biblioteca. También está disponible desde **Biblioteca → Ajustes** o con la tecla de coma.

- Una ruta fija usa la misma imagen en todos los juegos. Una ruta como `/home/usuario/arte/{id}.png` utiliza el ID de cada juego en Dconsole.
- Los ajustes individuales tienen prioridad. **Aplicar tamaño y escalado a todos** elimina las excepciones individuales de presentación y conserva las imágenes personalizadas.
- **Borrar personalizaciones individuales al guardar** elimina también las imágenes y demás ajustes individuales. Los archivos originales permanecen intactos.
- **Asociar ROMs con RetroAchievements** solicita a Dconsole la asociación por hash y la descarga de portadas disponibles.

El gestor muestra el resultado de cada operación. Las tareas largas pueden continuar si se cierra el panel. Ante un tiempo de espera agotado, comprueba Dconsole antes de repetir la operación. El servicio actual permite enriquecer arte y asociar logros. Las sinopsis y versiones requieren un proveedor adicional.

La prueba local del gestor usa un servidor IPC simulado

```bash
python3 AsterShell/tests/library_manager_ipc_test.py
```
