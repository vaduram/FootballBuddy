# Health and safety cards

Decisions C14, C17, C19 and P27 (docs/ROZHODNUTI.md). The code is `AppCore/IllnessReturn.swift`, `SafetyCards.swift`,
`SafetyStrings.swift` (generated, all six languages) and `iOSApp/SafetyViews.swift`.

**Before a public release a lawyer and a doctor should read every text in this file** (decision V7, the lawyer review, is
postponed, so this sentence stands in for it). The cards are general information from public sources. They do not diagnose,
treat or say that anyone can play or train. The steps of the collapse card were compared in the review (20 Dec 2026) with the
2025 adult basic life support guidelines of the Resuscitation Council UK, which cite the European Resuscitation Council
Guidelines 2025. They were not compared with a Czech edition, and nobody with medical training has read them.

## Limits (all parts)

- No diagnosis, no treatment, never "you can play" or "you can train". No doses, no illness or injury prediction.
- **Nothing reads the pain log**, and no card is offered because of an entry in it. `SafetyCardsTests` greps the pain code for the
  card and illness types, and the safety code for `PainLog`. Every card is opened by the player from the library or a link.
- Every statement has its source and the limit of the study (observational, self-reported, a single session) under "Why?". Where
  the app adds a precaution of its own, the line says so. How much of each source was read (abstract, full text) is our own
  working note: it is in "Reading status" at the end of this file and not in the app texts.
- Every card ends with: "This is general information, not a medical opinion. If you are unsure, ask a doctor."
- Nothing new leaves the device. A link opens only when the player taps it. The answer and the note about the AED stay out of
  the shared recording file (`SessionRecord.forSharing`), and a session's own outline carries none. The analysis version does not
  change: only optional fields were added and no stored value changed its definition.

## 1. Illness in two levels and a test session (C19)

Before: "I feel ill" was one switch. The day turned red with "rest", stayed out of the baseline and the next day the usual plan came back.

Now: with the switch on the check-in asks for the level. No level is picked for the player; a day saved without one is a rest
day without a level, as before.

- Only a cold: Blocked or runny nose, sneezing, sore throat.
- Whole-body symptoms: Fever, chills, muscle aches, shortness of breath, pressure on the chest, a pounding heart at rest or a strong cough.

Both levels stay a rest day (the "cold" level relaxes nothing; it only changes the text). Whole-body symptoms add: "Whole-body symptoms: no training. With fever, chest symptoms or a pounding heart, see a doctor."

After the switch is off the app shows a card about the first session (`IllnessReturn`). It starts the day after the last ill day
and lapses 14 days later (our own choice, not from the source). The planner (`DayPlanner.advise`, `PhoneDay.restCeiling`, the week
plan and `WorkoutPlanner`) offers at most a light day, no match load and no hard session, until the card is answered.

The card's text depends on the level (`SafetyStrings.offerText(after:)`), because the consensus describes the self-test for light
infections only:

- Title: "First session after your illness".
- After a cold: "For a light infection of the nose and throat the consensus describes a self-test once no symptoms remain at rest: a first session at 60–70 % of your usual intensity, with a check on how you feel after 10–20 minutes and again after 24 hours. With a long-term illness that is not well controlled it asks for a doctor's clearance first. Until you answer, the plan stays light. You can skip the test."
- After whole-body symptoms, and after an illness saved without a level: "After an illness with fever or other whole-body symptoms the consensus says the return to training should be under the care of a doctor or another health professional. The self-test at 60–70 % of your usual intensity, with a check after 10–20 minutes and again after 24 hours, is described for light infections of the nose and throat. Until you answer, the plan stays light. You can skip the test."
- Check after 10-20 minutes: "Did you notice strong tiredness, shortness of breath, chest pain or pressure, dizziness, a pounding heart, muscle or joint pain, a harder effort than usual for the same work, or just not feeling well?"
- Check after 24 hours: "Look at the same list again, and at very dark urine."
- A check that names symptoms: "Stop for today. The consensus advises seeing a doctor when any of these symptoms appears." The day rests and the card comes back later.
- Planner reason: "After an illness the plan stays light: no match load and no hard session is suggested until you answer the card about your first session."

Why line: "Why: the IOC consensus statement on acute respiratory illness in athletes (Schwellnus et al., 2022, Br J Sports Med 56:1066–1088, doi:10.1136/bjsports-2022-105759) separates a light infection of the upper airways from an illness with whole-body symptoms. For a light infection it describes a self-test once no symptoms remain at rest: a first session at 60–70 % of the usual intensity, a check after 10–20 minutes and again after 24 hours with the symptoms listed above, and a visit to a doctor if any of them appears. For an illness with whole-body symptoms it says the return should be under the care of a doctor. It is expert consensus: its authors write that little research supports such decisions, and the procedure has not been validated. The 14 days after which an unanswered offer lapses are our own choice."

Source: Schwellnus et al. 2022, Br J Sports Med 56:1066-1088, https://doi.org/10.1136/bjsports-2022-105759 (IOC consensus statement).
The neck check of the statement is deliberately not mentioned. What the texts rest on, in the statement's own words (read in the
review, 20 Dec 2026):

- The self-test (box 1): "Choose a moderate exercise intensity (60%–70% of normal exercise intensity)." "Assess your response (how
  you feel) after 10–20 min of exercise." "Discontinue the exercise challenge test if any of the following symptoms develop during
  exercise (excessive fatigue/tiredness, shortness of breath/breathlessness, chest pain/discomfort, dizziness, palpitations/racing
  heart (faster than normal, eg, on heart rate monitor), muscle/joint pain, higher level of effort for the same past exercise load
  and 'not feeling well')—consult with a medical doctor if any these symptoms develop." The 24-hour list adds "Very dark brown/red
  urine".
- Whom the self-test is for: the statement asks that athletes be taught to "safely self-implement an exercise challenge test for
  asymptomatic or mild ARinf". Mild is "Predominantly upper respiratory symptoms without regional or systemic symptoms" (table 4);
  systemic symptoms are "fever, chills, excessive fatigue, general muscle aches and pains, skin rash". "The RTS process for moderate
  or severe ARinf should be under the care of a physician or other healthcare professional." "In cases of severe ARinf a more
  detailed history and a full clinical assessment by a physician is strongly recommended." The earlier text of this package
  offered the self-test after any illness and told the player to see a doctor only with fever, chest symptoms or a pounding heart;
  both are corrected.
- Before the test (checklist 1): the athlete can continue with a self-administered test with no symptoms at rest and no risk
  factors; with a chronic condition, "provided: Chronic conditions are well controlled", otherwise with a healthcare practitioner's
  clearance. The app does not run this checklist; the card names its two conditions in one sentence each.
- After symptoms: "the athlete should stop training and consult a physician or healthcare professional who will reassess the
  ARinf."
- How strong the evidence is: "there is little research available to support a sound scientific approach to RTS after an ARinf";
  the authors ask future studies to "Validate and/or refine the suggested RTS guidelines". The research note called the content
  "certainty high"; the app text does not repeat that.
- Our own mapping, not the statement's: the app's "whole-body symptoms" level also holds shortness of breath and a strong cough,
  which the statement puts in the moderate grade. Both grades get the same card.

## 2. AED question and the "Collapse on the pitch" card (C19)

Before: no AED question.

Now: in the pitch editor (saved and new pitches) and in the pitch list: "Do you know where the nearest AED is at this pitch?", a free note stored with the pitch on the
device (`PitchCalibration.aedAnswer`, `aedNote`, kept by backup and by pitch merge, not sent to the watch), and "Check that the AED is reachable in the evening and at the weekend."
No AED map and no OpenStreetMap data. In Czech only a link to https://www.zachrankaapp.cz/aed; other languages get the sentence without a link.

Card "Collapse on the pitch": What to do when someone collapses and does not respond.
- Call the emergency number: 112 in Europe, or your local number. (Czech: "Volej tísňovou linku: 155 nebo 112.")
- If the person is not breathing normally, start chest compressions. If in doubt, start.
- Ask someone to bring an AED and use it as soon as it arrives.
- Gasping or slow, laboured breaths, open eyes or a short seizure-like spell do not rule out a cardiac arrest.

A button dials 112 (and 155 first in Czech). Links: the match-day card, the pitch screen, the pitch list, the library.
The steps do not give compression depth or rate: the card is a reminder of the order, not a first-aid course.

What the steps follow, sentence by sentence (Resuscitation Council UK, 2025 adult basic life support guidelines,
https://www.resus.org.uk/professional-library/2025-resuscitation-guidelines/adult-basic-life-support-guidelines, which cite the
European Resuscitation Council Guidelines 2025, https://www.resuscitationjournal.com/article/S0300-9572(25)00283-7/fulltext):
"Call 999 for any unresponsive person." (999 is the British number; the card names 112 and, in Czech, 155.) "Rescuers no longer
need to confirm abnormal breathing before calling." "Start CPR immediately if they are unresponsive with abnormal breathing."
"If there is any doubt, assume cardiac arrest and start CPR." Slow, laboured breathing and agonal gasping "must be recognised as
signs of cardiac arrest". "A short period of seizure-like activity may occur at the onset of cardiac arrest." "Use an AED as soon
as it is available." "Anyone can use an Automated External Defibrillator (AED)."

Why lines:
- FIFA Sudden Death Registry, 617 cases of sudden death or cardiac arrest in football (2014–2018, 95 % amateurs): with immediate CPR survival was 35 % when lay people did it, 50 % with trained staff and 85 % with trained staff and an AED; when CPR was delayed, one player survived (Egger et al., 2022, Br J Sports Med 56(2):80, doi:10.1136/bjsports-2020-102368).
- A meta-analysis of 28 non-randomised studies of cardiac arrest during sport linked a bystander being present, CPR by a bystander and an AED used by a bystander with better odds of survival (odds ratios 2.55, 3.84 and 5.25; Michelland et al., 2023, Eur Heart J 44:180–192, doi:10.1093/eurheartj/ehac586). An odds ratio is not "times higher survival"; the earlier wording said that and is corrected.
- A video analysis of 48 cardiac arrests during sport found open eyes, with a fixed gaze or rolled back, in all 8 videos where the face could be seen, and breathing movements or gasping in all 31 where the chest could be seen (Ungaro et al., 2026, Br J Sports Med 60:20–27, doi:10.1136/bjsports-2025-110275).
- The steps follow the 2025 adult basic life support guidelines of the Resuscitation Council UK, which cite the European Resuscitation Council Guidelines 2025: call for anyone who does not respond, start CPR when breathing is not normal or when in doubt, count gasping and slow, laboured breathing as signs of cardiac arrest, know that a short seizure-like spell can come at its start, and use an AED as soon as it is there (resus.org.uk). They are a short summary, not a first-aid course.

Card "Heart and sport after 35" (Warning signs, what the guidelines say about starting hard exercise, and what a watch cannot do.)
- Warning signs: Chest pain or pressure, fainting, a pounding heart or unusual shortness of breath when you exercise are reasons to stop and see a doctor.
- After 35: The 2020 ESC guidelines on sports cardiology say that people over 35 who are regularly active and at low or moderate risk need no restriction. People who are inactive or at higher risk and want to start high-intensity exercise should be examined first.
- Your watch: A watch is not a detector of heart events. Apple writes: "Apple Watch cannot detect heart attacks". Its irregular-rhythm notification usually checks while you are still, is not meant for people under 22 and does not catch every case.

Why lines:
- FIFA Sudden Death Registry (617 cases, 2014–2018): in players over 35 the main cause was coronary artery disease (76 %) (Egger et al., 2022, doi:10.1136/bjsports-2020-102368).
- Among 63 cardiac arrests during sport in people aged 35 to 65, about a third had typical symptoms in the week before (Marijon et al., 2015, Circulation 131:1384–1391, doi:10.1161/CIRCULATIONAHA.114.011988). The abstract says 36 %, the results 14 of 44 with known symptoms (33 %), so the card says "about a third".
- ESC guidelines on sports cardiology (Pelliccia et al., 2021, Eur Heart J 42(1):17–96, doi:10.1093/eurheartj/ehaa605): over 35, regularly active people at low or moderate risk need no restriction; symptoms that appear with exercise should lead to a new assessment.
- Apple Support: "Apple Watch cannot detect heart attacks" (support.apple.com/en-us/120276). Irregular-rhythm notification, 419,297 people, positive predictive value 0.84, not athletes and not during exercise (Perez et al., 2019, N Engl J Med, doi:10.1056/NEJMoa1901183). The same Apple page says of the notification: "This usually happens when you're still", "not intended for use by people under 22 years old" and "it cannot detect all instances of AFib"; the card's sentence about the watch follows these three.
- The advice to stop at a warning sign is the app's own precaution; the guideline names the new assessment.

## 3. Over-drinking notice (C17)

Before: the weighing card had a loss message and a "> 2 %" note.

Now: when the weight after is at least 0.3 kg above the weight before (same scale; `Hydration.overDrinkingGainKg`), the card shows
"You probably drank more during the session than you sweated. You do not need to drink that much." ("probably": two weighings
cannot tell drink from food or a change of clothes) with a "Why?" line that says the threshold is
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
- A meta-analysis of 77 football studies: hamstring strength, physical performance and muscle soreness were still affected 72 hours after a match (Silva et al., 2018, doi:10.1007/s40279-017-0798-8). In 16 semi-professional players, strength took up to 72 hours and jump height 48 hours to come back, and the feeling of fatigue lasted 72 hours (Brownstein et al., 2017, doi:10.3389/fphys.2017.00831).
- A review of 39 studies in professional football and other team sports, up to 72 hours after matches: no recovery method was recommended for physical measures; ice water and massage were recommended for the feeling only (Querido et al., 2022, Int J Sports Physiol Perform, doi:10.1123/ijspp.2022-0038).
- A network meta-analysis in endurance athletes found no method better than passive rest; a sham bath was as good as the active methods (Jin et al., 2026, doi:10.3389/fspor.2026.1876924).
- Dupuy et al., 2018, 99 studies (Front Physiol 9:403, doi:10.3389/fphys.2018.00403): for muscle soreness massage (g −2.26), compression (−0.92) and water immersion (−0.47) helped, stretching did not (+0.15). The studies could not be blinded, looked at a single session and did not assess performance.
- Malta et al., 2021, 8 studies (Sports Med 51(1):161–174, doi:10.1007/s40279-020-01362-0): regular cold-water immersion with strength training reduced strength gains (SMD −0.60).
- Foam rolling: Konrad et al., 2022 (doi:10.1007/s00421-022-04927-1) found no difference in range of movement between stretching and rolling; Wiewelhove et al., 2019 (doi:10.3389/fphys.2019.00376) found about 4 % more flexibility before exercise without loss of strength and less soreness after exercise (g 0.47).
- Players trust the methods with the weakest evidence: they rated stretching the most effective recovery method, 4.4 out of 5 (Crowther et al., 2017, doi:10.1186/s13102-017-0071-3).

The mobility library has a new set "Foam roller" (`MobilitySetID.roller`, W-ROLL): calf, quad and upper-back rolling, 45 s a hold (60 s in
the long version). Its text says it is for the feel only. The two extra hamstring and glute roller exercises the note proposes are not added.

## 5. Card "After an ankle sprain" (P27)

Before: the "Ankle balance" routine existed; nothing explained it.

Now: a general library card, opened by the player. It is never offered because of a pain-log entry.
General information from two trials. It is not a plan for you.
- In 522 sportspeople aged 12–70 who had sprained an ankle, an 8-week balance programme done at home without supervision was followed by fewer new sprains: 22 % against 33 %.
- In another trial of 384 people after a sprain, new sprains happened in 15 % of those who wore a brace during sport for 12 months and in 27 % of those who did a training programme.
- Link: "Open the Ankle balance routine" (the existing routine).
- A fresh sprain: Have a fresh sprain examined by a doctor. This card gives no schedule for returning to play.

Why lines:
- Hupperets et al., 2009, randomised trial, 522 people after a sprain, results self-reported (doi:10.1136/bmj.b2684).
- Janssen et al., 2014, randomised trial, 384 people after a sprain, brace 15 % against training 27 % new sprains, relative risk 0.53 (0.29–0.97), results self-reported (doi:10.1136/bjsports-2013-092947).
- The advice to have a fresh sprain examined is the app's own precaution, not a finding of these trials.

## Reading status

Our own working note on how each source was read. It stays here; the app texts name the study, its design and its limits only.
"Review" means the review of this package on 20 Dec 2026, which went back to the sources.

| Source | Read |
|---|---|
| Schwellnus et al. 2022 (IOC consensus) | full text from a mirror (research); the published PDF from another mirror, the return-to-sport part, tables 4, 6 and 7 and box 1 (review) |
| Resuscitation Council UK 2025, adult basic life support | the guideline page (review); the ERC 2025 documents it cites were not read |
| Egger et al. 2022 (FIFA registry) | abstract and the authors' summary in a journal (research and review) |
| Michelland et al. 2023 | abstract (review); the research had an excerpt and gave the wrong year and "times higher survival" |
| Ungaro et al. 2026 | full text (research and review) |
| Marijon et al. 2015 | abstract and the results in the full text (review); the research had an excerpt |
| Pelliccia et al. 2021 (ESC) | full text from a mirror (research); the prose of the section on people over 35 on the journal's page, not the recommendation table, which is an image (review) |
| Apple Support 120276 | the page (review) |
| Perez et al. 2019 | full text (research); abstract (review) |
| Collins et al. 2021 (UEFA) | as quoted in the research note; not read again in the review |
| Hew-Butler et al. 2015 | excerpts only, second-hand (research); not read again in the review |
| Silva et al. 2018, Brownstein et al. 2017 | abstracts |
| Querido et al. 2022, Jin et al. 2026, Malta et al. 2021, Crowther et al. 2017 | abstracts |
| Dupuy et al. 2018 | full text, about two thirds (research); the numbers and limits again in the full text (review) |
| Konrad et al. 2022, Wiewelhove et al. 2019 | full text (research); abstracts (review) |
| Hupperets et al. 2009, Janssen et al. 2014 | abstracts |
