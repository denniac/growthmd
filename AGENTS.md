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

Feature-first layout under `lib/`:

- `lib/core/` — shared: `di/` (get_it), `storage/` (`LocalStore` + its `shared_preferences` implementation), `ui/theme/` (including `color_shades.dart`, the `lighten`/`darken` pair any palette derives its tints with), `ui/widgets/`.
- `lib/features/<feature>/{domain,application,adapter,presentation}` — `domain` (entities + repository interfaces), `application` (repository contracts + feature exceptions), `adapter` (implementations), `presentation` (`models/` presentation mappers, `viewmodel/` + `view/` with `widgets/`).
- `lib/core/logging/app_logger.dart` — the single shared `logger`. Never declare a file-local `Logger()`; import this instead.

### State and dependency injection

- **get_it is the service locator only.** It builds the dependencies, registered in `lib/core/di/injection.dart`. It never hands them to widgets.
- **provider is the state management.** `main.dart` mounts a `MultiProvider` over the whole app; view models are obtained from the tree with `context.watch` / `context.read`.
- **No widget may call `getIt<T>()`.** If a widget needs a view model, read it from the context. If a view model does not exist yet, register it in `injection.dart` and add it to the `MultiProvider`.
- View models are `ChangeNotifier`s that own session state and hold plain data. They must not import `dart:ui`, must not return `Widget`s, and must not import anything from `presentation/view/`. Colours, layout and formatting live in the view layer.
- Session state (the patient being measured, the committed result) lives in `MeasurementViewModel`, not in the navigation shell. Pass navigation *intent* down as a `VoidCallback`; do not pass data through the shell.
- The bottom-navigation shell (`core/ui/widgets/navigation_bar.dart`) uses an `IndexedStack` so the three pages keep their state, and it owns only the selected index. It also owns the navigation intents: opening a saved round restores it in `MeasurementViewModel` and then switches to RESULTADOS, and selecting HISTORIAL forces `HistoryViewModel.loadMeasurements(force: true)` because a round saved since the last visit has to appear.
- **Storage is behind `LocalStore`.** `core/storage/local_store.dart` is the contract; `shared_preferences` is only an implementation. Repositories depend on the contract so their persistence paths run in tests with `test/support/fake_local_store.dart`, never the plugin.

### Measuring a patient

- A WHO percentile needs the child's **sex and age** (`PatientProfile`). A patient resolved from the roster already carries them, so `MeasurementViewModel.profile` derives them from the record (sex from the patient, age from the birth date through `Age.fromDates`). A name typed into the autocomplete that matches nobody carries neither: `requiresProfile` is then true and the view must ask, via `PatientProfileSheet`, before calling `calculatePercentiles`.
- Never default the sex. Picking one silently scores the child against the wrong reference; the sheet starts unselected and blocks submission until it is chosen.
- **The age is never typed, only derived from the birth date.** A typed age such as "8 months" hides up to a month of uncertainty and the WHO tables move by month, so a rounded input scores the child against the wrong band. `PatientProfileSheet` therefore captures a **birth date** with a `showDatePicker` bounded to `PatientProfile.maxMonths` (60) back through today, shows the derived age read-only next to it, and builds the profile with `PatientProfile.fromBirthDate`. Do not reintroduce an age field or a month stepper.
- `MeasurementViewModel.calculatePercentiles()` is the only entry point to the calculation. It returns a `GrowthCalculation`: navigate to the results only on `GrowthCalculationSuccess`, show `GrowthCalculationFailure.message` otherwise. A failed round clears `_result` so a stale percentile is never read as the answer for the current measurements.
- **A free-text patient becomes a record on their first round.** The profile sheet collects the birth date and sex, and the successful calculation registers the name through `PatientRepository.createPatient`, so every saved measurement is bound to exactly one patient (FR-003). The roster is reloaded after success so the autocomplete offers the new patient immediately.
- **A failed save never hides a valid result.** `calculatePercentiles()` reports the WHO answer even when the store fails; `persistenceError` carries the message the view shows as a snackbar, and `openRecord` restores a saved round without recalculating it against newer standards.

### Reporting a result

- **One card per indicator, in one horizontal row.** `GrowthResultCard` (`presentation/view/widgets/`) is the only result card; there is no per-indicator variant, and there must never be a static list of cards in the results page. Build the row from the collection the calculation produced: one `Expanded` per indicator inside a `Row`, so the cards share the available width instead of the page choosing four fixed slots an indicator that is not computed would leave empty.
- **The row never wraps.** The four (then as many as the round computes) cards stay on one line on every surface, so a round is comparable across at a glance. `GrowthResultCard.height` is what bounds the `Row` and lets it `stretch` every card to the same height. A narrow surface is answered inside the card, not by breaking the row: each level is a `FittedBox(scaleDown)`, because a clipped number is a wrong number. A round that computes more indicators than fit is a decision to revisit with W5, not something to silently wrap.
- **The card prints, it does not interpret.** It receives a `GrowthResultPresentation` and nothing else: no `GrowthPoint`, no `l`/`m`/`s`, no z-score as a number, no status decision. Indicator names, units, decimals, the `P<1` rule and the clinical reading order (`GrowthIndicator.clinicalOrder`) live in `presentation/models/growth_result_presentation.dart`; the state→colour mapping lives in `GrowthStatusVisuals`, in one place. Adding a WHO indicator or tightening a clinical limit must not require a change to the card.
- **A card is four levels and nothing else**, in this hierarchy: the indicator name (12 w600), the measured value with its unit attached (24 w700, the largest thing on it), the percentile beside the z-score on one line (13 w500, `P65   Z +0.39`), and the interpretation (12 w600, a painted dot and a word in the state colour). The percentile is the compact `P65`, never `Percentil 65`: the card is narrow enough for one word before the value.
- **The frame is one uniform 1px outline** in the state colour, on all four edges, and nothing is painted beside it. It used to carry a 4px status bar down the left edge, which was one state in two voices and cost the value the room it needed; the state is now the frame and the interpretation, and only those two.
- **Every indicator is read with one decimal.** BMI was the exception and the exception cost more than it bought: `15.57 kg/m²` was the only line of a round long enough to be scaled down, so its value was read a size smaller than every other card's — a rounding of the type, not of the measurement. The same argument abbreviates `PERÍMETRO CEFÁLICO / EDAD` to `P. CEF. / EDAD` (and `P. BRAZAL / EDAD`): a card names itself with a string it can hold.
- The results are read in the clinical order, never in the order the calculator emitted the points, so the row does not reshuffle when the calculation grows.
- **History is the saved rounds, not a generated list.** `HistoryViewModel` reads `MeasurementRepository.getAll()` (newest first) joined to the patient roster, and `MeasurementHistoryRow` formats the date, exact age, readings and the worst status of the round; the card stays a printer. Opening a row calls `MeasurementViewModel.openRecord` with the stored record, so a past percentile is shown as it was reported, and the shell then switches to RESULTADOS. A record whose patient was deleted falls back to `Paciente <id>` rather than disappearing.
- **Say a fact once.** The card states only what a reader needs to place *that* measurement, so a fact that belongs to the round rather than to a measure lives outside it: the reference position the standard was read at is stated once by the results band (`ResultsPatientHeader`), because every age-based indicator of a round shares it, and the WHO median a value was read against is stated by the chart, which reads it off the reference month by month rather than from the one row the round scored. The band reads the committed `result.profile` (never the live `MeasurementViewModel.profile`, whose age re-derives from `clock()` on every read) and prints a calendar age, not the month count the standards are indexed by.

### Testing presentation code

- View models are plain Dart, so they are unit-tested directly under `test/features/<feature>/presentation/viewmodel/`. Test the loading states, the error path, and that a failed load reports an error rather than an empty list.
- Presentation mappers are plain Dart too (`test/features/<feature>/presentation/models/`): assert the formatting itself (whole values lose their decimals, the z-score keeps two decimals and a real minus sign, a percentile under one reads `P<1`) and the order, not just that a string came out.
- Widgets are tested with `WidgetTester` for the geometry and the state-dependent colours a reader relies on: the card is 145 tall with a 17 radius, a 1px frame and 16 of padding whatever it reports, and the frame and the interpretation all read the same status palette, resolved once per state in `GrowthStatusVisuals` from `lighten`/`darken` (`core/ui/theme/color_shades.dart`) rather than recomputed in `build`. Measure contrast, do not eyeball it: the interpretation is the one element that prints a state colour as text on white, so the suite asserts the 4.5:1 the small type asks of for all three states.
- **Load the real faces for anything about type metrics.** `flutter test` substitutes a font whose every glyph is one em wide, so a widget test measures proportions rather than the widths the app paints. That is enough for "a level is not cut" and useless for "this value is read at the same size as the one next to it", which is a question about real glyph widths: `test/support/real_fonts.dart` loads the shipped fonts and the card suite pumps the app theme, because a level measured in one face and painted in another reports the line height of the taller of the two.
- The results page is tested for the row itself (`results_page_test.dart`): one line, equal widths, a uniform `GrowthResultCard.gap`, the clinical order by position, and a card missing for an indicator that was not measured.
- `test/app_shell_test.dart` is the widget smoke test for the provider wiring and the `IndexedStack`; it registers in-memory patient/measurement repositories in get_it. Keep it passing: it catches the class of bug where a page silently loses its state. It also proves a calculated round reaches HISTORIAL.
- `HistoryViewModel` is unit-tested against fake measurement and patient repositories: newest-first rows, the worst state of a round, the fallback name for a missing patient, and the error path when either repository fails.
- The chart's trajectory is unit-tested at both ends: `GrowthChartDataBuilder` joins the saved points oldest first, counts them in both axes and does not duplicate the opened round, while `GrowthChartViewModel.show(..., trajectory:)` re-reads only when the round or the trajectory instance changes.

## WHO growth data

- App data: `assets/data/who_standards.min.json` (declared in `pubspec.yaml`). Shape: `{indicator: {"female"|"male": {"<range>": [{l, m, s, month|length|height}]}}}`.
- Indicator keys are the **WHO names**, not the Dart enum names. They differ in exactly one place: WHO publishes a single combined `lengthHeightForAge` table (recumbent length to 24 months, standing height from 24 months), so `GrowthIndicator.lengthForAge` maps to `lengthHeightForAge`. `WhoStandardRepositoryImpl._indicatorKeys` holds that single override; every other indicator resolves via `indicator.name`.
- **The `<range>` grouping key is not a domain boundary.** It records which WHO spreadsheet a row came from, and disagrees with the published coverage: `weightForLength` sits under `0-24` but spans 45–110 cm, `weightForHeight` under `24-60` but spans 65–120 cm, `armCircumferenceForAge` under `36-60` but spans 3–60 months. Coverage must always be derived from the axis value carried by each row, never from the grouping key. See `_parseTable` in `who_standard_json_data_source.dart`.
- The read path is wired: `WhoStandardJsonDataSource` (adapter) → `WhoStandardRepositoryImpl` (adapter) → `WhoStandardRepository` (domain). `GrowthCalculator` (`domain/calculators/`) scores one round: it resolves one row per indicator and converts it with `LMSCalculator` + `PercentileCalculator` into a `GrowthPoint` (indicator, sex, value, reference position, `l`/`m`/`s`, z-score, percentile). It only computes the age-based indicators; the length-based ones need to know whether the child was measured lying down or standing, which is not recorded yet.
- **Two readers of the standards, two questions.** `GrowthCalculator` answers "where does this child sit at this age" (one row, one percentile). `GrowthCurveCalculator` answers "what does the reference look like across ages" (a row per month, the P3/P15/P50/P85/P97 band values). A band value is the published distribution inverted — `LMSCalculator.calculateValue` fed `PercentileCalculator.zFromPercentile` — never a percentile computed from a measurement, so a curve cannot drift from the percentiles a round reported. `zFromPercentile` bisects the same CDF `fromZScore` uses, so the two are exact inverses of each other.
- A charted curve needs **every month**, not the one the child was measured at: `fl_chart` paints no line for a series of one spot. `GrowthChartViewModel` (presentation) owns the load, the indicator selection and the error, and `GrowthChartSection` triggers it from `initState`/`didUpdateWidget` through a post-frame callback — a load publishes state, and a widget cannot mark its provider dirty mid-build. It never keeps a stale curve: after a failed or superseded read `data` is null and the reader is told why.
- **One descriptor per series.** `GrowthChartConvention` (`presentation/widgets/growth_chart/growth_chart_series.dart`) says how a series is painted, and the bars, the legend and the readout are all built from it: the mark beside a tooltip row is the line the chart draws, and the child's dot is the dot. Add a series there, never a colour in a widget. The child is a dot for one round and a line once `patientTrajectory` has more than one point; `strokeWidthFor(data)` is the only place that decision lives. `fl_chart`'s own tooltip cannot be used for the readout — it paints text through a `TextPainter`, which asserts on a `WidgetSpan` — so `GrowthChart` draws it and keeps it inside the chart.
- **Both axes follow the curve, never a per-indicator constant.** The bands grow with age — the height P97 reaches 118.7 cm by 60 months — so a fixed ceiling draws the top of the reference off the chart while still painting it as if the standard ended there. `GrowthChartDataBuilder` reads `minValue`/`maxValue` off the plotted bands *and the patient's own point* (a child below P3 is charted outside the band on purpose) and rounds them outward to the label interval, which is the only thing `GrowthChartScales` still holds.
- Missing data is always a typed failure (`WhoStandardsException` in `features/measurement/application/exceptions.dart`), never an empty list: a silent empty result is indistinguishable from a valid one and would yield a wrong percentile. A *curve* is the one place an empty result is legitimate — the published coverage simply ended — so `GrowthCurveCalculator` stops there, and only a range with no published month at all raises the typed failure.
- Age range: the bundled data covers 0–60 months, and the UI badge says the same. `PatientProfileSheet` bounds the birth date picker so the derived age cannot fall outside that coverage, and `PatientProfile.fromBirthDate` rejects an out-of-coverage age instead of calculating against a missing standard. The chart is not fixed to the mockup's 0–24: `GrowthChartDataBuilder` widens the axis past an older child and thins the X labels so their density stays constant.

## WHO data pipeline gotchas

- `scripts/who/download_who.py` downloads WHO XLSX into `scripts/who/downloads/<indicator>/`. It is intentionally strict: if a required filename is missing/renamed on the WHO site, it fails loudly. Velocity standards are intentionally skipped.
- `scripts/who/convert_who.py` reads the downloaded XLSX and writes `scripts/who/who_standards.min.json` — **but the app reads `assets/data/who_standards.min.json`**. These are tracked as separate files; `scripts/who/*.json` is gitignored, so you must `cp scripts/who/who_standards.min.json assets/data/who_standards.min.json` after regenerating. Their checksums currently match.
- Never edit the `.min.json` by hand; regenerate it from the pipeline.

## Mock data

- Patients are seeded from `assets/data/patients.json` (integer IDs starting at `1000000001`, ISO `birthDate`, `sex`=`male|female`): `PatientLocalDeviceRepository` copies the bundle into `LocalStore` on first read, then the store is the source of truth and new patients are appended there. Consultations (`ConsultationMockedRepository`) remain generated mock data but no longer feed the history.
- Measurements are saved as JSON under `growthmd.measurements.v1`, with the record's id, patient id, raw readings and the full `GrowthResult` it produced. `getAll()` is newest first; `getForPatient()` is oldest first for the trajectory.

## Agent skills

Official Flutter/Dart skills [](https://docs.flutter.dev/ai/get-started) live in `.agents/skills/`, the Agent Skills convention directory that compatible agents auto-load. They are **not** committed: `.agents/skills-lock.json` is the source of truth.

- `bash .agents/install-skills.sh` — installs what is missing (restores from `.agents/skills-lock.json` when present). Safe to run repeatedly.
- `bash .agents/install-skills.sh --check` — exit 1 if any locked skill is absent.

Before a Flutter or Dart task, run `--check`. If it fails, run the install and tell the user to restart their agent session — skills load at startup.

## Language

All code written in this project must be in English — code, identifiers, comments, documentation, `README.md`, `AGENTS.md`, and config files. The single exception is `docs/BRD.md`, which stays in Spanish for now.

## Memory

`MEMORY.md` is the progress log: one row per work item with its status (Done / In progress / Blocked / Not started), the outcome or the next step, and the open decisions that block it. Read it before planning new work, and update it in the same change that advances a work item — never in a separate "update docs" pass.

- **It never exceeds 100 lines.** When it would, collapse the `Done` rows to their one-line outcome and keep detail only for in-progress and blocked items.
- A row is only `Done` when `dart format lib test`, `flutter analyze` and `flutter test` are green, and the outcome line records the verification that actually ran.
- `Trabajo pendiente — Cálculos y data OMS para MVP.md` is the original, unmaintained backlog for the WHO calculation phase. `MEMORY.md` is the status of record for it.
- Standing rules stay here, never there: architecture, WHO data handling and design tokens belong in this file, only the state of the work belongs in `MEMORY.md`.

## Misc

- New fonts/images/data assets must be added to `pubspec.yaml` under `flutter: assets:` / `fonts:` (fonts in use: DM Sans, JetBrains Mono, Inter — all variable fonts).
- WHO-derived data is not under MIT; see `assets/data/WHO_ATTRIBUTION.md` for provenance/licensing. Always preserve this attribution file when regenerating data.
