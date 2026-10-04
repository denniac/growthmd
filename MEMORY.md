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
from the patient record produces WHO percentiles, z-scores and reference medians,
and the professional is never asked for an age. RESULTADOS now renders the
metric cards the mockup defines — one reusable `GrowthResultCard`, a status
outline, a 4px status bar, a badge and the `Percentil <1` rule — built from a
`GrowthResultPresentation` mapper so the card holds no WHO arithmetic, and
tuned after seeing it render: value and z-score on one baseline, WHO median
under the value, indicator label at w600, value w700, and a z-score prefix gap
of thin spaces. The results tab now opens on a fixed teal patient band
(`ResultsPatientHeader`) carrying the name, sex and calendar age of the
committed round and the WHO coverage once, so the reference position no longer
needs a per-card line. Under the cards, the results tab now draws the real WHO
reference curves (W9): the P3/P15/P50/P85/P97 bands are read from the bundled
standards month by month, so the chart is the reference and not a decorative
mockup. The two load-bearing gaps for anything clinical after it: W4
resolves the nearest published row instead of interpolating, and the status
banding is still symmetric. 329 tests pass, `dart format` and `flutter analyze`
green.

## Work items

| W | Item | Status | Outcome / next step |
| --- | --- | --- | --- |
| W1 | WHO percentile slice (MEDIR → RESULTADOS) | Done | `GrowthCalculator`, `PatientProfile`/`GrowthPoint`/`GrowthResult`, typed WHO failures, navigation only on success, end-to-end test against the bundled asset. |
| W2 | Birth date instead of a typed age | Done | `PatientProfile.fromBirthDate` plus a `showDatePicker` bounded to the coverage; no age field, no stepper (PRD FR-007/008, §9.7, AC-016/017). |
| W3 | Metric card redesign, `DESIGN.md` | Done | Second pass to `RESULTADOS_IMPLEMENTATION.md`: single `GrowthResultCard` (100 tall, 17 radius, 4px status bar, status outline/badge/z-score colour), `GrowthResultPresentation` mapper with `clinicalOrder`, `Percentil <1`, whole values without decimals, 20px horizontal list padding. Verified with 40 tests; the status palette resolves its shades once per state in `GrowthStatusVisuals` (outline `+0.10`, badge `-0.02`, z-score `-0.10` lightness) from the shared `lighten`/`darken` in `core/ui/theme/color_shades.dart`, instead of on every `build`, with a guard test tying each shade to its state; then seven review tweaks: baseline-aligned value/z-score, median under the value on the card, reference position once on the patient card (`referenceSummary`), indicator label w600, value and z prefix weights hand-tuned by the user, tracked badge and a `Z` gap narrowed to thin spaces (`U+2009`), and no gap between the header row and the value block with the body top aligned, instead of the 3px the fixed height happened to leave over (user-set to `SizedBox(height: 0)`). Blurriness was measured, not guessed: Skia antialiases and there is no switch, and a 9px glyph has little ink to antialias, so the captions now print in the muted `#64748B` (4.76:1 on the white card) instead of the mockup's `#9AA7B7` (2.45:1, under the 4.5:1 AA asks at that size). |
| W4 | Linear interpolation of `L`/`M`/`S` | Not started | `WhoStandardJsonDataSource._rowAt` still snaps to the nearest row. Replace it with a bracket-and-interpolate resolver, keep out-of-range typed, add exact/between/bound tests; resolve OQ-1 first. |
| W5 | Remaining WHO indicators | Not started | Arm circumference and both skinfolds: add the MEDIR inputs, then emit them. `weightForLength`/`weightForHeight` are blocked until recumbent vs standing is recorded. |
| W6 | Validation against WHO reference cases | Not started (gating) | Fix the OQ-4 tolerance, build a reproducible fixture table per indicator and both sexes, run it against the bundled asset. |
| W7 | Persistence of measurements and results | Not started | Choose the local store, define the schema, keep `GrowthCalculator` pure. |
| W8 | History and growth trajectory | Not started | Blocked by W7; `GrowthPoint` still needs the measurement date. |
| W9 | WHO curves for the charts | Done | `GrowthCurveCalculator` reads the P3/P15/P50/P85/P97 bands month by month (the distribution inverted through the new `LMSCalculator.calculateValue` and `PercentileCalculator.zFromPercentile`), `GrowthChartViewModel` owns the load/selection/error and `GrowthChartSection` renders loading and failure instead of an empty graph. The chart drew **no lines** before: each band was the single committed `GrowthPoint`, and a one-spot series paints nothing. Both axes now follow the curve: X widens past an older child and thins its labels to keep their density, and Y is read off the bands plus the child's own point and rounded to the label interval, because charting the real bands exposed that the fixed 110 cm height ceiling cut the P97 (118.7 cm at 60 months) off the graph while still drawing it as if it ended there. Verified with `dart format` + `flutter analyze` + `flutter test` (329 green), including the published 12-month boy weight bands read from the real asset and the P50 agreeing with the scored round. The readout follows the same conventions: fl_chart's own tooltip can only paint text (it measures rows with a `TextPainter`, which cannot lay a mark out), so `GrowthChart` draws it — each row introduced by `GrowthChartMark`, the same descriptor (`GrowthChartConvention`) the bands, the legend and the dot are built from, so a mark cannot promise a line the graph does not draw. It hangs from the touched spot and is kept inside the chart. The child's own trajectory across rounds is still W8 (needs W7). |
| W10 | Read-only PDF and QR share | Not started | Blocked by W7; OQ-3 (PDF visual design) still open. |
| W11 | Integrity validator for the WHO asset | Not started | Fail loudly on a missing indicator/sex/position or a row without `L`/`M`/`S`; wire it into the regeneration step. |
| W12 | `app_shell_test` birth-date-picker coverage test | Done | The picker was never broken; the test asserted the wrong mechanism. `CalendarDatePicker` clamps at `firstDate`, so the extra taps are no-ops and the round computes at 59.7 months — verified by hammering the chevron 70 times and landing on the `firstDate` month, not one before. Rewritten to assert `profile.months <= PatientProfile.maxMonths`, which is the bound the sheet actually guarantees. |
| W13 | Results patient header, `DESIGN.md` | Done | `ResultsPatientHeader` replaces `CustomAppBar` on RESULTADOS only: a 138-tall teal band (safe-area inset included) with the committed `result.profile`'s name, sex and calendar age, and a `0–60 meses` WHO-coverage badge (text and style shared with `CustomAppBar`; the subtitle is `FUNDACIÓN SANTA FÉ - PEDIATRÍA` and the title `Percentiles OMS`). Twelve user-set decisions drove it: widget under `measurement/presentation/view/widgets/`, reference label = real coverage, no global status badge yet, `PatientProfile` keeps both an unchecked and a validating constructor, dead reference plumbing (`referenceSummary`/`referencePosition`/`referenceUnit`/`ageLabel`) deleted. Calendar age (`>24 meses` → `años meses y días`, else `meses días`, zero units dropped) exposed a real bug: `_addMonths` rebuilt a local date from a UTC birth date, so the age came out a day short — fixed by preserving the input's zone. A follow-up round made the band mirror `CustomAppBar` exactly: shared subtitle/title/badge styles, `FUNDACIÓN SANTA FÉ - PEDIATRÍA` over `Percentiles OMS` with the `0–60 meses` chip, 16px margins, the theme's `colorScheme.primary` fill, and the badge at the measured `(right 426, top 34)` inside the `AppBar`-equivalent `DefaultTextStyle`. Verified with 252 tests over `dart format` + `flutter analyze`, including one that compares the band's badge `Rect` against a real `CustomAppBar`. The patient card now wears that same translucent wash (`CustomAppBar.badgeFillColor`), and the tests tell the card and the chip apart by corner radius. |

## Open decisions

| Decision | Blocks | If unanswered | Where the answer lands |
| --- | --- | --- | --- |
| Symmetric ±1/±2 bands or the WHO per-indicator bands for the status state? | follow-up to W3 | Children WHO places above the normal range read `VIGILAR` | `GrowthStatus.fromZScore` |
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
- `RESULTADOS_IMPLEMENTATION.md` and `results_patient_header.md` are both still
  untracked, and W3/W13 departs from them on several points (see `DESIGN.md` §8);
  they should be committed or moved to `docs/`, updated to what shipped.