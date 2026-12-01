> [!WARNING]
> **Historical document — not maintained.** This is the original implementation
> brief, kept for context only. It was implemented and later departed from;
> where it disagrees with the code, `AGENTS.md`, `DESIGN.md` or `MEMORY.md`, those
> win. Written in Spanish before the English-only rule; it is not translated.

# Trabajo pendiente — Cálculos y data OMS para MVP

## Objetivo

Completar la capa de datos y cálculos antropométricos basada en los estándares de crecimiento de la OMS, de forma que GrowthMD pueda:

- Resolver correctamente las referencias OMS.
- Calcular Z-score y percentiles.
- Calcular todos los indicadores definidos para el MVP.
- Calcular velocidad de crecimiento.
- Procesar el historial de mediciones.
- Generar los datos necesarios para las gráficas de crecimiento.
- Validar los resultados contra referencias conocidas de la OMS.

---

# 1. Data OMS

## 1.1 Completar y validar `who_standards.json`

- [ ] Verificar que el archivo contenga todos los indicadores requeridos.
- [ ] Verificar datos para ambos sexos.
- [ ] Verificar rangos completos.
- [ ] Verificar unidades.
- [ ] Verificar que no existan posiciones faltantes.
- [ ] Verificar que cada registro contenga `L`, `M` y `S`.
- [ ] Validar que los valores sean numéricamente válidos.
- [ ] Crear un script de validación automática de integridad.

## 1.2 Indicadores 0–24 meses

- [ ] `weightForAge`
- [ ] `lengthForAge`
- [ ] `weightForLength`
- [ ] `bmiForAge`
- [ ] `headCircumferenceForAge`
- [ ] `armCircumferenceForAge`
- [ ] `tricepsSkinfoldForAge`
- [ ] `subscapularSkinfoldForAge`

## 1.3 Indicadores 24–60 meses

- [ ] `weightForAge`
- [ ] `heightForAge`
- [ ] `weightForHeight`
- [ ] `bmiForAge`
- [ ] `headCircumferenceForAge`
- [ ] `armCircumferenceForAge`
- [ ] `tricepsSkinfoldForAge`
- [ ] `subscapularSkinfoldForAge`

---

# 2. `WhoStandardDataSource`

Completar la implementación de la fuente de datos que encapsula el formato físico del JSON.

- [ ] Cargar `who_standards.json`.
- [ ] Parsear el JSON.
- [ ] Validar estructura durante la carga.
- [ ] Convertir registros JSON a modelos de data.
- [ ] Ocultar el formato JSON al resto de la aplicación.
- [ ] Cachear los estándares en memoria cuando corresponda.
- [ ] Definir comportamiento ante JSON inválido.
- [ ] Definir comportamiento ante datos inexistentes.

La capa superior no debe depender directamente de la estructura del JSON.

---

# 3. `WhoStandardRepository`

Completar el repositorio de estándares OMS.

- [ ] Resolver por `GrowthIndicator`.
- [ ] Resolver por `Sex`.
- [ ] Resolver referencias basadas en edad.
- [ ] Resolver referencias basadas en longitud.
- [ ] Resolver referencias basadas en altura.
- [ ] Convertir modelos de data a entidades de dominio.
- [ ] Mantener `WhoLms` como representación de dominio.
- [ ] Definir errores de dominio para referencias inexistentes.

---

# 4. `WhoStandardResolver`

Implementar la lógica encargada de encontrar el estándar OMS correspondiente a una medición.

## 4.1 Indicadores basados en edad

Resolver utilizando la edad exacta representada por `Age.days`.

- [ ] `weightForAge`
- [ ] `lengthForAge`
- [ ] `heightForAge`
- [ ] `bmiForAge`
- [ ] `headCircumferenceForAge`
- [ ] `armCircumferenceForAge`
- [ ] `tricepsSkinfoldForAge`
- [ ] `subscapularSkinfoldForAge`

## 4.2 Indicadores basados en longitud

- [ ] Resolver `weightForLength`.
- [ ] Validar rango permitido.
- [ ] Resolver correctamente entre puntos de referencia.
- [ ] Definir interpolación si corresponde.

## 4.3 Indicadores basados en altura

- [ ] Resolver `weightForHeight`.
- [ ] Validar rango permitido.
- [ ] Resolver correctamente entre puntos de referencia.
- [ ] Definir interpolación si corresponde.

## 4.4 Límites

- [ ] Definir comportamiento por debajo del rango OMS.
- [ ] Definir comportamiento por encima del rango OMS.
- [ ] Evitar extrapolaciones no respaldadas por los estándares.
- [ ] Crear errores específicos para referencias fuera de rango.

## 4.5 Tests

- [ ] Edad exacta en un punto OMS.
- [ ] Edad entre dos puntos OMS.
- [ ] Longitud exacta.
- [ ] Longitud entre dos puntos OMS.
- [ ] Altura exacta.
- [ ] Altura entre dos puntos OMS.
- [ ] Límite inferior.
- [ ] Límite superior.
- [ ] Fuera de rango.

---

# 5. `LMSCalculator`

Completar y validar el cálculo estadístico basado en LMS.

## Fórmula

Para `L != 0`:

```text
Z = (((X / M)^L) - 1) / (L × S)
```

Para `L = 0`:

```text
Z = ln(X / M) / S
```

## Tareas

- [ ] Implementar `calculateZScore()`.
- [ ] Validar `L == 0`.
- [ ] Validar valores de entrada.
- [ ] Manejar valores no positivos cuando corresponda.
- [ ] Crear tests matemáticos.
- [ ] Comparar resultados contra valores conocidos.

---

# 6. `PercentileCalculator`

Convertir Z-score a percentil.

- [ ] Implementar `fromZScore()`.
- [ ] Implementar/validar CDF de distribución normal.
- [ ] Validar aproximación de `erf`.
- [ ] Validar percentiles extremos.
- [ ] Crear tests.

Casos mínimos:

- [ ] `Z = 0` → aproximadamente P50.
- [ ] Z-score positivo.
- [ ] Z-score negativo.
- [ ] Valores extremos positivos.
- [ ] Valores extremos negativos.

---

# 7. `GrowthCalculator`

Crear la capa de dominio que orqueste todo el proceso.

Flujo:

```text
Measurement
    ↓
GrowthIndicator
    ↓
WhoStandardResolver
    ↓
WhoLms
    ↓
LMSCalculator
    ↓
PercentileCalculator
    ↓
GrowthResult
```

## Tareas

- [ ] Definir contrato de `GrowthCalculator`.
- [ ] Recibir medición.
- [ ] Recibir indicador.
- [ ] Resolver estándar OMS.
- [ ] Calcular Z-score.
- [ ] Calcular percentil.
- [ ] Retornar `GrowthResult`.
- [ ] Definir errores de cálculo.
- [ ] Crear tests unitarios.

---

# 8. Implementar indicadores de crecimiento

Implementar y probar cada indicador individual.

## Peso

- [ ] `weightForAge`
- [ ] `weightForLength`
- [ ] `weightForHeight`

## Longitud / altura

- [ ] `lengthForAge`
- [ ] `heightForAge`

## BMI

- [ ] `bmiForAge`

## Perímetros

- [ ] `headCircumferenceForAge`
- [ ] `armCircumferenceForAge`

## Pliegues

- [ ] `tricepsSkinfoldForAge`
- [ ] `subscapularSkinfoldForAge`

Cada indicador debe producir:

```dart
GrowthResult(
  percentile: ...,
  zScore: ...,
)
```

---

# 9. Integración de BMI

Completar la integración de `BmiCalculator`.

## Tareas

- [ ] Calcular BMI a partir de peso + longitud/altura.
- [ ] Determinar cuándo utilizar longitud.
- [ ] Determinar cuándo utilizar altura.
- [ ] Resolver `bmiForAge`.
- [ ] Obtener `WhoLms`.
- [ ] Calcular Z-score.
- [ ] Calcular percentil.
- [ ] Crear tests.

---

# 10. Velocidad de crecimiento

Completar `GrowthVelocityCalculator`.

## Cálculo

```text
velocity =
    (endValue - startValue)
    -----------------------
       endAge - startAge
    × 365.25
```

## Tipos

- [ ] Peso.
- [ ] Longitud/altura.
- [ ] Perímetro cefálico.

## Tareas

- [ ] Implementar `calculatePerYear()`.
- [ ] Validar que la edad final sea mayor que la inicial.
- [ ] Validar valores de entrada.
- [ ] Validar unidades.
- [ ] Crear `GrowthVelocityResult`.
- [ ] Crear tests.

## Percentil de velocidad

Antes de implementarlo:

- [ ] Identificar las referencias estadísticas específicas para velocidad de crecimiento.
- [ ] Verificar si dichas referencias forman parte de los estándares OMS utilizados.
- [ ] Definir cómo se obtiene el percentil de velocidad.
- [ ] No reutilizar automáticamente las tablas LMS normales para calcularlo.

---

# 11. Resultado agregado de una consulta

Una consulta puede contener múltiples mediciones y, por tanto, múltiples indicadores.

Ejemplo:

```text
Patient
    ↓
Measurement
    ├── Weight
    ├── Length / Height
    ├── Head circumference
    ├── Arm circumference
    ├── Triceps skinfold
    └── Subscapular skinfold
            ↓
      GrowthCalculator
            ↓
      GrowthResults
```

## Tareas

- [ ] Definir entidad/DTO para resultados múltiples.
- [ ] Ejecutar solamente indicadores cuyos datos estén disponibles.
- [ ] No invalidar toda la consulta por ausencia de una medición opcional.
- [ ] Mantener cada resultado asociado a su indicador.
- [ ] Crear tests para diferentes combinaciones de mediciones.

Resultado esperado:

```text
GrowthResults
├── weightForAge
├── lengthForAge
├── weightForLength
├── bmiForAge
├── headCircumferenceForAge
├── armCircumferenceForAge
├── tricepsSkinfoldForAge
└── subscapularSkinfoldForAge
```

---

# 12. Historial de crecimiento

Preparar los resultados para representar la evolución del paciente.

## `GrowthPoint`

Definir una estructura que represente un punto de crecimiento:

```text
GrowthPoint
├── age
├── measurement
├── zScore
├── percentile
└── date
```

## Tareas

- [ ] Definir `GrowthPoint`.
- [ ] Transformar mediciones históricas en puntos.
- [ ] Calcular resultados para cada medición.
- [ ] Ordenar cronológicamente.
- [ ] Agrupar por indicador.
- [ ] Manejar mediciones incompletas.

---

# 13. Curvas OMS

Preparar los datos necesarios para las gráficas.

## Tareas

- [ ] Definir percentiles visibles.
- [ ] Generar puntos de las curvas OMS.
- [ ] Generar curvas a partir de LMS.
- [ ] Resolver curvas por edad.
- [ ] Resolver curvas por longitud.
- [ ] Resolver curvas por altura.
- [ ] Mantener separada la lógica de cálculo de la lógica de presentación.
- [ ] Crear tests de generación de curvas.

Ejemplo conceptual:

```text
P97 ─────────────────────
P85 ─────────────────────
P50 ───────────●─────────
P15 ─────────────────────
P03 ─────────────────────
              ↑
          paciente
```

---

# 14. Validación contra referencias OMS

Esta fase es obligatoria antes de considerar terminados los cálculos.

## Casos de prueba

- [ ] Peso para edad.
- [ ] Longitud para edad.
- [ ] Altura para edad.
- [ ] Peso para longitud.
- [ ] Peso para altura.
- [ ] BMI para edad.
- [ ] Perímetro cefálico para edad.
- [ ] Circunferencia del brazo para edad.
- [ ] Pliegue tricipital para edad.
- [ ] Pliegue subescapular para edad.

## Validar

- [ ] Z-score.
- [ ] Percentil.
- [ ] Resolución del LMS.
- [ ] Límites de edad.
- [ ] Límites de longitud.
- [ ] Límites de altura.
- [ ] Ambos sexos.
- [ ] Diferentes edades.

Crear una batería reproducible:

```text
Input
  ↓
GrowthMD
  ↓
Expected WHO result
  ↓
Comparison
  ↓
PASS / FAIL
```

---

# 15. Tests de integración

Una vez terminados los componentes individuales:

- [ ] DataSource → Repository.
- [ ] Repository → Resolver.
- [ ] Resolver → LMSCalculator.
- [ ] LMSCalculator → PercentileCalculator.
- [ ] GrowthCalculator → GrowthResult.
- [ ] GrowthCalculator → múltiples indicadores.
- [ ] Historial → GrowthPoints.
- [ ] LMS → curvas OMS.

---

# 16. Criterios de finalización del MVP

La fase de cálculos se considera terminada cuando:

- [ ] La data OMS requerida está completa.
- [ ] `who_standards.json` pasa las validaciones de integridad.
- [ ] `WhoStandardDataSource` funciona correctamente.
- [ ] `WhoStandardRepository` está implementado.
- [ ] `WhoStandardResolver` resuelve correctamente las referencias.
- [ ] `LMSCalculator` está validado.
- [ ] `PercentileCalculator` está validado.
- [ ] `GrowthCalculator` está implementado.
- [ ] Todos los indicadores del MVP funcionan.
- [ ] BMI está integrado.
- [ ] Velocidad de crecimiento está implementada.
- [ ] El manejo de rangos está definido.
- [ ] Existen tests unitarios.
- [ ] Existen tests de integración.
- [ ] Los resultados han sido contrastados con referencias OMS.
- [ ] Se pueden generar `GrowthPoint`.
- [ ] Se pueden generar los datos para las curvas OMS.
- [ ] Los resultados están listos para ser consumidos por la UI.

---

# Orden de ejecución

La implementación recomendada es:

```text
1. WHO JSON
      ↓
2. WhoStandardDataSource
      ↓
3. WhoStandardRepository
      ↓
4. WhoStandardResolver
      ↓
5. LMSCalculator
      ↓
6. PercentileCalculator
      ↓
7. GrowthCalculator
      ↓
8. BMI integration
      ↓
9. Growth indicators
      ↓
10. Growth velocity
      ↓
11. Validation against WHO
      ↓
12. GrowthPoints
      ↓
13. WHO curves
      ↓
14. UI / charts
```

## Prioridad inmediata

La siguiente tarea técnica es:

> **Finalizar `WhoStandardResolver`.**

La resolución correcta del estándar OMS es la dependencia principal de los cálculos posteriores. El resto de los componentes puede estar matemáticamente correcto, pero utilizaría una referencia incorrecta si el resolver no determina correctamente el LMS correspondiente a edad, longitud o altura.
