# Edit of a recording after the match (package D1)

State: 20 Dec 2026, branch `feature/record-trim-and-stretches`. Decisions C16 (several stretches on the pitch), C24 (trim the recording before new metrics) and P28 (several stretches yes, no bench mode) of `decisions/odpovedi-reserse-2026-12-19.md`. Report chapter 6.3 row 3, chapters 4.4 and 4.7. Code: `RecordingEdit.swift`, `RecordingEditHints.swift`, `RecordingEditStrings.swift`, `iOSApp/RecordingEditViews.swift`, `WatchApp/WatchViews.swift` (`ControlsView`, `MetricsView`).

## 1. What the player can do

After a match (and after a training: it costs nothing) the player opens "Edit recording" from the end of the session summary (a match with time off the pitch or an edit shows its stretches in a card on top, with the same link) and can:

1. move the start of the match later (trim the beginning);
2. move the end earlier (trim the end);
3. move the end of a half and the start of the next half;
4. add time off the pitch inside a half (from, to): the stretch is split in two;
5. remove a time off the pitch (join two stretches of the same half);
6. go back to the recording from the watch.

The app never edits by itself. When the recording begins or ends with several minutes of standing or walking it offers "Trim to hh:mm?"; the player confirms. Nothing is trimmed by the app.

## 2. What is stored

- `SessionRecord.intervals` holds the stretches on the pitch the analysis reads. After an edit it holds the edited ones.
- `SessionRecord.watchIntervals` (optional) holds the stretches the watch recorded, from the first edit on, so "Back to the recording from the watch" always works. An unedited record stores nothing new (the key is absent in the JSON). Going back, or editing until the stretches equal the watch's, removes it.
- The samples (GPS, heart rate) and the marks (goals, shots, long passes) are never changed, moved or deleted. A mark outside the stretches stays.
- The watch keeps no readings while paused or between halves, so a stretch can only be extended where readings exist (`RecordingEdit.sampleToleranceSeconds`); otherwise the edit can only shorten or cut out.
- A watch that sends the same session again (it does until the phone confirms) does not undo the edit: `SessionLibrary.ingest` keeps the saved `intervals` and `watchIntervals`.

## 3. Rules (`RecordingEdit.Basis.validate`)

- Stretches are ordered, do not overlap and stay inside the time the watch recorded (first to last reading, and its own stretches).
- No stretch the edit makes or changes is shorter than `minimumStretchSeconds` = 60 s. **Our choice**, not a measured limit. A stretch the watch itself recorded shorter stays as it is.
- Every half keeps at least one stretch; an edit that leaves none is refused. The halves are those the player had before the step, or the watch's own: a match the player split into halves after an edit ("Split into halves", `HalfTimeFinder`) has more halves than the watch recorded and stays editable, and the way back stays open (review 20 Dec 2026).
- A time counts as recorded when a reading lies within `sampleToleranceSeconds` = 10 s of it and no two neighbouring readings are further apart. **Our choice** (GPS once a second, heart rate every few seconds).

## 4. The numbers after an edit

The session is analysed again from the edited stretches by the path the app uses when the details change (`SessionLibrary.save`, with the stored anchors): `SessionLibrary.editRecording`. **`SessionSummary.currentAnalysisVersion` stays 16**: no stored value changes its definition, one record gets new input.

| Value | After trimming the end | After trimming the start | After time off the pitch in the middle |
|---|---|---|---|
| Active seconds, played minutes (`SeasonCalculator.playedMinutes`) | shorter | shorter | shorter |
| Distance, high-speed running, sprints, per-minute numbers | from the stretches only | from the stretches only | from the stretches only |
| Load (effort × `SessionDuration.recorded`, P13/Q1) | shorter (minutes end at the last stretch's end) | **unchanged** (minutes count from the session start to the end of the last stretch) | unchanged (the whole recorded session) |
| Per-90 numbers, card, comparison | use the played minutes; under `minimumAppearanceMinutes` (30) the match is left out | same | same |

The start-trim result differs from what one might expect ("trimming the beginning changes the minutes of the load"): `SessionDuration.recorded` is `max(active seconds, end of the last stretch)`, so a later start does not change it. It was not changed here (the package says to follow the definition as it is). If the player should see the load fall after a start trim, the definition would have to count from the first stretch's start, which changes a stored value (analysis version 17); that is a product decision, not made here.

`MatchDiary.minutesPlayed`: the app cannot tell minutes filled from the recording (`MatchDiaryPrefill.prefill`) from minutes the player typed, so the diary's minutes are left alone. The edit screen shows the new minutes on the pitch next to the diary's, and says the diary is not changed there. `SeasonCalculator.minutes(of:)` (season totals) still reads the diary; the per-90 numbers, the card and the comparison read the played minutes, which follow the edit.

The workout in Apple Health keeps its original length: the app does not rewrite Health.

## 5. What leaves the device

Nothing new. The edited stretches are what the player sees, so the shared recording ("Full recording for analysis", `SessionRecord.forSharing`) carries `intervals` as they are after the edit and **not** `watchIntervals` (the watch's original stretches stay on the device and in the player's own backup). GPX carries the fixes inside the edited stretches (`GPX.export`), as before. The player's own backup (`.footballbuddy`) carries both: the compact codec keeps the metadata as JSON, so no format changed. An older app reads a new backup without error and shows the edited stretches, without the way back (it ignores the unknown key). Community totals (dormant) are built from the summaries, so they would carry the edited minutes; the stretches themselves are not in them.

## 6. The offer to trim (`RecordingEditHints.trims`)

Needs GPS. In the stretches the speed is averaged per 10 s; a window under `standingSpeed` = 1.5 m/s (5.4 km/h) counts as standing or walking. A run of such windows of at least `standingMinutes` = 5 min at the start or at the end of the recording is offered as a trim to where the movement begins or stops. Both numbers are **our choice**. No offer for a goalkeeper, who may stand for minutes in play, and none that the rules above would refuse.

## 7. On the watch

During a match the control that stops the clock reads "Off the pitch" and, while off, "Back on" (`RecordingEditStrings.offThePitch`, `.backOn`); the line under the distance reads "Off the pitch" while it is on. In a training it still reads Pause and Resume. After "Back on" the same half goes on with a new stretch (`SessionRecorder.resume`). The control is always there in a match: no flag "rolling substitutions" per competition (our choice). The texts name no national association: the substitution rules differ by country and only the Czech and the German ones were checked.

## 8. Not done here

A bench mode with advice, top-up load for substitutes, warm-up before coming on, comparison of substitute appearances, import from Apple Health, the match-day flow, the half-time screen. The 60-minute limit for references belongs to package B7b.
