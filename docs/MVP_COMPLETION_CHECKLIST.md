# MVP Completion Checklist

## Scope

The MVP is an offline pediatric workflow: register a patient, record
measurements, calculate and show WHO percentiles and z-scores, save and review
the result, then generate and share a read-only report. Cloud sync and
subscription-plan features are outside this checklist.

## Implemented

- [x] Register patients locally with name, birth date, and sex (NUIP removed in W24 to minimize sensitive-data exposure).
- [x] Capture measurements (including posture `±0.7 cm` and optional MUAC/skinfolds)
  and calculate all nine WHO MVP indicators with WHO / Res. 2465 per-indicator
  clinical status bands.
- [x] Show WHO reference curves and the measurement result.
- [x] Save results locally and review them in patient history.
- [x] Generate a 1-page read-only PDF report and zero-backend QR web-viewer
  link (`#z1.`), and share via the device share sheet (`WhoResultPdfGenerator`,
  `ReportQrCodec`, `web_viewer/`, `ShareResultSheet`, `DeviceResultShareChannel`).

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
  - Tightened Z-score tolerance from `±0.01` to `±0.004` SD in the OQ-4
    post-W6 audit while retaining `±0.1` percentile points (3-decimal WHO
    `SD0` quantization floor `0.082` pct pts across all 250,434 XLSX cells),
    verified exact unrounded engine precision (`±1e-12` SD / `±1e-5` pct pts),
    and verified all 9 indicators × 2 sexes in `who_anthro_validation_test.dart`.

- [x] **Complete all nine MVP indicators.**
  - Added measurement inputs (collapsible advanced section) and calculation
    for arm circumference, triceps skinfold, and subscapular skinfold.
  - Added age-suggested recumbent/standing posture selector with WHO `±0.7 cm`
    adjustment and `weightForLength`/`weightForHeight` calculation.

- [x] **Generate and share a read-only result.**
  - Produce a PDF containing patient details, measurement date and values,
    indicators, percentiles, z-scores, and the WHO reference used.
  - Share the result using a QR code and/or the device share sheet, without
    requiring a parent account or granting write access.
  - Verify PDF generation and sharing work offline (automated suite verified
    offline PDF + QR + channel behavior; on-device Android verification tracks
    under W16 below).

- [x] **Test the app on a real Android mobile device.**
  - Primary device: **OPPO Reno 11 (ColorOS 16.0.5)**; scanning device:
    **Google Pixel 7 Pro (Android 17)**.
  - [x] Verified patient registration with NUIP, measurement entry, calculation,
    results, and history.
  - [x] Restarted the app and confirmed patient and measurement data remain
    available.
  - [x] Repeated the core workflow with network access disabled.
  - [x] Verified PDF sharing (tested via WhatsApp), professional profile
    editing, profile photo update including camera capture, and native camera QR
    scan opening `https://denniac.github.io/growthmd/` with the read-only
    clinical report.

## Release preparation

- [ ] Generate the local upload keystore and `android/key.properties` before
  publishing to Google Play (`dev.denniac.growthmd` ID, R8 minification, and
  `key.properties` release signing wiring are complete).
- [x] Replace or hide the placeholder user data and the unwired entries of the
  profile drawer (`CustomScaffold`, `UserProfileDrawer`) and enable local
  professional profile + photo customization (`ProfileViewModel`,
  `EditProfileSheet`, `ProfilePhotoActionSheet`, `AboutGrowthMdSheet`) with
  optional PDF/QR attribution.

## Recommended quality and documentation work

- [x] Add an automated WHO asset integrity validator to the data regeneration
  pipeline (`validate_standards` in `scripts/who/convert_who.py`).
- [x] Update the PRD current-state audit to reflect the features already
  implemented and keep it consistent with this checklist.

## Planned next steps

- [x] **Clinical per-indicator status bands:** moved `GrowthStatus` to WHO /
  Res. 2465 per-indicator cutoffs (`lengthForAge` normal above `−1` SD,
  `headCircumferenceForAge` normal within `±2` SD, weight/BMI/MUAC/skinfolds
  `±1`/`±2` SD).
- [x] **1. W10 — Read-only PDF + QR / share:** resolved OQ-3 PDF visual design
  and implemented offline PDF + zero-backend `#z1.` QR web viewer + device share
  sheet.
- [x] **2. W16 — Physical Android validation & profile drawer cleanup:** profile
  customization, local avatar photo, and drawer cleanup implemented and verified
  on OPPO Reno 11 (ColorOS 16.0.5) + QR scan on Google Pixel 7 Pro (Android 17).
- [x] **3. Post-W6 audit (OQ-4):** tightened Z-score tolerance in
  `who_anthro_validation_test.dart` from `±0.01` to `±0.004` SD across all 9
  indicators × 2 sexes (global WHO 3-decimal quantization max `0.003048` SD at
  `weightForLength` male `45.6 cm` `SD3neg`), retained `±0.1` percentile points
  due to WHO's 3-decimal `SD0` quantization floor (`0.081970` pct pts at
  `weightForLength` male `46.4 cm`), and verified unrounded engine precision
  within `±1e-12` SD and `±1e-5` percentile points.

## Not required for this MVP

- Migration from JSON-backed `shared_preferences` storage to SQLite/Drift.
- Cloud sync, cross-device backup, authentication, and subscription gating.
