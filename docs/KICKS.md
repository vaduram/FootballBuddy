# Kicks from the wrist

Only with "Collect kick data" on. No extra sensor: the 800 Hz accelerometer (Series 8, Ultra and newer), only while a workout
session runs.

## When it is on
While the app is in testing, collection is on by default (decision of 23 Dec 2026), for new and existing installs:

- The iPhone shows a card once, only when the watch has reported the sensor: what is kept, where, that it uses more battery,
  "OK" or "Turn off". Until it is answered, nothing is collected under the default.
- `AppSettings.kickDataChoice` holds the player's own choice (the switch, "Turn off"); `nil` follows `kickDataDefault`. An explicit
  "off" is never overwritten, also not by a restore. Settings saved before the choice existed: "on" counts as the player's choice,
  "off" may only have been the old default, so the card asks.

## What a session keeps
- General windows: 2 s around any peak of 3 g, at most one a second, at most 25 in each 5 minutes and 500 in a session. Without
  the 5-minute share, running fills 500 in about a quarter of an hour (estimate); with it they last at least 100 minutes of play.
  25 and 5 minutes are a design choice.
- Strong-kick windows: 2 s around every strong kick, room for 300 of their own. The detector answers 4 to 5 s late, so
  `StrongKickTracker` keeps the last 10 s of raw samples. A kick whose seconds a general window already holds is not stored again.
- The strong kick times, the wrist and the watch model.

## Sharing
Settings, "Share collected kick data": one JSON file (`KickDataExport`) with the kick recordings and the sessions' windows and kick
times: when it was recorded, match or training, wrist, watch model and a random player number (made at the first share, removed by
"Delete all data"). No name, date of birth, place, heart rate or session title. The app sends nothing by itself; the data leaves the phone only by this share or
into the folder the player chose (below). The iPhone's own backup holds the windows;
the app's backup file does not (only the strong kick times), so a restore on a new iPhone does not bring them back.

## Send automatically
The row under the share: the player picks a folder once (usually one the owner shares with them in iCloud Drive, see
[KICKS_FOLDER.md](KICKS_FOLDER.md)). Choosing it is the consent; before that nothing is written. Works only while collection is on.

- One file per session with wrist windows and per kick recording (`KickDataExport`), named
  `kick-<player number>-<yyyyMMdd-HHmm UTC>-<short id>.json`; writing again replaces it. A session with only strong-kick times
  (restored from a backup) is not sent, so it cannot replace a full file.
- Written after a session or recording arrives from the watch (also with the app in the background, AUTOMATION.md §3c), at app
  start, when the app comes to the front and in the background refresh, one after another, off the main thread. What fails stays waiting; no alert.
- `KickFolder.json` in Application Support holds the bookmark and the ledger (`KickFolderState`); it is in no backup file of the
  app. Choosing a folder starts a new ledger. "Turn off" and "Delete all data" forget both; files in the folder stay.
- The app only knows it wrote the file. It cannot tell whether iCloud uploaded it or the owner got it.
- APIs: the folder picker's security-scoped URL, a bookmark, `NSFileCoordinator`
  ([Apple: Providing access to directories](https://developer.apple.com/documentation/uikit/providing-access-to-directories)).
  Not confirmed there or on a device: the behaviour after the share is revoked or the folder deleted, and writing while the app
  is in the background.

## Size
Worst case for one match (500 general and 300 strong-kick windows, cut from one player's recordings, measured with
`CompactSessionCodec` and `KickDataExport` on 23 Dec 2026): about 4.7 MB in the watch's journal, 6.3 MB as the session
file and in the shared export, about 4.2 MB compressed for the transfer to the iPhone (measured with zlib; the app uses
LZFSE, not measured). In the app's backup file the windows would add as much per match and pass the 64 MiB restore limit
after about 15 matches, so they are left out of it.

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
No score, trend, load or advice uses it, and the "Full recording for analysis" file leaves the times, their windows and the wrist out.

With collection on, the 800 Hz stream runs for the whole session. The effect on the battery is not measured.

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
