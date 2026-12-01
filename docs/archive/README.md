# Archive

Implementation briefs that have already been delivered. They are kept for the
reasoning they record, not as specifications: none of them is maintained, and
each one disagrees with the shipped code on at least one point. The status of
record is `MEMORY.md`; the standing rules are `AGENTS.md` and `DESIGN.md`.

| File | Brief | Work item | Still accurate? |
| --- | --- | --- | --- |
| [who-calculation-backlog.md](who-calculation-backlog.md) | Original WHO data and calculation backlog for the MVP | W1–W11 | No. Every box is unchecked; `MEMORY.md` tracks the real state. |
| [growth-chart-fl-chart-spec.md](growth-chart-fl-chart-spec.md) | WHO growth chart with `fl_chart` | W9 | Partly. The X axis is no longer fixed to 0–24 months, and the Y range is read off the plotted bands rather than a per-indicator scale. |
| [results-metric-cards-row-spec.md](results-metric-cards-row-spec.md) | Four metric cards in one horizontal row | W14 | No. RESULTADOS now stacks compact one-line cards vertically. |
| [results-zscore-reference-new-measurement-spec.md](results-zscore-reference-new-measurement-spec.md) | Z-score reference key and `Nueva medición` button | W15 | Mostly. The button is 58 tall, not 48. |

These files are in Spanish because they were written before the English-only
rule in `AGENTS.md`; they are not translated because they are not maintained.
