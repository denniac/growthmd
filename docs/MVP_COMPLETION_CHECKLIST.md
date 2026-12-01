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

- [ ] **Restore a green test suite.** The RESULTADOS redesign (compact cards
  stacked vertically, patient card under the shared app bar) left 15 widget
  tests asserting the old horizontal row and results band. Update them to the
  shipped layout described in `DESIGN.md`.

- [ ] **Validate clinical calculation accuracy.**
  - Resolve the WHO interpolation behavior, including the interpolation space
    for `S` (OQ-1).
  - Interpolate `L`, `M`, and `S` between bracketing rows instead of selecting
    the nearest row.
  - Agree on an acceptable tolerance and verify reproducible WHO reference
    cases for every applicable indicator and both sexes (OQ-4).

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

- [ ] Add an automated WHO asset integrity validator to the data regeneration
  pipeline.
- [x] Update the PRD current-state audit to reflect the features already
  implemented and keep it consistent with this checklist.

## Not required for this MVP

- Migration from JSON-backed `shared_preferences` storage to SQLite/Drift.
- Cloud sync, cross-device backup, authentication, and subscription gating.
