# GrowthMD — Product Requirements Document (PRD)

- **Status:** Draft
- **Author:** Denilson Anachury
- **Last updated:** 2026-12-07
- **Source:** `docs/BRD.md` (BR-001…BR-008, RN-001…RN-012, C-001…C-006)
- **Scope of this document:** The product solution, product requirements, user stories, functional/non-functional requirements, WHO calculation specification, and acceptance criteria for the MVP. It does not prescribe architecture; technical considerations are isolated in §13.

## 1. Document purpose and traceability

The BRD states *why* GrowthMD must exist and *what business outcome* it targets. This PRD translates that into *what the product must do* and *how we will know it works*.

The chain used throughout is:

```log
Business Problem → Business Objective → Business Requirement (BRD)
   → Product Problem → Product Requirement (PR) → User Story (US) → Acceptance Criterion (AC)
```

Every product requirement in §5 carries a `BR-xxx` back-reference so the chain to the business document is preserved. BRD open questions deferred to this document are resolved in §14.

Requirement ID conventions: `PR` product, `FR` functional, `NFR` non-functional, `US` user story, `AC` acceptance criterion, `OQ` open question. Identifiers are kept in Spanish form to match the BRD and domain naming.

## 2. Product context

### 2.1 Product problem

During a consultation a pediatrician must capture weight, length/height, head circumference, and other growth measures and immediately place them against WHO reference standards. Offline, this is done on paper or from memory, which is lossy, illegible, and slow. GrowthMD turns a consultation into a durable, structured, shareable record without network dependency.

### 2.2 Target users

- **Primary — Pediatric professional:** the only role with write access. Registers patients, records measurements during a consultation, calculates percentiles, reviews history, and shares a read-only result with parents. Works offline.

### 2.3 Non-users

- Parents/caregivers receive a shared read-only result; they never write data or sign in (BRD note, RN-012).

### 2.4 Product success metrics (from BRD §1.5)

| Metric | Target | Verified by |
| --- | --- | --- |
| Consultation completed fully offline | 100% of core flow | AC-005, AC-006, NFR-001 |
| Time to record one measurement | < 1 minute | NFR-002 |
| Locally recorded data loss | Zero | AC-007, NFR-003 |
| Calculation correctness | Matches WHO reference percentiles within tolerance | AC-010, OQ-4 |
| Shareable result generation | Read-only PDF + QR produced offline | AC-014, AC-015 |

Commercial metrics (conversion, retention) are out of scope for the MVP and remain open (OQ-6).

## 3. Current-state audit

This section is a snapshot, not the status of record: work-item status lives in `MEMORY.md` and the MVP acceptance list in `docs/MVP_COMPLETION_CHECKLIST.md`. Audited 2026-12-01.

The offline core of the flow — patient → measurement → WHO calculation (all 9 MVP indicators, posture `±0.7 cm`, daily Expanded tables, `SD23` tails, per-indicator WHO / Res. 2465 clinical bands, validated) → result → history → read-only PDF & offline QR share — works on-device.

### 3.1 Implemented

| Area | Evidence |
| --- | --- |
| WHO standards read path (data source → repository → domain) with binary-search daily lookup & linear interpolation | `who_standard_json_data_source.dart`, `who_standard_repository_impl.dart` |
| Production calculation: `GrowthCalculator` computes all 9 WHO indicators (`weightForLength`/`weightForHeight` via posture, `±0.7 cm` WHO adjustment, exact-day lookup, `SD23` tails) | `lib/features/measurement/domain/calculators/growth_calculator.dart` |
| Pure calculators & entities: `LMSCalculator` (`SD23`), `PercentileCalculator`, `BMICalculator`, `GrowthVelocityCalculator`, `Age` (UTC calendar days), `GrowthStatus` (WHO / Res. 2465 per-indicator cutoffs) | `lib/features/measurement/domain/` |
| Measurement capture: weight, length/height, posture (`Acostado`/`De pie` auto-suggested by age), head circumference, and collapsible advanced section (arm circumference, triceps/subscapular skinfolds) | `GrowthMeasurements`, `MeasurementViewModel` |
| Patient creation (name, birth date, sex) persisted on the device, empty roster on a new install | `PatientLocalDeviceRepository` over `LocalStore` (`shared_preferences`) |
| Age derived from the birth date only; the profile sheet never defaults the sex | `PatientProfileSheet`, `PatientProfile.fromBirthDate` |
| Results: one card per indicator with value, percentile, z-score and status; the 0–5 year coverage stated in the app bar | `ResultsPage`, `GrowthResultCard`, `CustomAppBar` |
| WHO reference curves (P3/P15/P50/P85/P97) with the child's trajectory | `GrowthCurveCalculator`, `fl_chart` |
| Measurements and results persisted locally; history newest first; a saved round reopens as reported | `MeasurementLocalDeviceRepository`, `HistoryViewModel` |
| Read-only sharing: 1-page A4 PDF report (`pdf`), offline plain-text QR (`qr_flutter`), and native share sheet (`share_plus` / `path_provider`) | `WhoResultPdfGenerator`, `DeviceResultShareChannel`, `ShareResultSheet` |
| Local professional profile: customizable name, specialty/email, avatar photo (`image_picker`), wired drawer (`UserProfileDrawer`), and optional PDF/QR attribution | `ProfileLocalDeviceRepository`, `DeviceProfilePhotoPicker`, `ProfileViewModel`, `EditProfileSheet` |
| Bundled WHO Expanded asset + integrity validator + WHO Anthro reference validation (`±0.004` SD / `±0.1` percentile) | `assets/data/who_standards.min.json`, `scripts/who/convert_who.py`, `who_anthro_validation_test.dart` |

### 3.2 Not implemented yet

- **No auth, network, or subscription code.** Profile customization is stored locally on-device; `ConsultationMockedRepository` remains unused mock data from pre-persistence history.

### 3.3 Data assets present

`assets/data/who_standards.min.json` is generated from the official WHO Expanded z-score tables (`0–1856` days for age-based indicators; `0.1 cm` for weight-for-length/height) across all nine indicators and both sexes. The Python pipeline (`scripts/who/`) validates integrity and writes `scripts/who/who_standards.min.json` while the app reads `assets/data/`; regeneration requires copying it (`cp scripts/who/who_standards.min.json assets/data/who_standards.min.json`, see §13).

## 4. Scope

### 4.1 In scope (MVP — full BRD §2.3 flow)

> Patient → measurement → WHO calculation → result → history → PDF/share

1. Create a patient (BRD §2.3.1).
2. Record measurements during a consultation, fully offline (§2.3.2).
3. Calculate available WHO metrics — percentile, z-score, and the WHO reference band used (§2.3.3).
4. Present results to the professional, including the reference range applied (§2.3.4, RN-004).
5. Persist measurements and results locally (§2.3.5, RN-001).
6. Query a patient's history (§2.3.6, RN-006).
7. Generate a read-only PDF (§2.3.7, RN-007, RN-008).
8. Share a result via QR / device share sheet (§2.3.8, BR-004).

### 4.2 In scope (post-MVP, defined here, built later)

- Two subscription tiers — Standard and Premium (Complete) — and their differentiated benefits (BR-006, BRD §3). The plan and metric classification that differentiates them is fixed in §10.
- Manual / automatic WHO standards sync (RN-011, BRD §2.1).
- Backups and cross-device restore (BR-008, C-003, C-006).

### 4.3 Out of scope

- A parent-facing app or any web/desktop patient product (BRD §2.2).
- Replacing a full medical record (BRD §2.2).
- **Growth velocity as a standard metric inside the WHO data pipeline** (BRD §2.2). The absolute unit calculation exists as a tested calculator, but a velocity *percentile* is not computable from the bundled tables and is explicitly excluded (see §9.6).
- Parent write access (RN-012).

### 4.4 Assumptions

Carried from BRD §2.4: the professional is the sole writer; measurements and WHO calculations run locally; parents need no install to receive a result; cloud services are complementary to the offline core.

### 4.5 Dependencies

WHO data and licensing (`assets/data/WHO_ATTRIBUTION.md`, C-004); Google Play / App Store for distribution and billing (C-005); cloud infrastructure for accounts, backup, sync (OQ-5).

## 5. Product requirements

| ID | Product requirement | Traces to |
| --- | --- | --- |
| PR-001 | The app records a patient's measurements during a consultation with no network and no data loss. | BR-001, RN-001, C-001 |
| PR-002 | The app computes WHO percentiles and z-scores on-device from the bundled standards. | BR-002, RN-002, C-001 |
| PR-003 | For each calculation the app shows the professional which WHO reference/range was used. | RN-004, BRD §2.1 |
| PR-004 | Measurements and results persist locally and remain available offline. | RN-001, RN-006, C-001 |
| PR-005 | The app maintains and displays a per-patient history of measurements. | BR-005, RN-006 |
| PR-006 | The app produces a read-only shareable result (PDF + QR / device share) that a parent can receive without an account. | BR-004, RN-007, RN-008 |
| PR-007 | WHO metrics and advanced capabilities are gated by the contracted plan (Standard vs. Premium / Complete, §10). | BR-003, BR-006, BRD §3 |
| PR-008 | The app can create a patient and associate all measurements/results to them. | RN-003, BRD §2.3.1 |
| PR-009 | Standards update from a product-controlled source; a pending update never breaks the installed version's offline operation. | RN-011 |
| PR-010 | A professional's account determines plan access and, on another device, the recoverable data set. | RN-009, RN-010, BR-008 |

## 6. User stories

- **US-001** — As a pediatrician, I want to record weight, length/height, head circumference, arm circumference, and skinfolds during a consultation with no connection, so nothing is lost. (PR-001)
- **US-002** — As a pediatrician, I want the app to compute WHO percentile and z-score on the spot, so I can interpret growth immediately. (PR-002)
- **US-003** — As a pediatrician, I want each result to state the WHO reference/range applied, so I know the standard behind the number. (PR-003)
- **US-004** — As a pediatrician, I want measurements saved locally, so I can recover them after a restart, still offline. (PR-004)
- **US-005** — As a pediatrician, I want a child's measurement history, so I can see the growth trajectory. (PR-005)
- **US-006** — As a pediatrician, I want a read-only PDF and a QR/share of a result, so I can hand the parent a clear summary. (PR-006)
- **US-007** — As a pediatrician, I want to create a new patient, so a first-time child enters the workflow. (PR-008)
- **US-008** — As a professional on a given plan, I want the plan's metrics and sharing limits enforced, so entitlements are consistent. (PR-007)
- **US-009** — As a professional, I want to receive standards updates from a controlled source without losing offline use, so my reference data stays current. (PR-009)
- **US-010** — As a professional, I want my data recoverable on another device per my plan, so continuity is preserved. (PR-010)

## 7. Functional requirements

### 7.1 Patient management

| ID | Requirement | Traces to |
| --- | --- | --- |
| FR-001 | The app can create a patient with name, birth date, and sex (`male`/`female`). | PR-008, RN-003 |
| FR-002 | The app can list and open existing patients. | PR-005, BRD §2.3.6 |
| FR-003 | Every measurement and result is bound to exactly one patient. | RN-003 |

### 7.2 Measurement capture

| ID | Requirement | Traces to |
| --- | --- | --- |
| FR-004 | The professional can record weight (kg), length/height (cm), head circumference (cm), arm circumference (cm), and triceps/subscapular skinfolds (mm). | PR-001, US-001 |
| FR-005 | Measurement input enforces the existing `MeasurementValidation` rules and blocks invalid entries. | PR-001 |
| FR-006 | The app derives the child's age in months from birth date and measurement date. | PR-002, RN-004 |
| FR-007 | **The birth date is the only age input the app accepts.** A patient resolved from the roster carries one; for a patient who is not in the roster the app asks for the birth date and the sex in a profile sheet and blocks the calculation while either is missing. No screen offers a free-text age field. | PR-002, RN-004, BRD C-001 |
| FR-008 | The profile sheet never pre-selects the sex and echoes the age derived from the confirmed birth date as read-only information, so the professional reviews the derived age before calculating. | PR-002, RN-004 |

### 7.3 WHO calculation (the core slice)

| ID | Requirement | Traces to |
| --- | --- | --- |
| FR-009 | For age-based indicators the app selects the WHO LMS row for the child's exact age using **linear interpolation** of `L`, `M`, and `S` between adjacent published rows (§9.2). | PR-002, RN-004 |
| FR-010 | For length/height-based indicators (`weightForLength`, `weightForHeight`) it selects the row for the measured length/height. | PR-002, RN-005 |
| FR-011 | The app converts LMS → z-score and → percentile using the existing `LMSCalculator` / `PercentileCalculator` on-device. | PR-002, RN-002 |
| FR-012 | The app computes BMI-for-age when weight and length/height are present. | PR-002 |
| FR-013 | The app reports a typed, user-visible error — never a silent empty result — when the patient's age/length falls outside WHO coverage. | PR-002, BRD C-004 |
| FR-014 | Each result carries the WHO indicator, sex, exact reference position, and the `l`/`m`/`s` values used. | PR-003, RN-004 |
| FR-015 | Length is used for 0–24 months and height for 24–60 months for the age-based length/height reference (RN-005); the app displays the resulting range. | PR-003, RN-005 |

### 7.4 Results presentation

| ID | Requirement | Traces to |
| --- | --- | --- |
| FR-016 | The results screen shows, per computed metric: the measured value, z-score, percentile, the WHO reference used, and the corresponding range/band. | PR-002, PR-003, BRD §2.1 |
| FR-017 | The results screen states the covered age range of the loaded standards. | PR-003, BRD §2.1 |

### 7.5 Persistence and history

| ID | Requirement | Traces to |
| --- | --- | --- |
| FR-018 | Measurements and computed results are stored locally and survive app restart. | PR-004, RN-001, NFR-003 |
| FR-019 | The app can list a patient's measurements ordered by date and show a growth trajectory. | PR-005, RN-006 |
| FR-020 | All core operations work with no network. | PR-001, PR-002, C-001 |

### 7.6 Sharing (read-only result)

| ID | Requirement | Traces to |
| --- | --- | --- |
| FR-021 | The app generates a read-only PDF for a result containing patient basics, measurement date, measurements, metrics, percentiles/z-scores, and the WHO reference used. | PR-006, RN-008, BRD §6 |
| FR-022 | The app shares a result via QR and the device share sheet; the shared content contains no write affordance. | PR-006, BR-004, RN-007, RN-012 |
| FR-023 | A parent can receive/view a result without a GrowthMD account. | PR-006, BRD §2.4 |

## 8. Non-functional requirements

| ID | Requirement | Traces to |
| --- | --- | --- |
| NFR-001 | Core flow (record → calculate → result → history → share) functions fully offline. | BR-007, C-001, C-003 |
| NFR-002 | Recording one measurement completes in under 1 minute. | BRD §1.5, BRD §8 |
| NFR-003 | No locally recorded measurement is silently lost. | BRD §1.5, RN-001 |
| NFR-004 | Local storage stays within the device footprint (C-002); bundled standards plus local records fit typical handset storage. | C-002 |
| NFR-005 | Patient data stored or backed up off-device is protected (C-006). | C-006 |
| NFR-006 | WHO-derived data retains its attribution/licensing notice (`assets/data/WHO_ATTRIBUTION.md`). | C-004 |
| NFR-009 | Calculation correctness is validated against WHO reference percentiles within a defined tolerance (OQ-4). | PR-002 |

## 9. WHO calculation specification

This section fixes the calculation behavior the calculators and the (to-be-built) resolver must implement. It reflects decisions made with the project owner.

### 9.1 Daily WHO resolution and restricted LMS (decision)

Rather than interpolating between monthly rows, the app bundles the **official WHO Expanded z-score tables** (`0–1856` days for age-based indicators; `0.1 cm` resolution for length/height). Age-based lookups resolve by **exact calendar day** (`Age.fromDates` normalized to UTC calendar days, `0..1856`), eliminating monthly-snapping and neonatal interpolation error (including the day-730 recumbent / day-731 standing transition). Length/height lookups linearly interpolate `L`, `M`, and `S` between bracketing `0.1 cm` rows when an intermediate measurement is supplied.

For asymmetric WHO indicators (`weightForAge`, `bmiForAge`, `weightForLength`, `weightForHeight`, `armCircumferenceForAge`, `tricepsSkinfoldForAge`, `subscapularSkinfoldForAge`), `LMSCalculator.calculateZScore(..., restrictTails: true)` applies the official WHO 2006 `SD23` restricted tail linearization outside `[-3, +3]` SD instead of raw Box-Cox extrapolation.

### 9.2 Resolution by indicator axis

Coverage is derived from the value carried by each row, never from the JSON grouping key (AGENTS.md).

| Indicator | Axis | Coverage (verified in asset) |
| --- | --- | --- |
| `weightForAge` | day | 0–1856 |
| `lengthHeightForAge` | day | 0–1856 (`0–730` recumbent, `731–1856` standing) |
| `bmiForAge` | day | 0–1856 |
| `headCircumferenceForAge` | day | 0–1856 |
| `armCircumferenceForAge` | day | 91–1856 |
| `tricepsSkinfoldForAge` | day | 91–1856 |
| `subscapularSkinfoldForAge` | day | 91–1856 |
| `weightForLength` | length (cm) | 45.0–110.0 (step 0.1) |
| `weightForHeight` | height (cm) | 65.0–120.0 (step 0.1) |

`GrowthIndicator.lengthForAge` maps to the single combined WHO table `lengthHeightForAge` (recumbent length to 24 months, standing height from 24 months) — the one indicator-name override in `WhoStandardRepositoryImpl._indicatorKeys`.

### 9.3 Supported age range

The app supports **0–60 months** (BRD §2.1). Every page states that coverage in the shared app bar (`PERCENTILES OMS · 0–5 AÑOS`), which satisfies AC-011; the old `0–24 meses` badge is gone.

Because the app captures a birth date and never a typed age (FR-007), this range is enforced at capture time: the date picker is bounded to "today minus 60 months" through today, so a birth date that would place the child outside the published coverage cannot be selected, and the calculation itself stays guarded by the typed out-of-coverage failure (§9.4).

### 9.4 Out-of-coverage behavior

When an age or length falls outside WHO coverage for the requested indicator, the app surfaces a typed, user-visible error (existing `WhoStandardOutOfRangeException` / `WhoStandardsException`) naming the indicator, sex, requested value, and published coverage. It must never return an empty result or a silently wrong percentile (AGENTS.md; BRD C-004).

### 9.5 Per-requirement reference display

For each calculation the result records the WHO indicator, the sex, the exact interpolated position, and the `l`/`m`/`s` used, and the UI displays the corresponding range/band (RN-004, FR-014, FR-016).

### 9.6 Growth velocity

Absolute growth velocity (cm/month, kg/month) is computable with the existing `GrowthVelocityCalculator`. A velocity **percentile** is not: the bundled tables have no velocity LMS, and reusing the age-based tables for velocity would be clinically wrong. Velocity-as-metric stays out of the WHO pipeline (BRD §2.2) for the MVP.

### 9.7 Age is derived, never typed (decision)

The app never accepts a hand-entered age, and never offers an age field. A typed age is a rounded approximation — "8 months" could be anywhere from 8.0 to 8.99 months — and WHO standards move by month, so a rounded input silently scores the child against the wrong reference band. The only age input is therefore the **birth date**, and the age is derived at calculation time from the birth date and the measurement date (FR-006, FR-007).

Consequences, all of them intentional:

- A patient resolved from the roster is scored from the record: sex from the patient, age from the birth date. Nothing is asked for them.
- A patient who is not in the roster is captured through a profile sheet that asks for the birth date and the sex. The sheet blocks submission until both are supplied; the sex starts unselected because defaulting it would score the child against the other sex's reference.
- The age is shown next to the confirmed birth date as read-only derived information, so the professional sees exactly what the percentile was computed at before confirming.
- There is no fallback path that guesses either value. Missing demographics block the calculation; they are never defaulted, because a wrong-but-plausible percentile is worse than no percentile (BRD C-001).

## 10. Plan and metric classification (Standard vs. Premium / Complete)

Deferred by the BRD (§7) and reorganized into a two-tier model, per owner decision. Commercial validation of the split and final naming of the upper tier (`Premium` vs. `Complete`) remain open (OQ-2).

**Standard** — core offline clinical workflow and consultation productivity:

- `weightForAge`
- `lengthHeightForAge` (length ≤24 mo, height 24–60 mo)
- `headCircumferenceForAge`
- `weightForLength` / `weightForHeight`
- `bmiForAge`
- WHO reference curves (`P3`–`P97`) and local patient history
- Single-round read-only sharing via QR and PDF (or device share sheet)
- Local professional profile attribution, e-invoicing, and manual WHO standards sync

**Premium (Complete)** — cloud continuity, longitudinal sharing, and advanced anthropometry:

- Everything included in Standard
- `armCircumferenceForAge`
- `tricepsSkinfoldForAge`
- `subscapularSkinfoldForAge`
- Growth velocity (absolute only)
- Preferred-metric configuration and automated analysis
- Complete per-child longitudinal history and complete history sharing
- Automatic cloud backups, cross-device restore, and automatic WHO standards sync

The MVP ships all nine metrics; plan gating (PR-007) is enforced when subscriptions are built post-MVP.

## 11. Data and persistence requirements

- A local store holds patients, measurements, and computed results; it survives restart and works offline (FR-018, RN-001, NFR-003).
- Patients are created in-app (FR-001) and persisted locally.
- The birth date is stored per patient and is the sole age input; the age is derived on read and never persisted as a typed value (FR-006, FR-007, §9.7).
- Local data respects device storage limits (C-002, NFR-004); off-device backup, when added, is protected (C-006, NFR-005).
- WHO standards are bundled and regenerated only through the Python pipeline; the `scripts/who/` → `assets/data/` copy step is part of the release constraint (§13).

## 12. Acceptance criteria

| ID | Criterion (Given / When / Then) | Covers |
| --- | --- | --- |
| AC-001 | Given a new consultation, When the professional creates a patient with name, birth date, and sex, Then the patient is persisted and selectable. | FR-001 |
| AC-002 | Given a selected patient, When valid measurements are entered, Then they are accepted and bound to that patient. | FR-004, FR-005, FR-003 |
| AC-003 | Given a patient and a complete measurement set, When calculations run, Then percentile and z-score are produced on-device for each applicable WHO indicator. | FR-009, FR-011, US-002 |
| AC-004 | Given a measurement at a non-integer age, When calculated, Then LMS values are linearly interpolated from the bracketing WHO rows rather than snapped to the nearest row. | FR-009, §9.1 |
| AC-005 | Given the device is offline, When the professional records and calculates a measurement, Then the full flow completes without error. | NFR-001, PR-001 |
| AC-006 | Given the device is offline, When the professional opens history and generates a result, Then all work locally. | NFR-001, PR-005 |
| AC-007 | Given a recorded measurement, When the app is restarted, Then the measurement and its result are still present. | FR-018, NFR-003 |
| AC-008 | Given a patient with several measurements over time, When history is opened, Then measurements are listed in date order. | FR-019, RN-006 |
| AC-009 | Given a measurement outside WHO coverage (e.g., arm circumference at month 1), When calculated, Then a typed, visible error names the coverage gap — never a silent empty or default result. | FR-013, §9.4 |
| AC-010 | Given a known WHO test case, When calculated, Then the percentile matches the WHO reference within the agreed tolerance. | NFR-009, OQ-4 |
| AC-011 | Given any results/history screen, When viewed, Then the displayed age range reflects 0–60 months, not 0–24. | FR-017, §9.3 |
| AC-012 | Given a length ≤24 months, When the length/height reference is chosen, Then the length reference is used; for 24–60 months, the height reference is used. | FR-015, RN-005 |
| AC-013 | Given a computed result, When viewed, Then it displays the WHO indicator, reference used, z-score, and percentile. | FR-014, FR-016, PR-003 |
| AC-014 | Given a result, When the professional generates a PDF, Then a read-only PDF contains patient basics, date, measurements, metrics, percentiles/z-scores, and the WHO reference. | FR-021, RN-008 |
| AC-015 | Given a generated result, When shared via QR or the device share sheet, Then the shared content carries no write capability and needs no parent account to view. | FR-022, FR-023, RN-007, RN-012 |
| AC-016 | Given a patient who is not in the roster, When the professional calculates percentiles, Then the app asks for the birth date and the sex — never an age — and only calculates once both are supplied, scoring the WHO rows at the age derived from that birth date. | FR-006, FR-007, FR-008, §9.7 |
| AC-017 | Given the profile sheet, When the birth date is confirmed, Then the age it displays is derived from that date and cannot be edited, and the sex cannot be defaulted. | FR-008, §9.7 |

## 13. Technical considerations

These are implementation considerations, **not** product requirements. They reflect the current codebase and known traps.

- The offline core is implemented in Flutter/Dart with `provider` for state and `get_it` for dependency injection; view models are `ChangeNotifier`s. Persistence is `shared_preferences` behind the `LocalStore` contract, charts are `fl_chart`, PDF generation uses `pdf`, QR rendering uses `qr_flutter`, and sharing uses `share_plus` + `path_provider`.
- The WHO read path (`WhoStandardJsonDataSource` → `WhoStandardRepositoryImpl` → `WhoStandardRepository`) uses binary-search exact daily lookup (`day: 0..1856`) and linear interpolation for fractional positions (`0.1 cm` length/height); `GrowthCalculator` queries by `profile.age.days` (while recording `referencePosition` in months for chart/history compatibility) and `GrowthCurveCalculator` samples one day per month (`(month * Age.daysPerMonth).round()`).
- **Regeneration trap:** the Python pipeline validates integrity and writes `scripts/who/who_standards.min.json`, but the app reads `assets/data/who_standards.min.json`. These are tracked separately; regeneration requires an explicit `cp`, or stale clinical data ships silently.
- WHO data is not under MIT; `assets/data/WHO_ATTRIBUTION.md` must be preserved (C-004, NFR-006).

## 14. Open questions

- **OQ-1 — `S` interpolation space (Resolved).** Eliminated for age-based calculations by migrating to the official WHO Expanded daily tables (`0–1856` days). Sub-`0.1 cm` length/height queries use linear interpolation between adjacent `0.1 cm` rows.
- **OQ-2 — Commercial validation of §10.** The Standard vs. Premium (Complete) plan split is defined in §10, but pricing, trial design, and the final commercial name of the upper tier (`Premium` vs. `Complete`) must be validated before plan gating is built.
- **OQ-3 — PDF visual/content design (Resolved).** Resolved as a 1-page A4 report aligned with `DESIGN.md` (teal `#196B7C` header with embedded patient card, recorded measurements + posture note, indicators table in clinical order with value, percentile, z-score, status badge and per-indicator WHO 2006 reference, 5-band Z-score key, and WHO attribution + read-only offline footer). The QR encodes a plain-text Spanish clinical summary readable offline by any phone camera without an account.
- **OQ-4 — Validation tolerance (Resolved — Post-W6 audit complete).** Tightened Z-score validation from `±0.01` to `±0.004` SD against the official WHO Expanded z-score tables (`who_anthro_validation_test.dart`); across all 18 WHO Expanded XLSX tables (250,434 SD cells), 3-decimal table rounding produces a `0.003048` SD ceiling (`weightForLength`, male, `45.6 cm`, `SD3neg`). Retained `±0.1` percentile points because WHO's 3-decimal `SD0` rounding introduces up to `0.081970` percentile points (`weightForLength`, male, `46.4 cm`). Unrounded engine roundtrip (`LMSCalculator`) and CDF (`PercentileCalculator`) are separately verified to `±1e-12` SD and `±1e-5` percentile points.
- **OQ-5 — Backup and sync infrastructure.** BRD (§7) leaves backup/sync infrastructure open; not needed for the offline MVP.
- **OQ-6 — Commercial success indicators.** BRD (§7) defers final commercial success metrics; not needed for the MVP.

## 15. Traceability matrix and MVP exit

### 15.1 BR → PR coverage

| BR | PRs | MVP? |
| --- | --- | --- |
| BR-001 | PR-001, PR-004 | Yes |
| BR-002 | PR-002 | Yes |
| BR-003 | PR-007 | Metric set ships; gating post-MVP |
| BR-004 | PR-006 | Yes |
| BR-005 | PR-005 | Yes |
| BR-006 | PR-007 | Post-MVP (classification now fixed) |
| BR-007 | PR-001, PR-002, PR-004 | Yes |
| BR-008 | PR-010 | Post-MVP (needs account/cloud) |

### 15.2 MVP exit criteria

The MVP is validated when a pediatrician can, **fully offline**, complete: create patient → record measurement → calculate WHO percentile/z-score with the reference shown → save → view history → generate a read-only PDF and share it — in under 1 minute per measurement with zero data loss (BRD §8, NFR-002, NFR-003).

Calculation correctness is the gating dependency: OQ-1 and OQ-4 should be resolved before the WHO calculation slice is considered done.
