> [!WARNING]
> **Historical document — not maintained.** This is the original implementation
> brief, kept for context only. It was implemented and later departed from;
> where it disagrees with the code, `AGENTS.md`, `DESIGN.md` or `MEMORY.md`, those
> win. Written in Spanish before the English-only rule; it is not translated.

# Implementación — Cartas de métricas principales

## Objetivo

Modificar la sección de métricas principales de `RESULTADOS` para mostrar las cuatro métricas antropométricas principales en **una única fila horizontal**:

1. PESO / EDAD
2. TALLA / EDAD
3. P. CEF. / EDAD
4. IMC / EDAD

El objetivo es aprovechar el ancho disponible de la pantalla y permitir que el pediatra pueda comparar rápidamente los cuatro indicadores.

---

## 1. Estructura general

Las cuatro cartas deben distribuirse horizontalmente:

```text
┌──────────────┐ ┌──────────────┐ ┌──────────────┐ ┌──────────────┐
│ PESO / EDAD  │ │ TALLA / EDAD │ │ P.CEF. / EDAD│ │ IMC / EDAD   │
│              │ │              │ │              │ │              │
│   12.4 kg    │ │   86.5 cm    │ │   47.2 cm    │ │ 16.6 kg/m²   │
│              │ │              │ │              │ │              │
│ P65  Z +0.39 │ │ P42  Z -0.20 │ │ P58  Z +0.20 │ │ P71  Z +0.55 │
│ ● Normal     │ │ ● Normal     │ │ ● Normal     │ │ ● Normal     │
└──────────────┘ └──────────────┘ └──────────────┘ └──────────────┘
```

En Flutter utilizar:

```dart
Row(
  children: [
    Expanded(child: MetricCard(...)),
    SizedBox(width: 12),
    Expanded(child: MetricCard(...)),
    SizedBox(width: 12),
    Expanded(child: MetricCard(...)),
    SizedBox(width: 12),
    Expanded(child: MetricCard(...)),
  ],
)
```

No utilizar cuatro anchos fijos. Las cartas deben utilizar `Expanded` para aprovechar dinámicamente el ancho disponible.

---

# 2. Información de cada carta

Cada carta debe contener únicamente cuatro niveles de información.

### Nivel 1 — Nombre del indicador

Ejemplos:

```text
PESO / EDAD
TALLA / EDAD
P. CEF. / EDAD
IMC / EDAD
```

Debe funcionar como encabezado de la carta.

---

### Nivel 2 — Valor medido

Debe ser el elemento visualmente más importante.

Ejemplos:

```text
12.4 kg
86.5 cm
47.2 cm
16.6 kg/m²
```

El valor debe mostrarse con la precisión apropiada para cada medición.

No mostrar unidades separadas del valor.

Correcto:

```text
12.4 kg
```

No:

```text
12.4
kg
```

---

### Nivel 3 — Percentil y Z-score

Mostrar ambos valores en una misma línea:

```text
P65    Z +0.39
```

Ejemplo:

```text
P42    Z -0.20
```

El percentil debe mostrarse como:

```text
P65
```

y no:

```text
Percentil 65
```

para mantener la carta compacta.

El Z-score debe mostrar siempre el signo cuando sea positivo:

```text
Z +0.39
Z -0.20
Z  0.00
```

---

### Nivel 4 — Interpretación

Mostrar una interpretación breve:

```text
● Normal
```

La clasificación debe utilizar el resultado correspondiente al indicador y no una clasificación genérica aplicada indiscriminadamente a todas las métricas.

---

# 3. Jerarquía tipográfica

La jerarquía recomendada es:

```text
Indicador
    ↓
Valor
    ↓
Percentil + Z-score
    ↓
Interpretación
```

El valor medido debe tener el mayor tamaño de fuente.

### Indicador

```text
fontSize: 12
fontWeight: FontWeight.w600
```

Ejemplo:

```text
PESO / EDAD
```

---

### Valor

```text
fontSize: 24
fontWeight: FontWeight.w700
```

Ejemplo:

```text
12.4 kg
```

El valor debe ser el elemento principal de la carta.

---

### Percentil / Z-score

```text
fontSize: 13
fontWeight: FontWeight.w500
```

Ejemplo:

```text
P65    Z +0.39
```

---

### Interpretación

```text
fontSize: 12
fontWeight: FontWeight.w600
```

Ejemplo:

```text
● Normal
```

---

# 4. Modelo de datos

La carta no debe conocer cómo se calculan los resultados.

Debe recibir un modelo ya calculado.

Ejemplo:

```dart
class MetricCardData {
  final String title;
  final String value;
  final String percentile;
  final String zScore;
  final String interpretation;

  const MetricCardData({
    required this.title,
    required this.value,
    required this.percentile,
    required this.zScore,
    required this.interpretation,
  });
}
```

Ejemplo de datos:

```dart
const MetricCardData(
  title: 'PESO / EDAD',
  value: '12.4 kg',
  percentile: 'P65',
  zScore: '+0.39',
  interpretation: 'Normal',
)
```

La UI únicamente debe representar estos datos.

---

# 5. Componente reutilizable

Crear un componente único:

```dart
MetricCard
```

No crear cuatro widgets independientes como:

```text
WeightCard
HeightCard
HeadCircumferenceCard
BmiCard
```

Las cuatro cartas tienen la misma estructura visual.

La diferencia debe estar únicamente en los datos.

Ejemplo:

```dart
class MetricCard extends StatelessWidget {
  final MetricCardData data;

  const MetricCard({
    super.key,
    required this.data,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(data.title),

            const SizedBox(height: 8),

            Text(data.value),

            const SizedBox(height: 8),

            Row(
              children: [
                Text(data.percentile),
                const SizedBox(width: 12),
                Text('Z ${data.zScore}'),
              ],
            ),

            const SizedBox(height: 8),

            Text('● ${data.interpretation}'),
          ],
        ),
      ),
    );
  }
}
```

Los estilos definitivos deben utilizar los tokens/estilos existentes del proyecto en lugar de introducir valores arbitrarios.

---

# 6. Espaciado interno

Mantener una separación vertical pequeña para que la carta no consuma demasiado espacio.

Referencia:

```text
Padding externo:       16 px
Indicador → valor:      8 px
Valor → estadísticas:   8 px
Estadísticas → estado:  8 px
```

La carta debe sentirse compacta.

No agregar grandes espacios verticales entre los elementos.

---

# 7. Distribución horizontal

La sección debe utilizar todo el ancho disponible.

Estructura:

```dart
Row(
  crossAxisAlignment: CrossAxisAlignment.stretch,
  children: [
    Expanded(
      child: MetricCard(...),
    ),
    const SizedBox(width: 12),
    Expanded(
      child: MetricCard(...),
    ),
    const SizedBox(width: 12),
    Expanded(
      child: MetricCard(...),
    ),
    const SizedBox(width: 12),
    Expanded(
      child: MetricCard(...),
    ),
  ],
)
```

Esto garantiza que:

```text
Carta 1 = 25%
Carta 2 = 25%
Carta 3 = 25%
Carta 4 = 25%
```

aproximadamente, descontando los espacios entre cartas.

---

# 8. Orden de las métricas

El orden debe ser fijo:

```text
1. PESO / EDAD
2. TALLA / EDAD
3. P. CEF. / EDAD
4. IMC / EDAD
```

No ordenar las métricas dinámicamente por resultado, percentil o estado.

La posición consistente facilita que el pediatra identifique rápidamente cada indicador.

---

# 9. Contenido de ejemplo

Para validar visualmente la implementación utilizar inicialmente:

```dart
final metrics = [
  MetricCardData(
    title: 'PESO / EDAD',
    value: '12.4 kg',
    percentile: 'P65',
    zScore: '+0.39',
    interpretation: 'Normal',
  ),
  MetricCardData(
    title: 'TALLA / EDAD',
    value: '86.5 cm',
    percentile: 'P42',
    zScore: '-0.20',
    interpretation: 'Normal',
  ),
  MetricCardData(
    title: 'P. CEF. / EDAD',
    value: '47.2 cm',
    percentile: 'P58',
    zScore: '+0.20',
    interpretation: 'Normal',
  ),
  MetricCardData(
    title: 'IMC / EDAD',
    value: '16.6 kg/m²',
    percentile: 'P71',
    zScore: '+0.55',
    interpretation: 'Normal',
  ),
];
```

---

# 10. Datos que NO deben mostrarse en la carta

No incluir:

- Edad del paciente.
- Sexo.
- Fecha de medición.
- Referencia OMS.
- Límites P3/P97.
- Límites P15/P85.
- Valores LMS.
- Valores mínimo/máximo.
- Información técnica del cálculo.
- Descripción extensa de la interpretación.

Estos datos pertenecen al contexto general de RESULTADOS o a las gráficas.

---

# 11. Relación con las gráficas

Las cartas deben funcionar como un **resumen rápido** de las gráficas que aparecen posteriormente.

La relación debe ser:

```text
┌─────────────────────────────────────────────────────────────┐
│                    MÉTRICAS PRINCIPALES                     │
│                                                             │
│  Peso/Edad   Talla/Edad   P.Cef./Edad   IMC/Edad            │
│  12.4 kg     86.5 cm      47.2 cm       16.6 kg/m²         │
│  P65 Z+0.39   P42 Z-0.20   P58 Z+0.20     P71 Z+0.55        │
└─────────────────────────────────────────────────────────────┘

                         ↓

┌─────────────────────────────────────────────────────────────┐
│                       GRÁFICAS                              │
│                                                             │
│                 Evolución / posición OMS                    │
│                                                             │
└─────────────────────────────────────────────────────────────┘
```

La carta responde rápidamente:

> "¿Dónde está el paciente?"

La gráfica responde:

> "¿Cómo ha evolucionado y cómo se compara con la referencia?"

---

# 12. Responsive

En el layout principal de escritorio/tablet, las cuatro cartas deben permanecer en una sola fila.

No implementar inicialmente un `Wrap` que lleve automáticamente las cartas a varias filas.

El objetivo de esta modificación es precisamente conseguir:

```text
[ Peso ] [ Talla ] [ P. Cef. ] [ IMC ]
```

en una única línea.

Si posteriormente se requiere soporte para pantallas extremadamente estrechas, implementar un breakpoint específico para móvil, pero no alterar el comportamiento del layout principal.

---

# 13. Criterios de aceptación

La implementación se considera correcta cuando:

- [ ] Las cuatro métricas aparecen en una sola fila.
- [ ] Las cuatro cartas tienen el mismo ancho.
- [ ] Las cartas ocupan todo el ancho disponible.
- [ ] Existe separación uniforme entre cartas.
- [ ] El nombre del indicador es claramente identificable.
- [ ] El valor medido es el elemento visual principal.
- [ ] El percentil y Z-score aparecen en una misma línea.
- [ ] La interpretación aparece debajo de percentil/Z-score.
- [ ] Las cuatro cartas utilizan el mismo componente `MetricCard`.
- [ ] No se repite información que ya aparece en el header de RESULTADOS.
- [ ] No se muestran datos técnicos innecesarios.
- [ ] Los datos de cálculo provienen del modelo de resultados existente.
- [ ] Las cartas funcionan correctamente con valores positivos, negativos y cero en Z-score.
- [ ] Las unidades se muestran correctamente para cada indicador.
- [ ] La estructura visual mantiene coherencia con las gráficas de resultados.