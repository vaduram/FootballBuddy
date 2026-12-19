# Football Buddy: pain logging, red flags, targeted routines and the EU medical-device boundary

Research brief for the product owner. Date: 2026-11-29. Read-only review; no repo files changed.
Scope: the proposed feature where the player logs what hurts and the app (a) offers a short exercise routine and (b) later suggests a preventive extra session when the next match is far enough away.

Context read first:
- `docs/research/algorithms/READINESS.md`: check-in, "I feel ill" rule, MD+1 dip, traffic light.
- `docs/research/algorithms/PLANNING.md`: MD-offset table, hard-day streak, FIFA 11+ evidence (Thorborg 2017 and others).
- `docs/research/WEEK_PLANNING.md`: strength ≥ 3 days from a match, MD−1 at most 15 min of mobility, MD+2 off, red readiness = mobility or rest.
- `Packages/AppCore/Sources/AppCore/Readiness.swift`: `WellnessEntry.soreness` is one 1–5 item (5 = best) for general muscle soreness, with no body region and no pain scale. The current tip says: "if one spot stays sore for several days, have it checked". `Community.swift` already excludes check-ins from sharing. `Backup.swift` puts wellness entries in the backup file.

## How to read this

- **Evidence level** (same scale as READINESS.md):
  - A = meta-analysis, systematic review, clinical guideline or consensus statement.
  - B = randomised or controlled trial.
  - C = observational study or case series.
  - D = expert opinion or our own reasoning.
- **[verified]** = I read the number or wording in the abstract, the full text or the official document during this session. **[secondary]** = taken from a page that cites the source. **Inferred** = our design choice, not tested anywhere.
- **Legal interpretation** is marked **(LI)**. Only the quoted regulation text and the MDCG guidance text are fact. How they apply to Football Buddy is interpretation, and a regulatory professional must confirm it before launch.
- No player-facing text in this brief diagnoses anything or promises fewer injuries.

---

## 0. Executive summary

1. **Regulatory verdict:**
   - **(a) as specified is very likely medical-device software under the EU MDR (LI, high confidence).** The PO's example is "your ankle hurts, here are 5 minutes of exercises to strengthen it gradually", picked from what the player says hurts. MDCG 2019-11 rev.1 (June 2025) lists as a *medical device software* example "MDSW that uses the data of a patient with a specific musculoskeletal pathology … and is intended to alleviate pain associated with the musculoskeletal pathology by recommending personalised rehabilitation exercises" [verified]. The MDR definition covers "alleviation of … an injury" [verified]. Under Rule 11 this would most likely be **class IIa**, which needs a notified body (LI).
   - **(b) is safe only when it is general fitness or prevention training offered to healthy players, not triggered by a symptom.** Recital 19 says software "intended for life-style and well-being purposes is not a medical device" [verified]. MDCG names "wellness or fitness apps" as not MDSW [verified]. A session *triggered* by "your back hurt last week" moves back towards the medical side (LI).
2. **Recommended design (wellness scope).** Keep the pain log, but use it for only three things:
   1. a **safety screen** that sends the player to a professional and *withholds* exercise suggestions;
   2. **load management**, keeping the app's own extras off a sore area and stepping the day down;
   3. a **user-chosen library of general strength and balance routines.** The routines come from public injury-prevention programmes. They are the same for everyone, and the app never selects them *as treatment for* the logged pain.

   The wording is "strength for footballers", never "exercises for your pain". The routine library itself is not tied to the pain log. Section 4.5 lists what still needs a regulatory review.
3. **Safety first.** Red flags stop every exercise suggestion for that area and point to a physio, a doctor or emergency care:
   - inability to take 4 steps, bony tenderness at the Ottawa points, a pop with fast swelling, locking or giving way;
   - numbness, tingling or new weakness;
   - back pain with saddle numbness or new bladder or bowel problems (emergency);
   - fever or feeling unwell, unexplained weight loss, night pain that does not settle with position;
   - chest pain, fainting or palpitations during exercise (emergency);
   - any head knock;
   - pain ≥ 7/10 or pain that is clearly getting worse.

   Ottawa rules are highly sensitive for clinicians [A], but they are **not validated for self-use**. The app may use them only to *refer*, never to reassure.
4. **Training with mild pain** has trial support when it is pain-monitored. In Silbernagel 2007, pain up to 5/10 was allowed, had to settle by the next morning and could not rise week to week [B, verified full text]. The patellar-tendon trial of Breda 2021 progressed within about 3/10 [B, verified]. For an *unsupervised* app routine I recommend a stricter **≤ 3/10 during, back to usual by next morning, no rise week to week** (inferred).
5. **DOMS vs injury.** DOMS is a functional disorder without a fibre tear (Munich consensus, type 1B [A]). It peaks 1–2 days after unaccustomed or eccentric work, is diffuse, and eases with movement. Sudden, focal, sharp pain during play is handled as a possible injury: no routine, rest that area, and referral if it persists or a red flag appears.
6. **The best-supported preventive routines** (all [B] or better):
   - balance training after an ankle sprain: Hupperets 2009, RR 0.63, NNT 9 [secondary numbers];
   - the Copenhagen adduction exercise: Harøy 2019, OR 0.59 for groin problems [verified];
   - the Nordic hamstring exercise: van der Horst 2015 in amateurs, OR 0.28 [verified abstract]; van Dyk 2019, RR 0.49 [A];
   - FIFA 11+, already in the app.

   For the lower back, exercise in general beats no treatment (Hayden 2021 Cochrane [A]), and no exercise type is clearly superior (Saragiotto 2016 [A]; NICE NG59).
7. **Match schedule.** Novel eccentric work (Nordic, Copenhagen) causes DOMS, so the first 2–3 weeks of it go to ≥ MD−3 and ≥ MD+2. Low-fatigue balance and mobility routines fit any day except MD. MD−1 allows only ≤ 10 min. All of these slots are inferred, built on the existing app rules.
8. **GDPR.** Pain and injury logs are "data concerning health" (Art. 4(15)), a special category under Art. 9. If the developer processes them, the lawful route is **explicit consent** (Art. 9(2)(a)). Keep them on the device, out of Community, opt-in, deletable, and encrypted in backups. Whether GDPR binds the developer for purely on-device data is not settled (LI). Design as if it does.

---

## 1. Safety first: red flags and referral

### 1.1 Evidence

| Topic | Finding | Source, level |
|---|---|---|
| Ottawa ankle/foot rules | X-ray indicated if there is pain in the malleolar zone **and** any of: bone tenderness at the posterior edge or tip of the lateral malleolus (distal 6 cm) or the medial malleolus, or inability to take 4 steps immediately and at examination. Foot: midfoot pain plus tenderness at the base of the 5th metatarsal or the navicular, or inability to take 4 steps. "Bearing weight" = 4 steps, limping allowed. | Stiell rules, criteria [secondary: WikEM/CASRAI summaries] |
| Accuracy (ankle) | 27 studies: pooled sensitivity 97.6 %, median specificity 31.5 %. Negative LR 0.08 (ankle) and 0.08 (mid-foot). "Sensitivity of almost 100 %." Lower sensitivity when assessed > 48 h after injury. | Bachmann 2003, BMJ (A) [verified abstract via PubMed snippet] |
| Ottawa knee rule | X-ray if **any** of: age ≥ 55; tenderness at the head of the fibula; isolated tenderness of the patella; inability to flex to 90°; inability to take 4 steps immediately and at examination. | Stiell 1996, JAMA [secondary: criteria from WikEM and others] |
| Accuracy (knee) | "A negative result … accurately excluded knee fractures after acute knee injury." | Bachmann 2004, Ann Intern Med (A) [verified abstract] |
| Self-use | I found **no validation** of either rule applied by a layperson to themselves. | *Gap* (inferred: use them only as "get checked" triggers) |
| Spinal red flags | International IFOMPT framework, 100 experts from 19 countries. There is an "absence of high-quality evidence for the diagnostic accuracy of most red flags", so red flags must be read in context. High clinical suspicion of **cauda equina syndrome (CES)**: back pain with new saddle anaesthesia, or bladder or bowel disturbance; leg pain that spreads from one leg to both; new motor weakness. Other flags: known cancer, unexplained weight loss, feeling systemically unwell, thoracic pain, trauma, osteoporosis, night pain. Note: most people with back pain have some night pain; the concern is night pain with worsening symptoms. Prevalence in primary-care back pain is tiny: CES 0.04 %, traumatic fracture < 1 %. | Finucane 2020, JOSPT (A, consensus) [verified full text, tables 1, 3, 4] |
| Concussion | Consensus and tools (CRT6, SCAT6) for recognition and graduated return. | Patricios 2023, BJSM (A, consensus) [verified citation]. Dec 2026: a red-flag list for amateurs has since been read: UK Concussion Guidelines for Non-Elite (Grassroots) Sport, November 2024 update (loss of consciousness, worsening consciousness, amnesia, increasing confusion or irritability, unusual behaviour change, new neurological deficit, seizure, severe or worsening headache, repeated vomiting, severe neck pain, suspected skull fracture, previous brain surgery or a clotting disorder, blood thinners, intoxication; all mean urgent assessment, an ambulance if needed) [Sport and Recreation Alliance 2024, https://sportandrecreation.org.uk/files/uk-concussion-guidelines-for-non-elite-grassroots-sport---november-2024-update-accessible-version-061124084259.pdf, full text]. Since 19 Dec 2026 (decision C19) the result screen shows the guideline's timeline (at least 24 h without sport; training in which the head can be hit only after 14 days without symptoms; a match no earlier than day 21, the day of the knock is day 0; over 28 days see a doctor) and this warning-sign list, text only (`headKnockTimeline`, `headKnockSigns`), never a go-ahead; the planner is unchanged. The text needs a legal check before public release (V7). |
| Heart and fever | After acute myocarditis, moderate- to high-intensity exercise for 3–6 months is "not recommended". | Pelliccia 2020 ESC guidelines (A) [secondary snippet] |
| Exercise while ill | No guideline text on exercising with fever was found. The app already uses "I feel ill → rest" (READINESS §2). | *Gap*; inferred |

### 1.2 Red-flag screen (what the app asks, what it does)

The screen is shown **every time** a pain entry is created or its level rises. The answers are yes/no taps, not free text.

| # | Question (player-facing) | If yes, app action | Basis |
|---|---|---|---|
| R1 | Since this happened, have you been **unable to walk 4 steps** on it? | Referral today ("get it checked by a doctor or physio today"). No exercises for the area. | Ottawa ankle/knee (A); self-use inferred |
| R2 | (Ankle/foot) Does **pressing the bony bump** on the inside or outside of the ankle, the bone on the outer edge of the foot, or the top of the mid-foot hurt? | Referral today. | Ottawa ankle/foot (A); self-use inferred |
| R3 | (Knee) Did you hear or feel a **pop**, did it **swell within hours**, does it **lock or give way**, or can you **not bend it to a right angle**? | Referral. | Ottawa knee for the 90° item (A). Pop, swelling, locking and giving way are clinical practice (D, no source verified this session) |
| R4 | **Numbness, tingling or new weakness** in a leg or foot? | Referral. | Finucane 2020 (A) |
| R5 | (Back) **Numbness around the genitals or buttocks**, or **new problems controlling or feeling the bladder or bowel**? | **Emergency**: "Get medical help now. Call 112 or go to the emergency department." | Finucane 2020 CES high-suspicion items (A) |
| R6 | **Fever or feeling unwell**, **unexplained weight loss**, or pain that **wakes you at night and does not ease when you change position**? | Referral (doctor). | Finucane 2020 (A); wording adapted (inferred) |
| R7 | Did it start after a **hard fall, collision or knock to the head**? | Head: no exercise suggestions; follow concussion return-to-play advice from a professional. Other areas: referral if pain ≥ 4/10 (inferred). | Patricios 2023 (A); thresholds inferred |
| R8 | **Chest pain, fainting, racing heartbeat or unusual breathlessness** during exercise? | **Emergency** wording: stop exercising, seek urgent care. | Standard first-aid advice (D); ESC 2020 myocarditis rule as background (A) |
| R9 | Pain **7/10 or more**, or **clearly worse than your last entry** two entries running? | Referral. Rest that area. | Inferred; the pain-monitoring rule "not increase week to week" from Silbernagel 2007 (B) |
| R10 | (Calf/Achilles) Sudden "kick" in the calf or heel cord, **or** a calf that is swollen, warm and red without a knock? | Referral today. | Clinical practice (D, no source verified this session) |

Rules:
- **A negative screen never means "it's fine".** The app never writes "no fracture" or "probably a strain". It writes: "Nothing on this list applies, so the app can continue its normal plan. It can't tell what is wrong."
- A positive screen locks the area for routines and preventive sessions until the player confirms "a physio/doctor has checked it and I may train" (self-declared; no medical data is stored).
- Emergency items (R5, R8) are shown in full-screen copy, not a toast.

**Wording templates** (descriptive, no diagnosis):
- Referral: "Something you entered (*can't walk 4 steps*) is a reason to have a doctor or physio look at it before training this area. Football Buddy won't suggest exercises for it until then."
- Emergency: "Numbness around the buttocks or new bladder or bowel problems together with back pain need urgent medical help. Call 112 or go to an emergency department now."
- Never use: "you have", "this is a sprain/tear/tendinopathy", "treat", "heal", "rehab", "therapy", "cure".

---

## 2. Training soreness (DOMS) vs injury pain, and training with mild pain

### 2.1 Evidence

| Topic | Finding | Source, level |
|---|---|---|
| Classification | DOMS = **type 1B functional muscle disorder** (overexertion-related), with no macroscopic fibre tear. Structural injuries (types 3–4) = partial or (sub)total tears. DOMS "has to be differentiated from fatigue-induced muscle disorder". Table 3 calls it more generalised muscle pain. | Mueller-Wohlfahrt 2013, BJSM (A, consensus) [verified abstract; table wording secondary] |
| Time course | Soreness typically peaks 24–48 h after eccentric exercise. | Cheung 2003 [secondary via a citing study] |
| Avoiding it | Eccentric or novel activities "should be introduced progressively over a period of 1 or 2 weeks". | Cheung 2003, Sports Med (narrative review, D) [verified abstract quote via Ovid] |
| After a match | Fatigue, sleep quality and soreness 35–40 % worse on MD+1; DOMS still raised at 72 h. | READINESS.md [11][23] (C/A) |
| Pain-monitoring model | Achilles RCT (n = 38): continued running and jumping allowed with the model. Pain "allowed to reach level 5" on a 0–10 VAS during activity; pain after the session may reach 5 "but should have subsided by the following morning"; "Pain and stiffness … were not allowed to increase from week to week". No negative effects of continued activity were shown. Model originally by Thomeé, modified by Silbernagel. | Silbernagel 2007, AJSM (B) [verified full text] |
| Tighter threshold | Patellar tendinopathy RCT (JUMPER, n = 76): progressive loading "within the limits of acceptable pain", load progressed on the pain response with VAS 3 as the cut-off (the ≤ sign was lost in text extraction). It beat eccentric therapy on VISA-P at 24 weeks: adjusted difference 9 points (95 % CI 1–16). | Breda 2021, BJSM (B) [verified full text; effect size secondary] |
| Early movement | Strong evidence for early mobilisation after an acute ankle sprain; moderate evidence for exercise. | Doherty 2017, BJSM (A) [verified abstract] |
| Self-report of health problems | OSTRC-H2 asks about participation, training volume, performance and symptoms, scored 0–100. It is used weekly in sport research. | Clarsen 2020, BJSM (validated questionnaire) [verified citation and structure] |

### 2.2 Distinguishing table (for copy and for classifying an entry)

| Feature | Training soreness (DOMS pattern) | Possible injury pain |
|---|---|---|
| Onset | 12–48 h after a match, a hard session or a *new* exercise | During play or at a specific moment: sprint, tackle, landing, twist |
| Where | Muscle bellies, often both sides, spread out | One spot, one side; joint, tendon or bone |
| Feel | Dull ache and stiffness that eases as you warm up | Sharp or stabbing; worse with the specific movement; may limit walking |
| Course | Better each day | Not improving after 3–4 days, or worse |
| Other | — | Swelling, bruising, clicking, locking, giving way, numbness |

The two columns describe *patterns* only. The app uses them only to decide whether to show the red-flag screen and whether routines are allowed, never to tell the player what the problem is. The table is inferred from the sources above plus general clinical practice.

### 2.3 App rules for training with pain (inferred, conservative)

- **0–2/10, DOMS pattern:** normal plan. The soreness item already feeds readiness. Optional easy mobility.
- **1–3/10, focal, gradual, stable or improving, screen negative:** team training and the plan continue. App extras that load that area are swapped for a low-dose *general* strength routine for the region, only if the player picks it (see 4.4). Pain-monitoring check:
  - during the routine ≤ 3/10;
  - next morning back to the usual level;
  - not higher than last week.

  The cap is stricter than Silbernagel's 5 because there is no clinician in the loop.
- **4–6/10, or not settled by the next morning, or rising week to week:** rest that area from the app's extras. Team session at reduced personal effort (PLANNING.md R1 step 5 wording). "If it is not clearly better within a week, see a physio." Inferred.
- **≥ 7/10:** referral (R9).
- **Any focal pain still present after 14 days, or the same spot logged in 3 separate episodes within 8 weeks:** suggest a physio. Inferred.
- "Rest" in copy always means *rest that area from hard football and extras*, never bed rest. Basis: early mobilisation (Doherty 2017) and "carry on with normal activities" for back pain (NICE NG59).

---

## 3. Body regions: evidence and short routines

Read 3.x together with section 4. Because of the MDR boundary, these routines may appear only as **general strength and balance sessions for footballers**. They are chosen by the player, the same for everyone, and progress by sessions completed. They must not appear as treatment selected from a pain entry. The "when NOT to do it" lists are what the app enforces from the pain log.

MD-offset slots are **inferred**. They start from the existing rules (WEEK_PLANNING.md: strength ≥ 3 days from a match; MD−1 ≤ 15 min mobility; MD+2 off) and from the DOMS evidence: novel eccentric work causes 24–48 h soreness (Cheung 2003).

*Lengths in the app (decided 4 Dec 2026, G14):* the app times these routines as the watch runs them: 30 s rest between sets and bouts, 15 s to the next exercise or side, a strength rep about 3 s (WORKOUTS.md §5.1). The minutes in the routine headings and in the table of §3.8 are those plans' lengths over the levels.

### 3.1 Ankle (sprain recurrence)

**Evidence:**
- Neuromuscular or balance training: **moderate** evidence for preventing a recurrent sprain; bracing has **strong** evidence (Doherty 2017, A [verified abstract]).
- The guideline prefers exercise-based programmes to passive modalities and lists braces as an option for recurrence (Vuurberg 2018, A [secondary snippets of the abstract]).
- Unsupervised home programme after a sprain (Hupperets 2009, B):
  - 8 weeks, 3 sessions a week, ≤ 30 min;
  - one-leg stance with slight knee bend, 1 min per leg, progressing from floor to eyes closed to balance board;
  - recurrence 22 % vs 33 %, RR 0.63 (95 % CI 0.45–0.88), NNT 9 [secondary: PMC "Practice Changer" summary];
  - only 23 % fully compliant.

**Routine "Ankle balance", 10–15 min, 3× a week for 8 weeks, then 1–2× a week:**
1. One-leg stance, knee slightly bent: 2 × 30–60 s per leg.
2. Same with eyes closed: 2 × 30 s per leg. Progress when steady.
3. One-leg stance on a cushion or balance board: 2 × 30–60 s per leg.
4. Double-leg calf raises 2 × 15, progressing to single-leg 2 × 10 (strength item borrowed from Silbernagel's phase 1–2; inferred addition).
5. From week 4 (inferred): small one-leg hops in place, 2 × 10 per leg, only if ≤ 2/10.

**When NOT to do it:**
- any R1/R2 flag;
- swelling;
- pain > 3/10 standing on one leg;
- first days after a fresh sprain until walking is comfortable (inferred; early *mobilisation* is supported, the balance programme in Hupperets started after usual care).

**Evidence level:** B (one RCT) inside A (overview). Confidence: moderate for "fewer recurrences on average", low for adherence.

**MD fit:** low fatigue. Any day except MD; on MD−1 only items 1–3, ≤ 8 min; MD+1 fine.

### 3.2 Knee

**General prevention:** FIFA 11+ is already in the app (WarmUp.swift). 11+ alone: IRR 0.61 (Thorborg 2017, A); adult male amateur evidence is mixed (PLANNING.md §2.5). No new routine is needed; keep 2× a week.

**Patellar tendon (front-of-knee, below the kneecap) loading evidence:**
- Breda 2021 (B), progressive tendon-loading programme, daily within acceptable pain:
  - stage 1: isometric single-leg leg-press or leg-extension, 5 × 45 s at ~70 % maximal effort, 60° knee flexion;
  - stage 2: isotonic exercise on alternate days, 4 × 15 progressing to 4 × 6 heavier, wider range;
  - stage 3: plyometrics;
  - stage 4: sport-specific [verified full text].
- Heavy slow resistance (HSR) had good short- and long-term effects at 12 weeks and half a year (Kongsgaard 2009, B [verified abstract]). The exact HSR progression was **not** verified, so it is not given here.
- Isometrics are *not* clearly more pain-relieving than dynamic exercise: no difference on any outcome in a crossover RCT, n = 21 (Holden 2020, B [verified abstract]).

**Routine "Knee strength", 11–15 min, 2× a week.** General strength, not tendon rehab:
1. Wall sit at about 60° knee bend: 4 × 30–45 s (home proxy for Breda stage 1; inferred).
2. Split squat: 3 × 8–10 per leg, slow (3 s down, 3 s up; inferred).
3. Step-down from a low step: 2 × 10 per leg, knee tracking over the toes (inferred).

Progress by adding a backpack load when 3 × 10 is easy at ≤ 2/10 (inferred).

**When NOT to do it:**
- R1/R3 flags (pop, swelling, locking, giving way, cannot bend to 90°);
- pain > 3/10 in the exercise;
- pain worse the next morning.

Plyometric and sport-specific stages are **not** offered; they are rehab territory.

**Evidence level:** B for tendon loading in patients; D for this home version. Confidence: low–moderate.

**MD fit:** wall sit any day except MD and MD−1. Split squat and step-down ≥ MD−3 and ≥ MD+2, as other lower-body strength.

### 3.3 Groin / adductors

**Evidence:**
- Copenhagen adduction exercise, cluster RCT, 35 semi-professional Norwegian teams, 652 players (Harøy 2019, B [verified abstract via Europe PMC]):
  - three progression levels;
  - 3× a week in pre-season (6–8 weeks), 1× a week during a 28-week season;
  - average weekly prevalence of groin problems 13.5 % vs 21.3 %, OR 0.59 (0.40–0.86);
  - "41 % lower" in the abstract is lower *odds*.
- Week-by-week dosing [secondary: physio-clinic page; matches Dawkins 2021's description "one set of 3–15 repetitions"]:
  - wk 1: 2×/wk, 1 × 3–5 per side;
  - wk 2: 3×/wk, 1 × 3–5;
  - wk 3–4: 3×/wk, 1 × 7–10;
  - wk 5–6: 3×/wk, 1 × 12–15;
  - wk 7–8: 2×/wk, 1 × 12–15;
  - in season: 1×/wk, 1 × 12–15.
- Adherence was poor in practice: 46 % did it as recommended (Harøy 2019 implementation study, C [secondary]).

**Routine "Copenhagen", 3–5 min.** Use the dosing above.
- Side plank with the top leg supported by a partner or a bench; the bottom leg lifts to meet it and lowers slowly.
- Easiest level: support at the knee. Hardest: support at the ankle (level definitions inferred; not verified in the primary text).
- Do both sides.

**When NOT to do it:**
- pain in the groin or at the pubic bone > 3/10 during the exercise;
- a recent sudden "pull" in the groin (R-screen plus rest);
- hip locking or catching (see 3.6).

**Evidence level:** B. Confidence: moderate in semi-professionals, extrapolated to amateurs.

**MD fit:**
- Weeks 1–3 (novel eccentric): ≥ MD−3 and ≥ MD+2 only.
- Maintenance 1× a week: any day except MD and MD−1 (inferred; Harøy teams did it in season, day not verified).

### 3.4 Hamstrings

**Evidence:**
- Male amateur players, 40 teams, 579 players: Nordic hamstring exercise (NHE), 25 sessions in 13 weeks. Hamstring injury OR 0.282 (0.110–0.721); severity not reduced (van der Horst 2015, B [verified abstract]).
- 15 studies, 8459 athletes: programmes **including** the NHE, RR 0.49 (0.32–0.74); RCTs only 0.52 (0.32–0.85) (van Dyk 2019, A [verified abstract]).
- Caveat: the pooled programmes often combined the NHE with other exercises. A later reappraisal re-analysed the randomised trials and found the effect "inconclusive": RR 0.59 (95 % CI 0.27–1.29), prediction interval 0.10–3.29, only 5 of 15 studies had really randomised the NHE [Impellizzeri, McCall, van Smeden 2021, J Clin Epidemiol 140:111–124, https://doi.org/10.1016/j.jclinepi.2021.09.007, abstract only].
- Low volume (≈ 20 reps a week) gave strength and fascicle adaptations similar to high volume (≈ 70) (Cuthbert 2020, A [verified conclusion; rep numbers secondary]).
- Classic 10-week progression [secondary: JCE 2022 letter and SHARP protocol; Krommes 2017]:
  - wk 1: 1 session, 2 × 5;
  - wk 2: 2 sessions, 2 × 6;
  - wk 3: 3 sessions, 3 × 6–8;
  - wk 4: 3 sessions, 3 × 8–10;
  - wk 5–10: 3 sessions, 3 sets of 12, 10, 8;
  - maintenance: 1 session a week.

**Routine "Nordic", 4–6 min.** Low-volume version for amateurs (inferred from Cuthbert):
- Kneel, with a partner holding the ankles or the heels hooked under a sofa. Lower the body forward as slowly as possible, catch with the hands, push back up.
- wk 1: 1 × 2 × 4;
- wk 2–3: 2 × 2 × 5;
- wk 4+: 2 × 3 × 5–6;
- maintenance: 1× a week, 2–3 × 5.

**When NOT to do it:**
- current back-of-thigh pain;
- a sudden sharp pain while sprinting in the last weeks (R-screen, then referral if it persists);
- sciatic-type tingling (R4).

**Evidence level:** B (amateur RCT) + A (meta-analysis). Confidence: moderate.

**MD fit:**
- First 3 weeks: ≥ MD−3 and ≥ MD+2 (DOMS).
- Then: ≥ MD−3, and on MD+1 only if the player did not play more than 45 min (inferred).
- Rangers practice puts NHE on MD−4/MD−3 (WEEK_PLANNING.md).

### 3.5 Calf / Achilles

**Evidence:**
- Silbernagel 2007 (B), every exercise verified in Table 3. Daily, with the pain-monitoring model:
  - Phase 1: double-leg raises 3 × 10–15; single-leg raises 3 × 10; seated raises 3 × 10; eccentric raises 3 × 10, on the floor.
  - Phase 2: the same on a step edge, 3 × 15, plus quick-rebounding raises 3 × 20.
  - Phase 3: add weight, heavier 2–3× a week.
  - Phase 4 maintenance: 2–3× a week.
- Heavy slow resistance and eccentric training gave equal clinical results, with better compliance for HSR (92 % vs 78 %), at 3 sessions and 107 min a week vs 308 min a week (Beyer 2015, B [verified]).
- Alfredson 1998 is a 15-patient case series (C). Its protocol details were not verified, so they are not used.

**Routine "Calf strength", 12–21 min, 2–3× a week.** Based on Silbernagel phases 2 and 4, for players without current symptoms:
1. Single-leg calf raise on a step edge: 3 × 15 per leg.
2. Slow lowering (up on two legs, down on one): 3 × 15.
3. Seated calf raise with a backpack on the knees: 3 × 15 (soleus).
4. Quick-rebound raises: 3 × 20.

Add load in a backpack when 3 × 15 is easy (Silbernagel phase 3).

**When NOT to do it:**
- R10;
- unable to do 10 single-leg raises (Silbernagel phase-1 status);
- pain > 3/10 during;
- morning stiffness worse than last week.

**Evidence level:** B. Confidence: moderate.

**MD fit:**
- Unloaded raises: any day except MD; on MD−1 only 1–2 sets.
- Loaded version: ≥ MD−3.

### 3.6 Hip

**Evidence:** physiotherapist-led treatment for hip-related pain lacks strong evidence. The consensus recommends individualised, physio-led rehab of ≥ 3 months (Kemp 2020, A, consensus [verified citation and conclusion; recommendation text partly a fragment]).

**App:**
- No hip-specific routine.
- Hip or groin pain with clicking, locking or catching, or deep groin pain on deep bending: suggest a physio (inferred).
- General strength (Copenhagen, split squats, bridges) stays available when pain ≤ 2/10.

**Evidence level:** A (consensus that evidence is weak). Confidence in "refer rather than self-treat": moderate.

### 3.7 Lower back

**Evidence:**
- Chronic non-specific LBP, 249 RCTs: exercise vs no treatment, usual care or placebo, pain mean difference −15.2 (−18.3 to −12.2) on a 0–100 scale, moderate certainty. Against other conservative treatments the effect is small. Adverse effects mainly more back pain and muscle soreness (Hayden 2021 Cochrane, A [verified]).
- Motor-control ("core stability") exercise gives outcomes similar to other exercise (Saragiotto 2016 Cochrane, A [verified abstract]).
- NICE NG59 (A, guideline):
  - 1.2.1: self-management advice and "encouragement to continue with normal activities";
  - 1.2.2: consider group exercise (biomechanical, aerobic, mind–body), chosen by the person's needs and preferences [verified recommendations page].

**Routine "Back and trunk", 9–10 min, 2–3× a week.** No exercise type is superior, so this one is chosen for simplicity:
1. Cat–camel: 10 slow reps.
2. Glute bridge: 2 × 12.
3. Bird-dog: 2 × 8 per side.
4. Side plank from the knees or feet: 2 × 20–30 s per side.
5. Optional 10 min easy walk or cycle.

Progress the holds and reps by about 20 % every 2 weeks if ≤ 2/10. All inferred.

**When NOT to do it:**
- any of R4–R6;
- pain spreading below the knee;
- pain after a fall;
- pain > 3/10 during.

For an ordinary flare with a negative screen, copy: "Keeping moving and normal activity are recommended; this routine is optional."

**Evidence level:** A for "exercise helps chronic LBP"; D for the specific routine. Confidence: moderate.

**MD fit:** low fatigue. Any day except MD; on MD−1 only items 1–2.

### 3.8 Summary table

| Region | Routine | Minutes | Frequency | Earliest/latest slot | Level |
|---|---|---|---|---|---|
| Ankle | Balance (+ calf raises) | 10–15 | 3×/wk for 8 wk, then 1–2× | any day except MD; MD−1 short | B/A |
| Knee | FIFA 11+ (existing) + knee strength | 11–15 | 2×/wk | strength ≥ MD−3 and ≥ MD+2; wall sit not MD−1 | A (11+), B/D |
| Groin | Copenhagen | 3–5 | 2–3×/wk pre-season, 1×/wk in season | novel weeks ≥ MD−3/≥ MD+2; maintenance not MD−1 | B |
| Hamstring | Nordic (low volume) | 4–6 | 1–2×/wk | ≥ MD−3; ≥ MD+2 during first 3 wk | B/A |
| Calf/Achilles | Calf strength | 12–21 | 2–3×/wk | unloaded any day except MD; loaded ≥ MD−3 | B |
| Hip | none (refer) | — | — | — | A (weak evidence) |
| Lower back | Back and trunk | 9–10 | 2–3×/wk | any day except MD; MD−1 short | A/D |

---

## 4. Regulatory: EU MDR and GDPR

### 4.1 Settled text (fact)

**MDR, Regulation (EU) 2017/745 (OJ L 117, 5.5.2017)** [verified from the Official Journal PDF]:
- **Recital 19:** "software in its own right, when specifically intended by the manufacturer to be used for one or more of the medical purposes set out in the definition of a medical device, qualifies as a medical device, while software for general purposes, even when used in a healthcare setting, or software intended for life-style and well-being purposes is not a medical device."
- **Art. 2(1)** 'medical device', relevant purposes:
  - "diagnosis, prevention, monitoring, prediction, prognosis, treatment or alleviation of disease";
  - "diagnosis, monitoring, treatment, alleviation of, or compensation for, an injury or disability".
- **Art. 2(12)** 'intended purpose' is what the manufacturer states "on the label, in the instructions for use or in promotional or sales materials or statements" and in the clinical evaluation. App Store text, onboarding and in-app copy all count.
- **Art. 2(27)** 'making available on the market' covers supply "in the course of a commercial activity, whether in return for payment or free of charge". A free app is not exempt.
- **Annex VIII, Rule 11:**
  - "Software intended to provide information which is used to take decisions with diagnosis or therapeutic purposes is classified as class IIa", rising to IIb or III by impact;
  - "Software intended to monitor physiological processes is classified as class IIa", or IIb for vital parameters with immediate danger;
  - "All other software is classified as class I."

**MDCG 2019-11 rev.1** (June 2025; endorsed by the MDCG, not legally binding) [verified full text]:
- "software only intended for non-medical purposes … such as … wellness or fitness apps, do not qualify as MDSW."
- MDSW examples (lay users included, Note 4):
  - "MDSW that uses the data of a patient with a specific musculoskeletal pathology (e.g. X-rays, range of motion, weight, age, etc.) and is intended to alleviate pain associated with the musculoskeletal pathology by recommending personalised rehabilitation exercises to be performed."
  - "MDSW intended to assess, monitor, and manage depression … offers exercises and videos, which are individually chosen based on the patient's input to reduce depression-related symptoms."
- Decision step 4: software is not "for the benefit of individual patients" when it is intended only to "provide generic diagnostic or treatment pathways (not directed to individual patients)".
- Sub-rule 11a "is generally applicable to all MDSW (excluding those MDSW that have no medical purpose)". Rev.1 added that a device intended to prevent the risk of illness by analysing physiological parameters is class IIa.

**Manual on borderline and classification, v5 (April 2026)** [verified]:
- An STI app's "risk calculator" was **not** a medical purpose because prevention "does not rely on specific characteristics of the individual user (physiological parameters…)" but on behaviour.
- A medical calculator giving patient-specific scores **is** MDSW, Rule 11 at least IIa.

### 4.2 How this applies to Football Buddy (LI)

| Feature | Qualification (LI) | Why | Confidence |
|---|---|---|---|
| Pain log stored and shown back as the player entered it | Not MDSW on its own | Storage, communication and simple display are excluded at decision step 3 | Moderate–high |
| Red-flag screen that only says "see a professional" and withholds features | Probably not MDSW if the list is generic, shown to everyone, and the app draws no conclusion. Some risk: conditional triage can be read as "information used for diagnosis decisions" | Generic pathways are excluded at step 4; but the outcome is individual | **Low–moderate; needs review** |
| "Your ankle hurts → here are exercises to strengthen it gradually" (PO's (a)) | **Very likely MDSW, class IIa** | Near-identical to the MDCG musculoskeletal example; purpose = alleviating pain or injury; individual input; sub-rule 11a | High |
| "Your back hurt last week → back session today" (PO's (b) as worded) | Likely MDSW (prevention or alleviation driven by the individual's symptom) | Triggered by an individual's injury data, not general fitness | Moderate |
| Weekly plan offering FIFA 11+, Nordic, Copenhagen, balance and back/trunk sessions to *all* players, scheduled by fixtures and readiness | Not MDSW: fitness and wellness | Recital 19; MDCG names fitness apps; no individual pathology input | Moderate–high |
| Day plan made *lighter* or extras paused because a sore area is logged | Grey zone, likely acceptable if framed as load management of a fitness plan with no claim to treat | It adapts fitness load; it does not recommend therapy | Moderate; needs review |
| Pain trend charts with alerts ("your knee is getting worse") | Risky: "monitoring … of an injury" | Art. 2(1) second indent | Moderate |

### 4.3 Options for the PO (tradeoffs)

| Option | Gains | Costs / sacrifices |
|---|---|---|
| **A. Wellness design (recommended)**: pain log for safety referral and load management; routines are a general library the player picks, not auto-prescribed for pain | Stays outside MDR (LI); fast to ship; honest | Loses the PO's "here's your ankle routine" magic. The player must choose the routine; copy cannot promise relief |
| B. Certify as a medical device (class IIa) | Can personalise rehab to pain | Notified body, ISO 13485 QMS, clinical evaluation, post-market surveillance; months to years and a major cost; ongoing vigilance duties |
| C. Physio-in-the-loop (a physio sets the plan; the app delivers it) | Personalised, professionally owned | Partnerships; the app may still be an accessory or MDSW if it adapts the plan; needs review |

**What is optimised in A:** regulatory safety, speed, low liability. **What is sacrificed:** individual tailoring, and part of the "smart coach" feel.

### 4.4 Recommended feature design (Option A)

1. **Separate the log from the library.** The routine library ("Strength for footballers: ankle balance, Copenhagen, Nordic, calf, knee, back and trunk") is reachable from the weekly plan and suggested to everyone on the usual extras slots, without reference to pain.
2. **The pain log affects only:**
   - the red-flag screen (1.2);
   - pausing app extras and lowering the day's ceiling (decision table §5);
   - a neutral note on the library tile when the player opens it: "You marked your ankle as sore. Only do routines that stay at 3/10 or less; if it doesn't settle, a physio can give you a plan made for you."
3. **No auto-selection of a routine from a pain entry.** No sentence like "for your ankle pain". If the player opens the ankle routine themselves, the pain-monitoring guard (≤ 3/10, next morning back to usual) applies as a *stop rule*, not as progression therapy.
4. **Preventive suggestions (PO's (b))** come from the plan (season phase, fixture distance, readiness), for example "Nordic slot today: the match is 4 days away". They are never triggered by a past pain entry. A past entry may only *block* or *delay* a suggestion.
5. **Copy rules:**
   - Allowed words: "strength", "balance", "fitness", "football-specific", "prepare", "sore", "discomfort".
   - Banned words: "treat", "heal", "rehab", "therapy", "relieve pain", "recover from injury", "prevent injury" (as a promise), "diagnosis".
   - Evidence lines are phrased "In trials, teams doing X had fewer Y; that doesn't guarantee it for you."
6. **Marketing:** the same rules apply in App Store text and screenshots (Art. 2(12) includes promotional material).
7. **Disclaimers do not cure a medical intended purpose.** Classification follows the purpose stated across all materials. A "not a medical device" line next to "exercises for your knee pain" does not help (LI, consistent with MDCG's focus on intended purpose).

### 4.5 What needs a professional or regulatory review before launch

- The red-flag screen design (conditional triage) and its wording.
- The load-management rule "sore area logged → extras paused / day lighter".
- The exact copy of the routine library, onboarding and App Store listing.
- Whether any analytics or "insights" on pain trends cross into "monitoring … of an injury".
- Clinical review by a sports physiotherapist of every routine, its contraindications and the R1–R10 wording, including the translated strings (cs, de, es, fr, pl).
- Markets outside the EU were **not** researched here. Dec 2026 update (research note 18, confidence high): the US FDA published a new General Wellness policy on 6 Jan 2026 (https://www.fda.gov/regulatory-information/search-fda-guidance-documents/general-wellness-policy-low-risk-devices): values, trends and baselines may be shown and related to sleep, activity, stress and recovery; it stops being wellness when it names diseases or diagnostic thresholds, alerts with a call for clinical action, gives treatment instructions or claims "clinical grade". The UK MHRA guidance (Medical device stand-alone software including apps, v1.10g, page updated 1 Jul 2023, https://www.gov.uk/government/publications/medical-devices-software-applications-apps): heart-rate monitoring for sport and fitness is not a medical device; an electronic symptom diary usually is not, but "enhancement" of the displayed data can make it one. A newer UK reform was not checked.

### 4.6 GDPR

**Fact** [verified text via gdpr-info.eu, an unofficial mirror of the Official Journal text]:
- Art. 4(15): 'data concerning health' = "personal data related to the physical or mental health of a natural person … which reveal information about his or her health status".
- Recital 35: health data "should include all data pertaining to the health status of a data subject".
- Art. 9(1) prohibits processing "data concerning health". Art. 9(2)(a) lifts the prohibition where "the data subject has given explicit consent … for one or more specified purposes".
- Art. 35: a DPIA is required where processing is likely to be high-risk, including "processing on a large scale of special categories of data referred to in Article 9(1)".

**Interpretation (LI):**
- Pain and injury entries are health data. The existing soreness item and HRV arguably are already.
- If the developer receives or controls the data (server sync, crash logs containing entries, analytics), explicit consent is the realistic basis.
- If data never leaves the device and the developer has no access, how far the developer's GDPR duties go is **not settled**. Design as if GDPR applies anyway.

**Concrete requirements (recommended):**
1. **Separate opt-in** for the pain log. Explain: what is stored, why (safety prompts, adjusting the app's suggestions), that it stays on the phone, and how to delete it. This is the explicit-consent pattern.
2. **On-device only:**
   - never in Community or FollowGraph (Community already excludes check-ins; add pain entries explicitly);
   - never in analytics or crash payloads;
   - no free-text field. Free text invites diagnoses and third-party data.
3. **Backups:** `BackupContents` already carries wellness entries. Add pain entries only with encryption, or at least a clear warning that the export contains health data.
4. **Delete-all and export** for the pain log specifically. Withdrawing consent deletes it.
5. **Retention:** auto-delete resolved episodes after 12 months unless the player keeps them (inferred; data minimisation).
6. Run a **DPIA** if any sync or server feature is ever added (Art. 35(3)(b) "large scale").
7. **EHDS (Regulation (EU) 2025/327):** labelling obligations (Arts. 47–49) concern wellness apps that **claim interoperability with EHR systems**. Do not make that claim, and the scheme does not apply (LI). Dates of application (Dec 2026, research note 18): the EHDS applies from 26 Mar 2027; the labelling in Arts. 47–49 from 26 Mar 2029 or 2031 depending on the data category (Art. 105) [Regulation (EU) 2025/327, OJ copy https://www.sanidad.gob.es/areas/saludDigital/espacioEuropeoDS/docs/OJ_L_202500327_EN_TXT.pdf].

---

## 5. Integration logic: decision table

### 5.1 Inputs (proposed `PainEntry`, separate from `WellnessEntry`)

- `region` (ankle/foot, calf/Achilles, knee, front thigh, hamstring, groin, hip, lower back, other) and `side`.
- `nrs` 0–10: "worst pain during football or daily activity in the last 24 h".
- `onset`: sudden during play / after a knock or fall / gradual / after a new or unusual exercise.
- `since`: date.
- `redFlags`: answers to R1–R10.
- `impact`: OSTRC-style "Did this affect your training or matches this week?" (none / reduced / could not play). Descriptive only; structure from Clarsen 2020.
- `morningCheck`: next-morning NRS after a routine or a match.

Derived values:
- **trend** = compare with the previous entry for the same region and side: better (≥ 2 points lower), same, worse (≥ 2 points higher). The 2-point threshold is inferred.
- **pattern** = DOMS-like if onset ≤ 48 h after a match, hard day or new exercise **and** region is muscle **and** both sides or spread out. Otherwise focal.

Existing signals used: MD offset, readiness light, hard-day streak (PLANNING.md B2/B3).

### 5.2 Evaluation order: first match wins for the area; the day ceiling takes the lowest

| # | Condition | Action for the area | Effect on the day | Basis |
|---|---|---|---|---|
| 1 | R5 or R8 yes | **Emergency** screen | No training today | Finucane 2020 (A); first-aid (D) |
| 2 | Any other red flag (R1–R4, R6, R7 with pain ≥ 4, R9, R10) | **Referral**; area locked until "checked by a professional" | Ceiling: light. Team session: "talk to your coach/physio first" | Ottawa (A), Finucane (A); lock inferred |
| 3 | Head knock (R7 head) | No suggestions at all | Follow professional concussion advice | Patricios 2023 (A) |
| 4 | Onset sudden or impact, ≤ 72 h ago, NRS ≥ 4 | **Rest that area**; no routine; re-ask the screen in 48 h; "if not clearly better in a week → physio" | Ceiling one step down; no extras for that region | Early mobilisation, not immobilisation (Doherty 2017, A); timing inferred |
| 5 | NRS ≥ 7 | Referral (= R9) | Ceiling light | Inferred |
| 6 | NRS 4–6, or trend worse, or morningCheck above usual | Rest that area from extras; team session at reduced effort | Ceiling one step down | Pain-monitoring logic (Silbernagel 2007, B); thresholds inferred |
| 7 | Focal, NRS 1–3, trend same or better, screen negative | Training continues. Extras loading that region swap to the player's choice of the general routine. Guard: ≤ 3/10 during, back to usual next morning | No change from pain; readiness rules apply | Silbernagel 2007 and Breda 2021 (B), stricter cap inferred |
| 8 | DOMS-like pattern, NRS ≤ 4, improving | Normal; optional mobility on MD+1 | Readiness "expected after a match" rule (READINESS 3.4) | Munich (A); Thorpe 2016 (C) |
| 9 | Any focal pain ≥ 14 days, or 3 episodes in 8 weeks | Suggest a physio (non-blocking unless rows 1–6 apply) | — | Inferred |
| 10 | No pain entry, or the area pain-free | Normal plan, including preventive sessions from the library | — | WEEK_PLANNING/PLANNING rules |

### 5.3 When a preventive (library) session may be suggested

**All** of the following must hold. The session comes from the plan and is never triggered by pain (see 4.4):
- no row 1–6 active for the regions the session loads;
- if the region had an episode in the last 4 weeks: pain-free or ≤ 2/10 and improving for ≥ 7 days (inferred);
- readiness green (orange: only balance or mobility types; red: nothing, as in WEEK_PLANNING);
- hard-day streak < 2 (PLANNING R3);
- 7-day load not ≥ 1.3 × usual (existing rule);
- the MD slot allows the session type (5.4);
- weekly caps: max 2 library sessions on top of team training plus 11+. Counts and placement follow ActivitySuggester rules. Inferred.

### 5.4 Session type × MD offset (inferred; built on WEEK_PLANNING rules and DOMS timing)

| Session type | MD | MD+1 | MD+2 | MD+3 … MD−3 | MD−2 | MD−1 |
|---|---|---|---|---|---|---|
| Mobility / back mobility | — | yes | yes (≤ 10 min, optional) | yes | yes | yes ≤ 10 min |
| Balance (ankle), unloaded calf raises | — | yes | yes | yes | yes | short only (≤ 8 min) |
| Back and trunk | — | yes | yes | yes | yes | items 1–2 only |
| Copenhagen / Nordic, first 3 weeks | — | — | — | yes (≥ MD−3) | — | — |
| Copenhagen / Nordic, maintenance | — | only if < 45 min played | yes | yes | yes (low volume) | — |
| Knee strength, loaded calf | — | — | — | yes (≥ MD−3, ≥ MD+3 if played ≥ 45 min) | — | — |

### 5.5 Example outputs (player-facing, wellness wording)

- *Row 7, ankle 2/10, match in 4 days:* "Your ankle is marked as a bit sore (2/10). Training as planned. Ankle balance is in your library if you want it: stop if it goes above 3/10, and check how it feels tomorrow morning."
- *Row 4, sudden hamstring pain in yesterday's match, 5/10:* "You noted a sudden pain in the back of your thigh yesterday. The app has taken hamstring work and running extras off your plan for now. If it isn't clearly better within a week, or walking hurts, a physio should look at it."
- *Plan suggestion, no pain, MD−4:* "Nordic slot today: Sunday's match is 4 days away and your readiness is green. In trials, amateur teams doing this exercise had fewer hamstring problems; that's not a guarantee for you."

---

## 6. Gaps and what would change this

- **Primary texts not read:**
  - Kongsgaard 2009 (HSR protocol);
  - Harøy 2019 (level definitions);
  - Alfredson 1998 (protocol);
  - Hupperets 2009 (full exercise list; RR, NNT and programme came from a PMC summary);
  - Patricios 2023 (CRT6 red-flag list);
  - Kemp 2020 (full recommendations).
- **Self-applied Ottawa rules:** no validation found. If one appears, R1–R3 wording could be refined, but a negative result should still never reassure.
- **Amateur-specific trials** exist for the NHE (van der Horst) and FIFA 11+ (mixed). The Copenhagen evidence is from semi-professionals.
- **Regulatory:** the MDR verdict is LI built on MDCG guidance, which is not legally binding; only the CJEU interprets EU law (as the borderline manual itself states). If the PO wants option B or C, get an MDR regulatory consultant or notified-body pre-assessment. If a national competent authority ever qualifies a comparable fitness app with pain-gated routines as non-device, option A could be loosened.
- **Our own data:** after launch, check (on device) whether rows 6–7 are followed by worsening trends. If the guard frequently fails, lower the routine cap to 2/10.

---

## 7. References (checked in this session)

Access: **full** = full text read; **abs** = abstract read; **snip** = search snippet or secondary page only; **official** = official document read.

### Regulation and guidance
1. Regulation (EU) 2017/745 on medical devices. OJ L 117, 5.5.2017. Recital 19, Art. 2(1), 2(12), 2(27), Annex VIII Rule 11 (official; PDF via legislation.gov.uk copy of the OJ, https://www.legislation.gov.uk/eur/2017/745/pdfs/eur_20170745_adopted_en.pdf ; EUR-Lex: https://eur-lex.europa.eu/eli/reg/2017/745/oj/eng)
2. MDCG 2019-11 rev.1. Guidance on qualification and classification of software in Regulation (EU) 2017/745 – MDR and Regulation (EU) 2017/746 – IVDR. October 2019, rev.1 June 2025. https://health.ec.europa.eu/document/download/b45335c5-1679-4c71-a91c-fc7a4d37f12b_en?filename=mdcg_2019_11_en.pdf (official, full)
3. European Commission. MDCG endorsed documents and other guidance (listing page). https://health.ec.europa.eu/medical-devices-sector/new-regulations/guidance-mdcg-endorsed-documents-and-other-guidance_en (official)
4. Borderline and Classification Working Group. Manual on borderline and classification for medical devices under Regulation (EU) 2017/745 and 2017/746, Version 5, April 2026. https://health.ec.europa.eu/document/download/71a87df8-5ca1-4555-b453-b65bdf8de909_en?filename=md_borderline_manual_en.pdf (official, sections 1.1.9.1–1.1.9.2)
5. Regulation (EU) 2016/679 (GDPR), Art. 4(11), 4(15), 9(1), 9(2)(a), 35; Recital 35. Read via https://gdpr-info.eu/art-9-gdpr/ , /art-4-gdpr/ , /art-35-gdpr/ , /recitals/no-35/ (unofficial mirror of the official text)
6. Regulation (EU) 2025/327 on the European Health Data Space, Arts. 47–49 (wellness application labelling). EUR-Lex: https://eur-lex.europa.eu/legal-content/EN/TXT/HTML/?uri=CELEX%3A32025R0327 (snip)

### Red flags, pain, classification
7. Bachmann LM, Kolb E, Koller MT, Steurer J, ter Riet G. Accuracy of Ottawa ankle rules to exclude fractures of the ankle and mid-foot: systematic review. BMJ 2003;326:417. https://doi.org/10.1136/bmj.326.7386.417 (abs, snip)
8. Bachmann LM, Haberzeth S, Steurer J, ter Riet G. The accuracy of the Ottawa knee rule to rule out knee fractures: a systematic review. Ann Intern Med 2004;140(2):121–124. PMID 14734335. (abs). The DOI shown by the publisher (10.7326/0003-4819-140-5-200403020-00013) carries an issue-5 stem; not resolved.
9. Stiell IG, Greenberg GH, Wells GA, et al. Prospective validation of a decision rule for the use of radiography in acute knee injuries. JAMA 1996;275(8):611–615. https://doi.org/10.1001/jama.1996.03530320035031 (snip; criteria via WikEM https://wikem.org/wiki/Ottawa_knee_rules_calculator)
10. Ottawa ankle rule criteria: CASRAI guide https://casrai.org/guides/ottawa-ankle-rules and WikEM https://wikem.org/wiki/EBQ:Ottawa_Ankle_Rule_Study (snip, secondary)
11. Finucane LM, Downie A, Mercer C, et al. International framework for red flags for potential serious spinal pathologies. J Orthop Sports Phys Ther 2020;50(7):350–372. https://doi.org/10.2519/jospt.2020.9971 (full, via https://severnspine.nhs.uk/wp-content/uploads/2022/02/International-Framework-of-red-flags-for-potential-serious-spinal-pathologies.pdf)
12. Patricios JS, Schneider KJ, Dvorak J, et al. Consensus statement on concussion in sport: the 6th International Conference on Concussion in Sport–Amsterdam, October 2022. Br J Sports Med 2023;57:695–711. https://doi.org/10.1136/bjsports-2023-106898 (snip)
13. Pelliccia A, Sharma S, Gati S, et al. 2020 ESC Guidelines on sports cardiology and exercise in patients with cardiovascular disease. Eur Heart J 2021;42(1):17 (end page not checked). https://academic.oup.com/eurheartj/article/42/1/17/5898937 (snip; myocarditis recommendation only)
14. Mueller-Wohlfahrt HW, Haensel L, Mithoefer K, et al. Terminology and classification of muscle injuries in sport: the Munich consensus statement. Br J Sports Med 2013;47(6):342–350. https://doi.org/10.1136/bjsports-2012-091448 (abs)
15. Cheung K, Hume PA, Maxwell L. Delayed onset muscle soreness: treatment strategies and performance factors. Sports Med 2003;33(2):145–164. https://doi.org/10.2165/00007256-200333020-00005 (abs snip)
16. Silbernagel KG, Thomeé R, Eriksson BI, Karlsson J. Continued sports activity, using a pain-monitoring model, during rehabilitation in patients with Achilles tendinopathy: a randomized controlled study. Am J Sports Med 2007;35(6):897–906. https://doi.org/10.1177/0363546506298279 (full)
17. Clarsen B, Bahr R, Myklebust G, et al. Improved reporting of overuse injuries and health problems in sport: an update of the Oslo Sport Trauma Research Center questionnaires. Br J Sports Med 2020;54(7):390–396. https://doi.org/10.1136/bjsports-2019-101337 (snip)

### Region-specific
18. Doherty C, Bleakley C, Delahunt E, Holden S. Treatment and prevention of acute and recurrent ankle sprain: an overview of systematic reviews with meta-analysis. Br J Sports Med 2017;51(2):113–125. https://doi.org/10.1136/bjsports-2016-096178 (abs)
19. Vuurberg G, Hoorntje A, Wink LM, et al. Diagnosis, treatment and prevention of ankle sprains: update of an evidence-based clinical guideline. Br J Sports Med 2018;52(15):956–970. https://doi.org/10.1136/bjsports-2017-098106 (snip)
20. Hupperets MD, Verhagen EA, van Mechelen W. Effect of unsupervised home based proprioceptive training on recurrences of ankle sprain: randomised controlled trial. BMJ 2009;339:b2684. https://doi.org/10.1136/bmj.b2684 (abs snip; programme and RR via https://pmc.ncbi.nlm.nih.gov/articles/PMC3183932/)
21. Breda SJ, Oei EHG, Zwerver J, et al. Effectiveness of progressive tendon-loading exercise therapy in patients with patellar tendinopathy: a randomised clinical trial. Br J Sports Med 2021;55(9):501–509. https://doi.org/10.1136/bjsports-2020-103403 (full, https://pure.eur.nl/ws/files/53014879/Effectiveness_of_progressive_tendon_loading_exercise_therapy_in_patients_with_patellar_tendinopathy.pdf)
22. Kongsgaard M, Kovanen V, Aagaard P, et al. Corticosteroid injections, eccentric decline squat training and heavy slow resistance training in patellar tendinopathy. Scand J Med Sci Sports 2009;19(6):790–802. https://doi.org/10.1111/j.1600-0838.2009.00949.x (abs via Europe PMC)
23. Holden S, Lyng K, Graven-Nielsen T, et al. Isometric exercise and pain in patellar tendinopathy: a randomized crossover trial. J Sci Med Sport 2020;23(3):208–214. https://doi.org/10.1016/j.jsams.2019.09.015 (abs via Europe PMC)
24. Harøy J, Clarsen B, Wiger EG, et al. The Adductor Strengthening Programme prevents groin problems among male football players: a cluster-randomised controlled trial. Br J Sports Med 2019;53(3):150–157. https://doi.org/10.1136/bjsports-2017-098937 (abs via Europe PMC). Weekly dosing: physio-clinic summary https://e3rehab.com/copenhagenplanks/ (snip) and Dawkins 2021 https://onlinelibrary.wiley.com/doi/full/10.1002/tsm2.238 (snip)
25. Harøy J, Wiger EG, Bahr R, Andersen TE. Implementation of the Adductor Strengthening Programme: players primed for adoption but reluctant to maintain. Scand J Med Sci Sports 2019;29:1092–1100. https://pmc.ncbi.nlm.nih.gov/articles/PMC6851742/ (snip)
26. van der Horst N, Smits DW, Petersen J, Goedhart EA, Backx FJG. The preventive effect of the Nordic hamstring exercise on hamstring injuries in amateur soccer players: a randomized controlled trial. Am J Sports Med 2015;43(6):1316–1323. https://doi.org/10.1177/0363546515574057 (abs)
27. van Dyk N, Behan FP, Whiteley R. Including the Nordic hamstring exercise in injury prevention programmes halves the rate of hamstring injuries: a systematic review and meta-analysis of 8459 athletes. Br J Sports Med 2019;53(21):1362–1370. https://doi.org/10.1136/bjsports-2018-100045 (abs)
28. Impellizzeri FM, McCall A, van Smeden M. 2021. Why methods matter in a meta-analysis: a reappraisal showed inconclusive injury preventive effect of Nordic hamstring exercise. *J Clin Epidemiol* 140:111–124. https://doi.org/10.1016/j.jclinepi.2021.09.007 (abstract only). Replaces the earlier secondary Physio Network summary.
29. Cuthbert M, Ripley N, McMahon JJ, et al. The effect of Nordic hamstring exercise intervention volume on eccentric strength and muscle architecture adaptations: a systematic review and meta-analyses. Sports Med 2020;50(1):83–99. https://doi.org/10.1007/s40279-019-01178-7 (abs)
30. Petersen J, et al. Cluster-randomised trial of eccentric (Nordic) hamstring training in men's soccer. Am J Sports Med 2011;39(11):2296–2303 (full author list and title not checked) (protocol via secondary: SHARP protocol https://pmc.ncbi.nlm.nih.gov/articles/PMC9664273/ ; Krommes 2017 https://bmcresnotes.biomedcentral.com/articles/10.1186/s13104-017-2986-x ; J Clin Epidemiol 2022;144:206–208 letter https://www.jclinepi.com/article/S0895-4356(21)00345-0/pdf) (snip)
31. Beyer R, Kongsgaard M, Hougs Kjær B, et al. Heavy slow resistance versus eccentric training as treatment for Achilles tendinopathy: a randomized controlled trial. Am J Sports Med 2015;43(7):1704–1711. PMID 26018970 (abs snip)
32. Alfredson H, Pietilä T, Jonsson P, Lorentzon R. Heavy-load eccentric calf muscle training for the treatment of chronic Achilles tendinosis. Am J Sports Med 1998;26(3):360–366. https://doi.org/10.1177/03635465980260030301 (snip; protocol not verified, not used)
33. Kemp JL, Risberg MA, Mosler A, et al. Physiotherapist-led treatment for young to middle-aged active adults with hip-related pain: consensus recommendations from the International Hip-related Pain Research Network, Zurich 2018. Br J Sports Med 2020;54(9):504–511. https://doi.org/10.1136/bjsports-2019-101458 (snip)
34. Hayden JA, Ellis J, Ogilvie R, Malmivaara A, van Tulder MW. Exercise therapy for chronic low back pain. Cochrane Database Syst Rev 2021;9:CD009790. https://doi.org/10.1002/14651858.CD009790.pub2 (abs)
35. Saragiotto BT, Maher CG, Yamato TP, et al. Motor control exercise for chronic non-specific low-back pain. Cochrane Database Syst Rev 2016;1:CD012004. https://doi.org/10.1002/14651858.CD012004 (abs)
36. NICE. Low back pain and sciatica in over 16s: assessment and management (NG59), 2016. https://www.nice.org.uk/guidance/ng59/chapter/recommendations (official; current amendment status not checked)

Also used from the repo, already checked in earlier briefs: Thorborg 2017 and the FIFA 11+ trials (PLANNING.md §2.5); Thorpe 2016 and Silva 2018 (READINESS.md [11][23]); the WEEK_PLANNING.md MD rules and Rangers practice.
