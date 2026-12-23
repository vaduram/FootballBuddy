# After-training card: what is live

Implementation record for [NUTRITION.md](../NUTRITION.md) phases 1 and 2 (story #300), branch `feature/nutrition-card`, 30 November 2026. Reference keys [Nn], [Bn] and [Sn] point to the literature list of NUTRITION.md. **Inferred** marks a number or rule that is our design choice, not a tested threshold. Not medical or dietary advice; the card says so.

Code: `Packages/AppCore/Sources/AppCore/RecoveryNutrition.swift` (rules, inputs, food examples), `NutritionStrings.swift` + `NutritionStrings+xx.swift` (text in six languages, French "tu"), `BodyComposition.swift` and `BodyStrings.swift` (drinks during the session → sweat). iPhone: `iOSApp/NutritionViews.swift`, `iOSApp/AppModel+Nutrition.swift`; the card replaces the weigh-in card on the session summary (sessions that ended in the last 48 h), a short card on Today with "Show all", the screen "Why these amounts" (demo screen `aftertraining`), Settings → Nutrition, Details → "Drank during the session" (with body measurements on), and the Body screen's "usual loss" line. Tests: `RecoveryNutritionTests.swift`, `VegetarianExamplesTests.swift`, `NutritionWordingTests.swift`, the audit in `LocalizationAuditTests.swift`.

## 1. Open decisions of NUTRITION.md 4.5: the recommended answer, one switch each

| # | Question | Applied | Constant or setting |
|---|---|---|---|
| 1 | Body mass source | (b) Body module or a manual band in 5 kg steps | `RecoveryNutrition.manualMassAllowed` |
| 2 | Card on by default? | On; body mass only on opt-in | `NutritionSettings.enabled = true` |
| 3 | Ordinary training day | 3–6 g/kg at effort ≥ 5 and ≥ 45 min (UEFA 2021, one match a week; was ACSM 5–7 until 19 Dec 2026, C17), else 3–5 g/kg (ACSM) | `dailyCarbsPerKg`, `moderateEffort`, `moderateMinutes` |
| 4 | MD+1 6–8 g/kg for amateurs | Only after ≥ 60 minutes played and only when the next match is within 72 h (C17; ours, from note 12); else an ordinary day | `dayAfterMatchMinutes`, `RecoveryContext.matchInTwoDays`, `.matchInThreeDays` |
| 5 | Alcohol | (a) one neutral sentence, numbers only under "Why"; adults with a known birth year, after matches; player can switch it off | `alcoholOnlyAfterMatches`, `NutritionSettings.alcoholNote`, `RecoveryContext.knownAdult` |
| 6 | Caffeine | Only the sleep sentence, adults with a known birth year; no pre-match dose (phase 3) | `caffeineHoursBeforeBed`, `RecoveryContext.knownAdult` |
| 7 | Under 18 | Plate and plain foods, no per-kg values, nothing on alcohol or caffeine | `BodyComposition.isMinor` |
| 8 | Daily carbohydrate total | Only on match day, MD-1, MD+1 and double days; otherwise the next meal | `dailyTotalOnlyOnHeavyDays` |
| 9 | Food examples | Plain foods in all languages | `Food` |
| 10 | Watch | Nothing | — |
| 11 | Notification after training | None | — |
| 12 | Own loss for unweighed sessions | Yes, as a band "from your earlier weigh-ins" | `ownLossForUnweighedSessions` |
| 13 | Vegetarian examples (P7, 19 Dec 2026: "now") | One switch in Settings → Nutrition, off by default; on: no example has meat | `NutritionSettings.vegetarianExamples`, `Food.isMeat` |

## 2. Rules and their sources

| Rule | Live value | Source |
|---|---|---|
| Next session < 8 h | 1–1.2 g/kg carbohydrate per hour for ≤ 4 h (or until the session); alternative 0.8 g/kg with 0.2–0.4 g/kg protein per hour | [N1] Table 1; [N4] |
| Next session 8–24 h | Meal within 2 h: ~1 g/kg carbohydrate and 0.3–0.4 g/kg protein; before a session before 12:00 next day, breakfast with ~1 g/kg 1–2 h ahead | [N1][N2]; ~1 g/kg per meal inferred (lower end of 1–4 g/kg [N1]) |
| Next session > 24 h or unknown | Usual meals; plate share by the day (quarter/third/half, Athlete's Plate) | [N1]; [N22] |
| Day bands | Light 3–5 [N1], moderate 3–6 [N2] (one match a week; C17); match, MD-1, MD+1 (≥ 60 min and the next match within 72 h), double day 6–8 g/kg [N2] (PRO) | [N1][N2] |
| Protein | 0.3–0.4 g/kg per meal, 3–4 meals, one before bed; shown per day as 1.2–1.6 g/kg (4 meals, lower half of ACSM 1.2–2.0) | [N1][N2][N3] |
| Vegetarian examples | On: chicken breast is replaced by Greek yogurt in the meal examples (rice and yogurt, pasta and yogurt; potatoes and eggs stays), and the line "About 25 g is …" and the "Why" table name eggs, Greek yogurt (and milk) only. Breakfast, hourly and "not hungry" examples have no meat and stay. Off: exactly the examples of before. The switch changes nothing else: no gram, window or sentence, and no word about being vegetarian on the card. | UEFA expert statement [N2] (2021, author manuscript): a well-planned vegetarian diet can cover a player's needs, no performance advantage shown, protein usually enough when energy and variety are; strength gains do not differ at matched total protein (Hevia-Larraín 2021 and two reviews, abstracts only, direction only); the switch itself is a design choice (P7) |
| Protein without body mass | 20–30 g per meal, e.g. 80 g chicken breast, 4 eggs or 250 g Greek yogurt (≈ 25 g) | overlap of [N5][N2][N3]; [N23] |
| Fluids, weighed | 1.25–1.5 L per kg lost (existing `Hydration`, reused); with the next session more than a day away it adds "usual meals and drinks will do", with none known "no next session is planned yet" (BODY_COMPOSITION.md 12); always the note that drinks during the session or before the second weigh-in make the loss look smaller | [N1], [B39] |
| Fluids, own loss | Lower to upper quartile of the newest ≤ 10 weighed sessions' net loss per active hour (≥ 3 needed); drink 1.25–1.5 × that when the next session is within a day ("too little to need extra drinks" under 0.2 L), else "usual meals and drinks" with its own sentence for "more than a day away" and "no next session planned" | [N17] (intra-individual 5–7 %), [B39]; quartiles inferred |
| Fluids, typical | 0.5–1.5 L per active hour, "players usually sweat …"; invitation to weigh before and after | [N16] rounded (≈ 80 % of players, inferred) |
| Heat / cool | Felt temperature ≥ 25 °C adds "more in the heat"; < 15 °C adds "even in cool weather" | 25 °C NUTRITION.md 3.1 (app default); 15 °C inferred from [B43]. Open-Meteo does not publish the formula of `apparent_temperature` (it may include solar radiation), so the 25 °C threshold rests on an unknown calculation ([Open-Meteo docs](https://open-meteo.com/en/docs); research note 19; confidence high for the missing documentation) |
| Sodium | One sentence whenever fluids show | [N1][N5] |
| Alcohol | Neutral sentence; 1–1.5 g/kg vs 0.5 g/kg only under "Why" | [N9]–[N13], [N2] |
| Caffeine | Sleep sentence when bedtime (tonight's plan) is < 9 h after the session | [S59] (8.8 h), [N8]. Dose behind the 8.8 h: a cup of coffee (107 mg in 250 ml); the 8.8 h is a model estimate from a meta-analysis of 24 studies, abstract only, and a pre-workout drink (217.5 mg) would need ≥ 13.2 h [Gardiner et al. 2023, via research note 32 \[A21\]]. A crossover trial in 23 men: 100 mg 4, 8 or 12 h before bed changed no sleep measure; 400 mg 4 h before bed cut sleep by 50.6 min (8 and 12 h: −28.7 and −30.0 min, not significant) [Gardiner et al. 2025, Sleep 48(4):zsae230, https://doi.org/10.1093/sleep/zsae230]. The dose decides, so the rule is not wrong, but it should not suggest that every coffee late in the day harms sleep. The "Why?" line and the sleep note now say it by dose (Gardiner 2025); the 9 h rule is unchanged |
| Drinks during the session | Sweat ≈ net loss + drinks (a gain counts against the drinks), shown with the weigh-in even under 0.2 kg net loss; the drink suggestion stays on the net loss | [N17], [N1] |

Rounding (3.1 rule 9): grams per meal or hour to 5 g, per day to 25 g, litres to 0.1 L, halves up. Body mass to 5 kg. Example A (75 kg, 90-min match, training in 49 h) gives 450–600 g a day, first meal 75 g, protein 25–30 g per meal and 90–120 g a day, 0.8–2.3 L typical, 1.5–1.8 L after a 1.2 kg loss. Example B (evening training, 07:00 next day, 12 °C, bed 23:00) gives a 75 g / 25–30 g meal, a 75 g breakfast, the cool-weather range and the sleep sentence. Both are tests.

## 3. Inputs

| Input | Live rule |
|---|---|
| Body mass | Body module on: 7-day mean (≥ 3 readings) → reading within 30 days → manual band → none. Rounded to 5 kg. Never under 18. Never printed on the card ("for your approximate body mass"); `theCardNeverPrintsTheBodyMass` checks it. |
| Next session | Recorded sessions after this one, the team week (timed slots; a slot without a time counts from the day after the session started; none while a break plan pauses the team), fixtures, the manual next-match date (only without an upcoming fixture, as for the day advice: `MatchSchedule.manualMatch`). Earliest calendar day first, timed before untimed. Days count from the day the session started, so after a session that ended past midnight the day it ended is "tomorrow". |
| Today and tomorrow | "Today" is the day the session started. Match today = this session is a match or a fixture/manual match that day; MD-1 = match tomorrow; MD+1 = a recorded match yesterday with ≥ 60 minutes played and a match in two days (within 72 h of it); tomorrow MD+1 needs a match three days from today the same way; tomorrow MD-1 = match in two days; double day = 2+ sessions (recorded + planned later that day). |
| Effort | Rated effort, else the load channels' estimate per minute (heart rate × the player's effort-per-TRIMP ratio, else the usual load per minute), else effort 5 (duration decides). |
| Minutes played | Match diary, else active time. |
| Temperature | Player's noted temperature, else the looked-up felt temperature, else the air temperature. |
| Bedtime | Tonight's bedtime plan, only for a session that started that evening. |
| Age | Birth year: under 18 as `BodyComposition.isMinor`; without a birth year the card leaves out the alcohol and caffeine sentences (and their lines under "Why"), the grams stay. |

## 4. App defaults (inferred)

8 h and 24 h gaps (from [N1] and [B39]); 60 min for MD+1; effort 5 and 45 min for a moderate day; 25 °C and 15 °C; 9 h before bed; morning session = before 12:00; summary shows the card for 48 h after the session; Today shows it until midnight, after a session ending at 18:00 or later (or past midnight) until 11:00 the next day by the clock, from the recording's end (pauses included); food examples carry at most the top of the hourly range, or an "about" amount + 10 % (`exampleMarginShare`), and at most the top of the per-meal protein range, with less milk, fewer pieces or no bread for lighter players; a manual mass asks to be checked after 90 days; manual range 40–130 kg; own loss needs ≥ 3 weighed sessions of ≥ 20 min, uses the newest 10.

## 5. Food values (USDA FoodData Central, SR Legacy [N23])

| Food | FDC ID | Carbohydrate g/100 g | Protein g/100 g | Unit |
|---|---|---|---|---|
| Rice, white, long-grain, cooked | 168878 | 28.17 | 2.69 | g |
| Pasta, cooked, enriched, no salt | 169737 | 30.86 | 5.8 | g |
| Potatoes, boiled, without skin | 170440 | 20.01 | 1.71 | g |
| Bread, white | 174924 | 49.42 | 8.85 | g (40 g slice) |
| Oats, dry | 173904 | 67.7 | 13.15 | g |
| Banana, raw | 173944 | 22.84 | 1.09 | piece = 120 g |
| Milk, 2 % fat | 171267 | 4.8 | 3.3 | ml × 1.03 g |
| Chicken breast, roasted | 171477 | 0 | 31.02 | g |
| Egg, whole, raw | 171287 | 0.72 | 12.56 | piece = 50 g |
| Greek yogurt, plain, low-fat | 170903 | 3.94 | 9.95 | g |

Access: the primary nutrient of each food is from NUTRITION.md 3.5 (USDA API, 30 Nov). The second nutrient (protein of the starches, bread, banana and milk; carbohydrate of eggs and yogurt) comes from USDA SR Legacy values as several third-party mirrors republish them, because the USDA API was rate-limited when this was built; every mirror agreed. Portions are sized to the card's grams and rounded to 10 g (eggs and bananas to pieces); the totals shown are computed from the rounded portions, so they can differ from the target by a few grams.

Vegetarian set (20 Dec 2026): eggs, Greek yogurt and milk from the table above; no new food and no new value. Tofu, cooked lentils and cooked chickpeas were planned but not added: FoodData Central could not be read that day (the API answered HTTP 429 to the public `DEMO_KEY`, and the website is a client-side app with no page text), and a value from memory or a third-party site is not written. Eggs, yogurt and milk are the only protein foods with a value in the code, so the vegetarian examples repeat Greek yogurt in two meal examples. Greek yogurt carries carbohydrate of its own (3.94 g per 100 g): when rice and yogurt together would go over the card's "about" amount, the rice portion gives way (10 g steps, at most 30 g) before the yogurt does, so the example stays inside the card's protein range (`MealExamples.meal(proteinFloor:)`; 75 kg: 260 g rice and 190 g yogurt, 81 g carbohydrate and 26 g protein). The examples with chicken or eggs are the same as before this rule.

## 6. Wording and privacy

- No calories, no rating of food, no weight advice, no "must"/"ideal": `NutritionWordingTests` checks every string and rendered cards in six languages. French addresses the player with "tu" (the test bans "vous").
- Under 18: no g/kg, no body mass, no examples with grams (the "Why" screen leaves out what the grams look like), no alcohol or caffeine, weigh-ins as percentages only (`underEighteenGetsNoPerKilogramAmountsAlcoholOrCaffeine`, `underEighteenTheWhyScreenShowsNoGramAmounts`).
- The approximate body mass goes into backups only with "Include body mass in backups"; Delete all data removes it. Restoring with "Use the backup's settings" keeps the phone's mass when the backup has none (`BackupMerge.merge`). The card never goes to the community, widgets, the player card or exports; nothing leaves the device.

## 7. Not done

- Phase 3 is partly done: the match-day card (package D3a, `MatchDay.swift`, docs/research/DAY_PLANNING.md section 6) says "a meal 3–4 hours before kickoff", "drink with the meal and in the hours before" and "eat and drink what you have tried in training", with no grams and no ml/kg (NUTRITION.md has no drink number). Not done: caffeine before matches for adults (no fitting sentence in the app), grams on the card. On the watch, two optional half-time lines exist since package D3b (`HalfTimeTips.swift`, NUTRITION.md 1.9).
- Vegetarian examples: no plant protein foods yet (tofu, cooked lentils, cooked chickpeas need FoodData Central values read from the source; a food with 5 g or more carbohydrate per 100 g also needs the starch portion to give up its share). No vegan set: it would need the eggs, Greek yogurt and milk examples replaced by plant foods with read values, plant milk, and wording for them in six languages; this package does not ask or store a diet. No supplement, vitamin B12, iron or creatine text (that is medical or supplement advice, which the app does not give). Settings: `NutritionSettings.vegetarianExamples` is an optional key (older settings and backups load with it off; an older app reading a newer backup ignores it); it stays on the device and in the player's own backup, and goes to no watch, community profile or shared recording (`VegetarianExamplesTests`).
- The own-loss rate is net loss (drinks during the session are not subtracted for unweighed sessions); sweat rate is shown only for weighed sessions with drinks noted.
- Shared family scale (BODY_COMPOSITION.md decision 13) still open: an odd reading can enter the 7-day mean.
- Not tested on a device; the screenshots come from the simulator's demo data.

## 8. Putting one session back (23 December 2026)

Martin asked for "exactly what to eat to replace this training" instead of advice for the whole day. With a body mass (adults) the card now starts with this session's carbohydrate as a range and the meals that put it back; the daily bands and the protein per day moved to "Why these amounts" → "The whole day". Without a body mass the plate card stays, with a link to Settings. Under 18 nothing changed. Runs get the same card on their screen and on Today; gym sessions do not (average heart rate does not describe their fuel use). Code: `SessionRefuel.swift`, `RefuelStrings.swift`; tests: `SessionRefuelTests.swift`.

| Step | Live value | Source |
|---|---|---|
| Intensity from heart rate | % VO2max = (% HRmax − 37) / 0.65, 20–100 | Line through 63, 76, 89 and 92 % HRmax at 40, 60, 80 and 85 % VO2max (Swain 1994, PMID 8133731) |
| Intensity without heart rate | 35 + 5 × effort, at most 90 | Our choice |
| Oxygen | VO2max of the watch × body mass × intensity; 45 ml/kg/min without a VO2max between 20 and 85 | 45: our choice |
| Carbohydrate share | (RER − 0.707) / 0.293 with RER = 0.846 + 0.001 × intensity − 0.0004 × half of the minutes; 5 kcal per litre of oxygen, 4 kcal per gram | Rothschild 2022 (PMC9585001), the model's intensity and duration terms with a typical diet folded into the constant; cyclists, men |
| Range | ± 20 % with heart rate, ± 30 % without, to 5 g | Our choice |
| Meals | At most about 1 g/kg in one meal; up to 2 bananas on top; the rest later today, or for sessions ending from 19:00 at breakfast and in the morning; with the next session within 8 h in up to 3 hourly portions of at most 1.2 g/kg | 1 g/kg and 1–1.2 g/kg/h as in chapter 2; the split and 19:00 are our choice |

Checks: recreational players of 76.6 kg with a VO2max of 56.5 at 70 % come out at about 2.5 g a minute over 90 minutes; 2.17–2.72 g was measured in a simulated match (Kaviani 2020, PMC7231210). A test keeps this. A related method from heart rate was off by 15–45 % for single runs (Rothschild 2025, PMC11985602), so the card says "about" and "estimated", and one person's error can be larger than the range. Football with sprints and turns, and women, were not checked separately. The energy used inside the calculation is never shown.
