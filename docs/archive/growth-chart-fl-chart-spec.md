> [!WARNING]
> **Historical document — not maintained.** This is the original implementation
> brief, kept for context only. It was implemented and later departed from;
> where it disagrees with the code, `AGENTS.md`, `DESIGN.md` or `MEMORY.md`, those
> win. Written in Spanish before the English-only rule; it is not translated.

# Implementación — Gráfico de crecimiento OMS con `fl_chart`

## Objetivo

Implementar el gráfico de crecimiento de **GrowthMD** utilizando [`fl_chart`](https://pub.dev/packages/fl_chart), reproduciendo visualmente el mockup de la pantalla **RESULTADOS**.

El gráfico debe permitir cambiar entre los indicadores:

- **Peso**
- **Talla**
- **P.Cef.** (perímetro cefálico)

La librería debe encargarse exclusivamente del renderizado del gráfico. Los cálculos OMS y los modelos de dominio deben permanecer independientes de `fl_chart`.

---

## 1. Dependencia

Agregar `fl_chart` al `pubspec.yaml`.

Usar la versión estable disponible en el momento de la implementación y fijarla mediante el gestor de paquetes del proyecto.

```yaml
dependencies:
  fl_chart: ^<stable-version>
```

Después ejecutar:

```bash
flutter pub get
```

No introducir librerías de gráficos adicionales.

---

## 2. Arquitectura

Mantener separada la lógica OMS de la representación visual.

Estructura recomendada:

```text
lib/
├── domain/
│   └── growth/
│       └── growth_chart_data.dart
│
└── presentation/
    └── widgets/
        └── growth_chart/
            ├── growth_chart_card.dart
            ├── growth_chart.dart
            ├── growth_chart_indicator_selector.dart
            ├── growth_chart_legend.dart
            └── growth_chart_theme.dart
```

### Responsabilidades

`growth_chart_data.dart`

- Modelo independiente de Flutter y `fl_chart`.
- Representar los puntos OMS y el punto del paciente.
- No importar `fl_chart`.

`growth_chart_card.dart`

- Card completa del mockup.
- Header.
- Selector de indicador.
- Leyenda.
- Gráfico.
- Etiqueta del eje X.

`growth_chart.dart`

- Adaptar `GrowthChartData` a `LineChartData`.
- Configurar curvas, grid, ejes, límites y punto del paciente.
- No realizar cálculos OMS.

`growth_chart_indicator_selector.dart`

- Controlar la selección:
  - Peso
  - Talla
  - P.Cef.

`growth_chart_legend.dart`

- Mostrar:
  - P3 / P97
  - P15 / P85
  - P50
  - Paciente

`growth_chart_theme.dart`

- Centralizar colores, tamaños y estilos visuales.

---

# 3. Modelo de datos

No acoplar el dominio a `fl_chart`.

Crear un modelo similar a:

```dart
enum GrowthChartIndicator {
  weight,
  height,
  headCircumference,
}

class GrowthPoint {
  final double ageMonths;
  final double value;

  const GrowthPoint({
    required this.ageMonths,
    required this.value,
  });
}

class GrowthChartData {
  final GrowthChartIndicator indicator;

  final List<GrowthPoint> p3;
  final List<GrowthPoint> p15;
  final List<GrowthPoint> p50;
  final List<GrowthPoint> p85;
  final List<GrowthPoint> p97;

  final GrowthPoint? patient;

  const GrowthChartData({
    required this.indicator,
    required this.p3,
    required this.p15,
    required this.p50,
    required this.p85,
    required this.p97,
    this.patient,
  });
}
```

La representación de las curvas debe permitir trabajar tanto con:

- P3/P97
- P15/P85
- P50

sin asumir que todos los indicadores necesariamente presentan exactamente el mismo rango visual.

---

# 4. Indicadores

El selector superior debe funcionar como un segmented control visual:

```text
┌────────┬────────┬─────────┐
│  Peso  │ Talla  │  P.Cef. │
└────────┴────────┴─────────┘
```

Estado seleccionado:

- fondo `#176D7D` aproximadamente
- texto blanco

Estado no seleccionado:

- fondo gris muy claro
- texto gris oscuro

El selector debe cambiar únicamente el indicador mostrado.

No duplicar la lógica del gráfico para cada indicador.

Ejemplo:

```dart
GrowthChartIndicator _selectedIndicator =
    GrowthChartIndicator.weight;
```

Al cambiar:

```dart
setState(() {
  _selectedIndicator = indicator;
});
```

y obtener el `GrowthChartData` correspondiente desde la capa de presentación/dominio.

---

# 5. Composición del gráfico

El gráfico debe contener cuatro tipos de información:

```text
P3/P97       línea discontinua
P15/P85      línea discontinua
P50          línea continua
Paciente     punto
```

Visualmente:

```text
P3/P97   - - - - - - - - - -

P50      ━━━━━━━━━━━━━━━━━━━━━

Paciente                       ●

P15/P85  - - - - - - - - - -
```

Para cada curva OMS utilizar una serie independiente de `LineChartBarData`.

---

# 6. Configuración de `fl_chart`

Utilizar:

```dart
LineChart(
  LineChartData(
    ...
  ),
)
```

Configurar explícitamente:

- `minX`
- `maxX`
- `minY`
- `maxY`
- `gridData`
- `titlesData`
- `borderData`
- `lineTouchData`
- `lineBarsData`

No depender de los valores visuales por defecto de `fl_chart`.

---

# 7. Eje X

El eje X representa:

**Meses de edad**

Rango:

```text
0 → 24
```

Mostrar aproximadamente:

```text
0  1  2  3  4  5  6  7  8  9  10  11  12
13 14 15 16 17 18 19 20 21 22 23 24
```

En pantallas pequeñas se puede reducir la densidad de labels si es necesario, pero mantener:

- inicio: `0`
- final: `24`
- ticks regulares
- grid vertical alineado con los ticks

El título inferior debe ser:

```text
Meses de edad
```

Estilo aproximado:

- tamaño: `9–10 px`
- peso: regular
- color: `#8A9BB0`

---

# 8. Eje Y

El rango Y **no debe estar hardcodeado para todos los indicadores**.

Debe determinarse a partir del indicador y de los datos OMS.

Ejemplo conceptual:

```dart
class GrowthChartScale {
  final double minY;
  final double maxY;
  final double interval;

  const GrowthChartScale({
    required this.minY,
    required this.maxY,
    required this.interval,
  });
}
```

Esto permite que:

- Peso tenga una escala apropiada para kg.
- Talla tenga una escala apropiada para cm.
- Perímetro cefálico tenga una escala apropiada para cm.

El gráfico del mockup demuestra que la escala visual cambia según el indicador.

---

# 9. Grid

El mockup utiliza un grid muy sutil.

Configurar:

- líneas horizontales: visibles
- líneas verticales: visibles
- patrón punteado
- color gris azulado muy claro
- grosor aproximado: `1 px`

Referencia visual:

```text
#DCE5EC
```

Evitar un grid oscuro o dominante.

El grid debe funcionar como referencia secundaria y no competir visualmente con las curvas OMS.

---

# 10. Curvas OMS

## P3/P97

Representar los límites externos mediante una línea discontinua.

Características:

- color aproximado: `#FF8F8F`
- grosor: `1.5 px`
- dashed

## P15/P85

También deben ser líneas discontinuas.

Características:

- mismo color OMS
- grosor: `1.5 px`
- dashed

## P50

Representar como línea continua.

Características:

- color aproximado: `#14798A`
- grosor: `2.5–3 px`
- sin puntos
- sin dash

Las curvas deben utilizar interpolación visual suave.

No crear artificialmente puntos intermedios en la capa de UI para modificar los datos OMS.

---

# 11. Punto del paciente

El paciente debe representarse mediante un punto naranja.

Referencia visual:

```text
color: #F29A4A
```

Características:

- círculo
- radio visual aproximado: `6–7 px`
- sin línea que conecte mediciones
- posición basada exactamente en:
  - edad de la medición
  - valor medido

En el mockup aparece un punto destacado en aproximadamente:

```text
x = 24 meses
```

pero la implementación debe funcionar para cualquier edad válida.

El punto debe pertenecer a una serie independiente de las curvas OMS.

---

# 12. Leyenda

La leyenda debe estar fuera de `fl_chart` y construirse como Flutter UI.

Mostrar:

```text
● P3 / P97    ● P15 / P85    ━ P50    ● Paciente
```

Utilizar pequeños indicadores visuales:

- P3/P97 → línea rosa discontinua
- P15/P85 → línea rosa discontinua
- P50 → línea teal continua
- Paciente → punto naranja

No utilizar la leyenda automática de la librería.

Esto permite reproducir exactamente el diseño del mockup.

---

# 13. Card

La card completa debe reproducir la composición del mockup.

Características aproximadas:

```text
background: #FFFFFF
border-radius: 16px
```

Agregar un borde muy sutil:

```text
#E3E9EF
```

o una sombra extremadamente ligera.

Padding aproximado:

```text
16 px
```

Layout:

```text
┌─────────────────────────────────────────────┐
│ Curvas de crecimiento OMS     Peso Talla... │
│                                             │
│ P3/P97  P15/P85  P50  Paciente              │
│                                             │
│             GRÁFICO                         │
│                                             │
│                                             │
│              Meses de edad                  │
└─────────────────────────────────────────────┘
```

---

# 14. Header

Título:

```text
Curvas de crecimiento OMS
```

Características aproximadas:

- tamaño: `13–14 px`
- peso: `600`
- color: `#101820`

El selector debe ubicarse en la misma fila, alineado a la derecha cuando el ancho lo permita.

En pantallas pequeñas:

- permitir que el selector ocupe una segunda fila
- evitar overflow horizontal

---

# 15. Responsive

El gráfico debe funcionar correctamente en:

- teléfonos pequeños
- teléfonos grandes
- tablets

No fijar un ancho absoluto.

Utilizar:

```dart
Expanded(
  child: GrowthChart(...),
)
```

o constraints equivalentes.

El área del gráfico debe mantener una proporción visual cercana a la del mockup.

No permitir que:

- labels se corten
- botones se salgan de la card
- el eje X quede fuera del área
- la leyenda produzca overflow

---

# 16. Interacción

Para el MVP:

- permitir seleccionar indicador
- mostrar el punto del paciente
- permitir interacción táctil básica si aporta valor
- evitar animaciones excesivas

No es necesario implementar zoom/pan inicialmente.

Si se agrega tooltip, debe mantener el lenguaje visual de GrowthMD y mostrar como mínimo:

```text
Edad
Valor
```

Ejemplo:

```text
Edad: 24 meses
Valor: 82.3 cm
```

La interacción no debe modificar los datos OMS.

---

# 17. Animación

El cambio entre indicadores puede utilizar una transición corta.

Evitar animaciones exageradas.

El objetivo es que el gráfico se sienta como una herramienta clínica, no como un dashboard financiero.

Una duración aproximada de:

```text
200–300 ms
```

es suficiente.

---

# 18. Separación entre dominio y UI

No hacer esto:

```dart
class GrowthCalculator {
  LineChartBarData calculate() {
    ...
  }
}
```

Incorrecto porque acopla la lógica OMS a `fl_chart`.

Hacer:

```dart
class GrowthCalculator {
  GrowthChartData calculate() {
    ...
  }
}
```

y luego en UI:

```dart
LineChartBarData toLineData(
  List<GrowthPoint> points,
) {
  ...
}
```

De esta forma:

```text
OMS calculations
       ↓
GrowthChartData
       ↓
Flutter presentation
       ↓
fl_chart
```

---

# 19. Conversión a `fl_chart`

Crear un adaptador:

```dart
List<FlSpot> toFlSpots(
  List<GrowthPoint> points,
) {
  return points
      .map(
        (point) => FlSpot(
          point.ageMonths,
          point.value,
        ),
      )
      .toList();
}
```

La conversión debe estar en la capa de presentación.

Nunca colocar `FlSpot` en los modelos de dominio.

---

# 20. Líneas discontinuas

Para P3/P97 y P15/P85 utilizar la capacidad de dash de `fl_chart`.

La línea debe verse aproximadamente como:

```text
────  ────  ────  ────
```

Mantener:

- dash corto
- separación moderada
- grosor fino

El patrón exacto puede ajustarse visualmente contra el mockup.

---

# 21. Puntos de las curvas OMS

Las curvas OMS no deben mostrar círculos en cada punto.

Configurar:

```dart
dotData: const FlDotData(
  show: false,
)
```

El único punto destacado inicialmente debe ser el del paciente.

---

# 22. Bordes

No mostrar un borde rectangular alrededor del área del gráfico.

El mockup utiliza el grid como referencia visual, no un cuadro cerrado.

Configurar `borderData` para ocultar los bordes o mostrar únicamente los necesarios para los ejes.

---

# 23. Datos faltantes

El gráfico debe soportar:

```dart
patient == null
```

En ese caso:

- mostrar curvas OMS normalmente
- no mostrar punto del paciente
- no romper el layout

También debe soportar datos OMS incompletos sin producir excepciones.

---

# 24. Indicadores y unidades

El gráfico debe recibir desde la configuración del indicador:

```dart
class GrowthIndicatorConfig {
  final GrowthChartIndicator indicator;
  final String label;
  final String unit;
  final GrowthChartScale scale;

  const GrowthIndicatorConfig({
    required this.indicator,
    required this.label,
    required this.unit,
    required this.scale,
  });
}
```

Ejemplo:

```text
Peso
kg

Talla
cm

P.Cef.
cm
```

La unidad puede utilizarse posteriormente en tooltips y detalles clínicos.

---

# 25. Criterios de aceptación visual

La implementación se considera correcta cuando:

- [ ] La card tiene bordes redondeados.
- [ ] El título coincide con `Curvas de crecimiento OMS`.
- [ ] El selector tiene tres opciones: `Peso`, `Talla`, `P.Cef.`.
- [ ] El indicador activo tiene fondo teal.
- [ ] El gráfico ocupa la mayor parte de la card.
- [ ] El eje X representa 0–24 meses.
- [ ] El eje X muestra `Meses de edad`.
- [ ] El grid es punteado y sutil.
- [ ] P3/P97 aparecen como líneas discontinuas.
- [ ] P15/P85 aparecen como líneas discontinuas.
- [ ] P50 aparece como línea continua teal.
- [ ] El paciente aparece como punto naranja.
- [ ] Las curvas no muestran puntos individuales.
- [ ] Los colores son consistentes con el mockup.
- [ ] El gráfico se adapta a diferentes tamaños de pantalla.
- [ ] Cambiar Peso/Talla/P.Cef. cambia los datos y la escala.
- [ ] La lógica OMS no depende de `fl_chart`.
- [ ] No se introduce ninguna dependencia con licencia comercial.

---

# 26. Orden recomendado de implementación

### Paso 1

Agregar `fl_chart`.

### Paso 2

Crear los modelos:

```text
GrowthChartIndicator
GrowthPoint
GrowthChartData
GrowthChartScale
```

### Paso 3

Crear la configuración de cada indicador:

```text
Peso
Talla
P.Cef.
```

### Paso 4

Implementar:

```text
GrowthChartIndicatorSelector
```

### Paso 5

Implementar el adaptador:

```text
GrowthPoint → FlSpot
```

### Paso 6

Implementar `GrowthChart` con:

- P3
- P15
- P50
- P85
- P97
- Paciente

### Paso 7

Configurar:

- ejes
- grid
- labels
- escala
- colores
- líneas discontinuas

### Paso 8

Crear `GrowthChartLegend`.

### Paso 9

Crear `GrowthChartCard`.

### Paso 10

Comparar visualmente contra el mockup y ajustar:

- spacing
- grosores
- radios
- colores
- tamaños de fuente
- densidad del grid
- posición de labels

---

# 27. Restricciones de implementación

No utilizar:

- Syncfusion
- Google Charts
- soluciones WebView
- gráficos basados en HTML
- componentes comerciales
- dependencias adicionales de charts

El gráfico debe ser una implementación Flutter nativa basada en:

```text
Flutter
   +
fl_chart
```

La solución debe permanecer preparada para que `fl_chart` pueda reemplazarse en el futuro sin modificar los cálculos OMS ni los modelos de dominio.

---

# Resultado esperado

La pantalla RESULTADOS debe terminar teniendo una composición equivalente a:

```text
┌──────────────────────────────────────────────────┐
│ Curvas de crecimiento OMS       Peso Talla P.Cef.│
│                                                  │
│ P3/P97   P15/P85   P50   Paciente                │
│                                                  │
│ 100 ┤       ╱──────────────                     │
│  75 ┤   ╱───╱──────────────                     │
│  50 ┤ ╱─────╱──────────────                     │
│  25 ┤╱                                          │
│   0 ┼──────────────────────────────────────     │
│     0    4    8    12    16    20    24        │
│                 Meses de edad                   │
└──────────────────────────────────────────────────┘
```

La prioridad debe ser **fidelidad visual al mockup + separación limpia entre dominio y presentación**, manteniendo `fl_chart` como una dependencia exclusivamente de la UI.
