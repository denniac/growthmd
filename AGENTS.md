# AGENTS.md

## Project

GrowthMD: Flutter app (Pediatric percentiles / WHO OMS growth calculator). Dart SDK `^3.12.2`, Flutter stable. App code is Spanish-facing UI; domain/repo naming is English.

## Commands

- `flutter run` — run the app (Linux desktop is the dev target).
- `flutter analyze` — lint + typecheck. Default `flutter_lints` (see `analysis_options.yaml`); no custom rules.
- `flutter test` — no `test/` directory exists yet; add tests here when writing any.
- `dart format` — no custom formatter config.
- WHO pipeline (Python): `scripts/who/.venv/bin/python scripts/who/download_who.py` then `convert_who.py` (deps in `scripts/who/requirements.txt`).
- `bash .agents/install-skills.sh` — bootstrap the official Flutter/Dart agent skills. Run this before any Flutter/Dart task if `.agents/skills/` is missing the upstream skills; it is idempotent, so running it blind is safe. See "Agent skills" below.

## Architecture

Feature-first layout under `lib/`:

- `lib/core/` — shared: `di/` (get_it), `ui/theme/`, `ui/widgets/`.
- `lib/features/<feature>/{domain,application,adapter,presentation}` — `domain` (entities + repository interfaces), `application` (repository contracts), `adapter` (implementations), `presentation` (viewmodels, pages, widgets).

Dependencies are registered in `lib/core/di/injection.dart` (get_it, wired from `main.dart`). Register any new repository/service/viewmodel there.

## WHO growth data

- App data: `assets/data/who_standards.min.json` (declared in `pubspec.yaml`). Shape: `{indicator: {"female"|"male": {"<month-or-length-range>": [{l, m, s, <axis>}]}}}`.
- The z-score formula and the indicator method surface already exist: `WhoStandardRepository.calculateZScore` in `lib/features/measurement/domain/repositories/who_standard_repository.dart`.
- **Not yet wired up**: `WhoStandardLocalEngineRepository` (`lib/features/measurement/adapter/`) implements every method with `throw UnimplementedError()`, and no Dart code loads the JSON yet. The percentiles engine still needs to be built on top of the existing interface/data.
- Age filter range shown in UI: 0–24 months, but data covers 0–60 (split into ranges, e.g. `0-24`, `24-60`).

## WHO data pipeline gotchas

- `scripts/who/download_who.py` downloads WHO XLSX into `scripts/who/downloads/<indicator>/`. It is intentionally strict: if a required filename is missing/renamed on the WHO site, it fails loudly. Velocity standards are intentionally skipped.
- `scripts/who/convert_who.py` reads the downloaded XLSX and writes `scripts/who/who_standards.min.json` — **but the app reads `assets/data/who_standards.min.json`**. These are tracked as separate files; `scripts/who/*.json` is gitignored, so you must `cp scripts/who/who_standards.min.json assets/data/who_standards.min.json` after regenerating. Their checksums currently match.
- Never edit the `.min.json` by hand; regenerate it from the pipeline.

## Mock data

- Patients come from `assets/data/patients.json` (integer IDs starting at `1000000001`, ISO `birthDate`, `sex`=`male|female`), loaded via `rootBundle` by `PatientLocalDeviceRepository` (`lib/features/patient/adapter/`).
- Consultations (`ConsultationMockedRepository`) are randomly generated — random dates/status; logged-in professional is hardcoded. No backend exists.

## Agent skills

Official Flutter/Dart skills [](https://docs.flutter.dev/ai/get-started) live in `.agents/skills/`, the Agent Skills convention directory that compatible agents auto-load. They are **not** committed: `.agents/skills-lock.json` is the source of truth.

- `bash .agents/install-skills.sh` — installs what is missing (restores from `.agents/skills-lock.json` when present). Safe to run repeatedly.
- `bash .agents/install-skills.sh --check` — exit 1 if any locked skill is absent.

Before a Flutter or Dart task, run `--check`. If it fails, run the install and tell the user to restart their agent session — skills load at startup.

## Language

All code written in this project must be in English — code, identifiers, comments, documentation, `README.md`, `AGENTS.md`, and config files. The single exception is `docs/BRD.md`, which stays in Spanish for now.

## Misc

- New fonts/images/data assets must be added to `pubspec.yaml` under `flutter: assets:` / `fonts:` (fonts in use: DM Sans, JetBrains Mono, Inter — all variable fonts).
- WHO-derived data is not under MIT; see `assets/data/WHO_ATTRIBUTION.md` for provenance/licensing. Always preserve this attribution file when regenerating data.
