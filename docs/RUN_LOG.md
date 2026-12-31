# Runs in Sessions

Martin's request: a run started in the app (VO2max intervals, tempo, easy run) can be looked at afterwards like a training,
and its values can count towards personal records. Everything below is a design choice unless a source is named.

## What is kept

- The watch records a guided run that uses GPS (`GuidedPlan.usesGPS`: runs only) in `GuidedWorkoutController`: every fix, every heart rate (watch
  sensor or strap) and how each block of the plan ran (`GuidedBlockMark`: start, end, the step's targets).
- At the end the watch sends one compressed file (`GuidedRunRecording`, file transfer type `guidedRun`, from `RunOutbox`) next to the existing
  `GuidedResult`. The result still logs the workout for load and the plan; the file is only the look-back. The watch keeps the
  file until the phone confirms it saved the run (the same list and resend rule as for sessions).
- While a guided workout runs, `RunJournal` on the watch holds its state (`GuidedRunState`, replaced every 10 s and at each block) and its samples
  (`GuidedRunSamples`, appended). If the app stops, the workout goes on at the next launch within 5 minutes; later it ends where the journal stops
  and goes to the phone without an effort rating.
- The phone (`AppModel.ingestGuidedRun`) turns it into a `GuidedRunRecord` (`GuidedRunBuilder`) and keeps that, not the raw fixes: distance,
  average speed, top speed, fastest 1 km, average and maximum heart rate, seconds per heart-rate zone (the player's own zones as they are at
  the time), the reps, a route thinned to at most 400 points and a heart-rate line of one value per 10 s. It lives in `GuidedRunLog`: the app state
  store, the backup (section 32), "Delete all data", the restore merge. Nothing leaves the device.
- It is its own record, not a `SessionRecord`: a run never enters the football analysis (sprints, pitch lookup, match trends, the personal speed
  zones, the steady-run heart-rate trend), and the activity log entry of the result stays the only source of its load.
- Speed zones (22 Dec 2026, Martin's answer: runs count like matches): `GuidedRunBuilder` also measures the track against the player's football
  speed zones as they are when the run is built (`AppSettings.speedZones`, the same `MovementAnalyzer.summarize` as a match) and keeps seconds
  and metres per zone in `GuidedRunRecord.speedZones` (bounds included, titles by position). The run detail lists them like a session's.
  A run kept before this has none (the raw fixes are not kept, so it cannot be rebuilt); a run without a track has none. The weekly
  distance chart ("Distance per week", Sessions) has a third series, Run, beside Training and Match (it appears once a shown week has a run);
  the weekly load charts are unchanged because a run's load is already in the activity log. Community weekly totals are unchanged: they leave
  the device and are not part of this decision. The weekly review ("Your week") shows a week's running distance as its own tile beside the
  matches' and trainings' distance, once there is a run.
- Kept as is: runs do not move the personal sprint speed (`PersonalSpeeds`, the zone scale itself), do not change badges, and are not
  counted as football sessions.

## Several runs in one session

A combined run (WORKOUTS.md §5.8) is one run record, one file and one HealthKit workout. `workouts` holds its parts, the title names them
("A + B"), block marks and reps carry the part's index (`segment`) and the run detail lists the reps per part, numbered from 1. The walk and
the drills between parts are not reps. The activity log gets one entry per part (`GuidedResult.logEntries`), so Sessions does not list them
a second time under Other.

## Numbers

- Distance, speed: the same track rules as a match (`MovementAnalyzer`: fixes under 20 m accuracy, jumps dropped, gaps over 10 s not counted).
  Average speed is metres over the seconds the track covers (pauses and gaps left out); pace is 3600 / speed.
- Top speed: the speed held for 2 s (`MovementSummary.sustainedTopSpeed`), the match top speed's definition.
- Fastest 1 km: the least time any 1000 m stretch of the track took, from the segments; a gap adds time, never distance. A stretch faster than
  24 km/h (2:30 per km) is taken for a GPS error. Shown only from 1 km on.
- Heart rate: `HeartRateAnalyzer.summarize` (the hold rule of the sessions), zones from `AppSettings.heartRateZones`.
- Cadence (22 Dec 2026): the steps HealthKit counted during the workout (`GuidedRunRecording.steps`, optional) per minute of the seconds the track
  covers (of the whole run without a track). Absent from a recording of an older watch. The watch shows the same number, built by the same code,
  in its summary after the run (docs/research/algorithms/WORKOUTS.md §5.7).
- Reps: the work blocks of the main part, when there are at least two; warm-up and cool-down are left out; a steady run has no table.
  Per rep: time, GPS metres, average speed, average heart rate over the rep (plain mean of the samples).
- On target: judged the way the watch guided the block, one kind of target per block. Pace when the step has one (within `GuidedGuide.paceBand`,
  the target +/- 5 %, at least 0.5 km/h); else heart rate (the band +/- `GuidedNudger.marginBpm` of 3 bpm, over the block after
  `GuidedGuide.settleSeconds`, none for a bout under 3 min); else the distance of a distance rep (the planned range +/- 5 %). No mark when the data
  cannot say. This says whether the plan's numbers were kept, nothing about health or fitness.

## Sessions tab

- Chips: All, Matches, Training as before; Run once there is a guided run, Gym once the gym diary has a session. No other control; the rows use the
  session card (`SessionRowCard`). With All, the types are mixed newest first (`SessionListing`). A gym row opens the existing gym summary.
- A run opens `RunDetailView` through `Route.summary(id)` (`RouteView` checks whether the id belongs to a run), so the Personal records screen
  needs no change to open it.
- Other (22 Dec 2026, Martin: "why does Sessions not list runs and the other exercises?"): one more chip, shown only when there is such an
  entry. It lists every done entry of the activity log (`ActivityLogEntry`) that has no row of its own: a library workout logged by Done or
  by a watch result without a track (4x4, intervals, core, bike, swim, ...), a mobility or yoga set, swimming, cycling. One row each
  (`SessionListing.otherActivities`): an icon of the activity family (`WorkoutActivity.symbol`), the title (workout, mobility set or kind),
  minutes, effort and load (effort x minutes). Not listed again: a gym set (the gym diary has its row; entries with a `gym` tag are left out)
  a workout that a run record of the same day already shows, and a running entry that a Health run of the same day without a matched
  workout stands for (one run for one entry). A row opens the workout's page (`Route.workout`) or the mobility set's page;
  an entry that has neither (swimming or cycling logged as a kind only) is a row without a link. No new detail screen, and the entry's
  date, minutes and effort are not repeated on top of the workout's page (not done: the page is the library's, not the log's). The row's id is
  made from the entry's fields, since the log has no id.
- Mobility sessions and gym sets done on the watch are not recorded with data, so they have no chip of their own beyond this.

## Runs from Apple Health (22 Dec 2026, Martin's answer: yes)

- Running workouts (`HKWorkoutActivityType.running` only, not walking) that another app saved to Health (Apple's Workout app, Strava, Garmin
  Connect, ...) are read on the phone (`HealthRunReader`) and kept as `GuidedRunRecord`s with `healthSource` set (the source's app name), no plan,
  no reps, no effort. The record's id is the workout's `HKWorkout` uuid, so a workout is never kept twice. Numbers come from the same
  `GuidedRunBuilder` as a watch run: route (fixes of the `HKWorkoutRoute`), heart rate (every source in the workout's interval), distance, pace,
  top speed, fastest 1 km, heart-rate zones, speed zones. Without a route: the workout's own distance and the average speed over its duration;
  top speed, fastest km, speed zones and route stay empty.
- Which workouts (`HealthRunPlanner.toRead`, design choices): the last 90 days, every time Health is refreshed (app start and return from the
  background; the list is cheap, only workouts not yet kept are read in full, so a run that reaches Health late is still found); at least 60 s long;
  not the same run as one already in the log (overlap over 60 s with any run in the log; this also keeps this app's own watch workouts out,
  since the watch saves every guided run to Health and the record is the richer one); this app's own workouts without a record (an older
  version, or a recording that never arrived) are read like any other, titled from the activity log's running workout of that day if one
  exists (`HealthRunPlanner.workout`, then also with its effort and load), else plainly "Run"; a record that arrives after its Health
  workout was read replaces it (`GuidedRunLog.add`); a recorded run the player deletes leaves its time span in `ignoredSpans` (the last 200),
  so its Health workout does not come back as a new run; of two Health workouts that overlap over 60 s
  (the same run recorded twice, e.g. by two apps) the earlier start is kept; not one the player deleted (`GuidedRunLog.ignoredHealthWorkouts`,
  only the uuid).
- Storage is the guided runs' own: app state store, backup section 32 (the ignored list included, merged on restore), "Delete all data" (which
  also forgets the ignored lists, so the next read brings the Health runs of the last 90 days back).
- Where: Sessions (All, Run), the run detail (source in small type, no reps, no effort), Personal records under Runs (`RecordBook`: longest run and time, fastest 1 km, best average pace from 5 km, top speed, most km in a week),
  the weekly distance chart, and Today's done rows (it closes the day's plan and covers an easy run; a running entry of the same day stands for it). Not read: the watch's own football workouts (D9a is separate).
- Load (23 Dec 2026, Martin's answer: yes, it adds to the fatigue before a match): every Health run without a library workout of the last
  60 days has one entry in the activity log (`HealthRunLoad.reconciled`, `ActivityLogEntry.healthRun`), so it counts in load, fatigue, the week
  plan and its limits. The effort is the heart-rate estimate (IMPLEMENTED_LOAD.md §10), flagged; without a usable heart rate the run waits for
  "Add effort" and is in no load. The player can rate it in the run detail, the week plan and Today. Not counted twice: a running entry the
  player logged that day stands for the run (a ticked suggestion without minutes takes the run's numbers), a run over a football session
  (more than 60 s) is that session. Undo on the entry takes the run out of the load for good (`GuidedRunLog.uncountedRuns`); deleting the run
  removes the entry. Design choices (D): the kind is an easy run, and from effort 7 it counts as a hard session in the rules
  (`HealthRunLoad.hardEffort`); it never stands for a planned interval session.
- Access: the read request gained the workout route, heart rate and walking/running distance; players who granted Health access earlier get the
  system sheet once (`HealthAccess.askedKey`) at the next Health refresh; a player who never was asked (skipped it in onboarding) is not
  prompted from the refresh. Health does not say whether reading was refused: a refusal looks
  like no workouts and nothing is shown or asked again. Nothing leaves the phone (docs/PRIVACY.md).
- Unverified without a device: the route and heart-rate queries, the source bundle id of workouts written by Apple's Workout app, and whether
  Health returns the distance statistic for runs without a route.

## Records (`Trends.records(_:runs:)`)

- Longest run: the greatest GPS distance of a run, km. Run distance stays out of "Longest distance" (football sessions), where a 15 km run would
  bury every match.
- Fastest 1 km: the best 1 km stretch inside any run, shown as a speed in km/h with the pace as detail.
- Top speed: the top speed (2 s held) of a run counts when it is higher than the best of the football sessions.
- The runs do not move the personal sprint speed (`PersonalSpeeds`, the zones): a guided run is not a maximal sprint, and a 1 Hz GPS glitch must
  not reset the zones. Badges (`Achievements`, `topSpeed`) are not changed either.
