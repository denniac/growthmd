# MEMORY.md

Progress log for GrowthMD: what each work item delivered, what is left, and
what blocks it. `AGENTS.md` and `DESIGN.md` hold the standing rules; historical
briefs live in `docs/archive/` and are not maintained.

## Rule

**This file never exceeds 100 lines.** Collapse `Done` rows to one-line outcomes
and keep detail only for in-progress or blocked items. A row is `Done` only when
`dart format lib test && flutter analyze && flutter test` are green.

## Snapshot

The offline core works end to end: patient registration with NUIP, birth date
and sex (W2/W7), age-based WHO percentiles and z-scores for four indicators
(W1), local persistence and newest-first history (W7/W8), real WHO reference
curves (P3–P97) with the child's trajectory (W8/W9), z-score legend and
`← Nueva medición` reset flow (W15). RESULTADOS renders under the shared
`CustomScaffold` (`PERCENTILES OMS (0–5 AÑOS)` + `UserProfileDrawer`), with
`ResultsPatientHeader`, a vertical list of compact 70px `GrowthResultCard`
strips, the growth chart, `ZScoreReferenceCard`, and `NewMeasurementButton`.

Open gaps before MVP acceptance: `L`/`M`/`S` lookup still snaps to the nearest
row (W4); five of nine indicators are missing (W5); WHO reference validation is
pending (W6); PDF/QR sharing is not built (W10); `lib/features/profile/` is
still placeholder files and the profile drawer uses hardcoded placeholder user
data. `dart format lib test`, `flutter analyze` and `flutter test` (353 tests)
are green.

## Work items

| W | Item | Status | Outcome / next step |
| --- | --- | --- | --- |
| W1 | WHO percentile slice (MEDIR → RESULTADOS) | Done | `GrowthCalculator`, `PatientProfile`/`GrowthPoint`/`GrowthResult`, typed WHO failures, end-to-end test against the bundled asset. |
| W2 | Birth date instead of a typed age | Done | `PatientProfile.fromBirthDate` and bounded `showDatePicker`; no age field or stepper (PRD FR-007/008, AC-016/017). |
| W3 | Metric card redesign, `DESIGN.md` | Done | Single `GrowthResultCard` + `GrowthResultPresentation` mapper (clinical order, `P<1`, whole values drop decimals). |
| W4 | Linear interpolation of `L`/`M`/`S` | Not started | Replace nearest-row `WhoStandardJsonDataSource._rowAt` with bracket-and-interpolate resolver; resolve OQ-1 first. |
| W5 | Remaining WHO indicators | Not started | Add MEDIR inputs for arm circumference and both skinfolds; `weightForLength`/`weightForHeight` need recumbent-vs-standing capture. |
| W6 | Validation against WHO reference cases | Not started (gating) | Agree OQ-4 tolerance, build reproducible fixture table per indicator and sex, verify against bundled asset. |
| W7 | Persistence of measurements and results | Done | `LocalStore` (`shared_preferences`), `PatientLocalDeviceRepository` (empty start, NUIP), `MeasurementLocalDeviceRepository`, `persistenceError` fallback. |
| W8 | History and growth trajectory | Done | `HistoryViewModel` (newest first, `Paciente <id>` fallback), `openRecord` restores without recalculating, multi-point chart trajectory. |
| W9 | WHO curves for the charts | Done | `GrowthCurveCalculator` (P3–P97 inverted from LMS), dynamic X/Y axes, `GrowthChartConvention` legend and custom readout. |
| W10 | Read-only PDF and QR share | Not started | Build offline PDF report and QR/share flow; blocked on OQ-3 (PDF visual design). |
| W11 | Integrity validator for the WHO asset | Not started | Fail loudly on missing indicator/sex/position or `L`/`M`/`S`; wire into regeneration script. |
| W12 | Birth-date picker coverage test | Done | Verified `CalendarDatePicker` clamps at `firstDate`; test asserts `profile.months <= PatientProfile.maxMonths`. |
| W13 | Results patient header | Done | `ResultsPatientHeader` shows committed `result.profile` name, sex and calendar age; later simplified to sit below `CustomAppBar`. |
| W14 | Compact metric cards in RESULTADOS | Done | Rebuilt as vertical stack of 70px `GrowthResultCard` strips with `MeasurementStatusBadge` and full indicator names (`DESIGN.md` §5). |
| W15 | Z-score reference key + `Nueva medición` | Done | `ZScoreReferenceCard` (5 bands from `GrowthStatus` thresholds) and 58px `NewMeasurementButton` wired to `startNewMeasurement`. |
| W16 | Physical Android device validation | Not started | Install on real Android device; verify registration, calculation, persistence across restart, offline mode, and sharing; log in `docs/MVP_COMPLETION_CHECKLIST.md`. |
| W17 | Align tests with RESULTADOS redesign | Done | Fixed `CustomScaffold` recreating `GlobalKey<ScaffoldState>` on every build (preserving tab state), removed dead `_StatusIndicator`, aligned all 6 presentation/widget/shell suites with the vertical compact layout. Verified with `dart format lib test`, `flutter analyze` and `flutter test` (353 passing). |

## Open decisions

| Decision | Blocks | If unanswered | Where the answer lands |
| --- | --- | --- | --- |
| Symmetric ±1/±2 bands or WHO per-indicator bands? | Status follow-up | Children WHO places above normal read `Vigilar` | `GrowthStatus.fromZScore` |
| `S` interpolated linearly or in log space? (OQ-1) | W4 | Mid-month percentiles are slightly off | Interpolation resolver |
| PDF visual/content design (OQ-3) | W10 | Shareable report layout undefined | PDF builder |
| Percentile tolerance vs WHO reference (OQ-4) | W6 | Clinical correctness cannot be demonstrated | Validation fixture |
| How recumbent vs standing is recorded | W5 | `weightForLength`/`weightForHeight` stay uncomputed | Measurement model / MEDIR input |
| Basic vs Advanced plan split (OQ-2) | Post-MVP | — | Subscription gating |
