# Gym sets: what phase 1 implemented

State: 30 Nov 2026, branch `feature/gym-phase1`. GitHub #291 (sets by body part), #292 (swap), #293 (weights). Companion to [GYM.md](../GYM.md) (the research and proposal, Czech): what the code does, with which defaults, where each number comes from, and what is still inferred or missing. Phase 1 is AppCore + iPhone; the watch (phase 2), animations (#294), rep counting (#295) and the camera (#296) come later.

Evidence levels as in GYM.md: **A** meta-analysis or RCT, **B** controlled or observational study, **C** review or practice, **D** an app default (inferred). Citations [Gx] are GYM.md §8.

## 1. Code map

| File | Content |
|---|---|
| `GymCatalog.swift` | patterns, parts, variants, tools, places, `GymExerciseInfo` (one row of GYM.md §2.5), `GymCatalog.all` (76 rows: 70 + 6 arms, 22 Dec 2026), `GymDefaults` (§6.6 switches) |
| `GymGenerator.swift` | `GymSetRequest`, `GymSetPlan`, slots per part × variant, `generate`, `swap`, `swaps` (the swap list) |
| `GymPrescription.swift` | roles, doses per variant (§3.1), tempo, progression mode |
| `GymLoad.swift` | `SetRating`, `GymSetLog`, `GymLoadEngine` (RIR, Epley, next set, next session, steps, start weights, big jump) |
| `GymLog.swift` | the diary (`GymLog`, `GymSessionLog`), history per exercise, `GymSessionState` (a set in progress) |
| `GymRules.swift` | class from content, `Workout` value for `WorkoutRules.evaluate`, Nordic/Copenhagen as their own programmes, the activity-log entry (`GymEntryTag`) |
| `GymFormat.swift`, `GymStrings*.swift` | screen lines and all texts in six languages; exercise names are in `WorkoutStrings*` (full) and `GuidedStrings*` (watch, ≤ 20 characters) |
| `DemoData+Gym.swift` | three weeks of demo sessions for the screenshots |
| Small edits | `Exercise` (+44 cases), `ActivityLogEntry.gym`, `WorkoutHistory` counts, `WorkoutProgression` filter, red mornings, backup tag 31 |
| iPhone | `GymViews.swift` (builder, swap sheet, set logging, summary, history), `AppModel+Gym.swift`, the `gymLog` store key, routes and demo screens |
| Tests | `GymTests.swift`; `LocalizationAuditTests` probes `GymStrings` |

## 2. Catalogue

70 exercises: 44 new `Exercise` cases plus 26 the library already had (one enum, no second list). Each row has pattern, parts (first = primary), compound/isolation, variants, tool, fixtures (rack, bench, box, bar, dip bars, anchor, wheel), "doable without the tool", difficulty 1–3, loaded `BodyRegion`s, one-sided or not, how the work is measured, and the watch column of GYM.md §2.5. Names in en, cs, de, fr, es, pl (French uses "tu").

| Part | Exercises |
|---|---|
| Legs, strength | back squat, goblet squat, leg press, trap-bar deadlift, Romanian deadlift, single-leg RDL, hip thrust, glute bridge, rear-foot-elevated split squat, split squat, reverse and forward lunge, step-up, Nordic, lying leg curl, leg extension, Copenhagen (short lever), side-lying adduction, standing and single-leg calf raise |
| Legs, power | squat jump, countermovement jump, box jump, trap-bar jump, kettlebell swing, broad jump, split-squat jump, lateral bound, single-leg hop, pogo hops |
| Legs, isometric | wall sit, isometric squat against pins, isometric mid-thigh pull, split-squat hold, Copenhagen hold, calf-raise hold |
| Core | front and side plank, hollow hold, dead bug, bird-dog, rollout, Pallof press and hold, suitcase carry, cable woodchop, rotational throw, med-ball slam |
| Chest | barbell and dumbbell bench press, incline dumbbell press, push-up, plyometric push-up, med-ball chest pass, push-up hold, chest fly, dips |
| Back | pull-up, lat pulldown, chin-up hold, barbell row, one-arm dumbbell row, seated cable row, inverted row |
| Shoulders | overhead press, dumbbell shoulder press, push press, lateral raise, face pull, band pull-apart |

Not in phase 1 (GYM.md phase 5): the hang power clean (decision 5), the other §2.5 rows. The S8 library step names ("bench press or push-ups") stay as they are; the catalogue uses its own specific cases.

**Animation hook:** every row has `animationID = "gym." + exercise` and the iPhone draws `GymExerciseFigure(exercise:)` where the animation goes (today the part's symbol). Nothing depends on the animation branch.

**Places** (D): gym (everything), home with dumbbells (dumbbells, band, bodyweight; a chair, a step and a sofa count as bench, box and anchor), no equipment. An exercise whose tool is missing but that can be done without it (split squat) is logged in reps. A row with two equipment items (GYM.md §2.5) is available when either is there: Romanian deadlift with dumbbells; Pallof press and hold, face pull and woodchop with the band (reps counted, no weight; `GymExerciseInfo.alternateTool`). The load steps and the first weight still follow the row's first tool (a barbell Romanian deadlift at home starts from the barbell table; the player edits the weight).

## 3. Set generator (GYM.md §2.6)

Each part × variant is a list of slots; a slot takes the first exercise that fits the pattern, the slot's variant, the place, the compound/isolation choice and is not disliked or already in the set. Order inside a slot: the exercise the player did most recently (so the load engine builds on it), then the slot's preferred list, then easier first (D).

| Part × variant | Slots |
|---|---|
| Legs, strength | squat or hinge (heavy, first) · single leg · knee flexion (Nordic) · adduction (Copenhagen) · calf |
| Legs, power | vertical jump · horizontal or lateral jump · swing or loaded jump · single-leg jump · Nordic (low volume) |
| Legs, isometric | squat push · mid-thigh pull · split-squat hold · Copenhagen hold · calf hold |
| Core, strength / power / isometric | anti-extension · anti-rotation · carry · rotation / throw · woodchop · slam / plank · Pallof hold · side plank · hollow hold |
| Chest | horizontal push heavy · incline or dumbbells · dips · fly (power: plyometric push-up, chest pass; isometric: push-up hold) |
| Back | vertical pull · horizontal pull · second horizontal pull · face pull (isometric: chin-up hold; no power set) |
| Shoulders | overhead press · lateral raise · face pull · row (power: push press, slam; isometric: push-up hold) |
| Full body | squat or hinge · single leg · horizontal push · horizontal pull · vertical push or pull · core |

- "Compound" keeps the compound slots and adds a second squat/hinge and a hip-dominant lift; "isolation" keeps the Nordic and the Copenhagen (GYM.md §2.6) and adds leg extension and leg curl (D). Core ignores the choice (all compound).
- A part offers only the variants the catalogue can fill (back has no power set yet).
- Power sets keep jump contacts ≤ 80 (S3, [G9]); later jump exercises lose sets, not below 2.
- One part per set. Combining chest, back and shoulders into one upper-body set (§2.6) is left for later.

## 4. Swap list (GYM.md §2.4)

Group 1 = same pattern, another exercise; group 2 = shares the primary part, another pattern. Filters: available at the place, supports the slot's variant, not already in the set. Score: pattern +3, primary part +2, variant +2, mechanics +1, tool +1, **same family +1 (D, added so a forward lunge offers the reverse lunge first, as GYM.md's example lists)**, −1 per difficulty step above the current exercise; ties go to the less often done. "Don't suggest this exercise again" marks it disliked, replaces it in today's set with the first alternative, keeps it out of new sets and shows it greyed at the bottom of the swap list with "Suggest again".

**Pain is not an input** of the generator or the swap list (the functions have no pain parameter; a test checks the set and the list are the same with a sore knee). A sore region blocks the whole set through the rules, as for library workouts (§7).

## 5. Prescription (GYM.md §3.1)

| Role | Dose | Effort | Rest | Tempo | Source |
|---|---|---|---|---|---|
| Strength, first heavy compound lift | 4 × 4, range 4–6 | RIR 1–2 (target 1.5) | 3 min | down ~2 s, up fast | ACSM 3–5 × 3–6, 2–3 min [G22]; S1 4 × 4 RIR 1–2; value D |
| Strength, other compound | 3 × 6, range 6–10 | RIR 1–3 (2) | 2 min | as above | ACSM [G22]; range §3.6; value D |
| Strength, isolation | 3 × 8, range 6–10 | RIR 1–3 (2) | 75 s | as above | ACSM 60–90 s; value D |
| Bodyweight reps | 3 × 8, range 6–12 | RIR 1–3 | 90 s | as above | D (ACSM beginner row 8–12) |
| Nordic, Copenhagen | the library card's dose at the player's level (S4: 2 × 4 … 3 × 6, maintenance 2 × 5; S5 per side; the adduction slot is side-lying adduction 2 × 8 on level 1, the short lever on levels 2–5: 1 × 5 on level 2, 2 × 8 from level 3, since the catalogue has no long lever) | — | 75 s | lower in 3 s | WORKOUTS.md S4, S5 |
| Power, jumps | 3 × 5 (one-legged 3 × 4 per leg) | maximal intent | 90 s | high or far, land softly | [G9]; S3; rest D |
| Power, loaded | 3 × 5 | never to failure | 2.5 min | as fast as possible | ACSM [G22]; value D |
| Isometric, maximal push | 4 × 5 s | push as hard and fast as possible | 90 s | — | Lum & Barbosa 1–5 s, 30–90 s total [G23]; value D |
| Isometric, hold | 3 × 30 s | hard but good position | 75 s | — | [G23]; time D |
| Carry | 3 × 20 m per side | — | 75 s | steady | C2 |
| Volume (hidden) | 3 × 10, range 8–12 | RIR 1–3 | 90 s | down ~2 s | ACSM [G22] |

## 6. Weights and autoregulation (GYM.md §3.2–3.6)

**Rating → reps in reserve:** easy 4, right 2, hard 0.5, and 0 when reps were missed. No rating: full count = right, fewer = hard (§3.2, D). A set with 0 reps is a **missed set** whatever the button: it counts as hard, gives no estimate, and the next set is 15 % lighter (the −15 % set cap), rounded down to the equipment increment and at least one increment lighter (D). **Estimate (e1RM):** Epley with reps + RIR, `w × (1 + (r + RIR)/30)`; shown only as a range (RIR ± 1 rep, since RIR guesses are off by about one rep [G27]) and labelled "not a tested max". The range on the summary and history screens is that of the set the estimate comes from.

**Next set, same session:** `w = e1RM / (1 + (target reps + target RIR)/30)`, rounded **down** to the equipment increment, then at most +20 % / −15 % against the last set (§3.5). Two additions (D): "easy" always moves up at least one increment (with rounding down, a light weight would otherwise never move); "right" with the full count keeps the weight.

**First session of an exercise (calibration, §3.4):** the light start weight, target RIR 3 (§3.8), no +20 % cap ("big jumps only in calibration"), "hard" takes at least 10 % off, "right" means this is the working weight. The optional "Do you know a weight you can do N times?" question is not built; typing the weight does the same.

**A typed weight wins:** a set whose weight differs from the suggestion is the player's choice; the next set and the next session are worked out from it and the sets after it, never from earlier ones. A typed weight more than 30 % above the best so far shows one line about safety pins; nothing is refused.

**Next session:** weighted exercises build on the last session that had a weight: the same exercise done with the body's weight at another place (split squats at home) is skipped, and the first weighted session is still the calibration (D). e1RM = the best estimate of last session's deciding sets with r + RIR ≤ 12 [G32]; × 0.9 after 14 days or more without the exercise (`WorkoutProgression.restartGapDays`). Then (§3.6, inside ACSM's 2–10 % [G22]):
- every set at the top of the range and none hard → at least one equipment step up;
- at most +10 % (compound) / +5 % (isolation) above last session's working weight, but always at least one increment allowed;
- two sessions in a row with more than half the sets hard, or below the range → 5 % lighter; never more than 10 % below last time unless restarting.

Bodyweight reps: +1 rep when every set reached the target and none was hard (up to the range top); −1 after a hard session. Holds: +5 s the same way, between 15 and 45 s. Loaded power and carries: the weight of last session's last set (from the last typed weight on), one increment up after "easy", one down after "hard", the same after "right"; 10 % lighter after 14 days or more. Jumps, maximal pushes and the card doses stay fixed.

**Martin's example** (GYM.md §3.5) is `GymTests.martinsSeventyKilosWorkLikeTheResearchExample`: suggested 50 kg, he does 70 kg × 5 "right" → e1RM 86.3 kg, next set 70 kg ("hard" with 3 reps → 60 kg, "easy" → 72.5 kg); next session 4 × 4 at RIR 1.5 → 72.9 → **72.5 kg**.

**Equipment steps and start weights (D, §3.4 and §3.6):**

| Tool | Increment (rounding) | Step up between sessions | Start | Lightest |
|---|---|---|---|---|
| Barbell, trap bar | 2.5 kg | legs 5 kg for the first 4 weeks of the exercise, then 2.5; upper body 2.5 | 20 kg (empty bar) | 20 kg |
| Dumbbells (per hand) | 2 kg | 2 kg | legs and core 6 kg, upper body 4 kg | 2 kg |
| Kettlebell | 4 kg | 4 kg | 12 kg | 8 kg |
| Machine, cable | 2.5 kg | 2.5 kg | 5 kg | 2.5 kg |
| Medicine ball | 1 kg | 1 kg | 3 kg (D, not in GYM.md) | 1 kg |

Kilograms only (decision 9). The player's own gym (dumbbell list, plates) is phase 5.

## 7. Rules and the log (GYM.md §1.3, §6.3)

The class comes from the content; the set is then a `Workout` value (id of its template, everything else from content) through the unchanged `WorkoutRules.evaluate`: match calendar, readiness, sleep, sore legs, rest-day call, fatigue, hard-day streak, weekly load, weekly caps, new eccentric work, the same thing twice, sore regions.

| Content | Class | Category (weekly cap) | Template | Before / after match | Team day | Effort target (D) |
|---|---|---|---|---|---|---|
| Squat, hinge, single leg, Nordic, jumps or full body as strength/power; jumps the majority | hard | plyometrics | S3 | MD-3 / MD+3 | after team | 5–7 |
| … otherwise | hard | lower strength | S1 | MD-3 / MD+3 | after team or ≥ 3 h (6 h better) | 7–8 |
| Leg isometrics only | low leg: light legs (decision 2, decided 4 Dec 2026) | body area | B2 | MD-2 / MD+2 | yes | 5–7 |
| Calves, groin, leg extension only | low leg | body area | B2 | MD-2 / MD+2 | yes | 4–6 |
| Chest, back, shoulders | low leg | upper body | S8 | MD-2 / MD+1 | yes | 6–7 |
| Core only | low leg | core (2 a week) | C2 | MD-2 / MD+1 | yes | 4–6 |

- Hard leg sets are "new eccentric work" like S1: the first two need ≥ 4 days to the match; their exposures count library S1/S3 sessions and custom sets together.
- A Nordic or Copenhagen inside the set is also checked as its own programme (build-up windows, its weekly cap, already done today); when that is what blocks, the screen names it ("Nordic hamstring: …") so the player can swap it.
- Regions = all exercises' regions. Upper-body exercises load `other` (no shoulder region, decision 6).
- **Logged:** Finish asks minutes (prefilled from the start to the last set, 5–180) and effort (opened on the estimate, IMPLEMENTED_LOAD.md §10) and writes one `ActivityLogEntry` dated at the last set, with the class's activity kind (`gymStrength` for hard legs, `gymUpperCore` otherwise) and a `GymEntryTag` (template, class, category, programmes inside, diary id, body part). Class, category and programmes come only from the exercises with at least one set: a skipped Nordic is no Nordic session. It counts in session load (effort × minutes), residual fatigue, hard days, the week plan, weekly caps (`WorkoutHistory` reads the tag), progression exposures and the red-morning check. The Nordic/Copenhagen inside count toward their own cap and build-up/maintenance phase (decision 11). The whole set's effort is no gate for their progression: a set done counts as in target (`WorkoutProgression.progress`).
- **Upper-body parts on one day:** a set is one part in phase 1, so a gym set of chest does not make back or shoulders "already done" the same day (another set of the same part does; so do the library S8 and entries logged before the part was kept). The weekly cap of upper-body sessions (S8: 2 with T ≤ 1, else 1) counts days: several parts on one day are one session, and another part on a day that has one joins it (decision 13, decided 4 Dec 2026; `WorkoutHistory.upperBodyDaysBefore`).
- The diary (`GymLog`) is its own store key (`gymLog`) and backup section (tag 31); it stays on the phone and in backups. Nothing leaves the device. A restore keeps every gym set of a day in the activity log (the merge key includes the diary session id).

## 8. Decisions for Martin (GYM.md §6.6): defaults used

| # | Question | Default in phase 1 | Where |
|---|---|---|---|
| 1 | Animation style | own figure (recommended); phase 1 only leaves `animationID` and `GymExerciseFigure` | — |
| 2 | Leg isometrics near a match | **decided 4 Dec 2026 (G2):** light legs, MD-2 / MD+2 (evaluated as B2); every other leg set MD-3 / MD+3; a Copenhagen hold inside keeps its own window | `GymDefaults.isometricLegsAsLowLeg = true` |
| 3 | Volume variant | hidden (recommended) | `GymDefaults.showsHypertrophy = false` |
| 4 | Rating | three buttons, reps always logged, no "how many more?" question | `GymDefaults.asksRepsLeftAfterEasy = false` |
| 5 | Olympic lifts | not offered (recommended); none in the catalogue | `GymDefaults.offersOlympicLifts = false` |
| 6 | Shoulder region | not added; upper body loads `other` | catalogue rows |
| 7 | Limits for custom sets | advice only, as in the library: Start stays open (sore areas, pain and illness always block; Martin, 23 Dec 2026) | `GymDefaults.customSetsFollowLimits = false` |
| 8 | Pain and swap | the swap list never uses pain (recommended, MDR) | no pain input in `GymGenerator` |
| 9 | Units | kg only | `GymStrings.kg` |
| 10 | Recording sets for rep counting | not built (phase 4) | — |
| 11 | Nordic/Copenhagen inside a set count toward their limits | yes (GYM.md default) | `GymDefaults.programmesCountInsideSets = true` |
| 12 | Open-data images | none used | — |
| 13 | Weekly limit for upper-body parts | **decided 4 Dec 2026 (G15):** the S8 cap counts days; parts on one day are one session | `WorkoutRules.used`, `WorkoutHistory.upperBodyDaysBefore` |
| 14 | Weight stepper for VoiceOver and Voice Control | **decided 4 Dec 2026 (G19):** two buttons "Lighter" / "Heavier", each with the weight as its value; the weight reads "Working weight" | `GymViews.swift` (`weight`, `stepButton`) |

## 9. iPhone

"Add a training" has a **Gym sessions** section: *Build a session* and *Gym history*.
- **Builder:** body part (6 chips) → type (strength / power / isometric) → compound / isolation / both → place. Below: the set's class and match window, today's verdict (or the reason and the nearest day), minutes, jump contacts, then the exercises with sets × reps × suggested kg, how to do them, a Swap button (swipe to remove), Start, and the safety line (pins or a spotter, never to failure on the big lifts).
- **Swap sheet:** same movement, same body part, disliked; "Don't suggest this exercise again" (the set on screen gets the list's first alternative). A swap keeps the slot: a compound lift back in the main-lift slot gets the main dose (4 × 4) again.
- **During the set:** one step at a time, in the set's order (Martin, 22.12.: no list to jump between exercises). A bar per exercise shows the progress; the card shows exercise n of N, the exercise, set n of N, the dose and "Want to see the right technique?", which opens the drawing in place for the exercises that have one. Below: the suggested weight large with − / + by the equipment increment (for VoiceOver and Voice Control the buttons "Lighter" / "Heavier", G19), why it is that weight, the big-jump line, reps or seconds, three buttons Easy / Right / Hard (logging the set with its time), the sets so far with undo. A logged set starts the rest: a ring counting down (one haptic tap at zero), then "Next" with the next set or exercise, its dose and its technique row, Continue, and Undo (which goes back to that exercise). After the last set: "All sets done" and Finish → minutes and effort → summary, and Discard (with a confirmation). The session in progress is stored on the phone after every change (store key `gymSession`, not in backups), so a closed or killed app opens it again; Start reopens it until it is finished or discarded.
- **Summary:** each exercise's sets, the estimate range, next time. **History:** exercises (last weight) and sessions; per exercise a chart of working weight with the estimate band and every session's sets.

Demo screens (CI screenshots): `gym`, `gymswap`, `gymsession`, `gymsummary`, `gymhistory`.

## 10. What is inferred, open or not done

- Every single value picked inside a research range (doses, rests, caps, steps, start weights, the RIR mapping) is D; GYM.md §7 lists why the research could not pin them down.
- "Easy always moves up", "right keeps the weight", the family bonus in the swap score, calibration at RIR 3, and "hard session = more than half the sets hard" are mine (D).
- GYM.md's "first two weeks at RIR 3" is applied only to the first session of each exercise: the app has no beginner setting, and applying it for two weeks would contradict the research's own worked example (70 kg → 72.5 kg).
- Leg isometrics are light legs (decision 2, 4 Dec 2026); a set that mixes them with other leg work stays hard. Sets logged before keep the class they were logged with.
- Not built: animations, supersets, the player's own gym (dumbbells, plates), a deload rule for custom sets (the library's 4th-week deload is not applied to them), a beginner flag, lb.
- Checked only by tests and simulator screenshots; never used in a real gym.

## Dec 2026 additions (package B6)

- **Jump first:** `GymGenerator.generate(..., jumpFirst:)` puts one jump (CMJ, squat jump or box jump) before the main lift of a leg-strength set; `AppModel.gymPlan` passes it while `StrengthBlock` is active. Slot `-1`, so the slot numbers of the rest are unchanged. Hypertrophy, isometric and other parts are untouched.
- **Gap to conditioning:** 3 h hard minimum in the text, 6 h recommended; no hour check in code.
- **Nordic limit:** a gym set with Nordic counts against the same weekly limit as the card and the 11+ (`planner.elevenPlusDays`).

## Several parts, the time, arms (22 Dec 2026, Martin's request)

- **Arms** (`GymPart.arms`, upper body): 6 new rows. Two compound lifts led by the arms, underhand chin-up (`underhandChinUp`, back + arms; the library's `chinUp` stays the S8 step "chin-ups or lat pulldown") and close-grip push-up (chest + arms), then dumbbell biceps curl, hammer curl, triceps pushdown (cable, or band at home) and overhead triceps extension. Arms slots: chin-up (main), close-grip push-up, a curl, a triceps extension; "compound" adds dips, "isolation" a hammer curl and an overhead extension. No power variant; isometric = chin-up hold + push-up hold. No drawings yet.
- **Several parts:** the part chips toggle (at least one stays; full body stands alone). `GymSetRequest.part` stays the first part, `moreParts` holds the rest, so older diaries decode unchanged. Each part gets its own single-part set (later parts skip exercises already taken, and their main lift becomes a secondary one, so only one exercise has the long main-lift rests). Variants offered = the ones every chosen part can fill. A set for several parts has no leading jump (C13 applies to a set for the legs alone).
- **Time** ("How much time do you have?": no limit, 20, 30, 45, 60, 90 min; `GymSetRequest.minutes`, estimated with `GymRules.estimatedMinutes`, whose warm-up now follows all chosen parts):
  - One part: the set is trimmed from the end until it fits; the main lift stays, and at least one exercise does.
  - Several parts, enough time: the parts' exercises are taken in turn (first of each, then second of each…) while the time allows, and stay grouped by part. "Enough" = every part gets two exercises (or all it has).
  - Several parts, less time (strength or volume, not "isolation only"): **combined set**. Compound lifts are picked to cover every chosen part. A lift's own parts count double, the parts it also works count once, and ties go to the parts' own order. One lift per family. A part no compound reaches gets its own first exercise. The time left then goes to the parts' own exercises in turn. The builder says "In 40 min: compound exercises that cover every part you picked" (or "Each part gets its own exercises").
  - **Also works:** `GymCatalog.alsoWorks` lists the other parts a compound works: presses → shoulders + triceps, pulls and rows → biceps (rows also rear shoulders), squats and hinges → trunk, deadlift and swing → back, the carry → grip. The builder notes the parts outside the chosen ones ("Also works: back"). Nothing else reads the table: classification, swaps and candidates use `parts` as before.
- **Sources:** Iversen et al. 2021, *Sports Med* 51(10):2079 ([PMC8449772](https://pmc.ncbi.nlm.nih.gov/articles/PMC8449772/)): multi-joint exercises first; about 4 weekly sets per muscle at 6–15 RM keep strength and size gains coming; supersets roughly halve the time. Youdas et al. 2010, *J Strength Cond Res* 24(12):3404 ([PubMed 21068680](https://pubmed.ncbi.nlm.nih.gov/21068680/)): the chin-up works the biceps more than the pull-up. Rodríguez-Ridao et al. 2020, *IJERPH* 17(19):7339 ([PMC7579505](https://pmc.ncbi.nlm.nih.gov/articles/PMC7579505/)): the bench press works the pectoralis, the front deltoid and the triceps. The rest of the "also works" table and the time rule ("two per part") are the design's own choices (evidence D).
- **Not done:** supersets (pairs of non-competing exercises with a shared rest; Iversen: about half the time). The step-by-step session would need to alternate between two exercises.

## On the watch (23 Dec 2026, Martin's request)

**Not verified: nothing here has run on a real watch or iPhone.** Only AppCore (unit tests) and the macOS CI build and screenshots checked it.

- **Start.** Starting a session on the iPhone (`startGymSession`) queues it for the watch (`GymWatchMessage.live` through `transferUserInfo`) and wakes the watch app with HealthKit `startWatchApp`, as "Start on watch" does for the library workouts; the outcome line (opened / not reached) is the same `StartOnWatchButton`. A gym launch carries the weights activity type (`traditionalStrengthTraining`), a guided library workout `functionalStrengthTraining`, so the watch tells them apart in `handle(_:)`. Without a paired watch with the app nothing happens and the phone session goes on alone. Settings → Apple Watch → "Open the gym session on the watch" (`AppSettings.openGymOnWatch`, default on; Martin, 22 Dec 2026) turns this off: no `startWatchApp` and no live pushes for a session started on the iPhone. Today's set is still sent ahead, so it can be started on the watch; the "Start on watch" button of an outcome line still works.
- **The watch screen** (`WatchApp/GymWatch*.swift`), one set at a time: exercise (short name), set n of N, the target ("× 4", "30 s"), the weight with the Digital Crown in the catalogue's steps (`GymLoadEngine.steps`, kg only, big-jump warning as on the phone). Start, then Done, then the reps and how it felt (Lehké / Akorát / Těžké in the app's language). After the set the rest: a ring with the time left, the next exercise with its dose, a haptic at zero, Continue, Undo. After the last set: Finish, the effort question (the watch's `EffortPicker`, opened on the estimate from the target and the sets' ratings; Skip saves that estimate, flagged, IMPLEMENTED_LOAD.md §10), saved. HealthKit workout: `traditionalStrengthTraining`, indoor, heart rate in the header.
- **Counting (beta).** The watch counts a set only when `GymWatchRules.countProfile` says so: the set is measured in reps, `RepCountingCatalog` rates the exercise countable and its movement class is in `RepCountingCatalog.validated` (passed the synthetic benchmark). In the gym catalogue that is: split squat, rear-foot split squat (`lowerBodyDown`), step-up (`lowerBodyUp`), overhead press (`armsUp`), countermovement jump, squat jump, broad jump, lateral bound, single-leg hop (`jump`). Everything else, including the barbell squat, bench press, rows, calf raises, pogo hops, Pallof press and rollout, takes its reps from the Crown (prefilled with the target). A counted set shows the live count "of N" with the "Estimate" tag and one `.success` haptic when the target is reached (once). After Done the counted number comes up and the Crown corrects it before the rating; the correction feeds the same trust rule as the guided workouts (`RepCountTrust`: counting turns itself off for an exercise missed by 2 or more in 3 of the last 5 sets). **No accuracy claim:** the benchmark is synthetic and a floor, not a validation on real recordings (GYM.md §4.7). With "Help improve rep counting" on, the counted sets' motion goes to the phone in one file after the session, as for guided workouts (batch workout name "gym").
- **One-sided sets (D).** The counter counts both sides together (target = reps × 2), as the guided workouts do. The diary keeps reps per side as on the phone: the total divided by two, rounded down (the weaker side decides what was done). My choice.
- **Results back, no duplicates.** The session state is the phone's `GymSessionState`, now with a `revision` (counted on every set logged or taken back). Whichever side logs a set sends the whole state; the receiver keeps the copy with the higher revision, then the one with more sets, then the one with the later last set (`GymSessionState.merged`). Both sides pick the same copy, and no set is merged in twice. Two sets logged on both screens at the same moment keep only one (accepted; a per-set merge would need set ids). A taken-back set stays taken back (higher revision). Finishing sends `.finished` with minutes and effort; the receiver ends its copy too. The diary and the activity log get the session once, keyed by its id (`keepGymSession`, `GymLog.add`); if the phone finished first, the watch's later result is ignored.
- **Watch alone.** The phone sends today's set ahead (`.ahead`, when the builder opens or the set changes, only when it changed). The watch shows a tile "Gym sessions" on its start screen (the phone's running session or today's set). Starting today's set there keeps the id it was sent with, sends the first state to the phone (which adopts it as its running session) and the result when finished, queued until the phone is near. The weights come with the set: the phone sends the first-set suggestion from the diary per exercise, the calibration flag and the best weight; later sets follow from the last set (`GymLoadEngine.nextSet`) on the watch itself. A set sent ahead is valid for 12 hours (D).
- **Discard.** The phone's Discard closes the session and discards the workout on the watch. The watch's End > Discard only leaves: the phone keeps its sets and is told that the watch left.
- **Privacy.** Nothing new leaves the device: sets, weights and ratings travel only between the paired iPhone and watch over WatchConnectivity.
- **Simplified, not built.** Live sync is state per set (above), not a per-set merge; the phone's view does not follow a set while it is going on the watch, only after it is logged. Timed sets have no countdown on the watch (the Crown sets the seconds). A killed watch app resumes its session from the stored state and reattaches to the HealthKit session (`recover`); untested.
