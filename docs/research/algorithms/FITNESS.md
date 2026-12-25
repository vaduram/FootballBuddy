# Football Buddy: fitness and running metrics, evidence review and algorithm proposals

Date: 2026-11-29. Scope: aerobic-fitness tracking, intensity zones, sprint/HSR/acceleration definitions, match physical output, player rating card, competition comparison score. The code was read as it stands in `Packages/AppCore/Sources/AppCore/`. Nothing in the repo was changed.

**Labels used below**

- **Evidence**: *High* means several studies or a systematic review agree. *Moderate* means one or two good studies, or a population different from ours. *Low* means indirect evidence or expert opinion.
- **[pro]**: the evidence comes from professional or elite players only. **[youth]**: from elite youth.
- **[Inferred]**: my own derivation or design choice. No study states it.
- **[Code]**: a fact read from the repository, not from the literature.
- Only papers I opened or found via an indexed record in this session are cited. Exceptions are marked "(project docs)": those were verified in an earlier research pass (`docs/research/SPORTS_SCIENCE.md`) and were not reopened now.

**Phase (a) bug fixes, 29 Nov 2026.** Issues #1, #2, #3, #5 and #6 of section 3 are fixed in the code. "Today [Code]" below still describes the code as read before them; each affected section has a note.

---

## 0. Cross-cutting facts that constrain every metric

| Fact | Consequence | Evidence |
|---|---|---|
| Lower GPS sampling rates are less accurate for fast, short efforts. At 1 Hz, distance on a team-sport circuit was underestimated by 5.7 % (5 Hz: 3.7 %), and 1 Hz was poor for brief high-intensity efforts [Jennings 2010]. Even 5 Hz had 7.5–23.2 % error on high-speed distance. Accuracy "increased with a higher sampling rate, but decreased with increasing speed" [Rampinini 2015]. 10 Hz units were 2–3 times more accurate than 5 Hz for instantaneous velocity [Varley 2012]. | Total distance and m/min from the watch are usable. HSR, sprint distance, sprint counts, peak speed and accelerations are **biased low and noisy**. Literature values from 10 Hz vests are not directly comparable. | High (direction). Size for Apple Watch: **unknown**. I found no Apple Watch validation for speed, HSR, sprints or accelerations (searched 2026-11-29). Update Dec 2026: Apple Watch Series 4 has one independent validation, for distance only (track +92 m on 2104 m, about +4.4 % by my arithmetic, MAE 4.1 %; city MAE 5.1 %, forest 6.9 %) [Gilgen-Ammann 2020]. The only speed check of a 1 Hz wrist watch against a geodetic reference is a Garmin 920XT on skiers: instantaneous-speed error about 0.5 m/s, IQR 0.66 m/s against 0.07 m/s for a 10 Hz unit [Gløersen 2018]. Confidence: high that football validation is missing, medium that the numbers carry over to newer Apple Watches. |
| Apple Watch optical HR during a workout arrives about every 5 s: one value, chosen by quality, not an average, and Apple withholds values when motion corrupts the signal ([Apple white paper, 11/2024](https://www.apple.com/health/pdf/Heart_Rate_Calorimetry_Activity_on_Apple_Watch_November_2024.pdf); research note 27). A BLE chest strap gives 1 Hz plus RR intervals (project docs, `SENSORS_AND_SAMPLING.md` §1.1). | The brief's "HR 1 Hz (optical)" holds only for a strap. With optical HR, 1-s pairing of HR to speed is not available, and HR peaks are smoothed and can lag. | High (Apple docs, project docs) |
| Chest straps beat wrist/arm optical sensors when movement is erratic and intensity high. One armband over-read by about 5 bpm at high intensity. Wrist devices were worst at high intensity. | Gate HR-derived verdicts on the source. Never compare strap tests with optical tests. | Moderate (lab protocols, not football) [MDPI 2024; ACC 2017 press summary] |
| There is no consensus on the definition of a sprint or acceleration. The 2.78 m/s² acceleration threshold "was determined arbitrarily" [Sweeting 2017]. HSR entry is 19.8 km/h and sprint entry 25.2 km/h most often in male pros, but there is no agreement: in men the HSR entry ranges 14.4–21.1 km/h and the sprint entry 19.8–30 km/h [Gualtieri 2023]. (19.8–30 km/h is the sprint range, not the HSR range; an earlier version of this row said otherwise.) | Any threshold the app uses is a convention. Label it and keep it stable so the player's own history stays comparable. | High |
| Match-to-match variability of high-speed activities is large even in pros: CV about 16–30 % [Gregson 2010]. | A single match cannot show a real change in HSR or sprints. Trends need several matches. | High [pro] |

---

## 1. Summary table

| Metric | Today [Code] | Main weakness | Proposal (short) | Evidence for proposal |
|---|---|---|---|---|
| Fitness trend from tests | HR in the last 60 s of each 10/11/12 km/h stage. Latest test compared with the first comparable test at the fastest common on-pace speed. Change counts beyond max(3 bpm, 3.5 %). | Two-point comparison. Pace error of ±0.7 km/h is uncorrected. The threshold sits below the noise of a difference between two tests. HRR is not used. VIFT has no trend. | Correct each test for pace using its own 3-stage HR–speed line. Evaluate HR at 11 km/h. Use a robust trend over all tests. Verdict thresholds: 4.5 % ("fitter") and 3 % ("probably"). Show VIFT as the primary capacity and HRR only as information. | Moderate–High (principle), Moderate (thresholds [pro]) |
| HR-at-speed trend from sessions | Each HR sample regressed on the speed of the preceding 30 s over the whole session. Evaluated at 8 km/h. Median of 28 days against the previous 28 days, with a ±3 bpm threshold. | A whole-match regression is confounded by previous sprints, drift, heat and session type. 3 bpm is not calibrated. | Tier A: steady-run segments of ≥180 s at 7–13 km/h, using HR from the last 60 s, with a change rule built on the player's own noise. Tier B (experimental): Lacome-style predicted-vs-actual HR per drill. | Moderate for the principle [pro], Low for watch use |
| Speed zones | Fixed 7.2/14.4/19.8/25.2 km/h, or shares 0.24/0.47/0.65/0.85 × all-time top speed. | Elite thresholds. The shares have no source. Top speed is spike-prone. | "Standard" absolute bands for comparison, plus "personal" bands. HSR starts at MAS, with MAS ≈ VIFT − 2.0 km/h. Sprint starts at 80 % of robust MSS. | Moderate (relative thresholds are used in research; which one is best is unsettled) |
| HR zones | 60/70/80/90 % of HRmax. | Fine as a convention, but it inherits HRmax error (SEE ≈ 11 bpm when estimated from age). | Keep %HRmax. Add time above 85 % and 90 % HRmax. Add an optional %HRR mode. Show an uncertainty label while HRmax is age-based. | Moderate |
| Max HR | max(208 − 0.7 × age, highest sustained HR in any session ever). | All-time ratchet: one artefact session raises it for good. No expiry. | Age prior plus confirmed maxima: accepted only from a maximal context, confirmed twice or by test or strap, over a 12-month window. | Moderate |
| Sprints | Consecutive 1-s segments ≥ 25.2 km/h (or 85 % of top speed). Minimum 1 s. | One fix can make a sprint. 1 Hz under-reads short efforts. | At least 2 consecutive segments above the personal threshold (80 % MSS), plus accuracy and plausibility gates. Also report the absolute ≥ 25.2 km/h count for comparison. | Low–Moderate |
| HSR | Metres ≥ 19.8 km/h. | Under-read. Single-match noise of about 20 %. | Personal HSR (≥ MAS) and standard (≥ 19.8 km/h). Trend on a 4-match rolling mean with a noise-aware rule. | Moderate (principle) |
| Accelerations | 5-s median speed, consecutive 1-s rises ≥ 2 m/s². | 1 Hz cannot measure acceleration (Nyquist 0.5 Hz). Not validated. Decelerations are worse. | Rename to "speed bursts", defined by speed gain. Own-history only. Hide decelerations. | Low |
| Top speed | Session: max single 1-s segment. Profile: max 2-s sustained. | Season, card and league use the **single-segment** value, which is spike-prone. Inconsistent [Code]. | 2-s sustained speed with accuracy gates everywhere. Personal MSS = 2nd-best session value in 12 months. Optional guided 40 m sprint. | Moderate (methods) |
| Per-90 season stats | Matches if ≥ 90 match minutes, otherwise all sessions. Minutes from the diary, distance from the whole recording. | Numerator and denominator may not match (half-time, bench). Short stints inflate rates. No uncertainty shown. | Matches only. Played intervals only. Appearances under 30 min excluded. Show a ± range until 5 matches. | Moderate |
| Player rating | Piecewise-linear anchors (72 = typical amateur), position weights, regularity 20 %. | No validated composite exists. Anchors mix 10 Hz literature with 1 Hz data. Weights are arbitrary. | T-scores (50 + 10z) against stated references, with empirical-Bayes shrinkage for small samples. Overall = plain mean of the physical T-scores. Regularity removed from the overall. | Low–Moderate (no validated composite exists, so the method is transparent rather than validated) |
| Competition score | Mean of percentiles over 4 weeks, ≥ 180 min of any session, same position if ≥ 3 peers. | Coarse percentiles with 3–10 peers. Training mixed with matches. Positions pooled unfairly. Unrobust top speed. | Matches only, 6-week window. Robust z within the group, shrunk for minutes. Position-adjusted when the group is small. Statistical ties shown. | Low–Moderate (statistics standard, application inferred) |

---

## 2. Metric by metric

### 2.1 Fitness trend from guided tests (submax run, HRR, 30-15 IFT)

**Today [Code]**

- `FitnessTestScorer`: mean HR over the last 60 s of each 3-min stage at 10, 11 and 12 km/h. A stage counts if GPS speed over that minute is within ±0.7 km/h of target, it has at least 3 HR samples and at least 30 s of GPS.
- HRR60 = mean HR over the last 10 s minus mean HR around +60 s.
- `FitnessTestTrend.sinceFirst`: compares the latest test with the first comparable one at the fastest common on-pace speed. Verdict at max(3 bpm, 3.5 %).
- Conditions are flagged at ≥ 8 °C or ≥ 4 h time-of-day difference. A source mismatch is flagged.
- VIFT is stored but has no trend and no downstream use.

**Weaknesses**

1. **Two-point comparison.** One noisy test, or a first test with poor pacing, decides the verdict for the whole history.
2. **Threshold below the noise of a difference.** The typical error of HRex is about 3 % for a single test [Buchheit 2014, Table 1]. Dec 2026 update: that is conservative. A meta-analysis gives a typical error of 1.6 points of HRmax (95 % CI 1.4–1.9, prediction interval 0.9–3.0), ICC 0.88; the 90 % limit for an individual change is ±3.7 points, which is about 4.4 % at HRex ≈ 160 bpm and HRmax 190 (my conversion) [Shushan 2023]. In club practice the residual SD between tests was 2.0 points [Shushan 2026]. The thresholds 3 % and 4.5 % still fit. A difference between two tests carries about √2 × 3 ≈ 4.2 % noise [Inferred, Hopkins 2000 logic]. In 225 test comparisons in pros, a 4.5 % change in HR at 12 km/h was the optimal threshold for a true fitness change [Altmann et al., replication study, IJSPP] [pro]. 3.5 % will produce false "fitter/less fit" calls.
3. **Pace error is not removed.** ±0.7 km/h at 12 km/h is ±5.8 % speed. At a typical submaximal slope of several bpm per km/h, that alone moves HR by roughly the size of the threshold [Inferred]. The test already records three speeds, so the player's own slope is available.
4. **HRR is computed but has a typical error of about 25 % (HRR60) and an SWC of about +7 %** [Buchheit 2014]. It cannot carry an individual verdict from single tests. With optical HR at about one sample per 5 s, its timing is also coarse.
5. **Intensity is not controlled.** Day-to-day HR variation is lowest when the last stage elicits about 85–90 % HRmax (3 ± 1 bpm at the end of the last stage) [Lamberts & Lambert 2009]. Fixed 10/11/12 km/h can be about 75 % HRmax for a fit player and over 90 % for an unfit one [Inferred]. Dec 2026: the meta-analysis of Shushan 2023 weakens this point (see the note at proposal C).

**Proposed algorithm**

*A. Per-test score: pace-corrected HR at a fixed speed*

1. For each completed stage i, keep the stage-minute mean HR `h_i` and the GPS speed `v_i` measured over the same minute (already computed).
2. If ≥ 2 stages are valid, fit `h = a + b·v` by least squares over the valid stages. Require b between 2 and 12 bpm per km/h, otherwise fall back to step 3. That band is a sanity range [Inferred].
3. Score `HR@11 = a + b·11` (the middle speed: least extrapolation). With one valid stage only: `HR@v_target = h_i + b_hist·(v_target − v_i)`, using the player's median slope from earlier tests (default b = 5 bpm per km/h until 2 tests exist [Inferred]).
4. Also store `%HRmax@11 = HR@11 / HRmax`. Buchheit notes that HRex expressed as %HRmax marks relative intensity [Buchheit 2014].
5. Temperature: store it and flag it. Optional correction of `HR@11_corr = HR@11 − 0.001·HRmax·(T − 15 °C)`, from "HRex increased by approximately one percentage point (of HRmax) for every 10 °C". The source is a 2026 multi-centre female football study (Shushan, Lovell, McLaren, Buchheit) [Shushan 2026]: +1.0 point of HRmax per +10 °C of wet-bulb (not air) temperature, 90 % CI 0.1–1.9, individual slopes differ (SD 2.2 points), observational, 84 players. An earlier version attributed it to Lacome and to air temperature; that was wrong. The effect is smaller than the test-to-test noise (2.0 points), so a correction is not worth building. Evidence: Moderate–Low. Keep the existing "conditions differ" flag above 8 °C.

*B. Trend across tests*

- With ≥ 3 valid tests over ≥ 4 weeks: Theil–Sen slope of `HR@11` versus date, robust to one bad test [Inferred]. Change = fitted value at the latest date minus fitted value 8–12 weeks earlier, or at the first test.
- With exactly 2 tests: plain difference.
- Verdict, same HR source only:
  - "Fitter" when change ≤ −4.5 % [Altmann, pro].
  - "Probably fitter" when change is between −3 % and −4.5 % [Buchheit 2014 TE].
  - "No clear change" when |change| < 3 %.
  - Mirror these for "less fit". A rise in HRex "doesn't necessarily indicate decreased performance capacity" [Buchheit 2014, Table 2], so word a rise softly.
- Different sources (strap vs optical): no verdict, show both values.

*C. Individualise the test speeds (optional, after the first test)* [Inferred, from Lamberts & Lambert 2009] **Withdrawn, Dec 2026:** a meta-analysis found that test intensity 80 % against 85 % HRmax hardly changes the typical error (1.48 against 1.57 points of HRmax), and recommends a continuous 3–4 min run at 10–14 km/h (about 75–85 % HRmax) [Shushan 2023]. Not implemented. Confidence: medium.

- If the last-stage HR in test 1 was below 80 % or above 92 % HRmax, suggest a fixed personal speed triple (for example 9/10/11 or 11/12/13 km/h) that puts the last stage near 85–90 % HRmax.
- Keep it fixed for all later tests. Changing speeds breaks the trend.

*D. HRR*

- Show HRR60 as information only.
- Trend it only with ≥ 4 strap tests, and call a change real only above +7 % / −7 % [Buchheit 2014 SWC] **and** above 2 × the player's own SD of HRR.
- Never use HRR as a fatigue alarm. Its changes in team sports did not always match performance changes [Buchheit 2014; Buchheit 2012].

*E. 30-15 IFT (VIFT)*

- VIFT is the maximal capacity measure. Show it as the headline "aerobic/intermittent capacity" number and as an input to personal speed zones (§2.3).
- The smallest observable change is one stage (0.5 km/h). I found **no verified amateur typical error for VIFT**, so wording should be factual ("+1 stage, 0.5 km/h faster than in September"), not a fitness verdict. Dec 2026 (research row 8): the change is read in stages against the pro and semi-pro values (Buchheit 2021: typical error 0.5 km/h, 1 to 1.5 km/h meaningful for one player; Thomas 2016: 1 km/h in semi-pros): 1 stage is within the typical error, 2 stages (1 km/h) a probable change, 3 or more (1.5 km/h) a clear one (`IFTGrade`; the step names are ours). The first IFT test is a trial run: the change against it is not judged, grading starts with the third test.
- The protocol's reference is the official audio [project docs, `FITNESS_TESTS.md`].

**Minimum data before showing**

- Per test: ≥ 2 valid stages for a pace-corrected score. 1 valid stage gives a value marked "less precise".
- Trend: ≥ 2 complete tests with the same HR source, ≥ 14 days apart.
- Robust trend: ≥ 3 tests.
- Recommended spacing: every 3–6 weeks, same time of day ±2 h, ≥ 48 h after a match [Inferred; confounders listed in Shushan 2022 (project docs)]. Dec 2026: the 3–6 weeks are unnecessarily sparse; a submaximal test can be run even weekly in the warm-up with minimal load, and results are sensitive to preparation (research note 06, from MacKenzie et al. 2025, IJSPP 20(4):592–599, doi 10.1123/ijspp.2024-0376, abstract only; the weekly use is my reading, medium confidence). The code keeps its own rule (≥ 14 days apart).

**Error handling (1 Hz GPS, optical HR)**

- GPS: keep the 30-s minimum tracked time per stage-minute. Speed is taken from the same minute as HR. A run around a curve reads low, which the regression partly absorbs [Inferred].
- Optical HR (about 12 samples per minute): require ≥ 6 samples in the stage-minute instead of 3 [Inferred]. Discard a stage if its HR SD over the minute is above 8 bpm (cadence lock or a loose band) [Inferred].

**What the player sees**

"At 11 km/h your heart now beats 151 bpm, 7 bpm (4.6 %) lower than in September. That's a real improvement in aerobic fitness (4 tests, chest strap)."

**Evidence and confidence**

- HRex is the most sensitive HR marker of aerobic adaptation: High [Buchheit 2014; Shushan 2022 (project docs)].
- The 4.5 % threshold: Moderate, [pro], single large dataset.
- Pace correction by the within-test line and the Theil–Sen trend: [Inferred], low risk.

**Pitfalls**

- Pacing without a marked track. Fatigue from the previous day. Heat.
- Mixing strap and optical.
- A changed test protocol invalidates the trend.
- A rising HRex is not an injury or illness alarm, and the app must not imply one.

---

### 2.2 HR-at-speed trend from regular sessions ("HR at 8 km/h")

**Today [Code]**

- `FitnessAnalyzer`: each HR sample is paired with mean GPS speed over the preceding 30 s. Only pairs at 4–18 km/h with ≥ 20 s tracked are kept. Requires ≥ 30 pairs and speed SD ≥ 1.5 km/h.
- OLS of HR on speed, evaluated at 8 km/h if 8 is inside the observed range and the slope is positive.
- `TrainingStatus`: median of the last 28 days against the previous 28. Needs ≥ 2 values per window. Change at ±3 bpm.

**Weaknesses**

- In football, HR at a given 30-s speed depends heavily on what came before: HR lag after sprints, accumulated drift, heat, and match against training [Inferred, standard exercise physiology].
- A whole-session regression mixes warm-up jogging with post-sprint walking. Its 8 km/h value moves with the session's *structure*, not just fitness.
- The supporting literature uses either continuous runs [Vesterinen 2014: HR–running-speed index from continuous runs in recreational runners; its change correlated r ≈ 0.43–0.61 with fitness change] or *drill-level* models fitted per player [Lacome 2018, pro, 5 Hz GPS + chest strap].
- 3 bpm with 2 values per window is uncalibrated. Uncontrolled sessions are noisier than a test whose TE is already about 3 %.

**Proposed algorithm**

*Tier A: steady-run segments (default)* [Inferred design on established principles]

1. Detect windows of ≥ 180 s where the 5-s-median speed stays within ±1.0 km/h of the window mean, and the mean is 7–13 km/h. Typical sources: warm-up jog, running drills, a pre-session run. Steady state needs about 3–4 min, and the last 30–60 s are averaged [Buchheit 2014].
2. Segment value: mean HR over the last 60 s of the window, paired with the mean speed of the same 60 s.
3. Per player, fit a reference line `HR = a + b·v` over all segments in the last 12 weeks (robust regression, for example Huber). Fix the player's reference speed `v_ref` as the median speed of their first 5 segments, rounded to 0.5 km/h. Each segment is converted to `HR@v_ref = HR_seg + b·(v_ref − v_seg)`.
4. Store temperature and session type. Exclude segments taken in the first 10 min after a sprint-dense period (≥ 2 sprints in the preceding 3 min) [Inferred].
5. Noise estimate: `s_seg` = SD of `HR@v_ref` residuals over the last 12 weeks. Default 5 bpm until ≥ 8 segments [Inferred].
6. Trend: mean of the last 28 days (n1 segments) against the previous 28 days (n2). Call it a change only if |Δ| > 2·s_seg·√(1/n1 + 1/n2) **and** |Δ| > 3 % of HR. That applies Hopkins' rule (when noise exceeds the smallest signal, interpret only changes > 2 × noise) [Hopkins 2017] with Buchheit's 3 % TE as a floor. (Earlier versions cited Hopkins 2004 for the 2 × noise rule; the rule for a trend of one athlete is in Hopkins 2017.)

*Tier B: predicted-vs-actual HR per drill (experimental, opt-in)*

- After ≥ 40 five-minute blocks of training (not matches), fit per player: `%HRmax_block = β0 + β1·(m/min) + β2·(HSR m/min) + β3·(bursts/min)`.
- HRΔ = actual − predicted. Show a 2-week rolling median of HRΔ.
- Lacome et al. used individual stepwise multiple regression (about 149 GPS/HR pairs per player). HRΔ decreased from 3.1 ± 2.0 % in July to 0.8 ± 2.2 % in August and −1.5 ± 2.1 % in September as fitness rose [Lacome 2018, pro].
- **Not validated with 1 Hz watch GPS or optical HR.** Keep it hidden behind "experimental".

**Minimum data before showing**

- Tier A: ≥ 3 qualifying segments in each 28-day window. Otherwise show "not enough steady running; a warm-up jog of 3+ minutes helps".
- Tier B: ≥ 40 blocks and model R² ≥ 0.5 [Inferred].

**Error handling**

- Optical HR is fine for a 60-s mean (about 12 samples).
- Drop segments with HR SD above 8 bpm over the 60 s, or with < 80 % GPS coverage.
- Never mix strap and optical in one line. Fit a separate line per source.

**What the player sees**

"In your warm-up jogs at 9 km/h, your heart rate averaged 146 bpm over the last 4 weeks, against 153 before (7 warm-ups). That drop is bigger than your usual day-to-day noise, so your aerobic fitness has likely improved."

**Evidence and confidence**

- The HR–speed relationship as a fitness marker: Moderate (Vesterinen 2014 recreational runners; Lacome 2018 [pro]).
- Applying it to amateur watch data: Low [Inferred].

**Pitfalls**

- Heat and dehydration raise HR at the same speed.
- Slopes are not linear above about 90 % HRmax.
- Players with no steady jogging produce no Tier A data.
- A rising value must not be shown as overtraining or injury risk.

---

### 2.3 Speed zones

**Today [Code]**

- `ZoneScale.footballSpeedKmh`: walk < 7.2, jog 7.2–14.4, run 14.4–19.8, HSR 19.8–25.2, sprint ≥ 25.2 km/h. With "Values from: Women's football" the standard entries are 19.0 and 23.0 km/h instead (section 11).
- Personal mode: 0 / 0.24 / 0.47 / 0.65 / 0.85 × personal top speed. The personal top speed is the all-time max of 2-s sustained speed. The code comment says the shares are "not an established standard".

**Weaknesses**

- The absolute thresholds come from elite men's football. Gualtieri 2023 finds 19.8 and 25.2 km/h most common in male pros, says "there is no consensus", and excluded studies below 5 Hz.
- Amateurs with a maximal sprint speed (MSS) of 26–29 km/h, measured at 1 Hz, rarely register ≥ 25.2.
- The personal shares have no source. HSR at 65 % MSS ignores aerobic capacity. MSS-only thresholds misclassify players whose speed and endurance differ (discussed in Hunter 2015 [youth]; Catapult summary, secondary).
- The all-time max top speed ratchets on GPS spikes.

**What the literature uses**

- Individualisation methods across 36 studies: MSS alone 41.7 %; a combination of MAS, MSS and anaerobic speed reserve (ASR) 30.6 %; ventilatory threshold 13.9 %; MAS alone 5.6 %. Methods were "not consistent between studies" [Clemente 2023].
- Abt & Lovell 2009 [pro] used speed at the second ventilatory threshold instead of 19.8 km/h.
- Rago 2020 [pro, Serie B, 10 Hz] used: low < 80 % MAS; moderate 80–100 % MAS; HSR from 100 % MAS to MAS + 29 % ASR; sprint ≥ MAS + 30 % ASR. ASR = MSS − MAS. MAS was estimated from Yo-Yo IR1, and MSS was the top GPS speed in the data. Absolute and individualised distances correlated (r = 0.67–0.78) but differed significantly in every zone. The authors say they are not interchangeable for absolute values.
- Silva 2024 [pro]: relative sprint thresholds at 70–90 % of peak match speed. 80 % is used in later work. Gualtieri 2023 lists 80 % of peak velocity (40 m test) as a male sprint entry and recommends an all-out 30–40 m sprint test for peak velocity.
- In youth elite, MAS correlated negatively with distance above MAS (r = −0.52 to −0.74) [Mendez-Villanueva 2013, youth]. Absolute thresholds misrepresent relative effort.

**Proposed algorithm**

Two sets, both always computed. The UI chooses which one leads.

*Standard bands (for comparison with literature and peers):* keep 7.2 / 14.4 / 19.8 / 25.2 km/h unchanged.

*Personal bands (lead once calibrated):*

- `MAS_est = VIFT − 2.0 km/h`.
  - Source: in collegiate soccer players (n = 20, pilot study), 30-15 IFT end speed exceeded continuous-test end velocity by +2.0 km/h, with limits of agreement 0.4 to 3.6 [Cheng 2025].
  - Buchheit reports VIFT is "generally 2 to 5 km/h faster than vVO2max" [Buchheit 2010 review].
  - Uncertainty: about ±1.6 km/h. Store it and show it in Settings. Dec 2026: this understates the uncertainty. Cheng compared VIFT with the end of a treadmill run in 20 collegiate players (a pilot study), not with field MAS; Buchheit's profiles give 1.5–3.0 km/h [Buchheit 2021]; elite women +4.0 km/h [Thron 2024]. A direct MAS test would remove the guess. The code still shows ±1.6 (`MetricStrings`): changing it needs code.
- `MSS = robust personal top speed` (§2.9).
- Zones:
  - Low < 0.8 · MAS_est
  - Moderate 0.8–1.0 · MAS_est
  - **HSR: ≥ MAS_est**, following Abt & Lovell's physiological anchor and Rago's HSR entry
  - **Sprint: ≥ 0.80 · MSS** [Silva 2024; Gualtieri 2023]
- Guard (decided 4 Dec 2026, Z1): sprint = max(0.80·MSS, HSR + clamp(0.30·(MSS − HSR), 0.1, 1.0) km/h), HSR being MAS_est or the standard 19.8 km/h. The 30 % of the speed reserve follows Rago 2020; the 1.0 km/h cap and the 0.1 km/h floor are app choices [Inferred guard]. Both parts rise with MSS and with the HSR entry, so a faster player never gets a lower sprint entry and nothing jumps where the rules meet: without a test, MSS 25.99 → 20.80 and 26.05 → 20.84 km/h (before: 21.66 and 20.84). Players with MSS between HSR + 3.3 and (HSR + 1)/0.8 (23.1–26.0 km/h without a test) get a lower entry than before, by up to 0.86 km/h. Analysis version 9 recomputes every session once.
- Without a 30-15 IFT: HSR stays at 19.8 km/h (not personalised, labelled so). The sprint threshold already uses 0.80·MSS once MSS is calibrated.
- *Why relative thresholds suit 1 Hz especially* [Inferred]: MSS is measured with the same biased device, so part of the under-read cancels out in a threshold set as a share of it. This argument is untested.

**Worked example** [Inferred arithmetic]

VIFT 18.0 → MAS ≈ 16.0 km/h. MSS 28.0 → sprint ≥ 22.4 km/h. Personal HSR zone 16.0–22.4 km/h, against the standard 19.8–25.2.

**Calibration and minimum data**

- MAS needs a 30-15 IFT in the last 12 weeks. Clemente 2023 flags tests often run more than 4 weeks from the data. Older tests trigger a "re-test" prompt.
- MSS needs ≥ 5 sessions with good GPS, or a guided sprint.
- Store the zone version with each session, so past sessions are not silently reclassified. Offer a "recompute history" action.

**What the player sees**

"Personal zones: fast running starts at 16 km/h (your aerobic limit, from your 30-15 test on 2 Nov) and sprinting at 22.4 km/h (80 % of your top speed). Standard zones (19.8 / 25.2 km/h) are what pro studies use."

**Evidence and confidence**

- That individualised thresholds change the picture a lot: High.
- Which method is best: unsettled. Gualtieri: "more research is needed before recommending one over the other".
- The specific MAS-from-VIFT offset: Moderate–Low (one pilot study plus Buchheit's range).

**Pitfalls**

- Naming. Rago's "sprint" ≥ 30 % ASR can be about 20 km/h for amateurs, which players won't call sprinting. Hence 0.80·MSS for "sprint".
- Individualised numbers cannot be compared across players. The competition table must use standard bands (§2.12).

---

### 2.4 Heart-rate zones

**Today [Code]**

`ZoneScale.heartRate`: Z1 < 60 %, Z2 60–70 %, Z3 70–80 %, Z4 80–90 %, Z5 ≥ 90 % HRmax, with HRmax from §2.5.

**Weaknesses**

- %HRmax bands are a defensible convention, and football studies report %HRmax:
  - Veteran amateurs (over 35 years, n = 91, 12 matches of 11 v 11, chest strap) averaged 80 ± 8 % HRmax with 57 ± 14 % of playing time above 80 % [Egger 2025]. (Earlier versions gave these numbers for pros and cited Mohr 2003; Mohr 2003 reports no heart rate.)
  - Recreational small-sided games spent 11–48 % of time above 90 % HRmax [Randers 2010 (project docs)].
- But every zone edge inherits the HRmax error. The age formula has an SEE of about 10.8 bpm (about ±5–6 % of HRmax) [Nes 2013].
- Individual lactate-anchored zones exist for team sports [Stagno 2007, modified TRIMP anchored at 1.5 and 4 mmol/L] but need lab testing. Not available here.

**Proposed algorithm**

- Keep the five %HRmax bands, using the robust HRmax from §2.5.
- Add two football-meaningful numbers per session: **minutes above 85 % HRmax** and **minutes above 90 % HRmax**.
  - Egger reports >80 % (veterans); Randers reports >90 %. The 85 % cut is [Inferred] as a middle anchor; drop it if the product owner prefers only literature cuts.
- Optional %HRR (Karvonen) mode when HealthKit has resting HR on ≥ 7 mornings in the last 30 days (`RestingHeartRateBaseline.minimumDays`; the load model needs ≥ 14 days, `LoadCalibration.restingMinimumDays`, see IMPLEMENTED_LOAD.md; the two differ in the code and neither is justified in the sources, minor): `HR_zone_edge = HRrest + k·(HRmax − HRrest)` [Karvonen 1957]. This does not clearly beat %HRmax for football, so it is not the default.
- While HRmax is age-estimated only, label the zones "estimated: edges may be off by about ±10 bpm" [Nes 2013].

**Error handling (optical)** [Inferred]

- Mark samples as suspect when HR stays within ±3 bpm of cadence × 60 for ≥ 30 s (cadence lock).
- Mark samples as suspect when HR jumps by > 25 bpm between consecutive 5-s samples without a matching speed change.
- Exclude suspect samples from zone time and report the excluded share. Hide zones if more than 20 % is excluded.

**Minimum data**

- Zones: any session with ≥ 70 % HR coverage of active time.
- "Above 90 %" needs HRmax from a confirmed source (§2.5). Otherwise show it greyed out.

**Implemented (December 2026, package B5; decisions P16, C5; research report 6.2 row 10, notes 02 and 27)**

- *The 90 % number.* It is shown only when the heart rate came from a chest strap (the sampling-rate rule of `HeartRateProfile.sensor`, or a test's stored source) or the maximum is measured (`MaxHeartRateBasis` measured or custom: learned from sessions or a 30-15 IFT, or typed in). Both numbers are listed under the zone limits, which open with a tap on the zone bars. With the wrist sensor and an age-estimated maximum the 90 % row stays, muted, with a dash, one line saying what is needed (a chest strap or an arm sensor, or a measured maximum) and a "Why?": the wrist sensor tends to drop out in the hardest moments (inferred, see the next point) and the age estimate can be off by up to ±20 bpm (95 % limits of about ±18 to ±23 bpm, note 02), so the 90 % line would be drawn at random (`HeartRateTrust`). The number above 85 % is unchanged. `SessionSummary.secondsAbove90` is still stored (no reader other than the session screen); weekly minutes above 90 % as a goal or advice are not built (P16: after the validation day).
- *Gaps.* Note 27: the watch holds back readings that movement has spoiled (Apple's white paper of November 2024, as the note cites it), so the gaps most likely sit in the most intense moments and holding the last value across them understates the load (the note's inference, confidence medium; no study has measured it in football). Our choice, not a research number: inside a gap (longer than `HeartRateGaps.minimumSeconds` = 15 s between two readings) the time during which the player ran at or above the session's high-speed entry (GPS segment speed, the zones in use) is not assigned to any zone; it counts as no heart rate. Elsewhere the 30-s hold stands. Only the zone seconds follow this rule. The average, the maximum, `secondsAtOrAbove` (the 85 % and 90 % tiles) and the heart-rate profile keep the plain hold, so nothing stored for them changes.
- *Coverage.* Under the zones the session screen shows "Heart rate: 86 % of the time" (`HeartRateCoverage`, derived, not stored: the seconds with a value by the rules of the heart-rate profile, over the played seconds) and, when it is at least 10 percentage points lower and there are 30 s of fast running (both design choices), the share during fast running. A "Why?" explains the gaps, the zone rule and how to wear the watch (snug but comfortable; with a tattoo on the wrist a chest strap or an arm sensor). Sources: Apple Support, "Get the most accurate measurements using your Apple Watch", https://support.apple.com/en-us/HT207941 (read 20 Dec 2026: the fit "not too tight, not too loose"; the ink of some tattoos "can block light from the sensor"); Yang 2026, a scoping review of 21 studies, https://doi.org/10.2196/99333 (full text: "both loose and excessively tight configurations degrade accuracy"); note 27 B4. Not coded: hiding zones at low coverage.

**What the player sees**

"You spent 21 min above 85 % of your max heart rate (max 191 bpm, measured in your 30-15 test). Most of it came in the second half."

**Evidence:** Moderate (convention plus football descriptive data). **Pitfalls:** heat and dehydration shift HR upward. Optical sensors under- or over-read in sprints. Don't equate HR zones with speed zones.

---

### 2.5 Maximum heart rate

**Today [Code]**

- `.automatic`: max(208 − 0.7·age, highest sustained HR in any session ever). `sustainedMaximum` is the max of 5-sample rolling medians.
- Fallback without a birth year: 190 bpm.
- The profile takes the all-time max over all summaries.

**Weaknesses**

- All-time ratchet: one artefact session (cadence lock, a static-charged strap) sets HRmax forever.
- No expiry. HRmax falls with age (the slope in the formula is 0.7 bpm per year).
- The 5-sample median spans about 25 s with optical HR but only 5 s with a strap, so robustness depends on the source.
- Age-predicted HRmax: Tanaka 208 − 0.7·age (project docs, R50). HUNT: 211 − 0.64·age, **SEE 10.8 bpm**, n = 3,320 healthy adults with verified maximal effort, no interaction with sex, activity, VO2max or BMI [Nes 2013]. Between ages 18 and 45 the two formulas differ by 3–6 bpm [Inferred arithmetic].
- In soccer players, measured HRmax averaged 197.6 ± 9.4 bpm (adults 195 ± 10) [Nikolaidis 2015, abstract only]. An earlier version added that match HRmax is higher than test HRmax in several studies; that sentence is not in the abstract, and a field study of recreational football warns against using the match peak and found a large difference from test HRmax, with snippets suggesting the match peak is rather lower [Póvoas 2020, abstract only]. The claim is unsupported and probably misleading for amateurs; do not rely on it.
- 30-15 IFT peak HR was 3.9 bpm lower than treadmill HRmax on average (limits of agreement −11.9 to +4.1) [Cheng 2025, pilot].

*Phase (a): the profile now uses the last 12 months only, and a value above the age estimate counts only when a second session came within 3 bpm of it (`PlayerProfile`). The rest of the proposal below is open.*

*Phase (b) (December 2026, package B5, decision P44, note 02, evidence low, our choice): a value above the age estimate is accepted at once when its session had a chest strap (`HeartRateProfile.sensor`) or was a 30-15 IFT (a run to exhaustion, any sensor); a wrist value of an ordinary session still needs the second session within 3 bpm. For the wrist sensor `HeartRateAnalyzer.sustainedMaximum` no longer takes a window that holds a jump of more than 25 bpm between neighbouring readings (§2.4; analysis version 16); when every window of a recording holds one, the plain rule answers, so the profile never falls back to the session's raw maximum. A cadence-lock check is not coded: step cadence is not stored with a session. The window stays 5 readings (in seconds only after the validation day, C5).*

*Phase (c) (December 2026, package D6a, decision P45, evidence low, our choice): the result of a 30-15 test on the iPhone shows the highest sustained heart rate of the test (`SessionSummary.sustainedMaxHeartRate`, the value `PlayerProfile` learns from) and one sentence on what the zones do with it, picked by `IFTMaxHeartRateNote.make` in AppCore and computed when the result is shown (nothing stored, analysis version unchanged). Four cases: the source is Automatic or Highest measured and the test is the profile's maximum (the zones use it; the sentence does not say "from now on", because the result can be opened months later); an earlier session of the last 12 months was higher (the maximum stays at that value); Automatic and the test is not above the age estimate (the zones keep the estimate); the age estimate or a custom number is chosen (the zones keep it, with where to change it). The app cannot tell a run to exhaustion from an early stop (it stores the last completed stage, not why the test ended), so every sentence says the value is a measured maximum only if the player ran until they could not keep up; a test without a completed stage gets no sentence. A caution says the value can be a few beats under the true maximum [30-15 peak 3.9 bpm below treadmill, Cheng 2025, 20 university players, pilot; Yo-Yo IR1 187 ± 2 against 189 ± 2, Krustrup 2003, n = 17, abstract only; none of these are amateur footballers] and, for the wrist sensor, that one reading at full effort can be wrong (the same limit as `LoadStrings.sensorOptical`). Settings, Heart rate, carries one line under the existing note about two sessions: one session is enough when it is a 30-15 test or was recorded with a chest strap (phase b), and a 30-15 test gives a measured maximum only after a run to exhaustion. The watch's result screen shows none of this: the sentence depends on the phone's setting and profile. Not a medical test, no claim of validation.*

**Proposed algorithm** [Inferred design; numbers sourced as marked]

1. Prior: `HRmax_prior = 208 − 0.7·age` (keep Tanaka for continuity). Show "± 11 bpm" while unconfirmed [Nes 2013 SEE].
2. Session candidate:
   - Strap: max of 5-s rolling means.
   - Optical: max value held over ≥ 3 consecutive samples (about 15 s).
   - Only from matches, 30-15 IFT stages ≥ 80 % of the player's VIFT, or sessions with ≥ 2 sprints.
3. Accept a candidate if it passes the artefact checks (§2.4) and either:
   - (a) a strap or a 30-15 IFT produced it, or
   - (b) another session within the last 90 days produced a candidate within 4 bpm of it.
4. Reject candidates above `HRmax_prior + 3·SEE` (about +32 bpm) unless confirmed by a strap test.
5. `HRmax = max(accepted candidates in the last 12 months)` if that is ≥ `HRmax_prior − 5`. Otherwise use `HRmax_prior` with the label "not reached yet". Amateurs may never hit their true max in easy sessions.
6. Never lower HRmax because of easy sessions. Expire it only through the 12-month window.

**Minimum data:** the prior from day one (labelled). "Measured" needs 1 strap test or 2 confirming sessions.

**What the player sees**

"Max heart rate: 191 bpm (measured with your chest strap in the 30-15 test, 12 Oct). The age formula would say 186."

**Evidence:** age-formula error: High. Confirmation and expiry rules: [Inferred].

**Pitfalls:** beta-blockers and other medication; optical spikes; a strap without gel at the start of a session (high readings).

---

### 2.6 Sprints

**Today [Code]**

- `MovementAnalyzer`: a sprint is a run of contiguous 1-s segments ≥ the sprint threshold (25.2 km/h, or 0.85 × top speed in personal mode).
- `sprintMinDuration` defaults to 1 s, so **one fix is enough**.
- The track filter only drops implied speeds above 12 m/s (43.2 km/h) and accuracy worse than 20 m.

*Phase (a): a sprint now needs at least 2 consecutive 1-s segments (minimum duration 2 s). Segments from fixes reported worse than 10 m, or whose speed rises from or falls to a neighbouring segment by more than 6 m/s per second, never count. A sprint's peak is its 2-s value. Personal 0.80 × MSS thresholds, the entry-speed rule and merging are still open.*

*Analysis version 11 (2026-12-10): metres in the sprint band skip segments the sprint gates reject (see §2.7). Version 12 (2026-12-11): the high-speed band skips them too, so stored standard and personal HSR and sprint metres can drop for sessions with jumped or inaccurate fixes; every session is recomputed once. Version 13 (2026-12-12): a heart-rate sample outside 25–250 bpm (`HeartRateProfile.validBpm`) is ignored by every heart-rate figure (average, maximum, zones, time above 85 % and 90 %, gaps, profile), the same rule the compact codec of the backup and the watch transfer applies, so a session gives the same summary before a backup and after a restore; stored summaries with such readings change, every session is recomputed once. Version 14 (2026-12-12): the same rule applies to the heart rate of steady runs, of the submax test phases and to the heart-rate chart of the session detail, which read the raw samples before; stored steady runs and submax results of such sessions change, every session is recomputed once. Version 15 (2026-12-20): the stored load is effort × the whole recorded session (LOAD.md §3.1, IMPLEMENTED_LOAD.md). Version 16 (2026-12-20): the stored sustained maximum heart rate of a wrist recording skips windows with a jump of more than 25 bpm between neighbouring readings, so it can drop for sessions with such artefacts; every session is recomputed once. Version 17 (2026-12-20): the stored pitch zones (`pitchZonesVisited`) count a fix as on the pitch up to 4 m outside the lines (`PitchFinder.edgeToleranceMeters`), not 5 % of the length and the width; a zone near the 30-second line (`Achievements.zoneSeconds`) can flip, every session is recomputed once.*

*Analysis version 7 (2026-11-29): a fix that jumps out and back (sideways, or far enough backwards) made two fast segments, so one jumped fix could still make a sprint, a 2-s top speed and an acceleration (in a sweep of single 3–12 m jumps at 0–21 km/h: 394 of 840 cases). Such a fix is now dropped before any metric (`MovementAnalyzer.withoutSpikes`): both its segments are faster than the straight line from the fix before to the fix after, and it lies further off that line than a 6 m/s² bend allows (3 m at 1 Hz). The live distance on the watch still counts it. In the same version a heart-rate reading holds at most to the end of its half or pause (before, the last reading before half-time added up to 30 s of break to the zones and to the time above 85 % and 90 %).*

**Weaknesses**

- A single jumped fix creates a "sprint".
- Real amateur sprints are short (seconds), and 1 Hz under-reads their peak [Jennings 2010; Rampinini 2015], so true sprints get missed while artefacts get counted.
- No consensus definition exists [Sweeting 2017; Gualtieri 2023].
- Amateur reference: sprint distance > 25.2 km/h was 148 ± 111 m per match (10 Hz) [Miguel 2022 (project docs)]. That is not comparable with 1 Hz.

**Proposed algorithm** [Inferred rules; thresholds sourced]

- Personal sprint: ≥ 2 consecutive 1-s segments with speed ≥ `0.80·MSS` [Silva 2024; Gualtieri 2023].
- Also count the "standard sprint" (≥ 25.2 km/h, ≥ 2 s) for comparison.
- Gates on every fix in the event:
  - `horizontalAccuracy ≤ 10 m`
  - peak segment ≤ `1.08·MSS` (a new personal best needs confirmation, §2.9)
  - entry: speed in the 3 s before the event at least 2 m/s lower than the event peak (it really accelerated, not a jump)
- Merge events less than 3 s apart.
- Store count, distance and peak 2-s speed per event.

**Minimum data:** show per-session counts always, labelled "watch GPS". Per-90 rates appear only after ≥ 270 match minutes (§2.10).

**What the player sees**

"5 sprints today (above 22.4 km/h = 80 % of your top speed, at least 2 s). Watch GPS misses some very short bursts."

**Evidence:** relative sprint thresholds are used in research [pro]: Moderate. The 1 Hz gating rules: [Inferred], Low.

**Pitfalls**

- Counts at 1 Hz are not comparable to vest data or to other devices.
- Changing MSS changes the threshold, so store the threshold per session.
- Never relate sprint counts to injury risk.

---

### 2.7 High-speed running (HSR)

**Today [Code]**

`highSpeedMeters` = metres in the "hsr" plus "sprint" bands. That is ≥ 19.8 km/h, or ≥ 0.65 × top speed in personal mode.

**Weaknesses**

- At 1 Hz, HSR is under-read [Rampinini 2015 (even at 5 Hz the error is 7.5–23.2 %); Jennings 2010].
- Match-to-match CV is about 16–30 % even in pros [Gregson 2010], so the current per-match number invites over-interpretation.
- References: amateurs 503 ± 198 m at 19.8–25.2 km/h plus 148 ± 111 m above 25.2 (10 Hz) [Miguel 2022 (project docs)]; pros 618–1,001 m HSR [Gualtieri 2023].

**Proposed algorithm**

- Two values per session:
  - `HSR_personal` = metres ≥ MAS_est (§2.3)
  - `HSR_standard` = metres ≥ 19.8 km/h
- Both as metres and m/min of played time.
- Compute from fixes with accuracy ≤ 10 m. Report the excluded share; hide the value if > 25 % excluded [Inferred].
  - As built (analysis version 12): a segment the sprint gates reject (accuracy > 10 m, or a speed that jumps from or falls to a touching neighbour by more than 6 m/s²) is counted at its slower touching neighbour's speed and always below the lower edge of the high-speed band (so never in HSR or sprint), so one jumped or inaccurate fix cannot add metres to HSR or sprint distance (`MovementAnalyzer.summarize`, `zoneSpeed`). Total distance still counts it. The share of the active time covered by usable fixes (`SessionSummary.gpsShare`) is shown on the session screen as the GPS quality: "good" from `SeasonCalculator.minimumGPSShare` (75 %, the same line the season uses), else "weak", with a "Why?" line (`GPSQuality.swift`; the split is the season's own, not a new score). The first-run page of the phone says how to wear the watch (firmly, close to the wrist bone, always the same arm; evidence low to moderate, topic 01).
- Trend rule [Inferred, Hopkins 2017 2×-noise rule]:
  - Compare the rolling mean of the last 4 matches with the previous 4.
  - Default within-player CV is 30 % (the top of Gregson's 16–30 % range), replaced by the player's own CV after ≥ 6 matches.
  - Real change only if |Δ%| > 2·CV·√(2/4) ≈ 42 % with the default CV. The default only shows before 6 matches and no verdict is given before 8, so in practice it sets the threshold text of a young season.
  - Dec 2026 research note (topic 01, confidence low to medium; sources Coutts & Duffield 2010, 1 Hz CV 11–32 % at high speed, and Rampinini 2015 there): a default CV of 20 % is optimistic for watches; 25–30 % is suggested until the player has their own. The note gives only that range, so the code takes 30 % as our cautious choice (decision C3) until the validation day gives a measured value. It was 20 % for high-speed running before; sprint counts already used 30 %.

**Minimum data:** per-match values always. Trend after 8 matches with ≥ 30 played minutes each.

**What the player sees**

"Fast running: 380 m above 16 km/h (your personal zone), within your normal range for the last 4 matches (330–450 m)."

**Evidence:** High that single-match HSR is noisy. Personal threshold: Moderate. Trend rule: [Inferred].

**Pitfalls:** position, tactics and score line strongly change HSR (§2.10). Don't call low HSR "unfit".

---

### 2.8 Accelerations (and decelerations)

**Today [Code]**

`AccelerationAnalyzer`: 5-s running median of 1-s speeds. An event is a run of 1-s speed changes ≥ 2 m/s² whose new speed holds for the next second. 5 s at each chain end are skipped. Threshold rationale in `docs/research/ACCELERATIONS.md`.

**Weaknesses**

- With one fix per second the Nyquist limit is 0.5 Hz. The 5-s median smooths further.
- What the algorithm detects is a *sustained speed gain over several seconds*, not an acceleration in the sense of 10 Hz literature:
  - Harper 2019: high > 2.5 m/s², very high > 3.5 m/s². Decelerations are more frequent than accelerations in most team sports. Counts are sensitive to the minimum effort duration (even 0.1 s matters).
  - Sweeting 2017: 2.78 m/s² is arbitrary.
- No smartwatch validation exists (project docs, `ACCELERATIONS.md`, confirmed by my search). Decelerations are measured worse than accelerations at low sampling rates (project docs).

**Proposed algorithm** [Inferred, Low]

- Rename to **"speed bursts"** and define the event by *speed gain*, which 1 Hz can resolve, not by acceleration rate:
  - Start: speed below 0.5·MSS.
  - Within ≤ 3 s, the 1-s speed rises by ≥ 2.5 m/s (9 km/h) and reaches ≥ 0.6·MSS.
  - The new speed holds for the next second.
- Use raw 1-s speeds with a 3-s median (radius 1), not 5-s, so short real bursts survive. The accuracy gate (≤ 10 m) replaces the heavier smoothing.
- Remove decelerations from the user-facing summary and the card. Keep them internal.
- Never compare burst counts with published acceleration counts.

**Minimum data:** per session. Own-history comparisons after ≥ 5 sessions of the same kind (match vs training).

**What the player sees**

"14 speed bursts (quick speed-ups of 9+ km/h). Compare with your own matches; GPS vests count differently."

**Evidence:** Low. Honest naming is the main improvement.

**Pitfalls:** the count depends on smoothing and threshold, so version the definition. Not an injury or load metric.

---

### 2.9 Top speed and personal MSS

**Today [Code]**

- `MovementSummary.topSpeed` = max **single** 1-s segment speed. `sustainedTopSpeed` = max over adjacent segment pairs of min(speed), that is a 2-s value.
- `PlayerProfile` (zones) uses `sustainedTopSpeed` (all-time max).
- **`SeasonCalculator.summary`, `PlayerRatingCalculator` (card "speed") and `SharedWeekStats` (league) use the unfiltered single-segment `topSpeed`.** A 1-s GPS jump up to 43 km/h can set "speed 99" and win the league's top-speed metric.

*Phase (a): season, card, league, records, achievements and the session screens now all use the 2-s value (`SessionSummary.robustTopSpeed`), and the profile top speed comes from the last 12 months. MSS as the 2nd-highest or 95th percentile is still open.*

**Weaknesses**

- The inconsistency above.
- 1 Hz under-reads true peak speed in short sprints and over-reads on jumps.
- The all-time max ratchets.
- I found no Apple Watch validation of peak speed (search 2026-11-29). Dec 2026: an Apple Watch Series 4 validation exists for distance only [Gilgen-Ammann 2020], and a 1 Hz Garmin wrist watch showed an instantaneous-speed error of about 0.5 m/s against a geodetic reference [Gløersen 2018] (skiers, not football; medium confidence for newer Apple Watches).
- References (10–20 Hz): amateur match peak about 28–29 km/h, pros about 31 km/h, top-division season peak 32.9 ± 1.4 km/h (project docs, `PLAYER_CARD.md`; partly from abstracts only).

**Proposed algorithm** [Inferred]

- Session top speed = `sustainedTopSpeed` (2-s), using only fixes with accuracy ≤ 10 m and an entry acceleration ≤ 6 m/s² between consecutive 1-s speeds (physically plausible).
- Use this one value everywhere: summary, season, card, league.
- Personal MSS = **2nd-highest** session top speed in the last 12 months. With ≥ 10 sessions, use the 95th percentile of session top speeds.
- A new best counts once it is seen twice within 2 % or set in a guided sprint.
- Optional guided sprint: 2 × flying 40 m all-out on a straight line, with a 20 m run-in. Gualtieri 2023 recommends an all-out 30–40 m sprint test. At 1 Hz it still under-reads, but the conditions are standardised.

**Minimum data:** session value always. MSS for zones after ≥ 5 good-GPS sessions or 1 guided sprint.

**What the player sees**

"Top speed this season: 29.4 km/h (held for 2 s; watch GPS reads short sprints a little low)."

**Evidence:** Moderate (methods). Absolute accuracy unknown.

**Pitfalls:** downhill pitches, GPS multipath near stands. Comparing top speed between devices.

---

### 2.10 Per-90 season statistics

**Today [Code]**

- `SeasonCalculator.per90`: qualifying matches only (`qualifyingMatches`: ≥ 30 min, GPS, not imported); `nil` below 90 minutes of them. No fallback to trainings (see §8 row 2.10).
- Minutes = the recorded active minutes (`activeSeconds`, `playedMinutes`); the diary's `minutesPlayed` is only the displayed figure.
- Distance, HSR and sprints come from `SessionReport`, built from **all** recorded locations, not only the played intervals.
- Trend: against the previous season on the same basis, otherwise first half vs second half of the season.

*Phase (a): weakness 1 is fixed. The session report counts only what lies inside the active intervals, and per-90 divides by the recorded active minutes (`SeasonCalculator.playedMinutes`); the diary's minutes stay the displayed minutes played. The league's per-90 values and its minutes threshold use matches only (weakness 3; the season's earlier fallback to all sessions under 90 match minutes is gone, per-90 is `nil` instead).*

**Weaknesses**

1. **Numerator/denominator mismatch** [Code, Inferred impact; verify on real recordings]. If the recording includes half-time or warm-up, distance is inflated against played minutes. If the player sat on the bench while recording but entered fewer minutes played, rates are inflated too.
2. **Short stints inflate per-minute rates.**
   - Substitutes ran more high-speed distance per minute than starters (elite youth, |d| 0.35–1.34) [Biol Sport 2023, substitutes].
   - Substitutes ran 28–48 % more sprinting/HSR per minute than starters at men's World Cups (ResearchGate abstract, journal not verified).
   - Running per minute declines across a match [Mohr 2003].
   - Scaling a 20-min stint to 90 min overstates what the player sustains [Inferred].
3. **Mixing trainings into per-90** when match minutes are under 90 changes the meaning entirely.
4. **No uncertainty.** With HSR CV 16–30 % per match [Gregson 2010], a 3-match per-90 HSR has an SE of about 10–17 % [Inferred: CV/√3].
5. **Context.** Match status, opposition, location and congestion are reviewed as influences on match running [Trewin 2017]; a later study cites it as finding mostly trivial effects of match status (secondary). Location affected amateur HSR and sprint in Miguel 2022 (project docs).

**Proposed algorithm**

- Per-90 from **matches only**. With fewer than 90 match minutes, show "no match data yet" instead of switching basis. Training gets its own per-hour figures.
- Use **played intervals only** for both numerator and denominator (exclude half-time and warm-up; the period structure already exists in `SessionRecord.intervals`). If the diary's minutes played is below the recorded played time, prefer the recorded intervals and ask the player to mark the substitution moment [Inferred].
- Exclude appearances under 30 played minutes. This matches the existing `LiteratureBenchmarks.minMatchMinutes` [Inferred].
- Pooled rate: Σ metric / Σ minutes × 90 over qualifying appearances.
- Uncertainty: with n ≥ 2 appearances, show `± 1.96·SD_between-matches/√n` (per-90 per match, minutes-weighted). Until n ≥ 5, show the value as a range [Inferred].
- Report distance also as m/min. The literature uses it, for example Miguel 2022, where position means run from 96.5 (central defender) to 112.7 m/min (central midfielder).
- Context tags per match (home/away, result, user-rated opponent strength, temperature): **display, don't adjust**. The effects are not established for amateurs.

**What the player sees**

"Per 90 minutes (7 matches, 560 min played): 10.2 km (±0.4), fast running 410 m, 6 sprints. Matches under 30 min are left out."

**Evidence:** sub inflation and HSR variability: High [pro / youth]. Exact cut-offs: [Inferred].

**Pitfalls:** small-sided or 7-a-side games are not comparable with 11-a-side. Store the format and pool only the same format.

---

### 2.11 Player rating card (1–99)

**Today [Code]**

- Six attributes (speed, sprints/90, HSR/90, bursts/90, km/90, sessions per week), each mapped by piecewise-linear anchors where about 72 = typical amateur match value and the high 90s = pro.
- Overall = position-weighted mean, needs ≥ 4 attributes. Regularity weighs 0.20 for every position. Provisional under 270 min. No overall for goalkeepers.

**What the literature offers**

- **There is no validated composite physical rating from match tracking data.** I searched for player physical indices and found none validated for amateurs.
- The closest published method is the **Total Score of Athleticism**: z-score per test against the team (`z = (x − team mean)/team SD`), averaged into one score. It can be shown as T-scores (`T = 50 + 10z`) for readability [Turner 2019].
- That is a transparent convention for *test batteries*, not a validated predictor.
- For team sports, Hopkins suggests 0.2 × between-athlete SD as the default smallest worthwhile difference [Hopkins 2004].

**Weaknesses of today's card**

- Anchors combine 10–20 Hz literature with 1 Hz data, so HSR, sprint and speed scores are systematically deflated. `PLAYER_CARD.md` admits this.
- Sprint anchors are inferred from distance divided by 15 m. Burst anchors come from demo data.
- Position weights and the 20 % regularity weight are app choices. Regularity is behaviour, not physical capacity.
- Match outputs mix capacity with role and tactics.
- The speed attribute uses the spike-prone single-segment top speed (§2.9).

**Proposed algorithm**

*A. Attributes split into capacity (tests) and output (matches)*

| Attribute | Source | Reference for z | Evidence for reference |
|---|---|---|---|
| Endurance capacity | VIFT (30-15 IFT) | **None for amateurs found.** Show raw km/h plus personal trend; score only against the community distribution once ≥ 50 tested players exist [Inferred] | – |
| Speed capacity | robust MSS (§2.9) | Amateur match peak 29.1 ± 2.1 km/h (JASC summary; 10+ Hz, project docs). 1 Hz offset unknown, so label it | Low |
| Work rate | m/min of played time (per-90 display) | Miguel 2022 position means and SDs, for example central midfielder 112.7 ± 7.5 and central defender 96.5 ± 5.2 m/min (10 Hz). Distance at 1 Hz is closer to 10 Hz than HSR is (−5.7 % on a circuit [Jennings 2010]) | Moderate (one team, n = 20) |
| Fast running | HSR_standard per 90 | Miguel 2022: 503 ± 198 m (19.8–25.2) + 148 ± 111 m (> 25.2). **Not device-matched**: use the community percentile when N ≥ 50 per position, otherwise show raw only | Low |
| Sprints | standard sprints per 90 | Amateur sprint counts exist, from 10 Hz vests: 2–16 per match above 25.2 km/h by position (Greek amateur league, 18 players) [Michailidis 2024]; 12.1 ± 8.0 in recreational 9-a-side (n = 102) [Everard 2026]. They are not comparable with a 1 Hz watch. Community percentile only | – |
| Bursts | speed bursts per 90 | App-specific. Community percentile only | – |

*B. Score*

`T = clamp(50 + 10·z_shrunk, 1, 99)`, where z is against the stated reference [Turner 2019 convention]. 50 then means "average for the reference group at your position", and 10 points = 1 SD.

If the product owner wants the familiar "70s for a decent amateur" look, a cosmetic linear map (for example `60 + 13z`) can be applied on top. It must say what it is, because it carries no extra information [Inferred].

*C. Small-sample shrinkage* (empirical Bayes) [Efron & Morris 1975; adaptation Inferred]

- `z_shrunk = (1 − B)·z_obs`, with `B = (σ_w²/n) / (σ_w²/n + σ_b²)`:
  - `σ_w` = within-player match-to-match SD
  - `σ_b` = between-player SD of the reference
  - `n` = qualifying matches
- Defaults:
  - HSR: σ_w = 20 % of the mean [Gregson 2010 range], σ_b = 39 % (Miguel 503 ± 198). B = 0.21 at n = 1, 0.08 at n = 3.
  - Distance: σ_w about 4 % [Inferred; the figure 3.6 % earlier attributed to a maximal-mean study of sub-elite players is not in that study's abstract (Lord 2020: sprint distance CV 36–44 %, maximal mean speed CV 4.9–7.0 %), so the source of about 4 % is unverified], σ_b = 9.4 % (Miguel 10,265 ± 963 m). B = 0.15 at n = 1.
- Replace σ_w with the player's own value after ≥ 6 matches.
- Show "provisional" until n ≥ 3 matches *and* the T-score's 68 % band (±10·SE/σ_ref) is ≤ ±5.

*D. Overall*

- Plain mean of the available **physical** T-scores (equal weights, as the TSA does).
- Regularity moves out of the overall and becomes a separate badge or streak.
- Position weighting is dropped. It isn't evidence-based, and position is already handled by position-specific references.
- Needs ≥ 3 physical attributes, at least one of them a capacity (VIFT or MSS).
- No overall for goalkeepers (keep that rule).

**What the player sees**

"Work rate 57: about 0.7 SD above the average amateur central midfielder in the reference study (Portugal, 10 Hz GPS), based on 6 matches. Fast running and sprints are compared with Football Buddy players using watches."

**Evidence and confidence**

- No validated composite exists. The proposal is transparent and statistically standard, not validated: Low–Moderate.
- Reference distributions: one amateur team, so thin.

**Pitfalls**

- A rating invites over-reading. Keep the "not a scouting grade" text.
- Community references drift as the user base changes. Version them.
- No health or injury interpretation.

**Dec 2026 update (package B7b, decisions C16, P37, Q3; details in `docs/research/PLAYER_CARD.md`, "Revision B7b")**

- The card is built from the T-score design above, not from the anchors under "Today". The card compares only matches of at least 60 played minutes that are 11 a side and not veterans matches (the 60 minutes are the research's estimate; the player's own sums stay from 30). Goalkeepers get values without T-score, band or overall.
- Fast running and sprints are shown as metres with a band (below both averages, between them, above both) against the averages of Miguel 2022 and Tojo 2023 (halves doubled), not as a T-score: their distribution is strongly skewed. Edges and words are our choice.
- The default sprint within-player spread of the card is 40 % (Lord 2020, sprint distance CV 36–44 %, abstract only); computed when the card is shown, so no analysis version.
- Overall = mean of three dimensions with equal weight (stamina, top speed, fast running with sprints); a band counts as -1, 0 or +1 SD (our choice). Not validated.

---

### 2.12 Competition comparison score

**Today [Code]**

- `LeagueComparison`: last 4 weeks of `SharedWeekStats`, built from **all sessions** (training plus matches).
- Ranked when ≥ 180 min. Compared within the same position if ≥ 3 ranked players share it, otherwise against everyone.
- Each metric becomes a percentile among peers (ties count half). Score = weighted mean percentile (equal weights). Top speed = max of the single-segment top speed.

**Weaknesses**

- With 3–10 peers, each peer moves a percentile by 10–33 points. Percentiles discard the size of differences.
- Training minutes dilute per-90. A player who records easy trainings is ranked down [Code, Inferred].
- Pooling positions without adjustment is unfair. Amateur central defenders ran about 60 m above 25.2 km/h per match against about 299 m for forwards [Miguel 2022 (project docs)].
- The top speed is spike-prone (§2.9). Four weeks often hold only 2–4 matches, against HSR noise of 16–30 % per match.

**Proposed algorithm** [statistics standard; application Inferred]

1. Data: **matches only**, played intervals only, appearances ≥ 30 min. Window 6 weeks (configurable), so most players have ≥ 3 matches. Training can be a separate "training table".
2. Eligibility: ≥ 180 match minutes in the window (keep 180, now matches only).
3. Metrics (standard bands, for cross-player fairness): m/min, HSR_standard/90, standard sprints/90, robust top speed, bursts/90.
4. Position adjustment: divide each player's value by the reference mean for their position before pooling. m/min uses Miguel 2022 positions. HSR and sprint use Miguel's position split where available, otherwise the group's own position medians when ≥ 3 per position. Skip the adjustment when ≥ 5 same-position peers exist and compare within the position.
5. Standardise robustly within the group: `z = (x − median)/(1.4826·MAD)`. With fewer than 5 ranked players, use the SD.
6. Shrink each z by minutes, as in §2.11C, with n = minutes/90.
7. Score = `50 + 10·mean(z_shrunk)` over metrics, clamped to 1–99. Rank by score.
8. **Ties:** players whose scores differ by < 3 points share a rank, shown as "level". That is about 0.3 SD, above Hopkins' 0.2 SD smallest difference [Hopkins 2004; threshold Inferred].
9. Improvement hint: the metric where +0.5 SD would move the player past the next one up, phrased as a concrete amount ("+0.6 km per 90").

**Minimum data:** ≥ 4 ranked players for a table. Fewer than that: show the player's own values only.

**What the player sees**

"Level 2nd with Tom among 8 players in Sunday League (matches, last 6 weeks). Your distance per 90 is clearly above the group (+0.9 SD); sprints are about average."

**Evidence:** Low–Moderate. Robust z and shrinkage are standard statistics. The thresholds are design choices.

**Pitfalls**

- Opt-in groups are self-selected.
- Devices differ (strap or no strap doesn't matter here, but GPS hardware does).
- Avoid wording that implies health or fitness status. The current code comment already states this.

---

## 3. Code-level issues found (worth fixing regardless of the above)

*Phase (a), 29 Nov 2026: #1, #2, #3, #5 and #6 are fixed (see the notes in 2.5, 2.6, 2.9 and 2.10). #4, #7 and #8 are open.*

| # | Where [Code] | Issue | Suggested fix |
|---|---|---|---|
| 1 | `Season.swift` `topSpeed: inSeason.map(\.topSpeed).max()`; `PlayerRating.rating(summaries:)`; `Community.swift` `SharedWeekStats.from` | These use the single 1-s segment `topSpeed`, not `sustainedTopSpeed`. A GPS jump (filter allows up to 43.2 km/h) can set the season best, card speed and league top speed. | Use the robust 2-s value everywhere (§2.9). |
| 2 | `SessionReport` built from all `record.locations`; `SeasonCalculator.minutes(of:)` uses diary minutes | Per-90 numerator may include half-time or warm-up while the denominator is minutes played. | Restrict match metrics to played intervals (§2.10). Verify on real recordings first. |
| 3 | `LeagueComparison` / `SharedWeekStats` | Per-90 mixes training and matches. | Matches only (§2.12). |
| 4 | `FitnessTestTrend` | Two-point comparison and a 3.5 % threshold below the noise of a difference. | Pace-corrected HR@11, robust trend, 4.5 % / 3 % thresholds (§2.1). |
| 5 | `SprintRule.minDuration = 1` | One fix makes a sprint. | ≥ 2 s plus gates (§2.6). |
| 6 | `PlayerProfile.maxHeartRate` / `topSpeedKmh` | All-time max ratchets. One artefact is permanent. | 12-month window plus confirmation (§2.5, §2.9). |
| 7 | `ZoneScale.personalSpeedShares` | Shares have no literature basis. | MAS/MSS-based personal zones (§2.3). |
| 8 | `TrainingStatus` fitness ±3 bpm with ≥ 2 values | Uncalibrated noise. | Player-specific noise rule (§2.2). |

---

## 4. Suggested implementation order (value against effort) [Inferred]

1. Fix the top-speed inconsistency (#1) and the sprint minimum duration (#5): small change, removes visible artefacts.
2. Per-90 on played match intervals; league on matches only (#2, #3).
3. Submax test scoring: pace correction, thresholds, robust trend (#4).
4. Robust MSS and HRmax (#6). These are prerequisites for personal zones.
5. Personal speed zones from VIFT and MSS (§2.3), keeping standard bands in parallel.
6. HR-at-speed Tier A (steady segments), replacing the whole-session regression.
7. Rating: T-scores plus shrinkage. Regularity out of the overall.
8. Rename accelerations to speed bursts.

What players get from steps 1–3 is mostly *fewer wrong statements*. Steps 4–7 add the individualised parts the product owner asked for.

---

## 5. What the evidence does not support (do not claim)

- That watch HSR, sprints or accelerations equal GPS-vest or pro statistics. They don't: different sampling, smoothing and thresholds.
- Any injury prediction from these metrics. A rising HRex or falling HSR is not a risk alarm.
- A validated "overall rating". None exists. The card is a transparent summary.
- An amateur VIFT norm. Not found. (Amateur sprint counts exist from 10 Hz vests, see §5: 2–16 per match [Michailidis 2024], 12.1 ± 8.0 [Everard 2026]; not comparable with a watch.)
- Apple Watch accuracy for peak speed or sprints. Not studied as far as I could find.

---

## 6. Sources

Opened or found via an indexed record in this session (title, authors, year, journal, DOI/URL). "(project docs)" = verified in an earlier research pass and not reopened now.

1. Buchheit M. 2014. Monitoring training status with HR measures: do all roads lead to Rome? *Front Physiol* 5:73. https://doi.org/10.3389/fphys.2014.00073. Table 1 read in full text on PMC3936188: HRex TE ≈ 3 % (later meta-analysis: 1.6 points of HRmax, see source 43), signal-to-noise ratio 1.6, SWC ≈ −1 %; HRR TE ≈ 25 % (HRR60) to 35 %, SWC ≈ +7 %; 3–4 min to steady state; last 30–60 s averaged.
2. Altmann S, Neumann R, Härtel S, Woll A, Buchheit M. Using submaximal exercise heart rate for monitoring cardiorespiratory fitness changes in professional soccer players: a replication study. *Int J Sports Physiol Perform* 2021;16(8):1096–1102. https://doi.org/10.1123/ijspp.2020-0554 (abstract). Summary page: https://martin-buchheit.net/2020/08/20/using-submaximal-exercise-heart-rate-for-monitoring-cardiorespiratory-fitness-changes-in-professional-soccer-players-a-replication-study/. 97 pros (1st, 2nd and 4th division), 225 comparisons; optimal threshold 4.5 % for HR at 12 km/h; agreement with the lactate-based fitness change only 60–78 %.
3. Lamberts RP, Lambert MI. 2009. Day-to-day variation in heart rate at different levels of submaximal exertion: implications for monitoring training. *J Strength Cond Res* 23(3):1005–1010. https://doi.org/10.1519/JSC.0b013e3181a2dcdc
4. Vesterinen V, Hokka L, Hynynen E, Mikkola J, Häkkinen K, Nummela A. 2014. Heart rate–running speed index may be an efficient method of monitoring endurance training adaptation. *J Strength Cond Res* 28(4):902–908. https://doi.org/10.1519/JSC.0000000000000349. The r = 0.43–0.61 figure is as reported by the same group in a later paper (secondary).
5. Lacome M, Simpson B, Broad N, Buchheit M. 2018. Monitoring players' readiness using predicted heart-rate responses to soccer drills. *Int J Sports Physiol Perform* 13(10):1273–1280. https://doi.org/10.1123/ijspp.2018-0026 (abstract-level details).
6. Buchheit M, Simpson MB, Al Haddad H, Bourdon PC, Mendez-Villanueva A. 2012. Monitoring changes in physical performance with heart rate measures in young soccer players. *Eur J Appl Physiol* 112:711–723. https://link.springer.com/article/10.1007/s00421-011-2014-0
7. Shushan T, Lovell R, McLaren SJ, Buchheit M. Environmental associations with heart-rate responses during field-based submaximal fitness testing in female football players: an exploratory multi-centre study. *Science and Medicine in Football* 2026:1–9. https://doi.org/10.1080/24733938.2026.2747385. Abstract-level: +1.0 point of HRmax per 10 °C wet-bulb temperature (90 % CI 0.1–1.9), residual SD 2.0 points; 84 female players, 971 measurements.
8. Shushan T, et al. 2022. Submaximal fitness tests in team sports. *Sports Med* 52(11):2605–2626. https://doi.org/10.1007/s40279-022-01712-0 (project docs).
9. Nes BM, Janszky I, Wisløff U, Støylen A, Karlsen T. 2013. Age-predicted maximal heart rate in healthy subjects: the HUNT Fitness Study. *Scand J Med Sci Sports* 23(6):697–704. PMID 22376273. https://www.semanticscholar.org/paper/f7fa7a5215cde8b3b619cc136292f355e4b7ad43
10. Tanaka H, Monahan KD, Seals DR. 2001. Age-predicted maximal heart rate revisited. *J Am Coll Cardiol* 37(1):153–156. https://doi.org/10.1016/S0735-1097(00)01054-8 (project docs).
11. Karvonen MJ, Kentala E, Mustala O. 1957. The effects of training on heart rate; a longitudinal study. *Ann Med Exp Biol Fenn* 35(3):307–315. PMID 13470504 (content via secondary description).
12. Mohr M, Krustrup P, Bangsbo J. 2003. Match performance of high-standard soccer players with special reference to development of fatigue. *J Sports Sci* 21(7):519–528. https://doi.org/10.1080/0264041031000071182
13. Randers MB, et al. 2010. Activity profile and physiological response to football training for untrained males and females, elderly and youngsters. *Scand J Med Sci Sports* 20(Suppl 1):14–23. https://doi.org/10.1111/j.1600-0838.2010.01069.x (project docs).
14. Stagno KM, Thatcher R, van Someren KA. 2007. A modified TRIMP to quantify the in-season training load of team sport players. *J Sports Sci* 25(6):629–634. https://doi.org/10.1080/02640410600811817
15. Abt G, Lovell R. 2009. The use of individualized speed and intensity thresholds for determining the distance run at high-intensity in professional soccer. *J Sports Sci* 27(9):893–898. https://doi.org/10.1080/02640410902998239
16. Hunter F, Bray J, Towlson C, Smith M, Barrett S, Madden J, Abt G, Lovell R. 2015. Individualisation of time-motion analysis: a method comparison and case report series. *Int J Sports Med* 36(1):41–48. https://doi.org/10.1055/s-0034-1384547
17. Clemente FM, Ramirez-Campillo R, Beato M, Moran J, Kawczynski A, Makar P, Sarmento H, Afonso J. 2023. Arbitrary absolute vs. individualized running speed thresholds in team sports: a scoping review with evidence gap map. *Biol Sport* 40(3):919–943. https://doi.org/10.5114/biolsport.2023.122480
18. Rago V, Brito J, Figueiredo P, Krustrup P, Rebelo A. 2020. Application of individualized speed zones to quantify external training load in professional soccer. *J Hum Kinet* 72:279–289. https://doi.org/10.2478/hukin-2019-0113
19. Silva H, Nakamura F, Loturco I, Ribeiro J, Marcelino R. 2024. Analyzing soccer match sprint distances: a comparison of GPS-based absolute and relative thresholds. *Biol Sport* 41(3):223–230. https://doi.org/10.5114/biolsport.2024.133663
20. Gualtieri A, Rampinini E, Dello Iacono A, Beato M. 2023. High-speed running and sprinting in professional adult soccer: current thresholds definition, match demands and training strategies. A systematic review. *Front Sports Act Living* 5:1116293. https://doi.org/10.3389/fspor.2023.1116293
21. Mendez-Villanueva A, Buchheit M, Simpson B, Bourdon PC. 2013. Match play intensity distribution in youth soccer. *Int J Sports Med* 34(2):101–110. https://doi.org/10.1055/s-0032-1306323
22. Buchheit M. 2010. The 30-15 Intermittent Fitness Test: 10 year review. *Myorobie Journal* 1. https://30-15ift.com/wp-content/uploads/2013/07/buchheit-30-15ift-10-yrs-review-2000-2010.pdf (VIFT 2–5 km/h above vVO2max).
23. Cheng R, Lin W, Song L, Pan J, Wang N, Li X. 2025. Re-examining the reliability and validity of 30-15IFT for VO2max prediction in male collegiate soccer players: a pilot study. *Front Physiol* 16:1668250. https://doi.org/10.3389/fphys.2025.1668250
24. Sweeting AJ, Cormack SJ, Morgan S, Aughey RJ. 2017. When is a sprint a sprint? A review of the analysis of team-sport athlete activity profile. *Front Physiol* 8:432. https://doi.org/10.3389/fphys.2017.00432
25. Harper DJ, Carling C, Kiely J. 2019. High-intensity acceleration and deceleration demands in elite team sports competitive match play: a systematic review and meta-analysis of observational studies. *Sports Med* 49(12):1923–1947. https://doi.org/10.1007/s40279-019-01170-1
26. Jennings D, Cormack S, Coutts AJ, Boyd L, Aughey RJ. 2010. The validity and reliability of GPS units for measuring distance in team sport specific running patterns. *Int J Sports Physiol Perform* 5:328–341. https://opus.lib.uts.edu.au/bitstream/10453/16884/1/2010001370.pdf (circuit figures from the abstract; the "poor for brief efforts" point via citing papers).
27. Varley MC, Fairweather IH, Aughey RJ. 2012. Validity and reliability of GPS for measuring instantaneous velocity during acceleration, deceleration, and constant motion. *J Sports Sci* 30:121–127. https://doi.org/10.1080/02640414.2011.627941
28. Rampinini E, Alberti G, Fiorenza M, Riggio M, Sassi R, Borges TO, Coutts AJ. 2015. Accuracy of GPS devices for measuring high-intensity running in field-based team sports. *Int J Sports Med* 36(1):49–53. https://doi.org/10.1055/s-0034-1385866
29. Gregson W, Drust B, Atkinson G, Di Salvo V. 2010. Match-to-match variability of high-speed activities in premier league soccer. *Int J Sports Med* 31(4):237–242. https://www.researchgate.net/publication/41436251 (CV about 16–30 %).
30. Trewin J, Meylan C, Varley MC, Cronin J. 2017. The influence of situational and environmental factors on match-running in soccer: a systematic review. *Sci Med Football* 1(2):183–194. https://doi.org/10.1080/24733938.2017.1329589
31. Substitute running outputs in elite youth male soccer players: less peak but greater relative running outputs. *Biol Sport* 2023;40(1):241–248. https://doi.org/10.5114/biolsport.2023.112969 (PMC9806762).
32. Running performance of substitutes in the FIFA World Cup after the change in substitution rule: influence of match outcome, playing position and sex. https://www.researchgate.net/publication/380901222 (journal and authors not verified; abstract-level).
33. Miguel M, et al. 2022. External match load in amateur soccer. *Healthcare* 10(4):594. https://doi.org/10.3390/healthcare10040594 (project docs).
34. Turner AN, Jones B, Stewart P, Bishop C, Parmar N, Chavda S, Read P. 2019. Total score of athleticism: holistic athlete profiling to enhance decision-making. *Strength Cond J* 41(6):91–101. https://doi.org/10.1519/SSC.0000000000000506
35. Efron B, Morris C. 1975. Data analysis using Stein's estimator and its generalizations. *J Am Stat Assoc* 70(350):311–319. https://doi.org/10.1080/01621459.1975.10479864
36. Hopkins WG. 2000. Measures of reliability in sports medicine and science. *Sports Med* 30(1):1–15. https://doi.org/10.2165/00007256-200030010-00001
37. Hopkins WG. 2004. How to interpret changes in an athletic performance test. *Sportscience* 8:1–7. https://www.sportsci.org/jour/04/wghtests.htm
38. Heart rate measurement accuracy during intermittent efforts under laboratory conditions: chest straps vs armband. *Appl Sci* 2024;14(24):11872. https://www.mdpi.com/2076-3417/14/24/11872
39. American College of Cardiology press release, 2017: wrist-worn heart rate monitors less accurate than standard chest strap. https://www.acc.org/about-acc/press-releases/2017/03/08/14/02/wrist-worn-heart-rate-monitors-less-accurate-than-standard-chest-strap (secondary).
40. Nikolaidis PT. 2015. Maximal heart rate in soccer players: measured versus age-predicted. *Biomed J* 38:84–89. https://doi.org/10.4103/2319-4170.131397 (PMID 25179696; abstract only). Replaces the earlier ResearchGate citation.
41. Gilgen-Ammann R, Schweizer T, Wyss T. 2020. Accuracy of distance recordings in eight positioning-enabled sport watches: instrument validation study. *JMIR mHealth uHealth* 8(6):e17118. https://pmc.ncbi.nlm.nih.gov/articles/PMC7381051/
42. Gløersen Ø, Kocbach J, Gilgien M. 2018. Tracking performance in endurance racing sports: evaluation of the accuracy offered by three commercial GNSS receivers aimed at the sports market. *Front Physiol* 9:1425. https://pmc.ncbi.nlm.nih.gov/articles/PMC6189485/
43. Shushan T, Lovell R, Buchheit M, Scott TJ, Barrett S, Norris D, McLaren SJ. 2023. Submaximal fitness test in team sports: a systematic review and meta-analysis of exercise heart rate measurement properties. *Sports Med Open* 9:21. https://pmc.ncbi.nlm.nih.gov/articles/PMC10039193/
44. Hopkins WG. 2017. A spreadsheet for monitoring an individual's changes and trend. *Sportscience* 21:5–9. https://www.sportsci.org/2017/wghtrend.htm
45. Buchheit M. 2021. The 30-15 Intermittent Fitness Test: two decades of learnings. *Sport Perform Sci Rep* 148(v1). https://martin-buchheit.net/wp-content/uploads/2021/11/SPSR148_Buchheit.pdf
46. Thron M, Düking P, Ruf L, Härtel S, Woll A, Altmann S. 2024. Assessing anaerobic speed reserve: a systematic review on the validity and reliability of methods to determine maximal aerobic speed and maximal sprinting speed in running-based sports. *PLoS One* 19(1):e0296866. https://pmc.ncbi.nlm.nih.gov/articles/PMC10802961/
47. Egger F, Graf V, Kotecha S, Saleh S, Meyer T. 2025. Physical demands and movement characteristics of veterans football players. *Front Sports Act Living* 7:1602127. https://doi.org/10.3389/fspor.2025.1602127
48. Michailidis Y, Bagkos T, Kaldaras V, Gissis I, Metaxas TI. 2024. The profile of the internal load of amateur soccer players during official matches with formation 1-4-3-3 and relationships with indexes of external load. *Appl Sci* 14(1):258. https://doi.org/10.3390/app14010258
49. Everard E, Carroll P, Doherty S, Harrison M, Krustrup P. 2026. Normative data for physical activity and heart rate metrics of recreational football among the general male population: the Football Cooperative Initiative. *J Strength Cond Res* 40(4):e366–e372. https://pmc.ncbi.nlm.nih.gov/articles/PMC13007903/
50. Lord C, Blazevich AJ, Abbiss CR, Ma'ayah F. 2020. A reduction in match-to-match variability using maximal mean analyses in sub-elite soccer. *Int J Sports Med* 41(5):300–305. https://doi.org/10.1055/a-1073-7851 (abstract only).
51. Póvoas S, Krustrup P, Castagna C. 2020. Estimation of maximal heart rate in recreational football: a field study. *Eur J Appl Physiol* 120(4):925–933. https://doi.org/10.1007/s00421-020-04334-4 (abstract only).

### Searched but not found (gaps)

- Apple Watch, or any smartwatch, validation for peak speed, HSR, sprints or accelerations in team sports. (Distance for Apple Watch Series 4 has been validated, see §0.)
- Amateur norms for VIFT and for sprint counts.
- A validated composite physical rating from tracking data.
- The typical error of predicted-vs-actual HR in Lacome 2018 (full text not machine-readable here).
- Exact per-distance 1 Hz sprint errors in Jennings 2010 (PDF not machine-readable).

---

## 7. Implemented: test scoring, HR at speed, accelerations (branch feature/metrics-fitness-scoring, 2026-11-29)

What is live in the code, and where it departs from the proposals above. [Code] unless marked.

**Submax test (§2.1, issue #4)**, `FitnessTest.swift`
- Stage validity: GPS speed within ±0.7 km/h of target, ≥ 6 heart-rate values in the stage minute, heart-rate SD ≤ 8 bpm (A, error handling).
- Score: least-squares line through the valid stages, read at 11 km/h; slope must be 2–12 bpm per km/h. Otherwise, or with one valid stage, the median slope of the player's earlier tests (from 2 tests), default 5; marked "less precise" (A1–A3).
- Trend: same heart-rate source as the latest test only; tests from the last 12 weeks if they span ≥ 14 days, else the latest against the last test ≥ 14 days before it. Theil–Sen line with ≥ 3 tests over ≥ 28 days, plain difference otherwise (B). The 12-week window is our choice.
- Verdicts: ≤ −4.5 % fitter, −3 to −4.5 % probably fitter, < 3 % no clear change, mirrored for less fit with soft wording. The 4.5 % threshold source was confirmed on 2026-11-29: Altmann S, Neumann R, Härtel S, Woll A, Buchheit M. *Int J Sports Physiol Perform* 2021;16(8):1096–1102, https://doi.org/10.1123/ijspp.2020-0554. The 225 comparisons and 4.5 % come from the authors' summary page (source 2), not re-read in full text.
- Temperature and time-of-day warnings kept (8 °C, 4 h, any compared test against the latest). No temperature correction (A5 not implemented).
- HRR60 shown as information only, with a note; no trend (D, simplified: no strap-only HRR trend).
- VIFT: headline "Running capacity (30-15 IFT)" card, change against the previous IFT in stages and km/h, no verdict (E).
- Not implemented: %HRmax@11 (A4), individual test speeds (C).

**HR at speed from sessions, Tier A (§2.2, issue #8)**, `SteadyRuns.swift`, `TrainingStatus.swift`
- Replaces the whole-session regression (`FitnessAnalyzer` removed; `SessionSummary.heartRateAtReferenceSpeed` replaced by `steadyRuns`).
- Run: 5-s median speed within ±1 km/h of the run's mean, mean 7–13 km/h, ≥ 180 s, ≥ 80 % GPS coverage. Departure: one run per steady stretch, capped at 240 s, so a long jog gives one value at minute 3–4 instead of several with cardiac drift [Inferred].
- Value: mean heart rate over the run's last 60 s (≥ 6 values, SD ≤ 8 bpm), speed = mean speed of the whole run (the brief's choice; §2.2 says the same 60 s, the run is steady either way).
- Excluded: runs starting within 10 min of 2 sprints in 3 min; guided test sessions (they have their own trend).
- Source: inferred from sample spacing, median gap ≤ 2 s = strap, else watch sensor (regular sessions do not store the source) [Inferred]. Sources are never mixed; the strap is used when it has ≥ 3 runs in both windows, else the watch sensor.
- Reference speed: median of the player's first 5 runs, rounded to 0.5 km/h. Slope: Theil–Sen over 12 weeks (pairs ≥ 0.5 km/h apart) instead of Huber, clamped to 2–12, default 5.
- Noise: SD of the converted values over 12 weeks, 5 bpm until 8 runs. Change rule: |Δ| > max(2·s·√(1/n1 + 1/n2), 3 % of HR), ≥ 3 runs in each 28-day window.
- Training status headline and detail use it ("heart rate at 9.5 km/h lower"); Trends card shows the converted points and the sentence, or how to get enough data.
- Not implemented: Tier B.

**Accelerations (§2.8)**, `Accelerations.swift`
- Name kept as "Accelerations" in every language (product owner decision, 2026-11-29); the proposed "speed bursts" rename was dropped.
- Definition: start below 0.5·MSS, gain ≥ 2.5 m/s within ≤ 3 s, reach ≥ 0.6·MSS, still ≥ 0.6·MSS a second later; 3-s median; fixes with accuracy > 10 m left out. MSS = `personalTopSpeedKmh`, 27 km/h until known. Details in `docs/research/ACCELERATIONS.md`.
- Decelerations: mirrored, kept in `SessionSummary.decelerations`, no longer shown.
- Own history: the summary shows the median of the last ≤ 10 sessions of the same kind once there are 5.
- Versioning: `SessionSummary.analysisVersion` = 2; older summaries are recomputed once at launch, so old and new counts never mix.

---

## 8. Implemented: zones, HR, trends, per-90, card, competition (2026-11-29)

Branch `feature/metrics-zones-card`. Constants marked [Inferred] above stay app defaults in code. The MSS of §7's acceleration rule is the calibrated MSS below (27 km/h default until 5 sessions).

| § | Code | What it does now | Differs from the proposal |
|---|---|---|---|
| 2.9 MSS, 2.3 MAS | `PersonalZones.swift` `PersonalSpeeds` | MSS = min(2nd best, P95) of the sessions' 2-s top speeds in the last 365 days (the 2nd best up to about 20 sessions, the P95 after); drives zones from 5 sessions. MAS = VIFT − 2.0 km/h from a 30-15 IFT in the last 84 days; older test → "re-test" text; VIFT < 12 km/h ignored. | "New best seen twice within 2 %" is covered by the 2nd-best rule, not coded separately. No guided 40 m sprint. GPS accuracy and entry-acceleration gates belong to `TrackFilter` (phase A). |
| 2.3 zones | `SpeedThresholds.personal`, `ZoneScale.speed` | Personal: run ≥ 0.8·MAS, HSR ≥ MAS, sprint ≥ 0.8·MSS; sprint = max(0.8·MSS, HSR + clamp(0.3·(MSS − HSR), 0.1, 1.0)) (Z1, 4 Dec 2026). A missing anchor keeps its standard value (19.8 / 25.2). Every session also stores standard metres ≥ 19.8, metres ≥ 25.2, sprints ≥ 25.2 km/h held 2 s, and the thresholds it used. The 0.24/0.47/0.65/0.85 shares are gone. | Zones are not versioned per session: changing a setting still recomputes all sessions (existing reindex); a session analysed earlier keeps the thresholds of its time until then. Its summary stores the anchors it used (`SessionSummary.context`: MSS, MAS, max heart rate; the resting heart rate for reserve zones is always today's), and opening, editing or a resend analyse it with them, so its row, its screen and the records agree when newer sessions move the MSS (2 Dec 2026). The watch's half-time and end screens and its live sprint count use the phone's zone mode, sprint duration and anchors (`WatchSettings.analysis`, `sprintRule`). The live count runs the analysis's own sprint rules (`LiveSprintCounter` over `MovementAnalyzer`: spike removal, accuracy and speed-jump gates, at least 2 segments, minimum duration), one fix behind so a jumped fix can still be rejected; the end-of-session count equals the analysis (#408). The heatmap and the estimated pitch outline use only fixes inside the played intervals, like the zone card (#406). The own CV of the running trends reads only the recent matches that share the zones of the compared ones (#409). An open session keeps the settings it started with: settings that arrive meanwhile (the phone saved an earlier session, a zone setting changed) apply from the next session, and the watch keeps the last settings across launches, so a session recovered from its journal counts sprints as before the app stopped (2 Dec 2026). The watch's live heart-rate zones and its half-time and end screens use the phone's zone mode and resting heart rate, so reserve zones match the phone's (decision H16, 4 Dec 2026; `WatchSettings.heartRateZones`). |
| 2.4 HR | `HeartRateAnalyzer.secondsAtOrAbove`, `SessionSummary.secondsAbove85/90`, `HeartRateZoneMode`, `RestingHeartRateBaseline`, `MaxHeartRateBasis` | Time ≥ 85 % and ≥ 90 % HRmax per session (the 90 % number only with a chest strap or a measured HRmax, else a muted tile with a "Why?"); optional %HRR zones (rest = median of the last 30 days, ≥ 7 mornings, else %HRmax); label "±11 bpm" for the age estimate, a rougher one for the 190 bpm fallback; only the automatic source adds how it leaves the estimate (two sessions of the last 12 months within 3 bpm of each other), because the estimate source never uses a measured value and the automatic one never lowers the estimate (before, every source promised that "a hard match or a test … makes them exact"; card review 2 Dec 2026). | Cadence lock is not coded (no stored cadence); the 25 bpm jump rule is coded for the learned maximum only, not for zone time; zones are not hidden at low coverage (the coverage is shown instead). |
| 2.6–2.7 trends | `RunningTrend.swift` | Per-90 value of each qualifying match (`SeasonCalculator.qualifyingMatches`: ≥ 30 min with a GPS track covering ≥ 75 % of the played time, not imported from another device; decisions O8, O9, 4 Dec 2026); mean of the last 4 against the 4 before; real change only beyond 2·CV·√(2/4). CV default 30 % for both (top of Gregson's range and watch noise, our cautious choice until measured [Inferred]; HSR was 20 % before Dec 2026); from 6 matches the player's own CV, pooled within 4-match windows so a real shift does not inflate it, floored at 10 % [Inferred]. Personal values only when all compared matches used the same personal thresholds (±0.5 km/h), else standard. | – |
| 2.10 per-90 | `Season.swift` `SeasonCalculator.per90`, `qualifyingMatches` | Matches only, appearances ≥ 30 min with a GPS track (a match recorded without distance is left out, not counted as 0 km, and is not a short appearance), GPS covering ≥ 75 % of the played time (`SessionSummary.gpsShare`; §2.7's "hide the value if > 25 % excluded", O8) and not imported from another device (`importedFrom`, O9), while the season totals keep every match, pooled Σ/Σ × 90, standard bands; 95 % margin 1.96·SD/√n (minutes-weighted SD of per-match rates), shown as "±" until 5 appearances; "no per-90 numbers yet" instead of switching to training, naming the rule (90 minutes of matches of at least 30 minutes each, recorded with GPS); left-out short appearances, partly tracked and imported matches are listed. | No training per-hour figures, no match format (7-a-side). Numerator and minutes both come from the recorded played intervals (phase A's `playedMinutes`), also for the 30-min cut. |
| 2.11 card | `PlayerRating.swift`, `CardReferences.swift`, PLAYER_CARD.md | z against Miguel 2022 (position-pooled, per 90) or Gordon (29.1 ± 2.1 km/h), empirical-Bayes shrinkage, T = 50 + 10z clamped to 1–99, card number 72 + 12z, overall = plain mean of scored running attributes, regularity and accelerations shown but not scored, no position weights, provisional < 3 matches or band > ±5 T; the note under the card says which of the two (`PlayerRating.provisionalNote`): below 6 matches a band rests on the default σw, so the note names the match count that settles it ("until 4 matches" for a forward, whose default sprint band is 5.4 after 3 matches) and says "your matches differ a lot" only for the player's own spread. Goalkeepers get their own reference line; the scale note says the card is not a validated rating or a scouting grade. Decided 4 Dec 2026 (PLAYER_CARD.md): a past season's regularity counts its own last 6 weeks (O7); partly tracked (< 75 % GPS) and imported matches stay off the card (O8, O9); until the running season has per-90 numbers the card shows last season with its label (O10, `PlayerRatingCalculator.cardSeason`). | Speed = mean of the matches' 2-s peaks (the reference is a per-match peak, not MSS). Fast running = 19.8–25.2 km/h and sprints = metres > 25.2 km/h (the study's zones; no overlap, no sprint counts exist). VIFT is not on the card. "≥ 1 capacity" became "speed must be scored". |
| 2.12 competition | `LeagueComparison.swift`, `SharedMatchTotals` | Phase A's `matchTotals` now carry only qualifying matches (≥ 30 min; since 4 Dec 2026 also ≥ 75 % GPS and not imported, as the per-90 numbers), standard bands and their best 2-s speed; 6 weeks, ≥ 180 min; same position from 5 ranked players, otherwise everyone with values divided by the position's Miguel mean (distance, HSR) or the group's position median from 3 players (sprints, top speed, accelerations); robust z (median, 1.4826·MAD; mean/SD under 5 players); shrinkage with n = minutes/90; score 50 + 10·mean z (1–99); rank = 1 + players ≥ 3 points ahead ("level"); no table under 4 ranked players. Demo: 6 weeks of matches, 5 ranked, the demo player wins on distance and loses on fast running. | The hint looks for the smallest rise in one metric in 0.5 SD steps up to 2 SD: with five metrics +0.5 SD moves the score by about 1 point, so it rarely passes anyone 3 points ahead. |

**What the player sees** (English base, all six languages in `MetricStrings`, `PlayerCardStrings`,
`CommunityStrings`, `SeasonStrings`):

- Settings › Speed zones › Personal: "Fast running from 16.0 km/h: your aerobic speed, from your 30-15 test on 2 Nov (18.0 km/h minus 2 km/h, about ±1.6 km/h)." "Sprinting from 22.4 km/h: 80 % of your top speed of 28.0 km/h (second best of the last 12 months, held for 2 s)."
- Session: "Personal zones: fast running from 16.0 km/h, sprints from 22.4 km/h." Rows under the zone limits "Above 85 % of max 18:20", "Above 90 % of max 6:05" and "Estimated from your age: zone edges are usually within ±10 bpm, for some players up to ±20 bpm. The estimate rises to your measured maximum once two sessions of the last 12 months measure more, within 3 bpm of each other." (the second sentence with the automatic source only). Dec 2026 research note (topic 02): 10.8 bpm is a SEE (about one standard deviation), not a range; 95 % of people fall within about ±18 to ±23 bpm [Nes 2013; research note 02 sources 33 and 34]. The note now says "usually within ±10, for some players up to ±20 bpm" (`MetricStrings.maxEstimated`, which no longer shows `MaxHeartRateBasis.ageEstimateErrorBpm` = 11).
- Season: "Distance 10.21 km ± 0.40 km" until 5 matches; "Last 4 matches: 410 m per 90 minutes (330–450 m), within your normal range. Changes under 28 % are match-to-match noise."
- Card editor: "Stamina 86 · T-score 61"; "Bursts 32/90", "Regularity 1.3/wk".
- Compare: "2=" in the table, "Place 2 of 5 · level", "Clearly above the group (+0.9 SD)".
- Trends: the "Top speed per session" line leaves out sessions without GPS, and its "Record" line is the personal record of the Records list (before, the MSS of §2.9, which is the second best). The range "Season" starts at the week of 1 July (`Trends.seasonWeeks`), not 40 weeks back.
- Trends and Sessions: the weekly bars (Weekly load, Distance per week) cover the app's Monday–Sunday weeks on every phone (`Trends.chartCalendar`: the phone's own calendar with Monday weeks). Before, a phone whose week starts on Sunday (US) drew each bar and its date label a day early, so a Sunday session sat outside the bar it was counted in.
- Session: the heart-rate chart's axis follows the session's readings (`HeartRateAnalyzer.chartDomain`: 5 bpm either side, rounded out to tens, at least 40 bpm tall, inside 30–230 bpm; app choices), not a fixed 90–200 bpm that cut off a walk at 70 bpm and peaks above 200. Demo screen `summarycharts` opens the session at that chart.
- Session: a match recorded in 3 or 4 periods (the watch allows up to 4) shows every period in a "By period" card, one named bar per period; two periods keep the "1st vs 2nd half" card. Before, periods 3 and 4 were left out.
- Sprints: "8 runs over 25.2 km/h" names the sprint entry the session's analysis used (`SessionAnalysis.thresholds`, from its stored anchors), not the lower edge of the sprint zone. The two differ, by under 0.1 km/h, only when the MSS lies less than about 0.33 km/h above the fast-running entry (the zone keeps 0.1 km/h above it).
- Session Details: a Match / Training choice (not on fitness tests). Saving another kind saves the session again
  (`SessionLibrary.changeKind`), so the season, per-90 numbers, card, trends, badges and the comparison follow; a
  default name ("Match", "Training" in any app language) follows the kind, and a resend from the watch keeps it
  (Z16, 4 Dec 2026).
- Trends: the 4 weeks / 12 weeks / Season picker sits in the "Weekly load" card, the only chart it changes
  (Z17, 4 Dec 2026).

**Rozhodnuto 4. 12. 2026 (dřív otevřená rozhodnutí z revize záznamů 2. 12. 2026)**

- **Změna druhu záznamu (Z16):** v Detailech je volba Typ: Zápas / Trénink (ne u kondičních testů). Uložení s jiným
  typem záznam znovu uloží (`SessionLibrary.changeKind`), takže sezóna, čísla na 90 minut, karta, trendy, odznaky
  i srovnání v soutěži ho počítají podle nového typu. Výchozí název („Zápas“, „Trénink“ v kterémkoli jazyce) se
  přejmenuje, vlastní zůstane; údaje zápasu (soupeř, skóre, deník) zůstanou pro návrat. Opakované odeslání z hodinek
  typ nepřepíše. Už získané odznaky si nechají datum, stejně jako po smazání záznamu.
- **Přepínač 4 týdny / 12 týdnů / Sezóna (Z17):** je v kartě „Týdenní zátěž“, jediné, kterou mění; ostatní karty
  Trendů zůstaly beze změny.

## 9. Implemented: match format and type, rating by result, "I play for fun" (package B7a, December 2026)

Branch `feature/match-format-and-diary`. Decisions C16, C20, P11, P33, P48 and Q5 (`odpovedi-reserse-2026-12-19.md`). Sources are those of the December 2026 research; "report" is `Football Buddy velká rešerše 2026.md`.

| Part | Code | What it does | Source or status |
|---|---|---|---|
| Format and type (C16) | `MatchRecord.swift` (`MatchFormat`, `MatchType`), `MatchDiary.format/type` | A match carries 11, 9, 7 or 5 a side or indoor, and league, friendly or veterans, inside the match diary (optional fields: an older record decodes and an older app ignores them). A match without them counts as **11 a side, league**: what the app assumed before. **Our choice**; the player can correct it in the diary. A friendly is a label only; nothing is corrected. | Format changes the distance per minute up to twofold: recreational indoor 5 a side 50.7 m/min (Stojanović 2020, 12 students, https://doi.org/10.1016/j.jesf.2020.05.001), recreational 9 a side 71.8 ± 26.8 m/min (Everard 2026, 102 men, https://pmc.ncbi.nlm.nih.gov/articles/PMC13007903/), one amateur 11-a-side team 96.5–112.7 m/min by position (Miguel 2022, the app's own reference, `LiteratureBenchmarks`); professional futsal runs at 97–117 m/min (Spyrou 2020, a review), so "indoor" alone does not say how much (note 11; report §4.4). No GPS study of veterans 11 a side was found (report §4.4). |
| Start values | `MatchDefaults.setup` | A new match starts with the format and type of the player's last earlier match where they entered them, else 11 a side, league. The app has one competition (the player's own), so "last match in the same competition" is the last match. | Design choice. |
| Reference only for 11 a side | `ReferenceRule.isComparable`, `LiteratureBenchmarks.matchContext`, `seasonContext`, `referenceNote` | The m/min comparison with Miguel 2022 is shown only for 11 a side that is not a veterans match. Other matches show the numbers and one line saying references exist only for 11 a side. The player card (`CardReferences`, `PlayerRating`) is **not** changed here; it is the next package. | As above. |
| Season average over formats | `FormatBasis.dominant`, `SeasonSummary.per90Format/otherFormatMatches` | The per-90 numbers and their trend use the most frequent format among the counted matches (a tie: more minutes, then the larger pitch) and the season screen says which; the totals count every match. The run trends, the distance trend and the card still read all counted matches. | Design choice. |
| Half length (Q5, P48) | `AppSettings.halfMinutesByFormat`, `halfMinutes(for:)`, `PhoneDay.watchSettings` | The player enters the half length once (Settings, as before) and, if a format differs, once for that format. The watch gets the length of the format the next match is assumed to have (`MatchDefaults`). The app does **not** learn a half length from past matches (AUTOMATION.md lists it as a plan), so the entered value is the only one; if a learner is built, the entered value must win. "Rolling substitutions" is not built here. | Q5: the player enters it once. |
| Rating anchors (C20) | `MatchRecordStrings.ratingAnchors`, `MatchDiarySheet` | Under the 1–10 scale: 1–3 below your level, 4–6 a usual match, 7–8 above your usual, 9–10 one of your best. The line "How you played, not how the team did." was already there. The rating can be changed in the diary any time. | Note 20 proposes the anchors; the scale itself is self-rated and only moderately accurate (r about 0.29; Zell & Krizan 2014, abstract, report §4.6). |
| Enjoyment (C20) | `MatchDiary.enjoyment` (1–5), `EnjoymentCard` | After a match, optional, no reminder if skipped. It changes no number and no advice. It stays on the device and in the player's own backup; the "Full recording for analysis" file leaves it out (`SessionRecord.forSharing`). | Enjoyment was the only predictor of dropout within 6 months (OR 0.46) and the main one within 4 years (OR 0.73) among 1,762 Dutch players aged 16–21, mean 17.7 years (Van Yperen 2022, full text, https://pmc.ncbi.nlm.nih.gov/articles/PMC8801566/), so for adults a transfer (report §4.6). |
| Rating by result (P33) | `RatingByResult.mirror`, `RatingByResultCard` | In the season screen: the average rating after wins, draws and losses with the number of matches. A group appears from **5** matches with a result and a rating, and the card only when two groups qualify (**our choice**). The result is the diary's score (`goalsFor`, `goalsAgainst`), already stored. | The result pulls a rating: reporters of Goal.com rated 1,157 players in 43 games higher after a match won on penalties, also when the players who took part in the shoot-out were removed (Kausel 2019, J Econ Psychol 75:102132, abstract; report §4.4). |
| I play for fun (P11) | `AppSettings.playForFun` | See the list below. Nothing is deleted. | In six experiments people who measured an activity (for example walking or reading) did more of it but enjoyed it less (Etkin 2016, J Consum Res 42(6):967–984, abstract only; no replication in sport found; report §4.6). Said as a possibility. |

Places "I play for fun" touches: the diary sheet (no rating card, no anchors, a note instead), the diary card on a match summary (no rating tile, no "own rating" in the prompt), `MatchDiaryPrefill.needsEntry` (the sheet is not offered again for a missing rating), the match summary (no "Compare" button, no reference line or note), and the season screen (no rating by result). The recording, the diary, the enjoyment question, the numbers tiles and the details stay. Not touched: the season screen's other cards (the player opens it on purpose), the share cards (the player makes them), the watch. No player-card prompt exists after a match today; the next package must read this switch.

## 10. Implemented: the match diary's counters and two reflection questions (package D7a, December 2026)

Branch `feature/diary-reflection-counters`. Decisions P29 (counters by position; a header counter is not built) and P30, answered as Q4 (buttons and an optional text field) in `odpovedi-reserse-2026-12-19.md`; report: the diary paragraph, the goalkeeper paragraph, the reflection paragraph and recommendations 9 and 10. Sources are those of the December 2026 research (notes 20 and 23).

| Part | Code | What it does | Source or status |
|---|---|---|---|
| Counters | `MatchDiary.shotsOnTarget`, `saves`, `goalsConceded` (0–99), `DiaryCounter` | Optional steppers under goals and assists. They start empty ("--"); the first tap up counts 1, the first tap down counts a 0, and a tap down from 0 empties it again. An empty counter stores nothing and is left out of every total (empty is not zero). Which ones show follows the **position chosen in this diary**, not the profile: goalkeeper saves and goals conceded, every other position (and none chosen) shots on target. A counter the chosen position does not show is dropped when the diary is saved. Passes, duels and touches are never counted; a header counter is not built (P29: it sits close to health data). | Memory for match events is weak: observers recalled about 42 % of the key events after a half and qualified coaches 59 % (Franks and Miller 1986; Laird and Waters 2008, https://ideas.repec.org/a/taf/rpanxx/v8y2008i1p76-84.html; note 23 [42], secondary, observers and coaches, not players). So only a few rare, countable events are offered, right after the match. That a player remembers rare events better than frequent ones is the note's inference, not a measurement [Inferred]. A goalkeeper makes about 2 to 10 saves a match (White 2018, review of 26 records on professional goalkeepers, https://doi.org/10.1007/s40279-018-0977-2, abstract only; note 23 [26]). Which counters belong to which position is a design choice. |
| Goals conceded from the result | `DiaryCounters.concededPrefill`, `MatchDiaryPrefill.applyEntry` | For a goalkeeper in this diary the sheet starts from the result's goals against, only when the diary's minutes (its own, else the recorded ones) cover the whole match and the score is known. The player can change it. "Whole match" is two halves of the half length set for the format (`AppSettings.halfMinutes(for:)`): a design choice. Shots on target and saves are never prefilled. | Design choice. |
| Reflection | `DiaryAnswer`, `DiaryTag`, `MatchDiary.wentWell`, `nextTime`, `DiaryReflectionCard` | Below everything else, folded away until opened: "What went well?" and "What will I try next time?". Each has up to 6 tags (tappable words) and an optional text of at most 140 characters. Tags are stored as raw keys, so a later change of the list does not break an old entry; a key this version does not know stays in storage and is not shown. The list is the same for both questions: effort, positioning, passing, shooting, duels, communication, calm on the ball. **The list and the limits are a design choice without a source.** Dictation is the keyboard's own; no microphone permission. Nothing says that writing improves play, and no answer is judged. | The support is weak and indirect. Reflection separates elite from non-elite youth players in cross-sectional comparisons (Toering 2009; Jonker 2010, J Sports Sci 28(14):1605–1614; note 20 [39], secondary), which does not show that reflection makes a player better. Positive writing (best possible self, gratitude) most consistently improved well-being and positive affect in a systematic review of 51 randomized studies outside sport, 32 of them of low quality (Hoult 2025, PLoS One 20(5):e0308928, https://doi.org/10.1371/journal.pone.0308928, full text). Expressive writing about upsetting events has a small average effect (r 0.075 over 146 randomized studies; Frattaroli 2006, Psychol Bull 132(6):823–865, https://doi.org/10.1037/0033-2909.132.6.823, abstract only). That free writing about losses and mistakes right after a match would feed rumination is the note's inference, not a finding [Inferred]; the two fixed questions are therefore short and optional. Confidence: low to medium (note 20). |
| Where it shows | `DiaryCardExtras`, `DiaryTotals`, `DiaryCounterTile` | The summary's diary card: the counters that have a value, then the two answers (tags, then text). The Season screen: the total of each counter over the season's matches that have a value, with the number of matches it comes from ("Saves 31 (9 matches)"), as tiles beside goals and assists (a goalkeeper's first). No per-90 value, no trend, no comparison, no ranking, no verdict. Nowhere else: not on the share images, not in the weekly review, not in a reminder, not in a challenge or badge. | Design choice. |
| "Last time you wrote" | `MatchDayCard.lastTimeLine` | On the match-day card's goal step, one grey line under the player's goal: when the newest earlier match (not one of today) lies within 30 days and has a "next time" answer with something to show, its text, else its tag words. It is shown, never copied into the process goal, and only while the match-day card is on. Only the newest earlier match counts: if it has no answer there is no line. | **A design choice, not a finding.** |
| Rating line and "best rated" | `MatchRecordStrings.ratingAnchors`, "How you played, not how the team did.", "Best rated matches" | Already in the app since package B7a (see section 9); nothing changed here. | The player's own rating follows the result (Kausel 2019, see section 9). |
| Privacy | `SessionRecord.forSharing`, `docs/PRIVACY.md` | The counters and both answers are the player's own record: they stay on the device and in the player's own backup. `forSharing` drops all five like it drops enjoyment; the community's weekly totals and the watch carry no diary. Delete all data removes them with the sessions. A test writes a marker into both texts and finds it in none of those outputs. | `DiaryReflectionTests`. |

Nothing computed changes: no load, rating, player card value, reference comparison, challenge or badge reads the new fields (the player card never reads counters: self-reported technique would bring memory and result bias into it, note 23 [42][43]), and the analysis version is not raised. A test compares the demo library with the fields filled and without them. "I play for fun": the counters and the reflection stay in the sheet and on the card like goals and assists do; only the rating is hidden there.

An older app reading a newer backup ignores the new keys and keeps the rest of the diary (the keyed decoder skips unknown keys). Saving that diary again in the older app writes it without them.

Not done: a header counter (P29), counts of passes, duels or tackles, per-90 values of counters, any use on the player card, the watch (the watch has no mark buttons; nothing reads `record.marks`), a reflection question in the weekly review.

## 11. Implemented: "Values from: men's football / women's football" (package D12b, December 2026)

Branch `feature/womens-values`. Decision P5 ("sex in the profile: yes"; the research itself advised "rather not": small benefit, one more personal field). The app asks which published values to start from, not who the player is: one picker in Settings under "You" (`AppSettings.valuesFrom`, `ReferenceValues`), nothing in the onboarding. Absent = men's values = how the app always worked, so no stored number changes for a player who never touches it (the analysis version stays 17; changing the choice recomputes every summary like a change of the maximum heart rate does, `AppSettings.changesAnalysis`).

**The standard speed entries.** The sources say (Gualtieri et al. 2023, systematic review of professional adult football, Front Sports Act Living 5:1116293, doi 10.3389/fspor.2023.1116293, https://pmc.ncbi.nlm.nih.gov/articles/PMC9968809/; read in full on 20 Dec 2026):

- Discussion, "Defining 'absolute' thresholds": HSR "are usually set between 12.2 km·h−1 and 15.6 km·h−1 for females", "with the most common HSR entry velocity being 12.5 km·h−1 and 19.8 km·h−1 for female and male, respectively"; sprint "commonly set between 17.8 km·h−1 and 22.5 km·h−1 (22.5 km·h−1 was the most common) for females" and "(25.2 km·h−1 was the most common) for males".
- Introduction: the governing bodies' thresholds "are 19 km·h−1 and 23 km·h−1 and 20 km·h−1 and 25 km·h−1 for HSR and sprinting in women and men, respectively". Practical applications: use "the velocity thresholds (HSR and sprint) adopted by FIFA and UEFA such as 19 km·h−1 and 23 km·h−1 for female" and "20 km·h−1 and 25 km·h−1 for male".
- There is no agreed standard (section 0). The abstract carries no number. A later correction (PMC10662963) only fixes an author's affiliation.

With the women's choice the standard entries are the FIFA and UEFA pair for women, **19.0 km/h** (fast running) and **23.0 km/h** (sprints). The pair is a design choice that rests on the review's practical-applications sentence; it comes from professional football and says nothing about what suits an amateur player. The review's most common women's entries (12.5 and 22.5 km/h) are not used; the pair the governing bodies use was chosen (product decision, open to change). Bradley and Vescovi 2015 is not used (the abstract has no number; the values quoted from it elsewhere are second hand).

| Part | Where | What it does |
|---|---|---|
| The one source | `AppSettings.speedThresholds`, `SpeedThresholds.standard(for:)` | Without anchors 19.8 / 25.2 (men) or 19.0 / 23.0 (women). A personal entry (from the player's aerobic speed or top speed) wins exactly as before and does not depend on the choice: the sprint entry from the top speed is worked out against the men's 19.8 km/h when no aerobic speed sets the fast-running entry (`sprintEntryReferenceKmh`), so a player's personal sprint entry is the same under both choices. The sprint entry stays above the fast-running entry in every case. |
| Zones, analysis, watch | `ZoneScale.speed`, `SessionAnalysis`, `WatchSettings` | Follow from the function above. The watch gets two optional numbers (`standardHighSpeedKmh`, `standardSprintKmh`), only when they differ from the men's, never the choice itself; a watch app that does not know them counts with the men's. |
| Texts | `MetricStrings.standardExplanationText`, `thresholdsLine`, `personalZoneLines`, `ValuesStrings` | Every text that names a standard entry prints the one in use. |
| Standard bands of the player's own screens | `SessionAnalysis.womenStandardHighSpeedMeters`, `womenStandardSprintMeters`, `womenStandardSprints` (package D12c) | Only with the women's choice, the same three numbers are also counted at 19.0 / 23.0 km/h (sprints held 2 s), stored in the summary next to the men's; with men or the key absent they are `nil` and not written, so a men's summary is byte-identical to before (test: demo library, JSON compared). The season's per-90 numbers, the player card's values and the running trends read them (`SeasonCalculator.ownHighSpeed` and siblings, falling back to the men's numbers for a summary that lacks them). Their texts print the women's entries (`SeasonStrings.per90Note(for:)`, `PlayerCardStrings.explanation(_:values:)`, `MetricStrings.standardComparisonText(for:)`). The analysis version stays 17: nothing stored for men changes. A summary whose women's numbers do not match the choice (one saved by the first version of the choice, #629, has none) is recomputed by the next reindex at start (`SessionSummary.ownBandsDiffer`). |
| What does not move | `SessionAnalysis.standardHighSpeedMeters`, `standardSprintMeters`, `standardSprints` | These always count at the men's 19.8 / 25.2 km/h and are what the community shares (`SharedMatchTotals`) and what the load model's match reference reads (`SeasonCalculator.highSpeed`): the shared numbers must stay comparable between players, and nothing new leaves the device. Women compared with women at 19 / 23 would need the choice to be shared: a decision for the owner, not made. |

**Heart-rate load.** With the women's choice the Banister weighting is `TRIMPWeighting.women` everywhere a session's TRIMP is worked out (IMPLEMENTED_LOAD.md). Note 02, row 41: the women's weight is 5 to 19 % higher and most of the difference disappears in the per-player calibration (the note's own calculation).

**Comparisons with references from men's football.** With the women's choice the player's own number stays and the comparison is not shown; once per screen one sentence says there is no reference from women's amateur football yet and the app shows the player's own numbers (`ValuesStrings.noReference`; no reference exists, notes 11 and 30). Hidden: the player card's bands, T-scores and overall number (`PlayerRatingCalculator.rating(values:)`, `PlayerRating.Comparison.noWomensReference`, built on the goalkeeper and "I play for fun" precedent; the card then counts all qualifying matches), the metres-per-minute context line of a match summary and of the season, the notes why a match is not compared, and on the Levels screen the "From studies" table and the gap lines that rest on it. Kept: comparisons with the player's own history, the gaps between competitions in the app (the players' own shared weeks), and the community's numbers.

**Not changed.** The load model's calibration (`MatchReference`, `LoadCalibration.defaultRatio`, `TargetLoad`, the weekly plan) reads men's references until the player's own matches replace them; the community's position adjustment (`ComparisonMetric.studyMean`) reads the card's men's means. Neither is part of this package.

**Privacy.** The choice stays on the iPhone and in the player's own backup; it is not in the community profile, a shared recording, GPX, CSV or the session summary, and not on the watch as a field. "Delete all data" removes it (`docs/PRIVACY.md`).

**Body mass sentence.** When body measurements and the cycle mark (package D2) are both on, the morning note's explanation gains "Body mass also changes over the menstrual cycle, by about 0.3 kg on average" (Wagner 2026, doi 10.1123/ijsnem.2026-0015; Stein-Brüggemann 2025, doi 10.1002/ejsc.12283; abstracts only, report line 1001: about 0.5 %, under the 1 % of the morning note). No phase, no prediction, no advice, nothing read from Health. The profile choice is not the trigger.
