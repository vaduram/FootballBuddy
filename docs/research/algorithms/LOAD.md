# Football Buddy: training load and fatigue, metrics with evidence-based algorithms

State: 29 Nov 2026. Scope: session load, weekly load / "usual", load trend, target load for today, 4-week training status, rest-day recommendation, plan easing. Written for amateur adults (2–4 team sessions + 1 match a week).

How to read this:

- **Verified** means I opened the abstract, publisher page or index record myself in this session. Items marked *[SS Rn]* were verified by the earlier report `docs/research/SPORTS_SCIENCE.md`. I reuse them but did not reopen them.
- **Inferred** means it is our design choice, built on the evidence but not tested.
- **Confidence** is high, medium or low and applies to the claim it follows.
- Almost all of the quantitative evidence comes from professional, elite youth or laboratory populations. It transfers to amateurs only by inference, unless marked *amateur*.
- Nothing here predicts injury. ACWR and every other load index are used only as descriptions of training (see 2.2).

---

## 0. Summary of proposals

1. **Session load gets three channels instead of one number.**
   - **Internal (headline, AU):** sRPE stays the currency. Without an effort rating, it is estimated from heart rate via a personal sRPE/TRIMP factor.
   - **Heart-rate intensity profile:** a per-second Banister TRIMP, in which a minute at 90 % HRR weighs 3.9× a minute at 50 % HRR and 9.5× a minute at 30 % HRR. This is the "not every minute weighs the same" the product owner asked for.
   - **Mechanical:** high-speed running ≥ 19.8 km/h, plus accelerations and decelerations, expressed as "match equivalents" of the player's own matches.
2. **"This week" becomes a rolling 7 days**, compared with an uncoupled "usual week" (EWMA, λ = 0.069, frozen 7 days back). Sessions without an effort rating are estimated instead of counted as 0. This fixes the Monday reset and the bias towards "below usual".
3. **A new residual-fatigue model (impulse–response type).**
   - Every session leaves load that decays exponentially. The time constant depends on intensity: easy τ = 1 d, moderate 1.5 d, hard 2 d, mechanical 2.5 d. These values are anchored to the recovery time courses (≤ 24 h after low intensity, ≥ 48 h after high, ≥ 72 h after a match).
   - It is expressed relative to "the morning after your typical match".
   - With default values: 3 hard sessions in a row reach 1.25 of that level (recovery day); 2 hard sessions reach 1.0 (light day); 4 light sessions reach 0.35 (nothing to do).
4. **"4 light ≈ 2 hard"** holds for the weekly load ledger (sRPE is linear: 4 × 225 ≈ 2 × 455). It does not hold for fatigue, where the next-morning residual is 187 vs 535 AU, or for the training stimulus. The app should show both ledgers, not merge them.
5. **Target load for today** keeps the day-type bands. It adds a residual-fatigue override, a weekly AU budget, and an HR "hard-minutes" hint.
6. **The 4-week status** becomes a descriptive matrix: load direction × fitness marker direction (HR at 8 km/h, plus lnRMSSD and wellness when available).
7. **Personal calibration happens only where data allow.** After about 30 check-ins:
   - one decay constant and one threshold are fitted against the player's next-morning wellness;
   - a personal sRPE/TRIMP factor is learned;
   - personal match references are used.
   No full Banister fit is attempted, because the parameters are ill-conditioned (Hellard 2006).

---

## 1. What the app computes today (code read 29 Nov 2026)

| Metric | Where | Current algorithm | Main weaknesses |
|---|---|---|---|
| Session load | `SessionAnalysis.swift` (`load`) | `effort (CR-10) × activeSeconds/60` (Foster sRPE). `nil` without effort. | Heart rate (zones computed but unused for load), HSR, sprints and accelerations do not enter any load. Every minute of a session counts the same: the rating is an average over the whole session. No estimate without a rating. |
| Weekly load / usual | `Readiness.swift` (`loadTrend`, `LoadTrend`) | Sum of `load` in the current **calendar week** (Mon–Sun) vs the mean of the 4 previous calendar weeks. `isWellAbove` = ratio > 1.3. | **Calendar reset:** on Monday "this week" ≈ 0, so the ratio reads "below usual" and a Sunday match drops out the next day. **Unrated sessions count as 0**, which biases both sides low and the ratio noisily. No distinction between a confirmed rest day and missing data. The 1.3 cut-off is an app choice. |
| Load trend card | `PersonalInsights.swift` (`load()`) | Same `LoadTrend`; headline bands: > 1.3 above, < 0.7 below, else usual; share of match load. | Same as above. |
| Target load for today | `TargetLoad.swift` | Day type from `DayPlanner` → band × "usual session" (median training sRPE, 42 days, ≥ 3 sessions, else 450 AU); personal same-day-type median ± 15 % inside the band; red readiness keeps the lower half. | No memory of the previous days, so 2–3 hard days before today are invisible. Bands are invented (documented as such). The target is only in effort × minutes, with no intensity composition. No link to the remaining week. |
| Training status (4 weeks) | `TrainingStatus.swift` | Mean weekly sRPE over the last 28 days vs the 28 days before (ratio > 1.2 rising, < 0.8 falling); median HR at 8 km/h in both windows (±3 bpm); sessions/week. | Load-only and sRPE-only. Unrated sessions are missing. No intensity or mechanical information. Load and fitness are reported side by side without interpreting them together. |
| Day type / rest day | `DayPlanner.swift` | Fixture distance (MD±n), congestion (≤ 4 days between matches), readiness orange/red, night < 6 h, `isWellAbove` → cap at moderate. | **No rest-day logic from accumulated training:** 3 hard team sessions in a row change nothing unless a calendar-week ratio crosses 1.3. |
| Extras and plan easing | `ActivitySuggester.swift`, `TrainingPlan.swift` (`ease`) | `loadWellAbove` (calendar ratio > 1.3) → conditioning −1, strength ≤ 1, no intervals, minutes × 0.85; readiness red/orange rules. | Inherits the calendar-week ratio's flaws. Binary on/off easing. Never adds load back when the player is chronically under-loaded. |

*Phase (a), 29 Nov 2026: weekly load / usual is now a rolling 7 days against the mean 7-day load of days 8–35 back; unrated sessions counted on neither side and their number was shown (since decision Z6, 4 Dec 2026, estimated sessions count on both sides and the card marks them: "Including estimates…"). The load trend card, `DayPlanner`, `ActivitySuggester` and plan easing read it. The other rows are unchanged.*

---

## 2. Evidence digest

### 2.1 Quantifying a session

**sRPE.**
- Foster et al. 2001 found session RPE × duration consistently related to an HR method in cycling and basketball, and called it valid. *Verified. Confidence high.*
- In 19 young soccer players over 479 sessions, sRPE correlated with the Edwards, Banister and Lucia TRIMPs at r = 0.50–0.85 (Impellizzeri 2004). *Verified. Confidence high.*
- A review of 36 validation studies supports validity across sports [SS R4].
- Impellizzeri, Marcora & Coutts 2019 restated the framework. Internal load (psychophysiological response) is the input that drives adaptation; external load is what the athlete did. Both are needed. *Verified, metadata only.*

**Heart-rate TRIMPs: they weight minutes by intensity.**
- **Banister:** `TRIMP = min × x × 0.64·e^(1.92x)` (men), `0.86·e^(1.67x)` (women), x = fraction of heart-rate reserve [SS R5]. The weighting is exponential.

  | x (HRR) | 0.3 | 0.4 | 0.5 | 0.6 | 0.7 | 0.8 | 0.9 |
  |---|---|---|---|---|---|---|---|
  | TRIMP per minute | 0.34 | 0.55 | 0.84 | 1.22 | 1.72 | 2.38 | 3.24 |

  A minute at 90 % HRR = 3.9 minutes at 50 % = 9.5 minutes at 30 %. These are computed from the formula: the formula is verified, the arithmetic is mine.
- **Edwards:** zone minutes × 1–5. **Lucia:** 3 zones from ventilatory thresholds (Lucia 2003). It needs lab thresholds, so it is not usable in the app. *Verified.*
- **Stagno 2007 (team TRIMP, "TRIMPMOD"):**
  - Population: 8 Premier Division field-hockey players.
  - Five HR zones weighted from the team's mean blood-lactate profile.
  - Mean weekly TRIMPMOD correlated with the change in VO2max and speed at 4 mmol/L from the start to the middle of the season.
  - *Citation and abstract verified.* The weightings 1.25 / 1.71 / 2.54 / 3.61 / 5.16 come from secondary sources, and I could not verify the zone limits.
- **iTRIMP (Manzi 2009):**
  - The weighting comes from each athlete's own HR–lactate curve (treadmill test).
  - Load is summed over every HR data point, not over the session mean.
  - It showed a dose–response with autonomic changes in 8 recreational marathon runners. *Verified.*
  - Akubat 2012: in 9 professional youth soccer players over 6 weeks, iTRIMP related better to changes in velocity at lactate threshold than sRPE, Banister or team TRIMP. *Verified via abstract and citing review. DOI 10.1080/02640414.2012.712711, PMID 22857397. The r = 0.67 (p = 0.04, iTRIMP against the change in velocity at lactate threshold) is in the abstract. Fitness did not change significantly over the 6 weeks (p 0.16–0.63), and the abstract does not give r for the other methods, so "better than the others" cannot be checked from the abstract.*
- **What this means for the app (inferred):**
  - The per-sample summation used by iTRIMP is precedent for computing Banister TRIMP per second rather than from the session mean HR. The mean HR of intermittent football hides its exponential cost.
  - The individual lactate-based weighting is not available without a lab test, so the generic Banister weighting stays. *Confidence medium.*

**External load.**
- **sRPE does not capture high-speed running well.** McLaren 2018 (meta-analysis, team sports), sRPE vs:
  - total distance: r = 0.79 (90 % CI 0.74–0.83);
  - accelerometer load: r = 0.63;
  - HSR distance: r = 0.47 (0.32–0.59).

  *Verified. Confidence high.*
- **HSR drives the mechanical (neuromuscular) response.** Hader 2019 (systematic review and meta-analysis, 11 studies, 165 mostly elite players):
  - Running > 5.5 m/s, which is exactly our 19.8 km/h HSR threshold, was "the most sensitive" external variable. It correlated with CK at 24 h (r̄ = 0.54) and with CMJ peak power at 24 h (r̄ = −0.52).
  - High accelerations correlated with CMJ at 24 h (r̄ = −0.61); decelerations with CK at 24 h (r̄ = 0.47).
  - Total distance was "not sensitive enough".
  - Perceptual measures barely related to external load.

  *Verified (full text read, tables have internal inconsistencies noted by me). Confidence medium (small evidence base, elite players).*
- **Accelerations from single sessions are inconsistent.** Tan et al. 2025 (39 U19 players over 2 weeks): post-training CMJ and hamstring strength fell on every training day, with a cumulative decline over the week, but daily acceleration/deceleration counts did not correlate with the decrements. *Verified, abstract.* Inferred: what accumulates over days matters more than a single session's count.
- **Metabolic power is not a valid substitute.** Buchheit 2015 (14 players, GPS vs portable VO2): GPS-estimated metabolic power largely underestimated the energy cost of soccer drills, and power > 20 W/kg was poorly reliable. A rebuttal exists. *Verified. Do not implement metabolic power.*
- **Combining internal and external load:**
  - Akubat 2014 (10 *amateur* players, soccer simulation): the external:internal ratios HID:iTRIMP and TD:iTRIMP correlated with vOBLA (r = .65) and vLT (r = .69). External output alone did not. *Verified.*
  - Inferred: the ratio of output to physiological cost is a fitness signal, which the app already has as HR at 8 km/h.

**Sensor quality (constraints, not metrics).**
- **1 Hz GPS:**
  - Jennings 2010 (elite Australian football): total distance underestimated 5.7 % at 1 Hz vs 3.7 % at 5 Hz; validity poor for short high-speed straight-line running and changes of direction; higher sampling rate is better. *Verified.*
  - The "CV 77 % for a 10 m sprint at 1 Hz" figure is from a secondary source and unverified.
- **Accelerations:** Varley 2012 found that even 5 and 10 Hz units lose accuracy as acceleration rises. *Verified, abstract via index.*
  - Inferred: our ≥ 2 m/s² counts from 1 Hz with a 5 s median are a **coarse trend only**. Weight them lower than HSR and never compare them with literature values. *Confidence medium-high.*
- **Optical vs chest-strap HR:**
  - Pasadyn 2019 (50 athletes, treadmill, ECG reference): Polar H7 rc ≈ 0.98, Apple Watch III ≈ 0.96, others ≈ 0.89. Wrist accuracy fell as speed increased. *Verified.*
  - Field validation of wrist HR during football exists for one device: Ceugniez et al. 2025 (Fitbit Charge 4 against a Polar H10, 12 football players, 18 h): bias −16.5 bpm, MAPE 17.5 %, 35.5 % of the time with an error of ≥ 20 bpm (2.5 % when running) [Ceugniez 2025, JMIR mHealth uHealth 13:e54871, https://pmc.ncbi.nlm.nih.gov/articles/PMC11735015/]. For Apple Watch there is none. Inferred: arm swing, contact and sudden intensity changes make optical TRIMP less reliable in exactly the high-intensity minutes that carry most of the weight. *Confidence medium.*

**Differential RPE.**
- Wright 2020 (girls' soccer): ratings of breathlessness and leg-muscle exertion differed in 22 % of sessions (shared variance 14–35 %), which supports them as distinct inputs. *Verified, abstract.* Weakened, Dec 2026: in adult elite football (55 players, 2 teams, a season) the two ratings differed in 22 % of units (range 0–64 %) and the difference could not be linked to external load; the authors find no evidence for the utility of dRPE [Houtmeyers 2022, IJSPP 17(9):1415–1424, https://doi.org/10.1123/ijspp.2021-0550, abstract only]. The one positive signal is a sum of muscular RPE that correlated negatively with fitness change (r −0.51 to −0.64, n = 19; research note 03 source 23).
- Inferred: one extra optional question ("legs vs breathing") gives a subjective mechanical channel when GPS is missing (indoors, gym). *Confidence low-medium for amateurs; after Houtmeyers 2022 treat it as an unproven option, not as a channel.*

### 2.2 Accumulation over days

**Banister fitness–fatigue (impulse–response) model.**
- Model: `p(t) = p0 + k1·Σ w(s)·e^(−(t−s)/τ1) − k2·Σ w(s)·e^(−(t−s)/τ2)` (Morton, Fitz-Clarke & Banister 1990; teaching review by Clarke & Skiba 2013). *Verified, abstracts.*
- It is **linear in load**. Ceddia et al. 2025 (preprint) states this explicitly and quotes fitted values that vary widely: τ1 = 38 d with τ2 = 1.9 d in one 8-subject cycle-ergometer study, and τ1 = 30.8 d with τ2 = 16.8 d in Busso 2003. *Verified in the preprint text. Original tables not opened.*
- **There is no universal default.** The popular 42 d / 7 d (CTL/ATL) are TrainingPeaks' "nominal" defaults. TrainingPeaks itself says results are sensitive to the fatigue constant. *Industry source, verified.*
- **Fitting is ill-conditioned:**
  - Hellard 2006 (9 elite swimmers): the parameters useful for monitoring had very wide 95 % CIs, and k1/k2 and τ1/τ2 were so correlated that interpreting them was "worthless". *Verified, abstract via secondary pages.*
  - Vermeire 2022: interpret the parameters with caution, because different load metrics produce different τ on the same data. *Verified, abstract.*
- **Team-sport validation:** I found no validated classic Banister fit for amateur football. *Confidence medium (absence of evidence).*
- **Busso 2003 (variable dose–response):**
  - The fatigue produced per unit of training grows when training is intensified. This fitted better than the linear model in 6 subjects over 15 weeks.
  - The daily amount of training vs performance followed an inverted U. *Verified.*
  - This is the mechanistic evidence that concentrated hard loading costs more fatigue than the same AU spread out. *Confidence medium (n = 6, untrained, endurance).*

**EWMA and ACWR.**
- EWMA: `E_t = λ·load_t + (1−λ)·E_{t−1}`, λ = 2/(N+1), so 0.25 for 7 d and 0.069 for 28 d (Williams 2017; parameters [SS R6]). *Verified (citation). Confidence high for the formula.*
- **ACWR critiques:**
  - Gabbett 2016 proposed ACWR "sweet spots" (*verified*).
  - Lolli 2019 showed that mathematical coupling (the acute week inside the chronic window) creates spurious correlation (*verified, title/record*).
  - Impellizzeri 2020: there is no evidence supporting ACWR in load-management systems, and the ratio creates statistical artefacts (*verified*).
  - Impellizzeri 2021 [SS R33]: replacing chronic load with random values gave similar associations.
- Conclusion (confidence high): use an uncoupled 7-day vs usual comparison purely as a description. No zones, no risk wording.
- Weaknesses of EWMA, added Dec 2026: the starting value problem, no good behaviour when the load is reduced, discretisation and sparse data [Wang et al. 2020, Sports Med 50(7):1243–1254, https://doi.org/10.1007/s40279-020-01280-1, abstract only]. Newer method: model the acute and the chronic load separately and non-linearly; in both football cohorts the highest risk was at a low chronic load [Bache-Mathiesen et al. 2024, Biol Sport 41(1):119–134, https://doi.org/10.5114/biolsport.2024.127388, abstract only]. This is not an error in the text; it is an addition, and it does not change the descriptive use above.

**Monotony and strain.**
- Foster 1998 (25 athletes): most illnesses occurred when athletes exceeded *individual* thresholds, mainly of strain (weekly load × monotony, monotony = mean/SD of daily load). *Verified.*
- The often-quoted "monotony > 2" does not appear in the abstract. I could not verify where it comes from.
- Inferred, by calculation: amateur weeks have rest days, so monotony stays low and uninformative.
  - [0, 455, 0, 455, 0, 0, 720] → 0.77
  - five sessions [300, 455, 300, 455, 0, 0, 720] → 1.23
  - even six sessions with one day off [400, 450, 500, 420, 480, 0, 720] → 1.97

  **Recommendation: do not show monotony.** Its intent ("no easy days") is better served by the residual-fatigue model below. *Confidence medium-high.*

**Recovery time courses (anchors for the decay constants).**
- **After single aerobic sessions** (Stanley, Peake & Buchheit 2013, review): cardiac parasympathetic recovery takes up to 24 h after low intensity, 24–48 h after threshold intensity, and at least 48 h after high intensity. Duration matters less than intensity (limited data). *Verified, abstract.*
- **Seiler 2007:** sessions below the first ventilatory threshold, even 120 min long, caused minimal autonomic disturbance in highly trained runners. Recovery after high intensity was slower in less-trained runners. *Verified.*
  - Inferred: amateurs fall in the "less trained" group, so their hard sessions are probably slower to recover from.
- **After a match** (Silva 2018, meta-analysis, 77 studies, 1105 players): muscle damage, inflammatory, perceptual and performance markers were still impaired at 72 h. "72 h post-match play is not long enough to completely restore homeostatic balance." *Verified, abstract. Confidence high (mostly elite and youth players).*
- **Amateur match** (Marqués-Jiménez 2025, n = 13 *amateur*): CK was still elevated at 48 h, jump height was reduced at 24 h and 48 h, and DOMS peaked at 24 h. *Verified, abstract. Confidence low-medium (n = 13, no 72 h point).*
- **Morning wellness** in elite soccer responds to day-to-day load changes, and fatigue is worst on MD+1 [SS R18, R19]. Neuromuscular and perceptual deficits last at least 48 h and return over about 4 days [SS R20].

**Consecutive hard days.**
- I found no trial testing "rest after N hard days" in amateur or team sports. *Confidence medium (absence).*
- Indirect evidence:
  - cumulative CMJ and hamstring decline across consecutive training days (Tan 2025);
  - ≥ 48 h autonomic recovery after high intensity (Stanley 2013);
  - professional microcycles routinely put 2 loading days back to back (MD-4, MD-3) and then reduce load (MD-2, MD-1) [SS R61, R62].
- So the defensible statement is that a second consecutive hard day starts incompletely recovered, and a third compounds it. A fixed number such as "3" is not an evidence-based rule. It should emerge from the model and the player's own data (section 3.6).

### 2.3 Load equivalence: "4 light ≈ 2 hard"?

The question has three different answers depending on what "equal" means.

| Ledger | Linear? | 4 light (RPE 3 × 75 min = 225 AU each) | 2 hard (RPE 7 × 65 min = 455 AU each) | Equal? |
|---|---|---|---|---|
| Weekly sRPE sum | Yes (definition) | 900 AU | 910 AU | **Yes** |
| HR minutes, intensity-weighted | Exponential within session | e.g. 75 min at x≈0.45 → ~51 TRIMP each → ~205 | 65 min: 20 min at x≈0.88, 45 min at x≈0.62 → ~120 each → ~240 | Roughly, depends on content |
| Next-morning residual fatigue (section 3.6, defaults) | Intensity-dependent decay | 187 AU (on 4 consecutive days) | 535 AU (2 consecutive days) | **No, ≈ 2.9×** |
| Recovery time per session | — | ≤ 24 h each (Stanley 2013; Seiler 2007) | ≥ 48 h each | **No** |
| Fatigue per unit load (Busso 2003) | Rises with concentration | lower | higher | **No** |
| Stimulus for high-intensity and HSR qualities | Specific | almost none above VT1 or 19.8 km/h | yes | **No** (intensity is the key variable for maintaining performance; WEEK_PLANNING §6, Spiering 2021) |

How the rows were computed (inferred):
- The HR row is my arithmetic with the Banister formula, assuming HRrest 60 and HRmax 190.
- The residual row uses the model in 3.6.

**Verdict.**
- "4 light = 2 hard" is true as a load-ledger identity, because sRPE and the Banister model are linear.
- It is false for recovery and for the training stimulus. That is supported by recovery-time and dose–response evidence of medium confidence.
- The app should therefore never convert hard sessions into light-session equivalents for rest decisions. It should use AU for the weekly budget and the residual-fatigue model for rest days.

---

## 3. Proposed algorithms per metric

Common inputs:
- `HRrest`: median of morning strap readings or HealthKit resting HR over 30 days.
- `HRmax`: the existing `maxHeartRate` (highest sustained 5-sample median from sessions or tests), otherwise Tanaka `208 − 0.7·age` [SS R50].
- Active intervals only: pauses and half-time are excluded.

### 3.1 Session load

**Current:** `RPE × recorded minutes`, `nil` without RPE. *Changed 20 Dec 2026 (P13, Q1; analysis version 15):* the minutes are the whole recorded session, from its start to the end of its last active interval, so pauses and the break between periods count (`SessionRecord.recordedSeconds`); before, they were the active minutes. The note on training load points out that the classic sRPE uses the whole session, so AU still do not compare 1:1 with the literature (research note 03). *After an edit of the recording (D1, `RECORDING_EDIT.md`):* the same definition applies to the edited stretches, so trimming the end shortens the minutes, trimming the start does not (the minutes count from the session start), and time off the pitch in the middle stays in them, while distance, per-minute numbers and played minutes use only the stretches on the pitch; no stored value changes its definition, so the analysis version stays 16.
**Weakness:** one averaged intensity per session; HR and GPS unused; missing ratings become holes.

**Proposed: three channels**

**(a) Internal load L (headline, AU)**

```
if RPE:          L = RPE × activeMinutes                       (status: rated)
elif HR ok:      L = k_p × TRIMP_HR                            (status: estimated from heart rate)
else:            L = median L of same kind (last 42 d) × activeMinutes / median minutes   (status: estimated from duration)
k_p = median(L_i / TRIMP_HR_i) over the last ≤ 10 sessions with both; needs ≥ 5, else k_p = 3.0*
```
\*Placeholder until data exist. The ratio depends on HRrest and HRmax, so learn it fast. *Inferred.*

**(b) HR intensity profile (per-second Banister TRIMP)**

```
x(t)     = clamp((HR(t) − HRrest) / (HRmax − HRrest), 0, 1)
TRIMP_HR = Σ_active (Δt/60) · x · a · e^(b·x)     a = 0.64, b = 1.92 (men); a = 0.86, b = 1.67 (women)
Δt       = time to the next sample, capped at 10 s (a held spike must not count for 30 s, given the exponential weighting)
blocks   : easy x < 0.6, moderate 0.6–0.8, hard x ≥ 0.8 (≈ 86 % HRmax for 60/190 bpm)
```

- Output: minutes and share of TRIMP per block. The "hard minutes" count (x ≥ 0.8) feeds the intensity class and the target.
- **Example** (HRrest 60, HRmax 190), a 90-minute session:
  - 30 min tactics at 110 bpm: 15 TRIMP
  - 20 min conditioning at 175 bpm: 62 TRIMP
  - 40 min game at 160 bpm: 86 TRIMP
  - Conditioning is 22 % of the time but 38 % of the HR load, and one of its minutes ≈ 6 tactics minutes.

**HR quality gate.** HR load is used only if all of these hold. Otherwise HR load = unavailable.
- Gaps total < 20 % of active time.
- No more than 2 % of samples are above HRmax + 5 (artifact).
- For optical HR: the sustained-max logic already in `HeartRateAnalyzer` must not flag a cadence lock. Add a cadence check if cadence is recorded.
- Mark "optical" vs "strap" on every session. Trends should not mix the two without a note.

**(c) Mechanical load M (match equivalents)**

```
ME_HSR = HSR_m / ref_HSR       ref = median HSR (≥ 19.8 km/h) of the player's last ≤ 8 matches with ≥ 60 active min; needs ≥ 3
ME_A   = acc / ref_A           same reference rule (decelerations left out since Dec 2026: 1 Hz GPS cannot measure them)
M      = 0.6·ME_HSR + 0.4·ME_A    (only ME_HSR if acc is missing)
fallback ref_HSR before 3 matches: 500 m
```

- The 500 m fallback is based on *amateur* regional players: 503 ± 198 m at 19.8–25.2 km/h with 10 Hz GPS [SS R68]. A 1 Hz watch probably reads lower, so this is a placeholder. *Confidence low.*
- The 0.6 / 0.4 weights are inferred:
  - both variables relate to the 24 h CK and CMJ response (Hader 2019);
  - HSR is measured more validly at 1 Hz than accelerations (Jennings 2010; Varley 2012);
  - single-session acc/dec counts did not track the decrements (Tan 2025).

  *Confidence low.*
- Sprints (≥ 25.2 km/h for ≥ 1 s) are not in M, because they are too few and too poorly measured at 1 Hz. Show them as counts only.
- **Optional dRPE question** ("How hard was it for your legs? / your breathing?", CR-10): when GPS is missing, the leg rating proxies the mechanical class (see 3.6). *Inferred from Wright 2020.*

**What the player sees.** "Load 495 (effort 5.5 × 90 min). 20 of those minutes were hard and made up 38 % of your heart-rate load; high-speed running was 0.4 of a typical match."

**Evidence.**
- sRPE: high.
- Per-second TRIMP weighting: formula high, summation approach medium (iTRIMP precedent).
- Mechanical match equivalents: medium for the variables, low for the weights.
- Inferred: the k_p imputation, the gates, the weights and the fallback reference.

**Minimum data.**
- L: always, as estimated from duration at worst. Show "estimated" when not rated.
- HR profile: one session with good HR and known HRrest. Without HRrest, use 60 bpm and say so.
- M: from the first session against the fallback; personal reference after 3 matches.

**Pitfalls.**
- RPE timing: ask right after the session ends; a reminder after 30 min is fine. In juniors the RPE straight after the session did not differ from the RPE at 30 min, and the order of easy and hard blocks did not change sRPE [Fanchini et al. 2015, IJSPP 10(4):426–430, https://doi.org/10.1123/ijspp.2014-0244, abstract only]; one exception, after an extremely exhausting finish (high-intensity functional training) the 0–20 min ratings were higher than at 30 min (research note 03). Recall within 24 h is almost as good (r = 0.98, typical error 8.3 %); after 72 h it is not (r = 0.73, typical error 35 %) [Scantlebury et al. 2018, JSCR 32(7):1975–1980, https://doi.org/10.1519/JSC.0000000000002099, abstract only; youth, not football only]. Mark entries older than about 48–72 h as "added later". *Implemented 20 Dec 2026:* the phone stamps the time a rating is given or changed (`SessionDetails.effortRatedAt`; a rating from the watch has none and counts as on time); one entered more than **48 h** after the session ended carries the mark "Added later" on the session screen, with the line above and its source as the "Why?", and the load cards (Today, weekly review) say how many sessions of the last 7 days carry it. The value still counts in full. 48 h is the start of the note's 48–72 h range and is **our choice**, not a measured limit (`LateRating.hours`).
- Heat or dehydration raise HR, which inflates TRIMP. That is inferred cardiac drift; show the temperature if it was noted.
- Goalkeepers: HSR is near zero, so make M optional per position.
- Gym, swimming and cycling have no meaningful GPS; use L only (sRPE is valid there [SS R4]).
- Never compare 1 Hz HSR, sprint or acceleration values with professional data.

### 3.2 Weekly load and "usual"

**Current:** calendar-week sRPE sum vs the mean of 4 previous calendar weeks; unrated sessions = 0.

*Phase (a), 29 Nov 2026: `LoadTrend` is now the last 7 days (today included) against the mean 7-day load of days 8–35 back, without EWMA. Unrated sessions counted on neither side and their number in the last 7 days was shown; since decision Z6 (4 Dec 2026) estimated sessions (`LoadCalibration.load`) and logged extras count on both sides and the card marks them. The 1.3 / 0.7 bands stay, judged on the whole percent shown (above 130 %, below 70 %). The rest of this proposal is open.*

*Decided 4 Dec 2026 (Z6):* estimated sessions count on both sides (`LoadCalibration.load`: heart rate, else duration) and logged extras with an effort too, each on the day it started; the card, the weekly review and the load insight add "Including estimates for sessions without an effort rating." The card and every rule that compares with the usual week (budget, load-well-above step, under-load, library, widget) read the same loads as `TrainingMemory`. The completeness gate stays as `unratedUsual` (every load of days 8–35 an estimate). EWMA and the duration-share gate remain open.
**Weakness:** Monday reset, missing ratings, an ambiguous zero.

**Proposed**

```
D(day)  = Σ L of sessions that day (rated + estimated)
A7      = Σ D over the last 7 days, today included (rolling, not calendar)
C(t)    = λ·D(t) + (1 − λ)·C(t−1),  λ = 2/(28+1) = 0.069   (Williams 2017)
Usual   = 7 × C(t − 7)        ← uncoupled: the last 7 days are not inside "usual" (Lolli 2019)
Ratio   = A7 / Usual           wording: < 0.7 lighter than usual, 0.7–1.3 about usual, > 1.3 well above usual
```

- **Initialisation (inferred):** C starts at the mean daily load of the first 14 days, not at the first day's load, which Williams' initialisation would make very noisy for sparse amateur data.
- **Completeness gate:** if > 30 % of the load in either window is "estimated from duration", show the numbers but not the wording ("Rate your sessions to see how this compares").
- Also show the **mechanical week**: Σ M over the last 7 days in match equivalents (e.g. "2.1 matches' worth of high-speed running"), against its own uncoupled usual.

**What the player sees.** "Last 7 days: 1,380, about your usual (1,250). High-speed running: 1.8 matches' worth, also usual."

**Evidence.**
- EWMA formula: high.
- Uncoupling: high (it removes a known artefact).
- The 0.7 / 1.3 wording bands are app choices with no evidence-based threshold; the 1.5 "danger zone" is not used.
- Descriptive use: high that it is defensible; low that any threshold means anything physiologically.

**Minimum data.** Usual is shown after ≥ 28 days since the first session and ≥ 6 sessions with L. Before that, show the rolling 7-day sum only.

**Fallback.** Without RPE, HR or GPS, use the duration estimate (flagged).

**Pitfalls.**
- Holidays: a 2-week gap pulls Usual down, so the first normal week then reads "well above". Suppress the wording for 14 days after a ≥ 10-day gap and say why. *Inferred.*
  - *Implemented 30 Nov 2026 (`LoadTrend.pause`):* 10+ days without a recorded session, then for 14 days from the first session back the load card shows its numbers with "Back after N days without a session … returns in M days" instead of lighter/usual/well above, and nothing acts on the ratio (day advice, budget, under-load, library, widget). While the break is still running it pauses the same way ("No session for N days: the comparison … returns two weeks after you are back", `LoadPause.onBreak`): from the morning after 10 full days without a session (today not counted, so a session that day comes back "after 10 days" and the card does not flip to "lighter than usual"), whether or not days 8–35 hold training; the running break wins over an earlier return. *Changed 30 Nov 2026 (audit):* before, the running break paused only once days 8–35 were empty too, so days 11–35 of a break read "lighter than usual" and the under-load rule (3.7) could bring a harder session back. With only unrated sessions in days 8–35 it says to rate them (the completeness gate), never "Learning your usual week" once the history reaches back 28 days. *Changed 4 Dec 2026 (Z7):* any logged session ends a gap and dates the history, logged extras included (gym, a ride, a done suggestion), with or without an effort.
  - *Implemented 20 Dec 2026 (decision C8; the note's own suggestion):* after the break the "Back after N days …" sentence adds "The last 7 days are P % of your usual week before the break." P is the load of the last 7 days over the mean 7-day load of the (at most) four weeks ending on the last day with a session before the break (`LoadTrend.returnShare`). The four weeks follow the usual week of the card; at least **14 days** of history before the break are needed, which is **our choice**. Information only: nothing acts on it, no "risk" wording, no limit.
- Weeks with two matches are legitimately high; name the matches in the explanation.

### 3.3 Load trend (short term)

Today this is the `LoadTrend` ratio, shown on the Load card and Day card. **Proposed:** keep one short-term view, built from 3.2 and 3.6:

- Ratio A7/Usual for internal load and for mechanical load.
- The residual-fatigue index FI (3.6) as "how fresh you are", shown as a 7-day sparkline with the morning-after-match reference line.
- Remove the calendar-week `LoadTrend` everywhere: `DayPlanner`, `ActivitySuggester`, `TrainingPlanner.ease` and `PersonalInsights` all switch to these inputs.

**What the player sees.** "Your legs are carrying more than usual: 2 hard sessions since Monday put you at about the level of the morning after a match."

**Evidence.**
- Recovery anchors: medium-high.
- Fatigue model structure: medium.
- Exact τ values: low (inferred).

### 3.4 Target load for today

**Current:** band × usual session, personal same-day median, red readiness keeps the lower half.
**Weakness:** blind to the previous days and the rest of the week; only one dimension.

**Proposed**

1. **Day type**, in this order:
   - DayPlanner as now (matches, congestion, readiness, short night);
   - then the residual-fatigue override (3.6): FI ≥ recovery threshold → recovery; FI ≥ light threshold → at most light;
   - then the weekly budget (step 3).
2. **Range (AU)** = band × usual session, as now. The usual session is the median L of training sessions over 42 days, rated and estimated alike. Keep the personal same-day-type refinement.
3. **Weekly budget (AU), where "4 light ≈ 2 hard" legitimately applies:**
   ```
   planned = Σ usualSession × (team sessions still scheduled in the next 6 days, excluding a match day)
   if A7_yesterday + high + planned > 1.3 × Usual × planFactor:  step the day type down one level
   planFactor: in-season 1.0, pre-season build weeks 1.1, sharpen/taper week 0.6, comeback week 1 0.7
   ```
   The planFactor values are inferred. The taper value follows a 41–60 % volume reduction (Bosquet 2007, in WEEK_PLANNING §6).
4. **How to reach it:** the existing "≈ 70 min at effort 7–8" plus an **HR hint** of hard minutes (x ≥ 0.8):

   | Day type | Hard minutes | High-speed running |
   |---|---|---|
   | main | 10–25 | 0.3–0.6 match equivalents |
   | moderate | 5–12 | ≤ 0.3 ME |
   | light | ≤ 5 | ≤ 0.15 ME |
   | activation | ≤ 5, short bursts | ≤ 0.1 ME |
   | recovery | 0 | 0 |

   *Inferred bands, confidence low.* The shape follows professional microcycles, where acc/dec relative to the match is ≈ 71–72 % on MD-4, 62–69 % on MD-3 and 56–61 % on MD-2 [SS R61]. The absolute numbers are our defaults.
5. **After the session:** compare L with the range (as now). Also compare hard minutes and ME with the hint, as information only.

**What the player sees.** "Light today (150–250, about 45 min at effort 3–4, no more than 5 hard minutes). Two hard days in a row already put you near your post-match level."

**Evidence.**
- Microcycle shape: medium (professionals).
- The bands: low (inferred).
- Budget logic: medium. It is an arithmetic consequence of linear AU accounting, and the 1.3 is an app choice.
- Inferred: everything numeric in steps 3–4.

**Minimum data.** As now: 3 rated or estimated sessions, else the 450 AU typical session. HR hint only with an HR-capable session in the last 42 days. ME hint after 3 matches.

**Fallback.** No HR: drop the hard-minutes hint. No GPS: drop ME.

**Pitfall.** For team sessions the player does not choose the content. Phrase the target as "what today would ideally look like", and treat it as information when the coach runs a hard session.

### 3.5 Training status (4 weeks)

**Current:** 28 d vs previous 28 d mean weekly sRPE (± 20 %), HR at 8 km/h (± 3 bpm), sessions/week.
**Weakness:** sRPE-only, missing ratings, no interpretation of load and fitness together.

**Proposed**

- **Load direction:** mean weekly L over days 0–27 vs 28–55. Rated and estimated count; the completeness gate from 3.2 applies. Rising > 1.2, falling < 0.8 (kept as app choices).
- **Mechanical exposure:** weekly ME over the same windows.
- **Intensity distribution:** the share of TRIMP from hard minutes (x ≥ 0.8), now vs before. Shown, not judged.
- **Fitness marker:** HR at 8 km/h, median per window (existing, ±3 bpm). It is overridden by a guided submaximal fitness test when one exists in both windows: HR at a standardised submax speed has CV 1–3.5 % and is the most reliable HR fitness marker [SS R28]. The 7-day mean lnRMSSD trend and the wellness trend are added when measured.
- **Status (descriptive matrix, inferred):**

  | Load | Fitness marker (HR at speed) | Recovery markers (lnRMSSD 7-day vs band, wellness z) | Status text |
  |---|---|---|---|
  | steady or rising | ↓ ≥ 3 bpm | normal | "Fitness improving" |
  | steady | ±3 bpm | normal | "Maintaining" |
  | rising | ↑ ≥ 3 bpm, or recovery markers below normal on ≥ 2 of the last 7 days | — | "Load rising faster than you are absorbing it" |
  | falling ≥ 20 % | ↑ ≥ 3 bpm | — | "Losing some fitness" |
  | any | missing | — | load sentence only + "learning" |

**What the player sees.** "Last 4 weeks: load steady (about 1,300 a week), heart rate at 8 km/h down from 151 to 147, so your fitness is improving. 2.8 sessions a week."

**Evidence.**
- HR-at-submax-speed as a fitness marker: medium-high for standardised tests, low for our football-derived 8 km/h estimate (noisy, already documented).
- Matrix: low (inferred). It is close in spirit to commercial "training status" features, which are not peer-reviewed.
- External:internal ratio as a fitness signal: medium (Akubat 2014, amateurs, n = 10).

**Minimum data.** 8 weeks of history for the load direction (as now); ≥ 2 marker values per window.

**Pitfalls.**
- Switching between optical and strap HR changes HR at speed. Do not compare across devices.
- Heat raises HR at speed. Use temperature-matched sessions when temperature is noted.
- Never use the words "overtraining" or "injury".

### 3.6 Rest-day recommendation (new): residual fatigue

**Current:** none from training; only MD+1/MD+2 from fixtures and readiness.

**Proposed model: impulse–response fatigue term only, no performance prediction**

```
Intensity class of a session (first rule that applies):
  RPE ≥ 7, or hard minutes ≥ 15, or TRIMP_HR per min ≥ 1.7   → hard      τ_int = 2.0 d
  RPE ≤ 4, or TRIMP_HR per min < 0.85 (≈ x < 0.5)            → easy      τ_int = 1.0 d
  otherwise                                                  → moderate  τ_int = 1.5 d
  (no RPE and no HR: dRPE legs ≥ 7 → hard, else moderate)   [weakened, Dec 2026: dRPE has no proven usefulness, Houtmeyers 2022; the fallback is a design choice, not evidence-based]

R_int(t)  = Σ_i L_i · e^(−(t − end_i) / τ_int(i))         internal residual, AU
R_mech(t) = Σ_i M_i · e^(−(t − end_i) / 2.5 d)            mechanical residual, match equivalents

Reference = the morning after the player's typical match (≈ 15 h = 0.625 d after the final whistle):
  R_int_ref  = median L of the last ≤ 8 matches × e^(−0.625/2.0)   (fallback: 720 × 0.732 = 527)
  R_mech_ref = 1.0 × e^(−0.625/2.5) = 0.78

FI = max(R_int / R_int_ref, R_mech / R_mech_ref)       evaluated each morning
```

The 720 AU fallback is RPE 8 × 90 min.

Where the τ values come from (inferred anchors):
- **Easy, τ = 1 d:** 37 % left after 24 h, matching "≤ 24 h after low intensity".
- **Hard, τ = 2 d:** 37 % left at 48 h and 22 % at 72 h, matching "≥ 48 h after high intensity".
- **Mechanical, τ = 2.5 d:** 30 % left at 72 h, matching "match markers still impaired at 72 h" (Silva 2018) and amateur CK still elevated at 48 h.
- Sources: Stanley 2013, Seiler 2007, Silva 2018, Marqués-Jiménez 2025.
- Busso 2003 and Stanley 2013 justify making τ depend on intensity rather than on duration. Fitted Banister τ2 values in the literature span 1.9–16.8 d, so a fixed universal value would not be better supported.

**Decision tiers (defaults, inferred)**

| FI | Readiness today | Recommendation |
|---|---|---|
| ≥ 1.2 | any deviation, or no readiness data | **Recovery day** (rest or ≤ 30 min easy) |
| ≥ 1.2 | green on ≥ 2 known components | Light ("your markers say you are coping") |
| 0.9–1.2 | ≥ 1 deviation | Recovery day |
| 0.9–1.2 | green or none | **Light** at most |
| < 0.9 | — | Schedule rules as today |

Why 0.9 and 1.2:
- The reference point (1.0 = a typical morning after a match, which the app already treats as a recovery day) is evidence-anchored.
- The tier widths are app choices, set so that two consecutive loading days followed by a lighter day, as in professional microcycles [SS R61], is not flagged as needing rest. *Confidence low; this is calibration to practice, not to an outcome study.*

**Worked examples** (evening sessions, morning check; hard = 455 AU, light = 225 AU, typical match = 720 AU)

| History | R_int | FI | Result |
|---|---|---|---|
| 1 hard session yesterday | 333 | 0.63 | schedule rules |
| 2 hard on consecutive days | 535 | 1.02 | light |
| 3 hard on consecutive days | 657 | 1.25 | recovery day |
| 4 light on consecutive days | 187 | 0.35 | nothing |
| 2 hard, Mon + Thu (Fri morning) | 407 | 0.77 | schedule rules |
| 3 trainings in a row with 0.4 ME HSR each | — | mech 0.85 | schedule rules (light if readiness deviates) |

**Personal calibration**, only after ≥ 30 morning check-ins that follow a day with a session:
1. **τ_hard:** grid {1.0, 1.5, 2.0, 2.5, 3.0} d (easy and moderate scale proportionally). Pick the value with the strongest negative Spearman correlation between FI and the next-morning (fatigue + soreness) item sum. Adopt it only if ρ ≤ −0.3 and it beats the default by ≥ 0.05; otherwise keep the default. *Added 20 Dec 2026 (decision C8; stability check):* the fatigue parameters of fitness–fatigue models are poorly identifiable (research note 03, [56]), so a personal τ_hard is also adopted only when the same rule picks the same grid value on the earlier and on the later half of the mornings; otherwise 2.0 stays. The two-halves rule is the research's own suggestion, not a published method.
   - One parameter only: fitting more is ill-conditioned (Hellard 2006; Vermeire 2022).
   - Wellness items are sensitive to day-to-day load changes in elite soccer [SS R19]. Transfer to amateurs is inferred.
2. **Recovery threshold:** a linear fit of the check-in's deviation on FI, measured in units of the check-in sign's own line, max(1 SD, 2 points) (READINESS.md 3.4). The FI where the predicted deviation reaches −1, where the sign goes off, becomes the personal recovery threshold, clamped to [0.9, 1.6]. The light threshold = 0.75 × that value. *Decided 4 Dec 2026 (Z5): before, z = −1 without the 2-point floor, which disagreed with the sign.*
3. **HRV:** when lnRMSSD is measured, the same fit with the 7-day lnRMSSD relative to the band can replace wellness. Show which signal the threshold is based on.

**What the player sees.** "Rest day suggested: three hard sessions since Tuesday leave you more tired than the morning after a match, and your soreness is 2/5."

**Evidence.**
- Recovery durations: medium-high.
- Intensity-dependent decay: medium.
- Exact τ values and tiers: low (inferred).
- Personal calibration method: low-medium (standard statistics; untested for this purpose).
- **No claim** that resting prevents injury.

**Minimum data.**
- Works from the first session using the fallback references.
- Personal match reference after 3 matches; personal τ and threshold after ≥ 30 qualifying check-ins.
- Show "based on typical values" until then.

**Fallbacks.** Without HR, use RPE classes. Without RPE and HR, use duration-estimated L and the dRPE legs question; otherwise moderate. Without GPS, only R_int is used.

**Pitfalls.**
- Unrecorded sessions (training without the watch) make the player look fresher than they are. Ask "Did you train without the watch?" when a scheduled team session has no recording (planned in [SS 1.3]).
- Very long low-intensity sessions (e.g. 3 h hiking) are classed easy but are not free. Cap easy τ only for sessions ≤ 120 min, and treat longer ones as moderate. *Inferred from Seiler 2007, where only ≤ 120 min was tested.*

### 3.7 Plan easing

**Current:** `loadWellAbove` (calendar ratio > 1.3) or readiness → a fixed set of cuts; never adds back.

**Proposed**

```
Ease level E (0–3), take the max of:
  FI ≥ recovery threshold            → 3   (today: mobility only; this week: drop intervals, strength ≤ 1, conditioning −1)
                                           "this week" lasts to the week's end once any morning of the week reached this level
                                           (each earlier morning's FI is recomputed from the sessions that had ended by then; #425).
                                           The week plan and the Today extras follow it too: no intervals, no second gym strength, one conditioning
                                           extra less for the days of that calendar week (`ActivityPlanContext.fatigueWeekPeak`), as the library does
  FI ≥ light threshold               → 2   (no intervals or strength in the next 48 h; minutes × 0.8)
  A7/Usual > 1.3 (internal or mech)  → 1   (no extra hard session this week; minutes × 0.9)
  readiness red / orange             → as today (red → 3 for today, orange → no intervals)
Re-enable automatically when FI < 0.7 × light threshold and A7/Usual < 1.2.
Under-load: A7/Usual < 0.7 for 14+ days without a break or illness flag →
  suggest +1 conditioning slot ("you've done less than usual for 2 weeks")
```

- Easing removes the **hardest** extras first: intervals, then lower-body strength volume, then conditioning. One strength session a week is kept as the maintenance dose (Rønnestad 2011; Spiering 2021; in WEEK_PLANNING §1, §6).
- The under-load rule is inferred from detraining evidence (WEEK_PLANNING §6: Mujika & Padilla 2000; Joo 2018).
  - *Implemented (PLANNING.md R13):* the break flag includes a break still running (10+ full days without a session) and the 14 days after the return (3.2 pitfalls, `LoadTrend.pause`): no usual week then, so a holiday never reads as under-load.

**What the player sees.** "This week's extras are lighter: your last 7 days were 40 % above usual, so no interval session until Friday."

**Evidence.** Direction of the rules: medium. Every cut-off: low (inferred).

**Minimum data.** Same as 3.2 and 3.6.

**Pitfall.** Do not ease from load when the completeness gate fails. Missing ratings must not look like "low load", and duration estimates must not look like "high load".

---

## 4. Individual calibration overview

| Parameter | Default | Personalised from | Data needed | Confidence |
|---|---|---|---|---|
| HRmax | Tanaka 208 − 0.7·age | highest 5-sample median in matches/tests, last 12 months | 1 match or test | medium |
| HRrest | 60 bpm | median morning strap / HealthKit resting HR, 30 days | ≥ 14 days | high |
| TRIMP exponent b | 1.92 men / 1.67 women | not personalised (iTRIMP needs a lactate test) | — | medium |
| sRPE per TRIMP (k_p) | 3.0 (placeholder) | median of the last ≤ 10 paired sessions | ≥ 5 paired | medium |
| Match references (L, HSR, acc/dec) | 720 AU, 500 m, none | median of the last ≤ 8 matches ≥ 60 min | ≥ 3 matches | medium |
| τ_hard (fatigue decay) | 2.0 d | grid search vs next-morning wellness/HRV | ≥ 30 check-ins | low |
| Recovery threshold | FI 1.2 | check-in sign line crossing (1 SD and 2 points, Z5) | ≥ 30 check-ins | low |
| Fitness marker | HR at 8 km/h (noisy) | guided submax test; HRV 7-day trend | 2 per window | medium (test) / low (8 km/h) |

A full Banister fit (k1, k2, τ1, τ2) is **not recommended**. It needs frequent standardised performance tests, which amateurs will not do, and even elite data give unstable, correlated parameters (Hellard 2006). *Confidence medium-high.*

---

## 5. Fallback matrix

| Available data | Session load | Intensity class | Mechanical | Notes shown |
|---|---|---|---|---|
| RPE + strap HR + GPS | sRPE | RPE, checked against HR | ME | full |
| RPE + optical HR + GPS | sRPE | RPE (HR only if it passes the gate) | ME | "wrist heart rate, less exact at high intensity"; since December 2026 the heart-rate load of a wrist recording is called "approximate" with a "Why?" (IMPLEMENTED_LOAD.md) |
| HR + GPS, no RPE | k_p × TRIMP (estimated) | HR | ME | "estimated, rate for accuracy" |
| GPS only | duration estimate | moderate | ME | "estimated from duration" |
| RPE only (gym, indoor, no watch) | sRPE | RPE | dRPE legs or none | — |
| nothing | duration estimate | moderate | none | completeness gate may hide the wording |

---

## 6. Pitfalls and claims

- **No injury claims.** Ratios, fatigue index and recommendations are worded as training information: "more than usual", "like the morning after a match". The words risk, danger and injury never appear (existing all-language tests).
- **No ACWR zones, no "sweet spot".** Gabbett's 0.8–1.3 zone has no causal support (Impellizzeri 2020, 2021).
- **Sensor limits:** 1 Hz GPS underestimates short sprints and accelerations, and optical HR loses accuracy at high intensity. Compare the player only with themselves, on the same device.
- **Missing data is the largest practical error.** Unrated or unrecorded sessions bias every metric. Estimate, flag and gate the wording.
- **Fitted parameters overfit.** Fit at most one decay constant and one threshold per player, and keep the defaults unless the data clearly improve on them.
- **Tactics vs conditioning:** the per-second TRIMP shows the difference within a session. sRPE alone cannot, because it is one averaged rating.

---

## 7. Sources

### Verified in this session (abstract, record or full text opened)

- Foster C, Florhaug JA, et al. 2001. A new approach to monitoring exercise training. *J Strength Cond Res* 15(1):109–115. doi:10.1519/1533-4287(2001)015<0109:ANATME>2.0.CO;2
- Foster C. 1998. Monitoring training in athletes with reference to overtraining syndrome. *Med Sci Sports Exerc* 30(7):1164–1168. doi:10.1097/00005768-199807000-00023
- Impellizzeri FM, Rampinini E, Coutts AJ, Sassi A, Marcora SM. 2004. Use of RPE-based training load in soccer. *Med Sci Sports Exerc* 36(6):1042–1047. doi:10.1249/01.mss.0000128199.23901.2f
- Impellizzeri FM, Marcora SM, Coutts AJ. 2019. Internal and external training load: 15 years on. *Int J Sports Physiol Perform* 14(2):270–273. doi:10.1123/ijspp.2018-0935 [metadata]
- Stagno KM, Thatcher R, van Someren KA. 2007. A modified TRIMP to quantify the in-season training load of team sport players. *J Sports Sci* 25(6):629–634. doi:10.1080/02640410600811817 [abstract; zone weights from secondary sources]
- Manzi V, Castagna C, Padua E, et al. 2009. Dose-response relationship of autonomic nervous system responses to individualized training impulse in marathon runners. *Am J Physiol Heart Circ Physiol* 296(6):H1733–H1740. doi:10.1152/ajpheart.00054.2009
- Akubat I, Patel E, Barrett S, Abt G. 2012. Methods of monitoring the training and match load and their relationship to changes in fitness in professional youth soccer players. *J Sports Sci* 30(14):1473–1480. doi:10.1080/02640414.2012.712711 (PMID 22857397; abstract only) https://www.semanticscholar.org/paper/50ad44efac10e78f9e8e0b11d3fdc8f665c231a2
- Akubat I, Barrett S, Abt G. 2014. Integrating the internal and external training loads in soccer. *Int J Sports Physiol Perform* 9(3):457–462. doi:10.1123/ijspp.2012-0347
- Lucia A, et al. 2003. Tour de France versus Vuelta a España: which is harder? *Med Sci Sports Exerc* 35(5):872–878. doi:10.1249/01.mss.0000064999.82036.b4
- Morton RH, Fitz-Clarke JR, Banister EW. 1990. Modeling human performance in running. *J Appl Physiol* 69(3):1171–1177. doi:10.1152/jappl.1990.69.3.1171
- Clarke DC, Skiba PF. 2013. Rationale and resources for teaching the mathematical modeling of athletic training and performance. *Adv Physiol Educ* 37(2):134–152. doi:10.1152/advan.00078.2011 [abstract]
- Busso T. 2003. Variable dose-response relationship between exercise training and performance. *Med Sci Sports Exerc* 35(7):1188–1195. doi:10.1249/01.MSS.0000074465.13621.37
- Hellard P, Avalos M, Lacoste L, Barale F, Chatard JC, Millet GP. 2006. Assessing the limitations of the Banister model in monitoring training. *J Sports Sci* 24(5):509–520. doi:10.1080/02640410500244697
- Vermeire K, Ghijs M, Bourgois JG, Boone J. 2022. The fitness–fatigue model: what's in the numbers? *Int J Sports Physiol Perform* 17(5):810–813. doi:10.1123/ijspp.2021-0494 [abstract-level]
- Ceddia, Bondell & Taylor (University of Melbourne; initials not checked). 2025. Mathematical modelling and optimisation of athletic performance: tapering and periodisation. arXiv:2505.20859 [preprint; source of the quoted fitted parameter values]
- Williams S, West S, Cross MJ, Stokes KA. 2017. Better way to determine the acute:chronic workload ratio? *Br J Sports Med* 51(3):209–210. doi:10.1136/bjsports-2016-096589
- Gabbett TJ. 2016. The training–injury prevention paradox. *Br J Sports Med* 50(5):273–280. doi:10.1136/bjsports-2015-095788
- Lolli L, Batterham AM, Hawkins R, et al. 2019. Mathematical coupling causes spurious correlation within the conventional acute-to-chronic workload ratio calculations. *Br J Sports Med* 53(15):921–922. doi:10.1136/bjsports-2017-098110 [record, no abstract]
- Impellizzeri FM, Tenan MS, Kempton T, Novak A, Coutts AJ. 2020. Acute:chronic workload ratio: conceptual issues and fundamental pitfalls. *Int J Sports Physiol Perform* 15(6):907–913. doi:10.1123/ijspp.2019-0864
- McLaren SJ, Macpherson TW, Coutts AJ, Hurst C, Spears IR, Weston M. 2018. The relationships between internal and external measures of training load and intensity in team sports: a meta-analysis. *Sports Med* 48(3):641–658. doi:10.1007/s40279-017-0830-z
- Buchheit M, Manouvrier C, Cassirame J, Morin JB. 2015. Monitoring locomotor load in soccer: is metabolic power, powerful? *Int J Sports Med* 36(14):1149–1155. doi:10.1055/s-0035-1555927
- Hader K, Rumpf MC, Hertzog M, Kilduff LP, Girard O, Silva JR. 2019. Monitoring the athlete match response: can external load variables predict post-match acute and residual fatigue in soccer? *Sports Med Open* 5:48. doi:10.1186/s40798-019-0219-7 [full text, first ~75 % read]
- Silva JR, Rumpf MC, Hertzog M, et al. 2018. Acute and residual soccer match-related fatigue: a systematic review and meta-analysis. *Sports Med* 48(3):539–583. doi:10.1007/s40279-017-0798-8 [abstract]
- Marqués-Jiménez D, Ramirez-Jimenez M, Izquierdo JM, et al. 2025. Recovery after an official soccer match: an analysis of markers of muscle damage and oxidative stress, and endocrine, neuromuscular and perceptual responses. *J Funct Morphol Kinesiol* 10(3):351. doi:10.3390/jfmk10030351 [abstract; amateur players]
- Tan B, Hu A, Zheng Y. 2025. The impact of weekly acceleration and deceleration loads on neuromuscular performance in soccer: a session-to-session analysis. *J Sports Sci Med* 24(4):851–860. doi:10.52082/jssm.2025.851 [abstract]
- Stanley J, Peake JM, Buchheit M. 2013. Cardiac parasympathetic reactivation following exercise: implications for training prescription. *Sports Med* 43(12):1259–1277. doi:10.1007/s40279-013-0083-4 [abstract]
- Seiler S, Haugen O, Kuffel E. 2007. Autonomic recovery after exercise in trained athletes: intensity and duration effects. *Med Sci Sports Exerc* 39(8):1366–1373. doi:10.1249/mss.0b013e318060f17d
- Jennings D, Cormack S, Coutts AJ, Boyd L, Aughey RJ. 2010. The validity and reliability of GPS units for measuring distance in team sport specific running patterns. *Int J Sports Physiol Perform* 5(3):328–341. https://opus.lib.uts.edu.au/bitstream/10453/16884/1/2010001370.pdf
- Varley MC, Fairweather IH, Aughey RJ. 2012. Validity and reliability of GPS for measuring instantaneous velocity during acceleration, deceleration, and constant motion. *J Sports Sci* 30(2):121–127. doi:10.1080/02640414.2011.627941
- Pasadyn SR, Soudan M, Gillinov M, et al. 2019. Accuracy of commercially available heart rate monitors in athletes: a prospective study. *Cardiovasc Diagn Ther* 9(4):379–385. doi:10.21037/cdt.2019.06.05
- Wright MD, Songane F, Emmonds S, Chesterton P, Weston M, McLaren SJ. 2020. Differential ratings of perceived match and training exertion in girls' soccer. *Int J Sports Physiol Perform* 15(9):1315ff. PubMed 32947260 [abstract]
- TrainingPeaks. The science of the TrainingPeaks Performance Manager. https://www.trainingpeaks.com/learn/articles/the-science-of-the-performance-manager/ [industry; source of the 42 d / 7 d defaults]

### Reused from SPORTS_SCIENCE.md / WEEK_PLANNING.md (verified there, not reopened by me)

[R4] Haddad 2017; [R5] Bok 2022 (Banister and Edwards formulas); [R6] Williams 2017 parameters; [R18, R19] Thorpe 2016/2017; [R20] McLean 2010; [R28] Shushan 2022; [R33] Impellizzeri 2021; [R50] Tanaka 2001; [R61] Martín-García 2018; [R62] Sánchez-Abselam 2026; [R68] Miguel 2022. From WEEK_PLANNING §1 and §6: Rønnestad 2011, Spiering 2021, Bosquet 2007, Mujika & Padilla 2000, Joo 2018.

### Not verified (do not cite as fact)

- "Monotony > 2.0" as Foster 1998's threshold (it is not in the abstract).
- The zone boundaries of Stagno's TRIMPMOD (weights come from secondary sources only).
- Hader 2019's "CK +30 % and CMJ −0.5 % per 100 m" regression: present in the paper, but I did not check how it was derived.
- Jennings 2010's "CV 77 % for a 10 m sprint at 1 Hz" (secondary source).
- Marchal et al. 2025 (*Sci Rep* 15:3706, https://doi.org/10.1038/s41598-025-88153-7), reportedly showing that a fatigue term improves fit but not prediction. Verified in the full text, Dec 2026 (research note 03): in two short-track datasets (7 and 14 athletes) the fatigue term improved the fit to the training data but not the prediction (p 0.57 and 0.41, cross-validation p > 0.40); the fatigue half-life in the data was 2–6 days; the fatigue and fitness parameters compensate each other and are not identifiable. Other sport, short series.
- Any validation of wrist optical HR during actual football.
- Any study of "rest after N hard days" in amateur football: none found.
