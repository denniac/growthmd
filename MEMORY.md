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

The offline percentile slice is shipped: a measurement whose demographics come from
the patient record produces WHO percentiles, z-scores and reference medians, and
the professional is never asked for an age. The two load-bearing gaps for anything
clinical after it: W4 resolves the nearest published row instead of interpolating,
and W3's status chip uses symmetric bands. 178 tests pass.

## Work items

| W | Item | Status | Outcome / next step |
| --- | --- | --- | --- |
| W1 | WHO percentile slice (MEDIR → RESULTADOS) | Done | `GrowthCalculator`, `PatientProfile`/`GrowthPoint`/`GrowthResult`, typed WHO failures, navigation only on success, end-to-end test against the bundled asset. |
| W2 | Birth date instead of a typed age | Done | `PatientProfile.fromBirthDate` plus a `showDatePicker` bounded to the coverage; no age field, no stepper (PRD FR-007/008, §9.7, AC-016/017). |
| W3 | Metric card redesign, `DESIGN.md` | Done | Label + status chip, value left, `Z`/`Percentil` right, WHO median footer; `GrowthStatus` classifies the z-score. Banding decision still open (below). |
| W4 | Linear interpolation of `L`/`M`/`S` | Not started | `WhoStandardJsonDataSource._rowAt` still snaps to the nearest row. Replace it with a bracket-and-interpolate resolver, keep out-of-range typed, add exact/between/bound tests; resolve OQ-1 first. |
| W5 | Remaining WHO indicators | Not started | Arm circumference and both skinfolds: add the MEDIR inputs, then emit them. `weightForLength`/`weightForHeight` are blocked until recumbent vs standing is recorded. |
| W6 | Validation against WHO reference cases | Not started (gating) | Fix the OQ-4 tolerance, build a reproducible fixture table per indicator and both sexes, run it against the bundled asset. |
| W7 | Persistence of measurements and results | Not started | Choose the local store, define the schema, keep `GrowthCalculator` pure. |
| W8 | History and growth trajectory | Not started | Blocked by W7; `GrowthPoint` still needs the measurement date. |
| W9 | WHO curves for the charts | Not started | P3/P15/P50/P85/P97 from the LMS triples; needs W4 and W7. |
| W10 | Read-only PDF and QR share | Not started | Blocked by W7; OQ-3 (PDF visual design) still open. |
| W11 | Integrity validator for the WHO asset | Not started | Fail loudly on a missing indicator/sex/position or a row without `L`/`M`/`S`; wire it into the regeneration step. |

## Open decisions

| Decision | Blocks | If unanswered | Where the answer lands |
| --- | --- | --- | --- |
| Symmetric ±1/±2 bands or the WHO per-indicator bands for the status chip? | W3 | Children WHO places above the normal range read `VIGILAR` | `GrowthStatus.fromZScore` |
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