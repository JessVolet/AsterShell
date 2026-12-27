# Paleta y componentes compartidos

## Regla de interfaz

Los colores visibles de la interfaz salen de `quickshell/Services/Theme/Theme.qml`. Los valores iniciales, las semillas y los valores de AMOLED están en `quickshell/Services/Palette.js`. Matugen escribe los roles activos en `theme/active.json`.

- `theme.colors` expone los roles Material 3, como `primary`, `on_surface` y `surface_container_high`.
- `theme.controlColors` agrupa los roles para controles normales.
- `theme.overlayColors` agrupa los roles de alto contraste para superficies sobre wallpaper. Se derivan de la misma paleta Material.
- Los componentes reciben estos roles mediante `theme` o `ink`. Los colores elegidos explícitamente por el usuario para un widget siguen siendo configurables.
- Las máscaras de renderizado y las ilustraciones pueden usar valores técnicos o colores propios del arte.

## Reutilización

| Componente | Uso |
| --- | --- |
| `QuickTile` | Ajustes rápidos del sistema y de la vista de bloqueo |
| `TouchSlider` | Volumen y otros valores táctiles |
| `MediaPlayer` | Reproductor expandido con portada ondulada, fondo desenfocado y búsqueda |
| `CompactMediaPlayer` | Reproductor horizontal para espacios reducidos |
| `TransportControls` y `MediaButton` | Controles compartidos de reproducción |
| `ArtworkBackdrop`, `AlbumArt`, `WaveSeekBar` | Superficies y controles de medios |
| `MediaSession` | Adaptador de MPRIS y datos de demostración |

En el bloqueo, pulsa el título del reproductor compacto para ampliarlo. El botón de reducir del reproductor expandido vuelve al formato compacto. La preferencia se guarda localmente.

MPRIS determina qué operaciones están disponibles. Sin un reproductor activo, la vista de bloqueo utiliza datos de demostración sin reproducir audio. El desenfoque dinámico requiere GPU. El renderizador de software utiliza fondos preparados para las portadas de demostración.

El reproductor usa `overlayColors` para sus superficies, texto, acento y controles. Estos roles corresponden al esquema activo de Matugen. El fondo de la portada se mezcla con la superficie del tema. Los iconos de medios son Material Rounded y se tiñen con el color del control.
