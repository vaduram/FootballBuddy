# Football Buddy: extra-session workout library (evidence review)

Date: 2026-11-29. Scope: ready-made extra sessions (running, strength/gym, core, swimming, cycling) for amateur adult footballers with 2–4 team sessions and 1 match a week, plus the selection logic that decides which sessions the app may offer on a given day.

Read before writing: `docs/research/WEEK_PLANNING.md`, `DAY_PLANNING.md`, `algorithms/PLANNING.md` (§2.2, R5–R7, R13), `algorithms/LOAD.md` (§3.6–3.7), `algorithms/FITNESS.md` (§2.3 speed zones, VIFT/MAS), `Packages/AppCore/Sources/AppCore/ActivitySuggester.swift`. Nothing in the repo was changed.

## Conventions

- **Evidence level** (same scale as PLANNING.md):
  - **A**: meta-analysis or RCT.
  - **B**: controlled or observational study.
  - **C**: narrative review, consensus or expert practice.
  - **D**: inferred by me / app default.
- **Population tags:** **[pro]** professional or elite players only, **[youth]** under-19 players, **[non-football]** other sports or the general population. Untagged football evidence comes from amateur or recreational players. Transfer from these groups to adult amateurs is *inferred* unless stated.
- **Verified** means I opened the abstract or full text in this session (Europe PMC / PMC / publisher record). Items marked *(secondary)* come from a source that cites the original, and I did not open the original.
- **MD codes** follow `ActivitySuggester`: MD-n = n days *to* the next match, MD+n = n days *since* the last match. A workout's "MD window" means both conditions must hold (for example "≥ MD-3 and ≥ MD+3").
- **Doses are numbers from the cited study** unless marked *(inferred)*. Wherever a study was done on pros or youth, the amateur dose is my adaptation and is marked as such.

---

## 0. Summary for the product owner

1. **The strongest football evidence for extra sessions is for three things:**
   - **High-intensity aerobic intervals:** the 4×4 min at 90–95 % HRmax protocol and 15 s/15 s runs.
   - **Heavy, low-rep lower-body strength.**
   - **Two single-exercise injury-prevention programmes:** the Nordic hamstring exercise and the Copenhagen adduction exercise.
   - The core and swimming evidence is weak. The library should say so.
2. **Running HIIT works in-season.** Twelve to fifteen 15-s runs at 120 % of maximal aerobic speed, twice a week, raised MAS by 8.1 % in pros during the season [Dupont 2004, pro]. The 4×4 min protocol twice a week for 8 weeks raised VO2max from 58.1 to 64.3 mL/kg/min and doubled sprints in matches [Helgerud 2001, youth]. In moderately trained adult men, 4×4 beat the same work done at 70 % or 85 % HRmax [Helgerud 2007, non-football].
3. **Prescribe intervals as % of VIFT directly, not from the app's `MAS_est = VIFT − 2.0`.** Buchheit's own prescription tool says MAS "should not be derived from vIFT for programming". It gives typical short-HIIT values of 85–105 % VIFT. `MAS_est` can stay for speed zones (FITNESS.md §2.3), but should not drive interval distances.
4. **Short sprints (≤ 20 m) do not improve from free sprinting alone in football-code athletes.** Resisted sprints, strength/power/plyometrics and combinations do [Nicholson 2021, meta-analysis of 121 studies]. So the app's "acceleration" goal should offer hill or resisted sprints plus strength or jumps, not only flat sprints.
5. **One lower-body strength session a week maintains strength and sprint in-season** [Rønnestad 2011, pro]. The minimal dose is 1 session a week with as little as 1 set per exercise, provided the relative load is kept [Spiering 2021]. Heavy 4×4RM half squats twice a week for 8 weeks raised 1RM by 52 % and improved 10-m sprint and CMJ in elite players [Helgerud 2011, pro].
6. **Nordic hamstring exercise (NHE).**
   - The only amateur-football RCT found a lower hamstring injury rate: 0.25 vs 0.8 per 1000 h, OR 0.28. Players did 25 sessions in 13 weeks [van der Horst 2015].
   - A methods reappraisal of the RCT-only evidence rates the effect as **inconclusive**: RR 0.59, 95 % CI 0.27–1.29 [Impellizzeri 2021].
   - Low-volume NHE builds eccentric strength and fascicle length about as well as high volume [Cuthbert 2020].
   - **Wording:** "may reduce the risk", with a low-volume default.
7. **Copenhagen adduction.** In 35 semi-professional teams, the adductor programme (3 levels; 3×/week in pre-season, 1×/week in-season) cut the season prevalence of groin problems from 21.3 % to 13.5 % (OR 0.59) [Harøy 2019]. Effect on *problems*, measured by questionnaire; "may reduce" wording.
8. **Core.**
   - Targeted core training "provides marginal benefits to athletic performance" [Reed 2012].
   - Football studies are of low quality (PEDro 3–6) [Luo 2022].
   - Offer core only as a short add-on, built from FIFA 11+-type planks and the Copenhagen side plank, never as a performance promise.
   - Balance/proprioception training did show an injury effect in a general meta-analysis (RR 0.55) [Lauersen 2014].
9. **Cross-training.**
   - Cycling interferes less with strength gains than running [Wilson 2012]; superseded, Dec 2026: a newer meta-analysis of 43 studies found that the type of aerobic work did not decide the interference [Schumann 2022, Sports Med, https://doi.org/10.1007/s40279-021-01587-7, abstract only]. Cycling stays as the default conditioning mode in a strength-focused week only as the gentler choice for the legs.
   - Swim training raised swimming VO2max but not running VO2max [Magel 1975]; transfer from swimming is minimal [Tanaka 1994]. Swimming is a low-impact recovery or general-fitness option, not a football-fitness tool.
   - Active recovery does not speed up performance; its effect on soreness is unclear [Van Hooren & Peake 2018; WEEK_PLANNING §3]. (Dec 2026: a meta-analysis found lower soreness with active recovery, g −0.94 [Dupuy 2018, Front Physiol 9:403, https://doi.org/10.3389/fphys.2018.00403]; football studies did not [Andersson 2008, Med Sci Sports Exerc 40(2):372–380, https://doi.org/10.1249/mss.0b013e31815b8497, abstract only].)
10. **Selection logic (§3):**
    - Hard gates from the match calendar, readiness, residual fatigue and pain decide the allowed *intensity class*, and the player's goal then picks the workout.
    - Existing app rules stay as they are: nothing hard on MD-1, MD+1 or MD+2; lower-body strength and intervals ≥ 3 days from both matches.
    - New: a pain gate per body region, an "acceleration ≠ flat sprints" mapping, per-workout progression, and an optional low-volume speed session on MD-2 (PO decision; evidence D).

---

## 1. What the app has today and what this library adds

- **`ActivityKind`:** `gymStrength`, `gymUpperCore`, `swimming`, `cycling`, `mobility`, `easyRun`, `intervals`. Each has one default length and a generic how-to text.
- **Slots and caps:** strength, conditioning, upperCore, mobility.
- **Spacing rules:**
  - Strength ≥ 3 days from both matches and ≥ 2 days apart.
  - Conditioning ≥ 2 days before and ≥ 3 days after a match.
  - Intervals ≥ 3 days from both matches, and only with ≤ 1 team session a week or when a plan allows them.
- **Readiness and load:** red readiness → mobility only. Orange or a night < 6 h → nothing hard. `loadWellAbove` → no strength and no intervals.
- **No goal choice and no concrete protocol yet.** This library adds:
  1. a goal per activity (§3.4);
  2. ~27 concrete workouts with dose and intensity anchors (§4);
  3. intensity classes that map onto the existing slots and gates (§3.1);
  4. a pain gate (§3.3);
  5. progression rules (§3.6).
- **Intensity anchors the app already has (FITNESS.md):**
  - HRmax: age prior, or a confirmed maximum;
  - VIFT from the 30-15 IFT;
  - maximal sprint speed (MSS, 2-s sustained, but 1 Hz GPS under-reads short sprints);
  - session RPE (CR-10);
  - readiness traffic light and check-in soreness item (1–5);
  - weekly load vs usual (A7/U7), and the proposed residual-fatigue index FI (LOAD.md §3.6).

---

## 2. Evidence by topic

### 2.1 Running

| Topic | Finding (numbers from the source) | Source | Level |
|---|---|---|---|
| 4×4 min aerobic intervals | 4 × 4 min at 90–95 % HRmax, 3-min jog between, 2×/week for 8 weeks. VO2max 58.1 → 64.3 mL/kg/min, lactate threshold +, running economy +6.7 %, match distance +20 %, sprints in match +100 %, ball involvements +24 %. No change in jump, strength or speed. n = 19. | Helgerud 2001 [youth, elite junior] | A (small RCT) |
| Same protocol, adults | 40 moderately trained men, 3×/week for 8 weeks, total work matched. 4×4 (90–95 % HRmax, 3-min active rest at 70 %) and 15/15 (90–95 % / 70 % HRmax) increased VO2max significantly more than long slow distance (70 % HRmax) or lactate-threshold running (85 % HRmax). | Helgerud 2007 [non-football] | A |
| Small-sided games vs running | 4 × 4 min at 90–95 % HRmax as small-sided games or as running, 2×/week. Both improved VO2max, lactate threshold and match running; no difference between them. | Impellizzeri 2006 [youth] | A |
| | Meta-analysis: both small-sided games and running improved endurance with moderate effects. | Moran 2019 [youth] | A |
| In-season short intervals | 12–15 × 15 s at 120 % MAS / 15 s rest, plus 12–15 × 40 m all-out sprints with 30 s rest; 2 HIIT exercises a week for 10 weeks in-season. MAS +8.1 ± 3.1 %, 40-m time −3.5 ± 1.5 %; no change in the 10-week control period. | Dupont 2004 [pro] | B |
| Concurrent with strength | Pre-season, 2×/week for 8 weeks: 16 × 15 s at 120 % MAS / 15 s rest, plus 4 × 6RM strength (half squat, jump squat, high pull, bench, chin-up). Jump, 10-m and 30-m sprint, Yo-Yo IR and MAS all improved vs control. | Wong 2010 [pro] | A/B |
| VIFT for prescription | Runs set from VIFT gave less between-player HR variation than runs set from continuous-test speeds. | Buchheit 2008 [youth] | B |
| | Buchheit's tool: "typical values sit between 85 and 105 percent of vIFT for short HIIT runs"; "MAS should not be derived from vIFT for programming". | Buchheit, COD shuttle prescription page | C |
| | Buchheit's NSCA table: 15/15 at 95–100 % VIFT (straight line 100 %, 40-m shuttle 95 %); 30/30 at ~93 % VIFT; series of 7–15 min; 2–3 series; 3 min between series. **Verified in the full text, Dec 2026 (research notes 10 and 28):** the percentage is set by the type of rest, not by the track: 15/15 at 100 % with passive rest (straight line 10′ x 2–3 series, 3′ between; 40-m shuttle 7′–8′ x 2, 6–7′ active between), 95 % with 25 % active rest (shuttle, 15′) or a 10-s passive rest (shuttle, 7′); 30/30 at 93 % with passive rest on a 40-m shuttle (10′–12′ x 2–3, 3′ between) and at 90 % with 40 % active rest on a straight line (> 12′ x 2, 3′ between). So "straight line 100 %, 40-m shuttle 95 %" earlier in this cell did not match the table. | Buchheit, NSCA Hot Topic (PDF) | C |
| Programming framework | HIIT programming with emphasis on time at or near VO2max, work/relief manipulation and exercise mode. Only the citation and scope were checked; I did not use specific numbers from it. | Buchheit & Laursen 2013 Part I/II | C |
| Repeated sprints | Meta-analysis of programmes with ≤ 10-s sprints and ≤ 60-s recovery over 2–12 weeks. Moderate gains in repeated-sprint ability (ES −0.62) and intermittent running (−0.61). Small-to-moderate gains in 10–20 m sprint and CMJ. | Taylor 2015 | A |
| | "No one type of training" is best for RSA. Include (i) single-sprint training (sprint, strength/power) and (ii) high-intensity intervals at 80–90 % VO2max. | Bishop 2011 | C |
| Sprint interval training | Repeated 30-s all-out efforts. Small-to-moderate VO2max effect vs controls (d = 0.32), similar to moderate continuous training with less time. 16 RCTs, 318 people aged ~23 y. | Gist 2014 [non-football] | A |
| Speed | Specific sprint training had a moderate effect (ES −1.00, −3.2 %). Effects of resistance/plyometric training were largest over 31+ m; combined training was best over 0–10 m. | Rumpf 2016 [mixed sports] | A/C |
| Short sprint (≤ 20 m), football codes | 121 studies. Free sprinting ("primary") and football only: **no significant effect**. Resisted/assisted sprints, strength/power/plyometrics and combinations improved 0–20 m (SMD ≈ 0.4–0.9). High heterogeneity; possible publication bias. | Nicholson 2021 | A |
| Sprint and hamstrings | 6 weeks of pre-season resisted + unresisted sprint training increased biceps femoris long-head fascicle length more than the NHE and improved sprint mechanics. The NHE group did not get faster. Regional-elite players, n = 32, match-paired. | Mendiguchia 2020 | B |
| Sprint programming | Soccer players "may benefit more" from progressive sprint programmes like those in strength training and athletics than from typical research protocols. No dose numbers given. | Haugen 2014; Haugen 2019 | C |

### 2.2 Strength, power and injury-prevention exercises

| Topic | Finding | Source | Level |
|---|---|---|---|
| Heavy strength | Half squat 4 × 4RM plus 4 × 4 min intervals at 90–95 % HRmax, 2×/week for 8 weeks in pre-season. 1RM 116 → 176 kg (+52 %), 10-m sprint −0.06 s, CMJ +3 cm, VO2max +8.6 %. | Helgerud 2011 [pro] | B |
| | Half-squat 1RM correlated strongly with 0–30 m sprint and jump height. | Wisløff 2004 [pro] | B (correlational) |
| | "High loads, few repetitions and maximal mobilisation of force in the concentric mode" are effective. | Hoff & Helgerud 2004 | C |
| | Players need large strength increases for small performance gains. Explosive strength pairs best with high-intensity endurance. | Silva 2015 [mostly pro] | C |
| In-season dose | After 10 weeks of 2×/week in pre-season: 1 session/week maintained strength, 40-m sprint and jump for 12 weeks; 1 session every 2 weeks lost strength and sprint. | Rønnestad 2011 [pro] | B |
| | Strength maintained up to 32 weeks with 1 session/week and 1 set/exercise while relative load is kept. Endurance maintained with 2 sessions/week or 33–66 % less volume (13–26 min) while HR intensity is kept. | Spiering 2021 [general/athletes] | C |
| Unilateral | 5 weeks, 2×/week. Rear-foot-elevated split squat and back squat gave equal gains in strength, 40-m sprint and change of direction. | Speirs 2016 [youth, rugby] | A (small) |
| Plyometrics | Adult male soccer, 17 RCTs. Jump height, 20-m sprint and endurance improved; strength, other sprint distances and agility did not. Studies of low quality. | van de Hoef 2020 | A (low certainty) |
| | Review of 90 soccer studies. About 7 weeks, 1–2 sessions/week, ~80 jumps/session (140–240/week), maximal intent. Rest < 15 s between reps if needed, ≥ 30 s between sets, ≥ 24–48 h between sessions. ~10 % weekly increase; grass surface; well-rested state. With ~100–200 jumps/week at maximal intent, 48–168 h between sessions "seems effective". | Ramirez-Campillo 2022 | C |
| NHE, amateur RCT | 579 male amateurs (40 teams). 25 NHE sessions over 13 weeks. Hamstring injury incidence 0.25 vs 0.8 per 1000 h; OR 0.282 (95 % CI 0.110–0.721); compliance 91 %. No difference in severity. | van der Horst 2015 | A |
| NHE, mixed amateur/pro RCT | 942 players. 10-week progressive programme, then a weekly seasonal programme. Acute hamstring injuries 3.8 vs 13.1 per 100 player-seasons (RR 0.293). | Petersen 2011 | A |
| NHE protocol | 27 sessions over 10 weeks: from 1 session/week of 2 × 5 to 3 sessions/week of 3 sets of 12, 10, 8 in weeks 5–10 (Mjølsnes protocol). Hips fixed slightly flexed; brake the fall as long as possible; catch with the hands; push back up to minimise the concentric part. | Krommes 2017 [pro] (full text) | B |
| | Intermediate weeks: wk 2 = 2 × 2 × 6; wk 3 = 3 × 3 × 6–8; wk 4 = 3 × 3 × 8–10; in-season 1×/week 3 sets (12, 10, 8). | Petersen 2011 table *(secondary)*: J Clin Epidemiol letter and a medRxiv preprint, via search | C |
| NHE volume | Low-volume and high-volume NHE gave similarly large gains in eccentric strength (g 2.28 vs 2.12) and fascicle length after ≥ 6 weeks. | Cuthbert 2020 | A |
| NHE injury effect | Programmes including the NHE: RR 0.49 (15 studies). | van Dyk 2019 | A |
| | Reappraisal using only true RCTs: RR 0.59 (95 % CI 0.27–1.29), prediction interval 0.10–3.29, so the protective effect remains uncertain. | Impellizzeri 2021 | A (methods) |
| Copenhagen adduction | 35 semi-professional teams, 652 players. One exercise with 3 progression levels, 3×/week in pre-season (6–8 weeks) and 1×/week in-season (28 weeks). Average season prevalence of groin problems 13.5 % vs 21.3 %; OR 0.59 (0.40–0.86). | Harøy 2019 | A |
| | Levels (*registry text, moderate confidence*): L1 side-lying hip adduction; L2 short lever with support at the knee; L3 long lever with support at the ankle. | via search | C |
| | 3×/week for 8 weeks in place of the 11+ Nordic: eccentric adduction strength +8.9 % vs the standard 11+. The dose of "1 set of 3–15 reps per side" cannot be verified in the abstract of Harøy 2017 and is not attributed to it (Dec 2026). | Harøy 2017 [youth] | A |
| | 8-week in-season progressive programme: large eccentric adduction strength gain; median soreness 0–2; compliance 91 %. | Ishøi 2016 [youth] | A |
| Strength and injuries in general | Strength-training interventions: RR 0.315; stretching: no effect (RR 0.963); proprioception: RR 0.550. | Lauersen 2014 | A |
| | 6 strength RCTs (ages 12–40): RR 0.338. "A 10 % increase in strength training volume reduced the risk of injury by more than four percentage points." | Lauersen 2018 | A |
| FIFA 11+ | 4 RCTs in recreational/sub-elite football: overall injuries IRR 0.61 (0.48–0.77). | Thorborg 2017 | A |
| Adult guideline | Muscle-strengthening for all adults (WHO: ≥ 2 days/week, already cited in the repo). | Bull 2020 (WHO) | C |

### 2.3 Core

| Finding | Source | Level |
|---|---|---|
| Targeted core stability training "provides marginal benefits to athletic performance". Most studies combined core with other training. Not all studies even improved core measures. | Reed 2012 | A (systematic review) |
| Rehab-type low-load core work may not transfer to high-load, dynamic sport demands. Many programmes lack a scientific rationale. | Hibbs 2008 | C |
| Elite youth soccer, 9 weeks, 2–3×/week in-season core strength training. Trunk extensor strength +5 %, 10–20 m sprint −3 %, kicking +1 %. Stable and unstable surfaces did not differ. **No non-core control group.** | Prieske 2016 [youth] | B |
| 26 soccer studies, PEDro 3–6. Authors conclude core training improves power, speed, balance and agility; study quality is low. | Luo 2022 | A (low quality) |
| The Copenhagen adduction exercise also increased side-bridge measures (outcome tested). | Ishøi 2016 [youth] | A |

*Honest summary:* core training is cheap, low-risk and part of validated warm-ups such as the FIFA 11+. It has no standalone performance or injury effect that I could verify. Offer it as a 10-minute add-on.

### 2.4 Swimming and cycling as cross-training

| Finding | Source | Level |
|---|---|---|
| Resistance training combined with running, but not cycling, reduced hypertrophy and strength gains. Interference grew with endurance frequency and duration. | Wilson 2012 (21 studies) [non-football] | A |
| Strength gains were lower when aerobic work followed strength with 0 h between them than with 6 h or 24 h; 24 h gave the largest VO2peak gain. | Robineau 2016 (amateur rugby) | A (small) |
| Transfer of VO2max between modes exists but never exceeds sport-specific training. Running transfers most; swim training shows minimal transfer. | Tanaka 1994 | C |
| 10 weeks of swim interval training raised swimming VO2max but not treadmill-running VO2max. | Magel 1975 [non-football] | B |
| Active cool-down is "largely ineffective" for same- and next-day performance and does not significantly reduce soreness. It does not appear to blunt long-term adaptation. | Van Hooren & Peake 2018 | C |
| Swimming as post-match recovery: not tested on its own in any study found (also WEEK_PLANNING §3, PLANNING §2.2). | — | D |

### 2.5 Recovery windows and timing (inputs to the MD windows)

| Finding | Source | Level |
|---|---|---|
| At 72 h after a match, hamstring force (ES −0.7), physical performance (2–4 %), CK, well-being and DOMS were still impaired. "72 h post-match play is not long enough to completely restore homeostatic balance"; no one-size-fits-all. | Silva 2018 (77 studies) | A |
| Separating strength and endurance sessions by ≥ 6 h appears sufficient; order may matter less than recovery. | Robineau 2016; Tundidor-Duque 2026 (in PLANNING §2.2) | A/C |
| Pro clubs place strength on MD+3/MD-4 (73 % of clubs in 7-day weeks) and avoid it in congested weeks. | UKSCA/Buchheit survey (WEEK_PLANNING §1, not re-checked) | C |
| Pro training load falls from MD-4 to MD-1. MD-2 accelerations reach 56–61 % of match values. | Martín-García 2018 (PLANNING §2.1, not re-checked) [pro] | B |

**Inferred MD windows used below (D):**

- **Heavy lower-body strength, plyometrics, NHE build-up phase and max-speed sprints:** ≥ 72 h before a match, i.e. MD-3 or earlier, and ≥ MD+3. Reasons:
  - eccentric and neuromuscular fatigue and DOMS;
  - Silva 2018 shows hamstring force is still down at 72 h after a match;
  - the app's existing ≥ 3-day rule.
- **Metabolic HIIT:** also ≥ MD-3 / ≥ MD+3 (existing app rule). Pros do hard conditioning on MD-4/MD-3 [pro].
- **Upper body, core and recovery work:** close to a match is acceptable, but never on MD-1 beyond mobility (existing rule).

---

## 3. Selection logic

### 3.1 Intensity classes (map onto existing slots)

| Class | Meaning | Workouts | Existing slot |
|---|---|---|---|
| **REC** recovery | RPE ≤ 3, ≤ 30 min, HR < 70 % HRmax, no impact or low impact | R2, X1, X2, M1 | mobility / conditioning (easy) |
| **EASY** easy aerobic | RPE 3–4, 60–75 % HRmax, 25–45 min | R1, X1 (longer), X6 (easy variant) | conditioning |
| **LOWLEG** low leg cost | Upper body, core, *habituated* low-volume NHE/Copenhagen maintenance (≤ 2 sets) | S8, C1, C2, S4-maintenance, S5-maintenance | upperCore |
| **HMET** hard metabolic | RPE ≥ 7, HR ≥ 85–90 % HRmax | R3, R4, R5, R8, R10, X3, X4, X5, X6 (intervals) | conditioning (intervals) |
| **HNM** hard neuromuscular (legs) | Heavy legs, jumps, max sprints, NHE build-up | S1, S2, S3, S4-build, S6, S7, R6, R7 | strength |

The existing "easy or hard, not in between" rule (PLANNING R5.5) stays. There is no "moderate" extra; X5 is the only exception, as a non-starter top-up.

### 3.2 Decision table: calendar × state → allowed classes

Evaluate every row. The **most restrictive** result wins.

**A. Match calendar** (to = days to next match, since = days since last match)

| Situation | Allowed | Source / level |
|---|---|---|
| MD (match day) | nothing | app rule |
| MD-1 | REC: mobility ≤ 15 min only | app rule; pro MD-1 lowest load [pro] (C) |
| MD-2 | REC, EASY ≤ 30 min, LOWLEG (no Copenhagen or NHE build-up). *Optional, PO decision:* "speed primer" R7-lite (≤ 6 × 10–20 m, full rest) only if readiness green and since ≥ 3 | MD-2 still carries 56–61 % of match acc/dec in pros [Martín-García 2018, pro]; primer: elite observational data now exist for > 95 % of maximal sprint speed on MD-2 (no match hamstring injury after such exposures; 627 players, 96 injuries, 36 team seasons; observational, wide confidence interval) [Buchheit, Settembre, Hader, McHugh 2023, Biol Sport 40(4):1057–1067, https://doi.org/10.5114/biolsport.2023.125595] (C, Dec 2026; was D). R7-lite (accelerations over 10–20 m) does not reach > 95 % of maximal speed, so its content does not match this basis; the variant with 2–3 flying runs would, and is a PO decision, not a prevention claim |
| MD-3 | all classes; at most **one** hard extra (HMET or HNM) | app rule (≥ 3 days); Silva 2018 (A) |
| ≥ MD-4 | all classes | |
| MD+1 | REC. If the player was on the pitch < 45 min (or match sRPE < 50 % of their median), X5 top-up | app rule; PLANNING R5.9 [Martín-García 2018, pro] (B/D) |
| MD+2 | REC, LOWLEG (upper body/core). If a team session is scheduled: only M1 and the recovery routines B1 and B4 (decided 4 Dec 2026, G18; `WorkoutRules.teamAfterMatchOptions`) | app rule; PLANNING R5.8 |
| MD+3 | all classes **if** readiness green and soreness item ≥ 3/5; otherwise REC/EASY/LOWLEG | Silva 2018: 72 h not always enough (A); gating D |
| Two matches ≤ 4 days apart | between them: REC + LOWLEG only | app congestion rule (D) |

*Implemented on the screens:* the activity rows ("Easy and hard") and the line under the headline count a workout as hard only in its current phase and never as the MD-2 primer (`WorkoutPlanner.fitsHardToday`), so on MD-2 both say "easy only". When nothing in the library fits, the line gives only the reason, not "Only easy sessions today"; on MD+2 with a team session M1, B1 and B4 fit (G18), so the line reads "Only easy sessions today." with the reason, which names them. On MD+1 the headline names the top-up when X5 fits.

**B. State overlays** (from READINESS/LOAD; thresholds are app defaults, D)

| State | Effect |
|---|---|
| Marked **ill** in today's check-in | Nothing today, not even REC: rest, with the same sentence as the day advice (`WorkoutBlock.ill`; the week plan leaves today empty with that note) |
| Readiness **red** today | REC only today (existing). Red on 2 consecutive mornings → this week's extras = strength 1 + mobility (PLANNING R13) |
| Readiness off on ≥ 3 of the last 5 mornings, or red two in a row (PLANNING R13) | No HMET or HNM today and the next 2 days, the same 3 days the day advice and the week plan name (`WorkoutBlock.readinessTrend`, text "No gym or intervals for 3 days: your readiness has been below usual") |
| Readiness **orange**, or last night 6 h or less (on the minutes shown, as readiness) | No HMET or HNM today (existing) |
| Soreness item ≤ 2/5 (legs) | Treat as orange for leg classes (no HNM, no running HMET); bike/swim EASY allowed (D) |
| FI ≥ light threshold (LOAD §3.6) | No HMET/HNM in the next 48 h; minutes × 0.8 (LOAD §3.7); on these days set-based strength and interval workouts lose one set per exercise, or one bout when it has one set (decided 4 Dec 2026, L14) |
| FI ≥ recovery threshold | Today REC only; this week: no intervals, strength ≤ 1, conditioning −1 (as in a week well above usual load: only the first lower-body strength session of the week, no other hard class; `WorkoutRules.evaluate`). The rule holds to the end of the week (Monday start, `Trends.weekCalendar`) once any morning of this week reached the recovery level: each earlier morning's index is recomputed from the sessions that had ended by then (`ResidualFatigue.weekPeak`, at most 7 evaluations), so a later fall of the index does not lift it; a new week starts free. The week plan and the Today extras take the same rule (`ActivityPlanContext.fatigueWeekPeak`, `ActivitySuggester`): no intervals, no second gym strength, one conditioning extra less on the days of that week. *As built, #425, #559.* |
| A7/U7 > 1.3 (`loadWellAbove`) | No *extra* hard session this week; minutes × 0.9 (LOAD §3.7). Strength 1/week kept as the maintenance dose [Rønnestad 2011; Spiering 2021]. Set-based strength and interval workouts that still fit lose one set per exercise or one bout (L14) |
| A7/U7 < 0.7 for ≥ 14 days, no break/illness flag | Offer +1 conditioning slot (LOAD §3.7) |
| Projected week would have ≥ 3 hard days in a row | Move or drop the hard extra (PLANNING R5.2). *Implemented:* today's hard extras are blocked from the player's own light streak limit (`TrainingMemory.limits.light`, 1–3, 2 by default), the same limit the day advice uses |
| Same day as a team session | Strength allowed "after team training, or ≥ 3 h apart (6 h is better)" (text only; no hour check in code). HMET extras not on team days (D: the team session usually carries the intensity). If strength and conditioning fall on the same day, do strength first [Eddens 2018: strength before endurance, leg dynamic strength +6.91 % (95 % CI 1.96–11.87), 10 studies, https://doi.org/10.1007/s40279-017-0784-1, abstract only]; one study in elite U18 footballers pointed the other way, not significant [Enright 2015, Eur J Appl Physiol, https://doi.org/10.1007/s00421-015-3218-5, abstract only]. (Earlier versions cited Robineau 2016, which tested the length of the gap, not the order.) |
| A break plan runs (`TrainingPlanner.pausesTeam`) | The team does not train: no team days, and the weekly caps use T = 0, so the break's two hard sessions a week fit (`WeeklySchedule.paused`) |
| The running plan's week (decided 4 Dec 2026, G16) | A comeback week without intervals (ease-in, rebuild): no HMET or sprint session; a break's rest week: no HMET or HNM. Reason "Your plan this week …" (`WorkoutBlock.planWeek`, `PlanSnapshot.libraryWeeks`). With the ambition "keep up" and no intervals in the week, HMET and sprints stay open with one sentence on their page (`WorkoutNote.keepUpWeek`) |

**C. Pain gate:** see §3.3.

**D. Weekly caps** (in-season defaults; team sessions per week = T)

| Extra type | T ≤ 1 | T = 2 | T ≥ 3 | Basis |
|---|---|---|---|---|
| Lower-body strength (S1/S2/S6/S7) | 2 | 1 (2 if strength goal) | 1 | Rønnestad 2011 [pro]; Spiering 2021; WHO ≥ 2 days |
| HMET running/bike intervals | 1–2 | 1 | 0 (team sessions carry it) | Dupont 2004 used 2/week [pro]; existing app caps |
| Plyometrics (S3) | 1–2 | 1 | 0–1 (only if no lower-body strength that week) | Ramirez-Campillo 2022 |
| Max-speed or acceleration sprints (R6/R7) | 1–2 | 1 | 1 | Inferred; low volume, high quality (D) |
| NHE maintenance | 1 | 1 | 1 | Petersen 2011 seasonal; Cuthbert 2020 |
| Copenhagen maintenance | 1 | 1 | 1 | Harøy 2019 (1×/week in-season) |
| Upper body / core | 1–2 | 1 | 1 | existing caps; WHO. Upper body counts days: parts on one day are one session (decided 4 Dec 2026, G15) |
| REC | ≤ 3 | ≤ 3 | ≤ 3 | existing mobility cap |

*Implemented:* a workout's page says today's cap from this table ("Up to N× a week", `WorkoutPlanner.weeklyCap`), not the catalogue's `weeklyMax`; a cap of 0 shows no frequency. The goal a workout was picked under goes with it to its page, so "2 if strength goal" holds there and on the watch too. At T ≥ 3 with leg strength done, plyometrics name that reason (`WorkoutBlock.jumpsAfterStrength`).

**Pre-season** (PLANNING R8): Copenhagen 3×/week [Harøy 2019]; NHE following the 10-week ramp or a low-volume version; strength 2×/week [Helgerud 2011; Rønnestad 2011, pro]; HMET 2×/week [Helgerud 2001; Dupont 2004].

### 3.3 Pain gate (D, safety-first; not medical advice)

The app is not a medical device. It must never encourage training through pain. The pain-monitoring model (pain ≤ 5/10 during and after activity, settling by next morning [Silbernagel 2007]) was tested **inside supervised Achilles-tendinopathy rehab**. It is not a licence for an app to load a painful area, so the app does not use it for prescriptions.

| Logged pain | Rule |
|---|---|
| Sharp or sudden pain, swelling, pain that changes how you walk or run, pain at rest or at night, any pain ≥ 4/10, or chest pain, dizziness or unusual breathlessness | No workout suggestions for that day except "rest". Text: "See a physio or doctor before training." Chest symptoms: "stop and seek medical help". Keep this until the player clears the flag. |
| Pain 1–3/10 in a body region, dull, known soreness/DOMS | Exclude every workout that loads that region hard (table below). REC/LOWLEG for other regions stay allowed. If the same region is flagged on ≥ 3 of 7 days, show "persistent: get it checked". |
| No region given (soreness item low) | Treat as legs (overlay B). |
| An emergency answer or a knock to the head (PAIN_LOG.md rules 1 and 3) | Nothing at all, not even REC; the screens say "Pain log: no training suggestions today" (`WorkoutBlock.painLogStop`), not "only easy recovery". |
| The week plan (decided 4 Dec 2026, S5) | Today it leaves out every extra that loads a logged area (1/10 or more); on the following days every extra that loads an area at 4/10 or more (an open yes answer counts as 10, an emergency or a head knock as every area), until an update brings it below 4/10 (`PainAreaFilter`). A freed day can take an extra that does not load the area; mobility loads none and stays. |

| Region flagged | Exclude |
|---|---|
| Hamstring / back of thigh | R3–R8, R10 running intervals and sprints, S3, S4, S1 hinge (RDL/deadlift) |
| Groin / adductor | S5, R4/R5 shuttle variants, R7 cuts, R10, the swims X1 and X6 (V8: left out, not modified) |
| Knee | S3, deep-flexion strength (S1 squat depth, S6), R6/R7, downhill running |
| Ankle / Achilles / calf | S3, R4–R8, R10, running in general → bike/swim instead |
| Lower back | S1 heavy axial loading, C2 rollouts; C1 bird-dog/side plank allowed if pain-free (D) |
| Shoulder | S8 pressing/overhead, swimming freestyle/butterfly (X1/X6) |

**Week-plan extras (decided 4 Dec 2026, S5):** the week plan's generic extras load what their how-to names: the gym kinds the gym catalogue's regions of the named exercises, the others their library card's (`ActivityKind.regions`); an off-season plan's session its own card's.

| Week-plan extra | Stands for | Regions |
|---|---|---|
| Gym: strength | back squat, forward lunge, Romanian deadlift, Nordic, standing calf raise | ankle, calf, knee, hamstring, hip, lower back |
| Gym: upper body & core | push-up, bench press, barbell row, front plank, side plank | lower back, other |
| Swimming | X1 | other |
| Cycling | X2 | knee |
| Mobility / yoga | M1 | none |
| Easy run | R1 | ankle, calf |
| Intervals | R3 | hamstring, calf, ankle |

### 3.4 Goal menus: what the player picks → candidate workouts

The menus list workouts in order of preference; the gates in §3.2–3.3 filter them.

| Activity | Goal ("what do you want to improve?") | Workouts |
|---|---|---|
| Running | Aerobic base / fitness to last the game | R1, R3 (when allowed), R10 |
| Running | VO2max / "engine" (hard) | R3, R4, R5 |
| Running | Top speed | R6 (+ S1 or S3 in the same week) |
| Running | Acceleration / first steps | R7 hill/resisted + S3 or S1 (free flat sprints alone are not enough [Nicholson 2021]) |
| Running | Repeated sprints | R8 (+ R3/R4 in other weeks [Bishop 2011]) |
| Running | Recovery | R2 (offer X2/X1 first if impact should be avoided) |
| Strength/gym | Leg strength | S1 (in-season S2) |
| Strength/gym | Power / jump | S3 (+ S1) |
| Strength/gym | Hamstrings | S4 (+ R6 as the sprint stimulus [Mendiguchia 2020]) |
| Strength/gym | Groin / adductors | S5 |
| Strength/gym | Single-leg strength & balance | S6 |
| Strength/gym | No gym (home) | S7 |
| Strength/gym | Upper body | S8 |
| Core | Trunk control (honest: small evidence) | C1, C2, S5 L1–L2 |
| Swimming | Recovery | X1 |
| Swimming | General fitness (low impact, little transfer to running) | X6 |
| Cycling | Recovery | X2 |
| Cycling | Aerobic HIIT without impact | X3 |
| Cycling | Short and hard (time-poor) | X4 |
| Cycling | Top-up after little match time | X5 |

If the chosen goal has no allowed workout today, the app says why ("Intervals need 3 days to the match; Friday works") and offers the nearest allowed item (for example X2 or C1).

### 3.5 Choosing between allowed workouts (D)

1. **Goal match** (§3.4).
2. **Equipment and access:** gym, bike, pool, partner for the NHE, hill, VIFT tested?
3. **Interference:** if lower-body strength is planned within 24 h or strength is the goal, prefer bike conditioning (X3/X4) over running as the gentler choice for the legs [Schumann 2022: the type of aerobic work did not decide the interference; Wilson 2012 found running worse, now superseded].
4. **Hard-day clustering:** put a hard extra on the same day as the hardest team session (after it) or on a free day ≥ 3 days from both matches (existing R5.3).
5. **Novelty and soreness:** the first 2 exposures of NHE, Copenhagen, plyometrics or heavy strength get the *lowest* level. They only go on ≥ MD-4 days, because unaccustomed eccentric work causes the most DOMS (D; Ishøi 2016 reported low soreness with progressive dosing).
6. **Learnt dismissals** (existing R5 adaptation).

### 3.6 Progression over weeks (D unless cited)

- **Block structure:** 4-week blocks. Weeks 1–3 progress; week 4 drops volume by ~30–40 % with intensity kept. Taper evidence: Bosquet 2007 in WEEK_PLANNING §6, non-football.
- **Progression gate** (PLANNING R8): advance a workout's level only if:
  - the previous 2 exposures were completed;
  - session RPE was within target (an unrated session neither counts nor breaks the run, `WorkoutProgression.progress`; the effort of a gym set is not held against the Nordic or Copenhagen inside it);
  - no red readiness on the following morning;
  - no pain flag in the region.
  - Otherwise repeat the level.
- **Per workout:** see each card ("Progression").
- **After ≥ 14 days without that workout type** (illness, holiday): restart one level lower; for NHE, Copenhagen and plyometrics, restart at level 1. Repeated-bout protection is assumed to fade (D).
- **History the app keeps:** the progression replays a workout's completed sessions from the start, so the extras log trims everything older than 60 days except completed library workouts and gym sets (`ActivityLogRetention`). Trimming those would move the block start (the lighter week would stop coming after 8 weeks) and could lower the level.
- **Retesting:** 30-15 IFT every 6–8 weeks. The app already prompts a re-test when VIFT is older than 12 weeks (FITNESS.md); a 6–8-week cycle is my proposal (D).

---

## 4. Workout library (28 workouts)

**Shared warm-up W:** 8–10 min easy jog or bike, then 5 min of dynamic drills (skips, lunges with rotation, leg swings, high knees). Before running HMET or sprints, add 3 progressive 60-m runs at about 60/75/90 % effort. FIFA 11+ part 1 is an acceptable alternative warm-up [Thorborg 2017] (D for its use as a warm-up for extras).

**Shared cool-down:** 5–10 min easy, optional. Cool-down does not speed up recovery [Van Hooren & Peake 2018]; its effect on soreness is unclear (Dupuy 2018 found lower soreness with active recovery, football studies did not). Say so in the app.

### Running

#### R1. Easy aerobic run
- **Goal:** aerobic base and general fitness at low cost.
- **Who:** players with ≤ 2 team sessions; pre-season base weeks; break periods.
- **Protocol:** W (short), then **25–45 min continuous at 60–75 % HRmax** (RPE 3–4, can talk in sentences), then 5 min walk.
- **Duration:** 39–59 min (run 25 → 45 min, with the short W and the walk; §5.1).
- **Anchors:** HR 60–75 % HRmax; RPE 3–4. Without an HR strap: talk test.
- **Frequency:** 1–2×/week (conditioning slot).
- **MD window:** ≥ MD-2 and ≥ MD+2 with no team session that day; MD+1 only as R2.
- **Progression:** +5 min per week up to 45 min. Then switch the goal to R3/R4 rather than going longer (D).
- **Contraindications:** pain gate; red readiness.
- **Why:** low-intensity running adds aerobic volume at little fatigue cost. Helgerud 2007 found 70 % HRmax running *less* effective for VO2max than 4×4, so R1 is for base and volume, not for peak fitness.
- **Evidence:** C/D (no football study of extra easy runs).

#### R2. Recovery jog
- **Goal:** easy movement after a match or a hard day (optional).
- **Who:** anyone who wants to move rather than rest.
- **Protocol:** **15–25 min at ≤ 65 % HRmax, RPE ≤ 3**, flat soft surface, optionally with 5 min of mobility.
- **Duration:** 20–30 min.
- **Anchors:** HR ≤ 65 % HRmax; RPE 2–3.
- **Frequency:** ≤ 2×/week.
- **MD window:** MD+1, MD+2 (only without a team session), any free day; not MD-1 (mobility only).
- **Progression:** none.
- **Contraindications:** any leg pain flag → X2/X1 instead.
- **Why:** active recovery does not speed up next-day performance, and its effect on soreness is unclear (lower soreness in a meta-analysis [Dupuy 2018], none in football studies [Andersson 2008]). It is offered for players who like to move, with that stated.
- **Evidence:** C. Sources: Van Hooren & Peake 2018; WEEK_PLANNING §3.

#### R3. 4×4 min aerobic intervals ("Norwegian 4×4")
- **Goal:** VO2max and match running capacity.
- **Who:** ≤ 2 team sessions a week; pre-season; breaks; low-exposure weeks.
- **Protocol:**
  - W plus progressive runs;
  - **4 × 4 min at 90–95 % HRmax, 3 min active jog at ~70 % HRmax between** (uphill or flat; the original used treadmill/uphill running);
  - 5 min easy.
- **Duration:** 43 min (3 × 4) to 50 min (4 × 4) as the app plans it: W, the progressive runs, the bouts with their jogs and the cool-down (§5.1).
- **Anchors:** HR 90–95 % HRmax in the last 2 min of each bout (HR rises during the first 1–2 min); RPE 8. Without HR: the fastest pace you could hold for 4 min, ending each bout "nearly empty".
- **Frequency:** 2×/week in the 8-week studies (pre-season); in-season 1×/week as an extra (D).
- **MD window:** ≥ MD-3 and ≥ MD+3; not on team days.
- **Progression:** wk 1: 3 × 4 min; wk 2: 4 × 4 min; then keep 4 × 4 and let pace rise at the same HR (D).
- **Contraindications:** orange/red readiness; FI ≥ light; hamstring/calf/Achilles pain → X3 (bike). Ask about known heart disease (generic PAR-Q-type screen, D).
- **Why:** in junior elite players, 4×4 at 90–95 % HRmax twice a week raised VO2max by about 6 mL/kg/min and match distance by 20 % [Helgerud 2001]. In moderately trained men it beat lower-intensity work [Helgerud 2007].
- **Evidence:** A (small RCTs) [youth / non-football]. Amateur transfer inferred.

#### R4. 15/15 intermittent runs (VIFT-based)
- **Goal:** aerobic power and intermittent capacity; football-like on-off running.
- **Who:** players with a 30-15 IFT result (VIFT); ≤ 2 team sessions.
- **Protocol:**
  - W plus progressive runs;
  - **2–3 series of 6–10 min of 15 s run / 15 s passive rest, 3 min walk between series**;
  - straight line at **95–100 % VIFT**, or 40-m shuttle at **~95 % VIFT**;
  - 5 min easy.
  - Why 95 % on the shuttle: the NSCA table gives 100 % for 15/15 with passive rest on a 40-m shuttle (series of 7′–8′) and 95 % only with a 25 % active rest or a 10-s rest, so the table does not support 95 % for this protocol. 95 % stays as a deliberate, more cautious choice for amateurs: the article's own worked example computes a 15 s–15 s run at 95 % of VIFT, also on a shuttle (75 m straight, 72 m shuttle), and going to 100 % with a shorter distance would be a choice, not a correction (Dec 2026, research notes 10 and 28).
  - Distance per 15 s = %VIFT × VIFT / 3.6 × 15. Example: VIFT 19 km/h at 95 % = 75 m. Shuttle versions need a turn allowance (the 30-15 IFT itself counts 0.7 s per turn; FITNESS_TESTS.md).
- **Duration:** 40 min (2 × 6 min) to 60 min (3 × 10 min) as the app plans it: W, the progressive runs, the series with their 3-min walks and the cool-down (§5.1).
- **Anchors:** %VIFT distance with cones. RPE 8–9 by the end of a series. HR lags in short intervals, so HR is not used to set pace; reaching ≥ 90 % HRmax by the end of a series is a check (D).
- **Without VIFT:** 15 s fast running (RPE 8, "fast but relaxed, not a sprint") / 15 s rest. Prompt the player to do the 30-15 IFT.
- **Frequency:** 1×/week in-season (2× in pre-season or breaks).
- **MD window:** ≥ MD-3 and ≥ MD+3.
- **Progression:** 2 × 6 min → 2 × 8 → 3 × 8 → 3 × 10; then %VIFT 95 → 100 (straight line).
- **Contraindications:** groin pain → straight-line or bike variant; hamstring pain → X3.
- **Why:** in-season 15-s runs at 120 % MAS with 15-s rest, twice a week, improved MAS by 8 % and 40-m sprint time by 3.5 % in pros [Dupont 2004]. VIFT-based runs equalise effort between players better than continuous-test speeds [Buchheit 2008].
- **Evidence:** B [pro] for the protocol; B [youth] for VIFT individualisation; % values C (Buchheit's tool and table).
- **Do not use `MAS_est` (VIFT − 2) for distances** (Buchheit page).

#### R5. 30/30 shuttle intervals
- **Goal:** aerobic power with changes of direction (more football-specific, more load on hamstrings and adductors).
- **Who:** VIFT known; no groin or hamstring flags.
- **Protocol:** W, then **2 series × 10–12 min of 30 s run at ~90–93 % VIFT over 40-m shuttles / 30 s passive, 3 min between series**, then easy.
  - Dec 2026 (NSCA table, research notes 10 and 28): for a 40-m shuttle with passive rest the table gives exactly 93 %; 90 % belongs to a straight line with a 40 % active rest. The code uses 90–93 % (`Workouts.swift`); narrowing it to 93 % needs code, not done here.
- **Duration:** 43 min (2 × 8 min) to 51 min (2 × 12 min) (§5.1).
- **Anchors:** %VIFT distance per 30 s; RPE 8.
- **Frequency:** alternate with R4, 1×/week total.
- **MD window:** ≥ MD-3 and ≥ MD+3.
- **Progression:** 2 × 8 → 2 × 10 → 2 × 12 min.
- **Contraindications:** groin/adductor or hamstring pain; change-of-direction work is not suitable for knee/ankle flags.
- **Why:** Buchheit sets 30-s formats below the 15-s ones (around 90–93 % VIFT) because longer runs cannot be held at 100 %.
- **Evidence:** C. The NSCA table cells were verified in the full text in Dec 2026; the percentage depends on the type of rest (see §2).

#### R6. Max-speed sprints
- **Goal:** top speed, and a high-speed hamstring stimulus.
- **Who:** anyone without a hamstring flag; best in weeks with few team sprints (low-exposure weeks, breaks).
- **Protocol:**
  - W plus 3 progressive runs plus 4 × 20 m build-ups;
  - **4–6 sprints of 30–40 m at maximal intent (20 m build-in + 10–20 m flying), walk back plus rest to 2–3 min between reps**;
  - total high-speed distance ~150–250 m;
  - stop the session if reps feel slower or any hamstring tightness appears.
- **Duration:** 35–41 min: W, progressive runs and build-ups take about 22 min before the first sprint (§5.1).
- **Anchors:** "100 % effort, relaxed face and shoulders". Do not gate on watch speed: 1 Hz GPS under-reads short sprints (FITNESS.md). Show top speed only as information.
- **Frequency:** 1×/week (2× in breaks).
- **MD window:** ≥ MD-3 and ≥ MD+3. **Flying-lite on MD-2 (Dec 2026, decision P17):** 2–3 flying runs of 10–20 m, 3 min walk-back rest, offered as the alternative to the R7-lite accelerations (the player picks one). Same conditions as R7-lite: readiness green and since ≥ 3; hamstring pain blocks it. Two cautions of ours on top (D): only for a player past R6's first level, which is still run at 90–95 % (`WorkoutRules.flyingLiteMinLevel`; before that R6 keeps 3 days from a match), and after R6's own warm-up with its build-ups, because the runs are flat out. The wording makes no injury-prevention claim; the basis is Buchheit 2023 (observational). Code: `WorkoutVariant.flyingLite`.
- **Progression:** wk 1: 3 × 30 m at ~90–95 %; wk 2: 4 × 30 m max; wk 3: 5 × 40 m; wk 4: back to 3 reps (D, following Haugen 2014's call for strength-training-like progression).
- **Contraindications:** hamstring/calf/Achilles pain; readiness orange/red; FI ≥ light; cold muscles (never without W).
- **Why:**
  - Specific sprint training has a moderate effect on sprint time [Rumpf 2016].
  - Pre-season sprint training increased biceps femoris fascicle length more than the NHE and improved sprint mechanics in soccer players [Mendiguchia 2020].
  - Dose numbers are inferred.
- **Evidence:** A/B for the principle; D for dose.

#### R7. Acceleration: hill or resisted sprints
- **Goal:** first 5–20 m.
- **Who:** anyone; a hill (5–10 % grade) or a sled/partner band is needed for the resisted part.
- **Protocol:**
  - W;
  - **6–8 × 10–20 m uphill or resisted sprints (load that slows you only slightly; D), walk back plus 60–90 s rest**;
  - then **3–4 × 10–20 m free sprints** from varied starts (standing, side-on, after a jog), 60–90 s rest;
  - total 10–12 sprints.
- **Duration:** 34–39 min (§5.1).
- **Anchors:** maximal intent, full recovery between reps.
- **Frequency:** 1×/week; pair with S1 or S3 in the same week.
- **MD window:** ≥ MD-3 and ≥ MD+3. **R7-lite** (≤ 6 × 10–20 m flat, full rest, no resistance) also on MD-2 if green and since ≥ 3 (for a later day, whose readiness is not known yet, if that morning is not orange or red). This is a PO decision; evidence D. Alternative on the same day: R6 flying-lite (see R6). Levels: 6 + 4, 7 + 3 and 8 + 4 sprints.
- **Progression:** sets 6 → 8 resisted; distance 10 → 20 m.
- **Contraindications:** hamstring/groin/calf pain.
- **Why:** in football-code athletes, free sprinting alone did not improve 0–20 m. Resisted sprints (SMD ≈ 0.5–0.75), strength/plyometrics (≈ 0.4–0.64) and combined training (≈ 0.56–0.92) did [Nicholson 2021].
- **Evidence:** A for the method choice; D for dose.

#### R8. Repeated-sprint set
- **Goal:** repeated-sprint ability: sprinting again after short breaks.
- **Who:** ≤ 2 team sessions; mid-season maintenance; no hamstring flags.
- **Protocol:**
  - W plus progressive runs;
  - **2–3 sets of 6 × 20–30 m all-out, start every 20–25 s (≈ 15–20 s rest), 4–5 min easy walking between sets**;
  - pro-tested alternative: **12–15 × 40 m all-out with 30 s rest** [Dupont 2004].
- **Duration:** 34–41 min (§5.1).
- **Anchors:** all-out each rep; RPE 9 at the end. Stop a set if the player slows markedly (D).
- **Frequency:** 1×/week, in place of R4 that week (D).
- **MD window:** ≥ MD-3 and ≥ MD+3.
- **Progression:** 2 sets → 3 sets; 20 m → 30 m.
- **Contraindications:** hamstring/calf pain; orange/red readiness.
- **Why:** sprints of ≤ 10 s with ≤ 60 s recovery over 2–12 weeks gave moderate improvements in repeated-sprint ability and intermittent running [Taylor 2015]. Combine with single-sprint work and HIIT [Bishop 2011].
- **Evidence:** A for the principle; set structure C/D.

#### R9. Running sprint intervals (30 s)
- **Goal:** time-efficient aerobic and anaerobic stimulus.
- **Who:** time-poor players, breaks. Prefer the bike version X4, because maximal 30-s runs are hard on hamstrings.
- **Protocol:** W, then **4–6 × 30 s near-maximal uphill run, 3–4 min walk between**, then easy.
- **Duration:** 34–42 min (§5.1).
- **Anchors:** RPE 9–10.
- **Frequency:** ≤ 1×/week.
- **MD window:** ≥ MD-3 and ≥ MD+3.
- **Progression:** 4 → 6 reps.
- **Contraindications:** any leg pain; beginners (use X4).
- **Why:** repeated 30-s all-out efforts improve VO2max as much as moderate continuous training, with less time (d = 0.32 vs control) [Gist 2014].
- **Evidence:** A [non-football]. Rep count and rest are typical SIT values, not checked in Gist (D).

#### R10. Small-sided game or futsal pickup
- **Goal:** aerobic power with the ball; fun, high adherence.
- **Who:** players with ≤ 2 team sessions who can join a pickup game.
- **Protocol:** W, then **4 × 4 min of 3v3–5v5 play, 3 min easy between**; or a 40–60 min casual futsal/pickup game logged as a session with RPE.
- **Duration:** 35–60 min.
- **Anchors:** HR 90–95 % HRmax in the 4-min bouts; RPE 7–8.
- **Frequency:** counts as the weekly HMET extra.
- **MD window:** ≥ MD-3 and ≥ MD+3.
- **Progression:** —.
- **Contraindications:** pain gate (contact, COD).
- **Why:** 4 × 4 min at 90–95 % HRmax as small-sided games improved fitness and match running as much as running intervals [Impellizzeri 2006, youth]. Both modes improve endurance [Moran 2019, youth]. Recreational football raised VO2max in mostly untrained adults (Milanović 2015, PLANNING §2.2).
- **Evidence:** A [youth]; casual-game form D (intensity not controlled).

### Strength / gym

#### S1. Heavy lower-body strength (gym)
- **Goal:** maximal leg strength and its transfer to sprint and jump.
- **Who:** gym access; ≥ 2 weeks of technique practice; no back or knee flags.
- **Protocol:**
  - W plus 2 warm-up sets per main lift;
  - **A. half or back squat or trap-bar deadlift: 4 × 4 at a load you could lift ~5–6 times (RIR 1–2), 3 min rest**;
  - **B. rear-foot-elevated split squat: 3 × 6 per leg, 2 min**;
  - **C. Nordic hamstring: 2 × 4–6** (see S4 for the build-up);
  - **D. standing calf raise: 3 × 8–10**.
  - Lift with maximal intent on the way up (move the bar as fast as possible), controlled lowering.
- **Duration:** 45–50 min.
- **Anchors:** RIR 1–2 (reps in reserve); session RPE 7–8. Optional %1RM: ~85–90 % on the main lift.
- **Frequency:** pre-season 2×/week; in-season 1×/week (2× if T ≤ 1 or a strength goal).
- **MD window:** ≥ MD-3 and ≥ MD+3. Best after the hardest team session on MD-4/MD-3, or ≥ 3 h from it (6 h better).
- **Progression:** weeks 1–2 RIR 3 (learning, less DOMS). Then add 2.5–5 kg when all 4 × 4 are done at RIR ≥ 2. Week 4 of each block: 3 × 4.
- **Contraindications:** back/knee pain flag; first exposure fewer than 4 days before a match; orange/red readiness; FI ≥ light.
- **Why:** 4 × 4RM half squats twice a week for 8 weeks raised 1RM by 52 % and improved 10-m sprint and CMJ in elite players, without blunting VO2max gains from concurrent 4×4 intervals [Helgerud 2011, pro]. Squat strength correlates strongly with sprint and jump [Wisløff 2004, pro].
- **Evidence:** B [pro]; amateur transfer inferred. Untrained amateurs likely gain at least as much (D).

#### S2. In-season minimal-dose legs (20 min)
- **Goal:** keep strength gained in pre-season with minimal fatigue.
- **Who:** T ≥ 2, in-season, time-poor.
- **Protocol:** W (short), then **squat or trap-bar 2 × 3–5 at the same heavy load as in pre-season (RIR 2)**, **split squat 1–2 × 6 per leg**, **NHE 1–2 × 5**.
- **Duration:** 20–25 min.
- **Anchors:** keep the *load*, cut the sets.
- **Frequency:** 1×/week, never less often than every 7–8 days.
- **MD window:** ≥ MD-3 and ≥ MD+3 (D: lower volume, but same intensity).
- **Progression:** keep load; top up to S1 in low-exposure weeks.
- **Contraindications:** as S1.
- **Why:**
  - 1 session/week maintained strength, sprint and jump for 12 weeks; every second week did not [Rønnestad 2011, pro].
  - Strength is maintained with as little as 1 set per exercise if relative load is kept [Spiering 2021].
- **Evidence:** B [pro] + C.

#### S3. Plyometrics / power
- **Goal:** jump height, short sprint, explosiveness.
- **Who:** no knee/ankle/Achilles flags; on grass or turf; fresh.
- **Protocol:**
  - W plus 2 × 5 submax jumps;
  - **60–80 foot contacts at maximal intent**;
  - example: CMJ 3 × 5; broad jump 3 × 4; lateral bound 3 × 4 per side; pogo hops 2 × 10; single-leg forward hop 2 × 4 per leg;
  - < 15 s between reps if needed, ≥ 30–60 s between sets;
  - stop when jumps get visibly lower.
- **Duration:** 26–32 min (§5.1).
- **Anchors:** quality, max intent, quiet landings. RPE is not useful here.
- **Frequency:** 1–2×/week (≥ 48 h apart); 0–1 when T ≥ 3.
- **MD window:** ≥ MD-3 and ≥ MD+3 (D). Not the day after S1 heavy legs.
- **Progression:** start 40–60 contacts; about +10 % per week up to 80–100 per session (140–240 per week across sessions). Move from double-leg to single-leg.
- **Contraindications:** knee/ankle/Achilles pain; hard surface; orange/red readiness.
- **Why:**
  - In adult male soccer RCTs, plyometrics improved jump height, 20-m sprint and endurance [van de Hoef 2020; low-quality studies].
  - The soccer evidence points to ~80 jumps per session, 1–2 sessions a week, for ~7 weeks [Ramirez-Campillo 2022].
- **Evidence:** A (low certainty) + C.

#### S4. Nordic hamstring programme
- **Goal:** eccentric hamstring strength; may reduce the risk of hamstring injury.
- **Who:** all players. Needs a partner, or a fixed anchor (heavy furniture, a Nordic bench, a strap in a door frame).
- **Protocol:**
  - kneel on a pad, ankles held;
  - hips slightly flexed and fixed;
  - lower yourself as slowly as possible with the hamstrings, catch the fall with the hands, push back up with the hands (minimal concentric).
  - **Default (low volume): 2–3 sets × 4–6 reps, 1–2×/week for 6–10 weeks, then 1×/week in-season (2 × 5).**
  - **Classic (Mjølsnes/Petersen):** wk 1: 1 session of 2 × 5; wk 2: 2 × (2 × 6); wk 3: 3 × (3 × 6–8); wk 4: 3 × (3 × 8–10); wk 5–10: 3 × (3 sets 12/10/8); then 1×/week 3 sets 12/10/8.
- **Duration:** 11–13 min with the short W; the sets alone 2–5 min (after W or after a team session) (§5.1).
- **Anchors:** "Fall as slowly as you can"; progress when you can control the first ~30–40° of the fall (D).
- **Frequency:** as above.
- **MD window:** build-up phase (first 4 weeks, or after ≥ 14 days off): ≥ MD-3 and ≥ MD+3 (D: DOMS). Maintenance (≤ 2 × 5, habituated): ≥ MD-2 and ≥ MD+2 (D).
- **Progression:** as above. Add a hold at the start, or hold a plate on the chest only for very strong players (D).
- **Contraindications:** hamstring pain flag, a current hamstring injury (rehab is a clinician's job), knee pain when kneeling.
- **Why:**
  - In 579 male amateurs, 25 NHE sessions over 13 weeks cut hamstring injury incidence (0.25 vs 0.8 per 1000 h; OR 0.28) [van der Horst 2015].
  - Low volume builds eccentric strength as well as high volume [Cuthbert 2020].
  - Caveat: the RCT-only reappraisal finds the injury effect inconclusive (RR 0.59, CI 0.27–1.29) [Impellizzeri 2021].
- **Evidence:** A (amateur RCT) with methodological uncertainty. Wording: "may reduce the risk".

#### S5. Copenhagen adductor programme
- **Goal:** adductor (groin) strength; may reduce groin problems.
- **Who:** all players. Needs a bench, sofa or partner.
- **Protocol (levels):**
  - **L1** side-lying hip adduction: lift the bottom leg.
  - **L2** short-lever Copenhagen side plank: top knee on the bench, lift the hips, lower and lift.
  - **L3** long-lever Copenhagen: top ankle on the bench.
  - **Default: 1–2 sets × 3–10 reps per side at the hardest level you control.**
  - The dose of 1 set of 3–15 reps per side was earlier attributed to Harøy 2017 and the FIFA 11+; it could not be verified in the abstracts. The Copenhagen trial to cite is Harøy 2019 (BJSM 53(3):150–157, https://doi.org/10.1136/bjsports-2017-098937, abstract only), whose dose is likewise not in the abstract (3 levels; 3×/week in pre-season, 1×/week in-season). Norwegian pro teams mostly do 2 sets per side (Harøy survey, *secondary*).
- **Duration:** 1–5 min: 1 × 5 per side about 1 min, 2 × 8–10 per side with the rest about 5 min (§5.1).
- **Anchors:** slow lowering (~3 s); stop before pain.
- **Frequency:** pre-season 3×/week for 6–8 weeks; in-season 1×/week [Harøy 2019].
- **MD window:** maintenance ≥ MD-2 and ≥ MD+2. First 2 weeks ≥ MD-3 (D).
- **Progression:** L1 → L2 → L3 when 2 × 10 reps per side are controlled and pain-free (D thresholds).
- **Contraindications:** groin/adductor pain flag; knee pain under load (L3 → L2).
- **Why:**
  - In 652 semi-professional players, one Copenhagen-based exercise (3×/week in pre-season, 1×/week in-season) lowered the season prevalence of groin problems (13.5 % vs 21.3 %; OR 0.59) [Harøy 2019].
  - It produces large eccentric adduction strength gains with low soreness [Ishøi 2016, youth].
- **Evidence:** A (semi-pro); amateur transfer inferred.

#### S6. Single-leg strength
- **Goal:** unilateral strength and balance; a squat alternative.
- **Who:** gym or home with dumbbells/backpack; players who dislike barbell squats.
- **Protocol:** W, then:
  - **rear-foot-elevated split squat 3 × 6–8 per leg (loaded, RIR 1–2)**;
  - **single-leg Romanian deadlift 3 × 8 per leg**;
  - **step-up 2 × 8 per leg**;
  - **single-leg calf raise 2 × 12**;
  - 90 s rest between sets.
- **Duration:** 35–40 min.
- **Anchors:** RIR 1–2; RPE 7.
- **Frequency:** counts as the strength slot (1–2×/week).
- **MD window:** ≥ MD-3 and ≥ MD+3.
- **Progression:** load +2–4 kg when all reps reach RIR ≥ 2.
- **Contraindications:** knee flag (reduce depth); ankle flag.
- **Why:** rear-foot-elevated split squats gave the same strength, 40-m sprint and change-of-direction gains as back squats [Speirs 2016, youth rugby].
- **Evidence:** A (small) [non-football].

#### S7. Home bodyweight legs (no gym)
- **Goal:** strength stimulus without equipment.
- **Who:** no gym access.
- **Protocol:**
  - W, then 2–3 rounds of:
    - **split squat 10–15 per leg (slow 3-s lowering)**;
    - **single-leg hip bridge 10–12 per leg**;
    - **NHE per S4 level**;
    - **Copenhagen per S5 level**;
    - **single-leg calf raise 15 per leg**;
    - **squat jump 5**;
  - 60–90 s between rounds.
- **Duration:** 34–44 min (2 or 3 rounds; §5.1).
- **Anchors:** each set ends 1–3 reps short of failure; RPE 6–7. Load is lower than gym work, so the logged-RPE default is 5 (PLANNING R5 pitfall).
- **Frequency:** strength slot.
- **MD window:** ≥ MD-3 and ≥ MD+3.
- **Progression:** more reps → slower tempo → add a backpack → harder NHE/Copenhagen levels.
- **Contraindications:** per pain gate.
- **Why:**
  - Strength-based interventions show the largest injury-prevention effects of exercise types (RR 0.315 [Lauersen 2014]; RR 0.338 [Lauersen 2018]).
  - The FIFA 11+, built from similar exercises, cut injuries in recreational football (IRR 0.61) [Thorborg 2017].
  - This exact circuit is untested (D).
- **Evidence:** A for the components and principle; D for the composition.

#### S8. Upper body and trunk (gym or home)
- **Goal:** general strength, shielding and duels, health.
- **Who:** anyone; little leg cost.
- **Protocol:** W (arms/shoulders), then:
  - **bench press or push-ups 3 × 6–10**;
  - **row (dumbbell/cable/inverted) 3 × 8–10**;
  - **chin-ups or lat pulldown 3 × 5–8**;
  - **overhead press 2 × 8**;
  - finish with C1 (10 min).
- **Duration:** about 41 min (§5.1).
- **Anchors:** RIR 1–3; RPE 6–7.
- **Frequency:** 1–2×/week (upperCore slot).
- **MD window:** not MD or MD-1; MD+2 allowed (existing rules exclude MD+2 *with team*); otherwise any day.
- **Progression:** double progression on reps then load.
- **Contraindications:** shoulder flag.
- **Why:** WHO recommends muscle-strengthening for all adults [Bull 2020]. A pro pre-season study included bench press and chin-ups in an effective concurrent programme [Wong 2010, pro]. There is no evidence that upper-body work improves football performance on its own.
- **Evidence:** C (health guideline); football-specific D.

### Core

#### C1. Football core circuit (11+-style)
- **Goal:** trunk and hip control (honest: small evidence for performance).
- **Who:** everyone; also as an add-on after S8 or a team session.
- **Protocol:** 2–3 rounds of:
  - **front plank 30 s** (progress to alternating leg lifts as in FIFA 11+);
  - **side plank 20–30 s per side** (progress to Copenhagen L2/L3);
  - **bird-dog 6–8 per side with a 3-s hold**;
  - **dead bug 8 per side**;
  - **single-leg balance 30 s per leg** (eyes closed or with a ball toss to progress);
  - 30 s rest between exercises.
- **Duration:** 15–24 min (2 or 3 rounds, 30 s between exercises; §5.1).
- **Anchors:** good form; RPE 4–5.
- **Frequency:** 1–3×/week.
- **MD window:** any day except MD; MD-1 only as part of the 15-min mobility.
- **Progression:** longer holds → 11+ levels 2–3 → Copenhagen.
- **Contraindications:** low-back or shoulder pain flag (drop the provoking item).
- **Why:**
  - Core training gives marginal performance benefits [Reed 2012].
  - Soccer studies report gains but are of low quality [Luo 2022].
  - Balance/proprioception training reduced injuries in a general meta-analysis (RR 0.55) [Lauersen 2014].
  - Planks are part of FIFA 11+ [Thorborg 2017].
- **Evidence:** A (low quality) / C.

#### C2. Loaded trunk (gym)
- **Goal:** trunk strength under load (sport demands are high-load and dynamic).
- **Who:** gym users.
- **Protocol:**
  - **Pallof press 3 × 8 per side**;
  - **suitcase carry 3 × 20 m per side (heavy)**;
  - **ab-wheel or stability-ball rollout 3 × 6–8**;
  - **cable or medicine-ball rotational throw 3 × 5 per side**.
- **Duration:** about 18 min (§5.1).
- **Anchors:** RPE 6–7.
- **Frequency:** 1×/week (with S1/S8).
- **MD window:** not MD or MD-1.
- **Progression:** load.
- **Contraindications:** low-back pain flag.
- **Why:** Hibbs 2008 argues that low-load rehab-style core work does not match high-load sporting demands. In elite youth players, core strength training improved trunk strength, 10–20 m sprint and kicking slightly, with no difference between stable and unstable surfaces [Prieske 2016, youth, no non-core control].
- **Evidence:** C/B [youth].

### Swimming

#### X1. Easy recovery swim
- **Goal:** low-impact easy movement (optional recovery).
- **Who:** players who enjoy swimming; leg soreness without a contraindication.
- **Protocol:** **20–30 min continuous easy swim, RPE 2–3**, mixed strokes, plus 5 min of easy water walking or mobility. With the groin flagged the swim is left out (decision V8, 19 Dec 2026: no advice on how to change an exercise for a sore area).
- **Duration:** 25–35 min.
- **Anchors:** RPE ≤ 3; breathing relaxed.
- **Frequency:** ≤ 2×/week.
- **MD window:** MD+1, MD+2 (no team), any free day; not MD-1 (mobility only).
- **Progression:** none.
- **Contraindications:** shoulder flag; open wounds/skin; illness.
- **Why:** offered for comfort and low impact. No study tested swimming as football recovery, and active recovery is not better than rest [Van Hooren & Peake 2018; WEEK_PLANNING §3].
- **Evidence:** D.

#### X6. Swim intervals (general fitness)
- **Goal:** general aerobic fitness without impact (injury periods with a clinician's OK, breaks, variety).
- **Who:** competent swimmers.
- **Protocol:** 300 m easy, then **8–12 × 50 m hard (RPE 7–8) / 30 s rest**, then 200 m easy.
- **Duration:** 30–35 min.
- **Anchors:** RPE 7–8.
- **Frequency:** ≤ 1×/week as the HMET slot (low-impact weeks only).
- **MD window:** ≥ MD-3 and ≥ MD+3, like every hard class (D: it is low impact, but the intervals are hard; the earlier MD-2/MD+2 contradicted §3.2 A).
- **Progression:** 8 → 12 reps.
- **Contraindications:** shoulder flag.
- **Why:** swim interval training raised swimming VO2max but not running VO2max [Magel 1975]. Transfer from swimming is minimal [Tanaka 1994]. Tell the player it keeps general fitness but does not replace running intervals.
- **Evidence:** B/C [non-football]; protocol D.

### Cycling

#### X2. Easy spin
- **Goal:** easy movement or recovery; aerobic volume without impact.
- **Who:** anyone with a bike or indoor trainer.
- **Protocol:** **20–40 min at < 70 % HRmax, RPE 2–3**, cadence 80–95 rpm, low resistance.
- **Duration:** 20–40 min.
- **Anchors:** HR < 70 % HRmax; RPE ≤ 3.
- **Frequency:** ≤ 3×/week.
- **MD window:** MD+1 (20–25 min), MD+2, MD-2, free days; not MD-1.
- **Progression:** —.
- **Contraindications:** knee flag with pain on cycling.
- **Why:**
  - Cycling, unlike running, did not reduce strength gains when combined with resistance training [Wilson 2012]; the newer, larger meta-analysis found no difference between cycling and running [Schumann 2022].
  - Recovery benefit itself is unproven [Van Hooren & Peake 2018].
- **Evidence:** A [non-football] for interference; C for recovery.

#### X3. Bike 4×4
- **Goal:** VO2max without running impact (strength weeks, sore legs, return from minor knocks with clearance).
- **Who:** bike or trainer.
- **Protocol:** 10 min easy, then **4 × 4 min at 90–95 % HRmax (or the highest power you can hold for 4 min), 3 min easy spin**, then 5 min easy.
- **Duration:** 34 min (3 × 4) to 41 min (4 × 4) (§5.1).
- **Anchors:** HR 90–95 % HRmax. Max HR on a bike is often lower than in running, so RPE 8 is the backup (D).
- **Frequency:** the weekly HMET slot.
- **MD window:** ≥ MD-3 and ≥ MD+3 (it is still a hard session).
- **Progression:** 3 × 4 → 4 × 4; then power up at the same HR.
- **Contraindications:** orange/red readiness; FI ≥ light.
- **Why:** the 4×4 stimulus improves VO2max [Helgerud 2001, 2007] and cycling is gentler on the legs (an older meta-analysis said it interferes less with strength [Wilson 2012], a newer one found no difference [Schumann 2022]). Some transfer from cycling to running exists but is smaller than from running itself [Tanaka 1994].
- **Evidence:** A for the stimulus [youth/non-football]; mode substitution C/D.

#### X4. Bike sprint intervals
- **Goal:** time-efficient hard session.
- **Who:** time-poor players; strength-focused weeks.
- **Protocol:** 8 min easy, then **4–6 × 30 s all-out, 4 min very easy spin between**, then 5 min easy.
- **Duration:** 23 min (3 sprints) to 37 min (6 sprints) (§5.1).
- **Anchors:** all-out, RPE 9–10.
- **Frequency:** ≤ 1×/week.
- **MD window:** ≥ MD-3 and ≥ MD+3.
- **Progression:** 4 → 6 sprints.
- **Contraindications:** beginners start with 3 sprints (D); orange/red readiness.
- **Why:** repeated 30-s all-out efforts improve VO2max as much as moderate continuous training with less time [Gist 2014].
- **Evidence:** A [non-football]; rest duration D.

#### X5. Non-starter top-up (bike or run)
- **Goal:** replace missed match load for substitutes.
- **Who:** played < 45 min yesterday (or match sRPE < 50 % of their median).
- **Protocol:** W, then **6–8 × 1 min hard (RPE 7, ~85–90 % HRmax) / 1 min easy** on a bike, or as runs; optional 4 × 20 m strides.
- **Duration:** about 42 min: W, 8 hard minutes with 1 min easy between, strides, cool-down (§5.1).
- **Anchors:** RPE 6–7 overall; HR 85–90 % in the hard minutes.
- **Frequency:** only after a match with little playing time.
- **MD window:** MD+1 (and MD+2 if no team session), always ≥ MD-4.
- **Progression:** —.
- **Contraindications:** played ≥ 45 min; any pain flag; red readiness.
- **Why:** pro teams give non-starters a compensatory MD+1 session at about 80–86 % of match accelerations [Martín-García 2018, pro; PLANNING R5.9].
- **Evidence:** B [pro] for the idea; protocol D.

### Mobility (existing kind)

#### M1. Mobility / pre-match routine
- **Goal:** range of motion, feeling loose.
- **Protocol:** **10–20 min**: hip flexor and adductor stretches, thoracic rotations, ankle mobility, glute bridges, leg swings. On MD-1: ≤ 15 min together with the mobility sets done that day (M1 runs whole when they left room for its plan, otherwise it waits; MOBILITY.md), no long static holds right before intense efforts (D).
- **Anchors:** RPE 1–2.
- **Frequency:** ≤ 3×/week (existing cap).
- **MD window:** any day except MD.
- **Why:** comfort and routine. Stretching had no injury-prevention effect in RCTs (RR 0.963) [Lauersen 2014]; the app must not claim one. Dec 2026: confirmed by a newer and larger meta-analysis, 19 studies (15 pooled), over 9,000 people aged 14–59, stretching against everything OR 0.945 (0.83–1.08), no effect on muscle, tendon or ligament injuries either; GRADE very low, high risk of bias in about 90 % of RCTs [Afonso et al. 2026, Sports Med, https://doi.org/10.1007/s40279-026-02559-5, abstract only].
- **Evidence:** A (for "no injury effect"); D for content.

### 4.1 Quick reference: MD window per workout

| Workout | Class | Earliest before match | Earliest after match | Team day? |
|---|---|---|---|---|
| R1 easy run | EASY | MD-2 | MD+2 | no |
| R2 recovery jog | REC | MD-2 | MD+1 | no |
| R3, R4, R5, R8, R9, R10 | HMET | MD-3 | MD+3 | no |
| R6 max speed | HNM | MD-3 | MD+3 | after team session only if no team sprints that day (D) |
| R7 acceleration | HNM | MD-3 (R7-lite MD-2, PO decision) | MD+3 | as R6 |
| S1, S2, S6, S7 | HNM | MD-3 | MD+3 | yes, after team or ≥ 3 h (6 h better) |
| S3 plyometrics | HNM | MD-3 | MD+3 | yes, before strength, after team |
| S4 NHE build-up / maintenance | HNM / LOWLEG | MD-3 / MD-2 | MD+3 / MD+2 | yes (after team) |
| S5 Copenhagen first 2 weeks / maintenance | LOWLEG | MD-3 / MD-2 | MD+3 / MD+2 | yes |
| S8, C1, C2 | LOWLEG | MD-2 (C1 also MD-1 inside mobility) | MD+1 (light) | yes |
| X1, X2 | REC | MD-2 | MD+1 | no |
| X6 swim intervals | HMET (low impact) | MD-3 | MD+3 | no |
| X3, X4 | HMET | MD-3 | MD+3 | no |
| X5 top-up | moderate | MD-4 | MD+1 | no |
| M1 | REC | MD-1 (≤ 15 min) | MD+1 | yes |

### 4.2 Custom gym sets (GYM.md phase 1)

Besides the cards above, the player can build a gym set by body part and variant (strength, power, isometric) and swap exercises. Its class is worked out from its exercises and it goes through the same decision table as a library workout: hard leg work is evaluated as S1 (or S3 when mostly jumps), leg isometrics as B2 light legs (MD-2 / MD+2, decided 4 Dec 2026, G2), light leg work as B2, chest/back/shoulders as S8, core as C2; a Nordic or Copenhagen inside also counts as S4/S5. Weights follow the player's rating of each set (RIR → Epley). Details, defaults and open decisions: [GYM_IMPLEMENTED.md](GYM_IMPLEMENTED.md).

---

## 5. Intensity anchors: formulas for the app

| Anchor | Use | Formula / rule | Source / level |
|---|---|---|---|
| %HRmax | R1, R2, R3, X2, X3, X5 | Easy 60–75 %; recovery < 65–70 %; 4×4 work 90–95 %, active rest ~70 % | Helgerud 2001, 2007 (A). Inherits HRmax error (FITNESS.md: show uncertainty while age-based). The page names the max HR's basis (`MaxHeartRateBasis`): measured or set by the player; estimated from age; or the assumed 190 bpm without a year of birth |
| %VIFT | R4, R5 | distance = p × VIFT / 3.6 × t. 15/15: p = 0.95–1.00 (straight), ~0.95 (shuttle). 30/30: ~0.90–0.93. Range 0.85–1.05. VIFT from the latest 30-15 IFT of at least 12 km/h: a lower result is a failed test, as for the speed zones (`WorkoutAnchors.latestVIFT`, D). A test older than 12 weeks still sets the distances; the page and the watch's plan screen show its date and "older than 12 weeks: repeat the test" (decided 4 Dec 2026, G17; `WorkoutAnchors.viftOld`, `GuidedPlan.oldTestDate`). | Buchheit tool (C); Buchheit 2008 (B). **Do not use MAS_est here** |
| %MAS (only with a real MAS test) | R4 alternative | 15/15 at 120 % MAS / 15 s passive | Dupont 2004; Wong 2010 [pro] (B) |
| RPE CR-10 | all; required when HR/VIFT are missing | REC ≤ 3; EASY 3–4; HMET 7–9; sprints/SIT "max intent" | sRPE validity in SPORTS_SCIENCE.md (A) |
| RIR | S1, S2, S6, S8 | main lifts RIR 1–2; first 2 weeks RIR 3 | B/C (Dec 2026: a 2026 meta-analysis of 12 RCTs on velocity-loss control gives g 0.29 (0.17–0.42) [Zhang 2026, https://pmc.ncbi.nlm.nih.gov/articles/PMC13680193/]; no football RIR study was checked, so the rating is a proxy) |
| Foot contacts | S3 | 40–60 → 80–100 per session; 140–240 per week | Ramirez-Campillo 2022 (C) |
| Sprint quality | R6, R7, R8 | full rest (R6/R7); stop when reps slow. Watch speed is information only (1 Hz GPS) | FITNESS.md (C); D |

### 5.1 Planned length (guided plan on the watch)

The library card, the workout page and the watch's plan screen show one number: the length of the watch plan (`GuidedPlan.plannedSeconds`, `WorkoutDuration`) at the player's level, after today's limit. The plan takes the middle of every range (W's 8–10 min jog is 9 min, the 5–10 min cool-down 7 min, a 60–90 s rest 75 s) and the top of a set or bout count. Everything below is an app default (D), not a study result:

- timed blocks (runs, holds, rests) count as planned; the 5-s countdown once;
- a strength set: 10 s to get into position plus 3 s a rep, or the stated lowering or hold plus 2 s; both sides for a per-side set;
- a sprint counted in metres: 15 s (its rest is a block of its own); a grouped warm-up item (one build-up run, one warm-up set): 1 min with its recovery;
- 15 s to move on wherever one piece of work follows another without a rest (next exercise, other side).

The "Duration" of each card above is the span of these lengths over its levels; a test keeps the catalogue (`Workout.minutes`) and the levels' plans in step. Swimming has no watch plan and keeps the card's range. Today's cap cuts the continuous parts (R1, R2, X2) to the minutes; the shorter-day scale takes its share of the plan at the player's level (R1 level 1: 39 min × 0.8), not of the card's longest length. On a shorter day (× 0.8 light fatigue, × 0.9 the week well above usual) the set-based strength and interval workouts also lose one set per exercise, or one bout when an exercise has a single set (decided 4 Dec 2026, L14; `WorkoutPermit.trimsSets`, `WorkoutProgression.shorterDayStep`); recovery and easy workouts keep their sets. The page then says "Today N min".

The mobility and yoga sets (MOBILITY_YOGA.md, docs/MOBILITY.md) are timed differently: every block has a time (repetitions at a set tempo), a 5-s rest switches sides or rounds and a 15-s rest moves to the next exercise, so their plan has no transitions left and its length is exactly the §3.1 formula of MOBILITY_YOGA.md. The library workouts above keep these rules.

**Body-area routines (decided 4 Dec 2026, G14):** B1–B4 rest 30 s between sets and bouts (`GuidedPlanner.bodyAreaSetRest`), as light exercises rather than strength training (a design choice, no source). Their plans take 10–15 min (ankle balance), 12–21 min (calf strength), 11–15 min (knee strength) and 9–10 min (back and trunk); the catalogue and PAIN.md §3 state these lengths. The 15-s move to the next exercise or side stays (M12).

Since 24 Dec 2026 the watch also starts these plans without the iPhone, from a catalogue sent ahead (docs/AUTOMATION.md 3d, in Czech).

### 5.2 Heart-rate taps on the watch

During a work block with a heart-rate target (R1, R2, R3, R10, X2, X3; X5's 1-min bouts get colour only) the watch shows the band in colour all the time and taps the wrist only by this rule (`GuidedNudger`). The tap says what to do, with the same two patterns as a pace tap (§5.4, replacing decision C22 on Martin's request of 22 Dec 2026): a heart rate above the band plays the buzz (slow down), one below it the double taps (speed up); the level (1–3) is how far beyond the band's edge the reading is: 8 bpm → 2, 15 bpm → 3 (D). The words on the screen ("Faster", "Slower") are always there; the haptic is not the only message. A block with pace taps (§5.4) gets those instead; the pace taps’ "screen only" switch does not silence the heart-rate taps:

| Rule | Value | Why |
|---|---|---|
| Only after the heart rate had time to rise | bouts of 3–10 min: the last 2 min; continuous parts ≥ 10 min: after 3 min; bouts under 3 min: colour only | R3: HR rises during the first 1–2 min and is judged in the last 2 min [Helgerud]; the 3 min for long runs is D |
| Off the band | ≥ 3 bpm past its edge, held 15 s | A wrist reading scatters several bpm around a chest strap or ECG: the 95 % limits of agreement are roughly ±6 to ±9 bpm depending on conditions (Lambe 2026, meta-analysis of 82 studies; secondary summaries quote different pooled values, not checked against the full text). One reading past the edge says little. 3 bpm and 15 s are D |
| Back on the band (hysteresis) | inside the band again | A reading wobbling within 3 bpm of the edge never taps (D) |
| Minimum gap between taps | 60 s | D |
| The same direction again | 60 s, unless the heart rate came back onto the band in between | D, Martin's request of 22 Dec 2026 ("once a minute or two"; before: 180 s): a 45-min easy run 12 bpm too high taps every minute, not every tick |

Rests (the 4×4 jog at about 70 %) show their band without taps. Result: from the start of its last 2 min, one tap a minute in a 4-min bout of R3 while the heart rate stays off the band; a sweep of random heart rates in the tests never breaks the rule.

### 5.3 "Start on watch" opens the watch app

1. The phone queues the plan through WatchConnectivity (`transferUserInfo`, as before), then calls `HKHealthStore.startWatchApp(with:completion:)` with the plan's HealthKit configuration. Apple: the system "launches or wakes the corresponding Watch app in the background" and calls `handle(_ workoutConfiguration:)` on the app delegate ([WKApplicationDelegate docs](https://developer.apple.com/documentation/watchkit/wkapplicationdelegate/handle(_:)-1pfoc)).
2. The watch prepares a workout session (`HKWorkoutSession.prepare()`). Apple's header says a prepared session "will put the system in session mode"; that this brings the app to the front is inferred, to verify on a watch. Start then runs the same session; one that never starts ends after 10 min or at Cancel (D).
3. The watch opens the newest plan made at most 10 min before the launch and not started yet (`GuidedLaunch`, D). If it has not landed, a waiting screen opens it when it does. The waiting screen closes after 10 min, when the prepared session ends; a plan that lands later waits in the list (decision H11, 4 Dec 2026). A plan this watch app cannot read (from a newer iPhone app) turns the waiting screen and the list into "Update Football Buddy on this watch to open the plan from your iPhone" for 12 h in that build (H17; watch apps from before this change still drop such a plan silently). A second "Start on watch" within those 10 min can land before its plan and open the first, unstarted one; the newer plan takes its place when it lands, until the player starts, cancels or picks from the list. The plan is matched by time, not by the configuration: a developer reported that the watch received the default configuration instead of the one sent ([Apple forum, 2020](https://developer.apple.com/forums/thread/662634), unconfirmed by Apple).
4. A match, a fitness test or a guided workout already open on the watch: the launch is ignored, so its session is not ended.
5. The phone says what happened: opened; no paired watch or Football Buddy not on the watch (nothing sent); or not reached (watch asleep, locked, out of reach, or no answer within 15 s, D), with the plan waiting in the watch's list. HealthKit gives no reason for a failed launch.

6. The button stays after a send ("Start again on watch"), because the watch may have crashed or the player left the workout. A watch result that is partial or unrated (a crashed or abandoned attempt; `ActivityLogEntry.isWatchAttempt`, logged with `fromWatch`) is not "done" when the same workout is started again that day: it does not block it (`alreadyDone`) and it uses up none of its limits (weekly cap, one hard extra, minutes of the day), while every other workout still counts it unless it was a short try (8 below), and a later watch result for the same workout and day replaces it when it has more of the work done (complete over partial, then more minutes, then with an effort over without; an effort the attempt was rated with is kept). "Done" on the phone and a complete rated watch result still block a second entry. A design choice, not from a study. Today's Load card lists the day's unrated guided workout with "Add effort", since an unrated entry counts in no load (`WorkoutLoad`).
7. **Advice, not a lock (Martin, 23 Dec 2026).** When the rules say "not today" (weekly cap, days between hard sessions, match calendar, readiness, load), the page shows the reason and the nearest day, and still starts the workout ("Start anyway on watch") or logs it with Done. Only a sore area, pain and illness keep it closed (`WorkoutBlock.allowsAnyway`). The gym builder does the same (`GymDefaults.customSetsFollowLimits` off). A workout already done that day and started again is logged beside the first one (`AppSettings.repeatPlans`).
8. **A short try uses up no limit (Martin, 23 Dec 2026).** `ActivityLogEntry.usesUpLimits`: an extra with less than half of its main work done, or shorter than half of the workout's shortest length, is a try, unless it reached effort 7 for 20 min (the hard-day rule). Hard intervals rated, or estimated from the heart rate, at 4 or less do not count either; sprints, jumps and strength count at any effort, because they load the legs without feeling hard. What does not count uses up no weekly cap, no hard extra of the day and no days between hard sessions, and a try is no step in the progression; its load counts as it was. The thresholds are design choices (D), not from a study.

To check on a real watch: the app comes to the front without a tap; the first launch before Health access was granted; whether the configuration still arrives as the default one.

### 5.4 Pace taps on the watch

**What it is for.** A run with a pace to hold: the player's own target for the steady runs of the main set (R1 easy run, R2 recovery jog, R3 4×4 bouts; set on the watch's plan screen in 0.5 km/h steps, 6–16 km/h (decision H9, 4 Dec 2026: below 4 km/h counts as a stop, so a 5 km/h target would hardly ever say faster; a target stored before reads as 6), kept per workout), or the pace the plan already carries from VIFT (R4 15/15 straight-line runs). The work screen shows the target ("Target 9 km/h"), the current speed and "Faster / On pace / Slower" in colour. Cycling, sprints, shuttles and the small-sided game have no pace target.

**Taps only where GPS can tell.** Watch GPS is 1 Hz and its error drifts by metres: an Apple Watch Series 4 missed the true distance of whole courses by 4.1 % on a track, 5.1 % in town and 6.9 % in a forest, and running made the errors larger than walking (Gilgen-Ammann 2020, full text). A 15-s bout is over before a smoothed speed means anything, so only work blocks of at least 60 s get taps; shorter ones (15/15, 30/30) get colour, and the rest screen shows the metres of the last rep.

| Rule (`PaceNudger`, `PaceGuide.steadySpeedKmh`) | Value | Why |
|---|---|---|
| Speed | median of the straight-line speeds between fixes 3 s apart over the last 15 s; none when those chords cover less than 60 % of the window (tunnel, trees, a drop-out) or the watch rates the fixes worse than 20 m | D. A median, so one jumping fix changes nothing. Chords, not 1-s steps: fix jitter adds sideways length to every short step, which would read a steady runner too fast; a 3-s chord on a 400-m track's bend is 0.2 % shorter than the arc |
| On pace | the target ± 5 %, at least ± 0.5 km/h | About a watch's distance error over a whole run (Gilgen-Ammann 2020); the same band colours the screen |
| Off pace (hysteresis) | 0.5 km/h past the band, held 20 s (30 s before 22 Dec 2026); back on pace = inside the band again | D, tuned on synthetic tracks (below) |
| No tap | in the first 30 s of a block (getting up to speed, then one full window) and its last 10 s (the block's own haptic comes); without a speed; below 4 km/h (a stop at a crossing is a choice). A pause ends the excursion: after it a new one needs its full 20-s hold, longer than the 15-s speed window, so the walk of the pause and getting going again never tap; a block without any GPS speed for 60 s (from its start or its last speed: treadmill, hall, long drop-out) taps by heart rate instead until a speed comes back (`PaceFallback`, decision H8) | D |
| Minimum gap / the same direction again | 30 s / 60 s, unless the pace came back onto the band in between | D: one tap a minute while off pace (Martin, 22 Dec 2026: "once a minute or two") |
| Level of a tap | km/h beyond the band's edge: ≥ 2.0 → 3, ≥ 1.0 → 2, else 1 | D |

At 9 km/h this means a tap below 8.0 or above 10.0 km/h held for 20 s. The figures below were measured with the earlier 30-s hold; a rerun of the synthetic track with the 20-s hold (22 Dec 2026, 12 half hours) found 5 first taps in 6 h of steady running with the same noise (0 with 30 s) and 41 with the heavy noise (11 with 30 s); a margin of 0.7 km/h would give 3 and 32. The 20 s is Martin's request; the cost is a false tap now and then (D, to judge on a wrist). In the tests, a synthetic track (laps of a 400-m track, fixes with a slow 2.5-m drift and 0.5 m of jitter; an assumption for open sky, not a measured Apple Watch figure) read a steady 9 km/h runner with an RMS error of 0.47 km/h. A 15-s hold with a 0.3 km/h margin gave 11 false taps in 6 hours of steady running; a 30-s hold with a 0.5 km/h margin gave none, and about one in 6 hours with heavier noise (3.5-m drift, 1-m jitter). A 30-s window instead of 15 s lowered the RMS error only to 0.34 km/h: the slow drift dominates. A runner 15 % off pace is tapped the right way; after a slowdown of 16 % the first tap comes 30–120 s later. Speed traces with drop-outs, a 60-s tunnel, stops and random values never break the rule.

**One kind of tap per block.** A work block with pace taps does not also get heart-rate taps (§5.2); the heart rate keeps its colour. Pace taps "Off" gives the heart-rate taps back.

**How the taps feel** (Martin's request of 22 Dec 2026, replacing decisions H2 and C22 for runs). On his first guided run he could not tell a faster tap from a slower one ("it buzzed once or twice, but I could not tell what it meant"), so the taps now say what to do, and how much:

| Cue | Pattern | Level 3 (far off) | Level 2 | Level 1 (just outside the band) |
|---|---|---|---|---|
| **Too fast: slow down** | a continuous buzz, one strong tap (`.start`) every 0.2 s | 3 s, strong | 2 s, strong | 1 s of clicks (`.click`), light |
| **Too slow: speed up** | double taps ("ta-tam"), 0.18 s apart, a pair every 0.7 s | 3 pairs, strong | 2 pairs, strong | 1 pair of clicks, light |
| Inside the band | nothing | | | |

While off the band the cue repeats every 60 s; the first comes once the excursion has held 20 s (pace) or 15 s (heart rate). Inside a block's first 30 s (pace) and its last 10 s there is none; a new block or a pause starts a new excursion. The taps are **on by default**; the plan screen's button switches between "taps" and "screen only" (turning taps on plays slow down, then speed up). `GuidedOptions` stores the choice under the key "h3" (the key "h2" held the old default, off, on most watches). All of the numbers (patterns, levels, hold, cadence) are design choices (D) to tune on a wrist; the patterns are `PaceHaptics`, the levels `PaceHaptics.level`.

Untested on a wrist: whether 0.2 s taps run together into a buzz (Apple: a haptic that cuts a running one waits 100 ms, so they should), whether the single-pair light tap is felt while running, and whether Martin tells the two patterns apart. Also: "when you engage the haptic engine, HealthKit stops gathering heart rate data until after the haptic engine finishes" ([Apple, `WKInterfaceDevice.play`](https://developer.apple.com/documentation/watchkit/wkinterfacedevice/play(_:))): a 3-s buzz costs up to 3 s of wrist heart rate once a minute.

The watch's own setting Sounds & Haptics → Haptics → Prominent "adds an additional haptic tap that pre-announces some of your other haptic alerts" ([Apple Support](https://support.apple.com/en-la/HT204793), checked 22 Dec 2026). Apple does not say it makes an app's haptics stronger, so the app does not rely on it; whether it changes the app's patterns is unverified.

What Apple's documentation allows:
- watchOS has no custom haptic patterns: Core Haptics lists iOS, iPadOS, Mac Catalyst, tvOS and visionOS, not watchOS (Apple's documentation lists Core Haptics for iOS 13, iPadOS 13, Mac Catalyst 13, tvOS 14 and visionOS 1, checked 4 Dec 2026). The app can only play the system haptics of `WKHapticType` (notification, directionUp, directionDown, success, failure, retry, start, stop, click, three navigation ones, two underwater ones), so a pattern is a sequence of system haptics the app times itself.
- `WKInterfaceDevice.play(_:)`: "Do not call this method multiple times in quick succession. If the haptic engine is already engaged … the system stops the current feedback and imposes a minimum delay of 100 milliseconds". The phase haptics (§5.7) keep their gaps at 0.6 s; the buzz is deliberately 0.2 s (it should feel continuous), and a new haptic (a block change) cancels the rest of a sequence.
- Haptics play in the background only "with an active workout session"; a guided workout always has one.
- "When you engage the haptic engine, HealthKit stops gathering heart rate data until after the haptic engine finishes." Each tap costs a moment of wrist heart rate (a chest strap is not affected); a buzz costs up to 3 s.
- Apple's guidelines: Up and Down mean "an important value increased above / decreased below a significant threshold", use haptics consistently, don't overuse them, let people turn them off. The app no longer uses Up for "too high" (the pace and heart-rate taps are the buzz and the double taps, above).

### 5.5 Rest until the heart rate is down

**The option.** On the plan screen of a workout with such rests: "Next rep by heart rate" and the rate to wait for (90–160 bpm in steps of 5; Martin's 110 bpm is reachable). The next rep starts when the heart rate has stayed at or below the target for 5 s, never before the shortest rest and at the latest after the longest; the countdown (3 clicks, then Start) begins 5 s before, after a "Down" tap. Without a fresh heart rate (none in the last 15 s) the rest keeps its planned length; a heart rate that is lost after the planned length ends the rest 5 s later with the same countdown (or at the longest rest, if that comes first). The rest screen shows the time so far, the heart rate against the target ("Coming down" above it), and "At least 2:30" or "At most 3:45"; once the rate is down it counts down with "Heart rate down: get ready". Off by default: the fixed rests are the ones the studies used.

**Default target: 65 % of max heart rate** on the 5-bpm step (125 bpm at a max of 190, 110 at 170), from the plan's max heart rate (the watch's own for plans from older phones). Laursen 2002 timed the rest between 8 intervals at peak power by the heart rate returning to 65 % HRmax; in highly trained cyclists that group improved as much as the group with a fixed 1:2 work-to-rest ratio (B, non-football). The tradition is older: the Freiburg interval method of Gerschler and Reindell started the next repetition at about 120 bpm (Foster 2025, seen only through a search summary). An absolute number like 120 bpm is a different share of max for a 20-year-old and a 45-year-old, so the default comes from the player's own max.

**Which rests, and why** (`GuidedPlan.allowsHeartRateRest`):

| Rest | Heart-rate rest? | Shortest / longest | Evidence |
|---|---|---|---|
| Max-speed and hill sprints (R6, R7), all-out 30-s efforts (R9, X4) | yes | the planned rest / plan + half (at least + 1 min), on 15 s | Sprint power comes back with phosphocreatine, which takes minutes: 65 % after 1.5 min and 86 % after 6 min following a 30-s sprint (Bogdanis 1995, B). A 5-s sprint hardly lifts the heart rate, so it would be down long before the muscle is ready: the heart rate can only lengthen these rests. Longer recovery (≥ 80 s) let players hold more work in repeated-sprint and sprint-interval sessions (Schoenmakers 2019, C, abstract) |
| Between series of 15/15 and 30/30 (R4, R5), between sets of repeated sprints (R8) | yes | the plan / plan + half (never below the plan, Dec 2026, decision C12) | In 6 × 4 min, rests of 1, 2 or 4 min changed the self-chosen pace little; self-chosen rest averaged 118 s (Seiler & Hetlelid 2005, B, trained runners) |
| Inside 15/15, 30/30, the repeated-sprint set (15–20 s), the 1:1 minutes of X5 | no, stays on the clock | — | The short rest is the format the studies used: 15-s passive rest [Dupont 2004], sprints with ≤ 60 s recovery [Taylor 2015] |
| 4×4 jog at ~70 % (R3), its bike version (X3), small-sided game (R10) | no | — | Helgerud's protocol is a 3-min active recovery at about 70 % HRmax; waiting for a lower rate would change it. In 30-s runs, self-chosen rests were longer than fixed ones (51 vs 30 s) and cut the time at ≥ 90 % HRmax (McEwan 2018, B; transfer to 4-min bouts inferred) |
| Strength, core, mobility, circuits, warm-up, cool-down | no | — | Rest there is about the muscle, not the heart rate (D) |
| 30-15 IFT and the submaximal test | no | — | Fixed protocols (Buchheit 2008; docs/research/FITNESS_TESTS.md). The submax intro only says to warm up the same way every time and start once breathing has settled, because the heart rate is the result (D; no heart-rate threshold before a test is supported) |

Dec 2026, counter-argument that the section did not give (research notes 10 and 28): the rule of resting until the heart rate is down is supported only by studies like Laursen 2002 and the Freiburg work; the NSCA article describes the heart-rate-based rest as "not very relevant" for these formats, and the NSCA table has a fixed 3-min rest between series. The code used to allow half the plan between series; since Dec 2026 (decision C12, `GuidedPlan.heartRateRest`) the rest between series is never shorter than planned, so the heart rate can only lengthen it. The rests inside a set are not touched. R4 stays at 95 % VIFT.

The shortest and longest rest, the 5-s hold and lead and the 15-s freshness are design choices (D). Wrist heart rate scatters several bpm (§5.2), and fast changes after hard efforts are where optical readings struggle most (inferred, not checked): the 5-s hold keeps one low reading from starting a rep.

### 5.6 Rep counting on the watch (estimate)

During a guided strength set of a counted exercise the watch shows a live rep count with an "Estimate" tag; after Done the player confirms or corrects the number with the Digital Crown. Full design, parameters, synthetic results and the device checklist: GYM.md §4.7 (Czech). In short, all values app defaults (D):

- Sensor: `CMMotionManager` device motion at 50 Hz (every supported watch; the 800/200 Hz batched API is Series 8+ only and delivers once a second), kept alive in the background by the guided workout's `HKWorkoutSession`.
- Counter (`RepCounter`): vertical acceleration (`userAcceleration` projected on `gravity`), band-passed and integrated twice into a wrist displacement; turning points with hysteresis; one rep per far end (bottom of a split squat, top of a press, step-up or jump); two far ends closer than a minimum period merge; a rep counts only if its swing is 0.5–1.45 × the set's lower-median swing (jumps 0.35–2.5 ×); a top in the last 2 s before Done is the wrist coming up to tap it; a last bottom recognised only in those 2 s and smaller than 0.8 × the typical swing is the filters settling after a still moment, not a rep. Counting stops while the workout is paused.
- Counted exercises today: split squat, Bulgarian split squat, step-up, overhead press, countermovement and squat jumps, broad jump, lateral bound, single-leg hop. A one-sided set counts both sides together. Everything else keeps the manual Done; the library's row is not counted, since the step may be a cable or inverted row where the wrist does not move up and down.
- Gate: only movement classes that count ±1 rep in ≥ 90 % of the synthetic benchmark sets (RecoFit and Soro reached about that in the lab) are switched on; real recordings must confirm it. Counting turns off for an exercise after corrections of 2 or more in 3 of its last 5 sets.
- Recordings for tuning ("Help improve rep counting" in iPhone Settings) are **off by default** until the product owner decides (GYM.md §6.6, decision 10); when on, the watch sends the motion of counted sets with the confirmed counts to the iPhone, where only the player's own share can export them.

---

### 5.7 Distance, phase haptics, open end and summary of a GPS run (22 Dec 2026)

Martin's first guided run (22 Dec 2026) asked for these; every number is a design choice (D) unless a source is named.

- **Distance** on every running screen of a GPS plan: the track's metres so far, "2,34 km". Added up fix by fix (`RunDistanceTracker`) with the same filter as the whole-track number (`MovementAnalyzer.segments`: accuracy over 20 m, a fix that jumps out and back, a gap over 10 s splits the track); the newest fix counts one fix (about 1 s) later because the spike test needs its successor.
- **Phase haptics** (`GuidedHaptics`): work starts: 3 notification pulses 0.6 s apart; rest starts: 2 notification pulses, then "down"; the plan is done: success, then 2 notification pulses; the last 3 ticks before work are the strong `.start`, not the click. Mobility sets keep one soft haptic per phase. The gaps stay above the 0.3 s Apple's guidance leaves a haptic to finish.
- **Open end.** When the last block (cool-down included) of a GPS plan ends the workout does not finish: it plays the finish haptic and goes on recording (Health session, GPS, heart rate, steps) with the screen "Plan done", the time since, the distance, the heart rate and the current speed, and Pause and End. End leads to the usual effort question and the summary; the result's minutes include the free part. Plans without GPS (mobility, strength) finish as before. Combining workouts: §5.8.
- **Summary** after End and the effort question, from the same recording and `GuidedRunBuilder` as the phone's run detail: distance, time, average pace and speed, average and maximum heart rate, average cadence, the fastest kilometre (from 1 km), work blocks on target ("3/4", judged the way the run detail judges them) and the distance of the free part.
- **Cadence** is HealthKit's step count during the workout divided by the track's seconds (the run's seconds without a track): steps per minute, so a stop with GPS running lowers it. The watch asks to read step count; the count goes into the run recording (`steps`, optional: older recordings decode) the watch sends to the iPhone, nowhere else.

### 5.8 Several runs in one session (22 Dec 2026)

Martin asked to do, say, VO2max intervals and then sprints in one go. Every number and rule here is a design choice (D); no study is behind the order or the walk.

- **Shape** (`GuidedCombo`): 2 or 3 running workouts in the player's order. The first one's warm-up, then its main set; before each later part a 3-min easy walk (`transitionSeconds`, on the watch a rest, never ended by heart rate) and that workout's own progressive runs and build-ups from its §4 warm-up (R6 keeps its build-ups before the flat-out runs; the shared jog and drills are not repeated); then its main set; one cool-down (the last part's, else the previous one that has one); then the open end of §5.7. Each part keeps its own level, rests, heart-rate and pace targets; the player's own pace is the workout's stored one.
- **Rules:** every part is checked with the ones before it counted as done today (`WorkoutPlanner.availability(_:after:)`), so match day, the days before a match, the weekly caps, one hard extra on MD-3, pain and illness hold for each part and for the session. At most one hard workout of each kind (intervals, speed) goes into a session. The capped easy minutes of MD-2 cover the session: a second capped part does not fit.
- **Order:** the app keeps the player's order. When an all-out speed workout (R6, R7) is not first, one line says it goes best fresh and offers to swap (D; the documents' order evidence is about strength and endurance, §3.2 B, not about runs).
- **Where:** iPhone, "Add part" on a running workout's page; watch, "Add part" on the plan screen and at the open end of a run. The phone sends the parts the rules allow that day inside the plan (`GuidedPlan.addable`), so the watch needs no phone; on a later day nothing is offered, because the rules may differ. At the open end the added part goes on in the same recording and HealthKit workout.
- **Log and load:** one entry per workout with its own minutes (from its walk to the next one; the last one to the end, cool-down and free running included), one effort for all of them, so effort × minutes is counted once. A part never reached is not logged. The entries share the session's id: rating one rates all, and the minutes given are the whole session's. A planned session that is one of the parts is ticked off.

## 6. Wording rules for the app

- **Injury claims:**
  - "May reduce the risk of hamstring injuries (one trial in amateur players; the overall evidence is mixed)" for S4.
  - "Reduced groin problems in a semi-professional trial" for S5.
  - Nothing for core, mobility, stretching, cool-down or recovery sessions.
- **Recovery sessions:** "Optional. Studies don't show that easy movement beats rest."
- **Swimming:** "Good for easy movement and general fitness, but it doesn't build running fitness much."
- **Pain:** "If something hurts, skip the session that loads it. Sharp pain, swelling or limping: see a physio or doctor." The app never says "train through it".
- **Pro-only evidence:** tag it in the "why" sheet ("study in professional players").

---

## 7. What I could not verify / open questions

- **Amateur-specific trials** exist only for the NHE (van der Horst 2015; Petersen 2011 mixed). Every running and strength dose for amateurs is transferred from pro, youth or non-football studies (inferred).
- **Buchheit's NSCA table** (exact %VIFT per format): verified in the full text in Dec 2026 (the percentage is set by the type of rest, see §2). The 85–105 % range and "don't derive MAS from vIFT" are verified quotes from his tool page.
- **NHE intermediate-week table** (weeks 2–4) comes from secondary sources that cite Petersen 2011. The start (2 × 5) and the end (3 × 3 sets 12/10/8, weeks 5–10) are verified in Krommes 2017.
- **Copenhagen levels and reps:**
  - The three-level descriptions come from a trial registry, not from the Harøy 2019 paper.
  - "1 set of 3–15 reps" was attributed to Harøy 2017; it cannot be verified in the abstract, and Harøy 2019 is the trial to cite (dose not in the abstract either).
  - I could not open the BJSM full text (403).
- **MD windows** for heavy strength, plyometrics and sprints (≥ 72 h) are inferred from post-match recovery (Silva 2018), pro practice and the existing app rule. No study tested "how close to a match can an amateur do heavy squats".
- **Sprint dose numbers** (reps, distances, rest) for R6/R7/R8 are inferred. The method choice for R7 rests on Nicholson 2021.
- **Taylor 2015 / Bishop 2011** do not prescribe a single protocol; the R8 set structure is typical practice (D), except Dupont's 12–15 × 40 m / 30 s variant [pro].
- **Gist 2014:** I read the abstract only. The "4–6 × 30 s with ~4 min rest" protocol detail is typical SIT practice, not verified in the paper.
- **Core:** no RCT of core training on football injury or match performance in adult amateurs was found.
- **Pace taps and heart-rate rests (§5.4–5.5) are untested on a wrist:** whether the buzz (slow down) and the double taps (speed up) can be told apart while running; whether watchOS plays taps 0.2 s apart as one buzz; how noisy the watch's GPS speed really is over 15 s (the tuning used a synthetic noise model); how long a haptic pauses the wrist heart rate; whether `CLLocation.speed` (not used) would be steadier than speed from positions.
- **PO decisions:**
  - (1) the optional MD-2 speed primer (R7-lite);
  - (2) whether to add a region-specific pain log (the app has only the soreness item today);
  - (3) whether HMET extras should be allowed on team days for T ≤ 1 players;
  - (4) Běh s nastaveným tempem bez GPS (pás, hala, dlouhý výpadek signálu) nedostane žádné ťuknutí: tempové bez rychlosti nejdou a tepové jsou v takovém bloku vypnuté (§5.4). Tempo se pamatuje u tréninku, takže to potká i hráče, který si ho kdysi nastavil venku. Doporučení: když blok 60 s po začátku pořád nemá rychlost z GPS, ťukat v něm podle tepu jako při „Jen na displeji“; **Rozhodnuto 4. 12. 2026 (H8): podle doporučení, hotovo.**
  - (5) Při cíli 5 km/h hodinky nikdy neťuknou „rychleji“, protože pod 4 km/h se bere jako zastavení; při 5,5 km/h jen mezi 4 a 4,5 km/h. Doporučení: nejnižší tempo v nabídce zvednout na 6 km/h; **Rozhodnuto 4. 12. 2026 (H9): podle doporučení, hotovo.**
  - (6) Vedený trénink bez hodnocení námahy (Přeskočit, spuštěné zápěstí na otázce, vybitá baterie, pád aplikace) se v iPhonu zapíše, ale do zátěže a únavy se nepočítá a dodatečně ho ohodnotit nejde; u zápasu to jde a iPhone připomene. Hodinky to na konci řeknou (`GuidedResult.countsInLoad`). Doporučení: na iPhonu nabídnout dodatečné ohodnocení jako po zápase; **Rozhodnuto 4. 12. 2026 (H10): podle doporučení, hotovo.** iPhone připomene „Jak náročné to bylo?“ 30 min po příchodu a u záznamu v Tento týden a Plánu týdne je tlačítko Zadat úsilí.
  - (7) Čekací obrazovka po „Spustit na hodinkách“ zůstane otevřená, i když plán nepřijde a připravená session po 10 min skončí (§5.3). Dokud ji hráč nezavře, Siri, ovládání ani upozornění na trénink nic nespustí, stejně jako u hotové obrazovky (ROZHODNUTI.md H4). Doporučení: po 10 min čekací obrazovku zavřít; plán, který dorazí později, počká v seznamu; **Rozhodnuto 4. 12. 2026 (H11): podle doporučení, hotovo.**
  - (8) Pauza tlačítky na Apple Watch Ultra (Action a boční současně) pozastaví jen zápas nebo trénink, vedený trénink běží dál (AUTOMATION.md §5). Doporučení: stejným gestem pozastavit i vedený trénink. **Rozhodnuto 4. 12. 2026 (H12): podle doporučení, hotovo.**
  - (9) Knihovna nečte týden běžícího plánu ani ambici. V 1. týdnu comebacku (plán: bez intervalů, kratší tréninky), v odpočinkovém týdnu pauzy (plán: žádná síla ani kondice) i s ambicí „držet krok“ nabídne „Lehké i těžké“, tedy 4×4, sprinty nebo těžkou sílu, které týdenní plán ten týden nemá. Možnosti: A) knihovna zablokuje, co týden plánu nemá (intervaly při `intervals = false`, těžké třídy v odpočinkovém týdnu), s důvodem „Tvůj plán tento týden …“; B) jen věta na stránce tréninku, volba zůstane hráči; C) nechat. Doporučení: A pro comeback a odpočinkový týden pauzy (návrat po pauze je největší riziko), B pro „držet krok“ (ambice je přání hráče, ne bezpečnost). Zdroj: `TrainingPlanner.week` (PLANNING.md R8, R10; LEVEL_AND_OFFSEASON.md L3); §3.2 B řeší během pauzy jen T = 0. **Rozhodnuto 4. 12. 2026 (G16): A pro comeback (týdny bez intervalů, tedy rozjezd a obnova) a odpočinkový týden pauzy, B pro „držet krok“; hotovo (`PlanSnapshot.libraryWeeks`, `WorkoutBlock.planWeek`).**
  - (10) Starý 30-15 IFT: vzdálenosti 15/15 a 30/30 (i na hodinkách) se počítají z posledního testu, i když je starší než 12 týdnů. Rychlostní zóny ho po 84 dnech přestanou brát a aplikace žádá nový test (`PersonalSpeeds.masMaximumAgeDays`). Po pauze nebo zranění jsou pak úseky podle dřívější formy příliš dlouhé. Možnosti: A) použít, ale v poznámce uvést datum testu a „starší než 12 týdnů: zopakuj test“; B) starý test nepoužít a běžet podle námahy jako bez testu; C) nechat. Doporučení: A. Zdroj: §3.6 (opakovat test po 6–8 týdnech, D), FITNESS.md (12 týdnů). **Rozhodnuto 4. 12. 2026 (G17): A, hotovo na iPhonu i na hodinkách.**
  - (11) Den týmového tréninku dva dny po zápase: knihovna píše „dnes žádné doplňky“ a zablokuje i M1 a rutiny B1–B4, ale sekce mobility a jógy na stejné obrazovce sety nabízí (`MobilityRules` pravidlo MD+2 s týmem nemá). Možnosti: A) ten den pustit M1 a REC rutiny B1 a B4 jako sety (§4.1 dává M1 „Team day? yes“); B) zablokovat i sety kromě dechu; C) nechat. Doporučení: A: zotavení nohy nezatíží a hráč nedostane dvě protichůdné odpovědi. Zdroj: §3.2 A (MD+2 s týmem: no extras), §4.1, docs/MOBILITY.md. **Rozhodnuto 4. 12. 2026 (G18): A, hotovo (`WorkoutRules.teamAfterMatchOptions`).**

---

## 8. References (checked in this session; abstract or full text opened unless marked)

1. Helgerud J, Engen LC, Wisløff U, Hoff J. Aerobic endurance training improves soccer performance. *Med Sci Sports Exerc*. 2001;33(11):1925–1931. doi:10.1097/00005768-200111000-00019
2. Helgerud J, Høydal K, Wang E, et al. Aerobic high-intensity intervals improve VO2max more than moderate training. *Med Sci Sports Exerc*. 2007;39(4):665–671. doi:10.1249/mss.0b013e3180304570
3. Helgerud J, Rodas G, Kemi OJ, Hoff J. Strength and endurance in elite football players. *Int J Sports Med*. 2011;32(9):677–682. doi:10.1055/s-0031-1275742
4. Hoff J, Helgerud J. Endurance and strength training for soccer players: physiological considerations. *Sports Med*. 2004;34(3):165–180. doi:10.2165/00007256-200434030-00003
5. Impellizzeri FM, Marcora SM, Castagna C, et al. Physiological and performance effects of generic versus specific aerobic training in soccer players. *Int J Sports Med*. 2006;27(6):483–492. doi:10.1055/s-2005-865839
6. Moran J, Blagrove RC, Drury B, et al. Effects of small-sided games vs. conventional endurance training on endurance performance in male youth soccer players: a meta-analytical comparison. *Sports Med*. 2019;49(5):731–742. doi:10.1007/s40279-019-01086-w
7. Dupont G, Akakpo K, Berthoin S. The effect of in-season, high-intensity interval training in soccer players. *J Strength Cond Res*. 2004;18(3):584–589. doi:10.1519/1533-4287(2004)18<584:TEOIHI>2.0.CO;2
8. Wong PL, Chaouachi A, Chamari K, Dellal A, Wisløff U. Effect of preseason concurrent muscular strength and high-intensity interval training in professional soccer players. *J Strength Cond Res*. 2010;24(3):653–660. doi:10.1519/JSC.0b013e3181aa36a2
9. Buchheit M. The 30-15 intermittent fitness test: accuracy for individualizing interval training of young intermittent sport players. *J Strength Cond Res*. 2008;22(2):365–374. doi:10.1519/JSC.0b013e3181635b2e
10. Buchheit M, Laursen PB. High-intensity interval training, solutions to the programming puzzle. Part I: cardiopulmonary emphasis. *Sports Med*. 2013;43(5):313–338. doi:10.1007/s40279-013-0029-x (citation and scope checked only)
11. Buchheit M, Laursen PB. … Part II: anaerobic energy, neuromuscular load and practical applications. *Sports Med*. 2013;43(10):927–954. doi:10.1007/s40279-013-0066-5 (citation only)
12. Buchheit M. COD shuttle prescription (web tool). https://martin-buchheit.net/cod-shuttle-prescription-v10.html (quotes verified 2026-11-29)
13. Buchheit M. Individualizing high-intensity interval training in intermittent sport athletes with the 30-15 Intermittent Fitness Test (NSCA Hot Topic). https://30-15ift.com/wp-content/uploads/2013/07/buchheit-30-15ift-hottopic-nsca.pdf (table verified in the full text, Dec 2026)
14. Bishop D, Girard O, Mendez-Villanueva A. Repeated-sprint ability – part II: recommendations for training. *Sports Med*. 2011;41(9):741–756. doi:10.2165/11590560-000000000-00000
15. Taylor J, Macpherson T, Spears I, Weston M. The effects of repeated-sprint training on field-based fitness measures: a meta-analysis of controlled and non-controlled trials. *Sports Med*. 2015;45(6):881–891. doi:10.1007/s40279-015-0324-9
16. Gist NH, Fedewa MV, Dishman RK, Cureton KJ. Sprint interval training effects on aerobic capacity: a systematic review and meta-analysis. *Sports Med*. 2014;44(2):269–279. doi:10.1007/s40279-013-0115-0
17. Haugen T, Tønnessen E, Hisdal J, Seiler S. The role and development of sprinting speed in soccer. *Int J Sports Physiol Perform*. 2014;9(3):432–441. doi:10.1123/ijspp.2013-0121
18. Haugen T, Seiler S, Sandbakk Ø, Tønnessen E. The training and development of elite sprint performance: an integration of scientific and best practice literature. *Sports Med Open*. 2019;5:44. doi:10.1186/s40798-019-0221-0
19. Rumpf MC, Lockie RG, Cronin JB, Jalilvand F. Effect of different sprint training methods on sprint performance over various distances: a brief review. *J Strength Cond Res*. 2016;30(6):1767–1785. doi:10.1519/JSC.0000000000001245
20. Nicholson B, Dinsdale A, Jones B, Till K. The training of short distance sprint performance in football code athletes: a systematic review and meta-analysis. *Sports Med*. 2021;51(6):1179–1207. doi:10.1007/s40279-020-01372-y (abstract + PMC full text for subgroup definitions and SMDs)
21. Mendiguchia J, Conceição F, Edouard P, et al. Sprint versus isolated eccentric training: comparative effects on hamstring architecture and performance in soccer players. *PLoS One*. 2020;15(2):e0228283. doi:10.1371/journal.pone.0228283
22. Rønnestad BR, Nymark BS, Raastad T. Effects of in-season strength maintenance training frequency in professional soccer players. *J Strength Cond Res*. 2011;25(10):2653–2660. doi:10.1519/JSC.0b013e31822dcd96
23. Spiering BA, Mujika I, Sharp MA, Foulis SA. Maintaining physical performance: the minimal dose of exercise needed to preserve endurance and strength over time. *J Strength Cond Res*. 2021;35(5):1449–1458. doi:10.1519/JSC.0000000000003964
24. Silva JR, Nassis GP, Rebelo A. Strength training in soccer with a specific focus on highly trained players. *Sports Med Open*. 2015;1:17. doi:10.1186/s40798-015-0006-z
25. Wisløff U, Castagna C, Helgerud J, Jones R, Hoff J. Strong correlation of maximal squat strength with sprint performance and vertical jump height in elite soccer players. *Br J Sports Med*. 2004;38(3):285–288. doi:10.1136/bjsm.2002.002071
26. Speirs DE, Bennett MA, Finn CV, Turner AP. Unilateral vs. bilateral squat training for strength, sprints, and agility in academy rugby players. *J Strength Cond Res*. 2016;30(2):386–392. doi:10.1519/JSC.0000000000001096
27. van de Hoef PA, Brauers JJ, van Smeden M, Backx FJG, Brink MS. The effects of lower-extremity plyometric training on soccer-specific outcomes in adult male soccer players: a systematic review and meta-analysis. *Int J Sports Physiol Perform*. 2020;15(1):3–17. doi:10.1123/ijspp.2019-0565
28. Ramirez-Campillo R, Moran J, Oliver JL, et al. Programming plyometric-jump training in soccer: a review. *Sports*. 2022;10(6):94. doi:10.3390/sports10060094 (full text)
29. van der Horst N, Smits DW, Petersen J, Goedhart EA, Backx FJG. The preventive effect of the Nordic hamstring exercise on hamstring injuries in amateur soccer players: a randomized controlled trial. *Am J Sports Med*. 2015;43(6):1316–1323. doi:10.1177/0363546515574057
30. Petersen J, Thorborg K, Nielsen MB, Budtz-Jørgensen E, Hölmich P. Preventive effect of eccentric training on acute hamstring injuries in men's soccer: a cluster-randomized controlled trial. *Am J Sports Med*. 2011;39(11):2296–2303. doi:10.1177/0363546511419277
31. Krommes K, Petersen J, Nielsen MB, et al. Sprint and jump performance in elite male soccer players following a 10-week Nordic Hamstring exercise protocol: a randomised pilot study. *BMC Res Notes*. 2017;10:669. doi:10.1186/s13104-017-2986-x (full text)
32. van Dyk N, Behan FP, Whiteley R. Including the Nordic hamstring exercise in injury prevention programmes halves the rate of hamstring injuries: a systematic review and meta-analysis of 8459 athletes. *Br J Sports Med*. 2019;53(21):1362–1370. doi:10.1136/bjsports-2018-100045
33. Impellizzeri FM, McCall A, van Smeden M. Why methods matter in a meta-analysis: a reappraisal showed inconclusive injury preventive effect of Nordic hamstring exercise. *J Clin Epidemiol*. 2021;140:111–124. doi:10.1016/j.jclinepi.2021.09.007
34. Cuthbert M, Ripley N, McMahon JJ, et al. The effect of Nordic hamstring exercise intervention volume on eccentric strength and muscle architecture adaptations: a systematic review and meta-analyses. *Sports Med*. 2020;50(1):83–99. doi:10.1007/s40279-019-01178-7
35. Harøy J, Clarsen B, Wiger EG, et al. The Adductor Strengthening Programme prevents groin problems among male football players: a cluster-randomised controlled trial. *Br J Sports Med*. 2019;53(3):150–157. doi:10.1136/bjsports-2017-098937
36. Harøy J, Thorborg K, Serner A, et al. Including the Copenhagen adduction exercise in the FIFA 11+ provides missing eccentric hip adduction strength effect in male soccer players: a randomized controlled trial. *Am J Sports Med*. 2017;45(13):3052–3059. doi:10.1177/0363546517720194
37. Ishøi L, Sørensen CN, Kaae NM, et al. Large eccentric strength increase using the Copenhagen Adduction exercise in football: a randomized controlled trial. *Scand J Med Sci Sports*. 2016;26(11):1334–1342. doi:10.1111/sms.12585
38. Lauersen JB, Bertelsen DM, Andersen LB. The effectiveness of exercise interventions to prevent sports injuries: a systematic review and meta-analysis of randomised controlled trials. *Br J Sports Med*. 2014;48(11):871–877. doi:10.1136/bjsports-2013-092538
39. Lauersen JB, Andersen TE, Andersen LB. Strength training as superior, dose-dependent and safe prevention of acute and overuse sports injuries: a systematic review, qualitative analysis and meta-analysis. *Br J Sports Med*. 2018;52(24):1557–1563. doi:10.1136/bjsports-2018-099078
40. Thorborg K, Krommes KK, Esteve E, et al. Effect of specific exercise-based football injury prevention programmes on the overall injury rate in football: a systematic review and meta-analysis of the FIFA 11 and 11+ programmes. *Br J Sports Med*. 2017;51(7):562–571. doi:10.1136/bjsports-2016-097066
41. Reed CA, Ford KR, Myer GD, Hewett TE. The effects of isolated and integrated 'core stability' training on athletic performance measures: a systematic review. *Sports Med*. 2012;42(8):697–706. doi:10.2165/11633450-000000000-00000
42. Hibbs AE, Thompson KG, French D, Wrigley A, Spears I. Optimizing performance by improving core stability and core strength. *Sports Med*. 2008;38(12):995–1008. doi:10.2165/00007256-200838120-00004
43. Prieske O, Muehlbauer T, Borde R, et al. Neuromuscular and athletic performance following core strength training in elite youth soccer: role of instability. *Scand J Med Sci Sports*. 2016;26(1):48–56. doi:10.1111/sms.12403
44. Luo S, Soh KG, Zhang L, et al. Effect of core training on skill-related physical fitness performance among soccer players: a systematic review. *Front Public Health*. 2022;10:1046456. doi:10.3389/fpubh.2022.1046456
45. Wilson JM, Marin PJ, Rhea MR, et al. Concurrent training: a meta-analysis examining interference of aerobic and resistance exercises. *J Strength Cond Res*. 2012;26(8):2293–2307. doi:10.1519/JSC.0b013e31823a3e2d
46. Robineau J, Babault N, Piscione J, Lacome M, Bigard AX. Specific training effects of concurrent aerobic and strength exercises depend on recovery duration. *J Strength Cond Res*. 2016;30(3):672–683. doi:10.1519/JSC.0000000000000798
47. Tanaka H. Effects of cross-training: transfer of training effects on VO2max between cycling, running and swimming. *Sports Med*. 1994;18(5):330–339. doi:10.2165/00007256-199418050-00005
48. Magel JR, Foglia GF, McArdle WD, et al. Specificity of swim training on maximum oxygen uptake. *J Appl Physiol*. 1975;38(1):151–155. doi:10.1152/jappl.1975.38.1.151
49. Van Hooren B, Peake JM. Do we need a cool-down after exercise? A narrative review of the psychophysiological effects and the effects on performance, injuries and the long-term adaptive response. *Sports Med*. 2018;48(7):1575–1595. doi:10.1007/s40279-018-0916-2
50. Silva JR, Rumpf MC, Hertzog M, et al. Acute and residual soccer match-related fatigue: a systematic review and meta-analysis. *Sports Med*. 2018;48(3):539–583. doi:10.1007/s40279-017-0798-8
51. Silbernagel KG, Thomeé R, Eriksson BI, Karlsson J. Continued sports activity, using a pain-monitoring model, during rehabilitation in patients with Achilles tendinopathy: a randomized controlled study. *Am J Sports Med*. 2007;35(6):897–906. doi:10.1177/0363546506298279 (abstract; the ≤ 5/10 rule via secondary sources)
52. Bull FC, Al-Ansari SS, Biddle S, et al. World Health Organization 2020 guidelines on physical activity and sedentary behaviour. *Br J Sports Med*. 2020;54(24):1451–1462. doi:10.1136/bjsports-2020-102955
53. Lambe R, Baldwin M, O'Grady B, Schumann M, Caulfield B, Doherty C. The accuracy of Apple Watch measurements: a living systematic review and meta-analysis. *NPJ Digit Med*. 2026. 9(1):63. doi:10.1038/s41746-025-02238-1 (PMID 41513748; full text not read)
54. Gilgen-Ammann R, Schweizer T, Wyss T. Accuracy of distance recordings in eight positioning-enabled sport watches: instrument validation study. *JMIR Mhealth Uhealth*. 2020;8(6):e17118. doi:10.2196/17118 (full text: Apple Watch Series 4, MAPE 4.1 % track, 5.1 % urban, 6.9 % forest)
55. Laursen PB, Shing CM, Peake JM, Coombes JS, Jenkins DG. Interval training program optimization in highly trained endurance cyclists. *Med Sci Sports Exerc*. 2002;34(11):1801–1807. doi:10.1097/00005768-200211000-00017 (abstract)
56. Seiler S, Hetlelid KJ. The impact of rest duration on work intensity and RPE during interval training. *Med Sci Sports Exerc*. 2005;37(9):1601–1607. doi:10.1249/01.mss.0000177560.18014.d8 (abstract)
57. Schoenmakers PPJM, Hettinga FJ, Reed KE. The moderating role of recovery durations in high-intensity interval-training protocols. *Int J Sports Physiol Perform*. 2019;14(6):859–867. doi:10.1123/ijspp.2018-0876 (abstract)
58. McEwan G, et al. Interval running with self-selected recovery: physiology, performance, and perception. *Eur J Sport Sci*. 2018. doi:10.1080/17461391.2018.1472811 (PMID 29842843; abstract)
59. Bogdanis GC, Nevill ME, Boobis LH, Lakomy HKA, Nevill AM. Recovery of power output and muscle metabolites following 30 s of maximal sprint cycling in man. *J Physiol*. 1995;482(2):467–480. doi:10.1113/jphysiol.1995.sp020533 (abstract)
60. Foster C, et al. History and perspectives on interval training in sport, health, and disease. *Appl Physiol Nutr Metab*. 2025;50:1–16. doi:10.1139/apnm-2023-0611 (not opened, 403; the Gerschler/Reindell 120-bpm rule seen only through a search summary)
61. Brown LM, Brewster SA, Purchase HC. A first investigation into the effectiveness of Tactons. *First Joint Eurohaptics Conference and Symposium on Haptic Interfaces (World Haptics)*. 2005:167–176. doi:10.1109/WHC.2005.6 (abstract)
62. Apple Developer Documentation: [`WKInterfaceDevice.play(_:)`](https://developer.apple.com/documentation/watchkit/wkinterfacedevice/play(_:)), [`WKHapticType`](https://developer.apple.com/documentation/watchkit/wkhaptictype), [Core Haptics](https://developer.apple.com/documentation/corehaptics) (platforms), [HIG: Playing haptics](https://developer.apple.com/design/human-interface-guidelines/playing-haptics) (read 2026-11-30)
63. How the haptics feel (developer blogs, 2015, watchOS 2): [Big Nerd Ranch, "WatchKit 2 Hardware Bits: The Taptic Engine"](https://bignerdranch.com/blog/watchkit-2-hardware-bits-the-taptic-engine/); [Sneaky Crab](https://www.sneakycrab.com/blog/2015/6/22/haptic-feedback-with-the-taptic-engine-in-watchkit-and-watchos-2-wkinterfacedevice-and-wkhaptic) (seen through a search summary)

**Reused from the repo, not re-checked here:**
- Martín-García 2018 (microcycle load), Milanović 2015 and Tundidor-Duque 2026 (PLANNING.md §7);
- Bosquet 2007 (taper), the UKSCA/Buchheit survey, the Rangers FC article (WEEK_PLANNING.md);
- the sRPE validity papers (SPORTS_SCIENCE.md);
- GPS sampling limits and Cheng 2025 (FITNESS.md).

### R11. Sprint endurance (20 s all-out runs), added Dec 2026 (decision P18)
- **What:** 6, 7 or 8 runs of 20 s all-out (level 1, 2, 3), 2 min walk between, after the usual warm-up. Library entry only; the week plan does not suggest it.
- **Who:** the trial behind the dose had young professionals. Offered **only inside a running pre-season plan** (`PlanSnapshot.preparationWeeks`, `WorkoutPlanner.preparationWeeks`), otherwise `WorkoutBlock.preparationOnly`. Never with a hamstring flag (pain in hamstring, calf, ankle, knee, hip or groin blocks it).
- **MD window:** as every hard session, ≥ MD-3 and ≥ MD+3. Frequency 1×/week (our choice; `WorkoutRules.evaluate` blocks a second R11 in the week even where the cap of the hard conditioning sessions is two).
- **Basis:** Iaia 2015 (13 young professionals, 3 weeks, 3 sessions a week with the rest of the training cut by about 20 %: 6–8 × 20 s all-out with 2 min passive rest cut the total time of a repeated-sprint test by 2.5 % and raised Yo-Yo IR2 by 10.1 %, against 3.8 % with 40 s rests; PLoS One 10(9):e0138096, https://doi.org/10.1371/journal.pone.0138096, full text read 20 Dec 2026). Mohr & Krustrup 2016 (18 sub-elite university players, 2 extra sessions a week for 4 weeks: 8–10 × 30 s all-out with 150 s rest raised Yo-Yo IR2 by 50 % and repeated-sprint performance by 2.1 %, against 26 % and 1.3 % with 45-s small-sided games; J Hum Kinet 51:183–192, https://doi.org/10.1515/hukin-2015-0181, full text read 20 Dec 2026) used longer runs, so the dose here is Iaia's. The start at 6 reps and once a week are our choices; the trials ran 2–3 sessions a week. Evidence B.
- **Not built:** week-plan suggestion, a break or in-season variant.

### Strength block and Nordic limit (Dec 2026, decisions C13, P49)
- **Strength block (`StrengthBlock`):** with two team sessions a week the lower-body strength cap is 2 for 6 weeks from the first logged lower-body session (our choice: the short end of 6–8), then 1 (maintenance). A gap of 8 weeks without a session starts a new block (our choice). The app only knows the activity log, so a player who lifts elsewhere looks like one without a base; the block only raises a cap and never forces sessions. At 3 or more team sessions the cap stays 1. Plan-driven week targets still rule the week plan. In a block the leg-strength gym set starts with a jump (`GymGenerator.generate(jumpFirst:)`); library steps S1/S2 got no jump.
- **Nordic limit:** one weekly limit for the Nordic across the standalone card, the gym set and FIFA 11+ part 2 (`WorkoutHistory.elevenPlusNordic`, `WorkoutBlock.weeklyLimitElevenPlus`). The 11+ has no Copenhagen.
- **Bike reason:** `considerBike` now says the bike spares the legs; running is the choice for football fitness, the bike the substitute (Schumann 2022: the type of aerobic work did not decide interference).

