# Reminders that thin out, and counts kept on the phone (P36)

## Rule

- If the player ignores the same kind of reminder 3 times in a row, the next one of that kind is sent after twice the usual interval. When the player acts on one, the kind goes back to normal at once. The app never sends more often than before.
- Both numbers (3 ignored, factor 2) are our choice. They follow the aim of the design, not a study of a threshold. The reasoning: Mildner 2024 (dark patterns) and Silverman and Barasch 2023 (authors advise against pressure) argue against nagging; Klasnja 2019 and Bidargaddi 2018 show timing matters, but their effects (+24 % steps in the next 30 minutes; +3.9 %, weekend noon +11.8 % exploratory) are not used as thresholds.
- Usual intervals (our choice): check-in 1 day, bedtime 1, weekly review 7, plan 7, warm-up 3, effort 3. A candidate is kept when at least twice the interval minus 3 h has passed since the last one sent.
- While the check-in is thinned it is sent as 10 days of one-off notifications (prefix `morning-check-in-`) instead of a repeating one; the app refreshes them each time it opens.

## What counts

- "Sent" means the reminder's time came. iOS does not tell the app about delivery, so this is inferred from the scheduled time.
- "Acted on" means the player tapped the notification, or for the check-in, saved a check-in that day.
- Counts cover the last 28 days; records are kept 56 days. They live only in UserDefaults (`reminderEngagement`), not in `AppSettings`, so they are not in backups or exports and nothing is sent anywhere. Shown in Settings under Reminders.
- No analysis version change: no stored session value changed.

## Plan reminder (P52)

See `docs/research/WEEKLY_REVIEW.md`. One reminder per Monday week, none if the slot has passed.

## Presentation checks (same change)

- Heat map legend: the pitch canvas is the same dark colour in light and dark mode. Lime #DDFF6B over pitch #132119: contrast ratio 1.54 at opacity 0.15, 3.47 at 0.40, 5.35 at 0.55, 12.14 at 0.90 (our calculation, relative luminance, `rs-small/cvd.py`). The lowest drawn opacity is now 0.36 (about 3:1, our choice) and the top is 0.90. The legend states the peak cell's share of the time, 1 / sum of the grid.
- Colour-vision deficiency: simulated with Machado 2009 matrices at severity 1.0, CIELAB difference (dE76). Readiness green vs orange: dE 76 normal, 40 protan, 23 deutan, 72 tritan. Orange vs red: dE 6, 6, 5, 5, so they are nearly the same; the score chart now uses a circle, square and triangle per level. About 8 % of men and 0.5 % of women have a deficiency (Crameri 2020). This is a simulation, not a test with people.
- Labels completed with a number: "Within your usual" (value / total, usual), "Still learning your normal" (n of m signs), "Provisional" on the player card (matches).
- Steady-run chart: a shaded band of the player's mean plus or minus one spread (our choice) with a caption, drawn when there are enough runs.
