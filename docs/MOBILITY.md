# Mobility and yoga sets (phase 1)

Status: built on `feature/mobility-yoga`, 2026-11-30, for story #298. Research, sources and the open decisions:
[research/MOBILITY_YOGA.md](research/MOBILITY_YOGA.md) (Czech). Not tried on a real iPhone or watch yet.

## What it does

- **Catalogue (§2):** all 63 exercises (HP, GR, HS, CA, QD, LB, TS, SH, NK, YF, BR) with dose, sides, equipment,
  type, the caution codes U2–U7, and in 6 languages a name, "how" and a common mistake. U1 (stop on sharp pain,
  tingling, numbness, dizziness) and U8 (a doctor's or physio's advice wins) show with every set and exercise.
- **Sets (§3.2–3.3):** 9 body areas × short/long, and the whole sets before training (dynamic), after a match or
  training, evening, morning, yoga 20/30 min and breathing 3/10/15 min. 31 sets in all.
- **Length (§3.1):** `T = 5 + Σ bᵢwᵢ + Σ(bᵢ − 1)·5 + (N − 1)·15` seconds, shown rounded to minutes. The watch's timeline is
  the same blocks, so the watch and the phone show the same minutes. `MobilityTests` checks the formula and the
  seconds and minutes of every set against the research tables.
- **iPhone:** Add a training → "Mobility and yoga" (by body area, whole sets) → set page (short/long picker with
  minutes, today's verdict, every exercise with hold/reps and sides, how the total adds up, why, safety, Start on
  watch, Done) → exercise page (how, common mistake, take care). Text only.
- **Watch:** "Start on watch" sends a `GuidedPlan` with `mobility` set. Every block is timed: repetitions run on
  their tempo, a 5-s rest switches sides or starts the next round, a 15-s rest names the next exercise. Done ends a
  block early. Breathing shows breathe in/out with the seconds left, contract–relax shows press/let go/stretch.
  Haptics are today's guided ones (start, stop, 3 clicks before work, success).
- **Logging:** a finished set (watch result or Done) is an `ActivityLogEntry` of kind mobility with the set in
  `mobility` and no library workout, so it never counts as M1. Effort 2, breathing 1; it counts in the load. A watch
  result always carries that effort, also when the effort question is skipped, the wrist goes down on it or a
  checkpoint is recovered (`GuidedResult.effort`). Titles and pickers show the length the pain gate leaves.

## Day rules (`MobilityRules`)

| Day | What fits | Source |
|---|---|---|
| Match day (MD) | breathing, evening short | decision 3 (default below) |
| MD-1 | dynamic sets (before training, upper back short) and breathing; at most 15 min of mobility in the day, M1 included: M1 runs only when what the sets left covers its whole plan (it has no part to cut), otherwise it waits | P1, WEEK_PLANNING |
| MD+1 | after match, evening, breathing, every short version, yoga 20 | §5.1 |
| MD+2 | all but the long area sets and yoga 30 | §5.1 |
| Team-training day | all; sets with static holds say "after the session"; the dynamic set says FIFA 11+ stays the team warm-up | P1, decision 9 |
| Red readiness, recovery-only day, pain ≥ 4/10 | gentle only: after match, evening, breathing, short area sets | §5.1 |
| Ill | nothing | WORKOUTS §3.2 B |
| Pain log emergency or head knock | nothing | PAIN_LOG |

The pain log never picks, offers or starts a set (P10). Any logged pain in an area (1–3/10 too) turns that area's
set off; other sets leave out every exercise that touches the area and say so; the length is counted again.

## Defaults used for the open decisions (MOBILITY_YOGA.md §6)

Each one is the research's recommendation or, where it gave none, the more cautious choice. Change any of them by
telling Claude; the place in the code is named.

1. **Where:** a new "Mobility and yoga" section in Add a training (`MobilitySection`). The old "Body areas" section
   is renamed "Strength and balance by area" (`WorkoutStrings.bodyAreasTitle`).
2. **Pain and mobility:** any pain in the pain log (also 1–3/10) turns the area's set off (`MobilityRules.evaluate`).
   Neck, shoulders and upper back are not added to the pain log (`BodyRegion` unchanged); "Other" blocks nothing.
3. **Evening on match day:** breathing (any length) and the short evening set are allowed as "a calm-down, not
   training".
4. **Weekly limit:** sets up to 10 min and breathing don't count; the longer ones (after match long 18 min, evening
   long 17, yoga 20 and 30) count against the existing limit of 3 recovery extras a week
   (`MobilitySet.countsTowardWeeklyLimit`, `ActivityLogEntry.countsTowardWeeklyLimits`). The short ones stay out of
   the week plan's "mobility 3× a week" too (`ActivitySuggester`).
5. **Reminders:** none in phase 1 (phase 3).
6. **Mindful Minutes in Health:** not written (needs your decision); the watch saves a Flexibility workout as for M1.
7. **Pictures:** text only. `MobilityExercise.animationID` is the hook for the animation engine
   (`feature/exercise-animation`); it is `nil` for every exercise.
8. **Side haptics:** not used (phase 2, to try on a watch first).
9. **Dynamic set and FIFA 11+:** the dynamic set is for your own training, MD-1 and home; before team training the
   app keeps FIFA 11+ (note on the set page).
10. **Load:** mobility and yoga are logged with effort 2, breathing 1, and count in the weekly load (§5.1 proposal).
11. **M1 text:** unchanged.
12. **5-s side switch:** only in the mobility sets. B1–B4 and M1 keep their timing (a separate decision). Since 4 Dec 2026 (G14) B1–B4 rest 30 s between sets and bouts; their 15-s move stays.
13. **Odznak „Vedené tréninky“ (rozhodnuto 4. 12. 2026, M13):** týden se počítá i se setem mobility nebo jógy delším než 10 min (ty, které se počítají do týdenního limitu, `countsTowardWeeklyLimits`); krátké sety, dýchání a set ukončený předčasně ne (`Achievements`).

Not handled on purpose: a watch with an older app ignores `mobility` and would log the set as M1; the phone and the
watch app ship together.

## Other app defaults (D)

- Tempo of every dynamic exercise as in the catalogue (§2), 5-s side switch, 15-s move, 5-s countdown.
- The first side is the left one on the watch.
- An exercise belongs to its own area and to the areas it clearly works too (for example downward dog: back of the
  thighs, calves, shoulders; lunge with rotation: hips, back of the thighs, upper back); a deep knee bend (U3) also
  counts as the knee. The pain gate reads all of them. List in `MobilityCatalog.make`.
- On MD-1 the research allows the short evening set in the evening (§5.1); phase 1 doesn't, because the app doesn't
  know the time of day: only dynamic sets and breathing.
- The roller exercises (CA6, QD5, TS4), box breathing and the body scan are in the catalogue but in no set (§3.2
  roller variant and §2.11 "only by choice").
- Each set once a day (like the library workouts), from either side: a watch result for a set already logged that
  day is not logged again, and neither is Done on the phone after the watch's result (`ActivityLogEntry.isAlreadyLogged`).

## Foam roller set (C14)

`MobilitySetID.roller` (W-ROLL, sources Konrad 2022; Wiewelhove 2019; Wilke 2020) holds the three roller exercises that were in the catalogue only: calf, quad and upper-back rolling, 45 s per hold (60 s in the long version). The text is for the feel only and promises no prevention and no faster recovery (docs/research/SAFETY_CARDS.md §4). The hamstring and glute roller exercises the research note proposes are not added.

## Not in phase 1

Reminders (§4), Mindful Minutes, side/PNF/breath haptics and Health workout types per set (phase 2), the 4-week
"more range" plan and the week planner (phase 4), pictures (phase 5).

## Code map

- AppCore: `Mobility.swift` (catalogue, sets, formula, pain gate), `MobilityRules.swift` (day rules,
  `WorkoutPlanner.mobilityOption`), `MobilityPlan.swift` (watch plan and timeline, `MobilityFormat`),
  `MobilityStrings*.swift` (6 languages). Touched: `GuidedPlan` (`mobility` on the plan and the step),
  `GuidedResult`/`GuidedCheckpoint` (`mobility`, fixed effort), `ActivityLogEntry.mobility`, `WorkoutPlanner.history`
  and `ActivitySuggester` (short sets out of the weekly counts), `WorkoutRules` (M1 on MD-1 shares the 15 min),
  `BackupMerge.mergeActivityLog` (two sets of one day stay two), `GuidedFormat.title/name/lines`.
- iPhone: `MobilityViews.swift`, routes in `AppModel`, demo screens `mobility` and `mobilityset`.
- Watch: `MobilityWorkoutViews.swift`, `GuidedLiveView` branch, demo screens `guidedmobility` and `guidedhold`.
- Tests: `MobilityTests.swift`; `LocalizationAuditTests` covers `MobilityStrings`.
