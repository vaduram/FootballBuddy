# Football Buddy: body mass and body composition from smart scales (Apple Health)

Research brief for the product owner and the implementing agent. Date: 2026-11-29. Scope: reading smart-scale data (weight, body fat, lean mass) from Apple Health, how much of it can be trusted, what is useful for a footballer (trends, morning hydration cue, sweat loss around a session), and the rules that keep this sensitive data safe. Related: `docs/research/algorithms/READINESS.md` (the readiness traffic light), `docs/research/DEVICE_INTEGRATIONS.md`.

## How to read this

- **Evidence level.** A = meta-analysis, systematic review, guideline, position stand or consensus statement. B = randomised or controlled trial. C = observational or validation study. D = narrative review, expert opinion, or our own reasoning. Apple and vendor documentation is marked **doc**.
- **Confidence** that a rule is right: high, moderate or low.
- **[verified]** means I read the number or sentence in the source I opened. **[secondary]** means it came from a page citing the source, because I could not open the original. **[snip]** means I could only see a search-result snippet (the page refused access). **Inferred** means it is our design choice, built from the evidence but not tested anywhere.
- **PRO** marks evidence from professional or elite players only. Nothing below was measured in amateur footballers.
- References are numbered [1]–[56] at the end, with the access level for each.
- None of this is medical or nutritional advice. Every rule compares the player's data with the player's own recent values.

---

## 0. Executive summary

1. **Apple Health can carry only weight, body fat %, lean body mass, BMI, height and waist (and, in beta, hip) from a scale.** There is no identifier for skeletal muscle, bone mass, visceral fat or body water [1]. Vendors that measure those keep them in their own apps. No vendor documents writing them as HealthKit metadata, so the app should not read metadata. "Muscle" shown by a vendor app reaches Apple Health, at best, as **lean body mass**, which also includes water, bone and organs [9][15].
2. **The scale's weight is accurate (about ±0.3 kg against DXA) [17]. Its body-fat and lean-mass figures are estimates with large individual errors.** Limits of agreement are about ±5–6 %BF for the better hand-and-foot devices and wider for foot-to-foot scales [16][18][19]. Even for *change* over 12–16 weeks, the standard error of the best consumer devices is 1.7–2.6 %BF [16]. That is larger than a typical professional off-season change of about 1 %BF [46]. So the weight trend is the reliable signal. Fat % and lean mass are slow, labelled estimates.
3. **Day-to-day weight noise is about 0.5 kg (CV 0.66 %) even in well-hydrated active men [29], plus a weekly weekend cycle of about 0.35 % [30][31].** A 7-day average is justified. A single day is not.
4. **Morning weight is a weak hydration cue.** The WUT guidance ("weight, urine, thirst") says a day-to-day loss above 1 % "may be an indication of dehydration", but "no marker by itself provides enough evidence" [32]. The statistically valid change for one person is 2.5 % [34]. **Decision: an informational note, not a readiness sign.**
5. **Weighing before and after a session is the most useful feature.** Mass lost ≈ fluid lost (1 kg ≈ 1 L) [37]. Losses above 2 % of body mass are linked to poorer endurance performance [35][36][37]. To recover quickly, drink **1.25–1.5 L per kg lost** ("~125–150 % of the remaining fluid deficit", ACSM/AND/DC 2016) [37]. Professional players lose about 1.2 kg (1.6 %) in a hot 90-min session and replace less than half of it [42].
6. **Body composition is a recognised risk area for disordered eating and REDs, in men too.** The 2023 IOC consensus treats body composition data as confidential health data shared only with whom the athlete authorises. It recommends assessment only for medical purposes under 18 [49]. Its prevention paper asks for "de-emphasising body weight and leanness, particularly in young and subelite athletes" [50]. Hence: opt-in, off by default, neutral wording, no targets, no BMI, no colours, never shared.

---

## 1. Apple Health: what a smart scale can deliver

### 1.1 HealthKit identifiers (checked 2026-11-29 in Apple's documentation JSON)

| Identifier | Apple's description | Unit | Since | Use? |
|---|---|---|---|---|
| `bodyMass` | "measures the user's weight"; mass units, discrete values | kg | iOS 8, watchOS 2 | **Yes** |
| `bodyFatPercentage` | percent units, discrete values. `HKUnit.percent()` "measures a value between 0.0 and 1.0" [2], so 0.18 = 18 % | percent → ×100 for display | iOS 8 | **Yes** (body-composition level only) |
| `leanBodyMass` | "measures the user's lean body mass"; mass units, discrete | kg | iOS 8 | **Yes**, labelled "lean mass", never "muscle" |
| `bodyMassIndex` | count units, discrete | count | iOS 8 | No |
| `height` | length units, discrete | — | iOS 8 | No |
| `waistCircumference` | length units, discrete | — | iOS 11, watchOS 4 | No |
| `hipCircumference` | no description; every platform marked **beta**, introducedAt **27.3** | — | iOS 27.3 beta | No |
| skeletal muscle, bone mass, visceral fat, body water | **None** among the 124 identifiers listed on the `HKQuantityTypeIdentifier` page, and none among the category types | — | — | Not possible |

Source: [1] doc [verified]. The "Body measurements" topic lists exactly `height`, `bodyMass`, `bodyMassIndex`, `leanBodyMass`, `bodyFatPercentage`, `waistCircumference` and `appleSleepingWristTemperature`. An October 2025 developer-forum feature request asks Apple to add skeletal muscle, segmental, bone mineral and body water types. It says developers "must resort to metadata fields, which are inconsistent across apps and not accessible in Apple's Health app UI". Apple's DTS reply only asked for a Feedback report [5] [verified]. *Side finding, outside this scope:* the same page now lists `heartRateVariabilityRMSSD` (introducedAt 27.0). That is relevant to READINESS.md §5.

### 1.2 What scale vendors say they write to Apple Health

| Vendor (app) | Written to Apple Health, per the vendor | Muscle / bone / water / visceral | Source, access |
|---|---|---|---|
| Renpho (RENPHO Health) | "Body Fat Percentage, Body Mass Index and Lean Body Mass will sync to Apple Health" (weight not named in this FAQ) | not mentioned | [6] [verified] |
| eufy (eufy Life) | "Body Fat Percentage, Body Mass Index, Height, Lean Body Mass, Weight" | not mentioned | [7] App Store listing [verified] |
| InBody (InBody app) | "Users can sync steps / body composition data to the Apple Health app"; v2.9.31 "Enabled LBM (Lean Body Mass) support for Apple Health body composition data in the U.S. and Canada" | Sahha's mapping sends InBody "muscle mass" to `leanBodyMass` (36.2 kg example) | [8] [verified]; [9] [verified], equivalence inferred |
| Withings (Withings app) | Weight, Body Fat Percentage, BMI, Lean Body Mass, Height | not listed | [11] [secondary]: a third-party guide quoting Withings support (Withings pages returned 403) |
| Garmin (Connect, Index scales) | weight, Body Fat Percentage, BMI (plus non-body types) | not listed | [12] [snip] (support page 403) |
| Xiaomi (Zepp Life) | "steps, sleep data and weight" | not listed | [13] [snip] (page 403) |
| Fitdays | One fitdays.org page lists "Muscle Mass", "Bone Mass", "Body Water Percentage" among Apple Health types. Another lists only Body Fat %, BMI, Heart Rate, Lean Body Mass, Weight. The operator is not named and no mechanism is given. HealthKit has no type for the first three. | not credible as stated | [14] [verified page text] |

- **Metadata: no vendor documents a metadata key for muscle, bone or water on HealthKit samples.** I searched Withings, Renpho, eufy, Garmin, InBody, Xiaomi and Fitdays, plus generic searches, and found none. Terra's developer docs say Apple Health has no skeletal muscle or visceral fat types and "no separate body fat mass field" [10] [verified]. One open-source app relabelled its "Muscle" tile to "Lean mass" because "HealthKit has no skeletal muscle type" [15] [verified]. **Decision: don't read metadata.** Confidence high.
- **Manual entries:** `HKMetadataKeyWasUserEntered` is "a key that indicates whether the sample was entered by the user" [3] [verified]. InBody v2.9.38 now also sends manually entered InBody data to Apple Health [8].
- **Read permission is invisible:** "your app cannot determine whether or not a user has granted permission to read data. If you are not given permission, it simply appears as if there is no data" [4] [verified]. So the empty state must say "no scale data found" plus how to turn on syncing in the vendor app, never "permission denied".
- **Lean mass is not universal:** it appears only when the writing app records it [10]. InBody limits it to the US and Canada [8]. Garmin and Xiaomi don't list it [12][13].

---

## 2. Accuracy: the scale's weight vs its bioimpedance estimates

### 2.1 Body mass: accurate, but it fluctuates

| Topic | Finding | Source, level |
|---|---|---|
| Scale weight vs DXA | Median absolute error 0.3 kg (IQR −0.1 to 0.7), 0 kg (−0.4 to 0.3) and 0.25 kg (−0.10 to 0.52) for three smart scales, including the Withings Body Cardio | [17] Frija-Masson 2021 (C) [verified] |
| Daily first-morning mass | 65 active men, daily exercise in the heat, sweat losses replaced: daily variation 0.51 ± 0.20 kg, CV 0.66 ± 0.24 %. Three consecutive days gave a variability estimate similar to 6 or 9 days. | [29] Cheuvront 2004 (C) [verified] |
| Euhydration band | Total body water varies 600–900 mL day to day (< 1 % body mass) | [33] Cheuvront & Kenefick 2016 (D) [verified] |
| Weekly cycle | Within-week fluctuation 0.35 % (weekend gain, weekday loss); Christmas +1.35 %, not fully compensated afterwards. n = 1,421. | [30] Turicchi 2020 (C) [verified] |
| | Highest on Sunday–Monday, falling through the week. 4,657 measurements, n = 80. | [31] Orsama 2014 (C) [verified] |
| Individual change | Reference change value for body mass in dynamic dehydration assessment: 2.5 % (95 % probability) | [34] Cheuvront 2010 (C, n = 18) [verified] |

**Why a 7-day average:** one day's noise (≈ 0.5 kg) is the size of a real 1 % change for a 50–75 kg player. The weekly cycle adds 0.35 %. A trailing 7-day mean spans one whole weekly cycle and cuts independent day noise by about √n. *Inferred, confidence moderate-high.*

### 2.2 Bioimpedance (BIA) estimates against reference methods

| Study | Finding | Source, level |
|---|---|---|
| 15 BIA devices vs 4-compartment model, n = 73 (hand-to-hand, foot-to-foot, octapolar) | Precision error 0.0–0.49 %. Constant error −3.5 (SD 4.1) % to 11.7 (SD 4.7) %BF. SEE 3.1–7.5 %. Lin's CCC 0.48–0.94. | [16] Siedler 2023 (C) [verified] |
| 3 foot-to-foot + 1 tetrapolar consumer device vs DXA/MRI, n = 106 | 95 % limits of agreement: tetrapolar −6.59 to 4.61 %FM and −4.62 to 4.74 kg skeletal muscle. Foot-to-foot up to −14.54 to 8.58 %FM and −9.52 to 3.92 kg. Every foot-to-foot device had systematic %FM bias. | [18] Bosy-Westphal 2008 (C) [verified] |
| 3 smart scales vs DXA, hospital patients | Fat mass error −2.2 kg (IQR −5.8, 1.3), −4.4 (−6.6, 0) and −3.7 (−8.0, 0.28). The abstract gives the same numbers for "muscular mass", probably an abstract error. Conclusion: "not accurate for body composition". | [17] (C) [verified] |
| InBody H30 (consumer, hand + foot) vs 3-compartment model, n = 55 active adults, standardised | Bias +1.9 %BF (LoA −4.0 to 7.7), FFM −1.2 kg (LoA −5.1 to 2.8). "should not be considered interchangeable … for precise individual-level measurement" | [19] Saracino 2026 (C) [verified] |
| Athletes, 42 studies | Fat mass was "inconsistently determined" whatever the BIA technology. FFM agreed well only with foot-to-hand devices and athlete-specific equations. Generalised equations underestimated FFM. | [20] Campa 2022 (A) [verified] |
| ESPEN guideline | BIA works in healthy people with stable water and electrolyte balance. Longitudinal follow-up is possible at BMI 16–34 without abnormal hydration, "but must be interpreted with caution". | [21] Kyle 2004 (A) [verified] |

**Electrode layout:** octapolar (hand + foot) and tetrapolar devices agree better than foot-to-foot ones [16][18]. Most bathroom scales are foot-to-foot. The app cannot tell which kind of scale wrote a sample, so it must assume the worse case. *Inferred.*

### 2.3 Can BIA track change in one person?

- 37 participants were re-measured after 12–16 weeks. Constant error of the change was −0.4 (SD 2.1) to 1.3 (SD 2.7) %BF, SEE 1.7–2.6 %BF, CCC 0.37–0.78. Octapolar and "select foot-to-foot" devices "may hold potential utility for the tracking of body composition over time" [16] [verified].
- Water is read as fat. During exercise-induced 3 % hypohydration, 82 % of the weight lost was classified as fat. After rehydration, 128 % of the regained water was classified as fat. Conclusion: "not a valid technique in athletes, especially when wanting to determine body composition effects of training/detraining" [25] [verified, 1998, older devices].
- Scale of real change: a professional off-season moved body fat from 10.5 % to 11.6 % [46]. That is smaller than the individual change error above.
- **Conclusion:** a consumer BIA trend can show large, sustained shifts over months. It cannot confirm a change of 1–2 %BF or 1–2 kg lean mass in one player. *Confidence moderate-high.*

### 2.4 What moves a BIA reading

| Factor | Effect | Source, level |
|---|---|---|
| Food or drink (foot-to-foot) | Median change ≈ 1 %BF point within 2 h after a meal or an electrolyte drink | [23] Androutsos 2015 (B, n = 55) [verified] |
| One day of feeding | Impedance −4.4 %, so TBW and FFM +2 % (individually up to 4.5 %). Fat mass −1.4 to −2.4 % (individually up to −10 %). Most BIA estimates had not returned to baseline after a second overnight fast. | [24] Tinsley 2017 (B, n = 48) [verified] |
| Afternoon, fed vs overnight fasted | Large mean changes in fat mass for bioimpedance spectroscopy. Standardised presentation (fasted, rested, hydrated) minimises error. | [22] Kerr 2017 (B, n = 32 athletic men) [verified] |
| Exercise dehydration (3 % BM) | BIA %BF 14.4 → 12.3 %; 15.5 % after rehydration | [25] Saunders 1998 (B, n = 15) [verified] |
| Just after exercise | Resistance back to baseline after 40 min without a shower, and after 20 min with a 10-min cold shower (30-min run) | [28] Campa 2019 (B, n = 10) [verified] |
| Skin and room temperature | Warm (35 °C) vs cool (14.4 °C) room: predicted fat mass 2.23 kg lower | [26] Caton 1988 (B, n = 8) [verified] |
| | Skin warmed to 35.8 °C: fat mass under-predicted by 3.3 ± 1.3 kg. Error < 1 % within a 22.3–27.7 °C room | [27] Gudivaka 1996 (B, n = 6) [verified] |
| Time of day | No study isolated time of day in consumer scales; its effect comes through food, fluid, activity and temperature above | — (not found) |

### 2.5 Measurement protocol (derived)

ACSM/AND/DC 2016: athletes "should strictly follow pre-assessment protocols", including "maintaining a consistent training volume, fasting status, and hydration from test to test". Testing should use "the same calibrated equipment" [37] [verified]. Apple-app version:

1. Same scale every time.
2. In the morning after waking, after the toilet, before eating or drinking [22][24][37].
3. Before any exercise, and not within about 1 h after a session or a hot shower or sauna [25][26][28]. The 1 h is *Inferred* from the 40 min in [28].
4. Barefoot, dry feet, standing still; same (minimal) clothing [32]. Dry feet for electrode contact is *Inferred* (no study found).
5. Normal room temperature [27].
6. Read the trend over weeks, not one number [16][21].

---

## 3. What is useful for a footballer

### 3.1 Season, off-season and comeback (all PRO)

- **In season:** body mass did not change across a professional season, while skinfold-estimated %BF and FFM varied (n = 26) [45] [verified].
- **Off-season:** 2 weeks of rest plus 4 weeks of moderate training raised %BF from 10.5 % to 11.6 % and lowered maximal aerobic speed from 17.3–17.4 to 16.6 km/h. Sprint and jump were unchanged (n = 19) [46] [verified]. Six weeks of detraining raised body weight and %BF and lowered VO2max (60.3 → 57.7 mL/kg/min) and jumps (n = 55) [47] [verified].
- **Injury and off-season:** ACSM/AND/DC 2016 warns about fat gain from "a sudden energy mismatch when energy expenditure is abruptly reduced (eg, the off-season or injury)" [37] [verified].
- **Implication:** a neutral body-mass trend across an off-season or a comeback is useful context next to the training-load chart. It is not a goal. I found no amateur data. *Inferred, moderate.*

### 3.2 Morning body mass as a hydration cue (WUT)

| Topic | Finding | Source, level |
|---|---|---|
| WUT rule | "Day-to-day body weight losses in excess of 1% may be an indication of dehydration." "No marker by itself provides enough evidence of dehydration." "The combination of any two simple self-assessment markers means dehydration is likely." "If all three markers are present, dehydration is very likely." "The absence of thirst does NOT indicate the absence of dehydration." | [32] Cheuvront & Sawka, GSSI SSE #97 (D) [verified, web full text] |
| How to weigh | "first thing in the morning"; nude body mass, "almost any scale is suitable" | [32] [verified] |
| Baseline | **SSE #97 does not say how the baseline is set** (no number of mornings, no average) [verified: absent from the web text]. Three consecutive mornings estimate day-to-day variability as well as 6–9 days [29]. | [32][29] |
| Inconsistency | The SSE main text calls a meaningful deviation "> 2 % body mass". The 1 % figure is in the WUT supplement only. | [32] [verified] |
| Precondition | "Assuming an athlete is in energy balance, daily hydration status may be estimated by tracking early morning body weight (measured upon waking and after voiding)" | [37] ACSM/AND/DC 2016 (A) [verified] |
| Statistical bar | Reference change value 2.5 % for body mass (95 %) | [34] (C) [verified] |

*Inferred:* with day noise CV ≈ 0.66 % [29] and a 7-morning median baseline, a single morning falls more than 1 % below baseline by chance on roughly 8 % of days (normal approximation). For a daily weigher that is about one note every two weeks without any real deficit.

### 3.3 Weighing before and after a session

| Topic | Finding | Source, level |
|---|---|---|
| Method | "The simplest and most accurate method to assess whole-body SR is via changes in nude body mass". WBSR = [BM pre − (BM post − fluid intake + urine output)] / duration. Void before the pre-weight. Record clothing. Flag data "if fluid intake and urine loss are not measured". | [40] Baker 2017, Table 3 (D) [verified, full text] |
| Non-sweat loss | Metabolic plus respiratory loss is ≈ 5–15 % of mass lost. It matters mainly if exercise lasts > 2–3 h. Sweat trapped in clothing leads to underestimation. | [40] [verified] |
| 1 kg ≈ 1 L | "a loss of 1 kg BW represents approximately 1 L sweat loss"; total deficit ideally "< 2% BW"; typical plan 0.4–0.8 L/h during exercise | [37] ACSM/AND/DC 2016 (A) [verified, full text] |
| 2 % threshold | Goal of drinking during exercise: prevent "excessive (> 2% body weight loss from water deficit) dehydration … to avert compromised performance" | [36] ACSM 2007 (A) [verified, abstract] |
| | Literature supports a "≥ 2% dehydration threshold for impaired endurance exercise performance". There is "no clear threshold" for strength and power, and the cognitive effect "appears small". | [35] Cheuvront & Kenefick 2014 (D) [verified] |
| | Team sports: impairment typically at 3–4 % body-mass loss and with heat stress; mean loss > 2 % reported "most consistently in soccer" | [41] Nuccio 2017 (D) [verified] |
| Rehydration volume | "effective rehydration requires the intake of a greater volume of fluid (eg, 125%–150%) than the final fluid deficit (eg, 1.25–1.5 L fluid for every 1 kg BW lost)". Summary: "~125–150% of the remaining fluid deficit". Alcohol in recovery is discouraged. | [37] (A) [verified, full text; dashes lost in PDF extraction] |
| | ACSM 2007: "~1.5 L of fluid for each kilogram of body weight lost" for "rapid and complete recovery from excessive dehydration" | [36] [snip]: full text paywalled; wording from search snippets of a Medscape reprint |
| Why > 100 % | After 2 % dehydration, drinking 150–200 % of the loss was needed. "unless the sodium content of the beverage is sufficiently high this will merely result in an increased urinary output" | [38] Shirreffs 1996 (B, n = 12) [verified] |
| When it matters | Normal eating and drinking suffices "if there is no urgency for recovery"; aggressive drinking if recovery < 24 h or hypohydration > 5 % | [39] Shirreffs & Sawka 2011 (A, IOC consensus paper) [verified] |

### 3.4 Football sweat data (PRO)

| Setting | Finding | Source |
|---|---|---|
| 90-min training, 32 °C (WBGT 22 °C), 26 players | Mass loss 1.23 ± 0.50 kg (0.50–2.55) = 1.59 ± 0.61 %. Sweat 2,193 ± 365 mL; drank 972 ± 335 mL; 45 ± 16 % replaced (9–73 %). | [42] Shirreffs 2005 (C) [verified] |
| 90-min training, 5 °C, 17 players | Sweat 1.69 ± 0.45 L (1.06–2.65); drank 423 ± 215 mL | [43] Maughan 2005 (C) [verified] |
| Normative, 1,303 athletes | Soccer whole-body sweat rate 0.94 ± 0.38 L/h | [44] Barnes 2019 (C) [verified] |

*Inferred example:* a 75 kg amateur sweating 1 L/h for 90 min and drinking 0.5 L ends about 1 kg (1.3 %) down. Pre/post weighing makes this visible. The rehydration suggestion would then be about 1.25–1.5 L.

### 3.5 Readiness sign or information note?

| For a readiness sign | Against |
|---|---|
| WUT names > 1 % as a possible sign [32] | One marker "by itself" is not enough [32]. The valid individual change is 2.5 % [34]. Day noise is 0.66 % [29]. |
| Hypohydration > 2 % impairs endurance [35][36] | 1 % is below the performance threshold. Team-sport impairment shows at 3–4 % [41]. |
| — | Weekend cycles (0.35 %), dieting, illness and the scale itself move the value [30][31][37] |
| — | Putting weight into a "readiness" colour contradicts de-emphasising weight [50] and adds a weight judgment to the main screen |

**Decision: an information note only, never a sign in the traffic light.** Confidence moderate-high.

### 3.6 Relative strength (brief)

Maximal half-squat strength correlated strongly with sprint and jump in elite players [48] [verified, abstract; whether strength was scaled to body mass is not stated there]. A "kg lifted per kg body weight" figure would put body weight into the workout library. That conflicts with §4. **Not now.** *Inferred, confidence moderate.*

---

## 4. Sensitive topic: body composition, disordered eating, REDs

| Topic | Finding | Source, level |
|---|---|---|
| Consent and sharing | "body composition data are considered health data and must be kept confidential with appropriate levels of data protection. Accordingly, each body composition assessment and outcome report requires athlete informed consent and should only be shared with those the athlete authorises to be privy to the results." | [49] Mountjoy 2023, IOC REDs consensus (A) [verified, full text] |
| Under 18 | "body composition assessment is recommended only for medical purposes under 18 years of age"; exceptions need consensus of the health team "and requires guardian consent" | [49] [verified] |
| Who and how | Done by trained staff making "health first–performance second" decisions, with "prescreening to assess body image concerns and problematic eating behaviours" | [49] [verified] |
| Males | Only 20 % of 2018–2022 REDs studies included males. "problematic LEA can occur in male athletes", with effects on hormones, bone, immunity, performance and "decreased lean body mass accrual" | [49] [verified] |
| Prevention | Primary prevention includes "de-emphasising body weight and leanness, particularly in young and subelite athletes" | [50] Torstveit 2023 (D, IOC subgroup) [verified] |
| Practice | No body-composition "cut-off to signify a performance advantage" was found; its influence "should not be overstated". 78 % of practitioners were concerned about a problematic focus on body composition (69 % in 2013). Reporting of body fat % fell from 68 % to 46 %. Data to be treated "as confidential medical information". | [51] Mathisen 2023 (D + C survey) [verified] |
| No targets, no BMI | "In lieu of setting absolute body composition goals … it is preferred that normative data are provided in terms of ranges"; "body mass index is not appropriate as a body composition surrogate in athletes"; schedule should respect "the sensitivity of the athlete" | [37] ACSM/AND/DC 2016 (A) [verified, full text] |
| | No gold standard exists. For profiling change, single surrogate methods remain useful, "with the notable exception of the body mass index" | [52] Ackland 2012, IOC position (A) [verified] |
| Prevalence | Eating disorders: athletes 13.5 % vs controls 4.6 %. Male athletes: antigravitation sports 22 %, endurance 9 %, ball games 5 %. Norway, n = 1,620 athletes. | [53] Sundgot-Borgen 2004 (C) [verified] |
| | Football: eating-disorder risk was higher in professional than amateur players, and higher in women. Social-media use and body comparison were linked to risk. n = 170. | [54] Staśkiewicz-Bartecka 2024 (C) [verified] |
| Self-weighing | 20 studies: negative associations were more common in women and younger people. "potential for adverse effects of self-weighing in some individuals" | [55] Pacanowski 2015 (D) [verified] |
| | In college students with weight concerns (86 % women), frequent weighers had more onset of compensatory behaviours (OR 3.90) | [56] Rohde 2018 (C, n = 762) [verified] |

**Derived product rules.** Each follows from the rows above. *Inferred*, confidence high unless stated.
1. **Opt-in, off by default, two levels.** Level 1 is "Body weight" (trend, morning note, session weighing). Level 2 is "Body composition" (fat %, lean mass), switched on separately. HealthKit read permission is requested only when a level is switched on [49][50].
2. **Neutral wording, no targets.** No "ideal", "healthy range", goal weight, "lose" or "gain" prompts. No BMI and no BMI categories [37][51][52].
3. **No judgment colours.** One neutral hue. No red or green, no up/down arrows in warning colours. Readiness colours never use weight (§3.5).
4. **Easy to hide.** One switch hides every weight figure everywhere, including the Today screen. It does not ask why.
5. **Never shared.** Excluded from community features, player cards, exports and share sheets [49].
6. **Backups only on opt-in.** Delete-all removes all stored body data (HealthKit itself is untouched; the app is read-only) [49].
7. **Under 18** (if the app knows the age): Level 2 is not offered. Level 1 shows only session and hydration percentages, with no trend chart [49]. *Confidence moderate.*
8. **Fewer numbers.** Don't derive extra figures such as fat mass in kg or "muscle". The morning note shows a percentage, not kilograms [50][51]. *Confidence moderate.*

---

## 5. Decisions for the implementation

1. **Read `bodyMass` (kg), `bodyFatPercentage` (`HKUnit.percent()`, value 0–1, ×100 for display) and `leanBodyMass` (kg). Nothing else.** No BMI, height, waist or hip. Label lean mass "Lean mass (estimate)", never "muscle". — *High* [1][2][15][37]
2. **Metadata: don't read vendor metadata** (none is documented). Read only `HKMetadataKeyWasUserEntered`, to mark manual entries with a small "entered manually" tag. Include manual entries in trends. — *High* [3][5][10]
3. **One value per day.** Use the first reading in the morning window. If there is none, use the first reading of the day. Treat samples from different sources within 5 min whose values agree to 0.1 kg (or 0.1 %-point) as one reading. — *Moderate, app default*
4. **Smoothing: trailing 7-day mean of the daily values.** Show it only with ≥ 3 daily values in the 7 days (3 mornings capture day-to-day variability [29]). Single readings appear as faint dots, the 7-day mean as the line. — *Moderate-high* [29][30][31]
5. **Trend windows: 4 and 12 weeks.** Change = current 7-day mean minus the 7-day mean 28 (or 84) days earlier. Each end needs ≥ 3 readings, otherwise show "not enough readings yet". Body mass shows the change in kg. Fat % and lean mass show the line only, with no change badge or arrow, because individual change error is ≈ 2 %BF [16]. — *Low-moderate (windows and minimums are app defaults)*
6. **Accuracy note** (shown on first open of Level 2 and behind an "i" button): "Your scale's weight is accurate. Body fat and lean mass are estimates from a small electrical current. A single reading can be several percentage points off, and it moves with water, food, exercise and skin temperature. Compare trends over weeks, measured the same way." — *High* [16][17][18][24][25]
7. **Measurement tips** (one card): same scale; morning after waking and the toilet, before eating or drinking; before exercise, not within an hour after a session, hot shower or sauna; barefoot with dry feet, standing still; same light clothing. — *Moderate-high* (§2.5)
8. **Hydration note.** Morning window = **04:00–11:00 local** (app default). Baseline = **median of the first-morning values of the previous 7 days** (today excluded, ≥ 3 values) [29]. Show the note when today's first-morning value is **> 1 % below baseline** [32]. Wording: "This morning's weight is about 1.4 % below your recent mornings. That can mean you're low on fluids, especially after a session or a hot day. If you're also thirsty or your urine is dark, drink a bit more today." Show the percentage, not kg. Show it at most once a day; tapping it dismisses it. — *Moderate (threshold sourced; window and median inferred)*
9. **Readiness: the morning-weight change is never a readiness sign** and never changes the traffic light (§3.5). — *Moderate-high* [32][34][41][50]
10. **Session weighing.** Pre = last reading ≤ 2 h before the session start. Post = first reading **≤ 1 h after the end**. 2 h after is too long, because post-session drinking quickly hides the loss. If 2 h is kept, warn that drinks in between make the loss look smaller. Both readings must come from the **same source** (HealthKit source or device), because scales differ from a reference by up to about 0.3 kg (median) [17], so two scales can differ by as much as a typical session loss. Show net change in kg and % of the pre-session mass, rounded to 0.1 kg. Show it only when the loss is ≥ 0.2 kg (≈ scale resolution plus noise, *Inferred*). An optional "drank during the session (L)" field turns it into estimated sweat loss = pre − post + drinks [40]. — *Moderate (windows inferred; method sourced)*
11. **2 % note:** if the net loss is > 2 % of pre-session mass: "That's more than 2 % of your body weight. Above this, endurance often drops in lab studies. On hot days, try drinking a bit more during sessions." — *Moderate-high* [35][36][37]
12. **Fluid suggestion:** "To recover fully before your next session, drink about **1.25–1.5 L for every kg lost** over the next few hours, ideally with a meal or a salty snack. If your next session is more than a day away, normal meals and drinks will do." Compute from the net loss (pre − post), not from total sweat, because the factor applies to the "remaining fluid deficit". Source: ACSM/AND/DC 2016 [37]; mechanism [38]; urgency [39]. — *High (factor), moderate (wording)*
13. **Implausible readings:** a daily value > 5 % away from the 7-day median is shown but excluded from averages and notes until the player confirms "this was me". Covers family members on a shared scale. — *Low, app default*
14. **Privacy and UX rules:** apply all eight rules in §4 (opt-in two levels, neutral wording, no targets or BMI, no colours, one-switch hide, never shared, backups opt-in and delete-all, under-18 limits). — *High* [37][49][50][51][52]
15. **No relative-strength (per kg) metric now.** — *Moderate* (§3.6)

### 5.1 What the app implements (2026-11-29)

Code: `Packages/AppCore/Sources/AppCore/BodyComposition.swift`, `BodyStrings.swift`; iOS `iOSApp/BodyViews.swift`, `AppModel+Body.swift`, `BodyHealthReader.swift`. Constants live in `BodyTrends` and `Hydration`.

| Decision | In the app | Difference and why |
|---|---|---|
| 1, 2 | Reads `bodyMass`, `bodyFatPercentage` (×100), `leanBodyMass`; no metadata, no BMI | `HKMetadataKeyWasUserEntered` tag not shown yet (open) |
| 3 | One reading per day and scale: the day's first one; one scale per day (chosen, else most days) | No 5-minute dedupe needed: scales are never mixed within a day; trends, 7-day averages and the body mass for recovery nutrition use one scale only: the chosen one if it measured that metric, else the one with the most days of it (Z11, 4 Dec 2026) |
| 4 | Trailing 7-day mean, ≥ 3 readings | As decided |
| 5 | Body mass: change over 4/12 weeks from a Theil–Sen line through the daily readings (≥ 4 readings spanning ≥ half the period); under 0.5 kg reads "about the same". Fat % and lean mass: line only, no change figure | Theil–Sen instead of comparing the two end weeks: it works with one weigh-in a week (the tip asks for no more), and one odd morning cannot tip it. 0.5 kg ≈ day-to-day SD [29] |
| 6, 7 | Accuracy and tips card on the Body screen; "estimate" note on fat and lean cards | Shown always, not only on first open |
| 8, 9 | Note when today's first 04:00–11:00 reading is > 1 % below the median of the same scale's mornings of the previous 7 days (≥ 3); percent only; Today and Body screen; never a readiness sign | No tap-to-dismiss; the note disappears the next day |
| 10 | Pre ≤ 2 h before the start, post ≤ 2 h after the end, same scale, shown from 0.2 kg | Post window kept at 2 h as the product owner asked, with the warning that drinks before the second weigh-in make the loss look smaller. "Drank during the session" in Details (with body measurements on, story #300) adds "Sweat in the session: about X L", also under 0.2 kg net loss (a gain counts against the drinks); the drink suggestion stays on the net loss. Summaries carry the recording's end (pauses included); in indexes from before December 2026 they end at start + active time, so a half-time break moves the window up to 15 min early |
| 11, 12 | > 2 % note and 1.25–1.5 L per kg with the "more than a day away" rule, citing ACSM/AND/DC 2016. The > 2 % note adds that UEFA advises avoiding a loss of more than 2–3 % (C17) | As decided |
| C17 | When the weight after is at least 0.3 kg above the weight before on the same scale (`Hydration.overDrinkingGainKg`), the card says "You probably drank more during the session than you sweated. You do not need to drink that much." and the "Why?" line says the threshold is an estimate (UEFA; Hew-Butler 2015 cited second-hand). | An estimate above the noise of a scale, not validated; see docs/research/SAFETY_CARDS.md §3 |
| 13 | Not implemented | Open: shared family scale |
| 14 | Two switches (body mass; body fat and lean mass), off by default; all HealthKit types are asked for in the one sheet at the first start (Martin, 23 Dec 2026) but read only for the switched-on level; neutral text checked by `BodyWordingTests` in six languages; one neutral accent colour; "Turn off" on the Body screen; never in community, widgets or exports; backups only with "Include in backups"; Delete all data turns it off and removes readings restored from a backup | Unknown birth year: no body-composition switch and body fat and lean mass neither read nor shown (nothing is deleted). Under 18 (by birth year, so the year someone turns 18 still counts): no body-composition switch, no trend chart, sweat loss and morning note as percentages only |
| 15 | No per-kg metric | As decided |

Open decisions:

- **Dvě váhy v jednom trendu (rozhodnuto 4. 12. 2026, Z11):** trendy a sedmidenní průměry počítají jen s jednou váhou: zvolenou, pokud danou veličinu měřila, jinak s tou, která ji měřila nejvíc dní. Ranní poznámka a dvojice před a po tréninku zůstávají, jak jsou.

---

## 6. What would change these recommendations

- **Apple adds skeletal-muscle, bone or water identifiers** (feature request [5]). Then read them as Level 2 estimates under the same rules. Re-check `hipCircumference` once it leaves beta.
- **A validation of 8-electrode consumer scales for *change* in athletes**, with individual change error < 1 %BF. Then fat % could get a change figure.
- **Amateur football data** on morning mass and performance, or a validated combined WUT score. Then a combined (not weight-only) hydration cue could be reconsidered for the readiness light.
- **Our own data:** if more than about 1 in 10 morning notes come on days with no session, heat or illness, raise the threshold to 1.5 %.

---

## 7. References

Access: **doc** = vendor or Apple documentation read; **full** = full text read; **abs** = abstract read (Europe PMC); **sec** = described by a citing page only; **snip** = search-result snippet only (page refused access).

1. Apple. HKQuantityTypeIdentifier, plus the pages for bodyMass, bodyFatPercentage, leanBodyMass, bodyMassIndex, height, waistCircumference, hipCircumference and heartRateVariabilityRMSSD. https://developer.apple.com/documentation/healthkit/hkquantitytypeidentifier (doc; read via the documentation JSON, 2026-11-29)
2. Apple. HKUnit.percent(). https://developer.apple.com/documentation/healthkit/hkunit/percent() (doc)
3. Apple. HKMetadataKeyWasUserEntered. https://developer.apple.com/documentation/healthkit/hkmetadatakeywasuserentered (doc)
4. Apple. HKHealthStore.authorizationStatus(for:). https://developer.apple.com/documentation/healthkit/hkhealthstore/authorizationstatus(for:) (doc)
5. Apple Developer Forums. Feature Request: Expand HealthKit Body Composition Data Types to Support Smart Body Scanning Scales (Oct 2025). https://developer.apple.com/forums/thread/802918 (full)
6. RENPHO. RENPHO Health app FAQ, "How do I connect Apple Health?". https://renpho.com/pages/faq-renpho-health-app (doc)
7. eufy Life, App Store listing. https://apps.apple.com/co/app/eufy-life/id1153481724?l=en-GB (doc)
8. InBody, App Store listing and release notes (v2.9.31, v2.9.38; year not shown). https://apps.apple.com/us/app/inbody/id884923678 (doc)
9. Sahha. InBody integration. https://sahha.ai/integrations/inbody/ (doc, third party)
10. Terra. Why is Apple Health body composition data missing? https://docs.tryterra.co/help-center/help-topics/data-api-sdk/provider-coverage-and-per-provider-data-availability/apple-body-composition-fields-missing (doc, third party)
11. UltraFit360. Withings to Apple Health & Health Connect: What Syncs (cites Withings support articles 46746224229777 and 203728916, "checked on October 9, 2026"). https://ultrafit360.com/blog/withings-apple-health-health-connect (sec)
12. Garmin Support. What Garmin Connect Information Can Be Shared With Apple Health? https://support.garmin.com/en-IN/?faq=lK5FPB9iPF5PXFkIpFlFPA (snip; HTTP 403)
13. Xiaomi Support. How to sync Zepp Life to Health App? https://www.mi.com/global/support/article/KA-12890/ (snip; HTTP 403)
14. Fitdays Docs. https://fitdays.org/docs/app-functions/connect-apple-health and https://fitdays.org/docs/user-manual/app-features (doc; operator not named)
15. aurinhealth/health-api, PR #1290 "show scale lean body mass as Lean mass, not Muscle". https://github.com/aurinhealth/health-api/pull/1290 (full)
16. Siedler MR, Rodriguez C, Stratton MT, et al. Assessing the reliability and cross-sectional and longitudinal validity of fifteen bioelectrical impedance analysis devices. *Br J Nutr* 2023;130(5):827–840. https://doi.org/10.1017/S0007114522003749 (abs)
17. Frija-Masson J, Mullaert J, Vidal-Petiot E, et al. Accuracy of smart scales on weight and body composition: observational study. *JMIR Mhealth Uhealth* 2021;9(4):e22487. https://doi.org/10.2196/22487 (abs)
18. Bosy-Westphal A, Later W, Hitze B, et al. Accuracy of bioelectrical impedance consumer devices for measurement of body composition in comparison to whole body magnetic resonance imaging and dual X-ray absorptiometry. *Obes Facts* 2008;1(6):319–324. https://doi.org/10.1159/000176061 (abs)
19. Saracino PG, Eberhardt HK, Salas CD, Omolo B. Validity of a consumer-grade bioelectrical impedance device for body composition assessment compared with a three-compartment model in recreationally active adults. *Appl Physiol Nutr Metab* 2026 (ahead of print). https://doi.org/10.1139/apnm-2026-0163 (abs)
20. Campa F, Gobbo LA, Stagi S, et al. Bioelectrical impedance analysis versus reference methods in the assessment of body composition in athletes. *Eur J Appl Physiol* 2022;122(3):561–589. https://doi.org/10.1007/s00421-021-04879-y (abs)
21. Kyle UG, Bosaeus I, De Lorenzo AD, et al. Bioelectrical impedance analysis—part II: utilization in clinical practice. *Clin Nutr* 2004;23(6):1430–1453. https://doi.org/10.1016/j.clnu.2004.09.012 (abs)
22. Kerr A, Slater GJ, Byrne N. Impact of food and fluid intake on technical and biological measurement error in body composition assessment methods in athletes. *Br J Nutr* 2017;117(4):591–601. https://doi.org/10.1017/S0007114517000551 (abs)
23. Androutsos O, Gerasimidis K, Karanikolou A, Reilly JJ, Edwards CA. Impact of eating and drinking on body composition measurements by bioelectrical impedance. *J Hum Nutr Diet* 2015;28(2):165–171. https://doi.org/10.1111/jhn.12259 (abs)
24. Tinsley GM, Morales E, Forsse JS, Grandjean PW. Impact of acute dietary manipulations on DXA and BIA body composition estimates. *Med Sci Sports Exerc* 2017;49(4):823–832. https://doi.org/10.1249/MSS.0000000000001148 (abs)
25. Saunders MJ, Blevins JE, Broeder CE. Effects of hydration changes on bioelectrical impedance in endurance trained individuals. *Med Sci Sports Exerc* 1998;30(6):885–892. https://doi.org/10.1097/00005768-199806000-00017 (abs)
26. Caton JR, Molé PA, Adams WC, Heustis DS. Body composition analysis by bioelectrical impedance: effect of skin temperature. *Med Sci Sports Exerc* 1988;20(5):489–491. PMID 3193865 (abs)
27. Gudivaka R, Schoeller D, Kushner RF. Effect of skin temperature on multifrequency bioelectrical impedance analysis. *J Appl Physiol* 1996;81(2):838–845. https://doi.org/10.1152/jappl.1996.81.2.838 (abs)
28. Campa F, Gatterer H, Lukaski H, Toselli S. Stabilizing bioimpedance-vector-analysis measures with a 10-minute cold shower after running exercise to enable assessment of body hydration. *Int J Sports Physiol Perform* 2019;14(7):1006–1009. https://doi.org/10.1123/ijspp.2018-0676 (abs)
29. Cheuvront SN, Carter R, Montain SJ, Sawka MN. Daily body mass variability and stability in active men undergoing exercise-heat stress. *Int J Sport Nutr Exerc Metab* 2004;14(5):532–540. https://doi.org/10.1123/ijsnem.14.5.532 (abs)
30. Turicchi J, O'Driscoll R, Horgan G, et al. Weekly, seasonal and holiday body weight fluctuation patterns among individuals engaged in a European multi-centre behavioural weight loss maintenance intervention. *PLoS One* 2020;15(4):e0232152. https://doi.org/10.1371/journal.pone.0232152 (abs)
31. Orsama AL, Mattila E, Ermes M, et al. Weight rhythms: weight increases during weekends and decreases during weekdays. *Obes Facts* 2014;7(1):36–47. https://doi.org/10.1159/000356147 (abs)
32. Cheuvront SN, Sawka MN. Hydration assessment of athletes. *GSSI Sports Science Exchange* #97, 18(2), 2005 (web version dated October 2006), with the WUT supplement. https://www.gssiweb.org/sports-science-exchange/article/sse-97-hydration-assessment-of-athletes (full, web text; Table 2 numbers not extractable)
33. Cheuvront SN, Kenefick RW. Am I drinking enough? Yes, no, and maybe. *J Am Coll Nutr* 2016;35(2):185–192. https://doi.org/10.1080/07315724.2015.1067872 (abs)
34. Cheuvront SN, Ely BR, Kenefick RW, Sawka MN. Biological variation and diagnostic accuracy of dehydration assessment markers. *Am J Clin Nutr* 2010;92(3):565–573. https://doi.org/10.3945/ajcn.2010.29490 (abs)
35. Cheuvront SN, Kenefick RW. Dehydration: physiology, assessment, and performance effects. *Compr Physiol* 2014;4(1):257–285. https://doi.org/10.1002/cphy.c130017 (abs)
36. American College of Sports Medicine; Sawka MN, Burke LM, Eichner ER, Maughan RJ, Montain SJ, Stachenfeld NS. Position stand: exercise and fluid replacement. *Med Sci Sports Exerc* 2007;39(2):377–390. https://doi.org/10.1249/mss.0b013e31802ca597 (abs; "~1.5 L per kg" wording snip only)
37. Thomas DT, Erdman KA, Burke LM. American College of Sports Medicine Joint Position Statement: Nutrition and athletic performance. *Med Sci Sports Exerc* 2016;48(3):543–568. https://doi.org/10.1249/MSS.0000000000000852 (full, PDF copy; also *J Acad Nutr Diet* 2016;116(3):501–528)
38. Shirreffs SM, Taylor AJ, Leiper JB, Maughan RJ. Post-exercise rehydration in man: effects of volume consumed and drink sodium content. *Med Sci Sports Exerc* 1996;28(10):1260–1271. https://doi.org/10.1097/00005768-199610000-00009 (abs)
39. Shirreffs SM, Sawka MN. Fluid and electrolyte needs for training, competition, and recovery. *J Sports Sci* 2011;29(Suppl 1):S39–S46. https://doi.org/10.1080/02640414.2011.614269 (abs)
40. Baker LB. Sweating rate and sweat sodium concentration in athletes: a review of methodology and intra/interindividual variability. *Sports Med* 2017;47(Suppl 1):111–128. https://doi.org/10.1007/s40279-017-0691-5 (full, Europe PMC)
41. Nuccio RP, Barnes KA, Carter JM, Baker LB. Fluid balance in team sport athletes and the effect of hypohydration on cognitive, technical, and physical performance. *Sports Med* 2017;47(10):1951–1982. https://doi.org/10.1007/s40279-017-0738-7 (abs)
42. Shirreffs SM, Aragon-Vargas LF, Chamorro M, et al. The sweating response of elite professional soccer players to training in the heat. *Int J Sports Med* 2005;26(2):90–95. https://doi.org/10.1055/s-2004-821112 (abs)
43. Maughan RJ, Shirreffs SM, Merson SJ, Horswill CA. Fluid and electrolyte balance in elite male football (soccer) players training in a cool environment. *J Sports Sci* 2005;23(1):73–79. https://doi.org/10.1080/02640410410001730115 (abs)
44. Barnes KA, Anderson ML, Stofan JR, et al. Normative data for sweating rate, sweat sodium concentration, and sweat sodium loss in athletes: an update and analysis by sport. *J Sports Sci* 2019;37(20):2356–2366. https://doi.org/10.1080/02640414.2019.1633159 (abs)
45. Carling C, Orhant E. Variation in body composition in professional soccer players: interseasonal and intraseasonal changes and the effects of exposure time and player position. *J Strength Cond Res* 2010;24(5):1332–1339. https://doi.org/10.1519/JSC.0b013e3181cc6154 (abs)
46. Requena B, García I, Suárez-Arrones L, et al. Off-season effects on functional performance, body composition, and blood parameters in top-level professional soccer players. *J Strength Cond Res* 2017;31(4):939–946. https://doi.org/10.1519/JSC.0000000000001568 (abs; body-fat method not stated in the abstract)
47. Koundourakis NE, Androulakis NE, Malliaraki N, et al. Discrepancy between exercise performance, body composition, and sex steroid response after a six-week detraining period in professional soccer players. *PLoS One* 2014;9(2):e87803. https://doi.org/10.1371/journal.pone.0087803 (abs)
48. Wisløff U, Castagna C, Helgerud J, Jones R, Hoff J. Strong correlation of maximal squat strength with sprint performance and vertical jump height in elite soccer players. *Br J Sports Med* 2004;38(3):285–288. https://doi.org/10.1136/bjsm.2002.002071 (abs)
49. Mountjoy M, Ackerman KE, Bailey DM, et al. 2023 International Olympic Committee's (IOC) consensus statement on Relative Energy Deficiency in Sport (REDs). *Br J Sports Med* 2023;57(17):1073–1097 (correction to Figure 6 and supplement: *Br J Sports Med* 2024;58(3)). https://doi.org/10.1136/bjsports-2023-106994 (full, PDF copy hosted by CASEM; sections on body composition and males)
50. Torstveit MK, Ackerman KE, Constantini N, et al. Primary, secondary and tertiary prevention of Relative Energy Deficiency in Sport (REDs): a narrative review by a subgroup of the IOC consensus on REDs. *Br J Sports Med* 2023;57(17):1119–1126. https://doi.org/10.1136/bjsports-2023-106932 (abs)
51. Mathisen TF, Ackland T, Burke LM, et al. Best practice recommendations for body composition considerations in sport to reduce health and performance risks: a critical review, original survey and expert opinion by a subgroup of the IOC consensus on REDs. *Br J Sports Med* 2023;57(17):1148–1158. https://doi.org/10.1136/bjsports-2023-106812 (abs)
52. Ackland TR, Lohman TG, Sundgot-Borgen J, et al. Current status of body composition assessment in sport: review and position statement on behalf of the ad hoc research working group on body composition health and performance, under the auspices of the I.O.C. Medical Commission. *Sports Med* 2012;42(3):227–249. https://doi.org/10.2165/11597140-000000000-00000 (abs)
53. Sundgot-Borgen J, Torstveit MK. Prevalence of eating disorders in elite athletes is higher than in the general population. *Clin J Sport Med* 2004;14(1):25–32. https://doi.org/10.1097/00042752-200401000-00005 (abs)
54. Staśkiewicz-Bartecka W, Zydek G, Michalczyk MM, et al. Assessment of eating disorder risk according to sport level, sex, and social media use among Polish football players: a cross-sectional study. *Nutrients* 2024;16(20):3470. https://doi.org/10.3390/nu16203470 (abs)
55. Pacanowski CR, Linde JA, Neumark-Sztainer D. Self-weighing: helpful or harmful for psychological well-being? A review of the literature. *Curr Obes Rep* 2015;4(1):65–72. https://doi.org/10.1007/s13679-015-0142-2 (abs)
56. Rohde P, Arigo D, Shaw H, Stice E. Relation of self-weighing to future weight gain and onset of disordered eating symptoms. *J Consult Clin Psychol* 2018;86(8):677–687. https://doi.org/10.1037/ccp0000325 (abs)
