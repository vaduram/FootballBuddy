# Runs in Sessions

Martin's request: a run started in the app (VO2max intervals, tempo, easy run) can be looked at afterwards like a training,
and its values can count towards personal records. Everything below is a design choice unless a source is named.

## What is kept

- The watch records a guided run that uses GPS (`GuidedPlan.usesGPS`: runs only) in `GuidedWorkoutController`: every fix, every heart rate (watch
  sensor or strap) and how each block of the plan ran (`GuidedBlockMark`: start, end, the step's targets).
- At the end the watch sends one compressed file (`GuidedRunRecording`, file transfer type `guidedRun`, from `RunOutbox`) next to the existing
  `GuidedResult`. The result still logs the workout for load and the plan; the file is only the look-back. The file is deleted on the watch when
  its transfer finished, and sent again at the next activation after a failure.
- The phone (`AppModel.ingestGuidedRun`) turns it into a `GuidedRunRecord` (`GuidedRunBuilder`) and keeps that, not the raw fixes: distance,
  average speed, top speed, fastest 1 km, average and maximum heart rate, seconds per heart-rate zone (the player's own zones as they are at
  the time), the reps, a route thinned to at most 400 points and a heart-rate line of one value per 10 s. It lives in `GuidedRunLog`: the app state
  store, the backup (section 32), "Delete all data", the restore merge. Nothing leaves the device.
- It is its own record, not a `SessionRecord`: a run never enters the football analysis (sprints, pitch lookup, match trends, speed zones, the
  steady-run heart-rate trend), and the activity log entry of the result stays the only source of its load.

## Numbers

- Distance, speed: the same track rules as a match (`MovementAnalyzer`: fixes under 20 m accuracy, jumps dropped, gaps over 10 s not counted).
  Average speed is metres over the seconds the track covers (pauses and gaps left out); pace is 3600 / speed.
- Top speed: the speed held for 2 s (`MovementSummary.sustainedTopSpeed`), the match top speed's definition.
- Fastest 1 km: the least time any 1000 m stretch of the track took, from the segments; a gap adds time, never distance. A stretch faster than
  24 km/h (2:30 per km) is taken for a GPS error. Shown only from 1 km on.
- Heart rate: `HeartRateAnalyzer.summarize` (the hold rule of the sessions), zones from `AppSettings.heartRateZones`.
- Cadence (22 Dec 2026): the steps HealthKit counted during the workout (`GuidedRunRecording.steps`, optional) per minute of the seconds the track
  covers (of the whole run without a track). Absent from a recording of an older watch. The watch shows the same number, built by the same code,
  in its summary after the run (docs/research/algorithms/WORKOUTS.md §5.6).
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
- Mobility sessions and gym sets done on the watch are not recorded with data, so they have no chip. Rows from Apple's Workout app (runs not
  started in this app) are an option for later (HealthKit `HKWorkout` plus route and heart rate); not built.

## Records (`Trends.records(_:runs:)`)

- Longest run: the greatest GPS distance of a run, km. Run distance stays out of "Longest distance" (football sessions), where a 15 km run would
  bury every match.
- Fastest 1 km: the best 1 km stretch inside any run, shown as a speed in km/h with the pace as detail.
- Top speed: the top speed (2 s held) of a run counts when it is higher than the best of the football sessions.
- The runs do not move the personal sprint speed (`PersonalSpeeds`, the zones): a guided run is not a maximal sprint, and a 1 Hz GPS glitch must
  not reset the zones. Badges (`Achievements`, `topSpeed`) are not changed either.
