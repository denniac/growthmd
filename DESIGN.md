# DESIGN.md

Visual system of GrowthMD. Every rule here is extracted from the code that
already ships (chiefly the MEDIR view), so this document describes the app as it
is, not as it is meant to become.

Rules in this file are constraints: a change that breaks one of them is a design
regression, even if it type-checks and the tests pass.

## 1. Typography

Two families, one job each. The split is not decorative: a professional reading
a percentile compares digits, and monospace digits make a mistyped or
misaligned number visible at a glance.

| Family | Use |
| --- | --- |
| **DM Sans** | Every piece of copy: titles, labels, units, buttons, empty states, sheet text. Set once globally as `ThemeData.fontFamily` in `lib/core/ui/theme/android_theme.dart`. |
| **JetBrains Mono** | Every value the professional reads as data: measurement inputs and their hints, percentiles, z-scores, derived ages, weights. |
| ~~Inter~~ | Declared in `pubspec.yaml` but unused. Do not introduce it. |

- A numeric style always sets `fontFamily: 'JetBrains Mono'`. A numeric style
  that inherits DM Sans is a bug, not a preference.
- Text styles inherit DM Sans from the theme; they never set `fontFamily`
  explicitly. Setting it by hand is only allowed for the mono family.
- No style without an explicit `fontSize`. The Material defaults are not part of
  this system.

## 2. Type scale

| Role | Size | Weight | Tracking | Family | Color |
| --- | --- | --- | --- | --- | --- |
| App bar subtitle (coverage, uppercase) | 9 | w400 | 1.2 | DM Sans | white @ 70% |
| App bar title | 20 | w400 | – | DM Sans | white |
| Field label (uppercase, icon + text) | 11 | w600 | 0.4 | DM Sans | `#64748B` |
| Field unit | 11 | w400 | – | DM Sans | `#8EA5BC` |
| Indicator label on a result card (uppercase, icon + text) | 11 | w600 | 0.4 | DM Sans | `#64748B` |
| Status badge (`NORMAL`, uppercase) | 11 | w600 | 0.5 | DM Sans | the status color, darkened |
| Measurement input | 24 | w600 | – | JetBrains Mono | `#101820` |
| Input hint / placeholder | 24 | w600 | – | JetBrains Mono | `#9AA8B5` |
| Result primary value | 17 | w600 | – | JetBrains Mono | inherited from the theme |
| Result unit next to the value | 11 | w400 | – | DM Sans | `#8EA5BC` |
| Result readings (`P65`, `−1.97`) | 13 | w600 | – | JetBrains Mono | `#64748B` |
| Result separators and prefix (`·`, `Z`) | 13 | w500 | – | DM Sans | `#64748B` |
| Results patient card name | 14 | w600 | – | DM Sans | white |
| Results patient card sex · age | 10 | w400 | – | DM Sans | `#D4E5E9` |
| Patient name | 18 | w700 | – | DM Sans | `#101820` |
| Primary button label | 15 | w600 | – | DM Sans | white |
| Secondary metadata (sex · age) | 13 | w400 | – | DM Sans | `#64748B` |
| Footer / provenance line | 10 | w400 | – | DM Sans | `#94A3B8` |

## 3. Color

Surfaces are flat. There are no gradients and almost no shadows (the single
exception is the primary button's `elevation: 4`).

| Token | Value | Used for |
| --- | --- | --- |
| Primary | `#196B7C` | App bar background, primary button (theme seed) |
| Teal accent | `#206B7B` | Sheet icons, in-card accents |
| Results band | `colorScheme.primary` | The teal strip under the app bar on the results tab that holds the patient card; the exact fill every `CustomAppBar` paints (read from the theme, so the two are one colour and not two near-identical teals) |
| Results patient card | `Colors.white` @ 14% | The patient card inside the results band (`CustomAppBar.badgeFillColor`) |
| Results demographics | `#D4E5E9` | The sex and age line on the patient card |
| Results content | `#EEF2F7` | The page background under the results band |
| Ink | `#101820` | Headings, patient name, measured value |
| Muted | `#64748B` | Labels, metadata, helper text, and the indicator label and readings of a result card. Measured, not chosen by eye: a small glyph has little ink to antialias, so its edges soften as it lightens, and `#9AA7B7` reached only 2.45:1 on a white card against the 4.5:1 AA asks of text this size. |
| Unit / subtle | `#8EA5BC` | Unit next to a field label and next to a result value |
| Hint / disabled | `#9AA8B5` | Input placeholders |
| Chevron / empty icon | `#94A3B8` | Trailing chevrons, empty-state icons |
| Card border | `#E1E7EC` | 1px outline of every card except a result card |
| Input border | `#DDE5EC` | 1px outline of every input |
| Input fill | `#FAFBFC` | Input background (never pure white) |
| Surface | `#FFFFFF` | Cards, sheets |
| Status `normal` | `#08A850` | Result card outline, status badge (fill and text) |
| Status `watch` | `#E28A00` | Same, for a metric between 1 and 2 SD |
| Status `alert` | `#ED1C24` | Same, for a metric 2 SD or more out |
| Error | `Theme.of(context).colorScheme.error` | Inline errors, snackbars |

A result card is the one card whose colour is not `#E1E7EC`: its outline and its
status badge read the same `GrowthStatusVisuals` palette, so a glance sees one
state rather than unrelated decorations. The shades are derived from the state
colour with `lighten`/`darken` from `core/ui/theme/color_shades.dart`, so
changing a state colour moves the whole palette with it; they are resolved once
per state, not on every `build`. The history list prints the same
`MeasurementStatusBadge`, so a round reads the same state in both places.

| Element | Shift from the state colour |
|---|---|
| Badge fill | the state colour at 8% alpha |
| Outline | `+0.10` lightness, so the 1px frame reads as a frame and not as a bar |
| Badge text | `-0.14`, because the state colour is a saturated fill made to sit under white text; as small text on white it reaches only 3.12:1 (`normal`) and 2.67:1 (`watch`). At `-0.14` the three states read 6.7:1, 5.2:1 and 7.3:1 on white |

The consultation badge in `core/ui/widgets/status_badge.dart` has its own,
unrelated palette and is not part of this.

Never mix tints ad hoc: if a color is not in this table, reuse the closest row
instead of inventing a new one.

Known drift, to be cleaned up rather than propagated:

- The theme seed is `#196B7C` while views hardcode the near-identical teal
  `#206B7B`. Prefer the theme value when touching a view.
- `primaryColorLight` in `android_theme.dart` is a gray (`#94A3B8`), not a light
  primary. Do not read the name as the color.
- `CustomAppBar` declares `toolbarHeight: 90` but reports a `preferredSize` of
  76. They must agree.
- Tokens are literals repeated across view files instead of a shared palette.
  The intended follow-up is `lib/core/ui/theme/tokens.dart` consumed by the
  views.

## 4. Spacing, radii, sizes

- 4-point rhythm: `4, 8, 12, 16`. Gaps between cards: `12–16`. Page padding: `16`.
- Card padding: `EdgeInsets.fromLTRB(16, 12, 16, 14)` — label row, then `10`,
  then the control row.
- Radii: cards `16`, inputs `12`, badges `8`, buttons `16`.
- Fixed heights: measurement input `48`, primary button `58`.
- Field label icons render at `11` to match the 11px label text.
- Buttons are full width (`double.infinity`). A direction is a text arrow inside
  the label (`Calcular percentiles →`, `← Nueva medición`), not a Material icon,
  so the two buttons of the flow point with the same glyph.

The results list is a documented exception to the card recipe: a result card is
its own shape (height `70`, radius `12`, a 1px frame, padding `14` horizontal and
`11` vertical) and the cards are separated by `10`. Every card is the same height
whatever it reports, so the list can be scanned for the one that is flagged.

## 5. Component recipes

Reuse these instead of composing new ones from scratch.

- **`MeasurementCard`** (`widgets/measurement_card.dart`) — white card, 1px
  border, radius 16; header row with a 11px icon, uppercase 11px label, unit at
  the right; body row with `ControlButton` / input / `ControlButton` separated by
  `8`, plus an optional `footer`. On `MEDIR`, a `SegmentedButton` posture
  selector (`Acostado` / `De pie` with icons, matching `SexSelector`, suggested
  from age with a `±0.7 cm` helper when overridden) sits inside the `TALLA`
  card's footer directly below the height input, and
  `MEDICIONES AVANZADAS (OPCIONAL)` collapses arm circumference and both
  skinfolds under `PERÍMETRO CEFÁLICO`.
- **`MeasurementInput`** (`widgets/measurement_input.dart`) — 48px tall, centered
  text, `FAFBFC` fill, 12px radius, focus ring `#206B7B` at 1.5px. Numeric
  keyboards only, with `DecimalInputFormatter`.
- **`ControlButton`** — `−` / `+` circular steppers flanking an input.
- **`CalculateButton`** — full-width 58px `FilledButton`, primary background,
  white 15px w600 label `Calcular percentiles →`, radius 16, `elevation: 4`.
- **`NewMeasurementButton`** — full-width 58px outline: radius 14, 1px
  `#087E9B`, fill `#F3F7FA`, no elevation, label `← Nueva medición` in the
  accent. It reports the tap; the page clears the round and the shell switches
  tab.
- **`ShareResultButton`** (`widgets/share_result_button.dart`) — full-width 58px
  `FilledButton`, primary background, white 15px w600 label `Compartir
  resultado` with `Icons.share_outlined`, radius 16, `elevation: 4`. Sits
  directly above `NewMeasurementButton` on `RESULTADOS` once a round exists.
- **`ShareResultSheet`** (`widgets/share_result_sheet.dart`) — drag handle,
  scroll-controlled, 500ms in / 250ms out; displays `Compartir resultado`, the
  patient name, `Solo lectura`, a white `#E1E7EC`-bordered card holding a
  220px `QrImageView` with a concise browser-view prompt, inline error or
  `'PDF guardado en: ...'` fallback feedback, primary `Compartir PDF` action
  (disabled while generating, never a spinner), and `Cerrar`.
- **Read-only A4 PDF report** (`lib/data/services/who_result_pdf_generator.dart`) —
  1-page A4 report using `DM Sans` and `JetBrains Mono`: `#196B7C` header with
  `SOLO LECTURA` badge and embedded patient card, `MEDICIONES REGISTRADAS`
  with posture/adjustment note, `INDICADORES OMS` table in `clinicalOrder` with
  per-indicator WHO 2006 reference and `DESIGN.md` status pills, 5-band Z-score
  key, and WHO reference + attribution footer.
- **`CustomScaffold`** (`core/ui/widgets/custom_scaffold.dart`) — the scaffold
  every tab (MEDIR, RESULTADOS, HISTORIAL) is built on: a `CustomAppBar` and the
  `UserProfileDrawer` as its end drawer, driven by `ProfileViewModel` (local
  professional name, specialty/email, and optional local avatar photo, with
  initials fallback in `UserProfileBadge` and wired `EditProfileSheet`,
  `ProfilePhotoActionSheet`, `AboutGrowthMdSheet`, and `PrivacyPolicySheet`). `UserProfileDrawer`
  uses `#EEF2F7` background, standalone `16`px-radius white `#E1E7EC` cards
  separated by `12`px gaps with no dividers, and a pinned footer displaying
  `GrowthMD · v<version>`; unwired post-MVP entries are omitted.
- **`CustomAppBar`** — primary background, `toolbarHeight 90`. The uppercase
  subtitle states the coverage (`PERCENTILES OMS · 0–5 AÑOS`) over the title
  `GrowthMD`; the action is the `UserProfileBadge`, which opens the drawer. Its
  shared styles (`subtitleStyle`, `titleStyle`, `badgeFillColor`) are the source
  for every other header surface.
- **`ResultsPatientHeader`**
  (`presentation/view/widgets/results_patient_header.dart`) — the teal strip
  right under the app bar on RESULTADOS, holding one patient card:

  ```text
  ┌──────────────────────────────────────────────────┐
  │ PERCENTILES OMS · 0–5 AÑOS                  (👤) │  ← CustomAppBar
  │ GrowthMD                                         │
  │ ┌──────────────────────────────────────────────┐ │
  │ │ Ana Ruiz                                     │ │  ← ResultsPatientHeader
  │ │ Femenino · 6 meses                           │ │
  │ └──────────────────────────────────────────────┘ │
  └──────────────────────────────────────────────────┘
  ```

  - `colorScheme.primary` fill, `16` horizontal margin, `15` below the card.
  - The card wears `CustomAppBar.badgeFillColor` at radius `10` with `12`/`8`
    padding: the name at 14px w600 white, `4` of gap, then the sex and age at
    10px w400 `#D4E5E9`. Both lines ellipsise instead of wrapping.
  - It prints the sex and the age of the *committed* round (`result.profile`),
    never the live `MeasurementViewModel.profile`, which re-derives the age from
    `clock()` on every read and would drift after the measurement.
  - The age is a calendar age (`7 años 2 meses y 3 días`; `6 meses` under two
    years), not a month count: the header is a record, so it says how old the
    child actually was on the day. Zero units are dropped and singular units
    read `1 mes` / `1 año` / `1 día`.
  - It is not rendered before the first successful calculation; the empty state
    holds that space instead.
  - There is deliberately **no global status badge**: the per-card
    `GrowthStatus` is a per-indicator fact, and there is no agreed way to
    collapse a round of them into one state. Adding one means deciding that rule
    first, not inventing a colour for it.
- **`PatientProfileSheet`** — drag handle, scroll-controlled, 500ms in / 250ms
  out; fields stack vertically at `12`; bottom action is `CalculateButton`
  followed by a `Cancelar` text button.
- **`GrowthResultCard`** (`presentation/view/widgets/growth_result_card.dart`) —
  the one card every WHO indicator is reported with, one per row:

  ```text
  ┌──────────────────────────────────────────────────┐
  │ ⚖ PESO / EDAD                                    │
  │ 9.5 kg  ·  P65     Z +0.39             [NORMAL]  │
  └──────────────────────────────────────────────────┘
  ```

  - `70` tall for every card, `12` radius, a uniform 1px frame in the state
    outline colour, `14`/`11` padding, `10` to the next card. The height is a
    constant, not a per-card value.
  - **Two lines and a badge.** The first line is the indicator icon (11px) and
    its uppercase name (11 w600, ellipsised). The second is one `Text.rich`:
    the value (17 w600 JetBrains Mono) with its unit attached (11px `#8EA5BC`),
    then `·`, the compact percentile and the z-score (13px, numbers in
    JetBrains Mono). The `MeasurementStatusBadge` sits on the right, vertically
    centred.
  - The measurement line is a `FittedBox(scaleDown)`, so a long reading gets
    less room instead of a second line, which a fixed-height card cannot hold.
    A clipped number is a wrong number; a scaled one is still the right one.
  - The percentile is the compact `P65` / `P<1` and it shares its line with the
    value and the z-score, so the readings of one measurement are read together.
    The z-score uses U+2212 MINUS SIGN, never a hyphen.
  - The exact reference position and the WHO median are **not** on the card: the
    coverage is stated once by the app bar and the median is the P50 the chart
    already draws, read off the reference month by month.
  - The card prints `GrowthResultPresentation` and nothing else. Naming, icons,
    units, decimals, the `P<1` rule and the clinical order are the mapper's
    (`presentation/models/growth_result_presentation.dart`), and the colour is
    `GrowthStatusVisuals`. Adding a WHO calculation must not touch this file.

- **The list** (`ResultsPage`) stacks the cards vertically in a `Column` inside
  `16` of page padding, one full-width card per computed indicator, followed by
  the growth chart (`360` tall), the `ZScoreReferenceCard` and the
  `NewMeasurementButton`.

### Metric status

`GrowthStatus` (`domain/entities/growth_status.dart`) classifies a metric from
its z-score and `GrowthIndicator` using WHO / Res. 2465 per-indicator cutoffs,
and `GrowthStatusVisuals` is the only place that turns the state into a colour
— the card outline, the `MeasurementStatusBadge` (shared with HISTORIAL) and
the `ZScoreReferenceCard` legend all read the same one:

| Indicator | `NORMAL` | `VIGILAR` | `ALERTA` |
| --- | --- | --- | --- |
| `lengthForAge` | `z > -1` (incl. tall) | `-2 < z <= -1` | `z <= -2` |
| `headCircumferenceForAge` | `\|z\| < 2` | — | `\|z\| >= 2` |
| Weight, BMI, weight-for-length/height, MUAC, skinfolds | `\|z\| < 1` | `1 <= \|z\| < 2` | `\|z\| >= 2` |

| State | Badge | Color |
| --- | --- | --- |
| `normal` | `NORMAL` | `#08A850` |
| `watch` | `VIGILAR` | `#E28A00` |
| `alert` | `ALERTA` | `#ED1C24` |

## 6. Feedback and state

- A blocking problem in a sheet is inline text in `colorScheme.error` below the
  offending field, never a dialog.
- A failure during calculation is a floating `SnackBar` carrying the typed
  message verbatim. It must name what went wrong; a generic "error" is a defect.
- Buttons that would trigger work in flight are disabled, not spinners.
- Empty states state what to do next ("Registra las mediciones en la pestaña
  MEDIR…"), they never render a blank page.

## 7. Language

- UI copy is Spanish. Code, identifiers, and this document are English.
- Clinical values keep their units attached (`7.2 kg`, `kg/m²`) and are read with
  one decimal; a whole reading drops it (`9 kg`, not `9.0 kg`). BMI was the one
  indicator read with two, and it is also the one whose value is the longest line a
  card prints (`15.57 kg/m²`): the only line of a round that had to be scaled down
  to fit, so its value was read a size smaller than every other card's. That is a
  rounding of the type, not of the measurement, and the tenth it costs is below
  what the WHO reports BMI to anyway.
- Indicator names are the slash form (`PESO / EDAD`, `TALLA / EDAD`,
  `IMC / EDAD`, `PERÍMETRO CEFÁLICO / EDAD`, `PESO / TALLA`, `PESO / ESTATURA`,
  `PERÍMETRO BRAZAL / EDAD`, `PLIEGUE TRÍCEPS / EDAD`,
  `PLIEGUE SUBESCAPULAR / EDAD`), never a domain enum name. Because result cards
  are full-width strips, every indicator keeps its full name and ellipsises only
  if a narrow viewport forces it.
- A percentile reads compact on a card: `P65`, and `P<1` for a percentile below
  one rather than `P0`, because rounding it to zero would claim the measurement
  is exactly the rarest value of the reference. Presentation only, the computed
  percentile is untouched.

## 8. Reference

- `MEDIR` is the reference implementation of this system.
- `RESULTADOS` evolved through two earlier iterations (a standalone 138px teal
  band replacing `CustomAppBar`, and a horizontal row of 145px four-level cards)
  before settling on the current shared `CustomScaffold` + `ResultsPatientHeader`
  strip + vertical stack of 70px `GrowthResultCard` strips. The delivered briefs
  for those earlier iterations live in `docs/archive/` for history only; this
  file is the source of truth for what ships.
- The list order is clinical, not computational: `GrowthIndicator.clinicalOrder`
  in the presentation mapper puts weight and length first, then the derived BMI,
  then the perimetric and skinfold measures, whatever order the calculator
  happened to emit the points in. Because the list is built from the collection
  the round produced, an indicator that was not measured is simply absent.
