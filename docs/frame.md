# Configurar el frame

Abre **Diseño → Frame** desde el widget Diseño de Inicio. También puedes abrir la isla, elegir **Apariencia** y pulsar **Frame**. Los controles se aplican en vivo y se guardan en las preferencias de Quickshell. **Restaurar valores** recupera los valores predeterminados.

| Ajuste | Rango | Efecto |
| --- | --- | --- |
| Ancho de isla | 320–480 px | Extensión de la pestaña de estado |
| Ancho del panel | 568–760 px | Espacio del centro de control |
| Radio de muesca | 12–40 px | Curvatura de la unión superior |
| Radio exterior | 16–56 px | Esquinas del frame |
| Opacidad del vidrio | 60–100 % | Tinte del frame principal |
| Desenfoque | 0–64 px | Intensidad máxima del efecto GPU. Cero lo desactiva |
| Duración del movimiento | 80–650 ms | Apertura y cierre de paneles |

Las medidas usan coordenadas lógicas del diseño. La ventana escala la escena para adaptarse a su tamaño. En el renderizador de software se usa un relleno sin blur para el centro de control.

## Valores y código

- `quickshell/Services/FrameSettings.js` contiene los valores predeterminados y sus límites.
- `quickshell/Motion/FrameGeometry.js` genera los contornos compartidos.
- `quickshell/Widgets/GlassSurface.qml` aplica tinte y blur con la máscara del contorno.
- `quickshell/Widgets/LiquidFrame.qml` y `quickshell/Widgets/StatusIsland.qml` presentan el frame y la isla.
- `quickshell/Services/Settings/FramePreferences.qml` valida los valores del editor.

Las preferencias guardadas prevalecen sobre los valores predeterminados. Quickshell guarda `preferences.json` bajo su directorio de estado, normalmente `~/.local/state/quickshell/by-shell/<id>/`. El campo `frameJson` contiene los ajustes serializados. Puedes localizar el archivo con

```bash
find "${XDG_STATE_HOME:-$HOME/.local/state}/quickshell/by-shell" -name preferences.json
```

Para editar el archivo manualmente, cierra primero la shell. El identificador depende de la configuración que ejecutes.
