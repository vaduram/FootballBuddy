# Health and safety cards

Decisions C14, C17, C19 and P27 (docs/ROZHODNUTI.md). The code is `AppCore/IllnessReturn.swift`, `SafetyCards.swift`,
`SafetyStrings.swift` (generated, all six languages) and `iOSApp/SafetyViews.swift`.

**Before a public release a lawyer and a doctor should read every text in this file** (decision V7, the lawyer review, is
postponed, so this sentence stands in for it). The cards are general information from public sources. They do not diagnose,
treat or say that anyone can play or train, and the notes behind them say the research did not check the wording against the
Czech or European resuscitation guidelines.

## Limits (all parts)

- No diagnosis, no treatment, never "you can play" or "you can train". No doses, no illness or injury prediction.
- **Nothing reads the pain log**, and no card is offered because of an entry in it. `SafetyCardsTests` greps the pain code for the
  card and illness types, and the safety code for `PainLog`. Every card is opened by the player from the library or a link.
- Every statement has its source and its limit (abstract only and so on) under "Why?". Where the app adds a precaution of its own,
  the line says so.
- Every card ends with: "This is general information, not a medical opinion. If you are unsure, ask a doctor."
- Nothing new leaves the device. A link opens only when the player taps it. The analysis version stays at 15: only optional fields
  were added and no stored value changed its definition.

## 1. Illness in two levels and a test session (C19)

Before: "I feel ill" was one switch. The day turned red with "rest", stayed out of the baseline and the next day the usual plan came back.

Now: with the switch on the check-in asks for the level.

- Only a cold: Blocked or runny nose, sneezing, sore throat.
- Whole-body symptoms: Fever, chills, muscle aches, shortness of breath, pressure on the chest, a pounding heart at rest or a strong cough.

Both levels stay a rest day (the "cold" level relaxes nothing; it only changes the text). Whole-body symptoms add: "Whole-body symptoms: no training. With fever, chest symptoms or a pounding heart, see a doctor."

After the switch is off the app offers a test session (`IllnessReturn`). The offer starts the day after the last ill day and lapses
14 days later (our own choice, not from the source). The planner (`DayPlanner.advise`, `PhoneDay.restCeiling`, the week plan and
`WorkoutPlanner`) offers at most a light day, no match load and no hard session, until the session is done or declined.

- Offer: "Test session after your illness". The consensus suggests a first session at 60–70 % of your usual intensity, with a check on how you feel after 10–20 minutes and again after 24 hours. Until then the plan stays light. You can skip it.
- Check after 10-20 minutes: "Did you notice strong tiredness, shortness of breath, chest pain or pressure, dizziness, a pounding heart, muscle or joint pain, a harder effort than usual for the same work, or just not feeling well?"
- Check after 24 hours: "Look at the same list again, and at very dark urine."
- A check that names symptoms: "Stop for today. With fever, chest symptoms or a pounding heart, see a doctor. If you are unsure, ask a doctor." The day rests and the test is offered again later.
- Planner reason: "After an illness the first session is a test session at 60–70 % of your usual intensity. Until it is done or skipped, no match load and no hard session is suggested."

Why line: "Why: the IOC consensus statement on acute respiratory illness in athletes (Schwellnus et al., 2022, Br J Sports Med 56:1066–1088, doi:10.1136/bjsports-2022-105759) separates a light infection of the upper airways from whole-body symptoms, lists the symptoms above and suggests a first test session at 60–70 % of the usual intensity, with a check after 10–20 minutes and again after 24 hours. It is expert consensus: the content is well supported, the procedure itself has not been validated. The 14 days after which an unanswered offer lapses are our own choice."

Source: Schwellnus et al. 2022, Br J Sports Med 56:1066-1088, https://doi.org/10.1136/bjsports-2022-105759 (IOC consensus statement;
expert consensus, content certainty high, validation low). The neck check of the statement is deliberately not mentioned.

## 2. AED question and the "Collapse on the pitch" card (C19)

Before: no AED question.

Now: in the pitch editor (saved and new pitches) and in the pitch list: "Do you know where the nearest AED is at this pitch?", a free note stored with the pitch on the
device (`PitchCalibration.aedAnswer`, `aedNote`, kept by backup and by pitch merge, not sent to the watch), and "Check that it is reachable in the evening and at the weekend."
No AED map and no OpenStreetMap data. In Czech only a link to https://www.zachrankaapp.cz/aed; other languages get the sentence without a link.

Card "Collapse on the pitch": What to do when someone collapses and does not respond.
- Call the emergency number: 112.
- Start chest compressions.
- Ask someone to bring an AED.
- Gasping breaths and open eyes do not rule out a cardiac arrest.

A button dials 112 (and 155 first in Czech). Links: the match-day card, the pitch screen, the pitch list, the library.
The steps do not give compression depth or rate: the notes do not have them.

Why lines:
- FIFA Sudden Death Registry, 617 cases of sudden death or cardiac arrest in football (2014–2018, 95 % amateurs): with immediate CPR survival was 35 % when lay people did it, 50 % with trained staff and 85 % with trained staff and an AED; when CPR was delayed, one player survived (Egger et al., 2022, Br J Sports Med 56(2):80, doi:10.1136/bjsports-2020-102368; abstract and journal summary only).
- A meta-analysis of 28 studies linked a witness, CPR by a bystander and an AED used by a bystander with 2, 3 and 5 times higher survival (Eur Heart J, 2022, doi:10.1093/eurheartj/ehac586; excerpt only; observational).
- A video analysis of 48 cardiac arrests during sport found open eyes with a fixed gaze and breathing movements or gasping breaths in everyone in whom this could be seen, which can be mistaken for normal breathing (Ungaro et al., 2025, Br J Sports Med 60(1), doi:10.1136/bjsports-2025-110275; full text).
- The steps are a short summary of what these studies describe, not a first-aid course. The research did not compare the wording with the Czech or European resuscitation guidelines.

Card "Heart and sport after 35" (Warning signs, what the guidelines say about starting hard exercise, and what a watch cannot do.)
- Warning signs: Chest pain or pressure, fainting, a pounding heart or unusual shortness of breath when you exercise are reasons to stop and see a doctor.
- After 35: The 2020 ESC guidelines on sports cardiology say that people over 35 who are regularly active and at low or moderate risk need no restriction. People who are inactive or at higher risk and want to start high-intensity exercise should be examined first.
- Your watch: A watch is not a detector of heart events. Apple writes: "Apple Watch cannot detect heart attacks". Its irregular-rhythm notification works only when you are at rest, from age 22, and does not catch every case.

Why lines:
- FIFA Sudden Death Registry (617 cases, 2014–2018): in players over 35 the main cause was coronary artery disease (76 %) (Egger et al., 2022, doi:10.1136/bjsports-2020-102368; abstract only).
- In sports-related cardiac arrest in middle age, 36 % had typical symptoms in the week before (Marijon et al., 2015, Circulation; excerpt only).
- ESC guidelines on sports cardiology (Pelliccia et al., 2021, Eur Heart J 42(1):17–96, doi:10.1093/eurheartj/ehaa605; full text, read from a mirror): over 35, regularly active people at low or moderate risk need no restriction; symptoms that appear with exercise should lead to a new assessment.
- Apple Support: "Apple Watch cannot detect heart attacks" (support.apple.com/en-us/120276). Irregular-rhythm notification, 419,297 people, positive predictive value 0.84, not athletes and not during exercise (Perez et al., 2019, N Engl J Med, doi:10.1056/NEJMoa1901183; full text).
- The advice to stop at a warning sign is the app's own precaution; the guideline names the new assessment.

## 3. Over-drinking notice (C17)

Before: the weighing card had a loss message and a "> 2 %" note.

Now: when the weight after is at least 0.3 kg above the weight before (same scale; `Hydration.overDrinkingGainKg`), the card shows
"During the session you drank more than you sweated. You do not need to drink that much." with a "Why?" line that says the threshold is
an estimate (UEFA; Hew-Butler 2015 cited second-hand). The "> 2 %" note now also says UEFA advises avoiding a loss of more than 2-3 %.
Left out on purpose: "in team sports mainly in heat", because the notes give no source for it.

## 4. Card "Recovery: what really works" (C14)

Before: no recovery card; the foam roller exercises were in the catalogue but in no set.

Now: one card, linked from the post-match screen and the gym summary.

- Sleep, food and time first: Sleep, food, drink and the time between sessions come first. They cost nothing.
- Nothing reliably speeds up performance: Performance comes back with time (48–72 hours), sleep, food and drink. No method has been shown to bring it back faster reliably.
- For soreness and the feeling of fatigue: Massage, compression and water immersion helped. Stretching did not. This is about how you feel, not about faster recovery.
- Ice water and strength: Cold-water immersion used regularly right after strength training slowed strength gains. If you want strength, skip ice water right after the gym. (also shown on the gym summary: "If you want strength, skip ice water right after the gym.")
- Foam roller: A foam roller widened the range of movement about as much as stretching and did not reduce strength before exercise; after exercise muscle soreness was slightly lower. It is about the feeling, not about prevention or faster recovery.

Why lines:
- After a match, hamstring strength and performance can still be lower after 72 hours (Silva et al., 2018, doi:10.1007/s40279-017-0798-8; Brownstein et al., 2017, doi:10.3389/fphys.2017.00831; abstracts only).
- A review of 39 football studies up to 72 hours after matches: no recovery method was recommended for physical measures; ice water and massage were recommended for the feeling only (Querido et al., 2022, Int J Sports Physiol Perform, doi:10.1123/ijspp.2022-0038; abstract only).
- A network meta-analysis in endurance athletes found no method better than passive rest; a sham bath was as good as the active methods (Jin et al., 2026, doi:10.3389/fspor.2026.1876924; abstract only).
- Dupuy et al., 2018, 99 studies (Front Physiol 9:403, doi:10.3389/fphys.2018.00403; full text, about two thirds read): for muscle soreness massage (g −2.26), compression (−0.92) and water immersion (−0.47) helped, stretching did not (+0.15). The studies could not be blinded, looked at a single session and did not assess performance.
- Malta et al., 2021, 8 studies (Sports Med 51(1):161–174, doi:10.1007/s40279-020-01362-0; abstract only): regular cold-water immersion with strength training reduced strength gains (SMD −0.60).
- Foam rolling: Konrad et al., 2022 (doi:10.1007/s00421-022-04927-1; full text) found no difference in range of movement between stretching and rolling; Wiewelhove et al., 2019 (doi:10.3389/fphys.2019.00376; full text) found about 4 % more flexibility before exercise without loss of strength and less soreness after exercise (g 0.47).
- Players trust the methods with the weakest evidence: they rated stretching the most effective recovery method, 4.4 out of 5 (Crowther et al., 2017, doi:10.1186/s13102-017-0071-3; abstract only).

The mobility library has a new set "Foam roller" (`MobilitySetID.roller`, W-ROLL): calf, quad and upper-back rolling, 45 s a hold (60 s in
the long version). Its text says it is for the feel only. The two extra hamstring and glute roller exercises the note proposes are not added.

## 5. Card "After an ankle sprain" (P27)

Before: the "Ankle balance" routine existed; nothing explained it.

Now: a general library card, opened by the player. It is never offered because of a pain-log entry.
General information from two trials. It is not a plan for you.
- In 522 sportspeople aged 12–70 who had sprained an ankle, an 8-week balance programme done at home without supervision was followed by fewer new sprains: 22 % against 33 %.
- In another trial of 384 people after a sprain, new sprains happened in 15 % of those who wore a brace for 12 months and in 27 % of those who did a training programme.
- Link: "Open the Ankle balance routine" (the existing routine).
- A fresh sprain: Have a fresh sprain examined by a doctor. This card gives no schedule for returning to play.

Why lines:
- Hupperets et al., 2009, randomised trial, 522 people after a sprain, results self-reported (doi:10.1136/bmj.b2684).
- Janssen et al., 2014, randomised trial, 384 people after a sprain, brace 15 % against training 27 % new sprains, relative risk 0.53 (0.29–0.97), results self-reported (doi:10.1136/bjsports-2013-092947).
- The advice to have a fresh sprain examined is the app's own precaution, not a finding of these trials.
