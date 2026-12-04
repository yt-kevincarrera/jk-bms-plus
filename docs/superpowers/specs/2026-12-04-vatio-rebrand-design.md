# Diseño: rebranding a Vatio

**Fecha:** 2026-12-04
**Estado:** dirección aprobada en conversación (maqueta `docs/design/celda-proposal.html`, nombre Vatio, icono "La V que carga" en `docs/design/vatio-mark.svg`)
**Audiencia:** el autor y el agente de codificación

---

## 0. El problema

La app se llama "JK BMS +" pero ya lee ANT. Y su interfaz (Horizonte R) cansa
por una causa concreta en `lib/src/ui/theme.dart`: `good` es `scheme.primary`,
de modo que el cian de marca es también el color de "todo normal". Como casi
todo está normal casi siempre, el cian aparece en el estado, la barra, la carga,
las potencias, el botón y la navegación (11 elementos en la pantalla Ahora).
Además fondos, bordes y grises llevan tinte petróleo, así que no queda ningún
rincón neutro.

## 1. Objetivo y criterio de éxito

- **Nombre visible:** Vatio, en el lanzador de Android e iOS, título de la app,
  notificaciones, informes, exportación GPX, textos de licencia y README.
- **Icono:** "La V que carga" (lima `#D4F53C` sobre grafito `#141516`). La V
  tiene un brazo entero y el otro en tres tramos, con el último atenuado. La
  geometría aprobada está en `docs/design/vatio-mark.svg` (rejilla de 1024,
  trazo de 112, cortes de 30, último tramo al 32 %).
  Incluye icono adaptativo, capa monocroma (iconos temáticos de Android 13+)
  y un icono pequeño propio para notificaciones.
- **Sistema de color "lo normal no se colorea":**
  - Grafito neutro sin tinte para fondos, bordes y grises.
  - El acento de marca (*volt*) tiene exactamente tres trabajos: la energía
    disponible (barra de carga), la acción principal (una por pantalla) y la
    pestaña activa, más el punto de grabación. En modo claro, volt se vuelve
    tinta negra.
  - Un estado normal ("bien") se pinta con tinta. Nunca con volt ni con verde.
  - Ámbar = vigilar, rojo = problema, azul hielo = frío. Solo para estados.
- **Tipografía:** Barlow para la interfaz y Barlow Condensed recta (no
  cursiva) y tabular para las lecturas.
- **Pantallas Ahora, Batería (celdas) y Viaje** maquetadas como en la
  propuesta. Las demás heredan el tema sin cambiar su composición.
- **Éxito:** puesta al lado de una captura de la app con los mismos datos, la
  maqueta se ve igual. En Ahora, con todo normal, volt aparece solo en sus
  tres trabajos. El texto pequeño cumple 4,5:1. La suite y `flutter analyze`
  quedan limpios. La app actualiza encima de la versión instalada sin
  reinstalar.

## 2. Restricciones

- **`applicationId` y `namespace` siguen siendo `dev.selector.jk_bms`.** La
  firma y las actualizaciones dentro de la app dependen de ellos. Cambiarlos
  convierte a Vatio en otra app y deja a los usuarios sin actualizaciones.
- Identificadores internos sin cambios: nombre del paquete Dart (`jk_bms`),
  archivo SQLite, IDs de canales de notificación, canal del método
  `dev.selector.jk_bms/hands_free`, prefijo de los backups
  `jk-bms-backup-*.json`.
- Nada cambia en lo que la app lee del BMS ni en cómo lo hace. Sigue siendo
  solo lectura.
- Se mantienen la apariencia persistida Sistema/Claro/Oscuro y las lecturas
  de una sola línea con el texto al 200 %. Las ausencias se siguen mostrando
  como ausentes.
- Los textos de procedencia no se pierden al compactar. "Autonomía actual
  estimada" se queda, igual que la nota de que la autonomía con batería llena
  sale de la capacidad configurada en el BMS.
- Copia en español sin rayas largas. Los `.arb` se editan quirúrgicamente
  (ver la nota de finales de línea del repo).

## 3. Enfoques considerados

1. **Solo tema (tokens).** Separar `good` de `primary`, neutralizar
   superficies y cambiar fuentes. Barato y se nota en todas las pantallas, pero
   Ahora, Batería y Viaje seguirían con tarjetas con borde y la cuadrícula de
   celdas en cajas, que la maqueta descarta.
2. **Tema y las tres pantallas clave (elegido).** El tema arregla el sistema en
   todas partes. Las tres pantallas que más se miran se rehacen según la
   maqueta. Las secundarias quedan para después, si hacen falta.
3. **Rediseño de todas las pantallas.** Coherencia total, pero el trabajo se
   triplica (salud, historial, ajustes, inspección, informes, más de 20 vistas)
   sin cambiar la impresión principal.

## 4. Lo decidido

### 4.1 Tokens

| Token | Oscuro | Claro | Uso |
| --- | --- | --- | --- |
| bg | `#111112` | `#F3F3EF` | fondo |
| raised | `#1A1A1C` | `#FFFFFF` | superficie elevada, hojas |
| high | `#242427` | `#E6E6E1` | segmento seleccionado |
| line | `#2C2C2F` | `#DCDCD6` | separadores |
| ink | `#F2F2EF` | `#141414` | lecturas, títulos, "bien" |
| ink-2 | `#A3A39E` | `#5D5D58` | etiquetas |
| ink-3 | `#8C8C87` | `#63635E` | texto auxiliar pequeño (≥ 4,5:1) |
| volt | `#D4F53C` | `#141414` | los tres trabajos de marca |
| on-volt | `#121400` | `#F3F3EF` | texto sobre volt |
| watch | `#F2B440` | `#8A5200` | vigilar |
| bad | `#FF6B5E` | `#B3302A` | problema |
| cold | `#8CC2FF` | por definir con ≥ 4,5:1 | frío bajo el límite de carga |
| empty | `#2A2A2D` | `#DCDCD6` | segmentos vacíos de la barra |

`ColorScheme.primary` = volt. La API `AppPalette` conserva sus nombres para no
tocar 600 llamadas a ciegas, pero cambia su significado:

- `good` pasa a ser tinta (`ink`), ya no `primary`.
- `cool` (hoy azul para potencia y carga) pasa a ser tinta.
- Se añade `volt` para los tres trabajos.

Hay que revisar cada uso actual de `good` (81), `goodDim` (6) y `cool` (46).
Donde sea energía disponible, la acción principal o la selección, pasa a
`volt`. Donde sea estado normal o un dato, se queda en `good` o `cool`, que ya
resuelven a tinta. Ámbar y rojo no cambian de rol.

### 4.2 Tipografía

- Barlow Regular, Medium y SemiBold como fuente de la interfaz
  (`ThemeData.fontFamily`), con licencia OFL añadida a los assets.
- Barlow Condensed SemiBold recta para `AppTheme.readout`. Se retira la
  cursiva.

### 4.3 Componentes

- **Tarjetas:** sin borde por defecto. La jerarquía la dan el tamaño y el
  espacio, y las líneas finas (`line`) separan grupos.
- **Botón principal:** volt con texto on-volt, 52 dp, esquinas de 10. Uno por
  pantalla.
- **Botón secundario:** contorno `line`, texto ink.
- **Navegación inferior:** iconos y etiquetas en ink-3. La pestaña activa va
  en ink con una barra volt de 22 × 3 dp encima.
- **Barra de energía:** 20 segmentos rectos. Llenos en volt, con ámbar por
  debajo del umbral de batería baja que la app ya usa y rojo en el crítico.
  Vacíos en `empty`. Sustituye a las rayas diagonales.
- **Línea de estado "Todo en orden":** icono y texto en ink-2. Solo se colorea
  si hay aviso (ámbar) o alarma (rojo).
- **Segmentado (Celdas / Térmico):** fondo raised, seleccionado en high e
  ink. Sin color.

### 4.4 Pantallas

La maqueta muestra solo la parte visible sin desplazarse. Todo lo que estas
pantallas tienen hoy y la maqueta no muestra **se conserva debajo, en el mismo
orden**, como secciones abiertas con encabezado y línea fina, sin tarjetas.
Nada se borra ni se muda de pantalla. *(Decisión del diseñador.)*

- **Ahora:** pack y estado de conexión arriba, línea de estado, "Autonomía
  actual estimada" con el número grande, el intervalo y el Wh/km, la barra de
  energía con % y Ah, la fila de carga (rayo volt solo cuando entra energía),
  el trío potencia, temperatura y voltaje, y "Con la batería llena" con su
  nota de procedencia. Abajo, el botón principal de viaje.
  - Debajo siguen el resto de lo que hay hoy: la franja de corriente y delta,
    la gráfica de potencia de 5 minutos, la sesión y el pack.
  - La nota de deriva del SOC va bajo la línea de % y Ah. Es procedencia, así
    que no se pierde.
  - Cuando hay un aviso o una alarma, el banner sustituye a la línea "Todo en
    orden", en ámbar o rojo. La insignia de balanceo va junto a la línea de
    estado, en ink-2.
  - El botón de viaje conserva sus estados actuales (empezar, en curso,
    pausado, esperando GPS) y sus textos (`tripStart` sigue diciendo "Empezar
    viaje"). En cualquier estado es la única acción volt de la pantalla.
- **Batería, Celdas:** delta en mV y promedio en V. Si hay una celda
  desviada, aviso ámbar "Vigilar celda N". Gráfico de desviación respecto al
  promedio (barras finas alrededor de la línea media, en ámbar solo las que
  superan el umbral que la app ya usa) y tabla de 4 columnas sin cajas. Se
  conservan balanceo, resistencias y "Ver historial".
- **Viaje:** dos lecturas principales del mismo tamaño, velocidad y "Te
  quedan N km" con su intervalo. Luego la barra de energía, distancia y tiempo
  en movimiento con el total, y filas de máxima, promedio y consumo. Abajo
  Pausar (secundario) y Terminar (principal). El punto "Grabando" va en volt.
  Debajo siguen, como hoy, la energía usada, el SOC gastado, el pack durante el
  viaje, el tramo y el aviso de GPS sin señal.

### 4.5 Nombre e icono

- `appTitle` = "Vatio" en `es` y `en`. Las cadenas que nombran la app
  ("JK BMS + Pro", "Informe generado con…", la ruta de ajustes para forzar la
  detención) pasan a "Vatio" y "Vatio Pro".
- `AndroidManifest` `android:label`, `Info.plist` `CFBundleName` y
  `CFBundleDisplayName`, título de `MaterialApp` en `app.dart`, título de la
  notificación en `location_source.dart` y en `HandsFreeRuntime.kt`, nombre del
  canal en `HandsFreeHostService.kt`, `creator` del GPX y textos de
  `tool/license_keygen.dart`.
- La descripción de Bluetooth en `Info.plist` dice "BMS JK o ANT".
- `tool/generate_icon.dart` se reescribe para dibujar la V que carga:
  `icon.png` a sangre completa, primer plano adaptativo dentro de la zona
  segura del 66 % y una capa monocroma con el tramo atenuado. Luego se ejecuta
  `flutter_launcher_icons`. El fondo adaptativo pasa a `#141516`.
- Icono pequeño de notificación: un drawable vectorial blanco sobre
  transparente con la V, usado en las notificaciones de alertas y en las del
  servicio en primer plano.
- Widget de inicio y fondo de la pantalla de arranque con los colores
  grafito nuevos.

### 4.6 Evidencia

Capturas del renderizador de pruebas de widgets (390 × 844 dp, escala 2, con
fuentes cargadas) de Ahora, Celdas y Viaje en oscuro y claro, y de Ahora con
el texto al 200 %. Van en `docs/design/vatio-evidence/` y se comparan con la
maqueta. La aceptación en un Android físico queda pendiente y así se dice.

## 5. No objetivos

- Rediseñar la composición de Salud, Historial, Ajustes, inspección, informes
  PDF y vistas secundarias. Solo heredan el tema.
- Renombrar identificadores internos, el repositorio o los nombres de los
  archivos exportados (`jk-bms-trips.csv` y similares).
- Cambiar la lógica de estimaciones, alertas o conexión.

## 6. Antiobjetivos

- Que volt reaparezca como color de estado o de relleno decorativo. Eso
  devuelve el problema de origen.
- Perder la procedencia de una estimación por ahorrar espacio.
- Que una actualización obligue a desinstalar.

## 7. Lo que queda al constructor

- El umbral exacto de "celda desviada" y de batería baja: se reutiliza lo que
  la app ya calcula, sin inventar uno nuevo.
- El tono exacto de `cold` en claro, siempre que cumpla 4,5:1.
- Cómo partir los widgets (`cockpit.dart`, `instruments.dart`, `gauges.dart`)
  para servir la nueva composición.
- La versión: siguiente menor (2.33.0) con un número de build más.
