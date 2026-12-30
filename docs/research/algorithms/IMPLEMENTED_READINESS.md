# Readiness phase C: what is live

Implementation record for [READINESS.md](READINESS.md) (sections 2, 3.1–3.9 and 4). Branch `feature/metrics-readiness`, November 2026. Reference numbers [n] point to the list in READINESS.md. **Inferred** marks a number or rule that is our own design choice, not a tested threshold.

Product-owner decisions applied: every proposal is implemented except the items under *Not done*; the light stays a transparent count of signs; red at 2 or more signs off (our choice, not tested against outcomes); the light is labelled provisional when today's check-in is missing. The earlier "no composite hidden score" is replaced (story #284, November 2026) by: **one number 0–100 that restates the light and is never hidden**. Every sign's points are shown and add up to it, its bands are the light's colours, and no rule reads it (section 3a). Why: Martin asked for one number; a weighted average of the signs would let a good night hide an HRV drop and put some green days below orange ones (READINESS_SCORE.md 1.4, 2.11), so the number keeps the light's decision and only fine-tunes inside it.

Code: `Packages/AppCore/Sources/AppCore/` — `Readiness.swift` (signs), `ReadinessContext.swift` (matches, ill days), `ReadinessEvaluation.swift` (light and notes), `ReadinessScore.swift` and `ReadinessScoreReport.swift` (the number, its sentences and its 28 days; texts in `ScoreStrings+xx.swift`), `HRVRecording.swift`, `SleepPlan.swift`, `RecoveryTrends.swift`, `PersonalInsights.swift`, `Habits.swift`, `PatternTest.swift`, texts in `ReadinessStrings+xx.swift` and `MetricGuide`. Tests: `ReadinessSignsTests.swift`, `ReadinessPatternsTests.swift`, `ReadinessScoreTests.swift` and the updated older suites.

## 1. Context used by every sign

| Item | Live rule | Source |
|---|---|---|
| Matches | Recorded match sessions and fixtures that are over, one per day (`PlayedMatch.from`). | — |
| Evening match | Kickoff 18:00 or later (fixtures with a time; recordings by start time). | [35] |
| Post-match days | MD+1 and MD+2. | [11][22][23] |
| Marked mornings | Cold water or alcohol logged for the evening, or the cycle mark (D2, decisions C25, P63, Q6; section 3b): left out of the HRV and resting heart rate baselines like ill days, unless the guard keeps them in. The check-in, the sleep and the habit patterns do not leave them out. | [26][36][40][41]; guard is our choice |
| Ill days | Check-in toggle "I feel ill" (`WellnessEntry.ill`). Left out of every baseline (check-in, sleep median, HRV, resting HR, sleep need, habits, patterns); the light says rest; marked on the Recovery charts. Until Dec 2026 there was no gradual return after the illness (research, topic 19): the next day was a normal plan. The IOC consensus replaces the old "neck check" (symptoms above the neck = light training allowed), which was only expert opinion, by grading severity (light, moderate, severe), a checklist and a test session at 60–70 % of usual intensity, judged after 10–20 min and again after 24 h; fever, chest symptoms or palpitations mean no training and see a doctor [Schwellnus et al. 2022, IOC consensus on acute respiratory illness, part 1, Br J Sports Med 56:1066–1088, https://doi.org/10.1136/bjsports-2022-105759]. Confidence: high for the content, low for validation of the procedure. Two levels of illness and a card about the first session are decision C19 and in the code since Dec 2026 (`IllnessReturn`; docs/research/SAFETY_CARDS.md part 1, which also corrects this row: the statement describes the self-test for light infections only and puts the return after whole-body symptoms under a doctor's care, and it says itself that little research supports these decisions). | [26]; inferred design |

## 2. Signs

### Check-in (3.4)

| Parameter | Value | Source |
|---|---|---|
| Baseline | last 28 days, without MD+1/MD+2 and ill days; ≥ 5 entries | app default: the usual starts early and settles as check-ins come in; the personal fatigue fit still needs 10 over 14 days |
| Off (normal days) | total ≤ mean − max(1 SD, 2 points) | 1 SD: [24][25]; 2-point floor: inferred from 9–13 % item CV [11] |
| Focal item | an answer ≤ 2 and ≥ 2 below that answer's median; not applied on MD+1/MD+2 | inferred |
| Post-match days | with ≥ 3 earlier matches having a check-in on the same offset: expected if total ≥ mean_k − max(SD_k, 2); off only if below that *and* below the normal-day threshold | [11][22][23] + inferred |
| Fallback | fewer than 3 such matches: normal-day rule, the detail adds "You played yesterday / two days ago" | READINESS.md |

Player sees, e.g.: "Today 15/25. Your usual the day after a match is 13–17: as expected." or "Today 11/25, lower than your usual the day after a match (13–17). Lowest: muscle soreness 2/5."

### Sleep (3.3)

| Parameter | Value | Source |
|---|---|---|
| Short night | ≤ 6.0 h, on the minutes the sentence shows (a night shown as "6 h 0 min" counts); the same rule (`ReadinessCalculator.isShortNight`) for the day advice, the week plan, the extras library and the guide text | [19] |
| Below usual | < 7 h **and** < median of the last 28 nights − 1 h (≥ 14 nights, ill nights excluded), both on the minutes the sentence shows (`isBelowUsualNight`) | [21] + inferred margin |
| Debt | Σ over the last 3 nights of max(0, need − TST) ≥ 3 h (missing nights add 0) | inferred from [33] |
| Evening match | the morning after an evening match: expected when TST ≥ mean − max(SD, 20 min) of ≥ 3 earlier post-evening-match nights; the 3-night debt still counts: the night is excused, the sign stays off and says both (Z2, 4 Dec 2026) | [35] + inferred |
| Habitual < 7 h | 14-night average < 7 h (≥ 10 nights): trend message in the sleep insight and under the Today row, never a daily flag | [21] |

TST is `SleepNight.hours`, which since phase A (merged here) holds all sleep of the 24 h up to the wake-up, naps included. A "night" under 3 h (a nap or a broken recording with the night missing) is no night: the sign says no sleep data, and the usual night, the debt and the Recovery chart leave it out, as the sleep need and the stages already did. One rule, `SleepNight.countsAsNight`, serves every reader: the sign, the usual night, the Recovery chart, the bedtime plan (debt, need, usual wake-up), the habit diary and the sleep-before-a-match pattern.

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
- **After an evening match** (kickoff 18:00 or later, yesterday): when the resting heart rate and the HRV are both off and no alcohol is logged in today's check-in, the HRV becomes *expected* (its detail adds "After an evening match this is expected and is not counted as a second sign off beside the resting heart rate."), so the two make one sign off and the light is orange at most; the check-in and the sleep count as before, and a bad check-in or a short night still gives red. With alcohol logged (1–2 or 3+) nothing is softened. The note under the light is "After an evening match the night is usually shorter, the heart rate higher and the HRV lower. That is expected." (Leota 2025, see READINESS.md 3.5 [38]), or, with alcohol logged, a sentence with both facts and no verdict. It applies to the light, the past mornings' colours and the number (`ReadinessCalculator.afterEveningMatch`). The "off for N days" note reads each sign alone and does not know this rule. Since D2 a morning with alcohol logged is "affected" instead (3b): the two heart signs are shown without a colour and do not decide the light, the note of both facts stays.
- **Persistence**: a sign off ≥ 3 days in a row adds "HRV off for 4 days in a row." (past days judged on the whole day's data).
- **Basis**: "Based on 3 of 4 signs."
- The widget snapshot maps *expected* to normal and a sign that is *affected* (3b) to "learning".

## 3b. Yesterday evening: affected mornings (package D2)

Rule and sources: READINESS.md 3.10. Code: `EveningContext.swift` (marks, the answers of the check-in row, `ReadinessCalculator.affectedMorning`), `EveningStrings.swift` (six languages), hooks in `ReadinessEvaluation.swift` (`components`, `evaluate`, `deviationStreak`), `ReadinessContext.affectedDays`, the guard in `ReadinessCalculator.windows`. Tests: `EveningContextTests.swift`. Settings `eveningMarks` (cold water and sauna row) and `cycleMark`, both off by default.

- **Affected morning.** Marked with cold water, alcohol (any drink logged, the test of `drankLastEvening`) or the cycle mark, and not ill: the HRV and resting heart rate components keep their values and add "Affected. <one sentence>"; `ReadinessComponent.affected` is `true`, the status is `normal`, `hasVerdict` is `false`. So they decide neither the colour, nor "based on n of 4 signs", nor the number 0–100 (it reads the signs that have a verdict; exception in 3a, row 8: with only one such sign left the affected ones move the number inside its colour). The check-in and the sleep count as before. The resting heart rate's detail leaves out the sentence about what a rise comes with (`restingAcuteCause`), and under the resting heart rate cold water has its own sentence that names the rule (`sentenceColdWaterResting`): the two sources measured the HRV only.
- **Elsewhere on such a morning.** The rest-day rule after hard days (`RestDayCall.decide`) reads only signs with a verdict, so an affected sign is no proof of coping. The insight sheets: the readiness sheet shows the two signs in the neutral tone; the HRV and the resting heart rate sheets keep the factual headline (below, above or in the usual range) in the neutral tone, give the component's sentence as the meaning and no advice. Not done: on a morning *expected* after an evening match (3) the HRV sheet still gives the sign's own verdict.
- **Evening match together with a mark.** Alcohol alone: the sentence of 3 stays. Cold water or the cycle mark (alone or with alcohol): one note names the evening match and the marks and says the numbers cannot tell which it was. Without a mark the rule of 3 is as it was.
- **Guard (our choice, no new number).** The marked mornings stay in the baselines, nothing is "affected" and the note `guardNote` shows, when leaving them out would take the HRV baseline below 14 values over 21 days (`hrvBaselineMin`, `hrvBaselineSpanDays`) or the resting heart rate baseline below 14 values (`restingBaselineMin`), and the baseline reached them with the marked mornings in. Tests check one morning more and one less than the line, and the span.
- **Shown only.** Sauna and late caffeine change nothing: a note "Yesterday: sauna, late caffeine." The caffeine sleep pattern and the fixed 13 patterns of `PatternTest` are unchanged. The habit patterns read the baselines without the marks (`ReadinessContext.ignoringMarks`), so the alcohol pattern is as in 6.
- **Stored.** `WellnessEntry.coldWater`, `.sauna`, `.cycleAffects` (optional; absent = not asked) and two settings. The analysis version is not changed: no session value changes.
- **Known limits.** The 7-day windows of the two signs still hold the marked mornings of the past six days. The streak note ("off for N days") stops at an affected morning. The Recovery charts draw each day's own verdict from the baseline without the marked mornings. The row hint under an affected sign on the Today card is hidden. The medium widget draws an affected sign with the "learning" hourglass, on purpose: the snapshot carries nothing about the marks.

## 3a. Readiness number 0–100 (story #284)

Formula A of [READINESS_SCORE.md](../READINESS_SCORE.md) (chapter 2), with the defaults that document recommends for every open decision of its chapter 5. Martin may change them: each is one constant in `ReadinessScoring` (`ReadinessScore.swift`). Every number below is our own design choice; none comes from a study.

**Position of a sign** (`ReadinessScoring.position`, the same baselines and functions as the sign's verdict and the Recovery chart). 0 = the player's usual value, −1 = the line under which the sign is off, +1 = the top of the band; higher is better.

| Sign | Value | Usual (0) | One unit | Notes |
|---|---|---|---|---|
| Check-in | today's total | 28-day mean without MD+1/MD+2 and ill days | max(SD, 2 points) | the focal-item rule is invisible to the position: off → −1 |
| Sleep | last night | median of 28 nights; before 14 nights 7 h | below: usual − line (line = max(6 h, min(7 h, median − 1 h)); before 14 nights 6 h), at least 20 min; above: 1 h | the 3-night debt rule: off → −1 |
| Resting HR | 7-day mean (strap or Apple, as the sign) | median of days −37…−8 | max(1 spread, 3 bpm), sign flipped (lower is better) | the acute 2-of-3 rule: off → −1 |
| HRV | 7-day mean lnRMSSD | mean of days −60…−8 | max(0.5 SD, 0.03) | the sharp-drop rule: off → −1 |

A sign off by any rule counts −1; every other position is clipped to −1…+1.

**Number.** Ā = Σ wᵢ·aᵢ / Σ wᵢ over the signs with a result; n = signs off. `number = 85 + 15 × Ā − 30 × min(n, 2)`, rounded half up. Green is always 70–100, orange 40–65, red 10–30 (`ReadinessScoring.band`); 66–69 and 31–39 never occur, so rounding cannot change the colour. A sign crossing its line drops the number by about 30 at the moment the light changes.

**Points per sign** (`ScoreContribution`): 15 × wᵢ × aᵢ, plus −30 × min(n, 2) / n for a sign off, rounded by the largest remainder so they add up to `number − 85` exactly. Signs off come first, then by size.

| Decision (READINESS_SCORE.md 5) | Default used | Constant |
|---|---|---|
| 1 Introduce the number | yes, never hidden: points always shown, light thresholds unchanged | — |
| 2 Formula | A: the light plus a fine part of ±15 | `usualDay` 85, `spread` 15, `offPenalty` 30, `maxPenalisedSigns` 2 |
| 3 Weights | check-in 1/3, sleep 1/3, heart 1/3 (resting HR and HRV 1/6 each; the heart signs share the third, so without an HRV result resting HR has 1/3); signs without a result are left out and the rest renormalised | `weights` |
| 4 Day after a match | the check-in (and the night after an evening match) sits against the usual day: an expected dip costs up to −5 while the light stays green | `afterMatchAgainstUsualDay = true` |
| 5 Better than usual | HRV above and resting HR below the usual add points up to the top of the band | `betterThanUsualAddsPoints = true` |
| 6 Ill | no number ("You marked yourself ill: no number today. Rest.") | `illDayCap = nil` (a value caps the number and adds an "ill" points line) |
| 7 Precision | whole numbers | — |
| 8 Minimum | 2 signs with a result; the light still shows with 1. When a marked morning (3b) leaves only 1, the affected heart signs fill in: inside the colour, never off (24 Dec 2026, `signsInNumber`) | `minimumSigns = 2` |
| 9 Where | Today card, iPhone widgets, watch complications and Smart Stack at once; the medium widget shows each sign's points | — |
| 10 Name | "Football readiness" (cs „Připravenost na fotbal“, de „Fußball-Bereitschaft“, fr « Forme pour le foot », es «Preparación para el fútbol», pl „Gotowość do gry“), always with "/100", never the bare word of Apple's Readiness (0–10) | `ScoreStrings.name` |
| 11 28-day chart | yes, on the Recovery screen, dashed lines at 70 and 40; VoiceOver reads each day (date, number out of 100, colour in words, no check-in, match or ill) | `ReadinessScoreTrendCard` |
| 12 Validation (READINESS_SCORE.md 4.2) | not built yet; it would run on the device only | — |

**Sentences** (`ReadinessScoring.sentences`, six languages): green — "Today 94, above / close to / below your usual day (85)" (close = within ±5, the noise estimate, `nearUsualPoints`); orange and red — "Today 54: HRV (−32) outside your normal, so below 70"; an expected sign — "As usual for you after a match: check-in −5"; then "Adding points: …" and "Taking points: …" naming only signs with at least 2 points (`namedPoints`), else "All signs are close to your usual values"; a change from yesterday from 10 points (`changeSentencePoints`) or at a change of colour (READINESS_SCORE.md 2.9), naming the sign whose points moved most among the signs with a result on both days (a sign missing on one day was not measured, so it is never named; when no shared sign moved that way there is no sentence); "Provisional: today's check-in is missing …" without a check-in; "The number appears once at least 2 signs have a result (now 1 of 4)" while learning. Past days (yesterday, the chart) are judged on the whole day's data, like the "off for N days" note. The texts never call the number validated, a percentage, a forecast or anything about injury (SPORTS_SCIENCE.md 9.1), and the number is not shared (Community, player card).

**The number never drives anything.** Day advice, the week plan, workouts and the readiness adjustment keep reading the light (`Readiness.level`, the signs); only the Today card, the widgets and the Recovery chart show the number.

**Screens.** Today: the glance card shows the number in a ring with the light's word. The full card (`ReadinessWhySection`, `ReadinessBreakdown`) shows the ring (dotted while provisional), one line naming the sign that took the most points, a bar for each sign that took points, and one folded line for the signs as usual and those not judged; the sentences, notes and each sign's values are one tap away. Without a number it shows the reason (ill or learning) and the signs that are off. Widgets (`ReadinessSnapshot.score`, `.points`): small and medium badge "82 · Ready", medium adds each sign's points, lock screen and watch circle a 0–100 gauge with the number, watch corner the number with "Ready · Light training", rectangular and inline "82 · Ready". A day marked ill and a day without a number keep the old symbol and wording. Recovery: a card above the sign charts with the number of the last 28 days (points coloured by the light, hollow without a check-in, match and ill days marked, breaks over days without a number), dashed lines at 70 and 40. Demo screen `score` opens Today at the card.

**Tests** (`ReadinessScoreTests`): the examples A–G of READINESS_SCORE.md 2.10 (94, 82, 54, 79, 12, 90, 83 → 53 with their points); 20 000 random mixes of signs, positions and signs off (band of the colour, points add up, a better position never lowers the number); 70 random players × 8 days through `evaluate` (every judged day lies in its colour's band, its points add up, no green day is below an orange one and no orange day below a red one, ill days and days with one sign have no number); the sentences and the widget snapshot.

## 4. Recovery charts (3.6)

Same functions as the verdict. Band = exactly the decision band (check-in: post-match band on MD+1/MD+2 with history; resting HR: the sustained band; HRV: mean ± half band; sleep: from the line under which a night is off, max(6 h, min(7 h, usual − 1 h)), to usual + 1 h). Extra line for the latest day: resting HR acute line, HRV sharp-drop line. Sleep guide lines 7 h, 6 h and the learned need. Matches, evening matches and ill days marked; expected days drawn as circles; caption adds "N as expected after a match".

The caption names what the latest day is, never "inside" for a point outside the band: off with the rule that fired (check-in below the range or one answer well below its usual; sleep short or a 3-night shortfall; resting HR 7-day average above or high on N of the last 3 days; HRV 7-day average below or today and yesterday well below), expected after an evening match, or above / below the band where that is not off (a high check-in, a long night, a low resting HR, a high HRV).

Both axes carry values (dates; the sign's own numbers with grid lines). Tapping a chart opens it day by day: a taller chart where dragging shows one day (rule and note: date, value, that day's own measurement, the verdict; per-day VoiceOver labels on the line) and a list of every day, newest first, with the value, that day's usual range and `RecoveryPoint.note`. The note uses the same findings as the verdict, worded for any day: check-in below the range, one answer well below its usual, or below the post-match range; sleep 6 h or less, under 7 h and more than 1 h under the usual, or the 3-night shortfall; resting HR 7-day average above or high on N of the last 3 days; HRV 7-day average below, or that morning and the one before well below; else expected after a match, inside, above or below the band (with "not counted as off" where that applies), still learning, or (HRV) too few values in the last 7 days. Screen order (Martin, 23 Dec 2026): today first (last night with its stages, the signs on their usual range), then the trend over 7 days (`RecoveryTrends.weekDays`, the default) or 4 weeks; the 13-week view was removed as not useful. A period only cuts the days shown, each day is judged on the full history (tests `longerPeriodKeepsTheLastFourWeeks`, `theWeekIsTheEndOfTheFourWeeksAndCountsItsOwnDays`). Design choices, not research: the periods, dragging only on the day-by-day chart (the four-week cards open it with a tap, so a drag there keeps scrolling the screen).

Numbers printed for a day (header, bubble, day list, VoiceOver) follow 6a (`RecoverySeries.quote`): a check-in range is the whole totals that are neither off nor above (ceiling of the lower line, floor of the upper; a total on the everyday lower line is off, so a usual of 18 ± 2 prints 17–20, while on the post-match band a total on the line is as expected); resting HR and HRV print whole numbers and sleep tenths of an hour, with more decimals where rounding would put the value on the other side of its range. Resting HR, like HRV, keeps its band once the baseline is learned, also on a day with fewer than 3 values in its last 7 days; such a day reads "Not judged: too few values in the last 7 days", and so does the caption when it is the latest day. A chart with a single day draws it as a dot (a line through one point draws nothing). Review fixes, 1 Dec 2026.

## 5. Sleep need and bedtime (3.7)

| Rule | Value | Source |
|---|---|---|
| Need | median of good nights (quality ≥ 4, ≥ 5 in 60 days), else all nights (≥ 7), else 8 h; clamp 7–10 h; nights after evening matches, after 3+ drinks and ill nights excluded | [21][33] + inferred |
| Good-night range | 25th–75th percentile shown with the basis line | READINESS.md |
| Before a match | 30 min earlier on each of the 2 nights before | [21][30][31]; 30 min / 2 nights inferred |
| Evening match tonight | line "a later night is normal afterwards" | [35] |
| Evening after an evening match | 30 min earlier + 20–45 min early-afternoon nap line | [21]; 30 min inferred. Research, Dec 2026 (topic 05): [21] is an abstract only; better sources suggest a longer optimum: 30 to < 60 min, most often about 14:00 [Mesas et al. 2023, Br J Sports Med 57(7):417–426, https://doi.org/10.1136/bjsports-2022-106355, abstract only]; 20–90 min at 13–16 h, with 30 min for sleep inertia, and a nap up to about 45 min may lengthen falling asleep [Lastella et al. 2021, Nat Sci Sleep 13:841–862, https://doi.org/10.2147/NSS.S315556]. The line says 20–45 min (decision C10; it said 20–30 min before) |
| Debt lines | 3-night shortfall ≥ 1.5 h (as before), else 7-night shortfall ≥ 3 h with "studies suggest about four days … make up 1 hour" | [33] |
| Early kickoff | "go to bed earlier rather than cutting the end of the night" | [19] |
| Caffeine cut-off | usual bedtime − 9 h, rounded down to the half hour; used in the check-in question ("Caffeine after 1:30 pm yesterday") | [37] (8.8 h for ~100 mg) |

## 6. Patterns and habits (3.8, 3.9)

- **Pattern test** (`PatternTest`): only the fixed list of patterns in `PatternTest.Pattern` is tested; no pattern is formed from the data. n ≥ 8 per group, |difference| ≥ the signal's smallest worthwhile change (HRV max(0.5 × baseline SD, 0.03) as %, resting HR 2 bpm, check-in 2 points, sleep 20 min), "Clear in your data." when the 90 % interval excludes 0 (Welch t-interval of means, t-quantiles from a table) on all the data **and** in the older and the newer half of each group with the same direction (the halves rule is my simplest reading of research note 29, not a published method), otherwise "A hint, not yet clear." n is always shown. The groups are passed oldest first; the shift tests (one group against zero) use the same rule. Inferred statistics.
  - *Research, Dec 2026 (topics 21 and 29, my own simulations, not a published result; confidence medium):* the old test (5 per group, 80 % interval) was a weak protection: with no real difference one test called "clear" in about 19 % of cases and a realistic set of 8 tests in 90 days gave at least one false "clear" pattern for about 55 % of players (the research's simulation). Our own fixed-seed simulation (`PatternTestTests`, independent days, SD 1, SWC 0.5 SD): old rule 18 % per test and 48 % of players with a set of 8 tests; new rule 9.5 % per test without the halves check, 0.45 % per test with it, 2.7 % of players with the set. The research expected about 9–10 % and about 2 %; the per-test number with halves is lower than its estimate because we require both halves, not one. A real difference of 1 SD with the habit on 25 % of days is shown as "clear" after a median of 49 days (quartiles 36–71; old rule 20 days), and in 95 % of simulated players within 120 days. The numbers hold for independent days; days that come in blocks (autocorrelation) were not simulated by us. The mismatch between a median-based SWC and an interval of means concerns only sleep hours and is harmless.
- Check-in patterns that are plain averages (return to normal, share of low mornings) still need 5 matches; the post-match dip needs ≥ 2 points, 8 matches and carries the label; the sleep-before-match pattern uses the same test.
- **New**: personal post-match curves for HRV (% of the pre-match baseline) and resting HR (bpm vs median), days 1–4, "back in range by day N"; previous day's load (hardest vs easiest third of days with sRPE load) against the next morning's check-in [32].
- **Habits**: ≥ 8 mornings per group in 90 days (`PatternTest.minimumPerGroup`); MD+1 mornings and ill days excluded from both groups; when ≥ 70 % of "with" mornings are weekends, only weekend mornings are compared (inferred). Alcohol (Dec 2026, decision C18): the headline is the next morning's heart rate (strap morning HR, else Apple RHR) against the usual, with against without, as the one test `habitNextHeartRate`; with fewer than 8 heart-rate mornings in a group it is sleep length, and the card then says sleep length shows alcohol poorly. The HRV line (% of baseline), the 1–2 vs 3+ drinks split and a neutral context line [26][36] carry no verdict. When more of the evenings with alcohol fall on mornings after a match than on other mornings and there are 8 such mornings with alcohol and 8 without, the pattern compares those mornings with each other and they are not left out; until then the other mornings stay the pattern and a line says how many mornings after matches are missing (with one match a week 90 days cannot hold 8 and 8: see READINESS.md 3.9). See READINESS.md 3.9. Caffeine stays on sleep (hours or quality) [37]. Outside stress compares the check-in without its stress answer and adds a descriptive HRV line. A difference smaller than the SWC reads "No clear difference in your data so far."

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
- **Rozhodnuto 4. 12. 2026 (R13):** spánek ze Zdraví se čte za 88 dní (`RecoveryTrends.healthSleepDays` = 28 + 60), takže každý den čtyřtýdenního grafu se hodnotí stejně jako ve tříměsíčním pohledu a návyky vidí 88 dní.

## 8. Assumptions that would change these rules

As in READINESS.md section 5, plus: if phase A's nap handling changes `SleepPlanner.need` or the night total, the debt and need numbers here follow it automatically; if a soccer-specific HRV trial in amateurs shows no benefit, the HRV sign should become information only.
