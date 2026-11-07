# MEMORY.md

Progress log for GrowthMD: what each work item delivered, what is left, what to do
next. `AGENTS.md` holds the standing rules; this file holds the state. The original
WHO backlog (`Trabajo pendiente — Cálculos y data OMS para MVP.md`) is not
maintained.

## Rule

**This file never exceeds 100 lines.** When it would, collapse every `Done` item to
its one-line outcome in the table, drop its detail, and keep detail only for items
that are in progress or blocked. Losing the detail of finished work is correct;
losing the next action is not.

Verification before anything is recorded as done:

```bash
dart format lib test && flutter analyze && flutter test
```

## Snapshot

The offline percentile slice is shipped: a measurement whose demographics come
from the patient record produces WHO percentiles and z-scores, and the
professional is never asked for an age. RESULTADOS opens on a fixed teal patient
band (`ResultsPatientHeader`) carrying the name, sex and calendar age of the
committed round and the WHO coverage once, then the round's metrics as **one
horizontal row** of cards (W14): one `Expanded` per computed indicator inside a
`Row`, never wrapping, so a round is comparable across at a glance. A card is four
levels and nothing else — indicator, value with its unit, percentile beside the
z-score, interpretation — all of them a `FittedBox(scaleDown)`, because a clipped
number is a wrong number, inside one uniform 1px frame in the state colour. The
WHO median left the card for the chart that draws it as P50. Under the row, the results tab draws the real WHO reference curves
(W9): the P3/P15/P50/P85/P97 bands are read from the bundled standards month by
month, so the chart is the reference and not a decorative mockup. Under the
chart, a `ZScoreReferenceCard` (W15) prints the five z-score bands keyed to the
same `GrowthStatus` palette the cards read (`Bajo`/`Alto` = alert, `Vigilar` =
watch, `Normal` = normal, bounds from the enum thresholds), and a
`← Nueva medición` outline starts a fresh round for the same patient: it clears
the result and the form fields and hands the tab switch back to the shell.

The rounds are now kept on the device (W7): every successful calculation is
saved against a real patient, a free-text patient is registered on their first
round, and the history lists those saved rounds newest first (W8). Opening one
restores the stored result rather than re-scoring it, and the chart joins the
child's saved points into a trajectory once there is more than one. The two
load-bearing gaps for anything clinical after it: W4 resolves the nearest
published row instead of interpolating, and the status banding is still
symmetric. 364 tests pass, `dart format` and `flutter analyze` green.

## Work items

| W | Item | Status | Outcome / next step |
| --- | --- | --- | --- |
| W1 | WHO percentile slice (MEDIR → RESULTADOS) | Done | `GrowthCalculator`, `PatientProfile`/`GrowthPoint`/`GrowthResult`, typed WHO failures, navigation only on success, end-to-end test against the bundled asset. |
| W2 | Birth date instead of a typed age | Done | `PatientProfile.fromBirthDate` plus a `showDatePicker` bounded to the coverage; no age field, no stepper (PRD FR-007/008, §9.7, AC-016/017). |
| W3 | Metric card redesign, `DESIGN.md` | Done | The single reusable `GrowthResultCard` plus the `GrowthResultPresentation` mapper (clinical order, `P<1`, whole values without decimals) that keeps WHO arithmetic out of the card; its geometry and palette were rebuilt twice after, in W14. |
| W4 | Linear interpolation of `L`/`M`/`S` | Not started | `WhoStandardJsonDataSource._rowAt` still snaps to the nearest row. Replace it with a bracket-and-interpolate resolver, keep out-of-range typed, add exact/between/bound tests; resolve OQ-1 first. |
| W5 | Remaining WHO indicators | Not started | Arm circumference and both skinfolds: add the MEDIR inputs, then emit them. `weightForLength`/`weightForHeight` are blocked until recumbent vs standing is recorded. |
| W6 | Validation against WHO reference cases | Not started (gating) | Fix the OQ-4 tolerance, build a reproducible fixture table per indicator and both sexes, run it against the bundled asset. |
| W7 | Persistence of measurements and results | Done | `LocalStore` (`shared_preferences`) behind JSON adapters. `PatientLocalDeviceRepository` starts with an empty roster and persists patients with a local ID and NUIP; `MeasurementRepository` saves each round with its readings and full `GrowthResult`. Free-text patients are registered on first calculate, and a failed write surfaces as `persistenceError` without hiding the valid result. Verified with `dart format lib test`, `flutter analyze` and `flutter test`. |
| W8 | History and growth trajectory | Done | HISTORY lists `MeasurementRepository.getAll()` newest first joined to the roster, one `MeasurementHistoryCard` per round (date, exact age, readings, worst state), with a `Paciente <id>` fallback. Opening a row restores it through `MeasurementViewModel.openRecord` and switches to RESULTADOS. The chart draws the child's trajectory when `patientTrajectory` has more than one point; the builder counts it in both axes and does not duplicate the opened round. |
| W9 | WHO curves for the charts | Done | `GrowthCurveCalculator` reads the P3/P15/P50/P85/P97 bands month by month (the distribution inverted through the new `LMSCalculator.calculateValue` and `PercentileCalculator.zFromPercentile`), `GrowthChartViewModel` owns the load/selection/error and `GrowthChartSection` renders loading and failure instead of an empty graph. The chart drew **no lines** before: each band was the single committed `GrowthPoint`, and a one-spot series paints nothing. Both axes now follow the curve: X widens past an older child and thins its labels to keep their density, and Y is read off the bands plus the child's own point and rounded to the label interval, because charting the real bands exposed that the fixed 110 cm height ceiling cut the P97 (118.7 cm at 60 months) off the graph while still drawing it as if it ended there. Verified with `dart format` + `flutter analyze` + `flutter test` (329 green), including the published 12-month boy weight bands read from the real asset and the P50 agreeing with the scored round. The readout follows the same conventions: fl_chart's own tooltip can only paint text (it measures rows with a `TextPainter`, which cannot lay a mark out), so `GrowthChart` draws it — each row introduced by `GrowthChartMark`, the same descriptor (`GrowthChartConvention`) the bands, the legend and the dot are built from, so a mark cannot promise a line the graph does not draw. It hangs from the touched spot and is kept inside the chart. The child's own trajectory across rounds is still W8 (needs W7). |
| W10 | Read-only PDF and QR share | Not started | Persistence and history are no longer blocking; OQ-3 (PDF visual design) still is. |
| W11 | Integrity validator for the WHO asset | Not started | Fail loudly on a missing indicator/sex/position or a row without `L`/`M`/`S`; wire it into the regeneration step. |
| W12 | `app_shell_test` birth-date-picker coverage test | Done | The picker was never broken; the test asserted the wrong mechanism. `CalendarDatePicker` clamps at `firstDate`, so the extra taps are no-ops and the round computes at 59.7 months — verified by hammering the chevron 70 times and landing on the `firstDate` month, not one before. Rewritten to assert `profile.months <= PatientProfile.maxMonths`, which is the bound the sheet actually guarantees. |
| W13 | Results patient header, `DESIGN.md` | Done | `ResultsPatientHeader` replaces `CustomAppBar` on RESULTADOS only: a 138-tall teal band (safe-area inset included) with the committed `result.profile`'s name, sex and calendar age, and a `0–60 meses` WHO-coverage badge (text and style shared with `CustomAppBar`; the subtitle is `FUNDACIÓN SANTA FÉ - PEDIATRÍA` and the title `Percentiles OMS`). Twelve user-set decisions drove it: widget under `measurement/presentation/view/widgets/`, reference label = real coverage, no global status badge yet, `PatientProfile` keeps both an unchecked and a validating constructor, dead reference plumbing (`referenceSummary`/`referencePosition`/`referenceUnit`/`ageLabel`) deleted. Calendar age (`>24 meses` → `años meses y días`, else `meses días`, zero units dropped) exposed a real bug: `_addMonths` rebuilt a local date from a UTC birth date, so the age came out a day short — fixed by preserving the input's zone. A follow-up round made the band mirror `CustomAppBar` exactly: shared subtitle/title/badge styles, `FUNDACIÓN SANTA FÉ - PEDIATRÍA` over `Percentiles OMS` with the `0–60 meses` chip, 16px margins, the theme's `colorScheme.primary` fill, and the badge at the measured `(right 426, top 34)` inside the `AppBar`-equivalent `DefaultTextStyle`. Verified with 252 tests over `dart format` + `flutter analyze`, including one that compares the band's badge `Rect` against a real `CustomAppBar`. The patient card now wears that same translucent wash (`CustomAppBar.badgeFillColor`), and the tests tell the card and the chip apart by corner radius. |
| W14 | Horizontal row of compact metric cards, `DESIGN.md` | Done | `ResultsPage` lays the round out as one `Row` of `Expanded` cards, built from the collection the calculation produced (so an unmeasured indicator is simply absent) and ordered by `GrowthIndicator.clinicalOrder`; it never wraps and has no breakpoint, answering a narrow surface by scaling numbers down inside each level. `GrowthResultCard` is now four levels — indicator (12 w600), value with its unit attached in one `Text.rich` (24 w700), percentile beside the z-score on one line (13 w500, `P65`/`P<1`, thin spaces), and the interpretation as a 7px dot plus the word in sentence case — every one a `FittedBox(scaleDown)`, inside one uniform 1px frame (the 4px status bar went: one state in two voices, and it cost the value the room it needed); 145 tall, 17 radius, 16 padding, 8 between levels, 12 between cards. The WHO median left the card (the chart draws the P50 it was) and the badge with it: `GrowthStatusVisuals` is down to `color`, `outlineColor` (`+0.10`) and `interpretationColor` (`-0.14`, measured: as 12px text on white the state colours reach only 3.12:1 and 2.67:1, now 6.7/5.2/7.3). Every indicator now reads with one decimal and `PERÍMETRO CEFÁLICO / EDAD` is `P. CEF. / EDAD`, because both are the longest line their card prints and the `FittedBox` was reading them a size smaller than every other card's. `test/support/real_fonts.dart` loads the shipped faces so that claim is measured rather than assumed: with the app theme and the real fonts, `145` is the exact sum of the four levels, the gaps, the padding and the frame, and every value of a four-card row is painted at the size it was set at above ~620px of surface. Verified with `dart format lib test` + `flutter analyze` + `flutter test` (341 green), including the row itself (one line, equal widths, uniform gap, clinical order by position, a card missing for an unmeasured indicator). Open: a round computing more than four indicators has to share the width further, which is a W5 conversation, not a wrap. |
| W15 | Z-score reference key + `Nueva medición` under the chart | Done | `ZScoreReferenceCard` is a static, non-interactive legend under the chart: title `REFERENCIA Z-SCORE OMS`, a single `ClipRRect` band of five `Expanded` segments (`< -2 Bajo`, `-2 a -1 Vigilar`, `-1 a +1 Normal`, `+1 a +2 Vigilar`, `> +2 Alto`) whose bounds come from the `GrowthStatus` thresholds (so tightening a clinical limit moves the key too), every fill a tint of `GrowthStatusVisuals.color` (`withValues(alpha: 0.08)` — a single `lighten` lift cannot pale red/amber without washing them to white) and the ink the same `interpretationColor`, measured at ≥4.5:1 per band. `NewMeasurementButton` is a 48-tall outline (radius 14, 1px `#087E9B`, fill `#F3F7FA`, elevation 0) that reports the tap; the results page clears the round with the new `MeasurementViewModel.startNewMeasurement` (dropping result + measurements + validation, keeping the patient and any captured profile, bumping `measurementGeneration`) and hands the tab switch to the shell. The form (`GrowthMeasurements`) listens to that generation and resets its own controllers, so a new round never opens on the previous readings. Widgets live in `measurement/presentation/view/widgets/`, band data in `presentation/models/z_score_reference_band.dart`. Verified with `dart format lib test` + `flutter analyze` + `flutter test` (358 green), incl. the legend (equal-width segments, three distinct fills, per-band 4.5:1, no control inside), the button (tap, 48 tall, elevation 0), `startNewMeasurement` semantics, the results page order and an end-to-end shell round-trip (calculate → `Nueva medición` → back on MEDIR with cleared fields and the same patient). The calculate button's arrow was later aligned to the same text glyph: `CalculateButton` swapped its Material `Icon(Icons.arrow_forward_rounded)` for the leading `→` that mirrors the outline button's `←` (set as one string, so the shell tests `find.text('→ Calcular percentiles')`), and both buttons were unified at 58 tall. |

| W16 | Physical Android device validation | Not started | Install the mobile build on a real Android device and verify patient registration, calculations, history persistence across restart, offline use, and PDF/QR sharing when available. Record device/OS and test outcomes in `docs/MVP_COMPLETION_CHECKLIST.md`. |

## Open decisions

| Decision | Blocks | If unanswered | Where the answer lands |
| --- | --- | --- | --- |
| Symmetric ±1/±2 bands or the WHO per-indicator bands for the status state? | follow-up to W3/W14 | Children WHO places above the normal range read `Vigilar` | `GrowthStatus.fromZScore` |
| `S` interpolated linearly or in log space? (OQ-1) | W4 | Mid-month percentiles are slightly off | the interpolation resolver |
| Percentile tolerance against the WHO reference (OQ-4) | W6 | Correctness cannot be demonstrated | the validation fixture |
| How recumbent vs standing is recorded | W5 | 2 of the 9 MVP indicators stay uncomputed | measurement model / MEDIR input |
| Basic vs Advanced plan split (OQ-2) | post-MVP | — | — |

## Doc drift to reconcile

- `docs/PRD.md` §3.2 still claims there is no production calculation path and that
  the results screen shows no percentiles — false since W1.
- `docs/PRD.md` §9.3 and §13 still describe the `0–24 meses` badge as uncorrected —
  it was corrected in W1.
- `docs/PRD.md` §9.1 correctly records interpolation as pending (W4).
- The original backlog file has every box unchecked and understates W1–W3.
- `growthmd_resultados_referencia_zscore_nueva_medicion.md` is untracked and was
  implemented as W15; it should be committed or moved to `docs/`.
- `RESULTADOS_IMPLEMENTATION.md` and `results_patient_header.md` are both still
  untracked, and W3/W13/W14 departs from them on several points (see `DESIGN.md`
  §8); they should be committed or moved to `docs/`, updated to what shipped.
  `Implementación — Cartas de métricas principales en RESULTADOS.md` is the W14
  spec, also untracked.