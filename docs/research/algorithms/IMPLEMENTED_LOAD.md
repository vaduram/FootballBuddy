# Load, fatigue and planning: what phase B implemented

State: 29 Nov 2026, branch `feature/metrics-phase-b`. Companion to [LOAD.md](LOAD.md) and [PLANNING.md](PLANNING.md): what the code now does, with which defaults, where each default comes from, and what is still inferred or missing. Phase A (rolling 7-day weekly load in `Readiness.swift`, unrated sessions, top speed, sprints, check-in SD, naps, max HR) is merged; it is described in IMPLEMENTED_READINESS.md and only its load trend is touched here.

Decision by the product owner: effort × minutes (sRPE) stays the headline load number. Heart rate and mechanical load are added channels.

## 1. Code map

| File | Content |
|---|---|
| `LoadChannels.swift` | `HeartRateProfile` (seconds per bpm, stored in the session index), `BanisterTRIMP`, `MatchReference`, `LoadCalibration` (everything learned from the history), `SessionLoad` (one session in all channels), intensity classes |
| `ResidualFatigue.swift` | `FatigueParameters`, `ResidualFatigue.state` (leftover fatigue index), `FatigueCalibration` (personal fit) |
| `HardDays.swift` | hard-day rule, `HardDayLedger`, streak limits derived from the fatigue model, `TrainingMemory`, `RestDayCall` (streak + fatigue + readiness as one rule) |
| `DayBase.swift` | the planner's schedule base for days ≥ 3 days from matches (team hard day, normal team day, free day) |
| `DayPlanner.swift`, `TargetLoad.swift`, `ActivitySuggester.swift`, `PersonalInsights.swift` | wiring (small edits) |
| `LoadStrings*.swift` | all new texts, six languages; three new metric explanations (`heartRateLoad`, `freshness`, `hardDays`) and an addendum to `dayAdvice` |
| Tests | `LoadModelTests.swift`, `HardDayPlanningTests.swift` (the reports' worked examples are test cases) |

## 2. Session load (LOAD.md 3.1)

**Headline load L (AU).** Rated: effort × recorded minutes (the whole recorded session, §9). Unrated with usable heart rate: `k_p × TRIMP`. Unrated without heart rate: the player's usual load per minute for that kind of session × recorded minutes (median load ÷ median recorded minutes of ≥ 3 rated sessions of the kind in 42 days; defaults 6/min for training = 450/75, 8/min for a match = 720/90). Every estimate is flagged (`LoadSource.heartRate` / `.duration`) and shown as "Load about …, estimated from …: rate the effort for accuracy".

**k_p (effort × minutes per TRIMP unit).** Median of `L / TRIMP` over the last ≤ 10 sessions that have both a rating and heart rate passing the gate; needs **3** such sessions (the product owner's number; LOAD.md 3.1 suggests 5). Default **3.0** (LOAD.md 3.1, placeholder): with 60/190 bpm, LOAD.md's 90-minute example (163.6 TRIMP) becomes 491, close to effort 5.5 × 90 = 495.

**Heart-rate profile.** At analysis time the active intervals are walked second by second. Samples ≤ 10 s apart are joined linearly (optical sensors send about every 5 s); across a longer gap each sample stands for at most 5 s on each side and the rest counts as gap. Each second is binned to the nearest bpm. The profile, not a TRIMP, is stored in `SessionSummary.heartRateProfile`, so TRIMP and hard minutes are recomputed when resting or maximum heart rate is learned later. Summaries saved before this get one reindex after the app starts (in the background, `SessionReindex`).
- *Inferred:* the 10 s / 5 s rules (LOAD.md only says "cap Δt at 10 s"), reading each second at its middle.
- **Sensor:** a fitness test's stored source wins; otherwise a median sample interval ≤ 2 s means chest strap, else optical. *Inferred.* The optical/strap flag is shown with the session: for a wrist recording the heart-rate load is called approximate (also the load estimated from it) and a "Why?" line gives the reason: with the same ECG sensor in a vest instead of a strap, a 3.3 % error in heart rate became a 9.0 % error in TRIMP [Parak 2021, Sensors 21(24):8411, https://pmc.ncbi.nlm.nih.gov/articles/PMC8706206/, full text: MAPE of heart rate 0.76 % with the strap and 3.32 % with the vest, of TRIMP 0.38 % and 8.99 %; 25 recreational adults, mostly light exercise, all authors employed by the sensor's maker, which the line says; research report 5.1, note 02]. The line adds that the effort rating stays the main load number. With a strap there is no label (December 2026, package B5).

**Banister TRIMP.** `x = clamp((HR − HRrest)/(HRmax − HRrest), 0, 1)`, `TRIMP = Σ minutes · x · 0.64 · e^(1.92x)` (men's coefficients [SS R5]; with "Values from: Women's football" in Settings (package D12b) the women's 0.86/1.67 are used instead, in every place a session's TRIMP is worked out: `LoadCalibration.learn(weighting:)` takes `AppSettings.loadWeighting` and has no default; the TRIMP is not stored but read from the stored `HeartRateProfile` when shown, so the choice changes the loads at once and the ratio of effort × minutes to TRIMP is learned again with it. Without the choice the men's are used, as before. The note in the research (note 02, row 41) is that the women's weight is 5 to 19 % higher and that most of the difference disappears in the per-player calibration (the note's own calculation, not tested here).. The women's coefficients are Banister's published ones, kept in code since the first version; the app has no data to say that they fit an amateur player better than the men's). Blocks: easy x < 0.6, moderate 0.6–0.8, **hard x ≥ 0.8** (LOAD.md 3.1). Outputs: TRIMP, minutes per block, hard minutes, hard minutes' share of TRIMP.
- **Quality gate** (LOAD.md 3.1): gaps < 20 % of active time and ≤ 2 % of the covered time above HRmax + 5; otherwise no heart-rate load. The gate is on time, not on sample count, because only the profile is stored. A cadence check is not implemented (no cadence in regular sessions).
- **HRrest:** median of the last 30 days of Health resting heart rate, needs ≥ 14 days (LOAD.md 4; the %HRR zone mode in FITNESS.md needs only ≥ 7 days, `RestingHeartRateBaseline.minimumDays`; the difference is not justified in the sources, minor); otherwise 60 bpm, and the session says so. **HRmax:** the app's existing maximum (age estimate raised by the measured sustained maximum, or the player's choice).

**Hard minutes.** Minutes at x ≥ 0.8 from heart rate. Without heart rate, the effort-based fallback lives in the hard-day rule (effort ≥ 7 for ≥ 20 min) rather than as a minute count, so that heart-rate and effort numbers are never mixed in the target hint.

**Mechanical load M (match equivalents).** `ME_HSR = HSR / ref_HSR`; with three matches that have accelerations, `M = 0.6·ME_HSR + 0.4·acc/ref_A`, otherwise `M = ME_HSR` (LOAD.md 3.1 c). References: median of the last ≤ 8 matches with ≥ 60 active minutes, needs 3; fallback `ref_HSR` = 500 m ([SS R68], placeholder), no fallback for accelerations. Off for goalkeepers and for sessions without GPS. Sprints stay a count only. With women's values (package D12c) the season, card and running trends count fast running at 19.0 / 23.0 km/h, but this channel and its 500 m fallback stay on the men's 19.8 km/h band: no women's amateur reference exists in docs/research, and once three matches are in, the median of the player's own matches replaces the fallback, so the ratio is the player's own either way.
- *Research, Dec 2026 (topic 01, decision C3):* decelerations are out of M and out of its reference (`ref_A` is the median acceleration count of the last ≤ 8 matches), because 1 Hz GPS cannot measure them and `ACCELERATIONS.md` hides them. The stored `SessionSummary.decelerations` stays as data only. M is computed from the stored summaries when the screens open, so no stored number changes, the analysis version stays 14 and nothing is recomputed.

**Intensity class** (LOAD.md 3.6, first rule that applies): hard if effort ≥ 7, or ≥ 15 hard minutes, or TRIMP/min ≥ 1.7; easy if effort ≤ 4, or (unrated) TRIMP/min < 0.85; else moderate. Easy sessions over 120 min count as moderate (LOAD.md 3.6 pitfalls).
- *Deviation:* a rating wins over the wrist for "easy" (heart rate can make a rated session harder, never easier); an unrated match ≥ 45 min without heart rate is hard, like in the hard-day rule. *Inferred.*
- The optional "legs vs breathing" question (dRPE) is not implemented and is not a debt, see §8.

## 3. Leftover fatigue (LOAD.md 3.6)

```
R_int(t)  = Σ L_i · e^(−(t − end_i)/τ_class)       τ_easy = 0.5·τ_hard, τ_moderate = 0.75·τ_hard, τ_hard = 2.0 d
R_mech(t) = Σ M_i · e^(−(t − end_i)/2.5 d)
R_int_ref  = typical match L × e^(−0.625/τ_hard)     (fallback 720 → 527)
R_mech_ref = e^(−0.625/2.5) = 0.78
FI = max(R_int/R_int_ref, R_mech/R_mech_ref), read at 07:00 local
```

- **Defaults** τ easy 1.0 d, moderate 1.5 d, hard 2.0 d, mechanical 2.5 d; reference 0.625 d (15 h) after the match; light threshold **0.9**, recovery threshold **1.2** (light = 0.75 × recovery). All from LOAD.md 3.6; the τ anchors are recovery time courses (Stanley 2013, Seiler 2007, Silva 2018, Marqués-Jiménez 2025), the thresholds are app choices. The level is judged on the whole percent the player reads, so an index of 1.196 ("about 120 %") is a recovery day, as the guide says.
- **Tests reproduce LOAD.md's table:** 1 hard → 333 AU / 0.63; 2 hard → 535 / 1.02 (light); 3 hard → 657 / 1.25 (recovery); 4 light → 187 / 0.35; Mon + Thu → 407 / 0.77; three trainings at 0.4 ME → mechanical 0.85.
- *Inferred:* session end = start + active time (breaks between halves are not stored in the index); the morning reading at 07:00. Evening sessions ending around 19:30 are therefore ~11.5 h before the reading, not the 15 h of LOAD.md's examples, so two 75-minute sessions at effort 7 (525 AU each) already reach 1.25. With LOAD.md's hard session (effort 7 × 65 min) two days give 1.09 (light) and three 1.33 (recovery).
- The player sees "Leftover fatigue: about 110 % of the morning after your typical match" on the Today load card, and "Based on typical recovery times…" until the fit has run.

**Personal calibration** (`FatigueCalibration.fit`), only with ≥ **30** morning check-ins in the last 180 days whose previous day had a session:
1. τ_hard from the grid {1.0, 1.5, 2.0, 2.5, 3.0} d (easy/moderate scale with it): the strongest negative Spearman ρ between the morning FI and that morning's fatigue + soreness items. Adopted only if ρ ≤ −0.3 and it beats the default's ρ by ≥ 0.05, and only if the same rule picks the same value on the earlier and on the later half of the mornings (stability check, 20 Dec 2026, decision C8); else 2.0 stays.
2. Recovery threshold: least-squares line of the check-in deviation on FI, the deviation in units of the check-in sign's line, (T − M) / max(SD, 2 points), over the same 28-day baseline as the check-in sign (the last 28 days without the two days after a match and without ill days; `LoadCalibration.learn` passes the played matches; ≥ 10 entries over ≥ 14 days); the FI where the predicted deviation reaches −1 becomes the threshold, clamped to [0.9, 1.6]; only with a negative slope and ≥ 30 pairs. Light = 0.75 × that. *Decided 4 Dec 2026 (Z5).*
3. Not implemented: lnRMSSD instead of wellness (LOAD.md 3.6 step 3).
Tests: a synthetic quick recoverer (τ = 1 d) is found; random check-ins keep the defaults; fewer than 30 check-ins keep the defaults; a τ that changes from 1 d to 3 d halfway keeps the default (`SRPEHonestyTests`).

## 4. Hard days and the day suggestion (PLANNING.md B2, B3, R1, R3)

**Hard day** (B2): a match ≥ 45 active minutes, or a rated session at effort ≥ 7 lasting ≥ 20 min, or the day's L (rated + estimated) ≥ **0.65 × typical match L** (720 until 3 rated matches ≥ 60 min). ≥ 15 hard heart-rate minutes also count, rated or not (decided 4 Dec 2026, Z3; before only without a rating). An ordinary team session at effort 6 × 75 = 450 is not hard; 7 × 75 is.

**Streak S** = consecutive hard days ending yesterday. **Limits come from the fatigue model:** the smallest N for which N consecutive hard days of 455 AU, read 0.625 d after the last one against the 720 reference, reach the light / recovery threshold. With the defaults this is exactly PLANNING.md's **S ≥ 2 → at most light, S ≥ 3 → recovery**; a personal fit moves each limit by at most one day (τ_hard 1.0 → 3 and 4; τ_hard 3.0 with threshold 0.9 → 2 and 2). This replaces PLANNING.md's separate "personal recovery profile R" (B6), which is not implemented.

**One rest-day rule** (`RestDayCall`): level = max(streak level, fatigue level), then LOAD.md 3.6's readiness tiers: recovery level but every known sign normal (≥ 2 known) → light ("your readiness signs are all normal"); light level and a sign off → recovery. The reason names the source: "Rest day due: 3 hard days in a row (Wed, Thu match, Fri). Easy movement is fine." or "…your recent sessions leave you about as tired as the morning after a match (125 %)", or the legs version when the mechanical side is larger. The same call lowers the target (TargetLoad) and the week plan's extras.

**Schedule base for days ≥ 3 days from matches** (R1 step 1), so days without a fixture are no longer all "main":
- team day: **main** if it is the team day closest to MD−4/MD−3 in the match week (ties go to the earlier day); without a match within 7 days, the weekday the player's own sessions show as hardest (median training L per weekday over 42 days, ≥ 2 sessions each on ≥ 2 weekdays, ≥ 10 % above every other weekday); otherwise alternation (1st, 3rd … team day of the week main, the others **moderate**);
- free day with a known schedule: moderate, optional;
- no schedule known: a known match ≥ 3 days away keeps the old main day; with no match either, moderate (or main on the learned hard weekday).
- MD+2 with a team session: moderate ("go, at a moderate effort of your own"); without: light, as before.
- MD+1 after a match < 45 min or < 50 % of the typical match L: moderate, optional top-up (Martín-García 2018 [pro]).
- Match day after S ≥ light limit: "…tomorrow is a rest day".

**Team days** (R1 step 5): when the final type is below the schedule type, the advice keeps the session and says how to go: "At team training keep your own effort around 3–4 of 10: sit out the hardest drill or game, skip extras today and tell your coach", or on a recovery day "do the warm-up and keep the rest very easy".

Unchanged: congestion, readiness steps, short night, the existing load-well-above step (its input is phase A's).

## 5. Target load (LOAD.md 3.4, PLANNING.md R2)

- **Fatigue override:** the rest-day rule above, applied to the type the plan is computed for (idempotent with DayPlanner's).
- **Weekly budget:** `projected = done (Mon…yesterday, rated + estimated) + today's upper bound + usual session × team sessions still scheduled until Sunday (match days left out)`; if `projected > 1.3 × usual week × planFactor` the type steps down one level and the upper bound is cut to the room left (never below the lower bound). planFactor: pre-season build 1.1, sharpen 0.6, comeback week 1 0.7, else 1.0 (LOAD.md 3.4, inferred). The usual week is the number the load card shows (`LoadTrend.usual`). When a plan factor other than 1.0 sets the line, the sentence quotes that limit ("against this week's plan of about …"), not the usual week: in a sharpen week 1463 can be over the line and still under the usual 1500.
  - *Interpretation:* LOAD.md's `A7_yesterday + high + planned` only adds up to a 7-day sum if "A7_yesterday" means the calendar week so far, so the budget uses the calendar week. *Inferred.*
  - *Resolved 4 Dec 2026 (Z6):* the usual week counts estimated sessions too, like `done`.
- **Hints** (LOAD.md 3.4 step 4, inferred bands): hard minutes main 10–25, moderate 5–12, light ≤ 5, activation ≤ 5 in short bursts, recovery 0 — only with a heart-rate session in the last 42 days; high-speed running main 0.3–0.6, moderate ≤ 0.3, light ≤ 0.15, activation ≤ 0.1 match equivalents — only after 3 own matches. Example: "Load today 450–560 · for example 70 min at effort 7–8 · with 10–25 hard minutes".
- Not implemented: comparing today's hard minutes and ME with the hint after the session. MD−2/MD−1 team-session ceilings and the plan week's goal as the budget line came with R7–R11 ([PLANNING.md, Implemented](PLANNING.md#implemented-29-nov-2026)).

## 6. Two ledgers (PLANNING.md R4)

- Today's load card: the weekly load as before, then **hard days** ("2 hard days in the last 7 days · usually 2"), the streak when ≥ 2, "more hard days than usual" (≥ usual + 2; it adds "even if the load looks normal" only when the load card is not well above usual, "and the load is well above usual too" when it is, and nothing without a usual load week) or "nothing hard in the last 7 days", leftover fatigue, and one sentence: "Load counts how much you trained, hard days how hard. Four easy sessions can add up to the load of two hard ones, but they don't tire you or keep your speed the same way."
- Trends' weekly load card: the hard-day line and the same sentence. The load insight (PersonalInsights) shows hard days as a number.
- Usual hard days = median count per 7 days over the six weeks before (needs four complete windows).
- Test: 4 × 225 (900 AU) vs 2 × 455 (910 AU) — equal load, 0 vs 2 hard days, fatigue ≈ 2.65× (LOAD.md: 2.9× at 15 h).
- Session details show how the load was found, the hard minutes and their share, and high-speed running against the typical match.

## 7. Calibration timeline

| What | Default | Personal from | Needs |
|---|---|---|---|
| HRrest | 60 bpm | median Health resting HR, 30 days | ≥ 14 days |
| k_p | 3.0 | median of last ≤ 10 rated sessions with heart rate | ≥ 3 |
| Usual load per minute | 6 (training), 8 (match) | rated sessions of the kind, 42 days | ≥ 3 |
| Typical match (L, HSR, acc/dec) | 720 AU, 500 m, none | last ≤ 8 matches ≥ 60 min | ≥ 3 |
| τ_hard | 2.0 d | grid fit vs fatigue + soreness | ≥ 30 qualifying check-ins |
| Recovery threshold | 1.2 (light 0.9) | check-in sign line crossing (1 SD and 2 points) | ≥ 30 pairs with a baseline |
| Streak limits | 2 / 3 | follow the two rows above; the guide and the day-advice text quote the player's own limits | — |
| Hard weekday | none | median training L per weekday, 42 days | ≥ 2 weekdays × 2 sessions |

## 8. Still inferred or open

- The dRPE question (legs against breathing) is not a debt and should not be introduced as one: breath and legs ratings differed in 22 % of units (range 0–64 %) in two elite men's teams with no proven link to external load [Houtmeyers et al. 2022, IJSPP 17(9):1415–1424, https://doi.org/10.1123/ijspp.2021-0550, abstract only] (research note 03).

- Every threshold marked "app default" above: τ values (anchored, not fitted), FI tiers, 0.65 hard-day share, hint bands, planFactors, 1.3 budget line, k_p default, 500 m HSR fallback, the 0.6/0.4 mechanical weights. No outcome study supports any of them for amateurs.
- Optical heart rate in football has one field validation, for a Fitbit Charge 4 against a Polar H10: bias −16.5 bpm, MAPE 17.5 %, 35.5 % of the time with an error of ≥ 20 bpm in football, against 2.5 % when running [Ceugniez et al. 2025, JMIR mHealth uHealth 13:e54871, https://pmc.ncbi.nlm.nih.gov/articles/PMC11735015/]. For Apple Watch there is still none. TRIMP from the wrist is least reliable in the hardest minutes.
- Not implemented from the reports: training-status matrix and intensity distribution (LOAD.md 3.5); personal recovery profile R (B6, replaced by the fitted fatigue model); monotony note; R5 placement rules (no 3-hard-day blocks in the projected week); the women's TRIMP setting is now built (see above); the calibration of the load model still reads references from men's football: `MatchReference.defaultHighSpeedMeters` (500 m at 19.8–25.2 km/h, amateur regional players, [SS R68]), `MatchReference.defaultLoad` (effort 8 × 90 min), `TargetLoad` and the weekly plan built on them. "Values from" does not change them (package D12b); they are replaced by the player's own matches after three.
- The readiness trend layer and graded easing (R13) are in [PLANNING.md, Implemented](PLANNING.md#implemented-29-nov-2026).
- Phase A interaction: the budget and the day planner's load-well-above step read `LoadTrend` as phase A leaves it.
- Break pause (LOAD.md 3.2 pitfalls, 30 Nov 2026): while a break runs (10+ full days without a session) and for 14 days after the return, `LoadTrend.pause` hides the usual week from everything here: no budget against the usual week, no load-well-above step, no under-load add-back (R13). The card says "No session for N days …" during the break and "Back after N days …" after it. Any logged session ends the break, extras included (Z7, 4 Dec 2026).

## 9. The effort rating made honest (research Dec 2026, topic 03; decisions C8, C23, P12, P13, Q1; 20 Dec 2026)

- **One duration (P13, Q1).** The minutes in effort × minutes are the whole recorded session: from its start to the end of its last active interval, pauses and the break between periods included (`SessionRecord.recordedSeconds`, `SessionSummary.recordedSeconds`). It feeds the stored load (`SessionAnalysis.load`), the load on the session screen, the estimate of an unrated session (`LoadCalibration.load`) and the player's usual load per minute (`loadPerMinute`). A guided workout's minutes are its whole elapsed time on the watch, the player's pauses included (`GuidedResult.minutes`; before, pauses were left out), and an extra counts the minutes the player confirmed (`WorkoutLoad`). Active minutes stay where the thing measured is play: the hard-day and intensity rules, per-90 numbers, distance. **Analysis version 15:** the stored `load` changed its definition, so every summary is recomputed once after the update; matches with a half-time break and sessions with pauses read higher than before (a 2 × 45 min match with a 15 min break: effort 7 gives 735 instead of 630). Version 14 keeps its meaning for everything else.
- **"Added later" (C8).** `SessionDetails.effortRatedAt` is stamped by `SessionLibrary.updateDetails` and `changeKind` when the rating changes (cleared with it); a rating that arrives with the watch's session has no stamp. `LateRating.isLate`: more than 48 h after the end of the session (**our choice**, see LOAD.md 3.1). Shown on the session screen (mark and "Why?" with the source), in the week review's session list, and as a count on the load cards (`LoadTrend.lateRated`, the last 7 days). The value counts in full. Sessions only: a guided workout rated later on the phone carries no mark.
- **Session without the watch (C8).** `ManualSession` / `SessionLibrary.addManual`: kind, start, length (5–300 min, a design choice) and effort make a session with one active interval and no places or heart rate (`SessionRecord.addedByHand`). It counts like any rated session in the load, the hard days and the fatigue; the card, per-90 numbers and trends leave it out as any session without distance (`SeasonCalculator.MatchExclusion.noGPS`). The weekly review asks "Did you train without the watch?" with a button, and names the planned team trainings of the week that have no session on their day (`WeeklyReview.missingSessions`; days with a fixture, a logged extra or a paused team are skipped).
- **Return after a break (C8).** `LoadTrend.returnShare`, see LOAD.md 3.2 pitfalls. At least 14 days of history before the break (**our choice**).
- **P12 (no pre-filled value on the watch) is replaced.** See §10: the picker opens on an estimate from the data (Martin, 22 Dec 2026).
- **Rating to Apple Health (C23).** Already implemented before this package: `HealthWriter.saveEffort` writes `workoutEffortScore` and relates it to the matching soccer (or, for a fitness test, running) workout, when the player allows saving to Health; ratings arriving in the background wait in `PendingEfforts` and are written when the app is in front. A rating given or changed on the phone later is written too. Not written: ratings of guided workouts and extras (they are not soccer workouts in Health). Whether Apple's own Training Load counts a third-party workout's effort is unverified (research note 16).
- **Label "hard day outside football" (C8).** `AppSettings.hardDaysOutside`: the player marks the day of a session on the session screen; the week review shows it on that day's sessions. A note only: no load, hard-day count, fatigue, readiness or advice reads it (`SRPEHonestyTests.theLabelChangesNoNumber`).
- **Stability check of the personal time constant (C8).** See §3: a personal τ_hard needs the same pick on both halves of the mornings.

## 10. Effort filled in from the data (Martin, 22 Dec 2026)

Code: `EffortEstimate.swift`. Every effort picker opens on an estimate, marked "Estimate from your data". All numbers here are design choices (D) unless a source is given.

| Session | Estimate |
|---|---|
| Football session, guided run, ride or swim with usable heart rate | `k_p × TRIMP / recorded minutes`, rounded, 1–10: the inverse of §2, with the same quality gate, resting heart rate, weighting and ratio. The iPhone sends the watch these three (`WatchSettings.effortScale`; paired devices only). |
| The same without usable heart rate | guided: the upper end of the plan's target effort; football session: 5 |
| Gym session | upper end of the set's target effort; +1 when more than half of the rated sets were "hard", −1 when more than half were "easy" |
| Guided strength, core, plyometrics | upper end of the plan's target effort |
| Mobility and yoga sets | unchanged, fixed (2, breathing 1) |

**Example.** Resting 60, maximum 190, ratio 3.0 (default), 80 % of a run at 162 bpm (zone 4) and 20 % at 143 bpm (zone 3): 6 of 10. All of it at 162 bpm: 7.

**Limit: intervals.** The average runs over the whole session, so warm-up, rests and cool-down pull it down. A 4 × 4 min at 175 bpm with 10 min warm-up, three 3-min jogs and 5 min cool-down reads 5, while the workout's target is 8 (`EffortEstimateTests`). So when all the work of an interval plan (bouts with rests in the main part) was done, the cool-down aside, the estimate is at least the lower end of the plan's target effort (`GuidedPlan.effortEstimate`, D); an unfinished one keeps the average. Session RPE is usually higher than such an average after hard intervals (inferred, not checked for this formula). Heart-rate gaps over 20 % of the recording give no estimate.

**Skip.**
- Guided workouts and gym sessions: the estimate is saved with `effortEstimated` (`ActivityLogEntry`, `GymSessionLog`; absent in old data). It counts in the load, weekly totals, fatigue and hard days (`LoadSource.estimatedEffort`), shows as "about 7", and can still be rated.
- Football sessions: stay unrated; their load already comes from heart rate (§2).
- A crash, a dead battery or the low-battery save (the question was never shown): stays unrated, no estimate.
- A guided workout asks once by notification, as before (H10, thinned by P36). A gym session gets no notification, as before; its summary has "Add effort".

**Nothing learns from a flagged estimate:** not `k_p` (it reads session ratings only), not the usual load per minute or the match reference (session ratings only), not the workout progression, not the plan's usual efforts and effort gate. It does count in the weekly load and therefore in the usual week, as any load does.

**A prefill saved unchanged is the player's rating.** Anchoring risk: a player who taps Save without thinking confirms the app's number. For football sessions that number is `k_p × TRIMP`, so it also feeds `k_p` and keeps it where it is (self-confirming, no drift); the progression sees a gym or guided prefill within target unless it exceeds it. On the iPhone's session screen the estimate is only outlined, not selected, so saving another edit does not rate the session.

**Runs from Apple Health** (decided 23 Dec 2026): the same estimate from the run's heart rate (10 s averages), flagged; no usable heart rate, no estimate (docs/RUN_LOG.md, `HealthRunLoad`).
