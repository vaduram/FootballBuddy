# Planning and recommendations: evidence review and proposed algorithms

Football Buddy, area: day recommendation, weekly plan with extras, training plans, FIFA 11+, load/readiness adaptation.
Prepared 2026-11-29. Read-only review of `D:/OSOBNI/FootballBuddy` (no files changed).

**Conventions**

- **Evidence level:** **A** = meta-analysis or RCT in footballers. **B** = observational football data (marked **[pro]** when only professional or elite). **C** = expert recommendation or club practice. **D** = our inference (an app default with no direct study).
- **Confidence** is *high*, *medium* or *low*, and refers to the claim as it is used here, not to the paper.
- **Checked** means I found the paper and read its abstract or the publisher/PMC page in this session. Full texts were read only where noted. A number marked *(secondary)* comes from a paper that cites the original, not from the original.
- **No injury-prediction claims.** FIFA 11+ effect sizes are quoted from trials as background for the product team. The player-facing texts below talk only about recovery, freshness and performance.

---

## 0. Summary for the product owner

1. **The current planner has no memory of the previous days.** The day type depends only on the days to and from a match plus today's readiness. If no match is known, *every* day comes out as "Main session: hardest day of the week". So three or seven hard days in a row are possible, and nothing in the code counts them. This is the biggest gap, and it is exactly the PO's example.
2. **"3 hard days in a row means a rest day is due" has no direct study.** It can be defended as a conservative app default from recovery time courses: match-related fatigue is not fully resolved at 72 h [Silva 2018], and professional teams avoid more than two to three demanding days in a row and taper before the match [Martín-García 2018; Oliveira 2019]. Proposal: after 2 hard days, at most light; after 3, recovery. Then personalise the limit from the player's own readiness after hard days. Indirect data added Dec 2026 (research note 10, confidence low to medium; no direct test exists): elite microcycle practice groups the demanding days (5–6 days in a row in one team) and then tapers [Buchheit et al. 2024, Sport Perform Sci Rep 218, narrative review by the authors' own description]; in 56 team seasons a day off on D+2 went with 2–3 times fewer non-contact injuries in 3- and 7-day turnarounds (observational) [Buchheit, Settembre, Hader, McHugh 2023, IJSPP 18(3):293–299, https://doi.org/10.1123/ijspp.2022-0146, abstract only]; a light day between two hard days raised the volume of high-speed running in juniors without hurting match readiness (Douchet, cited in Buchheit et al. 2024).
3. **"4 light sessions = 2 hard ones" holds only as a load *sum*.** sRPE (effort × minutes) adds up the same, but the literature does not support equal fatigue or equal adaptation. Intensity is the key variable for keeping fitness [Spiering 2021]. Next-day fatigue tracks *high-intensity* running [Thorpe 2015]. Sessions with the same load produce different adaptations [Vermeire 2022]. Proposal: track two separate numbers, **weekly load** (volume) and **hard days** (intensity). Only hard days count towards the rest-day rule.
4. **The weekly "load well above usual" check has a calendar artefact.** It compares the calendar week *to date* with the average of the 4 previous full weeks. On Monday the ratio is near 0, and a Saturday–Sunday–Monday block is split across two weeks. Replace it with a rolling 7-day sum compared with the player's usual 7-day sum from the previous 28 days (the two windows don't overlap). Keep it descriptive, with no risk zones [Impellizzeri 2020].
5. **The professional MD−n template transfers to amateurs only partly.** An amateur Tuesday session after a Sunday match is MD+2. The app currently labels that day "light" (DayPlanner) and also "day off" (ActivitySuggester), which conflicts with the team's real session. On team days the advice should be about the player's *own effort and extras*, not about replacing the coach's session.
6. **Extras are mostly right**: one strength session a week as the minimum, lower-body strength ≥ 3 days from a match, strength after the team session or ≥ 3 h apart (6 h is better; Dec 2026, decision P56). Proposed refinements: prefer **cycling or swimming over running** for extra conditioning when strength is a goal [Wilson 2012] (Dec 2026, counter-side: a newer meta-analysis of 43 studies found that the type of aerobic work did not decide the interference, cycling equalled running [Schumann 2022, Sports Med, https://doi.org/10.1007/s40279-021-01587-7, abstract only]; in 11 team-sport players cycling gave less time above 90 % VO2max (ES 1.21 for running) and more knee-extensor fatigue [Twist, Bott, Highton 2023, Eur J Appl Physiol 123(1):113–120, https://doi.org/10.1007/s00421-022-05053-8, abstract only]. Cycling stays as a gentler option, not as a better one for strength). Plan extras as clearly easy or clearly hard. Add a non-starter "top-up" on MD+1 [Martín-García 2018].
7. **The plans (pre-season, break, comeback) are fixed templates.** Proposal: anchor them to the player's own **pre-break baseline week**. Progress week to week only when the previous week was mostly completed and readiness held. Drop any fixed-percentage rule: the 10 % rule failed in an RCT [Buist 2008].
8. **FIFA 11+**: 2 sessions a week is the dose with the best support, and the app already uses it. Evidence in adult male amateurs is mixed: a positive cluster RCT for pre- plus post-training 11+ [Al Attar 2017], and a null trial of the predecessor "The11" [van Beijsterveldt 2012]. Dec 2026: the sentence leaves out Nuhu 2021 (positive, mean age 20 years) and Hammes 2015 (no effect, veterans), and Al Attar 2017 added part 2 on top of the full 11+ and reports odd numbers (0.081 against 0.324 injuries per 1000 h, from 26 against 82 injuries); the split programme (parts 1+3 before, part 2 after) was tested by Whalan 2019, which supports counting it as a full warm-up. Proposal: credit team-led warm-ups, offer a short post-training part 2, and keep the wording free of injury promises.

---

## 1. How the app recommends today (code audit)

All paths are in `D:/OSOBNI/FootballBuddy/Packages/AppCore/Sources/AppCore/`.

### 1.1 `DayPlanner.swift`: session type for today

- **Base rule** = days from and to the match, applied in order:
  - played today → recovery
  - match today → match day
  - MD+1 → recovery
  - MD−1 → activation
  - MD+2 → light
  - MD−2 → moderate
  - otherwise → **main** (also when no match is known at all)
- **Congestion:** if the last and next match are ≤ 4 days apart, every day between them is recovery (activation on MD−1).
- **Readiness:**
  - orange (exactly 1 component off) → one step down
  - red (≥ 2 off) → at most light
  - unknown → reason "not enough data"
- **Short night:** < 6 h → at most light.
- **Load:** `LoadTrend.isWellAbove` (ratio > 1.3) → at most moderate.
- **Team session today** only adds a reason line. It does not change the type.
- **Weaknesses:**
  - No memory of previous days (consecutive hard days, accumulated load, yesterday's session).
  - "Main" is the default for any day ≥ 3 days from a match, and its text says "Hardest day of the week". With no fixture, every day is "main".
  - The team schedule is ignored for the type, so a free day and a team-training day get the same type.
  - MD+1 is always recovery, even for a substitute who played 10 minutes.

### 1.2 `TargetLoad.swift`: today's load target

- The day type maps to a band of the player's "usual session", which is the median sRPE of rated **training** sessions in the last 42 days, or 450 AU while fewer than 3 are rated:
  - main: 1.0–1.25
  - moderate: 0.75–1.0
  - light: 0.45–0.7
  - activation: 0.3–0.5
  - recovery: 0–0.15
- If ≥ 3 past sessions fall on the same kind of day, the band narrows to that median ± 15 %, but stays inside the band.
- Red readiness keeps only the lower half of the band.
- **Weakness:** the target ignores what was done yesterday and this week. It inherits the "main every day" problem.

### 1.3 `Readiness.swift`: readiness and weekly load

- **Components:** check-in, sleep, resting HR, HRV.
  - Check-in deviates when its total is ≤ −1 SD below the player's 28-day mean (needs ≥ 10 entries).
  - Sleep deviates when the night is < 7 h or more than 1 h below the median.
  - Resting HR deviates when the 7-day average is more than 1 SD above the 30-day baseline.
  - HRV (chest strap, lnRMSSD) deviates when the 7-day mean is below the baseline mean − 1 SD.
- **Level:** green (0 deviations), orange (1), red (≥ 2).
- **`loadTrend`:** `thisWeek` = load of the **current calendar week so far**, `usual` = mean of the 4 previous calendar weeks. `isWellAbove` = ratio > 1.3. *Phase (a), 29 Nov 2026: now the rolling last 7 days vs the mean 7-day load of days 8–35 back (`lastSevenDays`, `usual`), unrated sessions excluded on both sides; 1.3 unchanged.* *4 Dec 2026 (Z6): estimated sessions count on both sides; the card marks them.*
- **Weaknesses:**
  - Week-to-date against full weeks makes the ratio rise through the week and reset every Monday.
  - Readiness counts only today's deviations. It does not notice a run of orange days.

### 1.4 `ActivitySuggester.swift`: weekly extras (opt-in)

- **Day labels:** MD+1 gets optional swimming, cycling or mobility for 20–25 min. MD+2 gets "day off".
- **Lower-body strength:** on days ≥ 3 days from both matches. MD−4/MD−3 are preferred, a team day gets a +0.5 score with the timing "after team training or ≥ 6 h apart", and two strength days must be ≥ 2 days apart.
- **Caps:**
  - strength: 1 per week (2 with ≤ 1 team session)
  - conditioning: 1 (0 with ≥ 3 team sessions)
  - upper body and core: 1
  - mobility: 3 (mobility sets up to 10 min and breathing don't count, MOBILITY.md decision 4)
- **Conditioning placement:** only on days without a team session, ≥ 2 days before and ≥ 3 days after a match. Intervals only with ≤ 1 team session.
- **Readiness:** red today → only mobility. Orange or a short night → nothing hard today. Load well above → no strength and no intervals.
- **Weaknesses:**
  - No check of the hard-day pattern it creates. A strength session after a hard team day, followed by another team day, can make 3 hard days in a row.
  - Conditioning modality is not chosen with strength in mind.
  - DayPlanner says MD+2 = "light" while the suggester says MD+2 = "day off", so the two screens can contradict each other. *Decided 4 Dec 2026 (L12): the week plan follows Today. Its MD+2 note without team training reads "Two days after the match: a light session, technique and ball work." (no extra is suggested that day), and today's orange or short-night note comes first, because Today's advice uses the morning's data.*

### 1.5 `TrainingPlan.swift`: phase plans

- **Templates** set weekly counts of extras per slot and a minutes scale:
  - pre-season 3–6 weeks: base → build → sharpen, last week ×0.7
  - in-season: maintain
  - break: recharge, then keep fit
  - comeback 2–4 weeks: ease in → rebuild → back to normal
- **Suggestion from fixtures:**
  - next match ≤ 21 days → in-season, or comeback if 14+ days without football
  - 22–49 days → pre-season
  - further away → break
- **Easing:** readiness or high load removes conditioning and intervals and shortens minutes.
- **Weaknesses:**
  - Progression is by calendar week only. It does not depend on what the player completed, their pre-break level, or their fitness marker.
  - Comeback length = days off / 7, clamped to 2–4 weeks, with no load anchor.

### 1.6 `WarmUp.swift` + `WeeklySchedule.swift`: FIFA 11+

- **Dose:** 2 sessions per week (`sessionsPerWeek = 2`).
- **Reminders:** before each team training (2 h before, not before 07:00). Match days are skipped. Once 2 completions are logged in the week, no more reminders that week. *Decided 4 Dec 2026 (L13): a training at 09:00 or earlier is reminded at 20:00 the evening before, as the two rules cannot both hold for it. The week's dose, team-led weekdays, a break's pause and rest days are judged by the training's day.*
- **Before a match:** parts 1 and 3 only. Part 2 after training now counts toward a full session when parts 1 and 3 came before that training (see R12).
- **Weaknesses:**
  - The player cannot record that the team did the warm-up, so they get reminded anyway.
  - No post-training option.
  - Part 2 levels never progress on their own.

---

## 2. Evidence by topic

### 2.1 In-season microcycle by match-day offset

| Finding | Source | Level / confidence |
|---|---|---|
| EPL one-match weeks: MD−5 (second training day) had the highest values on every load variable, MD−1 the lowest. | Akenhead 2016 [pro] | B, high |
| Spanish pro team: load declined MD−4 > MD−3 > MD−2 > MD−1 (ES 0.4–3.1). Accelerations and decelerations reached 71–72 % of match values on MD−4, 62–69 % on MD−3 and 56–61 % on MD−2. Non-starters' compensatory MD+1 session reached 80–86 %. The weekly CV of sessions was large (41–45 % on MD−4/MD−3, 79 % on MD+1 recovery). | Martín-García 2018 [pro] | B, high |
| Dutch Eredivisie: load fell as match day approached. Running fell from 52 % (MD−4) to 20 % (MD−1) of match values, HSR from 38 % to 15 %, total distance from 67 % to 35 %. | Stevens 2017 [pro] (percentages read from an abstract copy with broken formatting) | B, medium |
| Elite European team, sRPE (AU): MD+1 34, MD−5 332, MD−4 334, **MD−3 342**, MD−2 274, MD−1 212. So MD−2 ≈ 80 % and MD−1 ≈ 62 % of the peak day. Note that **three consecutive days (MD−5..MD−3) had similar sRPE**. | Oliveira 2019 [pro] (article corrected in 2024; values not re-checked against the correction) | B, medium |
| EPL: in one-match weeks training load was reduced over the 3 days before the match. Daily load was similar in one- and two-match weeks; the match adds the extra load. | Anderson 2016 [pro] | B, high |
| Portuguese 1st/2nd/3rd division teams: all reduced load on MD−1, but the levels distributed the week differently. The authors say different "periodisation" models emerge by competitive level. | Coutinho 2024 [pro + semi-pro] | B, medium |
| Portuguese regional amateur team (n = 24, age 22): daily and weekly loads differed by position (central defenders most). Mostly accelerations, decelerations and very-high-speed running. | Miguel 2022 [amateur] | B, medium |
| Six-week elite mesocycle quantified with GPS and RPE (only design details checked). | Owen 2017 [pro] | B, low (findings not read) |

**Recovery after a match.** Fatigue markers are substantially altered right after a match, and **72 h is not long enough to restore all of them** [Silva 2018, meta-analysis] (A for the time course, high confidence). In female players, performance had recovered at 72 h while muscle-damage markers were still raised [Sports Med Open 2022, female meta-analysis, abstract snippet only] (B, medium).

**Recovery strategies.** Only 5 RCTs in (semi-)professional men could be pooled. Compression, cold water and sleep hygiene helped CMJ and muscle-damage markers but not sprint or MVC [Altarriba-Bartes 2020]. More exactly: 69 players, and the methods are mixed in the analysis (3 of the 5 studies tested compression garments, 1 cold water immersion, 1 an acute sleep hygiene strategy), so the effect cannot be assigned to one method [Altarriba-Bartes 2020, PLoS One 15(10):e0240135, https://doi.org/10.1371/journal.pone.0240135]. Active recovery (easy cycling, running or swimming) has mixed evidence, as already covered in `WEEK_PLANNING.md` §3.

**What transfers to amateurs** (D, medium):
- the *shape* (load falls over the last 2 days before the match),
- the post-match need of about 48–72 h before the next very demanding session,
- MD+1 low for players who played most of the match.

What does not transfer:
- Five to six training days a week.
- The fact that pro training days are moderate *relative to the match*. In Oliveira 2019 a typical training sRPE was ~330 AU, while an amateur team session at RPE 6–7 × 90 min is 540–630 AU. Amateur team sessions are therefore relatively "harder" than pro sessions.
- With 2 sessions a week, a Sunday-match amateur trains on MD+2 or MD+3 and MD−3 or MD−2 (Tue/Thu or Wed/Fri). Only one of these two sessions can be the "main" day.

### 2.2 Concurrent strength and endurance, timing, minimum dose, cross-training

- **One strength session a week maintained** in-season strength, jump and 40-m sprint for 12 weeks in professional players who had trained twice a week in pre-season. One session every second week did not maintain strength and sprint *(secondary)* [Rønnestad 2011] [pro] (A/B, high for pros).
- **Minimal dose:** 1 session a week maintains 1RM strength for 8–32 weeks, and intensity is the key variable [Spiering 2021, narrative review] (C, medium-high). The endurance figure of "2 sessions a week at maintained intensity" is *(secondary)*.
- **Football strength training:** high-intensity resistance training appears more effective than moderate (hypertrophy-type) training. Concurrent training combines best when explosive strength is paired with high-intensity endurance [Silva, Nassis, Rebelo 2015, review] (C, medium).
- **Recovery between strength and aerobic work:**
  - Amateur rugby players, 7 weeks, strength always before aerobic work. **6 h** between them gave strength gains similar to strength-only training. **24 h** gave the largest VO2peak gain. 0 h was "not optimal" [Robineau 2016] (A, small groups, medium).
  - A 2026 narrative review of 13 team-sport studies concludes that "separating ST and ET sessions by at least six hours appears sufficient". Order may matter less than recovery: one football study found no effect of order [Tundidor-Duque 2026] (C, medium).
- **Cycling vs running:** strength training combined with **running, but not cycling**, reduced hypertrophy and strength gains. Interference grew with the frequency and duration of endurance work [Wilson 2012, meta-analysis of 21 studies, mostly not football] (A for the general population, medium for football).
- **Recreational football as conditioning:** it raised VO2max by 3.51 mL/kg/min compared with other training models and had a large effect compared with no exercise (ES 1.46) [Milanović 2015, 17 studies, mostly untrained people] (A, high for untrained people). *Inference:* for amateurs with 2–3 football exposures a week, the team sessions already provide much of the aerobic stimulus, so extra conditioning matters most for players with ≤ 2 team exposures and during breaks.
- **Swimming as recovery** was not tested on its own in any study I found. It is acceptable as easy cross-training on the grounds of low impact and low eccentric load (D, low).

### 2.3 Periodisation for amateurs: pre-season, detraining, comeback, progression

- **Pre-season length:**
  - Mohr et al. recommended **3–5 weeks** of preparation after the 2020 lockdown, with load rising from moderate to high intensity and exhausting loads avoided *(secondary table)* [Mohr 2020] (C, medium).
  - Typical pro pre-seasons are 4–6 weeks (`WEEK_PLANNING.md` §6, not re-checked).
- **Detraining:**
  - In 12 studies, breaks of 2–12 weeks (11 of 12 lasted 2–6 weeks) worsened body composition and fitness (VO2max, Yo-Yo IR, jump, sprint, repeated sprints). Off-season programmes only partly mitigated VO2max and repeated-sprint losses [Clemente 2021] (A, high).
  - Semi-professional Korean players: 2 weeks of complete rest markedly reduced Yo-Yo IR2 and repeated-sprint performance [Joo 2018] (B, medium). Reduced-volume high-intensity training maintained them, but those figures are *(secondary)*.
- **Taper:**
  - Across sports, a **2-week taper with volume reduced by 41–60 %** and intensity unchanged was the most effective [Bosquet 2007, meta-analysis, mostly individual sports] (A, medium for football).
  - In professional football, taper weeks cut session duration by 21.7 % and frequency by 18.8 % with no change in intensity. Larger load reductions went with more sprints and more high-intensity running in matches [Fessi 2016] [pro] (B, medium).
- **Progression rate:** a graded 13-week "10 % rule" programme gave the same injury incidence as a standard 8-week programme (20.8 % vs 20.3 %) in 532 novice runners [Buist 2008, RCT] (A). It is quoted here only to show that a fixed percentage has no special standing. I found no study that sets the weekly progression rate for amateur footballers (D).

### 2.4 Data-driven decision rules

- **Subjective measures** reflected acute and chronic training load more sensitively and consistently than common objective measures [Saw 2016, systematic review] (A for monitoring, high). This supports keeping the check-in central.
- **Elite players, 17 days:** daily changes in **perceived fatigue (r = −0.51)** and **lnRMSSD (r = −0.24)** tracked daily high-intensity running. Soreness, sleep quality and HR recovery did not [Thorpe 2015] [pro, n small] (B, medium).
- **HRV-guided training:**
  - Endurance athletes: a medium effect on submaximal physiological markers (g = 0.296), a small and non-significant effect on performance and VO2peak, and fewer non-responders [Düking 2021] (A in endurance, medium).
  - A second meta-analysis found HRV-guided training better at keeping vagal HRV [Manresa-Rocamora 2021].
  - **I found no RCT of HRV-guided training adjustment in football or another team sport** (absence of evidence, medium). The only football RCT found guided *recovery*, not training, in a small regional journal.
- **Monotony and strain:** Foster defined monotony as the weekly mean ÷ SD of daily load and strain as load × monotony. In 25 athletes, most illnesses followed excursions of strain above individual thresholds [Foster 1998] (B, medium). This is the only quantitative "hard–easy" construct I found. It is not football-specific and was not validated as a rest-day trigger.
- **Accumulated load:**
  - EWMA with 7- and 28-day decay constants was proposed instead of rolling averages [Williams 2017, letter] (C).
  - ACWR has conceptual and statistical problems (mathematical coupling, arbitrary "sweet-spot" bands) and no sound evidence for load management [Impellizzeri 2020] (C/A-level critique, high).
  - Fitness–fatigue (Banister) model parameters should be interpreted with great caution. Sessions with similar load lead to different adaptations [Vermeire 2022, commentary], and the model has statistical flaws as a prediction tool [Marchal 2025] (C, medium). *Consequence:* use EWMA only as a smoothed description, never as a fitted individual prediction.
- **Polarised training:** in well-trained endurance athletes, a polarised distribution improved key endurance variables more than threshold, HIIT-only or high-volume training over 9 weeks [Stöggl & Sperlich 2014] (A in endurance, low for football). *Inference:* the "hard days hard, easy days easy" pattern fits the large within-week variation in pro football [Martín-García 2018].
- **Consecutive hard days:** I found **no football study that tests a rule like "rest after N hard days"** (absence of evidence, medium). The pieces that bear on it:
  - recovery takes 48–72 h or more after matches [Silva 2018],
  - pro teams put the demanding days in one block, then taper, with MD+1 and MD+2 very low [Martín-García 2018; Oliveira 2019],
  - Foster's monotony,
  - indirect data added Dec 2026: 5–6 demanding days in a row in elite practice, a day off on D+2 with fewer non-contact injuries (56 team seasons, observational), and a light day between two hard days in juniors (see summary point 2; Buchheit et al. 2023 and 2024).

### 2.5 FIFA 11+

| Finding | Source | Level / confidence |
|---|---|---|
| Meta-analysis: FIFA 11 and 11+ together reduced overall injury risk (RR 0.75, 0.57–0.98). **11+ alone: −39 % (IRR 0.61, 0.48–0.77)**. FIFA 11 alone: no documented effect. | Thorborg 2017 | A, high |
| Young female players (13–17, n = 1892): lower risk of overall injuries (about −30 %), overuse injuries, and severe injuries (about −50 %). The primary lower-extremity outcome was not significant: RR 0.71 (0.49–1.03); all injuries RR 0.68 (0.48–0.98), overuse 0.47, severe 0.55 (checked Dec 2026, abstract; girls 13–17) [Soligard 2008, https://doi.org/10.1136/bmj.a2469]. | Soligard 2008 | A, high (youth females) |
| US college men: injury rate −46 % (RR 0.54, 0.49–0.59), time loss −28.6 %, 2–3 times a week. | Silvers-Granelli 2015 | A, high (college) |
| **Adult male amateurs:** pre-training 11+ (20 min) plus post-training 11+ (10 min) reduced injuries more than pre-training alone. | Al Attar 2017 | A, medium (one trial) |
| **Adult male amateurs:** "The11" (the predecessor, not 11+) gave no overall difference in injury incidence or severity at 71–73 % compliance. Fewer knee injuries. | van Beijsterveldt 2012 | A, high (for The11) |
| Adherence: teams completed 11+ in 77 % of sessions (**mean 1.3 sessions a week**). Players with high compliance had more than a third lower risk than those with intermediate compliance. | Soligard 2010 (youth females) | B, medium |
| High vs low adherence: IRR 0.43 (0.19–1.00), borderline. | Steffen 2013 (youth females) | A/B, medium |
| Dose–response in youth: **10–15-min bouts, 2–3 times a week, 30–60 min a week** had the largest effect. Frequency was a significant moderator. | Steib 2017 (youth, all NMT programmes) | A, medium for adults |

**Transfer to adult amateurs.** The effect is clearest in youth, female and college players. For adult male amateurs there is one positive trial (Al Attar), one positive trial in players with a mean age of 20 years (Nuhu 2021, PLoS One 16(5):e0251839, https://doi.org/10.1371/journal.pone.0251839), one null trial of the predecessor programme (van Beijsterveldt) and one null trial in veterans (Hammes 2015, J Sports Sci 33(9):873–881, https://doi.org/10.1080/02640414.2014.975736, abstract only); rescheduling part 2 reduced injury burden and increased compliance in semi-professionals (Whalan 2019, Scand J Med Sci Sports 29(12):1941–1951, https://doi.org/10.1111/sms.13532, abstract only). Two sessions a week is the dose with the most support. Confidence that 11+ "helps adult male amateurs": medium.

---

## 3. Shared building blocks (used by several recommendations)

These are the data the proposed rules need. Everything here is D unless a source is named.

**B1. Daily load series.**
- `L(d)` = sum of sRPE (RPE × minutes) of every session on day d, **matches included** (TargetLoad currently excludes matches from its median; keep that, but the daily series needs them).
- Logged extras without an RPE get kind defaults: mobility 2, easy swim or cycle 3, upper body/core 4, gym strength 6, intervals 8 (D, app defaults to be shown as "estimated").
- Basis for sRPE: SPORTS_SCIENCE.md [R1], [R3].

**B2. Hard day (intensity, not volume).** Day d is *hard* if any of these holds:
- (a) it contains a match of ≥ 45 min, or
- (b) a session with RPE ≥ 7 lasting ≥ 20 min, or
- (c) `L(d)` ≥ 0.65 × the player's median match sRPE (default match sRPE 8 × 90 = 720 AU until 3 matches are rated), or
- (d) a session with ≥ 15 minutes at ≥ 80 % of heart-rate reserve, rated or not (decided 4 Dec 2026, Z3).

The 0.65 is D. It is chosen so that an ordinary amateur team session at RPE 6 × 75 = 450 AU is *not* hard, while RPE 7 × 75 = 525 is.

**B3. Hard-day streak** `S` = number of consecutive hard days ending yesterday.

**B4. Rolling 7-day load and usual week.**
- `A7` = Σ L over the last 7 days, today included.
- `U7` = median of the 7-day sums ending on each of the 21 days before the current 7-day window (days −28…−8). This keeps the two windows from overlapping, as the critique of coupled ratios asks [Impellizzeri 2020].
- Shown as "this week vs your usual week", **never as a ratio with zones**.

**B5. Smoothed fatigue (optional, internal only).**
- `F` = EWMA of L with decay constant 7 days (λ = 2/(7+1) = 0.25). λ = 2/(N+1) is the usual EWMA convention; I could not confirm it in Williams 2017.
- It is used only to order days ("freshest day of the week") and **never shown as a score or prediction** [Vermeire 2022; Marchal 2025].

**B6. Personal recovery profile.**
- For each hard day in the last 120 days that has check-ins on the following mornings, record on which day k (1, 2, 3) readiness first came back green.
- `R` = the smallest k reached in ≥ 70 % of cases.
- Requires ≥ 8 hard days with data. Default R = 2 (≈ 48 h, consistent with recovery taking 48–72 h or more [Silva 2018]).
- Basis for using the check-in: Saw 2016, Thorpe 2015.

**B7. Week shape.** The team schedule (`WeeklySchedule`) and fixtures project each future day to one of: match, team day, or free day. A team day's expected load is the player's median for that weekday's session.

---

## 4. Recommendations

Each item uses the same structure: Current → Proposed algorithm → What the player sees → Evidence → Pitfalls.

### R1. Day recommendation: from "type" to "intensity ceiling + reason"

**Current.** A fixed table by MD offset, adjusted by today's readiness and the 1.3 load rule. Days ≥ 3 from a match, or any day with no match known, are "main" (hardest day of the week).
**Weakness.** No memory. Seven "main" days in a row are possible. Team days and free days are treated the same. Amateur MD+2 team sessions are labelled "light".

**Proposed algorithm.** Compute an *intensity ceiling* for today in 5 steps. Each step can only lower it (except step 1, which sets it). Every step that applies adds one reason with numbers.

1. **Fixture base** (keep the current table, with changes):
   - MD → match day.
   - MD+1 → recovery. **Exception:** if the last match's recorded minutes were < 45, or its sRPE was < 50 % of the player's median match sRPE, the ceiling is "moderate (optional top-up)". Non-starters' MD+1 compensatory sessions in pros reach 80–86 % of match accelerations [Martín-García 2018] (B [pro]).
   - MD−1 → activation. MD−2 → moderate.
   - MD+2 → **if a team session is scheduled: "team session at moderate personal effort"**, otherwise light/rest.
   - Otherwise:
     - team day: main if it is the team day closest to MD−3/MD−4, else moderate;
     - free day: "moderate, optional" (not "main"). A free day becomes "main" only when the weekly plan places a hard extra there (R5).
   - **No fixture known** → as above. Team days are main or moderate by alternation; free days are optional.
   - Congestion (≤ 4 days between matches) → keep the current rule.
2. **Hard-day streak** (R3): S ≥ 2 → at most light. S ≥ 3 → recovery.
3. **Accumulated load:** A7 > 1.3 × U7 → at most moderate, and no hard extras. The 1.3 is the existing app default and descriptive only.
4. **Readiness** (keep the current rule): orange → one step down, red → at most light, night < 6 h → at most light. **Add:** red on 2 consecutive mornings, or orange/red on ≥ 3 of the last 5 mornings → recovery today and a note on the week (R13).
5. **Team-day wording:** if the ceiling ends below the team session's expected intensity, do not tell the player to skip it. Say how to adjust: "train, but drop out of the last high-intensity game / keep the extras off / tell the coach you're at 70 %". The app must not override the coach.

**Adaptation over time.**
- The fixture base learns which weekday is the team's hard day: median sRPE per weekday over 6 weeks; the highest becomes "main".
- Step 2 uses the personal recovery profile R (R3).
- The median match sRPE and the minutes threshold are personal.

**What the player sees.**
- "Tuesday: team training at moderate effort. It's 2 days after Sunday's match (78 min, effort 8). Do the session, but leave out extras today."
- "Today: easy or rest. You've had 3 hard days in a row (Sat match, Sun 5-a-side, Mon gym). Your check-ins usually take 2 days to recover after a hard day."

**Evidence and confidence.**
- Fixture base: B [pro], medium for the shape.
- MD+2 team-day handling and the free-day default: D, medium (it removes a known contradiction).
- Step 2: D built on B evidence, low-medium.
- Step 4 addition: D, low.

**Pitfalls.**
- Needs RPE ratings. Without them the hard-day test falls back to (a) matches and (b) watch HR: HR > 85 % HRmax for ≥ 15 min as a proxy (D).
- Missing fixtures make every day "no match known". Keep prompting for fixtures.
- Do not let several reasons stack into a wall of text. Show the strongest one and offer the rest behind "why".

### R2. Today's load target (`TargetLoad`)

**Current.** Bands relative to the median training session. Personal same-day median ± 15 %. Red readiness keeps the lower half.
**Weakness.** It knows nothing about yesterday or this week. The MD−1 band of 0.3–0.5 is lower than pro data (see below), but fine for a solo activation.

**Proposed algorithm.**
- Keep the bands and personalisation, but compute them for the **ceiling from R1**, so streak and load caps flow through.
- Add a weekly cap: the target's upper bound ≤ max(0, 1.3 × U7 − (A7 − today's load so far)). The remaining "room" in the week can only shrink the target, never raise it.
- For MD−2 and MD−1 *team* sessions use pro ratios as a ceiling: MD−2 ≤ 0.8 × the player's main-day median, MD−1 ≤ 0.65 × it. These come from Oliveira 2019 sRPE: MD−2 274/342 = 0.80 and MD−1 212/342 = 0.62 (B [pro], one team, medium-low). Keep 0.3–0.5 for a solo activation.

**Adaptation.** As now (same-kind-of-day medians), plus the weekly room from the player's own U7.

**What the player sees.** "Target today 250–320 (about 45 min at effort 5–6). Lower than usual because this week is already at 1,450 against your usual 1,300."

**Evidence.**
- Taper shape: B [pro], medium.
- Weekly room: D, low-medium.

**Pitfalls.**
- Do not show a number that implies precision. Round to 10 and keep the range wide.
- If A7 has a match, the target on MD+2/MD+3 will often be "small". Make sure the text says *why* (the match counts), or players will think the app is broken.

### R3. "Rest day due" from consecutive hard days (the PO's example)

**Current.** None.
**Weakness.** Three or more hard days in a row get no comment unless readiness happens to drop.

**Proposed algorithm.**
- **Default limit:** S ≥ 2 → light at most. S ≥ 3 → recovery/rest recommended. This applies on any day that is not a match day.
- **Match day** with S ≥ 2: show "the match is today; tomorrow is a rest day" and pre-set tomorrow to recovery.
- **Personalisation via R (B6):**
  - R ≤ 1 (the player's check-ins are back to green the morning after ≥ 70 % of hard days, with ≥ 8 cases) → raise the limits by one: 3 → light, 4 → recovery.
  - R ≥ 3 → lower them: after 1 hard day → moderate at most, after 2 → recovery.
- **Weekly check:** if the projected week (B7) contains a block of ≥ 3 hard days, the weekly plan (R5) highlights it and moves extras away from it before the player even gets there.
- **Monotony (secondary signal, internal):** if the last 7 days have monotony > 2.0 (Foster's weekly mean ÷ SD of daily load) **and** A7 > U7, recommend making one day clearly easy. The 2.0 is D. Foster 1998 defines the construct but gives no football threshold. Show it as "your days have all been similar and fairly hard".

**What the player sees.** "Rest day recommended: 3 hard days in a row (match Sat, futsal Sun, gym Mon). Hard football usually takes 2–3 days to recover from fully. Easy movement is fine."

**Evidence and confidence.**
- No direct test exists (D).
- Supporting evidence:
  - matches leave residual fatigue at 72 h [Silva 2018] (A),
  - pros taper after the demanding block and keep MD+1/MD+2 very light [Martín-García 2018; Oliveira 2019] (B [pro]),
  - perceived fatigue tracks high-intensity load day to day [Thorpe 2015] (B [pro]).
- Note that Oliveira's team had **3 consecutive days of similar sRPE (MD−5..MD−3)**. Pros do string 3 days together, but at about 40 % of match sRPE. That is why B2 defines "hard" relative to the match.
- Overall confidence that the default is sensible: medium. That it is optimal: low.

**Pitfalls.**
- It is too conservative for very fit players and too lax for unfit ones. That is why R exists, but R needs months of check-ins.
- Futsal or 5-a-side games recorded as "training" must count as hard (B2b or c), not be lost.
- The rule must not shame the player. "Recommended", never "you must".

### R4. "4 light sessions = 2 hard ones?" (load equivalence)

**Current.** All load is summed as sRPE. There is no intensity dimension.
**Weakness.** It invites the equivalence the PO asked about.

**Answer.**
- **As a volume sum, yes.** 4 × (45 min × RPE 4) = 720 AU = 2 × (60 min × RPE 6). Weekly sRPE is a reasonable description of how much the player did [SPORTS_SCIENCE.md R1, R3].
- **As fatigue, recovery need or fitness stimulus, no.** The literature does not support the equivalence:
  - intensity is the key variable for maintaining fitness [Spiering 2021],
  - day-to-day fatigue and HRV follow *high-intensity* running, not total volume [Thorpe 2015],
  - sessions with similar load produce different adaptations [Vermeire 2022],
  - in endurance athletes the intensity distribution, not just the total, determines adaptation [Stöggl & Sperlich 2014].

**Proposed algorithm.**
- Keep two separate numbers everywhere:
  1. **weekly load** (A7 vs U7) for "how much",
  2. **hard days this week** (count by B2) for "how hard".
- Light days add to load but **never** to the hard-day streak or the hard-day count.
- No conversion factor between them.
- *Adaptation:* the player's usual hard days per week (median over 6 weeks) becomes the reference. A week with ≥ usual + 2 hard days gets a note even if its load is normal. A week with 0 hard days and normal load gets "you kept moving but nothing was hard; one hard session keeps your speed and fitness" (in-season, when no match was played).

**What the player sees.** "This week: load 1,320 (usual 1,300), but only 1 hard day (usual 3). Easy sessions add up to the same load but don't keep your speed the way hard ones do."

**Evidence.** A/B for "intensity matters", medium-high. The two-number design is D, medium.

**Pitfalls.**
- The RPE scale is not linear in physiological stress (heart-rate TRIMP weights high intensity exponentially; SPORTS_SCIENCE.md chapter 1). Do not promise that sRPE totals mean "equal stress".
- Players gaming the hard-day count by rating everything 7: show the RPE distribution in the session list.

### R5. Weekly plan with extras (`ActivitySuggester`)

**Current.** The rules in §1.4.
**Weakness.** Extras are placed without checking the hard-day pattern they create. Conditioning modality ignores the strength goal. MD+2 is shown as "day off" while DayPlanner says "light".

**Proposed algorithm.** Keep all current spacing rules and add the following.

1. **Projection.** Build the week with B7. Mark team days with their expected hard/not-hard status (B2 on the median of that weekday's session).
2. **No 3-hard-day blocks.** A hard extra (lower-body strength or intervals) may not create S ≥ 3 at any point of the projected week. With R ≤ 1 the limit is S ≥ 4.
3. **Strength:**
   - Minimum 1 a week in season [Rønnestad 2011; Spiering 2021]. 2 a week if team exposures ≤ 2 or the player set a strength goal (WHO: muscle-strengthening on ≥ 2 days a week for adults, already cited in WEEK_PLANNING.md §1).
   - Placement priority:
     - (a) the same day as the hardest team session, *after* it ("high-low", keeping hard days together; Rangers practice in WEEK_PLANNING.md §1, C);
     - (b) a free day ≥ 3 days from both matches, not adjacent to two hard days;
     - (c) if the gap to the team session is < 6 h, show "after training or ≥ 3 h apart (6 h is better)" [Robineau 2016; Tundidor-Duque 2026; the 3 h minimum follows Schumann 2022, where the loss of explosive strength was not significant with 3 h or more between the sessions (a subgroup result: reasonable, not proven; GYM.md), decision P56].
4. **Conditioning modality:** when a strength session is in the same 24 h or strength is a goal, offer **cycling or swimming before running** for conditioning [Wilson 2012]. Running intervals are still offered when the goal is football-specific speed endurance.
5. **Easy or hard, not in between:** extras are either easy (RPE ≤ 4, counted as light) or one clearly hard session (intervals RPE ≥ 7). No "moderate" extras.
   - Basis: inference from the large within-week variation in pro football [Martín-García 2018] and from polarised training in endurance [Stöggl & Sperlich 2014]. D, low-medium.
6. **Weekly room:** the projected A7 including extras must stay ≤ 1.3 × U7. Extras drop in order mobility < upper body < conditioning < strength (strength last, because 1 a week is the minimal dose).
7. **Rest day:** keep at least 1 full day a week with no team session and no hard extra. It is placed on MD+1, or MD+2 when no team session falls on it (D; pro teams keep MD+1/MD+2 very low [Oliveira 2019]).
8. **Consistency fix:** when MD+2 has a team session, the suggester says "team training: no extras today" instead of "day off". DayPlanner shows the same message.
9. **Non-starter top-up (MD+1, optional):** if the player played < 45 min, offer 20–25 min of cycling or running intervals at RPE 6–7 on MD+1 instead of recovery [Martín-García 2018: compensatory MD+1 at 80–86 % of match acc/dec in pros] (B [pro], medium for the idea).

**Adaptation.**
- The app learns which suggested extras the player actually does (`ActivityLogEntry`). After 3 dismissals of the same kind on the same weekday, it moves that kind to another day.
- Weekday hard-status comes from the player's own session medians.

**What the player sees.** "Wednesday: gym (legs), after team training, or at least 6 hours apart. Wednesday is already your hard day, so keeping the gym on it leaves Thursday and Friday easy before Sunday."

**Evidence.**
- Strength dose: A/B [pro], high.
- Timing: A (small trial) + C, medium.
- Modality: A (general population), medium.
- Polarised extras: D, low-medium.

**Pitfalls.**
- Players without a gym get "home strength" (Nordics, split squats, calf raises). Its load is lower, so use kind default RPE 5.
- Two-match weeks: no lower-body strength unless a day is ≥ 3 days from both matches. The current rule already covers this.

### R6. Post-match recovery days (MD+1, MD+2) personalised by match exposure

**Current.** MD+1 recovery (optional easy swim, cycle or mobility). MD+2 light (DayPlanner) or day off (suggester), the same for everyone.

**Proposed algorithm.**
- **Exposure:** minutes and sRPE of the last match (watch session).
- **Played ≥ 60 min** or match sRPE ≥ 80 % of median:
  - MD+1: recovery, easy movement optional.
  - MD+2: moderate at most; a team session is allowed at moderate effort.
  - No hard extras until 72 h after the match. Lower-body strength as now (≥ 3 days).
- **Played 45–59 min:** as above, but MD+2 can be main if readiness is green.
- **Played < 45 min:** MD+1 is "optional top-up" (R5.9). MD+2 is normal.
- **Personal:** use R (B6). If the player's check-ins after matches are typically still off on MD+2 (≥ 70 % of ≥ 6 matches), keep MD+2 at light even with a team session ("do the session at easy effort").

**What the player sees.** "Day after the match (85 min, effort 8): rest or 20 minutes of easy cycling. Both are fine; studies don't show that easy movement beats rest."

**Evidence.**
- 72 h time course: A, high.
- Minutes-based split: B [pro], medium.
- Active vs passive recovery: mixed (A/B), so present both as equal options.

**Pitfalls.**
- Match minutes from the watch can include warm-up and half-time. Use active seconds.
- Amateurs often have physical jobs. The MD+1 recovery recommendation cannot account for that unless the check-in shows it.

### R7. Pre-match taper (MD−2, MD−1)

**Current.** MD−2 moderate, MD−1 activation. Mobility of at most 15 min on MD−1.

**Proposed algorithm.**
- Keep the types.
- Add the ratios from R2 for team sessions (MD−2 ≤ 0.8, MD−1 ≤ 0.65 of the player's main-day median).
- On MD−1 activation for a solo player: 15–25 min with 4–6 short accelerations (RPE 4–5). The activation band stays as now.
- **Block rule:** no hard extras from MD−2 on (already true for strength via the 3-day rule; extend it to intervals: ≥ 3 days, as now).
- **Before an important match** (player flag "big game"): the 7 days before aim for A7 ≈ 0.8 × U7 with intensity kept, i.e. one hard team day and fewer extras.
  - Basis: Fessi 2016 [pro]: about −20 % duration and frequency with intensity kept went with more high-intensity match activity. Bosquet 2007: 41–60 % over 2 weeks in individual sports.
  - Evidence: B [pro] + A (other sports), medium-low for amateurs.

**What the player sees.** "Friday (2 days before the cup match): normal session but shorter, about 45 min. Keeping intensity and cutting volume is what pro teams do in the last days before a match."

**Pitfalls.**
- Amateurs rarely train on MD−1. Most of the taper is "don't add extras".
- Do not tell players to skip a team session on MD−2.

### R8. Pre-season plan

**Current.** 3–6-week template of extras counts: base → build → sharpen (last week ×0.7). Calendar-driven.

**Proposed algorithm.**
- **Inputs:**
  - weeks to the first league match (fixtures),
  - **baseline B** = median weekly load of the last 4 in-season weeks before the break; if unknown, a typical amateur week ≈ 2 × 450 + 720 ≈ 1,600 AU (D),
  - current U7,
  - fitness marker (HR at 8 km/h from `TrainingStatus`, or the fitness test).
- **Length:** 4–6 weeks when the calendar allows (3 weeks minimum, as now).
  - Basis: Mohr 2020 recommends 3–5 weeks after a ~2-month lockdown; typical pro pre-season is 4–6 weeks (WEEK_PLANNING.md). C, medium.
- **Weekly load targets:**
  - Week 1 = max(U7, 0.6 × B).
  - Each next week ≤ 1.3 × the average of the previous 4 weeks (app default, the same 1.3 as elsewhere; *not* an injury threshold), rising toward 1.0–1.1 × B.
  - Final week before the first league match: extras volume −30 to −40 %, intensity kept (Fessi 2016; Bosquet 2007).
- **Intensity sequence:**
  - weeks 1–2: aerobic base plus 2 strength sessions a week (re-introduction),
  - from week 3: intervals or speed allowed (as the current "build"),
  - Mohr 2020: moderate → high intensity, avoid exhausting loads.
- **Progression gate:** move to the next week's target only if the previous week reached ≥ 70 % of planned extras **and** had ≤ 1 red-readiness day. Otherwise repeat the week's focus and say why. If the calendar runs out, the final week still tapers.

**Adaptation.**
- B is personal.
- The gate uses the player's completion and readiness.
- The fitness marker is shown at the start and end ("HR at 8 km/h: 168 → 162 bpm").

**What the player sees.** "Pre-season week 3 of 5: up to about 1,500 this week (last week 1,250). You did 5 of 6 planned sessions and your check-ins held, so the plan moves on."

**Evidence.** C + D. Detraining and the need to rebuild: A (Clemente 2021). Progression numbers: D, low-medium.

**Pitfalls.**
- Friendlies are matches, so they count as hard days (B2a).
- Amateurs often start pre-season late. If < 3 weeks remain, say honestly that the plan is compressed and drop the build week, not the taper.

### R9. In-season plan

**Current.** Maintain: strength 1 (2 with ≤ 1 team session), conditioning 0–1, upper body 1, mobility 2.

**Proposed algorithm.**
- Keep the counts and add:
  - **Two-match weeks:** conditioning 0, strength only if a day is ≥ 3 days from both matches, otherwise skip. Show "two matches carry this week's load". Basis: Anderson 2016 [pro] (daily training similar, total load higher with two matches).
  - **Low-exposure weeks** (no match, e.g. a free weekend, and ≤ 1 team session): offer one hard conditioning session (intervals or a small-sided game). Intensity is key for maintenance [Spiering 2021].
  - **Strength minimum** stays at 1 even when easing for load. This matches the current `ease()`.
- **Adaptation:** R4's hard-day count. If the player's last 3 weeks had ≤ 1 hard day a week with no matches, suggest the low-exposure option.

**What the player sees.** "Two matches this week (Wed cup, Sun league): no extra running, gym only on Friday if your legs feel fine."

**Evidence.** A/B [pro], medium-high for the strength minimum. Two-match handling: B [pro] + D, medium.

**Pitfalls.**
- Cup fixtures are often not in the calendar. Use recorded matches as soon as they exist.

### R10. Winter break / off-season plan

**Current.** Week 1 recharge (conditioning 1, mobility 2, ×0.8), then keep fit (strength 1, conditioning 2 with intervals, upper body 1, mobility 1). Team paused.

**Proposed algorithm.**
- **Break length** L (weeks to the pre-season start):
  - L ≤ 3: 1 week off (mobility optional), then keep fit.
  - L 4–8: up to 2 weeks off, then keep fit.
  - L > 8: 2 weeks off, keep fit, then a pre-season plan in the last 4–6 weeks (as now, `preseasonLeadDays` = 35).
- **Keep fit:**
  - **2 high-intensity conditioning sessions a week** (e.g. 4 × 4 min at RPE 8, or small-sided games),
  - 1–2 strength sessions,
  - volume can drop as long as intensity stays.
  - Basis: Spiering 2021 (intensity key; 2 sessions a week *(secondary)*); Joo 2018 (reduced-volume HIIT maintained fitness better than rest *(secondary)*); Clemente 2021 (programmes only partly offset losses). A/B, medium.
- **Drift check:** if the player logs nothing for ≥ 10 days during keep fit, switch the following pre-season to start at 0.5 × B instead of 0.6 × B, and say why.

**Adaptation.** Completion-based, as in R8. The fitness marker is compared before and after the break.

**What the player sees.** "Winter break, week 3: two short hard sessions this week keep most of your running fitness. Two weeks of nothing at all cost players clearly measurable fitness in studies."

**Pitfalls.**
- Indoor futsal leagues in winter: if the player records matches, the break plan should notice and switch to in-season.
- Do not shame players for taking the break off.

### R11. Comeback plan (back after ≥ 2 weeks without football)

**Current.** Length = days off / 7, clamped to 2–4 weeks. Templates ease in → rebuild → back to normal with minute scales.

**Proposed algorithm.**
- **Length by days off D:**
  - 14–20 → 2 weeks
  - 21–41 → 3 weeks
  - ≥ 42 → 4 weeks, followed by pre-season logic if the league has not started
  - Basis: Mohr 2020's 3–5 weeks after ~8 weeks off (C), scaled down for shorter breaks (D).
- **Weekly load targets relative to baseline B:**
  - week 1 ≈ 0.5–0.6 × B
  - week 2 ≈ 0.7–0.8 × B
  - week 3 ≈ 0.9–1.0 × B
  - (D: no validated rates exist; Buist 2008 shows a fixed 10 % rule offers no advantage.)
- **Intensity:**
  - no intervals and no extras above RPE 6 in week 1,
  - a full match from week 2, once ≥ 2 team sessions are completed (D),
  - Mohr: avoid exhausting loads.
- **Gate:** progress only if the week reached ≥ 70 % of its target with ≤ 1 red-readiness day, **and** the player's usual team session was rated ≤ 1.5 RPE points above their pre-break median for that weekday. Otherwise repeat the week.
- **Medical boundary:** if the break was due to injury or illness, show "Follow your doctor or physio; this plan is for time off without injury" and do not auto-start.

**Adaptation.** B and the RPE-versus-baseline check are personal. The gate makes the plan stretch automatically when the player responds slowly.

**What the player sees.** "Comeback week 1 of 3 after 4 weeks off: aim for about 900 this week, about half your usual. Your Tuesday session felt like a 7 instead of your usual 5, so the plan stays at this level one more week."

**Evidence.** Detraining: A, high. Comeback numbers: C + D, low-medium.

**Pitfalls.**
- B is unknown for new users. Use a default and label it "typical amateur", as `TargetLoad.typicalSessionLoad` does now.
- The RPE comparison needs ≥ 3 pre-break ratings for that weekday.

### R12. FIFA 11+ reminders

**Current.** Reminders 2 h before team training until 2 completions a week. Match days skipped. Before a match, parts 1 and 3 only.

**Proposed algorithm.**
- **Dose:** keep **2 a week** as the goal. It matches the 2–3 a week in Steib 2017 (youth) and Silvers-Granelli 2015, and the 1.3 a week teams actually achieved in Soligard 2010.
- **Credit team-led sessions:** a one-tap "team did the 11+ warm-up" after a team session counts as a completion. Reminders stop for that weekday when the team does it on ≥ 3 of the last 4 occasions.
- **Optional post-training part 2:** 10 min after training on 1 team day a week [Al Attar 2017, adult male amateurs; one trial with odd numbers, see §2.5; Whalan 2019 in semi-professionals is the better basis for the split]. It counts as an extra and is light.
- **Part 2 levels:** offer level 2 after 6 completed sessions at level 1 (and level 3 likewise). The player chooses. The 6 is D. I did not verify the manual's own progression criteria.
- **Adherence feedback:** weekly streak (as in Achievements). After 3 weeks below 2 a week, change the reminder time or offer the short version. Adherence links to outcome in trials (Soligard 2010, Steffen 2013).

**What the player sees.** "Warm-up before Thursday's training: the 11+ (20 min). It's the football warm-up with the best trial evidence for amateur players. 1 of 2 done this week."

**Evidence.**
- Program effect: A, high overall; medium for adult male amateurs.
- Dose: A (youth) + A (college), medium.
- Post-training add-on: A (one trial), medium.

**Pitfalls.**
- No personal injury claims, and no "you are at risk" phrasing.
- Do not count a partial pre-match warm-up (parts 1 and 3) as a full session. The current code counts only full sessions, so keep it that way.

### R13. Readiness-driven adjustment

**Current.** The traffic light from today's deviations: orange → one step down, red → light. Plans ease the week.

**Proposed algorithm.**
- **Keep the current daily rule.** The check-in is the most sensitive marker [Saw 2016], and perceived fatigue tracks daily high-intensity load [Thorpe 2015].
- **Add a trend layer:**
  - red on 2 consecutive mornings → recovery today, and the week's extras cut to strength 1 + mobility,
  - orange or red on ≥ 3 of the last 5 mornings → "lighter week" note, hard extras removed for 3 days,
  - D, low-medium.
- **HRV (chest strap):** keep as one component, with no separate "HRV-guided" prescription. Evidence comes only from endurance sports: better submaximal markers, no clear performance gain [Düking 2021]. No team-sport RCT was found.
- **Learn the personal response (B6),** so readiness is interpreted relative to recent hard days. Orange the morning after a match is *expected*: say "expected after Sunday's match", not "one sign is off".

**What the player sees.** "Your check-ins have been below your usual on 3 of the last 5 days (fatigue 2/5 today). The app takes the hard extras out until Thursday."

**Evidence.** A (subjective monitoring), B [pro], A in endurance for HRV. The trend thresholds are D.

**Pitfalls.**
- Check-in fatigue: players stop filling it in. Absence is "unknown", never green.
- Apple Watch overnight HRV (SDNN) is not the chest-strap lnRMSSD the component expects. Keep them separate.

### R14. Weekly load signal (fix the calendar artefact)

**Current.** Calendar week-to-date vs the mean of the 4 previous full weeks. "Well above" when the ratio > 1.3.

*Phase (a), 29 Nov 2026: replaced by the rolling 7 days vs the usual 7 days of days 8–35 back (the mean of four weeks, not B4's median of rolling sums), with the unrated sessions of the last 7 days shown.* *4 Dec 2026 (Z6): estimated sessions count on both sides; the card marks them.*

**Proposed algorithm.**
- Replace it with the rolling A7 vs U7 (B4).
- Keep 1.3 as the descriptive "clearly more than usual" line (app default, not validated).
- Show both numbers, never a zone colour.
- Use it in R1 step 3, R2's weekly room, R5's room and plan easing.

**What the player sees.** "Last 7 days: 1,780. Your usual 7 days: 1,300."

**Evidence.** The method critique is high (Impellizzeri 2020); the replacement is D.

**Pitfalls.**
- For the first 4 weeks U7 is missing. Say "learning" (as now).
- A7 includes today, so the number rises during the day as sessions are added. Fine, but label it "including today".

---

## 5. Threshold table (all proposed numbers and where they come from)

| Parameter | Value | Basis | Level |
|---|---|---|---|
| Hard day | match ≥ 45 min, or session RPE ≥ 7 for ≥ 20 min, or L ≥ 0.65 × median match sRPE | relative-to-match idea from pro load ratios [Stevens 2017; Oliveira 2019] | D |
| Streak limits | S ≥ 2 → light; S ≥ 3 → recovery; ±1 by personal R | recovery 48–72 h+ [Silva 2018]; pro block-then-taper [Martín-García 2018] | D on A/B |
| Personal recovery R | smallest day k back to green in ≥ 70 % of ≥ 8 hard days | check-in sensitivity [Saw 2016; Thorpe 2015] | D |
| Weekly room | A7 ≤ 1.3 × U7 (non-overlapping windows) | existing app default; ACWR critique [Impellizzeri 2020] | D |
| Monotony note | > 2.0 and A7 > U7 | construct from Foster 1998 | D |
| MD−2 / MD−1 team-session ceiling | 0.8 / 0.65 × main-day median | Oliveira 2019 sRPE ratios [pro] | B, medium-low |
| Strength minimum | 1 a week in season; 2 a week with ≤ 2 team sessions | Rønnestad 2011 [pro]; Spiering 2021; WHO | A/B/C |
| Strength gap | after the team session, or ≥ 3 h apart (6 h better; text only, no hour check); ≥ 3 days from a match | Robineau 2016; Tundidor-Duque 2026; club practice | A/C |
| Conditioning modality | cycling or swimming before running when strength is planned | Wilson 2012 | A (non-football) |
| Non-starter top-up | < 45 min played → MD+1 moderate optional | Martín-García 2018 [pro] | B/D |
| Taper before an important match | 7-day load ≈ 0.8 × U7, intensity kept | Fessi 2016 [pro]; Bosquet 2007 | B/A |
| Pre-season | 4–6 weeks; week 1 ≥ 0.6 × B; ≤ 1.3 × the previous 4-week average; final week −30 to −40 % volume | Mohr 2020; Fessi 2016; Bosquet 2007 | C/D |
| Break keep-fit | 2 high-intensity sessions + 1–2 strength a week | Spiering 2021; Joo 2018; Clemente 2021 | A/B |
| Comeback | 0.5–0.6 → 0.7–0.8 → 0.9–1.0 × B; gate ≥ 70 % completion, ≤ 1 red day, RPE ≤ +1.5 | Mohr 2020; Buist 2008 (no fixed % rule) | D |
| FIFA 11+ | 2 a week; optional 10-min post-training part 2 | Thorborg 2017; Steib 2017; Al Attar 2017 | A |

---

## Implemented (29 Nov 2026)

Branch `feature/planning-research`: R7–R13 as the product owner decided ("implement everything proposed"). R1–R6 and R14 are phases A and B ([IMPLEMENTED_LOAD.md](IMPLEMENTED_LOAD.md)). Every number below is an app default unless a source is named; none is validated for amateurs.

**Code map** (`Packages/AppCore/Sources/AppCore/`)

| File | Content |
|---|---|
| `MatchTaper.swift` | R7: important-match budget, MD−2/MD−1 team-session ceilings, taper easing of the week's extras |
| `PlanProgress.swift` | R8, R10, R11: `PlanAnchor` (baseline week B and what else the plan is sized from), weekly load targets, the progression gate, hard days per week for R9 |
| `TrainingPlan.swift` | templates (R8 base weeks, R10 break length), `TrainingPlanner.snapshot` with levels, repeats, notes and the R9 week shape, comeback length (R11), anchor migration |
| `ReadinessAdjustment.swift` | R13: `ReadinessTrend`, `TrainingAdjustment` (graded step + add-back), the week plan's 3-day filter |
| `WarmUpCredit.swift` | R12: warm-up modes, team-led weekdays, level offer, adherence |
| `DayPlanner.swift`, `TargetLoad.swift`, `Settings.swift`, `MetricGuide.swift` | wiring (small edits) |
| `PlanningStrings*.swift` | all new texts in six languages, the "Training plans" explanation, the warm-up and day-advice changes |
| Tests | `PlanningResearchTests.swift` (27 tests), updated `TrainingPlanTests.swift`, `LocalizationAuditTests.swift` |

### R7 Pre-match taper

- **Important match:** the player switches "Important match" on the next-match card (stored as a day in `AppSettings.importantMatchDays`). For the 7 days before it, today's target is trimmed to the room left under **0.8 × the usual week** (done since MD−7 + today + usual session × team sessions until MD−1), never below the band's lower bound. The day type and effort band stay: intensity kept, volume cut (Fessi 2016 [pro]; Bosquet 2007). The week plan's caps lose one conditioning session and the upper-body session, and sessions are 20 % shorter; strength stays (the 3-day rule keeps it away from the match).
- **Team ceilings:** on a team day at MD−2 / MD−1 the target becomes 0.75–1.0 × the ceiling **0.8 / 0.65 × the player's main-day median** (rated trainings on "main" days in 42 days, ≥ 3; else the usual session). If the day was lowered (readiness, fatigue, budget) the ceiling only caps it. A solo MD−1 keeps the 0.3–0.5 activation band. Oliveira 2019 [pro], B, medium-low.
- **Player sees:** "Important match in 3 days: the week before it aims at about 80 % of your usual load with the intensity kept, so shorter sessions and fewer extras." · "Team training 2 days before the match: go, and keep your own effort to about 80 % of your hardest training of the week." · Solo MD−1: "On your own: 15–25 minutes with 4–6 short accelerations at effort 4–5, or rest." · Target basis: "Trimmed for the important match: the 7 days before it would reach about 1,500; the taper aims at about 1,200."

### R8–R11 Load-anchored plans

- **Baseline B** (frozen in `TrainingPlan.anchor` when the plan starts; plans saved before get it on first open, `TrainingPlanner.anchored` / `AppModel.migrateTrainingPlan`): median weekly load (rated + estimated sessions, matches, logged extras at B1 kind defaults) of the **last 4 normal weeks** (≥ 2 sessions) in the 26 weeks before the start; ≥ 3 needed, else 1,620 = 2 × 450 + 720 ("typical amateur week"). The anchor also keeps pre-break median effort per weekday (≥ 3 ratings), U7 at the start and heart rate at the reference speed.
- **Pre-season (R8):** week 1 = max(U7, 0.6 × B), or **0.5 × B after ≥ 10 days without anything logged** in the 4 weeks before (R10 drift check); rising linearly toward 1.05 × B, each level ≤ 1.3 × the mean of the previous (≤ 4) levels; final calendar week 0.6–0.7 × the level reached (−30 to −40 %). Range shown: high − 0.1 × B to high. Templates: weeks 1–2 base with 2 strength sessions, intervals from week 3, last week sharpen (4 weeks: base, base, build, sharpen).
  - *Inference:* the 1.3 cap is taken over the plan's own weeks. Over calendar weeks that include the break, 1.3 × a near-zero average would undercut the 0.6 × B floor and the plan could never rise.
- **Comeback (R11):** 14–20 days off → 2 weeks, 21–41 → 3, ≥ 42 → 4. Targets × B: 3 weeks 0.5–0.6 → 0.7–0.8 → 0.9–1.0; 2 weeks 0.6–0.7 → 0.9–1.0; 4 weeks 0.5–0.6 → 0.7–0.8 → 0.8–0.9 → 0.9–1.0 (the 2- and 4-week tables are inferred). Week 1 note: no intervals, nothing above effort 6, a full match from week 2 after two team sessions.
- **Gate:** the next level only when last week reached **≥ 70 %** of the plan (planned extras done, or week load ÷ the target's upper bound, whichever is larger), had **≤ 1 red morning**, and the median effort of its rated trainings was **≤ +1.5** above the pre-break median for those weekdays (no baseline → not checked). Otherwise the week repeats its level. A comeback stretches by its repeats (at most 3 extra weeks) and ends when its last level passes; a pre-season ends with the calendar and its final week always tapers. Without a history the plan follows the calendar as before.
- **Budget:** the plan week's upper bound replaces 1.3 × usual week × planFactor as the line in `TargetLoad`'s weekly budget (the day steps down and trims as before).
- **In-season (R9):** a calendar week with 2 matches → conditioning 0, no intervals; a week without a match and ≤ 1 team session, or after 3 weeks with ≤ 1 hard day and no match (with older history) → one hard session (intervals allowed, conditioning ≥ 1). Strength stays ≥ 1.
- **Break (R10):** 1 week off when the break is ≤ 3 weeks (or open-ended), 2 weeks when longer (only mobility offered); then keep fit: 2 short high-intensity sessions, ~~2~~ 1 strength, ~~1 upper body~~, 1 mobility (the minimal dose since 1 Dec 2026, see below). The pre-season suggestion 35 days before the match is unchanged; a break planned from the questionnaire follows the section below instead.
- **Library (G16, decided 4 Dec 2026):** the extras library reads the running plan's weeks (`PlanSnapshot.libraryWeeks`): a comeback's ease-in and rebuild weeks (no intervals) block interval and sprint workouts, a break's rest weeks block every hard workout, with the reason "Your plan this week …". With the ambition "keep up" and no intervals in the week, interval and sprint workouts stay open with one sentence on their page (`PlanLibraryLimit.keepUpWithoutIntervals`).
- **Player sees** (Plans screen, under the week's focus): "Your baseline week: about 1,550 (effort × minutes), the middle of your last 4 normal weeks before the break." · "This week: about 1,120–1,280. Last week: 900." · "Last week you did 94 % of the plan and your readiness held, so the plan moves on." / "Last week reached 52 % of the plan (70 % moves it on), so this week repeats its level." / "Your trainings felt like a 7 instead of your usual 5 of 10, so this week repeats its level." · "Two matches this week (Wed, Sun): no extra running, the matches carry the load." · Repeated weeks are marked "repeated" in the week list; ⓘ "Training plans" explains the rules.
- *Limits:* the suggester places at most one interval session a week, so keep-fit's second hard session is described in text but not placed (the selection belongs to the workout-library branch). The RPE check compares all rated trainings, not only team sessions.

### R12 FIFA 11+

- Dose stays 2 full sessions a week. **"The team did the 11+ today"** (Today, on team days) counts as a completion and is remembered per day; reminders skip a weekday when the team led it on **≥ 3 of its last 4 occasions** (match days are not occasions).
- Reminders also skip the days a break plan pauses the team, checked day by day (`TrainingPlanner.pausesTeam`), and today when it gets no training suggestion: marked ill, or a pain-log emergency or head knock, as the warm-up button on Today (notification review, 2 Dec 2026). A tap on a reminder opens the warm-up sheet (docs/AUTOMATION.md §6). Since 4 Dec 2026 (L13) each of these checks the training's day, a training at 09:00 or earlier is reminded at 20:00 the evening before, and a tap opens the sheet only on a day with team training.
- **After training · 10 min:** part 2 only, logged apart (Al Attar 2017). **Split session (Dec 2026, decision C15, research row 9):** parts 1 and 3 before training (mode "Before training, split", `WarmUpMode.beforeTrainingSplit`, stored in `AppSettings.splitWarmUpParts`) and part 2 after it on the same day count as **one full session** (`FIFA11Plus.splitSessionDone`; the app adds the completion when the second half is logged, a day already counted is not counted twice). Source: Whalan 2019, 25 semi-professional clubs, 11.8 against 12.3 injuries per 1000 h, more doses, abstract only (doi 10.1111/sms.13532; research note 08, Z22). Part 2 alone and parts 1 and 3 alone, and a pre-match warm-up, still do not count as full. Exercise doses are not shown in the app; the manual's own are listed in the last bullet of this section.
- Part 2 level is remembered; after **6** full sessions at a level the sheet offers the next one (the manual's own progression criterion was verified in Dec 2026, see §7; the 6 sessions are a design choice). Below 2 a week for **3** finished weeks, the sheet suggests doing it at the start of team training or with the team.
- Wording: the sheet and the ⓘ summary now say "the football warm-up with the best trial evidence for amateur players"; no injury promise in player-facing texts (the ⓘ "why" still reports trial results as before).

### R13 Readiness-driven adjustment

- **Trend layer** (`ReadinessTrend`; `ReadinessCalculator.levels` recomputes each morning from the stored signs as the Today light counts them, a day marked ill counts red): red on 2 mornings in a row → recovery today; orange or red on **≥ 3 of the last 5** mornings → no main day, no gym or intervals in the week plan for 3 days. *Fix (Today review, 2 Dec 2026):* the extras library keeps its hard workouts out for the same 3 days (`WorkoutPlanner.hardExtrasOffDays`, `WorkoutBlock.readinessTrend`); before, Today's advice said "no hard extras for the next 3 days" while the "Add a training" card below it said "Easy and hard sessions fit today".
- **Graded step** (`TrainingAdjustment`), used by the day advice, the week plan's caps (with or without a plan, via `PlanWeekTarget.unplanned`) and `TrainingPlanner.ease`: orange today → no intervals; red today, load well above or the 3-of-5 trend → also one conditioning session and a second strength session out, sessions × 0.85; two red mornings → strength 1 + mobility only, × 0.7. *Change:* red today used to remove upper body and keep strength; now it removes the harder second strength session and keeps the light upper-body one.
- **Add work back:** the last 14 days below **0.7 × two usual weeks** (both sides rated + estimated sessions and logged extras, LOAD.md 3.2 D(day), so a missing rating never reads as low load; the usual week here is the mean 7-day load of days 8–35, the load card's window, and it applies only once the load card has a usual week and does not pause it: not during a break still running after 10+ full days without a session or in the 14 days after the return, LOAD.md 3.2) with today green and no red in the last 3 mornings → the week's caps get one more conditioning session with intervals allowed, and a free "moderate" day ≥ 3 days from matches becomes a main day. Not while a comeback or break plan runs, and not after a day marked ill in those 14 days (LOAD.md 3.7: "without a break or illness flag"); the extras library's +1 conditioning slot follows the same decision. In a pre-season base week (weeks 1–2, R8) the extra session comes back without intervals, and in the 7 days before an important match no work comes back: the taper decides those days (R7), so only its sentence shows.
- **Player sees:** "Several readiness signs off two mornings in a row: take a recovery day. This week's extras drop to one strength session and mobility." · "Your readiness was below usual on 3 of the last 5 mornings: a lighter week, so no main day and no hard extras for the next 3 days." · "Two weeks below your usual load and your readiness signs are normal: today can be a harder session again."
- Not implemented from R13: "expected after Sunday's match" wording for an orange morning after a match (needs the personal response B6).
- *Change (scenario tests, 30 Nov 2026):* red today takes the day to light **and** at least one step down, so on a day the schedule already makes light (MD+2 without team training) red gives recovery like orange does; before, one sign off gave recovery and several signs off kept light.

### Threshold sources

The numbers follow the §5 table: taper 0.8 × U7 (Fessi 2016; Bosquet 2007, B/A), ceilings 0.8/0.65 (Oliveira 2019, B), pre-season 0.6 × B / 1.3 / −30–40 % (Mohr 2020; Fessi 2016; Bosquet 2007, C/D), keep fit 2 hard + 1–2 strength (Spiering 2021; Joo 2018; Clemente 2021, A/B), comeback shares and gate (D; Buist 2008 for "no fixed percentage"), FIFA 11+ 2 a week and part 2 after training (Thorborg 2017; Steib 2017; Al Attar 2017, A), trend thresholds and under-load (D). App-only choices added here: B lookback 26 weeks and "normal week" = ≥ 2 sessions, pre-season peak 1.05 × B, range width 0.1 × B, comeback 2- and 4-week tables, max 3 extra comeback weeks, ceiling floor 0.75, taper easing of extras, add-back 0.7 × 14 days, team-led 3 of 4, level after 6.

## Implemented (1 Dec 2026): level and off-season plan

Branch `feature/level-offseason`, [LEVEL_AND_OFFSEASON.md](../LEVEL_AND_OFFSEASON.md) phases F1 and F2 with the
recommended defaults for its open decisions (listed there, part 5). App defaults unless a source is named.

| File | Content |
|---|---|
| `CompetitionLevel.swift` | classes, the Czech map (tiers 1–10), `LevelAmbition`, L1 `AppSettings.teamSessionsEstimate` (schedule > answer > class default > 2), L2 `LevelDefaults.typicalWeek` = 450 · T + 720 |
| `WeeklySchedule.swift` | a schedule without slots carries the assumed T (`assumedPerWeek`), so every `perWeek` reader uses it |
| `PlanProgress.swift` | the typical baseline B follows T (`anchor(teamPerWeek:)`, `PlanAnchor.typicalTeamSessions`) |
| `TrainingPlan.swift` | L3 in-season extras by ambition (`PlanWeekTarget.inSeason`, `unplanned(ambition:)`), new focuses block / deload / bridge / away, `TrainingPlan.breakSetup`, L5 hand-over to pre-season (3–10 weeks), minimal keep-fit template |
| `BreakPlan.swift` | questionnaire answers, phases, the week by goal and days, library picks, arrangement, tests, the gated snapshot |
| `ActivitySuggester+Break.swift` | the week plan follows the break's days (`PlanWeekTarget.layout`) |
| `TeamLevelStrings.swift`, `BreakStrings.swift` | texts in six languages |
| Tests | `CompetitionLevelTests.swift`, `BreakPlanTests.swift`, updated `TrainingPlanTests.swift` |

- **Level (F1):** T decides every default without history (in-season template, week-plan caps, typical week B,
  pre-season week 1). Keeping up with the competition (the default ambition) asks in season for 1 strength session,
  1 hard conditioning session only when the team trains at most once, no upper-body session (Rønnestad 2011;
  Spiering 2021); "get better" and "get ready for a higher level" keep the previous caps. The extras library's own
  weekly caps (WORKOUTS.md §3.2) are unchanged: the player picks those sessions. *L19 (decided 4 Dec 2026): settings saved before the ambition existed (no ambition key, onboarding done) load as "get better" (`LevelAmbition.existingPlayer`), so existing players keep their extras until they pick another ambition; new players start on keeping up. T = 2 without a schedule stays.*
- **Off-season (F2):** phases from the end of the season (L weeks to the first team training): rest 1 week when
  L ≤ 4, else 2 (minus weeks already passed); blocks of 3 rising weeks (minutes × 0.8, 0.9, 1.0) and a lighter
  fourth (× 0.65); leftover weeks keep fit; the last 2 weeks (1 when L ≤ 4) are the bridge, load 0.4–0.5 then
  0.5–0.6 × B. Away weeks shift the block and shorten the bridge, never cancel it. The week follows the research table
  (goal × 2–5 days) with library cards the player's places allow; no three hard days in a row, strength days ≥ 2 apart.
  A block or bridge week moves on only after ≥ 70 % done and ≤ 1 red morning (R8 gate); missed sessions are not made
  up; two judged weeks under 50 % offer a lighter plan. Futsal, hockey and squash replace a hard session. *L20 (decided 4 Dec 2026): while a planned break runs, the day advice takes its type from the plan's day (`PlanSnapshot.breakDay`): a day with an intense, strength or speed session is a main day, another session moderate, a free day and every day of a rest week light ("rest or move freely"). A match nearby still decides its days first.*
- **Player sees:** "Block week 2 of 3: a little more than last week, if last week went well." · "Last week reached 33 %
  of the plan (70 % moves it on), so this week repeats its level." · "Test this week: Submaximal run (HRex)." ·
  "Your team is back in training: 8 weeks of pre-season to the first match. Check your team's winter training times in
  Settings."
- **Edge cases (review, 1 Dec 2026):** a break planned before the season's last match starts after it; until then the
  week, its extras and the day advice run as without it (`PlanSnapshot.startsLater`, "Starts 7 December"). The next
  fixture stands in for the first match only when it is still to come and at least three weeks after the last match
  (after today when that is unknown); otherwise the break is open-ended. A day never gets two cards logged as the same kind (sprint card and plyometrics beside strength), so
  every planned session can be marked done. Past rest weeks and weeks away are neither done nor missed. The week
  plan's days in the following week follow that week (a week away stays empty; after the break the team's week is
  back). Break dates are kept at local noon, so a trip across a few time zones does not move a week. A finished break
  is not reused: a new questionnaire starts from fresh dates with the earlier break's preferences, and the new plan
  gets its own baseline week.

---

## 6. What I could not verify / open questions

- **No study tests a consecutive-hard-day rest rule, or HRV-guided training, in football.** Both rules are inferred.
- **Amateur microcycle data are scarce.** Miguel 2022 and Coutinho 2024 describe load by MD and position, but not what amateurs *should* do with 2 sessions a week.
- **Numbers taken from secondary sources:**
  - Rønnestad 2011, every-second-week group,
  - Spiering 2021, the endurance figure,
  - Joo 2018, HIIT vs rest percentages,
  - Mohr 2020, the 3–5 weeks,
  - Soligard 2008: the RRs were checked in Dec 2026, see §2.5 (RR 0.71 (0.49–1.03) primary; all 0.68; overuse 0.47; severe 0.55).
- **Stevens 2017 percentages** come from an abstract copy with broken formatting. **Oliveira 2019** has a 2024 correction that I did not check.
- **Owen 2017:** only the design was confirmed. Its findings are not used.
- **FIFA 11+ manual details:** verified in a later pass, Dec 2026 (research note 08, a third-party PDF copy of the F-MARC manual, https://www.youthsportsortho.com/pdf/11plus-workbook-updated.pdf): twice a week; before a match parts 1 and 3; doses by level (Nordic 3–5, 7–10 and 12–15 repetitions; plank 3 × 20–30 s; side plank 3 × 20–30 s per side; single-leg stance 2 × 30 s; squats 2 × 30 s; lunges 2 × 10 per leg); a progression criterion. The app's rule of 6 sessions per level is still a design choice, not the manual's.
- **Every threshold marked D needs product validation.** Suggested validation: log each recommendation, whether the player followed it, and the next-morning check-in. After 3 months, test whether "followed rest-day advice" goes with better check-ins and session RPE at the next team session. This is a descriptive comparison, not causal.
- **Další doplněk po „Hotovo“ (rozhodnuto 4. 12. 2026, L21):** den, kdy hráč doplněk odškrtl (kromě krátké mobility do 10 min a dýchání, `countsTowardWeeklyLimits`) nebo odmítl, už v plánu týdne nic dalšího nedostane; platí pro každý den sedmi dnů a pro záznam z knihovny, posilovny i vedeného tréninku. Karta „Tento týden“ na Dnes pak ukáže jen týmový trénink, nebo zmizí. Plán pauzy dál ukazuje druhou jednotku dne, kterou má v rozpisu, nic nového nepřidává.
- **Karta „Plán na dnes“ po hotovém tréninku (22. 12. 2026, návrhové rozhodnutí D, žádné nové pravidlo):** denní doporučení (`DayPlanner.advise`) čte zápasy, rozpis, připravenost, zátěž a paměť tréninku (jen ohodnocené tréninky), ne to, co je dnes hotovo, a proto po běhu nabízelo totéž. Karta teď po dokončené jednotce (i neohodnocené nebo jen přerušené a ohodnocené, `TodayTraining.closing`) místo typu dne napíše „Na dnes hotovo“, ukáže hotové položky s proklikem na detail a nabídne jen rozcvičku FIFA 11+ a krátkou mobilitu, tedy to, co L21 po hotovém doplňku nechává. Má-li plán pauzy na ten den ještě druhou jednotku, zůstane v kartě i s běžným typem dne (L21). Zápasový den si ponechává vlastní doporučení. Přerušený a neohodnocený pokus z hodinek (pád, restart; `ActivityLogEntry.isAbortedAttempt`) se jako hotový nepočítá: nezavře den, nezmizí kvůli němu jednotka z plánu ani z návrhů, nepočítá se do splnění týdne a karta ho ukáže jako nedokončený se „Začít“ (rozhodnuto 22. 12. 2026).

---

## 7. References (checked in this session)

1. Akenhead R, Harley JA, Tweddle SP. Examining the external training load of an English Premier League football team with special reference to acceleration. *J Strength Cond Res*. 2016;30(9):2424–2432. doi:10.1519/JSC.0000000000001343
2. Martín-García A, Gómez Díaz A, Bradley PS, Morera F, Casamichana D. Quantification of a professional football team's external load using a microcycle structure. *J Strength Cond Res*. 2018;32(12):3511–3518. doi:10.1519/JSC.0000000000002816
3. Stevens TGA, de Ruiter CJ, Twisk JWR, Savelsbergh GJP, Beek PJ. Quantification of in-season training load relative to match load in professional Dutch Eredivisie football players. *Sci Med Footb*. 2017;1(2):117–125. doi:10.1080/24733938.2017.1282163
4. Owen AL, Lago-Peñas C, Gómez MÁ, Mendes B, Dellal A. Analysis of a training mesocycle and positional quantification in elite European soccer players. *Int J Sports Sci Coach*. 2017;12(5):665–676. (DOI not checked)
5. Anderson L, Orme P, Di Michele R, Close GL, Morgans R, Drust B, Morton JP. Quantification of training load during one-, two- and three-game week schedules in professional soccer players from the English Premier League. *J Sports Sci*. 2016;34(13):1250–1259. doi:10.1080/02640414.2015.1106574
6. Oliveira R, Brito JP, Martins A, Mendes B, Marinho DA, Ferraz R, Marques MC. In-season internal and external training load quantification of an elite European soccer team. *PLoS One*. 2019;14(4):e0209393. doi:10.1371/journal.pone.0209393 (correction 2024, e0303763, not checked)
7. Coutinho D, et al. Weekly external load distribution in football teams of different competitive levels. *Biol Sport*. 2024;41(4). https://pmc.ncbi.nlm.nih.gov/articles/PMC11475013/ (full author list and DOI not checked)
8. Miguel M, Cortez A, Romero F, Loureiro N, García-Rubio J, Ibáñez SJ. Daily and weekly external loads in the microcycle: characterization and comparison between playing positions on amateur soccer. *Front Sports Act Living*. 2022;4:943367. doi:10.3389/fspor.2022.943367
9. Silva JR, Rumpf MC, Hertzog M, Castagna C, Farooq A, Girard O, Hader K. Acute and residual soccer match-related fatigue: a systematic review and meta-analysis. *Sports Med*. 2018;48(3):539–583. doi:10.1007/s40279-017-0798-8
10. Fatigue and recovery time course after female soccer matches: a systematic review and meta-analysis. *Sports Med Open*. 2022. doi:10.1186/s40798-022-00466-3 (abstract snippet only; authors not checked)
11. Altarriba-Bartes A, Peña J, Vicens-Bordas J, Milà-Villaroel R, Calleja-González J. Post-competition recovery strategies in elite male soccer players. Effects on performance: a systematic review and meta-analysis. *PLoS One*. 2020;15(10):e0240135. doi:10.1371/journal.pone.0240135
12. Rønnestad BR, Nymark BS, Raastad T. Effects of in-season strength maintenance training frequency in professional soccer players. *J Strength Cond Res*. 2011;25(10):2653–2660. doi:10.1519/JSC.0b013e31822dcd96
13. Silva JR, Nassis GP, Rebelo A. Strength training in soccer with a specific focus on highly trained players. *Sports Med Open*. 2015;1:17. doi:10.1186/s40798-015-0006-z
14. Robineau J, Babault N, Piscione J, Lacome M, Bigard AX. Specific training effects of concurrent aerobic and strength exercises depend on recovery duration. *J Strength Cond Res*. 2016;30(3):672–683. doi:10.1519/JSC.0000000000000798
15. Wilson JM, Marin PJ, Rhea MR, Wilson SMC, Loenneke JP, Anderson JC. Concurrent training: a meta-analysis examining interference of aerobic and resistance exercises. *J Strength Cond Res*. 2012;26(8):2293–2307. doi:10.1519/JSC.0b013e31823a3e2d
16. Tundidor-Duque R, Pareja-Blanco F, Drozd M, Pereira LA, Loturco I. Factors influencing the efficacy of concurrent training in team sports: a narrative review. *J Hum Kinet*. 2026;100:135–149. doi:10.5114/jhk/216685
17. Spiering BA, Mujika I, Sharp MA, Foulis SA. Maintaining physical performance: the minimal dose of exercise needed to preserve endurance and strength over time. *J Strength Cond Res*. 2021;35(5):1449–1458. doi:10.1519/JSC.0000000000003964
18. Milanović Z, Pantelić S, Čović N, Sporiš G, Krustrup P. Is recreational soccer effective for improving VO2max? A systematic review and meta-analysis. *Sports Med*. 2015;45(9):1339–1353. doi:10.1007/s40279-015-0361-4
19. Clemente FM, Ramirez-Campillo R, Sarmento H. Detrimental effects of the off-season in soccer players: a systematic review and meta-analysis. *Sports Med*. 2021;51(4):795–814. doi:10.1007/s40279-020-01407-4
20. Joo CH. The effects of short term detraining and retraining on physical fitness in elite soccer players. *PLoS One*. 2018;13(5):e0196212. doi:10.1371/journal.pone.0196212
21. Mohr M, Nassis GP, Brito J, Randers MB, Castagna C, Parnell D, Krustrup P. Return to elite football after the COVID-19 lockdown. *Managing Sport and Leisure*. 2020:1–9. doi:10.1080/23750472.2020.1768635
22. Buist I, Bredeweg SW, van Mechelen W, Lemmink KA, Pepping GJ, Diercks RL. No effect of a graded training program on the number of running-related injuries in novice runners: a randomized controlled trial. *Am J Sports Med*. 2008;36(1):33–39. doi:10.1177/0363546507307505
23. Bosquet L, Montpetit J, Arvisais D, Mujika I. Effects of tapering on performance: a meta-analysis. *Med Sci Sports Exerc*. 2007;39(8):1358–1365. doi:10.1249/mss.0b013e31806010e0
24. Fessi MS, Zarrouk N, Di Salvo V, Filetti C, Barker AR, Moalla W. Effects of tapering on physical match activities in professional soccer players. *J Sports Sci*. 2016;34:2189–2194. doi:10.1080/02640414.2016.1171891
25. Düking P, Zinner C, Trabelsi K, Reed JL, Holmberg HC, Kunz P, Sperlich B. Monitoring and adapting endurance training on the basis of heart rate variability monitored by wearable technologies: a systematic review with meta-analysis. *J Sci Med Sport*. 2021;24(11):1180–1192. doi:10.1016/j.jsams.2021.04.012
26. Manresa-Rocamora A, et al. Heart rate variability-guided training for enhancing cardiac-vagal modulation, aerobic fitness, and endurance performance: a methodological systematic review with meta-analysis. *Int J Environ Res Public Health*. 2021;18(19):10299. doi:10.3390/ijerph181910299
27. Saw AE, Main LC, Gastin PB. Monitoring the athlete training response: subjective self-reported measures trump commonly used objective measures: a systematic review. *Br J Sports Med*. 2016;50(5):281–291. doi:10.1136/bjsports-2015-094758
28. Thorpe RT, Strudwick AJ, Buchheit M, Atkinson G, Drust B, Gregson W. Monitoring fatigue during the in-season competitive phase in elite soccer players. *Int J Sports Physiol Perform*. 2015;10(8):958–964. doi:10.1123/ijspp.2015-0004
29. Foster C. Monitoring training in athletes with reference to overtraining syndrome. *Med Sci Sports Exerc*. 1998;30(7):1164–1168. doi:10.1097/00005768-199807000-00023
30. Williams S, West S, Cross MJ, Stokes KA. Better way to determine the acute:chronic workload ratio? *Br J Sports Med*. 2017;51(3):209–210. doi:10.1136/bjsports-2016-096589
31. Impellizzeri FM, Tenan MS, Kempton T, Novak A, Coutts AJ. Acute:chronic workload ratio: conceptual issues and fundamental pitfalls. *Int J Sports Physiol Perform*. 2020;15(6):907–913. doi:10.1123/ijspp.2019-0864
32. Vermeire K, Ghijs M, Bourgois JG, Boone J. The fitness–fatigue model: what's in the numbers? *Int J Sports Physiol Perform*. 2022;17(5):810–813. doi:10.1123/ijspp.2021-0494
33. Marchal et al. Statistical flaws of the fitness-fatigue sports performance prediction model. *Sci Rep*. 2025. doi:10.1038/s41598-025-88153-7 (full author list not checked)
34. Stöggl T, Sperlich B. Polarized training has greater impact on key endurance variables than threshold, high intensity, or high volume training. *Front Physiol*. 2014;5:33. doi:10.3389/fphys.2014.00033
35. Thorborg K, Krommes KK, Esteve E, Clausen MB, Bartels EM, Rathleff MS. Effect of specific exercise-based football injury prevention programmes on the overall injury rate in football: a systematic review and meta-analysis of the FIFA 11 and 11+ programmes. *Br J Sports Med*. 2017;51(7):562–571. doi:10.1136/bjsports-2016-097066
36. Soligard T, Myklebust G, Steffen K, et al. Comprehensive warm-up programme to prevent injuries in young female footballers: cluster randomised controlled trial. *BMJ*. 2008;337:a2469. doi:10.1136/bmj.a2469
37. Soligard T, Nilstad A, Steffen K, et al. Compliance with a comprehensive warm-up programme to prevent injuries in youth football. *Br J Sports Med*. 2010;44(11):787–793. doi:10.1136/bjsm.2009.070672
38. Steffen K, Emery CA, Romiti M, et al. High adherence to a neuromuscular injury prevention programme (FIFA 11+) improves functional balance and reduces injury risk in Canadian youth female football players: a cluster randomised trial. *Br J Sports Med*. 2013;47(12):794–802. doi:10.1136/bjsports-2012-091886
39. Silvers-Granelli H, Mandelbaum B, Adeniji O, et al. Efficacy of the FIFA 11+ injury prevention program in the collegiate male soccer player. *Am J Sports Med*. 2015;43(11):2628–2637. doi:10.1177/0363546515602009
40. Al Attar WSA, Soomro N, Pappas E, Sinclair PJ, Sanders RH. Adding a post-training FIFA 11+ exercise program to the pre-training FIFA 11+ injury prevention program reduces injury rates among male amateur soccer players: a cluster-randomised trial. *J Physiother*. 2017;63(4):235–242. doi:10.1016/j.jphys.2017.08.004
41. van Beijsterveldt AMC, van de Port IGL, Krist MR, et al. Effectiveness of an injury prevention programme for adult male amateur soccer players: a cluster-randomised controlled trial. *Br J Sports Med*. 2012;46(16):1114–1118. doi:10.1136/bjsports-2012-091277
42. Steib S, Rahlf AL, Pfeifer K, Zech A. Dose-response relationship of neuromuscular training for injury prevention in youth athletes: a meta-analysis. *Front Physiol*. 2017;8:920. doi:10.3389/fphys.2017.00920

Sources already in the repo and **not re-checked** here: the UKSCA and Buchheit survey, the Rangers FC article, WHO 2020, and the Barça/Firstbeat microcycle blogs (WEEK_PLANNING.md §1); sRPE validity [R1, R3] (SPORTS_SCIENCE.md).
