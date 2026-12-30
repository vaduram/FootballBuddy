# Football Buddy: readiness, recovery, HRV, resting HR, wellness and sleep

Research brief for the product owner. Date: 2026-11-29. Scope: the Today readiness traffic light and its four signs (check-in, sleep, resting HR, HRV), the Recovery screen, sleep need and bedtime, personal insights and the habits diary. The code is in `Packages/AppCore/Sources/AppCore/` (`Readiness.swift`, `RecoveryTrends.swift`, `SleepPlan.swift`, `PersonalInsights.swift`, `Habits.swift`, `HeartRateStrap.swift`, `iOSApp/HRVMeasurementView.swift`). Earlier research: `docs/research/SPORTS_SCIENCE.md` (chapters 2, 5, 6) and `docs/research/DAY_PLANNING.md`.

## How to read this

- **Evidence level.** A = meta-analysis, systematic review or consensus statement. B = randomised or controlled trial. C = observational or cohort study. D = case study, expert opinion, or our own reasoning.
- **Confidence** that a rule is right: high, moderate or low.
- **[verified]** means I read the number in the abstract (or the full text where marked). **[secondary]** means it came from a paper citing the source, and I could not open the original. **Inferred** means it is our design choice, built from the evidence but not tested anywhere.
- **PRO** marks evidence from professional or elite athletes only. It may not carry over to amateurs who play 2–4 sessions and 1 match a week.
- The references are numbered [1]–[35] at the end. Most were read as abstracts (from Europe PMC or the publisher). Full texts read: Buchheit 2014 (first half), Thorpe 2016 (accepted manuscript) and Altini & Plews 2021.
- None of this is injury prediction or medical advice. Every rule below describes the player's data compared with the player's own usual values.

---

## 0. Executive summary

1. **The current design is mostly sound.** It has separate signs, individual baselines, a 7-day HRV average compared with mean ± 0.5 SD, and no single opaque score. (Since November 2026 the app also shows a number 0–100, but only as a restatement of the light with every sign's points shown: READINESS_SCORE.md, IMPLEMENTED_READINESS.md 3a.) That matches how the HRV-guided trials worked [3][4][5] and what the 2025 review of commercial readiness scores criticises the industry for not doing [29].
2. **The biggest real-world problems are false alarms and slow alarms, not the choice of science:**
   - The check-in flags a predictable dip after every match. Wellness is 35–40 % worse on MD+1 even in elite players [11], so most amateurs will see orange or red every Monday.
   - Sleep under 7 h flags a single night, but the 7 h figure is about *habitual* sleep [21]. The acute evidence starts at ≤ 6 h [19]. A habitual 6.5 h sleeper is flagged every day.
   - Resting HR and HRV use only 7-day averages. Alcohol or a cold appears days late and diluted, while one day's alcohol already moves rMSSD by about 12 % and HR by about 6 % [26].
   - The check-in z-score has no minimum absolute change. A consistent player gets flagged for a 1-point change, and a player whose SD is 0 can never be flagged.
3. **Proposed changes, in order of value:**
   - (a) Match-aware check-in: "expected after a match" compared with the player's own post-match values.
   - (b) An acute rule next to each 7-day rule: HRV like Kiviniemi 2007's two-day rule [4], RHR using Quer 2020's 2-SD episode definition [16].
   - (c) Sleep flag at ≤ 6 h or a 3-night debt. Habitual < 7 h becomes a separate trend message.
   - (d) Better HRV measurement quality: 1 min stabilisation, at least 60 s analysed, beat-retention gate. Use the strap's morning HR as the resting HR for strap users.
   - (e) Use yesterday's Apple resting HR, not today's partial value.
   - (f) Personal patterns and habits shown only when n ≥ 8 per group and the difference exceeds the signal's smallest worthwhile change. Alcohol is also judged on next-morning HRV and HR, not only sleep length.
4. **What the evidence does not support:** weights for a composite score, validated thresholds for amateurs, HRV "saturation" logic for amateurs, and any claim that a traffic light improves performance or prevents injury. HRV-guided training beats a fixed plan only by a small margin [5][6], with fewer non-responders [6]. The honest product claim is "helps you time hard sessions and notice unusual days", not "optimises recovery".

---

## 1. Evidence digest (numbers used by the rules)

### 1.1 HRV (lnRMSSD from a chest strap)

| Topic | Finding | Source, level |
|---|---|---|
| Index | lnRMSSD is the preferred field index. It depends little on breathing rate, unlike spectral indices. | [1] Buchheit 2014 (D, review, full text); [2] Plews 2013 (D, opinion) |
| Recording length | 60 s segments agree with 5 min: ICC 0.98, typical error 0.11 ln units. Agreement drops at 30 s and 10 s. | [7] Esco & Flatt 2014 (C, n = 23 athletes) [verified] |
| Stabilisation | With only 1 min of supine stabilisation, each 1-min lnRMSSD segment matched the 5–10 min criterion (ICC 0.92–0.97). Supine only. | [8] Flatt & Esco 2016 (C, n = 20) [verified via PubMed snippet] |
| Free-living protocol | 28,175 app users measured right after waking, still lying down, for 1–5 min. 9 million measurements; 320 ± 374 measurements per person. | [26] Altini & Plews 2021 (C) [verified, full text] |
| Day-to-day noise | lnRMSSD CV ≈ 10–20 % day to day. Typical error of resting vagal HRV ≈ 12 %. SWC ≈ +3 % for vagal HRV, ≈ −2 % for resting HR. Buchheit: no evidence for a specific multiple of CV for negative changes; a smaller SWC is "an option". | [1] (full text, Table 1) |
| How many days | The weekly mean needs at least 3 randomly chosen valid days. Standardised changes plateau after 3–4 days (PRO, triathletes). | [9] Plews 2014 (C) [verified] |
| | In women's college soccer, 5 days reflect the weekly mean and CV (ICC 0.74–0.99 against 7 days). | [10] Flatt & Esco 2015 (C, n = 9) [verified] |
| Rolling average vs single day | Weekly or 7-day rolling averages are more valid than single days. | [2]; [3] Vesterinen 2016 used a 7-day rolling RMSSD [verified] |
| Normal range | Vesterinen 2016 (recreational runners): MOD/HIT "if HRV was within an individually determined smallest worthwhile change", otherwise low intensity [verified]. Javaloyes 2019 (well-trained cyclists): 4 baseline weeks set the individual range [verified]. The range is described as mean ± 0.5 SD of lnRMSSD [secondary: Javaloyes 2020 and citing papers]. | [3][34] (B) |
| Kiviniemi rule | HIT when HRV increased or did not change. Low intensity or rest if HRV fell below the reference (10-day mean − SD) *or* had a decreasing trend for 2 days. HF power, moderately fit men. | [4] Kiviniemi 2007 (B, n = 26) [verified] |
| Effect of HRV guidance | Better vagal HRV (SMD 0.50 for the RMSSD/SD1 indices, 95 % CI 0.09–0.91; the authors give it as their main result after accounting for methodological factors). The summary over all vagal indices is smaller and not significant: SMD 0.15 (95 % CI −0.38 to 0.68, p = 0.59); the HF index −0.60. Small, non-significant gains for VO2max (SMD 0.20) and performance (SMD 0.20). | [5] Manresa-Rocamora 2021 (A) [verified] |
| | Submaximal physiology g = 0.296. Performance g = 0.079 and VO2peak g = 0.171, both non-significant. Fewer non-responders. HRV groups did *fewer* MOD/HIT sessions. | [6] Düking 2021 (A, 8 studies, 198 participants) [verified] |
| | Vesterinen: EXP did 13.2 vs 17.7 MOD/HIT sessions. 3000 m improved only in EXP (+2.1 %), with a small between-group effect (ES 0.42). | [3] [verified] |
| Combined markers | Cyclists guided by HRV alone, HRV + well-being, or HRV + well-being + RHR. High intensity only "when both vmHRV and WB scores were within or higher than their baseline". Combined groups improved some power outputs more. 28 finishers from 116 eligible (≈ 76 % attrition). Rule details are in a supplement I could not read. | [27] Alfonso 2025 (B, weak) [verified, full text partly] |
| Trend patterns | In one elite triathlete who became non-functionally overreached, the 7-day rolling lnRMSSD fell and its CV fell. Case comparison, n = 2, PRO. | [12] Plews 2012 (D) [verified] |
| | Functionally overreached endurance athletes showed *rising* parasympathetic HRV in weekly-averaged data; once-a-week recordings missed it. PRO/trained. | [13] Le Meur 2013 (B) [secondary: PubMed snippet] |
| | Supine lnRMSSD CV over 3–7 days was the marker most sensitive to weekly load (higher CV in the high-load week). | [10] (C, n = 9) |
| Team sport | Elite soccer: lnRMSSD measured seated after a submaximal cycle test did not change across the in-season week, while wellness did. | [11] Thorpe 2016 (C, PRO, full text) |
| | Daily lnRMSSD was weakly sensitive to high-intensity running distance (r ≈ −0.24, vs −0.51 for perceived fatigue). | [14] Thorpe 2015 (C, PRO) |
| | National team camp: individual day-to-day analysis (SWC + typical error) found substantial individual changes after matches that group averages missed. | [15] Muñoz-López 2020 (C, PRO) [verified] |
| Night vs morning | Nocturnal and morning values correlated at baseline (r 0.42–0.91), but their responses to overload were not aligned, especially for lnRMSSD. Recreational runners. | [28] Nuuttila 2024 (C) [verified] |
| Free-living stressors | After high-intensity training: rMSSD −3 %, HR +0.7 %. After high alcohol intake: rMSSD −12 %, HR +6 %. During sickness: rMSSD −10 %, HR +6 %. Follicular vs luteal phase: HRV 3.2 %, HR 1.6 %. "HRV is a more sensitive but not specific marker of stress." | [26] [verified, full text] |
| Apple Watch HRV | Apple Watch SDNN underestimates by 8.31 ms (MAPE 28.9 %) against Polar H10 + Kubios. RHR is accurate (MAE 3.73 bpm, bias −0.08 bpm). | [17] O'Grady 2024 (C) [verified; full text read Dec 2026: 5 min Breathe app every morning lying supine for 14 days, 39 people, 316 measurements, MAPE 28.88 %, limits of agreement −53.8 to 37.2 ms; https://doi.org/10.3390/s24196220] |

### 1.2 Resting HR

| Topic | Finding | Source, level |
|---|---|---|
| Noise | 92,457 Fitbit users: average within-person SD of daily RHR 3.03 (unit stated loosely, almost certainly bpm). Median weekly fluctuation 3 bpm. ~20 % had at least one week with a fluctuation ≥ 10 bpm. Seasonal swing ~2 bpm (peak January). "Episodes" defined as RHR > 2 SD above the mean of the previous 20 measurements: median 3 per 2 years. | [16] Quer 2020 (C) [verified, full text] |
| Sensitivity | Training moves resting HR by about 1 % only. Alcohol and sickness move it by about 6 %. Effect sizes (Dec 2026): sickness and alcohol move resting HR by d 0.97, more than HRV (d 0.47–0.55); the authors suggest resting HR for large stressors. The menstrual cycle is large against the noise: resting HR d 1.41, RMSSD d 0.80 (1.6 % and 3.2 %). 28,175 users of a phone-camera app, not footballers (confidence medium) [Altini & Plews 2021, Sensors, https://doi.org/10.3390/s21237932]. | [26] |
| | HRV-guided training did not change resting HR more than fixed plans (SMD 0.04). | [5] |
| Apple's RHR | Calculated from background readings "from the most inactive parts of the day", *excluding* sleep and Bedtime. Updated during the day, so one value per day is published. | [18] Apple white paper 2024 + Apple Support [verified] |
| Pattern with HRV | rMSSD ↓ with HR ↑ = sympathetic increase (fatigue unless tapering). rMSSD ↑ with HR ↓ = coping well. Both ↓ = "saturation" (elite or long training history). | [1] Table 2 (D) |

### 1.3 Wellness questionnaire

| Topic | Finding | Source, level |
|---|---|---|
| Subjective vs objective | 56 studies: subjective measures reflected acute and chronic load "with superior sensitivity and consistency than objective measures". Well-being worsened when load rose and improved when it fell. Subjective and objective measures generally did not correlate. | [20] Saw 2016 (A) [verified] |
| Soccer week | Fatigue, sleep quality and DOMS (7-point scale) were 35–40 % worse on MD+1 than MD−1. They improved 17–26 % to MD+2/MD+3, then 7–14 % more by the day before the next match. HR indices did not change. CV of the three items 9–13 %. n = 29, Premier League. | [11] Thorpe 2016 (C, PRO, full text) |
| Load-day relation | Sensitivity did not improve when load was summed over several days; the previous day fitted best. | [32] Thorpe 2017 (C, PRO) [repo R19, abstract] |
| Time course | Perceived fatigue and well-being reduced for at least 48 h after a match, back to baseline within 4 days (rugby league). | [22] McLean 2010 (C, PRO) [verified] |
| | Well-being (ES 0.2–0.4) and DOMS (ES 0.6–1.3) still impaired at 72 h. "72 h post-match play is not long enough to completely restore homeostatic balance." 77 studies. | [23] Silva 2018 (A) [verified] |
| Practical value of z-scores | A wellness z-score of −1 meant 3.5–8.9 % less external output in that day's training (elite soccer, n = 48). | [24] Malone 2018 (C, PRO) [verified] |
| | A wellness z-score of −1 meant 4.9–8.6 % less player load (Australian football, n = 36). | [25] Gallo 2016 (C, PRO) [verified] |
| Thresholds | −1, −1.5 and −2 SD are used in practice; I found no study validating any cut-off against an outcome. | Practice literature (D) |

### 1.4 Sleep

| Topic | Finding | Source, level |
|---|---|---|
| Consensus | Inadequacy is "habitual short sleep (<7 hours/night)". The effect of partial restriction over 1–3 nights "remains unclear". "A one-size-fits-all approach … (eg, 7–9 hours/night) is unlikely ideal"; individualise using perceived sleep need. | [21] Walsh 2021 (A, consensus) [verified] |
| Acute loss | ≤ 6 h in 24 h vs > 6 h: performance −7.56 % (95 % CI −11.9 to −3.1). Consistent only for full deprivation and *late* restriction (waking early). About −0.4 % per hour awake before the task. Afternoon/evening tasks affected, morning tasks largely not. 69 publications. | [19] Craven 2022 (A) [verified] |
| Extension | 11 basketball players aimed for ≥ 10 h in bed for 5–7 weeks. Objective sleep +110.9 min; sprint and shooting improved (uncontrolled). Dec 2026, **unverified**: a later meta-analysis of controlled studies (Gwyther 2022, Psychol Sport Exerc 58:102094, https://doi.org/10.1016/j.psychsport.2021.102094; only metadata was available, no abstract) is reported to find better subjective sleep quality (g 0.62) and less sleepiness (g 0.81) but no effect on objective sleep or performance. Treat the extension effect as uncertain. | [30] Mah 2011 (C) [verified] |
| | Sleep extension "had the most beneficial effects on subsequent performance". 10 studies, 218 athletes aged 18–24. | [31] Bonnar 2018 (A) [verified] |
| Individual need | Optimal sleep varies between people. Habitual home sleep was about 1 h shorter than optimal, and "only 1 h of [sleep debt] takes four days to recover". Young healthy adults in a lab. | [33] Kitamura 2016 (C) [verified + secondary for the 1 h figure] |
| Evening matches | Night matches: sleep −157 min vs day matches and −181 min vs training days. Poorer restfulness and perceived recovery. Subjective recall; 16 European top-division players. | [35] Fullagar 2016 (C, PRO) [verified] |
| | 90 % of players reported worse sleep after evening matches; bedtime and total sleep time lower on match night (actigraphy). | Nédélec 2019, JSCR 33(1):174–179 (C, PRO) [secondary] |
| Review | Sleep loss reduces sport-specific performance in the few athlete studies, but the evidence is equivocal. | Fullagar 2015, Sports Med 45(2):161–186 (A, narrative) [verified citation; abstract only] |
| Wearable accuracy | Apple Watch vs PSG: sleep sensitivity 97.9 %, specificity 75 % (updated algorithm 96.8 % / 78.9 %). Total sleep time is close to PSG; stages are not. | Repo [R59] Apple 2025; [R60] Robbins 2024 (C) |
| | Seven consumer trackers mostly performed at least as well as actigraphy at sleep/wake. | Chinoy 2021, Sleep 44(5):zsaa291 (C) [verified citation and conclusion] |
| | *Inferred:* specificity of 75–79 % means some quiet wake in bed is counted as sleep, so wearables lean towards *over*-estimating total sleep on restless nights. | |

### 1.5 Habits

| Topic | Finding | Source, level |
|---|---|---|
| Alcohol | 4,098 employees, within-person comparison of drinking and non-drinking days: dose-dependent rise in sympathetic and fall in parasympathetic regulation in the first 3 h of sleep. Seen even at low intake (≤ 0.25 g/kg). Regular physical activity and young age did not protect. | [36] Pietilä 2018 (C) [verified] |
| | High alcohol intake: next-morning rMSSD −12 %, HR +6 %. | [26] |
| | Alcohol shortens sleep onset and disturbs second-half sleep. | Repo [D2] Ebrahim 2013 |
| Caffeine | Total sleep time −45 min, sleep efficiency −7 %, sleep onset latency +9 min. To avoid TST loss, a 107 mg coffee should be ≥ 8.8 h before bedtime; a 217.5 mg pre-workout ≥ 13.2 h. 24 studies. | [37] Gardiner 2023 (A) [verified] |
| | 400 mg even 6 h before bed cut sleep by > 1 h. | Repo [D3] Drake 2013 |

### 1.6 Composite readiness scores

- 14 composite scores from 10 manufacturers: "None of the manufacturers disclosed their exact algorithmic formulas", and few had empirical validation [29] (Doherty 2025, A, review of documentation) [verified abstract].
- No study I found validates weights or a composite score for amateur footballers. The best support for "reduce intensity when one marker is off" comes from the HRV-guided trials (HRV only) [3][4][34] and the small, attrition-heavy combined-marker trial [27].
- Our count of deviating signs is our own design. Apple Vitals (flags when two or more metrics are out of range, repo R76) is a product precedent, not evidence.
- Follow-up (story #284): the number 0–100 the app now shows is not a weighted composite. It keeps the light's colours as fixed bands (green 70–100, orange 40–65, red 10–30) and moves within a colour by at most ±15 with equal-thirds weights; the weights are our choice, not learned. Research and formula: [READINESS_SCORE.md](../READINESS_SCORE.md); live rules: IMPLEMENTED_READINESS.md 3a.

---

## 2. Cross-cutting design rules (apply to every metric)

1. **Baseline statistics that survive sick days.** Use median and robust SD (1.4826 × MAD) for the baseline centre and spread. A week of flu otherwise inflates the SD and widens every band for a month. *Inferred*, standard robust statistics. Dec 2026 (research note 21, my calculation): with 14–30 values the MAD-based spread is much noisier than the SD (the coefficient of variation of the SD estimate is 19 % at 14 values, of 1.4826 × MAD 31 %; at 28 values 14 % against 22 %), so the absolute floors (3 bpm, 2 points, 0.03 ln) are necessary, not only a safeguard [Rousseeuw & Croux 1993, J Am Stat Assoc 88(424):1273–1283, https://doi.org/10.1080/01621459.1993.10476408, citation only]. Keep plain mean ± SD for HRV, where the trials used it [3][34], but drop days the player marked as ill (see point 2).
2. **Optional "I feel ill" toggle in the morning check-in** (cold, fever, stomach). Days marked ill:
   - are excluded from all baselines;
   - make readiness show "Rest and check again tomorrow" without a medical claim;
   - are marked on the Recovery charts.

   Sickness moves HR by +6 % and rMSSD by −10 % [26], so leaving these days in the baselines biases them. *Inferred design.*
3. **Context before alarm.** A known cause (match yesterday, evening match, travel) changes the wording from "unusual" to "expected", as long as the value is within the player's own range for that context.
4. **Minimum data shown, never imputed.** A missing value is never filled in. Each sign shows "learning (x of y)" until it has its minimum data. The light says what it is based on ("based on 2 of 4 signs").
5. **Same function for chart and verdict** (already done; keep it).
6. **SWC per signal,** used by insights and habits to decide "clear difference" vs "no clear difference":
   - HRV: 0.5 × baseline SD of daily lnRMSSD, at least 0.03 ln units (≈ 3 %) [1][3].
   - Resting HR: 2 bpm. *Inferred:* about 3 % of 60 bpm; below the Apple Watch MAE of 3.7 bpm for a single day, but fine for averages.
   - Check-in total: 2 points. *Inferred:* ≈ 10 % of a typical 18–20 total, from a 9–13 % item CV [11].
   - Sleep: 20 min (the current insight threshold; *inferred*).

---

## 3. Metric by metric

### 3.1 HRV sign

**Current:**
- Recording: 30 s settle + 120 s supine recording; artefacts filtered at > 20 % jump; needs at least 30 clean beats.
- Verdict: 7-day mean lnRMSSD (≥ 3 values) against a 60-day baseline before that window (≥ 10 values). Deviation if below mean − 0.5 SD. Only "low" exists.

**Weaknesses:**
- 30 clean beats is far too lax: about 30 s at 60 bpm, below the 60 s with evidence [7].
- 30 s of stabilisation is untested; 1 min is tested [8].
- There is no acute rule, so a single bad night or a cold takes 3–4 days to move a 7-day mean.
- High values are silently "normal".
- Measurement time is not checked against the wake time.
- The strap's morning HR is thrown away.

**Proposed:**

*Recording and quality gate:*
- Stabilise ≥ 60 s supine [8], then analyse ≥ 60 s [7]. To keep the total at 2.5 min: settle 30 s, record 120 s, discard the first 30 s of the recording, analyse 90 s.
- Accept the recording only if both hold (both thresholds *inferred*):
  - clean beats ≥ 80 % of beats in the analysis window;
  - ≥ 60 s of clean data.

  Otherwise: "Measurement was noisy, please repeat".
- Store the mean HR of the analysis window as `morningHR` (see 3.2).
- Store the measurement time. If it is more than 60 min after `SleepNight.endedAt`, add a note ("measured later than usual"). *Inferred;* the free-living protocol was "right after waking, still lying down" [26].

*Rolling value:* L7 = mean of valid lnRMSSD values in the last 7 days.
- Needs ≥ 3 values [9].
- Labelled "reliable" from 5 values [10].

*Baseline:* daily lnRMSSD values from day −60 to day −8, excluding ill days.
- Minimum 14 values spanning ≥ 21 days. *Inferred* from the 4-week baselines in [3][34]; the current 10 is fewer than any trial used.
- B_mean, B_SD. Half-band h = max(0.5 × B_SD, 0.03).

*Classification:*
- **Low (deviation)** if L7 < B_mean − h (Vesterinen/Javaloyes rule [3][34]).
- **Sharp drop (deviation)** if today's *and* yesterday's single values are both < B_mean − B_SD. Adapted from Kiviniemi's "below 10-day mean − SD or decreasing for 2 days" [4]. This catches alcohol and illness within 1–2 days, while the 7-day rule lags.
- **High (not a deviation)** if L7 > B_mean + h. Shown as "above your usual". Rising HRV in overreaching is documented only in trained or elite endurance athletes [13], and the Javaloyes high-side rule is unverified, so for amateurs I would not penalise it. *Confidence: low–moderate.*
- **Steadiness (display only):** CV7 = SD/mean of the last 7 values (ms), shown as "steady / variable" against the player's own 8-week median CV7. Not used in the light: the CV evidence is n = 2 [12] and n = 9 [10].

*Missing data:* fewer than 3 values in 7 days means "not enough measurements this week" plus the last value. Nothing is imputed.

**What the player sees:** "HRV 7-day average 58 ms, usual 61–69 ms: below your range for 3 days. Keep today easy; hard training waits until it is back in range."

**Evidence and confidence:**
- Measurement rules: B/C, high.
- 7-day vs 0.5 SD band: B (endurance RCTs, recreational to well-trained), moderate. No soccer RCT exists.
- Two-day sharp-drop rule: B (one small RCT, HF index), low–moderate.

**Pitfalls:**
- Posture changes (supine one day, seated the next) shift lnRMSSD; enforce one posture.
- Breathing pattern and talking during the recording.
- The first recordings of a new user are noisy (novelty).
- Elite athletes with low resting HR can show "saturation" (R-R > 1000 ms [1]); very fit amateurs too.
- The menstrual cycle changes HRV by about 3 % [26], which is close to the SWC in percent; in effect-size terms it is large against the noise (RMSSD d 0.80, resting HR d 1.41) [Altini & Plews 2021, https://doi.org/10.3390/s21237932].
- HRV is sensitive but not specific [26]: it cannot tell training fatigue from alcohol, stress or illness. Wording must not claim a cause.

### 3.2 Resting HR sign

**Current:** 7-day mean of Apple Health daily RHR (≥ 3 values) against a 30-day baseline before it (≥ 14 values). Deviation if above mean + 1 SD.

**Weaknesses:**
- **Today's partial value is probably used.** Apple's value is computed from the awake, inactive parts of the day and updated during it [18]. `restingWindows` includes today (`day <= today`), so a 7 a.m. verdict may rest on a value built from very few samples. Check how the HealthKit query fills today before relying on this.
- Only a slow rule: an illness rise of +6 % (≈ 3–4 bpm [26]) is diluted.
- Strap users already produce a standardised supine morning HR that the app ignores.
- RHR barely responds to training (≈ 1 % [26]; SMD 0.04 [5]), but the copy implies it reflects training fatigue.

**Proposed:**

*Source:*
- `morningHR` from the strap recording on days the player measures (same posture and time every day, so it can be read together with HRV [1]).
- Otherwise Apple RHR **up to yesterday**: today's value only after 14:00 (*inferred*).
- Never mix the two sources in one baseline. Keep separate series.

*Baseline:* days −37 to −8 (30 days), excluding ill days; ≥ 14 values. Centre = median, spread = 1.4826 × MAD (robust).

*Rules:*
- **Acute (deviation):** ≥ 2 of the last 3 days > median + 2 × spread. This is Quer's 2-SD episode definition [16], with the 2-of-3 requirement *inferred* to reject single-day noise; a single day can carry device error of about 3.7 bpm [17].
- **Sustained (deviation):** 7-day mean > median + max(1 × spread, 3 bpm). The 3 bpm floor matches the median weekly fluctuation [16] (*inferred*).
- A low RHR is never a deviation.
- **Combined with HRV:** HRV low *and* RHR high = "both heart signals point the same way" (Buchheit pattern rMSSD ↓, HR ↑ [1]). Counts as 2 in the light (see 3.5).

**What the player sees:** "Resting heart rate 64 bpm for the last 2 days, usual 55–59. A rise like this often comes with illness, alcohol, poor sleep, heat or stress more than with training."

**Evidence and confidence:**
- Noise figures: C, high (n = 92k).
- Thresholds: inferred, moderate.
- Apple's calculation: vendor documentation, high.

**Pitfalls:**
- Apple's daily RHR depends on daytime context (caffeine, work stress, heat), not a standardised morning state [18].
- Seasonal drift of ~2 bpm [16]: a 30-day baseline handles it.
- Devices with different algorithms (ring vs watch) must not share a baseline. The app already selects one source per day; it must also keep one source per baseline.

### 3.3 Sleep sign

**Current:** deviation if last night < 7 h, or < 28-night median − 1 h (the median needs ≥ 14 nights).

**Weaknesses:**
- The 7 h consensus is about *habitual* sleep [21]. Using it for single nights flags habitual 6–7 h sleepers every day: a permanently orange light and alarm fatigue.
- It ignores accumulated debt, even though 1 h of debt needs about 4 days to recover [33].
- It ignores the type of loss: early waking hurts, a late bedtime much less [19].
- Naps are not counted (`HealthSourceSelector` keeps only the longest episode per day), yet Craven's definition is ≤ 6 h *per 24 h*. *Phase (a), 29 Nov 2026: fixed. The night's total adds the same source's naps and split-night parts of the 24 h up to the wake-up; the source is still picked by its main sleep. No 20-min nap floor.*

**Proposed** (last night TST plus naps ≥ 20 min in the previous 24 h; *inferred* nap rule):
- **Short night (deviation):** TST₂₄ ≤ 6.0 h, the acute sleep-loss definition with a −7.6 % performance effect [19].
- **Below usual (deviation):** TST < 7 h **and** TST < personal median − 1 h. A long sleeper who sleeps 7 h 20 is not flagged.
- **Sleep debt (deviation):** Σ over the last 3 nights of max(0, need − TST) ≥ 3 h, i.e. 1 h a night. Uses the personal need from 3.7. *Inferred* from [33].
- **Habitual short sleep (not in the light):** 14-night average < 7 h. Shown as a trend message in the sleep insight with the consensus source [21]. It is a chronic issue, not a day-to-day readiness signal.
- **Early-wake note:** on match day, if TST ≤ 6 h because of an early wake (wake ≥ 60 min before the usual), add the Craven finding that early waking matters most [19].
- **Missing:** no night recorded means "no data", and the sign is excluded from the light.
- **Minimum data:** the short-night rule works from night 1. "Below usual" needs 14 nights (as now). Debt needs the need estimate (typical 8 h until it is learned).

**Tradeoff:** we optimise for fewer false alarms and accept that a habitual 6.5 h sleeper sees a green sleep sign on most days. The chronic < 7 h message replaces the daily orange.

**What the player sees:** "Last night 5 h 50 min (usual 7 h 30). Short nights like this lower performance on average by several percent, most in the afternoon and evening."
  - Dec 2026: the sentence holds for early waking and full deprivation, not for late falling asleep (not significant in the same review [Craven 2022]); the wording should depend on the type of loss, early waking harming more than late falling asleep. The text in the app is unchanged here.

**Evidence and confidence:**
- ≤ 6 h threshold: A, **moderate** (was "high", Dec 2026). The −7.56 % is driven by early waking (−7.39 %, p < 0.001); late sleep onset was not significant (−5.85 %, 95 % CI −13.4 to 1.66, p = 0.125); only 8 of 227 outcomes were measured later than 18:00; 89 % of participants were men; the authors could not analyse the influence of training status [Craven 2022, Sports Med 52(11):2669–2690, https://doi.org/10.1007/s40279-022-01706-y, full text].
- Personal margin and debt rule: inferred, low–moderate.
- Habitual < 7 h: A (consensus), high for the message, not for a daily flag.

**Pitfalls:**
- Wearables overestimate sleep on restless nights (specificity 75–79 %).
- Players who charge the watch at night have gaps.
- A ring and a watch differ: keep the current one-source-per-night rule.
- Do not grade sleep stages (repo 5.3).

### 3.4 Check-in sign

**Current:** total (5–25) z-score against the 28-day mean and SD (≥ 10 entries); deviation if z ≤ −1; the worst item is named.

*Phase (a), 29 Nov 2026: the absolute floor and the focal-item rule below are implemented (deviation when T − M ≤ −max(S, 2), or an item ≤ 2 and ≥ 2 below its 28-day median, which is then named). The MD+1/MD+2 handling and the baseline exclusions are open.*

**Weaknesses:**
- **No absolute floor.** With SD 0.6, a 1-point change is z = −1.7. With SD 0 (identical answers), z is set to 0 and the player is never flagged, even after a 6-point drop.
- **The MD+1 dip is expected** (35–40 % worse in elite players [11], ≥ 48 h in rugby [22], DOMS still raised at 72 h [23]). Post-match days also sit inside the 28-day baseline, inflating its SD.
- A focal problem (soreness 1/5 with everything else 5/5) can be missed.

**Proposed:**
- **Normal days.** Baseline = check-ins in the last 28 days excluding MD+1/MD+2 and ill days; ≥ 5 entries (*app default:* with two matches a week only about 3 mornings a week count, so a stricter minimum could keep a regular player learning for weeks). Mean M, SD S.
  - Deviation if T − M ≤ −max(S, 2), i.e. both 1 SD **and** 2 points. The −1 z-score is where Malone and Gallo saw 3.5–8.9 % lower training output [24][25]. The 2-point floor ≈ 10 % of the total, from a 9–13 % item CV [11]. *Inferred* combination.
- **Focal-item rule (deviation):** any item ≤ 2 **and** ≥ 2 points below that item's 28-day median. *Inferred;* subjective items respond individually [20].
- **Post-match days (MD+1, MD+2).** If the player has ≥ 3 earlier matches with a check-in on the same day offset:
  - expected E_k = mean of those totals; spread S_k;
  - status **"expected after a match"** (not a deviation) if T ≥ E_k − max(S_k, 2); otherwise deviation ("more than your usual post-match dip");
  - with fewer than 3 matches: the normal-day rule, with the copy adding "you played yesterday".
- **Missing:** no check-in means "check-in missing", and the light is labelled **provisional** (see 3.5). Nothing is imputed.

**What the player sees:** "Check-in 16/25, your usual day after a match is 15–18: as expected. Soreness 2/5 is the lowest item."

**Evidence and confidence:**
- Using a wellness check-in at all: A (Saw), high.
- Post-match pattern: C (PRO), moderate. The amateur dip may differ in size; the personal post-match baseline handles that.
- Thresholds: inferred, low–moderate.

**Pitfalls:**
- Response habits: some players always answer 4s; the absolute floor helps.
- Questionnaire fatigue: compliance falls over months; the existing "skipped 3 days" nudge helps.
- Social desirability does not apply in the usual sense (the app is private), but it applies by half: self-rating and response tendencies remain, and a number or message the player saw just before can anchor the answers (a false poor-sleep message worsened symptoms, d 0.55–0.79, in 63 people with insomnia [Gavriloff et al. 2018, J Sleep Res 27(6):e12726, https://doi.org/10.1111/jsr.12726, abstract only]; false feedback raised perceived effort in 19 runners [Carnes & Mahoney 2026, J Hum Kinet, https://doi.org/10.5114/jhk/219655, abstract only]; self-evaluation of ability is biased [Zell & Krizan 2014, Perspect Psychol Sci 9(2):111–125, https://doi.org/10.1177/1745691613518075, secondary]). Hence "questionnaire before the number" as a cheap precaution, not a proven benefit (decision C9). The time of day of the answer matters. Ask before training, in the morning.
- The items are not validated psychometric scales [repo 2.4].

### 3.5 Readiness traffic light

**Current (before phase A):** count of deviating signs among those with data (check-in, sleep, resting HR, HRV): 0 = green, 1 = orange, ≥ 2 = red. DayPlanner drops the day type one step on orange and caps it at light on red; a night ≤ 6.0 h (on the minutes the sentence shows, see 3.3 and IMPLEMENTED_READINESS.md 2) caps it at light.

**Weaknesses:**
- Most false reds come from the signs (expected MD+1 dip + one < 7 h night = red), not from the counting.
- There is no "provisional" state when the most sensitive sign (check-in [20]) is missing.
- Correlated causes double-count. One night of drinking can switch HRV, RHR and sleep together. That is arguably right, since the body really is stressed, but the copy should name one likely cause, not three problems.

**Proposed:**
- **Keep the transparent count** (no hidden weights; the literature offers none [29]) with the revised signs. The number 0–100 added later (IMPLEMENTED_READINESS.md 3a) restates this count and never changes the colour or the advice. Each sign returns `normal`, `expected` (counted as normal, shown with its reason), `deviation` or `insufficientData`.
- **Points:**
  - check-in deviation = 1;
  - sleep deviation = 1;
  - HRV deviation = 1, RHR deviation = 1.
- **Level:**
  - 0 points = green;
  - 1 point = orange ("one step easier"). This matches the RCT rule "no hard session when the marker is off" [3][4][27];
  - ≥ 2 points = red. Red is our own choice: no trial tested a two-marker rule against outcomes.
- **Provisional:** if the check-in is missing, show the colour with "provisional: fill in your check-in". The check-in is the most load-sensitive sign [11][20].
- **Persistence:** if the same sign has been a deviation ≥ 3 days running, add "for 3 days" to the headline; the colour stays. Follows Javaloyes: hold back until HRV returns to range [secondary].
- **Ill day:** "Rest and check again tomorrow", whatever the signs say.
- **Explanation line:** when ≥ 2 signs are off and a habit or context explains them (alcohol ≥ 3 yesterday, evening match yesterday, ill), name that first: "HRV, resting HR and sleep are off after yesterday's evening match."
- **Minimum:** one sign with a verdict. Show "based on n of 4 signs".
- **After an evening match (Dec 2026, decision C18):** on the morning after a match that kicked off at 18:00 or later (the definition the app already uses) the light shows "After an evening match the night is usually shorter, the heart rate higher and the HRV lower. That is expected." In 14 689 active WHOOP users (4 million nights), maximal exertion ending 2 h before the usual time of falling asleep was followed, against light exercise ending at the same time, by falling asleep 36 min later, 22 min less sleep, a night heart rate 3.9 bpm higher and HRV 14 % lower; the abstract says bouts ending 4 h or more before sleep were not associated with changes in sleep, and the tables show small differences there [38] (observational, one maker's data, two authors from that maker: the direction is reliable, the exact numbers less). A kickoff at 18:00 ends about 3.5 h before a 23:00 bedtime, so the effect there is probably smaller than the 2 h figure (our reading of the 4 h result). The rule: if the resting heart rate and the HRV are both off, the HRV is shown as `expected` and only the heart rate counts, so the two together make one sign, at most orange. The check-in and the sleep count as before. If alcohol is logged for that evening (1–2 or 3 or more), nothing is softened and the sentence shows both facts, with no verdict on which one it was. Since decision C25 (package D2) that morning is also "affected" (3.10): the HRV and the resting heart rate are shown without a colour and do not decide the light, and the sentence of both facts stays.

**What the player sees:** "Orange: check-in 3 points below your usual (soreness 2/5). Sleep, resting heart rate and HRV are normal. Train, but one step easier."

**Evidence and confidence:**
- Individual baselines and transparent components: A/B, high.
- "One off → step down": B (endurance), moderate.
- Red at ≥ 2 and the absence of weights: D, low.

**Pitfalls:**
- Do not present the light as a performance or injury predictor.
- Amateurs often train in the evening: the morning light is 10–12 h old by then. Craven shows PM performance is the part that suffers after sleep loss [19], so the light should not "expire" at noon.

### 3.6 Recovery screen (usual ranges)

**Current:** 28-day charts. Check-in total with mean ± 1 SD band; sleep hours with median ± 1 h; RHR as a 7-day mean with a ± 1 SD band of *daily* values; HRV as a 7-day mean with a ± 0.5 SD band, in ms. Caption: "x of y days off".

**Weaknesses:**
- The RHR band is drawn from the SD of daily values around a 7-day mean (different scales), so the line almost never leaves it.
- There are no match markers, so the post-match pattern, the most useful thing for a player, is invisible.
- The bands do not show the new acute rules.

**Proposed:**
- Dots = daily values; line = rolling mean (HRV, RHR); shaded band = exactly the decision band.
- Extra lines:
  - RHR acute line at median + 2 × spread;
  - HRV dots below B_mean − SD highlighted;
  - sleep with three reference lines: personal need, 7 h, 6 h.
- Match days, evening matches and ill days marked on every chart.
- Caption: "4 of 24 days outside your usual; 3 of them within 2 days after a match."
- HRV card adds CV7 ("steady/variable") and "measurements this week: 5 of 7 (reliable from 5)" [10].
- Minimum: as each sign; before that the chart shows dots without a band and "learning (n of m)".

**What the player sees:** under the HRV chart, "Your HRV dips the day after matches and is back in range by day 2 (7 matches)."

**Evidence and confidence:** visual design, D; the bands inherit the confidence of each sign.

**Pitfalls:**
- Too many lines on a phone chart. Show reference lines only on tap.

### 3.7 Sleep need and bedtime

**Current:**
- Need: median TST of nights rated sleep quality ≥ 4 (≥ 5 nights in 60 days), else median of all nights (≥ 7), else 8 h; clamped 7–10 h.
- Wake: median wake (28 days, weekday vs weekend). Matches: wake ≥ 3 h before kickoff.
  - *Fixed 30 Nov 2026 (audit):* the median is rounded to 5 minutes, so wake-ups at 23:58 or later rounded to 24:00, which is no clock time, and no bedtime was computed. It now wraps to 00:00.
- Bedtime = wake − need − 15 min; −30 min before a match. A 3-night shortfall ≥ 1.5 h is mentioned.

**Weaknesses:**
- Habitual sleep runs about 1 h below optimal in young adults [33], so the all-nights median underestimates need. The good-nights median is the better proxy; keep it as the first choice.
- Atypical nights pollute the estimate (post-evening-match, alcohol).
- Sleep onset latency is a constant.
- Nothing plans the night *after* an evening match, which is the night amateurs actually lose (−157 min after night matches in pros [35]).

**Proposed:**
- **Need.** Same hierarchy, but exclude nights after evening matches (kickoff ≥ 18:00, the definition in [35]), nights after alcohol ≥ 3 and ill nights.
  - Also show the 25th–75th percentile of good nights as "your good nights: 7 h 20–8 h 10".
  - Keep the 7 h floor [21] and the 10 h ceiling.
  - Recompute weekly so the number does not jump daily.
- **Sleep onset latency:** if the source writes in-bed samples, SOL = median(first asleep − in bed), clamped 5–45 min; otherwise 15 min. *Inferred.*
- **Before a match:** move bedtime 30 min earlier on the **2** nights before (sleep "banking" is in the consensus toolbox [21]; extension helped performance [30][31]). The 30 min / 2 nights are our choice.
- **Evening match tonight** (kickoff ≥ 18:00):
  - tonight's plan adds "a later night is normal after an evening match";
  - tomorrow's plan suggests an earlier bedtime and, if the schedule allows, a 20–45 min early-afternoon nap (consensus toolbox [21] gave 20–30 min; Dec 2026: [21] is an abstract only, and better sources give a longer optimum: 30 to < 60 min, most often about 14:00 [Mesas 2023, Br J Sports Med 57(7):417–426, https://doi.org/10.1136/bjsports-2022-106355], 20–90 min at 13–16 h, and a nap up to about 45 min may lengthen falling asleep [Lastella 2021, Nat Sci Sleep 13:841–862, https://doi.org/10.2147/NSS.S315556]; the code says 20–45 min since decision C10);
  - the next morning's sleep sign shows **expected** if TST is within the player's own post-evening-match range (≥ 3 such nights; else the normal rule).
- **Debt:** keep the 3-night line (≥ 1.5 h mention) and add a 7-night debt Σ max(0, need − TST), mentioned when ≥ 3 h with "about 4 days of slightly longer nights to make up 1 h" [33] (*paraphrase of a lab study; phrase as "studies suggest"*).
- **Early kickoff:** the wake-from-kickoff rule stays (3 h is our choice). Add "go to bed earlier rather than cut sleep by waking early: early waking hurts performance more" [19].

**What the player sees:** "Bed by 22:35 tonight: your need is about 8 h (good nights 7 h 40–8 h 20), and you play at 10:30 tomorrow, so wake by 7:30."

**Evidence and confidence:**
- Individualised need: A (consensus), high for the principle, low for the estimator.
- Extension and banking: A/C, moderate.
- Evening-match sleep loss: C (PRO), moderate.
- Exact minutes: inferred.

**Pitfalls:**
- "Good" nights rated in the morning are influenced by how the player feels, not only by sleep.
- Shift workers and parents of small children: wake medians become meaningless. Allow a manual wake time.
- Do not push "more sleep" at a player with insomnia; the consensus explicitly warns about this [21]. The copy stays suggestive, never prescriptive.

### 3.8 Personal insights (patterns)

**Current:**
- Patterns need ≥ 3 matches (sleep patterns ≥ 4 nights).
- Thresholds: check-in dip ≥ 1 point; HRV post-match drop ≥ 2 ms; RHR post-match rise ≥ 1 bpm; sleep before-match difference ≥ 20 min; RHR falling ≥ 2 bpm vs a month ago.
- Streaks and recurring lowest items.

**Weaknesses:**
- n = 3 is noise. A 2 ms HRV difference sits inside day-to-day noise (CV 10–20 % ≈ 6–12 ms at 60 ms [1]).
- 1 bpm RHR is below device error [17].
- No uncertainty is shown.

**Proposed common pattern test:**
- Test only the fixed list of patterns the app defines (`PatternTest.Pattern`); no pattern is formed from the data. Show a pattern only if both hold:
  - n ≥ 8 per group (matches or nights);
  - |difference| ≥ the signal's SWC (section 2).
- Wording:
  - "clear" if the 90 % interval of the difference (Welch for two groups, t-interval for one group of shifts) excludes 0 on all the data **and** in the older and in the newer half of each group, with the same direction in both halves (the halves rule is my simplest reading of note 29, not a published method);
  - otherwise "a hint, not yet clear";
  - always show n.

  *Inferred* statistics; the aim is to avoid telling a player a pattern that is chance.
  - Dec 2026 (research notes 21 and 29, my own simulation of the code): the old test (5 per group, 80 % interval) was a weak protection. Tightened in code (decision C11); see IMPLEMENTED_READINESS.md section 6 for the numbers of the new rule. With no real difference and 5 cases per group, one test calls "clear" in about 19 % of cases; with autocorrelated days 8–38 % depending on how habit days and other days follow each other; for a realistic set of tests about 55 % of players see at least one false "clear" pattern within 90 days. The earlier figure "19–27 %" mixed two situations and should not be used.
- Convert all HRV comparisons to % of baseline (lnRMSSD difference × 100) rather than ms, because ms depends on the player's level.

New insights the data support:
1. **Personal post-match recovery curve:** check-in total, HRV, RHR and sleep for MD+1…MD+4 relative to the player's normal-day baseline, averaged over their matches. "Back to your usual on day 2.5 on average (8 matches)." This mirrors the elite time course [11][22][23] with the player's own numbers.
2. **Load → next morning:** previous day's sRPE load tercile against the next morning's check-in total. The previous day's load fits best [32]. "After your hardest third of sessions your check-in is 2.1 points lower than after the easiest third (n = 12/12)."
3. **Evening vs afternoon matches → next night's sleep** [35]. "After evening matches you sleep 1 h 25 min less than after afternoon ones (5 vs 6)."
4. **HRV steadiness trend:** 4-week CV7 change, *descriptive only* (evidence n = 2–12 [10][12]).
5. **Habitual sleep:** 14-night average against 7 h [21] (from 3.3).

**What the player sees:** "In your data: the day after matches your HRV is 9 % below your usual and back in range by day 2 (6 matches, clear)."

**Evidence and confidence:**
- Time courses: C/A, moderate.
- Pattern test: inferred, moderate (standard statistics).

**Pitfalls:**
- Multiple comparisons: with 10+ candidate patterns, some will look "clear" by chance. Cap the number shown at 2–3 and prefer pre-defined ones (above).
- Confounders: matches coincide with weekends, alcohol and late nights.

### 3.9 Habits analysis

**Current:**
- Next-night sleep (median hours from the watch, otherwise mean sleep quality) with vs without the habit.
- Alcohol: none vs any. Late caffeine: yes/no. Outside stress: 1–2 vs 4–5.
- ≥ 4 nights each in 90 days. "No clear difference" below 15 min or 0.3 points.

**Weaknesses:**
- Alcohol's best-documented effect is on autonomic recovery during sleep and next-morning HRV/HR [26][36], not sleep length. The current analysis looks only at the outcome least likely to show it.
- Alcohol is often drunk after matches and at weekends, which confounds the comparison with post-match fatigue and weekend lie-ins.
- 1–2 and 3+ drinks are lumped together, although the effect is dose-dependent [36].
- The thresholds are not tied to noise.

**Proposed:**
- **Outcomes by habit** (each needs ≥ 5 mornings per group in 90 days):
  - alcohol: next-morning lnRMSSD (% of baseline), morning HR or RHR delta, TST, sleep-quality item [26][36];
  - late caffeine: TST, sleep-quality item, sleep onset if available [37];
  - outside stress: check-in total excluding the stress item, and HRV (*weak evidence;* descriptive only).
- **Dose:** show 1–2 and 3+ separately when each has ≥ 5 mornings; otherwise "any".
- **Confounding:**
  - exclude MD+1 mornings and ill days from both groups;
  - if ≥ 70 % of "with" mornings fall on weekends, compare weekend with weekend only (*inferred*).
- **Clear difference:** |median difference| ≥ the outcome's SWC (section 2) and the 90 % interval excludes 0 (also in both halves, 3.8); otherwise "no clear difference yet".
- **Context line** (neutral, not advice): "In large studies, more alcohol was followed by lower overnight HRV and a higher heart rate, even at low amounts [36]." Keep the existing "patterns, not proof of cause" note.

**What the player sees:** "Mornings after 3+ drinks: HRV 14 % below your usual, resting heart rate +4 bpm (6 mornings). Mornings without alcohol: within your usual range (31 mornings)."

**Implemented (Dec 2026, decision C18):**
- **What the alcohol pattern measures.** The headline is the next morning's heart rate against the player's usual (strap morning heart rate, otherwise Apple's resting value), with against without alcohol, through the one `PatternTest` test `habitNextHeartRate`. After high alcohol intake the standardised effect was larger on resting heart rate than on HRV in 28 175 app users: +6 % (d 0.97) against −12 % HRV (d 0.55) [26] (app users measuring after waking, not footballers; in percent HRV moved more, against its own day-to-day noise less). The HRV line, the 1–2 against 3+ drinks split and their heart-rate lines are numbers without a verdict, so the pattern stays one test and the fixed list of 13 patterns does not change. Where there are fewer than 8 heart-rate mornings in a group, sleep length (median hours, `habitSleep`) is the headline, and then the card says that sleep length shows alcohol poorly: the effect of alcohol on sleep length is uncertain in a meta-analysis of 27 studies of healthy adults [39] (abstract only). The app has no overnight heart rate yet; the value is the morning's. That fits the studies, which measured lying in the morning, but Apple's daily resting value covers the day, not the night; an overnight heart rate from the sleep window is a possible later step (the device must be checked for how many samples it writes at night).
- **Nights after matches.** Mornings after a match (MD+1) stay out of the comparison, as before. When more of the player's evenings with alcohol fall on mornings after a match than on other mornings, and there are at least 8 such mornings with alcohol and 8 without, the pattern compares mornings after a match with alcohol against mornings after a match without alcohol instead, so the match is not blamed on alcohol. It is still one comparison, so no test is added to the list. The 8 and 8 are the same minimum as every pattern (the research said at least 5 and 5; the stricter rule is our choice so that the app has one rule). Until both groups are filled the other mornings stay the pattern, as before this change, and a line under it says how many mornings after matches there are in each group and how many are needed. **Known limit:** the window is 90 days, and 90 days of one match a week hold about 13 mornings after matches, fewer than the 16 the two groups need, so a player with one match a week never reaches this comparison. It can be reached with about two matches a week. Making it reachable needs a decision: the research's 5 and 5 (below the minimum of every other pattern) or a longer window for this comparison (the app would have to read more than its present 130 days of Health history). Limit: matches differ in kickoff time and length, which this does not adjust for.
- **Not changed.** The REM pattern of SLEEP_STAGES.md (`stagesAlcoholREM`) and the caffeine and stress patterns.

**Evidence and confidence:**
- Alcohol → HRV/HR: C (large within-person studies), high for the direction.
- Caffeine → TST: A, high.
- Thresholds and dose split: inferred, moderate.

**Pitfalls:**
- Self-report under-counts alcohol.
- "After 14:00" is a proxy for the 8.8 h coffee-to-bed window [37]. For a 22:00 bedtime, 13:00 would be the evidence-matched cut-off. Consider "within 9 h of bedtime" computed from the bedtime plan.
- Keep the answers on the device (current policy).

### 3.10 Yesterday evening: marks that make a morning "affected" (Dec 2026, decisions C25, P63, Q6)

**Before:** the light knew one thing about the evening, a match (3.5), and alcohol only as a shared cause (3.5) and a pattern (3.9). A morning after alcohol, cold water or a day marked by the cycle counted in the usual values like any other, so the HRV and the resting heart rate could turn the light orange or red because of the evening, and could pull the player's usual towards it.

**Why:** cold water moves the night's HRV, and in which direction depends on how it is done. In 8 swimmers, 5 min seated in 15 °C water after each training of two weeks was followed on several days by a higher morning HRV [40] (abstract). In 12 endurance runners, 10 min in about 13 °C water after intermittent running lowered the HRV in the first deep sleep after whole-body immersion with the head and left it unchanged after immersion to the hip, while fatigue and muscle-damage markers did not differ over 48 h [41] (abstract; the runs, the players and the comparison differ between the two studies). So cold water moves HRV, the direction depends on the dose, and recovery of performance did not follow it. Alcohol is as described in 3.9 [26][36]. In an app's data (28 175 users, self-selected, authors work for the app) the cycle phase moved the morning heart rate (d = 1.41) and the rMSSD (d = 0.80) [26]; one source, not footballers. *Confidence: low to medium for the direction of each mark, high for the logic that a verdict on a number that something else moved is worse than none.*

**Rule (`EveningContext`, `ReadinessCalculator.affectedMorning`):**
- Marks of the morning's check-in: cold water (ice bath, cold tub, cold plunge; a cold shower is not meant), alcohol (any drink: the same test as `drankLastEvening`), and the cycle mark ("My cycle affects me today", one tap, no dates, no phase, no prediction, nothing read from Health). Cold water and the cycle mark are `true` only when tapped; absent means "not asked", never "no".
- On a marked morning the night's HRV and the resting heart rate keep their values and get the word "affected" plus one sentence saying by what, without a colour; they are not counted: they decide neither the colour nor "based on n of 4 signs". The check-in, the sleep and everything else count as before, so a bad questionnaire still gives orange or red.
- Sentences: cold water "can move the night's HRV up or down. It says little about your recovery today."; alcohol, the sentence of 3.5/3.9 ("tends to be higher ... lower"); cycle "HRV and resting heart rate shift during the cycle. Today they are shown without a verdict." With an evening match and a mark other than alcohol alone, one note names both and says the numbers cannot tell which it was. With alcohol alone the sentence of 3.5 stays. A morning marked ill stays ill. Under the resting heart rate the cold water sentence is "Cold water yesterday evening: the resting heart rate and the HRV are shown without a verdict today.", because [40][41] measured the HRV only; and the sentence of 3.2 about what a rise comes with is left out on a marked morning, since the app does not judge the rise that day.
- **Usual values.** A marked morning's HRV and resting heart rate stay out of the baseline windows, the way ill days do (`ReadinessContext.affectedDays`; the 7-day window of the sign is not changed). The habit patterns (3.9) keep their own baseline, so they read as before.
- **Guard (our choice).** If leaving the marked mornings out would drop the HRV usual below what it needs (14 values over 21 days, 3.1) or the resting heart rate usual below 14 values (3.2), the marked mornings stay in, nothing is "affected" and the light works as before; the note says so ("this is how many of your mornings look"). No new number: it uses the days the usual already needs. It applies to a player who marks most mornings (the usual evening), because then the "affected" morning is the normal one.
- **Sauna and late caffeine do not make a morning affected** and touch neither the light nor the usual values: one crossover trial of 16 basketball players, 20 min infrared sauna (43 °C) after strength training, lowered the HRV during the session and left the night's heart rate and HRV unchanged [42] (abstract, via note 13); no study of an ordinary hot sauna in the evening and the night's HRV was found. For late caffeine the effect on sleep is documented (3.9 [37]) and stays a sleep pattern; for the night's HRV no consistent direction was found (a search summary of one trial of 21 men saw a lower heart rate and a higher HRV in NREM sleep under caffeine: Baur 2024, J Sleep Res; citation incomplete), so the app claims none. Both are a plain line under the light ("Yesterday: sauna, late caffeine."). No pattern is added: `PatternTest` keeps its 13.

| Mark | The light | The usual values | Why |
|---|---|---|---|
| Cold water | affected | left out | moves the night's HRV, direction depends on the dose; recovery did not follow it [40][41] |
| Alcohol (any drink logged) | affected | left out | moves heart rate and HRV in opposite directions [26][36] |
| Evening match | as 3.5: HRV expected when both heart signs are off; with another mark one note names both | as before | [38] |
| Cycle mark | affected | left out | the phase moved heart rate and rMSSD (d = 1.41, 0.80), one source [26] |
| Sauna | shown only | as before | one small trial, night HRV unchanged [42] |
| Late caffeine | shown only (sleep pattern as in 3.9) | as before | effect on sleep documented [37]; no direction for night HRV |

**Privacy:** the marks and the two Settings switches (off by default) stay on the device and in the player's own backup. The shared recording, the community week and the widget and watch snapshot carry none of them (tests in `EveningContextTests`); the CSV exports have fixed columns (training and pain log) without the check-in; the snapshot shows an affected sign as "learning".

**Pitfalls and limits:**
- The tag is not a diagnosis of anything and not advice: no advice how to bathe, drink or what to do about the cycle.
- The 7-day HRV and heart-rate windows still contain the marked mornings of the past six days; only the morning itself and the usual values leave them out. A day after a marked morning can still read a little off for that reason.
- Needs real mornings of data: nobody has checked how often players mark, whether the guard fires for regular drinkers or players with a daily ice bath, or whether the tag changes what players do.

---

## 4. Parameter table (defaults)

| Parameter | Current | Proposed | Source |
|---|---|---|---|
| HRV stabilisation / analysed window | 30 s / 120 s | ≥ 60 s / ≥ 60 s (analyse the last 90 s of 120) | [7][8] |
| HRV clean-beat minimum | 30 beats | ≥ 80 % retained and ≥ 60 s clean | inferred |
| HRV rolling window / minimum | 7 d / 3 | 7 d / 3; "reliable" at 5 | [9][10] |
| HRV baseline | 60 d before the window, ≥ 10 | days −60…−8, ≥ 14 spanning ≥ 21 d, ill days excluded | [3][34] + inferred |
| HRV band | mean ± 0.5 SD (low side) | half-width max(0.5 SD, 0.03 ln); low = deviation, high = shown | [1][3][34] |
| HRV acute | none | 2 consecutive days < mean − 1 SD | adapted from [4] |
| RHR source | Apple daily incl. today | strap morning HR, else Apple up to yesterday | [18] |
| RHR baseline | 30 d mean/SD, ≥ 14 | 30 d median / 1.4826 × MAD, ≥ 14 | inferred |
| RHR acute | none | 2 of 3 days > median + 2 × spread | [16] + inferred |
| RHR sustained | 7-d mean > mean + 1 SD | 7-d mean > median + max(spread, 3 bpm) | [16] + inferred |
| Sleep flag | < 7 h or < median − 1 h | ≤ 6 h per 24 h; or < 7 h and < median − 1 h; or 3-night debt ≥ 3 h | [19][21][33] |
| Habitual sleep message | none | 14-night mean < 7 h | [21] |
| Check-in flag | z ≤ −1 | drop ≥ max(1 SD, 2 points), or an item ≤ 2 and ≥ 2 below its median | [24][25][11] + inferred |
| Post-match check-in | none | expected-range rule after ≥ 3 matches | [11][22][23] + inferred |
| Pattern minimum | 3 matches / 4 nights | 8 per group, ≥ SWC, 90 % interval, confirmed in both halves | inferred |
| Habit minimum | 4 nights | 5 mornings per group | inferred |
| Pre-match bedtime | −30 min the night before | −30 min on 2 nights before | [21][30][31] + inferred |

---

## 5. What would change these recommendations

- **A soccer-specific HRV-guided RCT in amateurs** showing a different band (e.g. ±1 SD) or no benefit. Then: keep HRV as information only and drop its weight in the light.
- **Our own data:** after 3 months of users, check per player whether an orange or red day is followed by a lower session RPE-to-output ratio or a worse post-session rating. If not, the light is noise for that player. A simple n-of-1 validation the app can do itself.
- **Evidence that one night of 6–7 h hurts amateur performance:** then restore a stricter single-night rule.
- **Apple publishing nightly RMSSD or beat-to-beat series** for background readings: a strap-free HRV sign would become possible (not now: Apple's SDNN has a MAPE of 28.9 % [17]).

---

## 6. References

Access: **abs** = abstract read (Europe PMC / PubMed / publisher); **full** = full text read; **snip** = only search snippets of the abstract; **sec** = described by citing papers only.

1. Buchheit M. Monitoring training status with HR measures: do all roads lead to Rome? *Front Physiol* 2014;5:73. https://doi.org/10.3389/fphys.2014.00073 (full, first half)
2. Plews DJ, Laursen PB, Stanley J, Kilding AE, Buchheit M. Training adaptation and heart rate variability in elite endurance athletes: opening the door to effective monitoring. *Sports Med* 2013;43(9):773–781. https://doi.org/10.1007/s40279-013-0071-8 (snip)
3. Vesterinen V, Nummela A, Heikura I, et al. Individual endurance training prescription with heart rate variability. *Med Sci Sports Exerc* 2016;48(7):1347–1354. https://doi.org/10.1249/MSS.0000000000000910 (abs)
4. Kiviniemi AM, Hautala AJ, Kinnunen H, Tulppo MP. Endurance training guided individually by daily heart rate variability measurements. *Eur J Appl Physiol* 2007;101(6):743–751. https://doi.org/10.1007/s00421-007-0552-2 (abs)
5. Manresa-Rocamora A, Sarabia JM, Javaloyes A, Flatt AA, Moya-Ramón M. Heart rate variability-guided training for enhancing cardiac-vagal modulation, aerobic fitness, and endurance performance: a methodological systematic review with meta-analysis. *Int J Environ Res Public Health* 2021;18(19):10299. https://doi.org/10.3390/ijerph181910299 (abs)
6. Düking P, Zinner C, Trabelsi K, et al. Monitoring and adapting endurance training on the basis of heart rate variability monitored by wearable technologies: a systematic review with meta-analysis. *J Sci Med Sport* 2021;24(11):1180–1192. https://doi.org/10.1016/j.jsams.2021.04.012 (abs)
7. Esco MR, Flatt AA. Ultra-short-term heart rate variability indexes at rest and post-exercise in athletes: evaluating the agreement with accepted recommendations. *J Sports Sci Med* 2014;13(3):535–541. PMID 25177179. https://www.jssm.org/volume13/iss3/cap/jssm-13-535.pdf (abs)
8. Flatt AA, Esco MR. Heart rate variability stabilization in athletes: towards more convenient data acquisition. *Clin Physiol Funct Imaging* 2016;36(5):331–336. https://doi.org/10.1111/cpf.12233 (snip)
9. Plews DJ, Laursen PB, Le Meur Y, Hausswirth C, Kilding AE, Buchheit M. Monitoring training with heart-rate variability: how much compliance is needed for valid assessment? *Int J Sports Physiol Perform* 2014;9(5):783–790. https://doi.org/10.1123/ijspp.2013-0455 (snip)
10. Flatt AA, Esco MR. Smartphone-derived heart-rate variability and training load in a women's soccer team. *Int J Sports Physiol Perform* 2015;10(8):994–1000. https://doi.org/10.1123/ijspp.2014-0556 (abs)
11. Thorpe RT, Strudwick AJ, Buchheit M, Atkinson G, Drust B, Gregson W. Tracking morning fatigue status across in-season training weeks in elite soccer players. *Int J Sports Physiol Perform* 2016;11(7):947–952. https://doi.org/10.1123/ijspp.2015-0490 (full, accepted manuscript)
12. Plews DJ, Laursen PB, Kilding AE, Buchheit M. Heart rate variability in elite triathletes, is variation in variability the key to effective training? A case comparison. *Eur J Appl Physiol* 2012;112(11):3729–3741. https://doi.org/10.1007/s00421-012-2354-4 (abs)
13. Le Meur Y, Pichon A, Schaal K, et al. Evidence of parasympathetic hyperactivity in functionally overreached athletes. *Med Sci Sports Exerc* 2013;45:2061–2071. https://doi.org/10.1249/MSS.0b013e3182980125 (snip)
14. Thorpe RT, Strudwick AJ, Buchheit M, Atkinson G, Drust B, Gregson W. Monitoring fatigue during the in-season competitive phase in elite soccer players. *Int J Sports Physiol Perform* 2015;10(8):958–964. https://doi.org/10.1123/ijspp.2015-0004 (abs; r values from repo R17)
15. Muñoz-López A, Naranjo-Orellana J. Individual versus team heart rate variability responsiveness analyses in a national soccer team during training camps. *Sci Rep* 2020. https://doi.org/10.1038/s41598-020-68698-5 (abs; volume and article number not checked)
16. Quer G, Gouda P, Galarnyk M, Topol EJ, Steinhubl SR. Inter- and intraindividual variability in daily resting heart rate and its associations with age, sex, sleep, BMI, and time of year: retrospective, longitudinal cohort study of 92,457 adults. *PLoS One* 2020;15(2):e0227709. https://doi.org/10.1371/journal.pone.0227709 (full)
17. O'Grady B, Lambe R, Baldwin M, Acheson T, Doherty C. The validity of Apple Watch Series 9 and Ultra 2 for serial measurements of heart rate variability and resting heart rate. *Sensors* 2024;24(19):6220. https://doi.org/10.3390/s24196220 (abs)
18. Apple. Using Apple Watch to measure heart rate, calorimetry, and activity (white paper, November 2024). https://www.apple.com/health/pdf/Heart_Rate_Calorimetry_Activity_on_Apple_Watch_November_2024.pdf ; Apple Support, Monitor your heart rate with Apple Watch. https://support.apple.com/en-ie/HT204666 (snip)
19. Craven J, McCartney D, Desbrow B, et al. Effects of acute sleep loss on physical performance: a systematic and meta-analytical review. *Sports Med* 2022;52(11):2669–2690. https://doi.org/10.1007/s40279-022-01706-y (abs)
20. Saw AE, Main LC, Gastin PB. Monitoring the athlete training response: subjective self-reported measures trump commonly used objective measures: a systematic review. *Br J Sports Med* 2016;50(5):281–291. https://doi.org/10.1136/bjsports-2015-094758 (abs)
21. Walsh NP, Halson SL, Sargent C, et al. Sleep and the athlete: narrative review and 2021 expert consensus recommendations. *Br J Sports Med* 2021;55(7):356–368. https://doi.org/10.1136/bjsports-2020-102025 (abs; toolbox items snip)
22. McLean BD, Coutts AJ, Kelly V, McGuigan MR, Cormack SJ. Neuromuscular, endocrine, and perceptual fatigue responses during different length between-match microcycles in professional rugby league players. *Int J Sports Physiol Perform* 2010;5(3):367–383. https://doi.org/10.1123/ijspp.5.3.367 (abs)
23. Silva JR, Rumpf MC, Hertzog M, et al. Acute and residual soccer match-related fatigue: a systematic review and meta-analysis. *Sports Med* 2018;48(3):539–583. https://doi.org/10.1007/s40279-017-0798-8 (abs)
24. Malone S, Owen A, Newton M, et al. Wellbeing perception and the impact on external training output among elite soccer players. *J Sci Med Sport* 2018. https://doi.org/10.1016/j.jsams.2017.03.019 (abs; volume and pages not checked)
25. Gallo TF, Cormack SJ, Gabbett TJ, Lorenzen CH. Pre-training perceived wellness impacts training output in Australian football players. *J Sports Sci* 2016;34(15). https://doi.org/10.1080/02640414.2015.1119295 (abs; pages not checked)
26. Altini M, Plews D. What is behind changes in resting heart rate and heart rate variability? A large-scale analysis of longitudinal measurements acquired in free-living. *Sensors* 2021;21(23):7932. https://doi.org/10.3390/s21237932 (full)
27. Alfonso C, Clarke DC, Capdevila L. Individual training prescribed by heart rate variability, heart rate and well-being scores in experienced cyclists. *Sci Rep* 2025;15:34023. https://doi.org/10.1038/s41598-025-13540-z (full, main text; rule supplement not read)
28. Nuuttila OP, Kyröläinen H, Kokkonen VP, Uusitalo A. Morning versus nocturnal heart rate and heart rate variability responses to intensified training in recreational runners. *Sports Med Open* 2024;10:120. https://doi.org/10.1186/s40798-024-00779-5 (abs)
29. Doherty C, Baldwin M, Lambe R, Burke D, Altini M. Readiness, recovery, and strain: an evaluation of composite health scores in consumer wearables. *Transl Exerc Biomed* 2025;2(2):128–144. https://doi.org/10.1515/teb-2025-0001 (snip)
30. Mah CD, Mah KE, Kezirian EJ, Dement WC. The effects of sleep extension on the athletic performance of collegiate basketball players. *Sleep* 2011;34(7):943–950. https://doi.org/10.5665/SLEEP.1132 (abs)
31. Bonnar D, Bartel K, Kakoschke N, Lang C. Sleep interventions designed to improve athletic performance and recovery: a systematic review of current approaches. *Sports Med* 2018;48(3):683–703. https://doi.org/10.1007/s40279-017-0832-x (abs)
32. Thorpe RT, Strudwick AJ, Buchheit M, et al. The influence of changes in acute training load on daily sensitivity of morning-measured fatigue variables in elite soccer players. *Int J Sports Physiol Perform* 2017;12(Suppl 2):S2107–S2113. https://doi.org/10.1123/ijspp.2016-0433 (repo R19 abstract; snip)
33. Kitamura S, Katayose Y, Nakazaki K, et al. Estimating individual optimal sleep duration and potential sleep debt. *Sci Rep* 2016;6:35812. https://doi.org/10.1038/srep35812 (abs)
34. Javaloyes A, Sarabia JM, Lamberts RP, Moya-Ramon M. Training prescription guided by heart-rate variability in cycling. *Int J Sports Physiol Perform* 2019;14(1):23–32. https://doi.org/10.1123/ijspp.2018-0122 (abs). Band definition (mean ± 0.5 SD, 7-day rolling) from the 2020 follow-up: Javaloyes A, et al. Training prescription guided by heart rate variability vs. block periodization in well-trained cyclists. *J Strength Cond Res* 2020;34(6). https://journals.lww.com/nsca-jscr/fulltext/2020/06000/training_prescription_guided_by_heart_rate.3.aspx (sec)
35. Fullagar HH, Skorski S, Duffield R, Julian R, Bartlett J, Meyer T. Impaired sleep and recovery after night matches in elite football players. *J Sports Sci* 2016;34(14):1333–1339. https://doi.org/10.1080/02640414.2015.1135249 (abs)
36. Pietilä J, Helander E, Korhonen I, Myllymäki T, Kujala UM, Lindholm H. Acute effect of alcohol intake on cardiovascular autonomic regulation during the first hours of sleep in a large real-world sample of Finnish employees: observational study. *JMIR Ment Health* 2018;5(1):e23. https://doi.org/10.2196/mental.9519 (abs)
37. Gardiner C, Weakley J, Burke LM, et al. The effect of caffeine on subsequent sleep: a systematic review and meta-analysis. *Sleep Med Rev* 2023;69:101764. https://doi.org/10.1016/j.smrv.2023.101764 (abs)
38. Leota J, Presby DM, Le F, Czeisler MÉ, Mascaro L, Capodilupo ER, Wiley JF, Drummond SPA, Rajaratnam SMW, Facer-Childs ER. Dose-response relationship between evening exercise and sleep. *Nat Commun* 2025;16:3297. https://doi.org/10.1038/s41467-025-58271-x (full)
39. Gardiner C, Weakley J, Burke LM, Roach GD, Sargent C, Maniar N, Huynh M, Miller DJ, Townshend A, Halson SL. The effect of alcohol on subsequent sleep in healthy adults: a systematic review and meta-analysis. *Sleep Med Rev* 2025;80:102030. https://doi.org/10.1016/j.smrv.2024.102030 (abs)

40. Al Haddad H, Parouty J, Buchheit M. Effect of daily cold water immersion on heart rate variability and subjective ratings of well-being in highly trained swimmers. *Int J Sports Physiol Perform* 2012;7(1):33–38. https://doi.org/10.1123/ijspp.7.1.33 (abs)
41. Chauvineau M, Pasquier F, Guyot V, Aloulou A, Nédélec M. Effect of the depth of cold water immersion on sleep architecture and recovery among well-trained male endurance runners. *Front Sports Act Living* 2021;3:659990. https://doi.org/10.3389/fspor.2021.659990 (abs; research note 31 marks it full text)
42. Ahokas EK, Ihalainen JK, Hanstock HG, Savolainen E, Kyröläinen H. A post-exercise infrared sauna session improves recovery of neuromuscular performance and muscle soreness after resistance exercise training. *Biol Sport* 2023;40(3):681–689. https://doi.org/10.5114/biolsport.2023.119289 (abs, via research note 13)

Also cited from the repo's earlier, already-checked list (`docs/research/SPORTS_SCIENCE.md` §11, `DAY_PLANNING.md`): R59 Apple sleep-stage white paper 2025, R60 Robbins 2024, R76 Apple Vitals, D2 Ebrahim 2013, D3 Drake 2013. Others named in passing, with citations verified but abstracts not read: Fullagar 2015 *Sports Med* 45(2):161–186 (UTS repository https://opus.lib.uts.edu.au/handle/10453/34275); Chinoy 2021 *Sleep* 44(5):zsaa291 https://doi.org/10.1093/sleep/zsaa291; Nédélec, Dawson, Dupont 2019 *J Strength Cond Res* 33(1):174–179.
