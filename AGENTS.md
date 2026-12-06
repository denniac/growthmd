# AGENTS.md

## Project

GrowthMD: Flutter app (Pediatric percentiles / WHO OMS growth calculator). Dart SDK `^3.12.2`, Flutter stable. App code is Spanish-facing UI; domain/repo naming is English.

## Commands

- `flutter run` — run the app (Linux desktop is the dev target).
- `flutter analyze` — lint + typecheck. Default `flutter_lints` (see `analysis_options.yaml`); no custom rules.
- `flutter test` — tests live in `test/`, mirroring the `lib/` layout. Covered: pure domain calculators (`LMSCalculator`, `PercentileCalculator`, `BMICalculator`, `GrowthVelocityCalculator`, `Age`), the WHO calculation (`GrowthCalculator`), the presentation view models, an adapter suite that exercises the WHO data source against the real bundled asset, and `test/app_shell_test.dart` for the provider wiring. Shared fakes live in `test/support/` (`FakeWhoStandardRepository` serves fixed medians so percentiles can be asserted exactly). Add tests for any new domain or view-model logic.
- `dart format` — no custom formatter config.
- WHO pipeline (Python): `scripts/who/.venv/bin/python scripts/who/download_who.py` then `convert_who.py` (deps in `scripts/who/requirements.txt`).
- `bash .agents/install-skills.sh` — bootstrap the official Flutter/Dart agent skills. Run this before any Flutter/Dart task if `.agents/skills/` is missing the upstream skills; it is idempotent, so running it blind is safe. See "Agent skills" below.

## Architecture

Hybrid layered layout following Flutter's official App Architecture guide (Compass pattern) under `lib/`:

- `lib/config/` — app-level dependency composition root (`dependencies.dart`, get_it).
- `lib/utils/` — pure cross-cutting utilities (`app_logger.dart`, the single shared `logger`; never declare a file-local `Logger()`, import this instead).
- `lib/domain/` — pure Dart domain layer grouped by type: `models/` (entities + `ResultReport`), `calculators/` (WHO LMS, percentiles, BMI, growth, curves, velocity), `repositories/` (abstract repository contracts), `exceptions/` (typed domain/storage exceptions). Never imports `data/`, `ui/`, or `config/`.
- `lib/data/` — data layer grouped by type: `models/` (JSON DTOs), `repositories/` (concrete local/WHO repository implementations), `services/` (`LocalStore` + `SharedPreferencesLocalStore`, WHO JSON data source, PDF generator, share channel, profile photo picker). Imports only `domain/`, `data/`, and `utils/`; never imports `ui/` or `config/`.
- `lib/ui/` — UI layer grouped by screen/feature:
  - `lib/ui/core/` — shared UI only: `themes/` (`app_theme.dart`, `color_shades.dart` with `lighten`/`darken`, `growth_status_visuals.dart`), `formatters/` (`patient_age_formatter.dart`), `widgets/` (`EmptyStateSliver`, `PageTitle`, `SexIcon`, `UnfocusOnTapOutside`, `MeasurementStatusBadge`, `NewMeasurementButton`). May import `domain/` and `utils/`, never `ui/shell/` or UI features.
  - `lib/ui/shell/` — bottom-navigation shell (`NavigationView`, `CustomScaffold`, `CustomAppBar`, `UserProfileBadge`).
  - `lib/ui/{measurement,results,history,profile}/` — feature UI modules with `view_models/`, `models/` (presentation mappers where needed), and `widgets/`. `lib/ui/profile/` holds the local professional profile UI (`ProfileViewModel`, `UserProfileDrawer`, `EditProfileSheet`, `ProfilePhotoActionSheet`, `AboutGrowthMdSheet`, `PrivacyPolicySheet`) wired into `CustomScaffold` and shared PDF/QR reports.

### State and dependency injection

- **get_it is the service locator only.** It builds the dependencies, registered in `lib/config/dependencies.dart`. It never hands them to widgets.
- **provider is the state management.** `main.dart` mounts a `MultiProvider` over the whole app; view models are obtained from the tree with `context.watch` / `context.read`.
- **No widget may call `getIt<T>()`.** If a widget needs a view model, read it from the context. If a view model does not exist yet, register it in `lib/config/dependencies.dart` and add it to the `MultiProvider`.
- View models are `ChangeNotifier`s that own session state and hold plain data. They must not import `dart:ui`, must not return `Widget`s, and must not import anything from `widgets/`. Colours, layout and formatting live in the view layer.
- Session state (the patient being measured, the committed result) lives in `MeasurementViewModel`, not in the navigation shell. Pass navigation *intent* down as a `VoidCallback`; do not pass data through the shell.
- The bottom-navigation shell (`lib/ui/shell/navigation_view.dart`) uses an `IndexedStack` so the three pages keep their state, and it owns only the selected index. It also owns the navigation intents: opening a saved round restores it in `MeasurementViewModel` and then switches to RESULTADOS, and selecting HISTORIAL forces `HistoryViewModel.loadMeasurements(force: true)` because a round saved since the last visit has to appear.
- **Storage is behind `LocalStore`.** `lib/data/services/local_store.dart` is the contract; `shared_preferences` is only an implementation. Repositories depend on the contract so their persistence paths run in tests with `test/support/fake_local_store.dart`, never the plugin.

### Measuring a patient

- A WHO percentile needs the child's **sex and age** (`PatientProfile`). A patient resolved from the roster already carries them, so `MeasurementViewModel.profile` derives them from the record (sex from the patient, age from the birth date through `Age.fromDates`). A name typed into the autocomplete that matches nobody carries neither: `requiresProfile` is then true and the view must ask, via `PatientProfileSheet`, for the birth date and sex before calling `calculatePercentiles`.
- Never default the sex. Picking one silently scores the child against the wrong reference; the sheet starts unselected and blocks submission until it is chosen.
- **The age is never typed, only derived from the birth date.** A typed age such as "8 months" hides up to a month of uncertainty and the WHO tables move by month, so a rounded input scores the child against the wrong band. `PatientProfileSheet` therefore captures a **birth date** with a `showDatePicker` bounded to `PatientProfile.maxMonths` (60) back through today, shows the derived age read-only next to it, and builds the profile with `PatientProfile.fromBirthDate`. Do not reintroduce an age field or a month stepper.
- `MeasurementViewModel.calculatePercentiles()` is the only entry point to the calculation. It returns a `GrowthCalculation`: navigate to the results only on `GrowthCalculationSuccess`, show `GrowthCalculationFailure.message` otherwise. A failed round clears `_result` so a stale percentile is never read as the answer for the current measurements.
- **Posture and advanced measurements (MEDIR).** `GrowthMeasurements` captures measurement posture (`Acostado` / `De pie`, auto-suggested from age `< 731` vs `>= 731` days, editable with the WHO `±0.7 cm` adjustment hint when overridden) and offers a collapsible `MEDICIONES AVANZADAS (OPCIONAL)` section for arm circumference and triceps/subscapular skinfolds.
- **A free-text patient becomes a record on their first round.** The profile sheet collects the birth date and sex, and the successful calculation registers the patient through `PatientRepository.createPatient`, so every saved measurement is bound to exactly one patient (FR-003). The roster is reloaded after success so the autocomplete offers the new patient immediately.
- **A failed save never hides a valid result.** `calculatePercentiles()` reports the WHO answer even when the store fails; `persistenceError` carries the message the view shows as a snackbar, and `openRecord` restores a saved round without recalculating it against newer standards.

### Reporting a result

- **One card per indicator, stacked vertically.** `GrowthResultCard` (`lib/ui/results/widgets/growth_result_card.dart`) is the only result card; there is no per-indicator variant, and there must never be a static list of cards in the results page. Build the list from the collection the calculation produced: one full-width card per computed indicator in a `Column`, separated by `GrowthResultCard.gap`, so an indicator that was not computed is simply absent instead of leaving an empty slot.
- **A card is one compact strip of a fixed height.** Every card is `GrowthResultCard.height` tall whatever it reports, so the list can be scanned for the flagged one. A long reading is answered inside the card, not by growing it: the measurement line is a `FittedBox(scaleDown)`, because a clipped number is a wrong number, and the indicator label ellipsises.
- **The card prints, it does not interpret.** It receives a `GrowthResultPresentation` and nothing else: no `GrowthPoint`, no `l`/`m`/`s`, no z-score as a number, no status decision. Indicator names, icons, units, decimals, the `P<1` rule and the clinical reading order (`GrowthIndicator.clinicalOrder`) live in `lib/ui/results/models/growth_result_presentation.dart`; the state→colour mapping lives in `GrowthStatusVisuals` (`lib/ui/core/themes/growth_status_visuals.dart`), in one place. Adding a WHO indicator or tightening a clinical limit must not require a change to the card.
- **What a card shows**, left to right: the indicator icon and name on the first line, then the measured value with its unit, the compact percentile and the z-score on one line (`9.5 kg · P65   Z +0.39`); the state is a `MeasurementStatusBadge` on the right, the same badge the history uses. The percentile is the compact `P65`, never `Percentil 65`.
- **The frame is one uniform 1px outline** in the state colour, on all four edges, and nothing is painted beside it: the state is the frame and the badge, and only those two.
- **Every indicator is read at one decimal, and a whole reading drops it** (`9.5 kg`, `9 kg`, never `9.0 kg`). BMI is not an exception.
- The results are read in the clinical order, never in the order the calculator emitted the points, so the list does not reshuffle when the calculation grows.
- **History is the saved rounds, not a generated list.** `HistoryViewModel` reads `MeasurementRepository.getAll()` (newest first) joined to the patient roster, and `MeasurementHistoryRow` formats the date, exact age, readings and the worst status of the round; the card stays a printer. Opening a row calls `MeasurementViewModel.openRecord` with the stored record, so a past percentile is shown as it was reported, and the shell then switches to RESULTADOS. A record whose patient was deleted falls back to `Paciente <id>` rather than disappearing.
- **Say a fact once.** The card states only what a reader needs to place *that* measurement, so a fact that belongs to the round lives outside it: the WHO coverage is stated once by the shared app bar (`PERCENTILES OMS (0–5 AÑOS)`), the patient's name, sex and calendar age once by the patient card under it (`ResultsPatientHeader`), and the WHO median a value was read against by the chart, which reads it off the reference month by month rather than from the one row the round scored. The patient card reads the committed `result.profile` (never the live `MeasurementViewModel.profile`, whose age re-derives from `clock()` on every read) and prints a calendar age, not the month count the standards are indexed by.

### Testing presentation code

- View models are plain Dart, so they are unit-tested directly under `test/ui/<feature>/view_models/`. Test the loading states, the error path, and that a failed load reports an error rather than an empty list.
- Presentation mappers are plain Dart too (`test/ui/<feature>/models/`): assert the formatting itself (whole values lose their decimals, the z-score keeps two decimals and a real minus sign, a percentile under one reads `P<1`) and the order, not just that a string came out.
- Widgets are tested with `WidgetTester` for the geometry and the state-dependent colours a reader relies on: every card is `GrowthResultCard.height` tall with a 1px frame whatever it reports, and the frame and the status badge all read the same status palette, resolved once per state in `GrowthStatusVisuals` from `lighten`/`darken` (`lib/ui/core/themes/color_shades.dart`) rather than recomputed in `build`. Measure contrast, do not eyeball it: the badge prints a state colour as small text, so the suite asserts the 4.5:1 the small type asks of for all three states.
- **Load the real faces for anything about type metrics.** `flutter test` substitutes a font whose every glyph is one em wide, so a widget test measures proportions rather than the widths the app paints. That is enough for "a level is not cut" and useless for "this value fits at the size it was set at", which is a question about real glyph widths: `test/support/real_fonts.dart` loads the shipped fonts so the card suite can pump the app theme.
- The results page is tested for the list itself (`results_page_test.dart`): one full-width card per computed indicator, a uniform `GrowthResultCard.gap`, the clinical order by position, and a card missing for an indicator that was not measured.
- `test/app_shell_test.dart` is the widget smoke test for the provider wiring and the `IndexedStack`; it registers in-memory patient/measurement repositories in get_it. Keep it passing: it catches the class of bug where a page silently loses its state. It also proves a calculated round reaches HISTORIAL.
- `HistoryViewModel` is unit-tested against fake measurement and patient repositories: newest-first rows, the worst state of a round, the fallback name for a missing patient, and the error path when either repository fails.
- The chart's trajectory is unit-tested at both ends: `GrowthChartDataBuilder` joins the saved points oldest first, counts them in both axes and does not duplicate the opened round, while `GrowthChartViewModel.show(..., trajectory:)` re-reads only when the round or the trajectory instance changes.

## WHO growth data

- App data: `assets/data/who_standards.min.json` (declared in `pubspec.yaml`), built from the official WHO Expanded z-score tables. Shape: `{indicator: {"female"|"male": {"<range>": [{l, m, s, day|length|height}]}}}` (`day: 0..1856` for age-based indicators; `0.1 cm` steps for `weightForLength`/`weightForHeight`).
- Indicator keys are the **WHO names**, not the Dart enum names. They differ in exactly one place: WHO publishes a single combined `lengthHeightForAge` table (recumbent length days `0–730`, standing height days `731–1856`), so `GrowthIndicator.lengthForAge` maps to `lengthHeightForAge`. `WhoStandardRepositoryImpl._indicatorKeys` holds that single override; every other indicator resolves via `indicator.name`.
- **The `<range>` grouping key is not a domain boundary.** Coverage must always be derived from the axis value carried by each row, never from the grouping key. See `_parseTable` in `who_standard_json_data_source.dart`.
- The read path is wired: `WhoStandardJsonDataSource` (adapter, binary search with exact match + linear interpolation) → `WhoStandardRepositoryImpl` (adapter) → `WhoStandardRepository` (domain). `GrowthCalculator` (`domain/calculators/`) computes all 9 WHO indicators when supplied: age-based indicators query by **exact day** (`profile.age.days`) and record `referencePosition` in **months** (`profile.months`); `weightForLength` (`< 731` days) and `weightForHeight` (`>= 731` days) query by `effectiveHeightCm` (applying WHO `±0.7 cm` when `lengthPosition` differs from the age-standard posture). Scoring uses `LMSCalculator` (`restrictTails: indicator.usesRestrictedLms` for `SD23` when `|z| > 3`) + `PercentileCalculator`, and `GrowthStatus.fromZScore(..., indicator:)` applies WHO / Res. 2465 per-indicator cutoffs. `Age.fromDates` normalizes inputs to pure UTC calendar days.
- **Two readers of the standards, two questions.** `GrowthCalculator` answers "where does this child sit on this day" (exact day, one percentile). `GrowthCurveCalculator` answers "what does the reference look like across ages" (samples one day per month via `(month * Age.daysPerMonth).round()`, returning the P3/P15/P50/P85/P97 band values). A band value is the published distribution inverted — `LMSCalculator.calculateValue` fed `PercentileCalculator.zFromPercentile` — never a percentile computed from a measurement, so a curve cannot drift from the percentiles a round reported. `zFromPercentile` bisects the same CDF `fromZScore` uses, so the two are exact inverses of each other.
- A charted curve needs **every month**, not the one the child was measured at: `fl_chart` paints no line for a series of one spot. `GrowthChartViewModel` (presentation) owns the load, the indicator selection and the error, and `GrowthChartSection` triggers it from `initState`/`didUpdateWidget` through a post-frame callback — a load publishes state, and a widget cannot mark its provider dirty mid-build. It never keeps a stale curve: after a failed or superseded read `data` is null and the reader is told why.
- **One descriptor per series.** `GrowthChartConvention` (`lib/ui/results/widgets/growth_chart/growth_chart_series.dart`) says how a series is painted, and the bars, the legend and the readout are all built from it: the mark beside a tooltip row is the line the chart draws, and the child's dot is the dot. Add a series there, never a colour in a widget. The child is a dot for one round and a line once `patientTrajectory` has more than one point; `strokeWidthFor(data)` is the only place that decision lives. `fl_chart`'s own tooltip cannot be used for the readout — it paints text through a `TextPainter`, which asserts on a `WidgetSpan` — so `GrowthChart` draws it and keeps it inside the chart. `GrowthChart` sets `handleBuiltInTouches: false`, uses persistent tap/drag month selection with a month header (`Mes <n>`), pins indicator spots manually, and dismisses via `TapRegion(onTapOutside: ...)`.
- **Both axes follow the curve, never a per-indicator constant.** The bands grow with age — the height P97 reaches 118.7 cm by 60 months — so a fixed ceiling draws the top of the reference off the chart while still painting it as if the standard ended there. `GrowthChartDataBuilder` reads `minValue`/`maxValue` off the plotted bands *and the patient's own point* (a child below P3 is charted outside the band on purpose) and rounds them outward to the label interval, which is the only thing `GrowthChartScales` still holds.
- Missing data is always a typed failure (`WhoStandardsException` in `lib/domain/exceptions/measurement_exceptions.dart`), never an empty list: a silent empty result is indistinguishable from a valid one and would yield a wrong percentile. A *curve* is the one place an empty result is legitimate — the published coverage simply ended — so `GrowthCurveCalculator` stops there, and only a range with no published month at all raises the typed failure.
- Age range: the bundled data covers 0–60 months, and the app bar subtitle (`PERCENTILES OMS (0–5 AÑOS)`) says the same. `PatientProfileSheet` bounds the birth date picker so the derived age cannot fall outside that coverage, and `PatientProfile.fromBirthDate` rejects an out-of-coverage age instead of calculating against a missing standard. The chart is not fixed to the mockup's 0–24: `GrowthChartDataBuilder` widens the axis past an older child and thins the X labels so their density stays constant.

## WHO data pipeline gotchas

- `scripts/who/download_who.py` downloads the official WHO Expanded z-score XLSX tables into `scripts/who/downloads/<indicator>/`. It is intentionally strict: if a required filename is missing/renamed on the WHO site, it fails loudly. Velocity standards are intentionally skipped.
- `scripts/who/convert_who.py` reads the downloaded XLSX, runs the automated integrity validator (`validate_standards`, also runnable via `--validate <path>`), and writes `scripts/who/who_standards.min.json` — **but the app reads `assets/data/who_standards.min.json`**. These are tracked as separate files; `scripts/who/*.json` is gitignored, so you must `cp scripts/who/who_standards.min.json assets/data/who_standards.min.json` after regenerating. Their checksums currently match.
- Never edit the `.min.json` by hand; regenerate it from the pipeline.

## Local storage

- Patient rosters start empty on a new installation. `PatientLocalDeviceRepository` stores in-app records in `LocalStore` (integer IDs starting at `1000000001`, ISO `birthDate`, `sex`=`male|female`).
- Measurements are saved as JSON under `growthmd.measurements.v1`, with the record's id, patient id, raw readings and the full `GrowthResult` it produced. `getAll()` is newest first; `getForPatient()` is oldest first for the trajectory.

## Agent skills

Official Flutter/Dart skills [](https://docs.flutter.dev/ai/get-started) live in `.agents/skills/`, the Agent Skills convention directory that compatible agents auto-load. They are **not** committed: `.agents/skills-lock.json` is the source of truth.

- `bash .agents/install-skills.sh` — installs what is missing (restores from `.agents/skills-lock.json` when present). Safe to run repeatedly.
- `bash .agents/install-skills.sh --check` — exit 1 if any locked skill is absent.

Before a Flutter or Dart task, run `--check`. If it fails, run the install and tell the user to restart their agent session — skills load at startup.

## Language

All code written in this project must be in English — code, identifiers, comments, documentation, `README.md`, `AGENTS.md`, and config files. The exceptions are `docs/BRD.md`, which stays in Spanish for now, and the unmaintained briefs in `docs/archive/`, which are kept as written.

## Memory

`MEMORY.md` is the progress log: one row per work item with its status (Done / In progress / Blocked / Not started), the outcome or the next step, and the open decisions that block it. Read it before planning new work, and update it in the same change that advances a work item — never in a separate "update docs" pass.

- **It never exceeds 100 lines.** When it would, collapse the `Done` rows to their one-line outcome and keep detail only for in-progress and blocked items.
- A row is only `Done` when `dart format lib test`, `flutter analyze` and `flutter test` are green, and the outcome line records the verification that actually ran.
- `docs/archive/` holds the delivered implementation briefs (the original WHO backlog, the chart, card-row and z-score specs). They are unmaintained and partly contradicted by the code; never treat them as a spec. `MEMORY.md` is the status of record, and this file and `DESIGN.md` hold the rules.
- `docs/MVP_COMPLETION_CHECKLIST.md` is the MVP acceptance list; tick an item there in the same change that marks its work item `Done` here.
- Standing rules stay here, never there: architecture, WHO data handling and design tokens belong in this file, only the state of the work belongs in `MEMORY.md`.

## Misc

- New fonts/images/data assets must be added to `pubspec.yaml` under `flutter: assets:` / `fonts:`. Fonts in use: DM Sans and JetBrains Mono (variable fonts). Inter is declared in `pubspec.yaml` but unused; do not introduce it (see `DESIGN.md` §1).
- WHO-derived data is not under MIT; see `assets/data/WHO_ATTRIBUTION.md` for provenance/licensing. Always preserve this attribution file when regenerating data.
