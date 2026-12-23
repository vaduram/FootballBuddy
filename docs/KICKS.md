# Kicks from the wrist

Only with "Collect kick data" on (Settings, off by default). No extra sensor: the 800 Hz accelerometer the kick data already uses
(Series 8, Ultra and newer), only while a workout session runs.

## Kick recordings
"Record kicks" on the watch: 3 minutes of one kind of kick with the player's own count (`KickRecording`). After the player saves
the count, the watch shows "Strong kicks found: N" next to it, and the file carries the times (`strongKicks`). The count comes
after, not before, so it cannot steer the player's own.

## Strong kicks (`StrongKickDetector`)
Long passes and shots together: the size of the peak does not tell them apart (8.5 g for shots, 8.2 g for long passes).
The course of the movement (rotation and acceleration 0.8 s before to 0.4 s after) may: a first test on 27 kicks of one player
looks promising, but it needs new recordings and other players before the app shows it.
Short passes are not found: at the wrist they look like running.

On a 10 ms envelope of the peak |a| and of the jolt (rms of the change from one 800 Hz sample to the next), with local peaks of
at least 2 g kept at least 0.35 s apart, the largest first, a strong kick is a peak that:

- is at least 5.5 g and at most 15 g (above: a knock or a clap);
- is at least 1.8 times the median of the other peaks within 3 s either side (2 g when there are none);
- has a jolt of 0.12 to 0.65 g within 0.08 s;
- has at most 5 other peaks of 3 g or more within 3 s either side.

Kicks closer than 1 s are one, the larger. Two strikes of similar size less than 1 s apart with nothing else around are
each other's median, so neither counts. The thresholds hold for 800 Hz; faster streams are compared over the same 1.25 ms,
slower ones were never measured (no watch delivers them to the detector). Rotation is not used. The detector streams in constant memory and returns a kick
about 4 to 5 s after it happened; the rest comes when the stream stops.

In a session the times are stored in `SessionRecord.strongKicks` (journal and backup keep them): `nil` when the detector did not
listen, empty when it found none. Kicks in a pause or a break are dropped. The iPhone's summary shows "Strong kicks (estimate): N".
No score, trend, load or advice uses it, and the "Full recording for analysis" file leaves the times out.

With collection on, the 800 Hz stream now runs for the whole session; it used to stop once the 500 candidate windows were full.
The effect on the battery is not measured.

## Evidence
The project's own recordings, not a study: one player, one afternoon, watch on the left wrist, truth taken from the kick's sound
in a video. The recordings are not in the repository.

| Recording (3 min) | Found |
|---|---|
| Shots | 14, 13 with a loud kick sound (the 14th confirmed on the video frame) |
| Long passes | 13, 11 with a loud kick sound |
| Dribbling and running | 1, false |
| Short passes | 1 (short passes cannot be found this way) |

The Swift detector gives the same times as the script the rule was found with.

## Limits
- The thresholds were chosen on the same recordings, so the accuracy on new data is unknown and likely lower.
- Another player, the right wrist, another watch position or surface: not tried.
- A match was not recorded: tackles, falls, throw-ins, goalkeeping and celebrations may count as kicks. No false-alarm rate for
  a match is known.
- The player's own counts of these recordings are not reliable (counting while kicking did not work), so the share of missed
  kicks is not known.
