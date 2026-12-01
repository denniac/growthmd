# MEMORY.md

Progress log for GrowthMD: what each work item delivered, what is left, and
what blocks it. `AGENTS.md` and `DESIGN.md` hold the standing rules; historical
briefs live in `docs/archive/` and are not maintained.

## Rule

**This file never exceeds 100 lines.** Collapse `Done` rows to one-line outcomes
and keep detail only for in-progress or blocked items. A row is `Done` only when
`dart format lib test && flutter analyze && flutter test` are green.

## Snapshot

The offline core works end to end against the official WHO Expanded daily
tables (`0–1856` days; `0.1 cm` length/height): patient registration with NUIP,
birth date and sex (W2/W7), exact-day WHO percentiles and z-scores with `SD23`
tail restriction (`|z| > 3`) validated within `±0.01` SD / `±0.1` percentile
(W1/W4/W6/W11), local persistence and newest-first history (W7/W8), WHO
reference curves (P3–P97) with the child's trajectory (W8/W9), z-score legend
and `← Nueva medición` reset flow (W15). RESULTADOS renders under the shared
`CustomScaffold` (`PERCENTILES OMS (0–5 AÑOS)` + `UserProfileDrawer`), with
`ResultsPatientHeader`, compact 70px `GrowthResultCard` strips, the chart,
`ZScoreReferenceCard`, and `NewMeasurementButton`.

Open next steps before MVP acceptance: five of nine indicators + recumbent vs.
standing posture (`±0.7 cm`) (W5); per-indicator WHO clinical status bands
(`GrowthStatus` follow-up); PDF/QR sharing (W10); physical Android validation
(W16); `lib/features/profile/` placeholders and profile drawer user data; future
audit to check tightening the `±0.01` SD / `±0.1` percentile validation tolerance.
`dart format lib test`, `flutter analyze` and `flutter test` (371 tests) are green.

## Work items

| W | Item | Status | Outcome / next step |
| --- | --- | --- | --- |
| W1 | WHO percentile slice (MEDIR → RESULTADOS) | Done | `GrowthCalculator`, `PatientProfile`/`GrowthPoint`/`GrowthResult`, typed WHO failures, end-to-end test against the bundled asset. |
| W2 | Birth date instead of a typed age | Done | `PatientProfile.fromBirthDate` and bounded `showDatePicker`; no age field or stepper (PRD FR-007/008, AC-016/017). |
| W3 | Metric card redesign, `DESIGN.md` | Done | Single `GrowthResultCard` + `GrowthResultPresentation` mapper (clinical order, `P<1`, whole values drop decimals). |
| W4 | Daily WHO Expanded tables, interpolation & `SD23` | Done | Migrated to WHO Expanded daily (`0–1856` days) & `0.1 cm` tables, binary-search exact/interpolated lookup, UTC calendar-day `Age`, and `SD23` tail restriction (`|z| > 3`). |
| W5 | Remaining WHO indicators | Not started | Add MEDIR inputs for arm circumference and both skinfolds; capture recumbent vs standing (`±0.7 cm`) for `weightForLength`/`weightForHeight`. |
| W6 | Validation against WHO reference cases | Done | Agreed tolerance (`±0.01` SD / `±0.1` percentile, revisit tightening later); `who_anthro_validation_test.dart` verifies all 9 indicators × 2 sexes & end-to-end cases. |
| W7 | Persistence of measurements and results | Done | `LocalStore` (`shared_preferences`), `PatientLocalDeviceRepository` (empty start, NUIP), `MeasurementLocalDeviceRepository`, `persistenceError` fallback. |
| W8 | History and growth trajectory | Done | `HistoryViewModel` (newest first, `Paciente <id>` fallback), `openRecord` restores without recalculating, multi-point chart trajectory. |
| W9 | WHO curves for the charts | Done | `GrowthCurveCalculator` (P3–P97 inverted from LMS, monthly day-sampling), dynamic X/Y axes, `GrowthChartConvention` legend and readout. |
| W10 | Read-only PDF and QR share | Not started | Build offline PDF report and QR/share flow; blocked on OQ-3 (PDF visual design). |
| W11 | Integrity validator for the WHO asset | Done | `validate_standards` in `scripts/who/convert_who.py` (auto on convert + `--validate`) checks all 9 indicators × 2 sexes, bounds, steps, `M/S > 0`, and `SD3` domain. |
| W12 | Birth-date picker coverage test | Done | Verified `CalendarDatePicker` clamps at `firstDate`; test asserts `profile.months <= PatientProfile.maxMonths`. |
| W13 | Results patient header | Done | `ResultsPatientHeader` shows committed `result.profile` name, sex and calendar age under `CustomAppBar`. |
| W14 | Compact metric cards in RESULTADOS | Done | Vertical stack of 70px `GrowthResultCard` strips with `MeasurementStatusBadge` and full indicator names (`DESIGN.md` §5). |
| W15 | Z-score reference key + `Nueva medición` | Done | `ZScoreReferenceCard` (5 bands from `GrowthStatus` thresholds) and 58px `NewMeasurementButton` wired to `startNewMeasurement`. |
| W16 | Physical Android device validation | Not started | Install on real Android device; verify registration, calculation, persistence across restart, offline mode, and sharing; log in `docs/MVP_COMPLETION_CHECKLIST.md`. |
| W17 | Align tests with RESULTADOS redesign | Done | Fixed `CustomScaffold` `GlobalKey`, removed dead `_StatusIndicator`, aligned all 6 suites (`353` green before W4/W6). |

## Open decisions

| Decision | Blocks | If unanswered | Where the answer lands |
| --- | --- | --- | --- |
| Symmetric ±1/±2 bands or WHO per-indicator bands? | Status follow-up | Children WHO places above normal read `Vigilar` | `GrowthStatus.fromZScore` |
| PDF visual/content design (OQ-3) | W10 | Shareable report layout undefined | PDF builder |
| How recumbent vs standing (`±0.7 cm`) is recorded | W5 | `weightForLength`/`weightForHeight` stay uncomputed | Measurement model / MEDIR input |
| Can the `±0.01` SD / `±0.1` pct gap (OQ-4) be tightened? | Post-W6 audit | Current `±0.01` SD tolerance stays in force | `who_anthro_validation_test.dart` |
| Basic vs Advanced plan split (OQ-2) | Post-MVP | — | Subscription gating |
