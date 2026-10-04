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
| App bar subtitle (institution, uppercase) | 9 | w400 | 1.2 | DM Sans | white @ 70% |
| App bar title | 20 | w400 | – | DM Sans | white |
| Age-range badge | 10 | w400 | 0.8 | DM Sans | white @ 70% |
| Field label (uppercase, icon + text) | 11 | w600 | 0.4 | DM Sans | `#64748B` |
| Field unit | 11 | w400 | – | DM Sans | `#8EA5BC` |
| Indicator label on a result card | 12 | w600 | – | DM Sans | `#64748B` |
| Interpretation on a result card (`Normal`) | 12 | w600 | – | DM Sans | the status color, darkened |
| Measurement input | 24 | w600 | – | JetBrains Mono | `#101820` |
| Input hint / placeholder | 24 | w600 | – | JetBrains Mono | `#9AA8B5` |
| Result primary value | 24 | w700 | – | JetBrains Mono | `#101820` |
| Result unit next to the value | 12 | w400 | – | DM Sans | `#526477` |
| Result readings line (`P65`, `−1.97`) | 13 | w500 | – | JetBrains Mono | `#526477` |
| Result prefix (`Z`) | 13 | w500 | – | DM Sans | `#526477` |
| Patient name | 18 | w700 | – | DM Sans | `#101820` |
| Primary button label | 15 | w700 | – | DM Sans | white |
| Secondary metadata (sex · age) | 13 | w400 | – | DM Sans | `#64748B` |
| WHO reference line on the patient card | 12 | w400 | – | DM Sans | `#94A3B8` |
| Footer / provenance line | 10 | w400 | – | DM Sans | `#94A3B8` |

## 3. Color

Surfaces are flat. There are no gradients and almost no shadows (the single
exception is the primary button's `elevation: 4`).

| Token | Value | Used for |
| --- | --- | --- |
| Primary | `#196B7C` | App bar background, primary button (theme seed) |
| Teal accent | `#206B7B` | Sheet icons, in-card accents |
| Results band | `colorScheme.primary` | The fixed header of the results tab, the exact fill every `CustomAppBar` paints (read from the theme, so the two are one colour and not two near-identical teals) |
| Results patient card | `Colors.white` @ 14% | The patient card inside the results band, the same translucent wash as the coverage chip (`CustomAppBar.badgeFillColor`) |
| Results demographics | `#D4E5E9` | The sex and age line on the patient card |
| Results content | `#EEF2F7` | The page background under the results band |
| Ink | `#101820` | Headings, patient name, measured value |
| Muted | `#64748B` | Labels, metadata, helper text |
| Unit next to a value | `#526477` | The unit on a result card, and the percentile/z-score line beside the value |
| Unit / subtle | `#8EA5BC` | Unit next to a field label |
| Muted caption | `#64748B` | The indicator label on a result card. Measured, not chosen by eye: a small glyph has little ink to antialias, so its edges soften as it lightens, and `#9AA7B7` reached only 2.45:1 on the white card against the 4.5:1 AA asks of text this size. This is the muted token the rest of the metadata already uses; it replaced the lighter `#7A8BA3` when the label grew from 9px to 12px, because 12px text is still normal text for AA. |
| Hint / disabled | `#9AA8B5` | Input placeholders |
| Chevron / empty icon | `#94A3B8` | Trailing chevrons, empty-state icons |
| Card border | `#E1E7EC` | 1px outline of every card except a result card |
| Input border | `#DDE5EC` | 1px outline of every input |
| Input fill | `#FAFBFC` | Input background (never pure white) |
| Surface | `#FFFFFF` | Cards, sheets |
| Status `normal` | `#08A850` | Result card outline, status bar and interpretation |
| Status `watch` | `#E28A00` | Same three, for a metric between 1 and 2 SD |
| Status `alert` | `#ED1C24` | Same three, for a metric 2 SD or more out |
| Error | `Theme.of(context).colorScheme.error` | Inline errors, snackbars |

A result card is the one card whose colour is not `#E1E7EC`: its outline, its
status bar and its interpretation all read the same `GrowthStatusVisuals`
palette, so a glance sees one state rather than three unrelated decorations. Two
of the three are shades of the third, derived with `lighten`/`darken` from
`core/ui/theme/color_shades.dart` so changing a state colour moves the whole
palette with it; they are resolved once per state, not on every `build`.
`growth_result_card_test.dart` asserts each shade is the shift it claims to be.

| Element | Shift from the state colour |
|---|---|
| Status bar | none - it is the state colour |
| Outline | `+0.10` lightness, so the 1px frame reads as a frame and not as a second bar |
| Interpretation | `-0.14`, because the state colour is a saturated fill made to sit under white text; as 12px text on white it reaches only 3.12:1 (`normal`) and 2.67:1 (`watch`). At `-0.14` the three states read 6.7:1, 5.2:1 and 7.3:1 |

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
- Buttons are full width (`double.infinity`) with the icon at the **end**
  (`IconAlignment.end`), never leading.

The results row is the documented exception to the 16px page padding: it uses
`20` horizontally and leaves `12` between cards, and a result card is its own
shape (height `145`, radius `17`, a 1px frame, padding `all(16)`, `8` between its
four levels). Every card is the same height whatever it reports, so the row can be
scanned for the one that is flagged, and the height is what lets the page lay the
row out with `CrossAxisAlignment.stretch`.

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
  the title, age-range badge on the right as a 14%-white chip with radius 8. The
  results tab does not use it: it has its own band (`ResultsPatientHeader`) that
  replaces it.
- **`ResultsPatientHeader`**
  (`presentation/view/widgets/results_patient_header.dart`) — the fixed band at
  the top of the results tab, `138` tall including the top safe-area inset, and
  the only thing that paints the inset teal (the `Scaffold` body paints the same
  `colorScheme.primary` behind the band, so every pixel above the content is the
  band's colour):

  ```text
  ┌──────────────────────────────────────────────────┐
  │ FUNDACIÓN SANTA FÉ - PEDIATRÍA     [ 0–60 MESES ]│
  │ Percentiles OMS                                  │
  │ ┌──────────────────────────────────────────────┐ │
  │ │ Ana Ruiz                                     │ │
  │ │ Femenino · 6 meses                           │ │
  │ └──────────────────────────────────────────────┘ │
  └──────────────────────────────────────────────────┘
  ```

  - The page margin is `20` horizontally and the card sits `15` above the band's
    bottom edge, so the band overlaps the content background by nothing: the
    content is the `#EEF2F7` area below `138`, and the cards scroll under it.
  - The institution, the title and the coverage chip print in the **exact**
    styles `CustomAppBar` uses — they are shared as
    `CustomAppBar.subtitleStyle` / `titleStyle` / `badgePadding` /
    `badgeDecoration` / `badgeTextStyle`, so the band cannot drift from MEDIR and
    HISTORIAL. The subtitle is `FUNDACIÓN SANTA FÉ - PEDIATRÍA`, the title
    `Percentiles OMS`, and the badge `0–60 meses` (closed-up en dash): the same
    words, the same 9px w400 white-70% subtitle, the same 20px w400 title and
    the same 14%-white chip (radius 8, 10/6 padding, 10px white-70% text with
    0.8 tracking) as the other app bars. On the band the chip is still
    translucent white over teal, which is why there is no opaque badge colour
    token here.
  - The three sit at measured offsets, not eyeballed ones: the subtitle at `17`
    and the title and the badge at `34`, badge flush to the right margin. The
    area is wrapped in the same ambient `DefaultTextStyle` an `AppBar` gives its
    title (`appBarTheme.toolbarTextStyle ?? textTheme.titleLarge`), because the
    shared styles inherit the line `height` from it; without the wrapper the same
    words render two pixels taller here than on MEDIR and HISTORIAL, and the
    badge would not be the same box. `results_patient_header_test.dart` pumps a
    real `CustomAppBar` and asserts the badge `Rect` is identical.
  - The patient name is `14px w600` on the card, which wears the coverage
    chip's translucent wash (`CustomAppBar.badgeFillColor`, radius `10`), and the
    demographics line is `10px w400` in `#D4E5E9`.
  - The header only prints the sex and the age of the *committed* round
    (`result.profile`), never the live `MeasurementViewModel.profile`, which
    re-derives the age from `clock()` on every read and would drift after the
    measurement.
  - The age is a calendar age (`7 años 2 meses y 3 días`; `6 meses` under two
    years), not a month count: the header is a record, so it says how old the
    child actually was on the day. Zero units are dropped and singular units
    read `1 mes` / `1 año` / `1 día`. Nothing on a card restates the month count
    the standards were indexed by: it is the same for every indicator of a round,
    and a calendar age is what the record has to be read against.
  - The header is not rendered at all before the first successful calculation;
    the empty state holds that space instead.
  - There is deliberately **no global status badge** yet: the per-card
    `GrowthStatus` is a per-indicator fact, and there is no agreed way to
    collapse a round of them into one state. Adding one means deciding that rule
    first, not inventing a colour for it.
- **`PatientProfileSheet`** — drag handle, scroll-controlled, 500ms in / 250ms
  out; fields stack vertically at `12`; bottom action is `CalculateButton`
  followed by a `Cancelar` text button.
- **`GrowthResultCard`** (`presentation/view/widgets/growth_result_card.dart`) —
  the one card every WHO indicator is reported with, in the results row:

  ```text
  █┌───────────────────────┐  █┌───────────────────────┐
  █│ PESO / EDAD           │  █│ TALLA / EDAD          │
  █│                       │  █│                       │
  █│ 9 kg                  │  █│ 67 cm                 │
  █│                       │  █│                       │
  █│ P2           Z −1.97  │  █│ P51         Z +0.01  │
  █│                       │  █│                       │
  █│ ● Vigilar             │  █│ ● Normal              │
  █└───────────────────────┘  █└───────────────────────┘
  ```

  - `145` tall for every card, `17` radius, a 1px frame, `all(16)` padding, `12`
    to the next card, `8` between its four levels. The height is a constant, not
    a per-card value, because `ResultsPage` uses it to bound the `Row` and
    `stretch` every card to the same line. It is the sum of the four levels at
    the line heights DM Sans and JetBrains Mono actually report for 12, 24, 13 and
    12px (`17 + 34 + 19 + 17`), the three `8` gaps, the `16` of padding above and
    below and the `1` of frame above and below - measured against the real faces,
    which is what `growth_result_card_test.dart` loads them for. Nothing is
    spare.
  - **Four levels, in a hierarchy, and nothing else.** The indicator name
    (12 w600), the measured value with its unit attached (24 w700, the largest
    thing on the card), the percentile beside the z-score on one line (13 w500),
    and the interpretation (12 w600). A card is narrow, so it cannot also carry a
    badge, a second provenance line and a caption per reading.
  - The value is one `Text.rich` with two styles, not a row of two texts: the
    pair shares a baseline for free that way, and the unit (`12` w400 `#526477`)
    can sit attached to a `24` w700 JetBrains Mono value without the row it
    would take from a card this narrow.
  - The percentile is the compact `P2` / `P<1` and it shares its line with the
    z-score (`P2   Z −1.97`), so the two readings of one measurement are read
    together instead of on opposite sides of the card. `Percentil 2` is the
    caption the compact form replaced: the card fits one word before the value,
    not two.
  - The gaps between the prefix, the sign and the number are thin spaces
    (U+2009), not the spaces of the number's own font and not tracking. Both were
    measured against the real fonts, because neither does what it looks like it
    does: a space of JetBrains Mono is half the z-score and most of the gap, and
    `letterSpacing` on a prefix that is a *single glyph* does not open the gap at
    all, because the engine distributes it around the run and moves the number by
    the same amount as the prefix. The separator character is the only thing that
    decides this gap. The z-score uses U+2212 MINUS SIGN, never a hyphen.
  - The interpretation is a painted `7` dot, `6` of gap, and the word in the
    state colour. The word is `Normal` / `Vigilar` / `Alerta` in sentence case
    rather than the uppercase of the badge it replaced: at 12 w600 the uppercase
    closed on itself, and the dot already carries the state, so the word does not
    have to shout it a second way.
  - **The frame is uniform.** One 1px border in the state colour on all four
    edges. It used to carry a 4px status bar down the left edge as well, which was
    the same state painted twice: a reader scanning a row for the flagged card
    had to know which edge to look at. The state is in two places now, the frame
    and the interpretation.
  - **No level ever wraps or truncates.** Every one is a
    `FittedBox(scaleDown)`, so a long reading (a BMI with its unit is the
    widest, `P100   Z +1.97` the longest line) gets less room instead of a
    second line, which a fixed-height card cannot hold. A clipped number is a
    wrong number; a scaled one is still the right one.
  - The exact reference position the standard was read at is **not** on the card:
    it is the same for every age-based indicator of a round, so a fact repeated
    per card would be one fact printed once per indicator. The tab states the
    WHO coverage once instead, in the results band
    (`ResultsPatientHeader`), and the per-card plumbing for a reference summary
    was removed rather than left unused. The WHO median left the card for the
    same reason: it is the P50 the chart already draws, read off the reference
    month by month.
  - The card prints `GrowthResultPresentation` and nothing else. Naming, units,
    decimals, the `P<1` rule and the clinical order are the mapper's
    (`presentation/models/growth_result_presentation.dart`), and the colour is
    `GrowthStatusVisuals`. Adding a WHO calculation must not touch this file.

- **The row** (`ResultsPage`) lays the cards out horizontally: one `Expanded`
  per indicator inside a `Row`, `CrossAxisAlignment.stretch`, the constant
  `GrowthResultCard.height` as the height of a `SizedBox` around it. The row never
  wraps and has no breakpoint: a round is read by comparing its measures
  horizontally, so a surface too narrow for four cards answers by scaling the
  numbers down inside them, not by stacking them. `results_page_test.dart`
  asserts the one line, the equal widths, the uniform `gap` and the order.

### Metric status

`GrowthStatus` (`domain/entities/growth_status.dart`) classifies a metric from
its z-score, and `GrowthStatusVisuals` is the only place that turns the state
into a colour — the outline, the status bar and the interpretation all read the
same one:

| State | Condition | Word | Color |
| --- | --- | --- | --- |
| `normal` | \|z\| < 1 | `Normal` | `#08A850` |
| `watch` | 1 ≤ \|z\| < 2 | `Vigilar` | `#E28A00` |
| `alert` | \|z\| ≥ 2 | `Alerta` | `#ED1C24` |

The banding is symmetric on purpose: the direction of the deviation is already
carried by the signed z-score, so the state only answers "how far from the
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
- Clinical values keep their units attached (`7.2 kg`, `kg/m²`) and are read with
  one decimal; a whole reading drops it (`9 kg`, not `9.0 kg`). BMI was the one
  indicator read with two, and it is also the one whose value is the longest line a
  card prints (`15.57 kg/m²`): the only line of a round that had to be scaled down
  to fit, so its value was read a size smaller than every other card's. That is a
  rounding of the type, not of the measurement, and the tenth it costs is below
  what the WHO reports BMI to anyway.
- Indicator names are the slash form (`PESO / EDAD`, `TALLA / EDAD`,
  `IMC / EDAD`, `PESO / TALLA`, `PESO / ESTATURA`), never a domain enum name. The
  two long ones are abbreviated the way a card can hold them (`P. CEF. / EDAD`,
  `P. BRAZAL / EDAD`): `PERÍMETRO CEFÁLICO / EDAD` is the widest string the app
  prints and it has to be scaled to fit the card that names it.
- A percentile reads compact on a card: `P65`, and `P<1` for a percentile below
  one rather than `P0`, because rounding it to zero would claim the measurement
  is exactly the rarest value of the reference. Presentation only, the computed
  percentile is untouched.

## 8. Reference

- `MEDIR` is the reference implementation of this system.
- The results band is transcribed from `results_patient_header.md` and its
  reference screenshot: the geometry (band `138`, card at `73` of `50` tall,
  badge at the top right) is exact, but the palette's teals are the doc's while
  its `serif` was dropped for DM Sans, because the project ships no serif face
  and the app already reads in DM Sans.
- The result card was transcribed from `RESULTADOS_IMPLEMENTATION.md` and the
  reference screenshot
  (`~/Pictures/Screenshots/Screenshot From 2026-09-30 23-07-25.png`), and was then
  rebuilt as four compact levels in a horizontal row. Six points changed, and the
  document above describes what shipped, not what was asked for: the value shares
  a baseline with its unit instead of with the z-score, the WHO median moved off
  the card onto the chart that draws it, the status badge became the dot and the
  word of the interpretation, the percentile became the compact `P65` beside the
  z-score, the reference position moved to the patient card, the indicator label
  went to `w600` at 12px, the left status bar was dropped for a uniform frame, and
  BMI lost its second decimal so its value is read at the same size as the rest.
- The row order is clinical, not computational: `GrowthIndicator.clinicalOrder`
  in the presentation mapper puts weight and length first, then the derived BMI,
  then the perimetric and skinfold measures, whatever order the calculator
  happened to emit the points in. Because the row is built from the collection the
  round produced, an indicator that was not measured is simply absent.
