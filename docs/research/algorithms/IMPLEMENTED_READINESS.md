# Readiness phase C: what is live

Implementation record for [READINESS.md](READINESS.md) (sections 2, 3.1–3.9 and 4). Branch `feature/metrics-readiness`, November 2026. Reference numbers [n] point to the list in READINESS.md. **Inferred** marks a number or rule that is our own design choice, not a tested threshold.

Product-owner decisions applied: every proposal is implemented except the items under *Not done*; the light stays a transparent count of signs; red at 2 or more signs off (our choice, not tested against outcomes); the light is labelled provisional when today's check-in is missing; no composite hidden score.

Code: `Packages/AppCore/Sources/AppCore/` — `Readiness.swift` (signs), `ReadinessContext.swift` (matches, ill days), `ReadinessEvaluation.swift` (light and notes), `HRVRecording.swift`, `SleepPlan.swift`, `RecoveryTrends.swift`, `PersonalInsights.swift`, `Habits.swift`, `PatternTest.swift`, texts in `ReadinessStrings+xx.swift` and `MetricGuide`. Tests: `ReadinessSignsTests.swift`, `ReadinessPatternsTests.swift` and the updated older suites.

## 1. Context used by every sign

| Item | Live rule | Source |
|---|---|---|
| Matches | Recorded match sessions and fixtures that are over, one per day (`PlayedMatch.from`). | — |
| Evening match | Kickoff 18:00 or later (fixtures with a time; recordings by start time). | [35] |
| Post-match days | MD+1 and MD+2. | [11][22][23] |
| Ill days | Check-in toggle "I feel ill" (`WellnessEntry.ill`). Left out of every baseline (check-in, sleep median, HRV, resting HR, sleep need, habits, patterns); the light says rest; marked on the Recovery charts. | [26]; inferred design |

## 2. Signs

### Check-in (3.4)

| Parameter | Value | Source |
|---|---|---|
| Baseline | last 28 days, without MD+1/MD+2 and ill days; ≥ 10 entries spanning ≥ 14 days | inferred (two weekly cycles) |
| Off (normal days) | total ≤ mean − max(1 SD, 2 points) | 1 SD: [24][25]; 2-point floor: inferred from 9–13 % item CV [11] |
| Focal item | an answer ≤ 2 and ≥ 2 below that answer's median; not applied on MD+1/MD+2 | inferred |
| Post-match days | with ≥ 3 earlier matches having a check-in on the same offset: expected if total ≥ mean_k − max(SD_k, 2); off only if below that *and* below the normal-day threshold | [11][22][23] + inferred |
| Fallback | fewer than 3 such matches: normal-day rule, the detail adds "You played yesterday / two days ago" | READINESS.md |

Player sees, e.g.: "Today 15/25. Your usual the day after a match is 13–17: as expected." or "Today 11/25, lower than your usual the day after a match (13–17). Lowest: muscle soreness 2/5."

### Sleep (3.3)

| Parameter | Value | Source |
|---|---|---|
| Short night | ≤ 6.0 h, on the minutes the sentence shows (a night shown as "6 h 0 min" counts); the same rule (`ReadinessCalculator.isShortNight`) for the day advice, the week plan, the extras library and the guide text | [19] |
| Below usual | < 7 h **and** < median of the last 28 nights − 1 h (≥ 14 nights, ill nights excluded) | [21] + inferred margin |
| Debt | Σ over the last 3 nights of max(0, need − TST) ≥ 3 h (missing nights add 0) | inferred from [33] |
| Evening match | the morning after an evening match: expected when TST ≥ mean − max(SD, 20 min) of ≥ 3 earlier post-evening-match nights | [35] + inferred |
| Habitual < 7 h | 14-night average < 7 h (≥ 10 nights): trend message in the sleep insight and under the Today row, never a daily flag | [21] |

TST is `SleepNight.hours`, which since phase A (merged here) holds all sleep of the 24 h up to the wake-up, naps included. A "night" under 3 h (a nap or a broken recording with the night missing) is no night: the sign says no sleep data, and the usual night, the debt and the Recovery chart leave it out, as the sleep need and the stages already did.

### Resting heart rate (3.2)

| Parameter | Value | Source |
|---|---|---|
| Source | strap morning HR (mean HR of the HRV analysis window) when that series has a verdict; otherwise Apple Health's daily value. The two never share a baseline. | [1][18] |
| Apple today | today's Apple value counts only from 14:00. HealthKit writes one resting-HR value per day and updates it during the day; `HealthSourceSelector` keeps the day's last sample, so before 14:00 it rests on a few morning readings. | [18]; 14:00 inferred |
| Baseline | days −37…−8, ill days excluded, ≥ 14 values; centre = median, spread = 1.4826 × MAD | robust statistics, inferred |
| Acute | ≥ 2 of the last 3 days (ending at the latest usable day) > median + max(2 × spread, 3 bpm) | [16] + inferred 2-of-3 and 3 bpm floor |
| Sustained | 7-day mean > median + max(1 × spread, 3 bpm) | [16] + inferred |
| Low values | never off | READINESS.md |

Player sees: "56 bpm, above your usual 48–54 on 2 of the last 3 days. A rise like this comes with illness, alcohol, poor sleep, heat or stress more often than with training."

### HRV (3.1)

| Parameter | Value | Source |
|---|---|---|
| Recording | 30 s settle + 120 s recorded; the first 30 s of the recording are discarded (60 s stabilisation), the last 90 s analysed | [7][8] |
| Quality gate | ≥ 80 % of beats retained by the artefact filter **and** ≥ 60 s of clean data; otherwise "repeat" | inferred |
| Late note | shown on the result screen when measured > 60 min after the night's wake-up (not stored) | [26] protocol; inferred |
| 7-day value | mean lnRMSSD of days −6…0, ≥ 3 values; "reliable from 5" note | [9][10] |
| Baseline | days −60…−8, ill days excluded, ≥ 14 values spanning ≥ 21 days | [3][34] + inferred |
| Low (off) | 7-day mean < mean − max(0.5 SD, 0.03) | [1][3][34] |
| Sharp drop (off) | today and yesterday both < mean − max(1 SD, 0.06) | adapted from [4]; the 0.06 floor is inferred (twice the band floor) |
| High | 7-day mean > mean + max(0.5 SD, 0.03): shown, never off | [13] (trained athletes only) |

Note: READINESS.md defines the windows as days −6…0 and −60…−8 (resting HR −37…−8), so day −7 belongs to neither. Implemented literally.

## 3. Light (3.5)

- Count of signs with status *deviation*; *expected* counts as normal. 0 = green, 1 = orange, ≥ 2 = red (our choice).
- **Provisional**: no check-in today → note "Provisional: fill in your check-in, the most sensitive sign."
- **Ill**: level red, badge "Rest today", note first; DayPlanner returns recovery with "You marked yourself ill …", even on a match day.
- **Shared cause** (≥ 2 signs off), first match wins: 3+ drinks logged in today's check-in → yesterday's evening match → yesterday's match → a night of ≤ 6 h. "Check-in and sleep are off, most likely for one shared reason: 3 or more drinks yesterday."
- **Persistence**: a sign off ≥ 3 days in a row adds "HRV off for 4 days in a row." (past days judged on the whole day's data).
- **Basis**: "Based on 3 of 4 signs."
- The widget snapshot maps *expected* to normal.

## 4. Recovery charts (3.6)

Same functions as the verdict. Band = exactly the decision band (check-in: post-match band on MD+1/MD+2 with history; resting HR: the sustained band; HRV: mean ± half band; sleep: from the line under which a night is off, max(6 h, min(7 h, usual − 1 h)), to usual + 1 h). Extra line for the latest day: resting HR acute line, HRV sharp-drop line. Sleep guide lines 7 h, 6 h and the learned need. Matches, evening matches and ill days marked; expected days drawn as circles; caption adds "N as expected after a match".

The caption names what the latest day is, never "inside" for a point outside the band: off with the rule that fired (check-in below the range or one answer well below its usual; sleep short or a 3-night shortfall; resting HR 7-day average above or high on N of the last 3 days; HRV 7-day average below or today and yesterday well below), expected after an evening match, or above / below the band where that is not off (a high check-in, a long night, a low resting HR, a high HRV).

Both axes carry values (dates; the sign's own numbers with grid lines). Tapping a chart opens it day by day: a taller chart where dragging shows one day (rule and note: date, value, that day's own measurement, the verdict; per-day VoiceOver labels on the line) and a list of every day, newest first, with the value, that day's usual range and `RecoveryPoint.note`. The note uses the same findings as the verdict, worded for any day: check-in below the range, one answer well below its usual, or below the post-match range; sleep 6 h or less, under 7 h and more than 1 h under the usual, or the 3-night shortfall; resting HR 7-day average above or high on N of the last 3 days; HRV 7-day average below, or that morning and the one before well below; else expected after a match, inside, above or below the band (with "not counted as off" where that applies), still learning, or (HRV) too few values in the last 7 days. Periods: 4 weeks, and 13 weeks (`RecoveryTrends.historyDays`) when older days exist. Only that view reads Apple Health further back (sleep +60 days for the sleep need, resting HR +40 days for its baseline); with the same input it judges its last four weeks exactly like the four-week charts (test `longerPeriodKeepsTheLastFourWeeks`). Design choices, not research: the 13-week period, dragging only on the day-by-day chart (the four-week cards open it with a tap, so a drag there keeps scrolling the screen).

## 5. Sleep need and bedtime (3.7)

| Rule | Value | Source |
|---|---|---|
| Need | median of good nights (quality ≥ 4, ≥ 5 in 60 days), else all nights (≥ 7), else 8 h; clamp 7–10 h; nights after evening matches, after 3+ drinks and ill nights excluded | [21][33] + inferred |
| Good-night range | 25th–75th percentile shown with the basis line | READINESS.md |
| Before a match | 30 min earlier on each of the 2 nights before | [21][30][31]; 30 min / 2 nights inferred |
| Evening match tonight | line "a later night is normal afterwards" | [35] |
| Evening after an evening match | 30 min earlier + 20–30 min early-afternoon nap line | [21]; 30 min inferred |
| Debt lines | 3-night shortfall ≥ 1.5 h (as before), else 7-night shortfall ≥ 3 h with "studies suggest about four days … make up 1 hour" | [33] |
| Early kickoff | "go to bed earlier rather than cutting the end of the night" | [19] |
| Caffeine cut-off | usual bedtime − 9 h, rounded down to the half hour; used in the check-in question ("Caffeine after 1:30 pm yesterday") | [37] (8.8 h for ~100 mg) |

## 6. Patterns and habits (3.8, 3.9)

- **Pattern test** (`PatternTest`): n ≥ 5 per group, |difference| ≥ the signal's smallest worthwhile change (HRV max(0.5 × baseline SD, 0.03) as %, resting HR 2 bpm, check-in 2 points, sleep 20 min), "Clear in your data." when the 80 % interval excludes 0 (Welch t-interval of means, t-quantiles from a table), otherwise "A hint, not yet clear." n is always shown. Inferred statistics.
- Existing check-in patterns now need 5 matches; the post-match dip needs ≥ 2 points and carries the label; the sleep-before-match pattern uses the same test.
- **New**: personal post-match curves for HRV (% of the pre-match baseline) and resting HR (bpm vs median), days 1–4, "back in range by day N"; previous day's load (hardest vs easiest third of days with sRPE load) against the next morning's check-in [32].
- **Habits**: ≥ 5 mornings per group in 90 days; MD+1 mornings and ill days excluded from both groups; when ≥ 70 % of "with" mornings are weekends, only weekend mornings are compared (inferred). Alcohol adds next-morning HRV (% of baseline) and heart rate (strap morning HR, else Apple RHR) lines and, with ≥ 5 mornings each, 1–2 vs 3+ drinks; plus a neutral context line [26][36]. Caffeine stays on sleep (hours or quality) [37]. Outside stress compares the check-in without its stress answer and adds a descriptive HRV line. A difference smaller than the SWC reads "No clear difference in your data so far."

## 6a. Numbers in sentences

Checked by the scenario tests (`ReadinessScenarioTests`, `SleepScenarioTests`, `RecoveryInsightScenarioTests`): every sentence quotes numbers that agree with its verdict after the same rounding.

- Resting HR and HRV values and ranges are whole numbers; when whole numbers would put the value on the wrong side of the range (57.4 above a range ending at 57.2 reads "57, above 51–57"), one decimal is shown, and closer than that two decimals rounded away from the bound (`ReadinessCalculator.quote`). The insight headlines and their "usual range" tiles use the same numbers.
- The post-match check-in range is the whole totals that count as expected (ceiling of the lower bound, floor of the upper).
- Insight headlines: a check-in off for one answer quotes that answer, not "below your usual"; resting HR off by the acute rule only quotes the high day; HRV off by the sharp drop only quotes this morning; a resting HR below its range and an HRV above it say so; green reads "No sign is off" (a sign can be expected or above its range on a green day).
- Values that are not numbers (NaN, ±∞) are left out of every series before any rule runs.

## 7. Not done (open)

- HRV steadiness (CV7, "steady / variable") on the Recovery card and as an insight.
- Sleep-onset latency from in-bed samples (still 15 min) and the weekly recompute of the sleep need.
- Early-wake note in the sleep sign on match days (only the bedtime line for early kickoffs exists).
- Evening vs afternoon matches → next night's sleep insight; post-match curve for the check-in and sleep as one combined card.
- Recovery caption "3 of them within 2 days after a match": replaced by "N as expected after a match".
- Reference lines "only on tap": all guide lines are drawn.
- n-of-1 validation of the light against later session ratings (READINESS.md 5).

## 8. Assumptions that would change these rules

As in READINESS.md section 5, plus: if phase A's nap handling changes `SleepPlanner.need` or the night total, the debt and need numbers here follow it automatically; if a soccer-specific HRV trial in amateurs shows no benefit, the HRV sign should become information only.
