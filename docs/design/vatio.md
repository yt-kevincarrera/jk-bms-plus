# Vatio: nueva marca y sistema visual

La app se llamaba JK BMS +, pero también lee BMS ANT. Ahora se llama **Vatio** y su icono es "la V que carga": una V cuyo brazo derecho está cortado en tres como una barra de carga, con el último tramo atenuado. La geometría aprobada está en [vatio-mark.svg](vatio-mark.svg) y la propuesta completa en [celda-proposal.html](celda-proposal.html). El diseño está en [la especificación](../superpowers/specs/2026-12-04-vatio-rebrand-design.md) y los pasos en [el plan](../superpowers/plans/2026-12-04-vatio-rebrand.md).

## La regla: lo normal no se colorea

La interfaz anterior usaba el cian de marca para todo, incluido el estado "bien", y teñía las superficies. Ahora:

- **Superficies en grafito neutro y texto en tinta.** Un valor normal es tinta, no un color.
- **Volt (`#D4F53C`) tiene tres usos y nada más:** la barra de energía, la acción principal de cada pantalla, y la pestaña seleccionada junto al punto de grabación. En modo claro, volt pasa a tinta `#141414`.
- **Ámbar, rojo y azul frío solo marcan estados:** vigilar, problema y frío.
- **Tipografía:** Barlow en la interfaz y Barlow Condensed SemiBold recta en las lecturas.

## Qué cambió

| Parte | Cambio |
| --- | --- |
| Tema | Tokens de grafito, volt como primario, pestaña marcada con una barra volt arriba, chips neutros, tarjetas sin borde. |
| Ahora | Autonomía protagonista con su franja y Wh/km en una línea, barra de energía recta de 20 segmentos que cambia a ámbar y rojo según los umbrales del usuario, y la carga como fila abierta. |
| Batería | Delta en mV con "Vigilar celda N" solo si hace falta, un gráfico de desviación donde solo la celda fuera de línea tiene color, y las celdas como tabla sin cajas. |
| Viaje | Velocidad y "Te quedan" lado a lado y con el mismo peso; se apilan con texto grande. La barra de energía, la carga y los Ah van debajo. Se quitaron las alas del velocímetro. |
| Gráficas | Las series secundarias usan grises; el mapa de viaje tiene su propia rampa de colores. |
| Nombre | Vatio en Android, iOS, notificaciones, GPX, informes y licencias. Los identificadores internos (`dev.selector.jk_bms`, base de datos, canales) no cambian, así que las actualizaciones siguen funcionando. |
| Icono | Icono nuevo, capa monocroma propia para iconos temáticos y glifo blanco para la barra de estado en todas las notificaciones. Widget y pantalla de arranque en grafito. |

## Evidencia visual

Capturas del renderizador de pruebas de widgets de Flutter, con fuentes cargadas y datos de prueba (20 celdas, 48 %, 21,6 Ah). Se regeneran con:

```
flutter test test/visual/capture_screens_test.dart --dart-define=CAPTURE=true
```

| Oscuro | Claro |
| --- | --- |
| ![Ahora, oscuro](vatio-evidence/now-dark.png) | ![Ahora, claro](vatio-evidence/now-light.png) |
| ![Batería, oscuro](vatio-evidence/cells-dark.png) | ![Batería, claro](vatio-evidence/cells-light.png) |
| ![Viaje, oscuro](vatio-evidence/ride-dark.png) | ![Viaje, claro](vatio-evidence/ride-light.png) |

Ahora con texto al 200 %: ![Ahora con texto grande](vatio-evidence/now-large-text.png)

Icono: ![Icono de Vatio](vatio-evidence/icon.png)

## Pendiente

La aceptación en un Android físico sigue pendiente: icono adaptativo y temático en el lanzador, glifo en la barra de estado, widget y pantalla de arranque.
