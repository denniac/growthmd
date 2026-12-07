# GrowthMD — Business Requirements Document (BRD)

- **Estado:** Borrador
- **Autor:** Denilson Anachury
- **Última actualización:** 2026-12-07
- **Alcance de este documento:** Necesidad de negocio, objetivos, público, requerimientos de negocio, reglas de negocio, alcance y modelo comercial. No describe implementación técnica.

## 1. Contexto del negocio

Una herramienta profesional de consulta pediátrica centrada específicamente en crecimiento, que funciona offline, mantiene el historial longitudinal del paciente y convierte las mediciones en resultados OMS inmediatamente durante la consulta.

### 1.1 Problema

No existe una herramienta ágil que les permita a los profesionales en pediatría registrar, en tiempo real y **sin conexión a internet**, el estado de las mediciones del niño durante la consulta. Las alternativas actuales son insuficientes:

- El papel se degrada, puede quedarse en la casa o perderse, además de que no es legible para todos.
- Anotar a mano, en un tablero o simplemente memorizar no es una solución 100% confiable: los datos pueden olvidarse o borrarse.

### 1.2 Objetivo del negocio

Ofrecer a los profesionales en pediatría una herramienta ágil y **offline-first** para registrar, consultar y compartir las mediciones de crecimiento de sus pacientes, sin pérdida de información, y convertirla en un negocio sostenible mediante un modelo de suscripción.

El producto se enfoca específicamente en el seguimiento del crecimiento pediátrico y no pretende reemplazar una historia clínica completa.

### 1.3 Stakeholders

| Stakeholder | Rol | Interés |
| --- | --- | --- |
| Profesional en pediatría | Usuario principal | Registrar y consultar mediciones durante la cita, sin conexión |
| Padres / cuidadores | Receptores de la información | Recibir resultados e historial del crecimiento del niño |
| Dueño del proyecto | Financiador / desarrollador | Iniciativa personal; monetizar vía suscripciones |
| Organización Mundial de la Salud (OMS) | Proveedor de datos | Sus estándares de crecimiento son la base del cálculo |
| Tiendas de aplicaciones (Google Play / App Store) | Canal de distribución | Distribución y cobro de suscripciones |

### 1.4 Requerimientos de negocio

| ID | Requerimiento |
| --- | --- |
| BR-001 | El profesional debe poder registrar las mediciones del niño durante la cita sin conexión a internet y sin pérdida de información. |
| BR-002 | El sistema debe calcular percentiles y puntuaciones z según los estándares de la OMS directamente en el dispositivo del profesional. |
| BR-003 | El sistema debe permitir consultar las métricas de crecimiento definidas por la OMS que formen parte del plan contratado. |
| BR-004 | El profesional debe poder compartir los resultados de un cálculo con los padres mediante QR y otros medios disponibles en el dispositivo. |
| BR-005 | El sistema debe mantener un historial de mediciones por niño y permitir compartir el historial completo de un paciente según el plan contratado. |
| BR-006 | El negocio debe monetizarse mediante planes de suscripción diferenciados por nivel de funcionalidad. |
| BR-007 | Las funcionalidades esenciales de registro, cálculo, consulta y generación de resultados deben funcionar sin conexión a internet. |
| BR-008 | El profesional debe poder recuperar su información en otro dispositivo iniciando sesión con la misma cuenta, de acuerdo con las capacidades del plan contratado. |

> Los usuarios finales del sistema son los profesionales; los padres reciben la información, no interactúan con la herramienta.

### 1.5 Métricas de éxito

- Porcentaje de consultas completadas correctamente sin conexión.
- Tiempo promedio para registrar una medición durante la consulta: **menos de 1 minuto**.
- Cero pérdidas de información registrada localmente.
- Conversión de usuarios gratuitos/trial a planes de pago.
- Retención y renovación de suscripciones.
- Adopción del uso compartido de resultados entre profesionales y padres.

### 1.6 Restricciones

| ID | Restricción |
| --- | --- |
| C-001 | El uso principal ocurre sin conexión: toda la funcionalidad crítica de registro, cálculo y consulta debe operar localmente. |
| C-002 | El dispositivo principal es un celular y el espacio disponible es limitado. |
| C-003 | Internet es necesario únicamente para instalación, registro/configuración inicial y servicios que explícitamente dependan de la nube, como suscripciones, backups o sincronización. |
| C-004 | Los datos de estándares provienen de la OMS y tienen restricciones de licencia (ver `assets/data/WHO_ATTRIBUTION.md`). |
| C-005 | La distribución y el cobro pasan por las tiendas de aplicaciones (Google Play / App Store). |
| C-006 | La información de pacientes debe protegerse adecuadamente, especialmente cuando sea almacenada o respaldada fuera del dispositivo. |

## 2. Alcance

### 2.1 En alcance

- Aplicación móvil (Android / iOS) orientada a profesionales en pediatría.
- Registro y consulta de pacientes y sus mediciones.
- Registro de mediciones completamente offline.
- Cálculo de métricas, percentiles y puntuaciones z basados en estándares OMS en el dispositivo.
- Soporte del rango de edad pediátrico hasta 60 meses.
- Visualización del rango o referencia OMS utilizado para cada cálculo.
- Historial de mediciones por niño.
- Generación de resultados para compartir con padres.
- Generación de un PDF de solo lectura con los resultados.
- Compartir resultados mediante QR y otros medios disponibles en el dispositivo.
- Compartir el historial completo por niño según el plan contratado.
- Planes de suscripción y sus beneficios diferenciados (`Estándar` y `Premium (Complete)`).
- Sincronización manual de estándares OMS en Estándar.
- Sincronización automática de estándares OMS en Premium (Complete).
- Backups y restauración de información en Premium (Complete).

### 2.2 Fuera de alcance

- Producto para que los padres registren o editen información.
- Aplicación web/desktop orientada a pacientes.
- Reemplazo de una historia clínica completa.
- Velocidad de crecimiento como métrica estándar dentro del pipeline de datos OMS.

### 2.3 MVP

El MVP debe validar el valor principal del producto antes de incorporar capacidades comerciales y de infraestructura más avanzadas.

El flujo principal del MVP es:

> Paciente → medición → cálculo OMS → resultado → historial → PDF/compartir

El MVP debe permitir:

1. Registrar un paciente.
2. Registrar mediciones durante una consulta sin conexión.
3. Calcular las métricas OMS disponibles.
4. Mostrar los resultados al profesional.
5. Guardar las mediciones y resultados localmente.
6. Consultar el historial del paciente.
7. Generar un PDF de solo lectura.
8. Compartir el resultado mediante QR u otros medios disponibles en el dispositivo.

Las funciones de suscripción, backups, sincronización y recuperación multidispositivo se incorporan posteriormente sin modificar el núcleo offline del producto.

### 2.4 Supuestos

- El profesional es el único rol con acceso de escritura a los datos del paciente.
- Las mediciones del paciente se registran y almacenan localmente en el dispositivo. El profesional puede consultar el historial de mediciones disponible para el paciente durante una consulta.
- Los cálculos OMS requeridos por la aplicación se ejecutan localmente y no requieren conexión a internet.
- Los padres no necesitan instalar ni utilizar GrowthMD para recibir un resultado.
- El profesional tiene una cuenta de GrowthMD asociada a su suscripción.
- El historial de pacientes y sus mediciones puede sincronizarse y restaurarse en otro dispositivo de acuerdo con las capacidades del plan contratado.
- Los servicios de nube son complementarios al funcionamiento principal offline de la aplicación.

### 2.5 Dependencias

- Datos y estándares de la OMS.
- Google Play / App Store para distribución y suscripciones.
- Infraestructura de nube para cuentas, backups y sincronización cuando corresponda.
- Servicios necesarios para la operación de los planes de suscripción.

## 3. Modelo de suscripción

Los planes se organizan en **dos niveles de valor**:

- **Estándar:** núcleo offline completo de crecimiento pediátrico y productividad en consulta.
- **Premium (Complete):** continuidad en la nube, historial longitudinal compartible y capacidades antropométricas avanzadas.

Los precios, descuentos y la denominación comercial definitiva del nivel superior (`Premium` vs. `Complete`) son hipótesis comerciales iniciales y se validarán posteriormente con usuarios reales y datos de conversión. La clasificación detallada de métricas y capacidades entre ambos planes se define en `docs/PRD.md` §10.

### Plan Estándar — $39.900 COP/mes

**Propósito:** permitir el uso profesional diario del núcleo offline de GrowthMD sin fricciones artificiales.

- Soporte offline y cálculos OMS en el dispositivo (0–5 años).
- Métricas esenciales de crecimiento OMS (Peso/Edad, Longitud o Talla/Edad, Perímetro cefálico/Edad, Peso/Longitud o Peso/Talla, IMC/Edad) y curvas de referencia P3–P97.
- Historial local de mediciones por paciente.
- Compartir resultados individuales de solo lectura por código QR y PDF (u otros medios disponibles en el dispositivo).
- Perfil profesional local para atribución en reportes.
- Sincronización manual de los estándares de la OMS.
- Factura electrónica.
- Descuento por suscripción anual del 10%.

### Plan Premium (Complete) — $89.900 COP/mes

**Propósito:** ofrecer continuidad multidispositivo, respaldo en la nube, historial longitudinal compartible y capacidades antropométricas avanzadas.

- Todo lo incluido en Estándar.
- Métricas avanzadas de crecimiento OMS (Perímetro brazal/Edad, Pliegue tricipital/Edad, Pliegue subescapular/Edad) y velocidad de crecimiento absoluta.
- Análisis automático y configuración de métricas preferentes.
- Historial longitudinal completo por niño y opción de compartir el historial completo.
- Backups automáticos en la nube y restauración de información en otro dispositivo.
- Sincronización automática de los estándares de la OMS.
- Descuento por suscripción anual del 15%.
- Descuento por renovación del 10%.

| Capacidad | Estándar | Premium (Complete) |
| --- | --- | --- |
| Cálculos OMS offline (0–5 años) | Sí | Sí |
| Métricas esenciales + curvas P3–P97 | Sí | Sí |
| Métricas avanzadas (MUAC, pliegues) y velocidad | — | Sí |
| Historial local de mediciones | Sí | Sí |
| Compartir resultado individual (QR y PDF) | Sí | Sí |
| Compartir historial completo por niño | — | Sí |
| Análisis automático y métricas preferentes | — | Sí |
| Actualización de estándares OMS | Manual | Automática |
| Backups automáticos y restauración multidispositivo | — | Sí |
| Factura electrónica | Sí | Sí |

### 3.1 Principio de monetización

Consolidar los anteriores niveles Basic y Standard en un único plan **Estándar** elimina fricciones artificiales durante la consulta (como separar la exportación por QR de la exportación en PDF) y facilita la adopción completa del núcleo offline (opcionalmente acompañada de un periodo de prueba inicial en lugar de un tercer plan pago permanente).

La diferenciación comercial de **Premium (Complete)** se concentra en:

- continuidad de los datos y respaldo multidispositivo (backups automáticos y restauración);
- historial longitudinal completo y compartible por niño;
- sincronización automática de estándares;
- antropometría avanzada, análisis automático y métricas preferentes.

Los precios, la denominación comercial final (`Premium` vs. `Complete`) y la distribución de usuarios entre planes serán validados posteriormente mediante el comportamiento real de los usuarios.

## 4. Requisitos de entorno del usuario

- Un celular compatible con Google Play / App Store.
- Internet para descargar e instalar la aplicación y completar la configuración inicial.
- Espacio suficiente en el dispositivo para almacenar los registros locales.
- Cuenta de Google / Apple para la suscripción correspondiente.
- Cuenta de GrowthMD para identificar al profesional y asociar sus datos y suscripción.

Una vez configurada la aplicación, el profesional debe poder realizar las operaciones esenciales de GrowthMD sin conexión.

## 5. Reglas de negocio

### RN-001 — Registro offline

Una medición registrada durante una consulta debe conservarse localmente y permanecer disponible aunque el dispositivo no tenga conexión a internet.

### RN-002 — Cálculo local

Los cálculos de crecimiento deben poder realizarse directamente en el dispositivo sin depender de un servicio remoto.

### RN-003 — Identificación del paciente

Las mediciones y resultados deben estar asociados a un paciente identificado dentro de GrowthMD.

### RN-004 — Edad y referencia OMS

Los cálculos deben utilizar la referencia OMS correspondiente a la edad del paciente. Para pacientes de hasta 60 meses, el sistema debe indicar al profesional el rango o referencia utilizada.

### RN-005 — Longitud y talla

Para el rango de 0 a 24 meses se utilizará la referencia correspondiente a longitud; para 24 a 60 meses, la referencia correspondiente a talla, de acuerdo con los estándares aplicables.

### RN-006 — Historial

Cada medición registrada debe formar parte del historial correspondiente al paciente.

### RN-007 — Resultado compartido

Los resultados destinados a los padres deben poder generarse como información de solo lectura.

### RN-008 — PDF

El resultado compartido se generará en un PDF de solo lectura que contenga la información relevante del cálculo.

### RN-009 — Cuenta del profesional

La cuenta del profesional determina su acceso a las funcionalidades y servicios asociados al plan contratado.

### RN-010 — Cambio de dispositivo

Cuando un profesional inicia sesión en otro dispositivo, GrowthMD debe permitir recuperar la información disponible para su cuenta de acuerdo con las capacidades del plan contratado.

### RN-011 — Estándares OMS

Las actualizaciones de estándares deben originarse en una fuente controlada por el producto. La aplicación podrá recibir dichas actualizaciones según las capacidades del plan:

- Estándar: actualización manual.
- Premium (Complete): actualización automática.

La disponibilidad de una actualización de estándares no debe impedir el funcionamiento offline de la versión de estándares actualmente instalada.

### RN-012 — Padres

Los padres o cuidadores no tendrán acceso de escritura a la información almacenada en GrowthMD.

## 6. Compartición de resultados

El objetivo de la compartición es permitir que el profesional entregue al padre o cuidador una representación clara y de solo lectura del resultado obtenido durante la consulta.

El flujo conceptual es:

> Cálculo → generación de resultado → generación de PDF → QR/compartir → padre o cuidador

El documento compartido puede contener:

- Información básica del paciente.
- Fecha de la medición.
- Mediciones registradas.
- Métricas calculadas.
- Percentiles y puntuaciones z correspondientes.
- Referencia OMS utilizada.
- Información gráfica cuando corresponda.

## 7. Preguntas abiertas

Las decisiones que no sean necesarias para validar el núcleo del producto se mantienen fuera de esta versión del BRD y se resolverán durante la definición del PRD, diseño del producto y validación comercial.

Entre ellas:

- Validación comercial de la segmentación entre `Estándar` y `Premium (Complete)` (definida en `docs/PRD.md` §10) y definición del nombre comercial final del nivel superior (`Premium` vs. `Complete`).
- Definición de periodo de prueba inicial y reglas comerciales definitivas de precios, descuentos y renovaciones.
- Tratamiento definitivo de impuestos y costos de las tiendas.
- Detalles de recuperación de cuenta.
- Detalles de infraestructura de backups y sincronización.
- Definición final de los indicadores de éxito comerciales.
- Detalles del diseño y contenido visual del PDF.

## 8. Criterio de validación inicial

El producto debe demostrar, mediante un piloto con profesionales en pediatría, que el flujo principal puede realizarse de forma rápida y confiable durante una consulta:

> registrar paciente → registrar medición → calcular → consultar resultado → guardar → compartir

El objetivo operativo inicial es que el registro de una medición pueda completarse en **menos de 1 minuto** y que el flujo esencial no dependa de internet.
