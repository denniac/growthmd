# MEMORY.md

Progress log for GrowthMD: what each work item delivered, what is left, and
what blocks it. `AGENTS.md` and `DESIGN.md` hold the standing rules; historical
briefs live in `docs/archive/` and are not maintained.

## Rule

**This file never exceeds 100 lines.** Collapse `Done` rows to one-line outcomes
and keep detail only for in-progress or blocked items. A row is `Done` only when
`dart format lib test && flutter analyze && flutter test` are green.

## Snapshot

The offline pediatric core works end to end for **all 9 MVP WHO indicators**
against the official WHO Expanded daily tables (`0–1856` days; `0.1 cm`
length/height): patient registration with name, birth date and sex (W2/W7/W24),
age-suggested posture (`Acostado`/`De pie`) with `±0.7 cm` WHO adjustment plus
collapsible optional MUAC/skinfolds (W5), exact-day scoring with `SD23` tails
(`|z| > 3`) validated within `±0.004` SD / `±0.1` percentile (W1/W4/W6/W11/W28),
WHO / Res. 2465 per-indicator clinical bands (`GrowthStatus`), local persistence
and newest-first history (W7/W8), WHO reference curves (P3–P97) with trajectory
(W8/W9), and z-score legend + `← Nueva medición` reset flow (W15), offline read-only PDF
+ `#z1.` QR web viewer (`WhoResultPdfGenerator`, `ReportQrCodec`, `web_viewer/`,
W10), and local professional profile + avatar photo (`ProfileViewModel`, W16).

Open next steps: generate the private upload keystore (`android/key.properties`) and complete store console declarations (Data Safety, Health Apps, Apple Nutrition Labels & Age Rating). All MVP
acceptance criteria are complete and verified on physical Android (**OPPO Reno 11 /
ColorOS 16.0.5**; QR scanned on **Google Pixel 7 Pro / Android 17**).
`dart format lib test`, `flutter analyze`, `flutter test` (`455` tests), `flutter build apk --release` and the store compliance guard (`CLEAR.`, `0` critical) are green.

## Work items

| W | Item | Status | Outcome / next step |
| --- | --- | --- | --- |
| W1 | WHO percentile slice (MEDIR → RESULTADOS) | Done | `GrowthCalculator`, `PatientProfile`/`GrowthPoint`/`GrowthResult`, typed WHO failures, end-to-end test against the bundled asset. |
| W2 | Birth date instead of a typed age | Done | `PatientProfile.fromBirthDate` and bounded `showDatePicker`; no age field or stepper (PRD FR-007/008, AC-016/017). |
| W3 | Metric card redesign, `DESIGN.md` | Done | Single `GrowthResultCard` + `GrowthResultPresentation` mapper (clinical order, `P<1`, whole values drop decimals). |
| W4 | Daily WHO Expanded tables, interpolation & `SD23` | Done | WHO Expanded daily (`0–1856` days) & `0.1 cm` tables, binary-search exact/interpolated lookup, UTC calendar-day `Age`, and `SD23` tail restriction (`|z| > 3`). |
| W5 | Remaining WHO indicators & posture | Done | Added posture (`Acostado`/`De pie`, `±0.7 cm`), `weightForLength`/`weightForHeight`, collapsible MUAC/skinfolds, JSON persistence, history summary, and WHO/Res. 2465 `GrowthStatus` bands. |
| W6 | Validation against WHO reference cases | Done | Agreed tolerance (`±0.01` SD / `±0.1` percentile, revisit tightening later); `who_anthro_validation_test.dart` verifies all 9 indicators × 2 sexes & end-to-end cases. |
| W7 | Persistence of measurements and results | Done | `LocalStore` (`shared_preferences`), `PatientLocalDeviceRepository` (empty start), `MeasurementLocalDeviceRepository`, `persistenceError` fallback. |
| W8 | History and growth trajectory | Done | `HistoryViewModel` (newest first, `Paciente <id>` fallback), `openRecord` restores without recalculating, multi-point chart trajectory. |
| W9 | WHO curves for the charts | Done | `GrowthCurveCalculator` (P3–P97 inverted from LMS, monthly day-sampling), dynamic X/Y axes, `GrowthChartConvention` legend and readout. |
| W10 | Read-only PDF and QR share | Done | Resolved OQ-3: 1-page A4 `WhoResultPdfGenerator`, zero-backend `#z1.` URL QR (`ReportQrCodec`, `web_viewer/` + GH Pages workflow), and `DeviceResultShareChannel`. |
| W11 | Integrity validator for the WHO asset | Done | `validate_standards` in `scripts/who/convert_who.py` (auto on convert + `--validate`) checks all 9 indicators × 2 sexes, bounds, steps, `M/S > 0`, and `SD3` domain. |
| W12 | Birth-date picker coverage test | Done | Verified `CalendarDatePicker` clamps at `firstDate`; test asserts `profile.months <= PatientProfile.maxMonths`. |
| W13 | Results patient header | Done | `ResultsPatientHeader` shows committed `result.profile` name, sex and calendar age under `CustomAppBar`. |
| W14 | Compact metric cards in RESULTADOS | Done | Vertical stack of 70px `GrowthResultCard` strips with `MeasurementStatusBadge` and full indicator names (`DESIGN.md` §5). |
| W15 | Z-score reference key + `Nueva medición` | Done | `ZScoreReferenceCard` (5 bands from `GrowthStatus` thresholds) and 58px `NewMeasurementButton` wired to `startNewMeasurement`. |
| W16 | Physical Android device validation & profile | Done | Verified offline workflow, persistence on restart, PDF share (WhatsApp), profile edit & camera photo on OPPO Reno 11 (ColorOS 16.0.5), and QR scan on Google Pixel 7 Pro (Android 17); `424` tests green. |
| W17 | Align tests with RESULTADOS redesign | Done | Fixed `CustomScaffold` `GlobalKey`, removed dead `_StatusIndicator`, aligned all 6 suites (`353` green before W4/W6). |
| W18 | Persistent growth chart tooltip & feature move | Done | Moved growth chart files under `features/measurement/`, pinned tap/drag month readout with `Mes <n>` header, `TapRegion` outside-tap dismissal, and manual `showingIndicators` (`dart format`, `flutter analyze`, `420` tests green). |
| W19 | App icon & native splash screen | Done | Generated `#196B7C` clinical-teal emblem & `DM Sans` branding assets (`scripts/branding/generate_brand_assets.py`), wired `flutter_launcher_icons` (Android adaptive/monochrome, iOS, Web, macOS, Windows) & `flutter_native_splash` (Android <12/12+, iOS, Web), aligned `GrowthMD` labels (`dart format`, `flutter analyze`, `424` tests, `flutter build apk --debug` green). |
| W20 | History name filter & empty state | Done | Added accent-, case-, and whitespace-insensitive patient name filter (`HistoryViewModel`, `HistorySearchField`, `HistoryNoMatchesState`) plus upgraded `HistoryEmptyState` with `Icons.history_outlined` and `NewMeasurementButton` wired back to `MEDIR` (`dart format`, `flutter analyze`, `434` tests green). |
| W21 | Tap-outside unfocus & scroll keyboard dismiss | Done | Added `UnfocusOnTapOutside` (`EditableTextTapOutsideIntent`) via `MaterialApp.builder`, `ScrollViewKeyboardDismissBehavior.onDrag` on form scroll views, and unfocus on autocomplete selection and tab switches (`dart format`, `flutter analyze`, `443` tests green). |
| W22 | Single shell `CustomScaffold` & profile drawer | Done | Hoisted `CustomScaffold` (shared `CustomAppBar`, `UserProfileDrawer`, and `NavigationBar`) to `NavigationView` and removed nested `Scaffold` wrappers from `MeasurementPage`, `ResultsPage`, and `HistoryPage` (`dart format`, `flutter analyze`, `444` tests green). |
| W23 | Flutter Compass hybrid scaffolding refactor | Done | Reorganized `lib/` & `test/` to Flutter's hybrid Compass layout (`config/`, `data/`, `domain/`, `ui/`, `utils/`), extracted shared `GrowthStatusVisuals` and `patient_age_formatter`, broke circular/inverted dependencies, and deleted 14 dead legacy files (`dart format`, `flutter analyze`, `444` tests green). |
| W24 | Remove patient NUIP identifier | Done | Removed patient `nuip` across `Patient`/`PatientDraft`/`ResultReport`, local JSON persistence (legacy `'nuip'` keys ignored safely), UI sheets/autocomplete, PDF/QR export & `web_viewer/` while keeping `Person` intact (`dart format`, `flutter analyze`, `443` tests green). |
| W25 | In-app privacy menu & GitHub Pages privacy policy | Done | Added `Privacidad y uso de datos` (`PrivacyPolicySheet`) below `Información de GrowthMD` in `UserProfileDrawer`/`CustomScaffold`, published `PRIVACY.md` and `web_viewer/privacy/index.html` (`sw.js` cache v2), and updated drawer tests (`dart format`, `flutter analyze`, `444` tests green). |
| W26 | Standardize privacy & about docs, fix sheet UX | Done | Rewrote `PRIVACY.md`, `web_viewer/privacy/index.html` (`sw.js` v3), `PrivacyPolicySheet` (`Política de privacidad`), and `AboutGrowthMdSheet` (`Acerca de GrowthMD`) to industry standards without parenthetical clutter; added `CopyableInfoRow`, `showLicensePage`, 80%-max-height + pinned-close sheet UX, and dynamic build-date subtitle via Gradle `BuildConfig.BUILD_DATE` + `GROWTHMD_BUILD_DATE` (`dart format`, `flutter analyze`, `452` tests green). |
| W27 | Store compliance & `dev.denniac.growthmd` ID | Done | Replaced `com.example.growthmd` with `dev.denniac.growthmd` across Android (`MainActivity`, `build.gradle.kts`), iOS, macOS, and Linux; enabled Android R8/ProGuard, `android/key.properties` signing wiring (`key.properties.example`), and backup/transfer exclusion (`allowBackup=false`, `data_extraction_rules.xml`); added `PrivacyInfo.xcprivacy`, `ITSAppUsesNonExemptEncryption=false`, and camera/photo usage descriptions (`dart format`, `flutter analyze`, `452` tests, `flutter build apk --release`, compliance guard `CLEAR.` `0` critical). |
| W28 | Post-W6 tolerance audit (OQ-4) | Done | Tightened Z-score validation in `who_anthro_validation_test.dart` from `±0.01` to `±0.004` SD (global WHO 3-decimal quantization max `0.003048` SD across 250,434 XLSX cells), kept `±0.1` pct pts (`0.081970` `SD0` rounding floor), added worst-case rows + `±1e-12` SD / `±1e-5` pct-pt engine precision tests (`dart format`, `flutter analyze`, `454` tests green). |
| W29 | Header, share copy, drawer footer & 2-plan model | Done | Updated `CustomAppBar` subtitle to `PERCENTILES OMS · 0–5 AÑOS`, trimmed `ShareResultSheet` copy (removed offline/local disclaimers), added `GrowthMD · v0.1.0` footer to `UserProfileDrawer`, and consolidated the subscription model in `BRD.md`/`PRD.md` into `Estándar` and `Premium (Complete)` (`dart format`, `flutter analyze`, `454` tests green). |
| W30 | Unify report references to years & trim PDF footer | Done | Unified `whoCoverageLabel()`, `ResultReportMapper`, `WhoResultPdfGenerator`, and `web_viewer/` (`sw.js` v4) references to `0–5 años` (`0–2 años`, `2–5 años`, `3 meses–5 años`), aligned the report kicker (`PERCENTILES OMS · 0–5 AÑOS`), and removed the offline/no-account PDF footer line (`dart format`, `flutter analyze`, `455` tests green). |

## Open decisions

| Decision | Blocks | If unanswered | Where the answer lands |
| --- | --- | --- | --- |
| Standard vs Premium/Complete plan & naming (OQ-2) | Post-MVP | — | Subscription gating (`docs/SUBSCRIPTION_ROADMAP.md`) |

## Next steps

1. **Release preparation:** Generate the local upload keystore (`android/key.properties`) and complete Play Console / App Store Connect declarations before publishing (`dev.denniac.growthmd`, R8, backup exclusion, and iOS privacy manifest/usage strings are wired).
2. **Post-MVP subscriptions:** Execute after MVP validation; full prerequisites and phased roadmap documented in `docs/SUBSCRIPTION_ROADMAP.md`.
