> [!WARNING]
> **Historical document — not maintained.** This is the original implementation
> brief, kept for context only. It was implemented and later departed from;
> where it disagrees with the code, `AGENTS.md`, `DESIGN.md` or `MEMORY.md`, those
> win. Written in Spanish before the English-only rule; it is not translated.

# Implementación: Referencia Z-Score OMS + Nueva medición

## Objetivo

Agregar, debajo de la gráfica de crecimiento OMS en la pantalla
**RESULTADOS**, dos elementos:

1. Una carta informativa con la **referencia de Z-Score OMS** utilizada
    para interpretar la curva.
2. Un botón de acción **"Nueva medición"** que permita regresar al
    flujo de captura de una nueva medición.

La implementación debe respetar el lenguaje visual actual de GrowthMD y
mantener la navegación inferior existente.

------------------------------------------------------------------------

## Orden de la sección

La estructura vertical de `RESULTADOS` debe quedar así:

``` text
Header del paciente
        ↓
Carta/resumen de la métrica
        ↓
Gráfica de crecimiento OMS
        ↓
Carta "REFERENCIA Z-SCORE OMS"
        ↓
Botón "← Nueva medición"
        ↓
Bottom Navigation
```

La carta de referencia y el botón deben quedar **fuera del área de la
gráfica**. No deben superponerse sobre el chart.

------------------------------------------------------------------------

# 1. Carta "REFERENCIA Z-SCORE OMS"

## Contenido

La carta debe mostrar el título:

``` text
REFERENCIA Z-SCORE OMS
```

Debajo, una banda horizontal dividida en cinco rangos:

  Z-Score     Interpretación
  ----------- ----------------
  `< -2`      Bajo
  `-2 a -1`   Vigilar
  `-1 a +1`   Normal
  `+1 a +2`   Vigilar
  `> +2`      Alto

La carta debe ser únicamente **informativa**. No debe comportarse como
un control seleccionable.

### Texto exacto

Usar:

``` text
REFERENCIA Z-SCORE OMS

< -2
Bajo

-2 a -1
Vigilar

-1 a +1
Normal

+1 a +2
Vigilar

> +2
Alto
```

------------------------------------------------------------------------

## Dimensiones y espaciado

### Card

- Margen horizontal: `20 px`
- Padding interno: `12 px`
- Border radius: `12 px`
- Ancho: `double.infinity`
- Alto aproximado: `84 px`
- Separación respecto a la gráfica: `16 px`
- Separación respecto al botón: `12 px`

La card debe integrarse con el fondo de la pantalla sin generar una
separación visual excesiva.

### Título

- Texto: `REFERENCIA Z-SCORE OMS`
- Tamaño: `9–10 px`
- Peso: `FontWeight.w600`
- Letter spacing: aproximadamente `0.8 px`
- Transformación: mayúsculas
- Alineación: izquierda
- Color sugerido: `#667085`

El título debe estar separado aproximadamente `8 px` de la banda de
referencias.

------------------------------------------------------------------------

# 2. Banda de referencias

La banda debe ocupar prácticamente todo el ancho interno de la card.

### Estructura

Usar un `Row` con cinco segmentos de igual ancho:

``` text
┌────────┬────────┬────────┬────────┬────────┐
│ < -2   │ -2 a-1 │ -1 a+1 │ +1 a+2 │  > +2  │
│  Bajo  │ Vigilar│ Normal │ Vigilar│  Alto  │
└────────┴────────┴────────┴────────┴────────┘
```

Cada segmento debe tener:

- `Expanded`
- Alto aproximado: `38 px`
- Alineación centrada
- Padding horizontal pequeño
- Sin borde individual

La banda completa debe tener:

- Border radius: `8 px`
- `clipBehavior: Clip.antiAlias`

Esto permite que los colores de los extremos respeten el redondeado
exterior.

------------------------------------------------------------------------

# 3. Colores de los rangos

Mantener la semántica visual utilizada actualmente en GrowthMD.

### `< -2` --- Bajo

Fondo:

``` dart
Color(0xFFFFF0F0)
```

Texto:

``` dart
Color(0xFFFF3B30)
```

### `-2 a -1` --- Vigilar

Fondo:

``` dart
Color(0xFFFFFAEC)
```

Texto:

``` dart
Color(0xFFE5A100)
```

### `-1 a +1` --- Normal

Fondo:

``` dart
Color(0xFFEFFAF3)
```

Texto:

``` dart
Color(0xFF22A06B)
```

### `+1 a +2` --- Vigilar

Fondo:

``` dart
Color(0xFFFFFAEC)
```

Texto:

``` dart
Color(0xFFE5A100)
```

### `> +2` --- Alto

Fondo:

``` dart
Color(0xFFFFF0F0)
```

Texto:

``` dart
Color(0xFFFF3B30)
```

No utilizar `#FF8F8F` para esta carta. Ese color corresponde a la
representación gráfica de otras referencias de la curva y no al estado
textual de esta leyenda.

------------------------------------------------------------------------

# 4. Tipografía de los rangos

Cada segmento contiene dos líneas.

### Primera línea

Ejemplo:

``` text
< -2
```

Propiedades:

- Tamaño: `9 px`
- Peso: `FontWeight.w600`
- Centrado

### Segunda línea

Ejemplo:

``` text
Bajo
```

Propiedades:

- Tamaño: `8 px`
- Peso: `FontWeight.w500`
- Centrado
- Separación aproximada: `2 px`

La primera línea debe tener mayor jerarquía visual que la descripción.

------------------------------------------------------------------------

# 5. Botón "Nueva medición"

Debajo de la carta de referencia agregar un botón de ancho completo.

Texto:

``` text
← Nueva medición
```

El objetivo del botón es permitir iniciar nuevamente el flujo de captura
de mediciones.

------------------------------------------------------------------------

## Dimensiones

- Margen horizontal: `4 px` respecto al contenido principal si la
    pantalla ya utiliza `20 px` de padding
- Alto: `48 px`
- Ancho: `double.infinity`
- Border radius: `14 px`
- Border: `1 px`
- Separación respecto a la card de referencia: `12 px`
- Separación respecto a la bottom navigation: `24 px` aproximadamente

La apariencia debe corresponder al botón mostrado en el mockup: contorno
azul/teal, fondo muy claro y texto centrado.

------------------------------------------------------------------------

## Estilo visual

### Fondo

``` dart
Color(0xFFF3F7FA)
```

### Borde

``` dart
Color(0xFF087E9B)
```

### Texto

``` dart
Color(0xFF087E9B)
```

### Texto

``` text
← Nueva medición
```

- Tamaño: `14 px`
- Peso: `FontWeight.w600`
- Centrado

No utilizar un `ElevatedButton` con sombra.

Preferir un botón de estilo `OutlinedButton` personalizado o un
`InkWell`/`GestureDetector` dentro de un `Container` con borde.

------------------------------------------------------------------------

# 6. Comportamiento del botón

Al pulsar:

``` text
Nueva medición
```

debe regresar al flujo de captura de mediciones.

El comportamiento esperado es equivalente a iniciar una nueva consulta:

``` text
RESULTADOS
   ↓
Nueva medición
   ↓
MEDIR
```

No debe modificar ni sobrescribir automáticamente los resultados
históricos.

Si existe un `ViewModel`, `StateNotifier`, `ChangeNotifier` o
equivalente encargado del flujo de medición, utilizar el mecanismo de
navegación/estado ya existente en lugar de duplicar la lógica.

### Importante

El botón debe:

- limpiar el estado temporal de la medición actual cuando corresponda;
- conservar los pacientes almacenados;
- conservar el historial ya guardado;
- no eliminar la consulta actual del historial;
- permitir seleccionar otro paciente o realizar una nueva medición del
    mismo paciente.

------------------------------------------------------------------------

# 7. Relación con la gráfica OMS

La carta debe representar la misma interpretación de Z-Score que utiliza
la gráfica.

No implementar cálculos nuevos dentro del widget de la leyenda.

La gráfica sigue siendo responsable de:

- mostrar las curvas OMS;
- mostrar el punto del paciente;
- calcular/recibir el Z-Score;
- mostrar las referencias P3/P15/P50/P85/P97 cuando correspondan.

La nueva carta únicamente explica visualmente los rangos:

``` text
Z < -2       → Bajo
-2 ≤ Z < -1  → Vigilar
-1 ≤ Z ≤ +1  → Normal
+1 < Z ≤ +2  → Vigilar
Z > +2       → Alto
```

Para evitar inconsistencias, si la aplicación ya posee constantes/enums
para los límites de Z-Score, reutilizarlos.

------------------------------------------------------------------------

# 8. Widget recomendado

Crear un widget independiente para evitar que la pantalla `RESULTADOS`
acumule toda la implementación.

Nombre sugerido:

``` text
ZScoreReferenceCard
```

Ubicación sugerida:

``` text
lib/
└── features/
    └── results/
        └── presentation/
            └── widgets/
                └── z_score_reference_card.dart
```

La API puede ser simple:

``` dart
class ZScoreReferenceCard extends StatelessWidget {
  const ZScoreReferenceCard({
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    // ...
  }
}
```

No necesita recibir valores del paciente porque la leyenda es estática.

------------------------------------------------------------------------

# 9. Widget recomendado para el botón

Crear un componente independiente:

``` text
NewMeasurementButton
```

Ubicación sugerida:

``` text
lib/
└── features/
    └── results/
        └── presentation/
            └── widgets/
                └── new_measurement_button.dart
```

Puede recibir un callback:

``` dart
class NewMeasurementButton extends StatelessWidget {
  const NewMeasurementButton({
    required this.onPressed,
    super.key,
  });

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    // ...
  }
}
```

Esto mantiene el widget desacoplado de la navegación.

------------------------------------------------------------------------

# 10. Integración en RESULTADOS

Dentro del layout existente de resultados, ubicar los widgets
inmediatamente después de la gráfica:

``` dart
GrowthChart(
  // configuración actual
),

const SizedBox(height: 16),

const ZScoreReferenceCard(),

const SizedBox(height: 12),

NewMeasurementButton(
  onPressed: () {
    // navegación al flujo de nueva medición
  },
),
```

Si la pantalla utiliza `ListView`, `SingleChildScrollView` o
`CustomScrollView`, mantener el mismo sistema de scroll.

No crear un segundo scroll anidado.

------------------------------------------------------------------------

# 11. Bottom Navigation

No modificar la navegación inferior existente.

Debe continuar mostrando:

``` text
MEDIR        RESULTADOS        HISTORIAL
```

La pantalla `RESULTADOS` debe seguir siendo la pestaña activa.

El botón `Nueva medición` es una acción contextual de la pantalla y **no
reemplaza** la pestaña `MEDIR`.

------------------------------------------------------------------------

# 12. Responsive

La implementación debe funcionar correctamente en:

- teléfonos pequeños;
- teléfonos estándar;
- teléfonos grandes.

Evitar anchos fijos para la card y los segmentos.

Usar:

``` dart
Expanded
```

para los cinco rangos.

No utilizar:

``` dart
SizedBox(width: 70)
```

para cada segmento.

El contenido debe adaptarse al ancho disponible.

------------------------------------------------------------------------

# 13. Resultado visual esperado

La parte inferior de la pantalla debe aproximarse a:

``` text
┌─────────────────────────────────────────┐
│                                         │
│           GRÁFICA OMS                   │
│                                         │
│                                         │
└─────────────────────────────────────────┘

┌─────────────────────────────────────────┐
│ REFERENCIA Z-SCORE OMS                  │
│                                         │
│ < -2 │ -2 a -1 │ -1 a +1 │ +1 a +2 │>+2│
│ Bajo │ Vigilar │  Normal │ Vigilar │Alto│
└─────────────────────────────────────────┘

┌─────────────────────────────────────────┐
│             ← Nueva medición            │
└─────────────────────────────────────────┘

───────────────────────────────────────────
       +          ●          ☰
      MEDIR     RESULTADOS   HISTORIAL
```

------------------------------------------------------------------------

# 14. Criterios de aceptación

## Referencia

- [ ] La card aparece inmediatamente debajo de la gráfica.
- [ ] El título es `REFERENCIA Z-SCORE OMS`.
- [ ] Existen exactamente cinco rangos.
- [ ] Los rangos son `< -2`, `-2 a -1`, `-1 a +1`, `+1 a +2`, `> +2`.
- [ ] Cada rango tiene su descripción correspondiente.
- [ ] Los colores diferencian claramente Bajo, Vigilar y Normal.
- [ ] La card no es interactiva.
- [ ] Los cinco segmentos se adaptan al ancho disponible.

## Nueva medición

- [ ] El botón aparece debajo de la card.
- [ ] El texto es `← Nueva medición`.
- [ ] Tiene borde y fondo claro, sin sombra.
- [ ] Ocupa todo el ancho disponible.
- [ ] Tiene aproximadamente `48 px` de alto.
- [ ] Al pulsarlo lleva al flujo de nueva medición.
- [ ] No elimina registros del historial.
- [ ] No rompe el estado de la bottom navigation.

## Integración

- [ ] La gráfica OMS existente no se modifica funcionalmente.
- [ ] No se duplican los cálculos de Z-Score.
- [ ] No se crean scrolls anidados.
- [ ] La pantalla mantiene el comportamiento responsive.
- [ ] Los widgets nuevos quedan separados en archivos propios.
