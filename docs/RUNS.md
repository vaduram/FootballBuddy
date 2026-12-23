# Own runs and "My runs"

The player's own run: a quick goal (open, time, distance, calories, a distance in a time) or a composed one (warm-up, blocks
repeated n times, cool-down), kept in "My runs". It runs on the engine of the guided workouts (`GuidedPlan`, `GuidedRun`);
code: `MyRun*.swift` in AppCore, `WatchApp/RunViews.swift`, `iOSApp/MyRunViews.swift`. All numbers below are design
choices of the app, not research findings.

## Rules

- The run is the player's choice: the planner's limits (match day, readiness, weekly caps) never block it.
- A step ends by a tap, time, distance (GPS metres) or active energy. It has at most one target: pace range, heart-rate
  range, or (distance only) a time to run it in.
- A reached goal gives a haptic and the run goes on until the player ends it. An open run ends only that way.
- A kilometre cue with its split; a half-way cue for a run of one step with a goal.
- Calories are the watch's estimate from Health (`HKLiveWorkoutBuilder`); wrist devices can be off by more than 20 %
  (Shcherbina 2017, [N20] in research/NUTRITION.md). Without energy after 90 s the calorie step says so and does not end by itself.
- The plan is a new workout id (`ownRun`): an older watch app cannot read it and asks for an update.
- Load and history: like other guided runs. Never "partial"; every one counts, also several a day. Hard from the same
  effort as other runs (`HealthRunLoad.hardEffort`).

## Limits (`RunLimits`, `RunEstimate`, `PacerStatus`)

| What | Value |
|---|---|
| Time step | 10 s to 6 h |
| Distance step | 50 m to 100 km |
| Calorie step | 10 to 5000 kcal |
| Pace target | 4 to 30 km/h |
| Heart-rate target | 60 to 230 bpm |
| Repeats / steps in a block / blocks / steps written out | 50 / 8 / 8 / 200 |
| Name | 40 characters |
| Saved runs / remembered deletions | 50 / 200 |
| Planned length of a distance step without pace / calorie step | 6:00 per km / 10 kcal a minute |
| "On pace" | within 3 s of the even pace |

## Sync and storage

The library is part of the settings (so of backups) on the iPhone and in UserDefaults on the watch. Phone to watch: the
application context, or a transfer of its own above 40 000 bytes. Watch to phone: a transfer. Both sides merge by id: the
newer edit wins, the later use is kept, a deletion wins over older edits. A restore from backup brings deleted runs back.

## Not included

Racing a recorded route on the map.
