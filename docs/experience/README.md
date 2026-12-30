# Dirección de experiencia de AsterShell

Estos seis documentos fueron proporcionados por el propietario del proyecto. Las copias en `sources/` conservan su contenido. Describen la dirección deseada y no certifican que una función ya exista. Para saber qué funciona hoy, consultar [auditoria.md](auditoria.md). Para implementar cambios, seguir [plan.md](plan.md) y el `AGENTS.md` de la raíz.

| Documento | Tema | Aplicación principal |
| --- | --- | --- |
| [01](sources/01-filosofia-ux.md) | Identidad, RP5, mando y tacto | Contratos de entrada, foco y rendimiento |
| [02](sources/02-movimiento-fisica.md) | Resortes, continuidad, háptica y AquaSimu | Motor de movimiento y navegación |
| [03](sources/03-lenguaje-componentes.md) | Formas, onda y controles | Biblioteca compartida de controles |
| [04](sources/04-audio-reactivo.md) | Análisis de audio y ciclo de vida | Servicio de audio opcional y efecto visual |
| [05](sources/05-pantallas.md) | Aplicación en cada pantalla | Integración y pruebas de recorridos |
| [06](sources/06-arquitectura.md) | Capas y composición | Límites entre servicios, controles y vistas |

## Cómo interpretar las propuestas

Los nombres `core/`, `ui/` y `screens/` del documento 06 son una propuesta conceptual. El repositorio tiene hoy `core/` para el ejecutable Go y `quickshell/` para la interfaz. `quickshell/DCommon/` contiene controles y física reutilizables. Mantener esas responsabilidades al aplicar las seis capas evita confundir el `core/` conceptual con el binario Go y permite aprovechar DCommon. La estructura concreta se decide en el primer corte del plan.

El requisito de 60 fps y consumo nulo en segundo plano es un objetivo de medición. Un servicio de audio debe detener su captura cuando no se usa. Esto se comprobará en la RP5 antes de declarar cumplido el objetivo. AquaSimu y las transiciones orgánicas son trabajo propuesto, no capacidades actuales.

La regla existente de no deformar arte sigue vigente. Una máscara orgánica puede recortar una imagen proporcionalmente y no debe estirarla. Las preferencias de movimiento reducido, los tres modos de tema y la navegación por mando, tacto, ratón y teclado también siguen vigentes.
