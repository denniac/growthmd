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
| **JetBrains Mono** | Every value the professional reads as data: measurement inputs and their hints, percentiles, z-scores, WHO medians, derived ages, weights. |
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
| App bar subtitle (institution, uppercase) | 9 | w400 | 1.2 | DM Sans | white @ 70% |
| App bar title | 20 | w400 | – | DM Sans | white |
| Age-range badge | 10 | w400 | 0.8 | DM Sans | white @ 70% |
| Field label (uppercase, icon + text) | 11 | w600 | 0.4 | DM Sans | `#64748B` |
| Field unit | 11 | w400 | – | DM Sans | `#8EA5BC` |
| Indicator label on a result card | 11 | w600 | 0.4 | DM Sans | `#64748B` |
| Status chip (`NORMAL`/`VIGILAR`/`ALERTA`) | 10 | w700 | 0.4 | DM Sans | see §3 |
| Measurement input | 24 | w600 | – | JetBrains Mono | `#101820` |
| Input hint / placeholder | 24 | w600 | – | JetBrains Mono | `#9AA8B5` |
| Result primary value | 24 | w600 | – | JetBrains Mono | `#101820` |
| Result z-score (`Z  −1.97`) | 14 | w600 | – | JetBrains Mono | `#101820` |
| Result percentile number | 13 | w600 | – | JetBrains Mono | `#64748B` |
| Patient name | 18 | w700 | – | DM Sans | `#101820` |
| Primary button label | 15 | w700 | – | DM Sans | white |
| Secondary metadata (sex · age, `Percentil`) | 12 | w400 | – | DM Sans | `#64748B` |
| WHO reference footer on a result card | 11 | w400 | – | DM Sans | `#94A3B8` |
| Footer / provenance line | 10 | w400 | – | DM Sans | `#94A3B8` |

## 3. Color

Surfaces are flat. There are no gradients and almost no shadows (the single
exception is the primary button's `elevation: 4`).

| Token | Value | Used for |
| --- | --- | --- |
| Primary | `#196B7C` | App bar background, primary button (theme seed) |
| Teal accent | `#206B7B` | Percentile value, sheet icons, in-card accents |
| Ink | `#101820` | Headings, patient name, measured value |
| Muted | `#64748B` | Labels, metadata, helper text |
| Unit / subtle | `#8EA5BC` | Unit next to a field label |
| Hint / disabled | `#9AA8B5` | Input placeholders |
| Chevron / empty icon | `#94A3B8` | Trailing chevrons, empty-state icons |
| Card border | `#E1E7EC` | 1px outline of every card |
| Input border | `#DDE5EC` | 1px outline of every input |
| Input fill | `#FAFBFC` | Input background (never pure white) |
| Surface | `#FFFFFF` | Cards, sheets |
| Normal tint / foreground | `#E0F2FE` / `#206B7B` | `NORMAL` chip |
| Watch tint / foreground | `#FEF3C7` / `#B45309` | `VIGILAR` chip |
| Alert tint / foreground | `#FEE2E2` / `#B91C1C` | `ALERTA` chip |
| Error | `Theme.of(context).colorScheme.error` | Inline errors, snackbars |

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
- Buttons are full width (`double.infinity`) with the icon at the **end**
  (`IconAlignment.end`), never leading.

## 5. Component recipes

Reuse these instead of composing new ones from scratch.

- **`MeasurementCard`** (`widgets/measurement_card.dart`) — white card, 1px
  border, radius 16; header row with a 11px icon, uppercase 11px label, unit at
  the right; body row with `ControlButton` / input / `ControlButton` separated by
  `8`.
- **`MeasurementInput`** (`widgets/measurement_input.dart`) — 48px tall, centered
  text, `FAFBFC` fill, 12px radius, focus ring `#206B7B` at 1.5px. Numeric
  keyboards only, with `DecimalInputFormatter`.
- **`ControlButton`** — `−` / `+` circular steppers flanking an input.
- **`CalculateButton`** — full-width 58px `FilledButton.icon`, primary
  background, white label, end-aligned arrow, radius 16, `elevation: 4`.
- **`CustomAppBar`** — primary background, uppercase institution subtitle above
  the title, age-range badge on the right as a 14%-white chip with radius 8.
- **`PatientProfileSheet`** — drag handle, scroll-controlled, 500ms in / 250ms
  out; fields stack vertically at `12`; bottom action is `CalculateButton`
  followed by a `Cancelar` text button.
- **`_IndicatorCard`** (results) — one card per metric:

  ```
  ┌─────────────────────────────────────────────┐
  │ PESO / EDAD                       [VIGILAR] │
  │                                             │
  │ 9 kg                         Z  −1.97       │
  │                             Percentil 2     │
  │                                             │
  │ Mediana OMS 9.0 kg · Referencia 9 meses      │
  └─────────────────────────────────────────────┘
  ```

  - Label row: indicator label expanded with ellipsis, status chip trailing.
  - Value row: measured value on the left at 24px mono; on the right a
    right-aligned pair, `Z  ±n.nn` above `Percentil n`. The signed z-score uses
    U+2212 MINUS SIGN, never a hyphen.
  - Footer: the WHO median and the exact reference position the standard was
    read at. Required by PRD FR-014/AC-013, so it stays on the card even though
    the reference layout leaves it out.
  - Indicator labels use the slash form (`PESO / EDAD`, `TALLA / EDAD`,
    `IMC / EDAD`, `PERÍMETRO CEFÁLICO / EDAD`, `PESO / TALLA`,
    `PESO / ESTATURA`).

### Metric status

`GrowthStatus` (`domain/entities/growth_status.dart`) classifies a metric from
its z-score, and the chip is the only place it is surfaced:

| State | Condition | Chip |
| --- | --- | --- |
| `normal` | \|z\| < 1 | `NORMAL` |
| `watch` | 1 ≤ \|z\| < 2 | `VIGILAR` |
| `alert` | \|z\| ≥ 2 | `ALERTA` |

The banding is symmetric on purpose: the direction of the deviation is already
carried by the signed z-score, so the chip only answers "how far from the
median". This is the coarse banding of the result cards, not the full WHO
per-indicator band set (weight-for-age and BMI-for-age put their upper boundary
at +1 SD; head circumference is symmetric at ±2 SD). Tightening it per indicator
means changing `GrowthStatus.fromZScore` and nothing else.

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
- Clinical values keep their units attached (`7.2 kg`, `kg/m²`) and the decimal
  convention of the indicator: BMI reads with two decimals, every other measure
  with one.

## 8. Reference

- `MEDIR` is the reference implementation of this system.
- The metrics layout above was transcribed from the reference screenshot
  (`~/Pictures/Screenshots/Screenshot From 2026-09-30 23-07-25.png`), which shows
  one card per metric with the label, the status chip, the value, the z-score and
  the percentile.