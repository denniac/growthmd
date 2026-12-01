# MVP Completion Checklist

## Scope

The MVP is an offline pediatric workflow: register a patient, record
measurements, calculate and show WHO percentiles and z-scores, save and review
the result, then generate and share a read-only report. Cloud sync and
subscription-plan features are outside this checklist.

## Implemented

- [x] Register patients locally with NUIP, birth date, and sex.
- [x] Capture measurements and calculate the four age-based WHO indicators
  (weight, length/height, BMI and head circumference for age).
- [x] Show WHO reference curves and the measurement result.
- [x] Save results locally and review them in patient history.

## Required before MVP acceptance

- [x] **Restore a green test suite.** Updated the 6 affected suites to the
  shipped RESULTADOS layout and fixed `CustomScaffold` resetting tab state on
  rebuild (`dart format lib test`, `flutter analyze`, `flutter test`: 353 green).

- [x] **Validate clinical calculation accuracy.**
  - Resolved OQ-1 by migrating age-based tables to the official WHO Expanded
    daily tables (`0–1856` days) and `0.1 cm` length/height tables (`convert_who.py`).
  - Implemented binary-search exact daily lookup, linear interpolation for
    sub-`0.1 cm` positions, UTC calendar-day `Age`, and WHO `SD23` restricted
    tail linearization (`|z| > 3`).
  - Agreed on `±0.01` SD / `±0.1` percentile tolerance (OQ-4, documented for
    future tightening review) and verified all 9 indicators × 2 sexes in
    `who_anthro_validation_test.dart` (`371` tests passing).

- [ ] **Complete all nine MVP indicators.**
  - Add measurement inputs and calculation for arm circumference, triceps
    skinfold, and subscapular skinfold.
  - Capture whether length was measured recumbent or standing, then calculate
    weight-for-length and weight-for-height using the appropriate reference.

- [ ] **Generate and share a read-only result.**
  - Produce a PDF containing patient details, measurement date and values,
    indicators, percentiles, z-scores, and the WHO reference used.
  - Share the result using a QR code and/or the device share sheet, without
    requiring a parent account or granting write access.
  - Verify PDF generation and sharing work offline.

- [ ] **Test the app on a real Android mobile device.**
  - Install and launch the mobile build on a physical Android device; record the
    device model and Android version.
  - Test patient registration with NUIP, measurement entry, calculation,
    results, and history.
  - Restart the app and confirm patient and measurement data remain available.
  - Repeat the core workflow with network access disabled.
  - After sharing is implemented, verify PDF/QR sharing on-device and record
    results, defects, and screenshots or logs.

## Release preparation

- [ ] Replace the example Android application ID (`com.example.growthmd`) and
  configure production release signing before publishing to Google Play.
- [ ] Replace or hide the placeholder user data and the unwired entries of the
  profile drawer (`CustomScaffold`, `UserProfileDrawer`).

## Recommended quality and documentation work

- [x] Add an automated WHO asset integrity validator to the data regeneration
  pipeline (`validate_standards` in `scripts/who/convert_who.py`).
- [x] Update the PRD current-state audit to reflect the features already
  implemented and keep it consistent with this checklist.

## Planned next steps (post-validation)

- [ ] **Clinical per-indicator status bands:** decide whether `GrowthStatus`
  moves from symmetric `±1` / `±2` SD to WHO per-indicator cutoffs (so tall
  children in `TALLA / EDAD` up to `+2` SD are not labeled `Vigilar`).
- [ ] **Revisit OQ-4 tolerance gap:** review whether the `±0.01` SD / `±0.1`
  percentile bound in `who_anthro_validation_test.dart` can be tightened.
- [ ] Complete the remaining 5 indicators and posture capture (W5), PDF/QR
  sharing (W10), and physical Android device validation (W16).

## Not required for this MVP

- Migration from JSON-backed `shared_preferences` storage to SQLite/Drift.
- Cloud sync, cross-device backup, authentication, and subscription gating.
