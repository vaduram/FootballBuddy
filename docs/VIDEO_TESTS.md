# Camera tests: countermovement jump and 30 m sprint

Status: built on `feature/video-jump-sprint`, 2026-11-29 (plan slices 1 and 2 of
[research/VIDEO_ANALYSIS.md](research/VIDEO_ANALYSIS.md), which has the sources and evidence labels).
**Verified:** AppCore logic with Swift Testing (synthetic signals, the published shorts example).
**Not verified:** anything on a real phone: camera formats, Vision on real clips, detection accuracy, the watch clap
sync. [Inferred] marks app defaults that no source gives.

Code: AppCore `VideoTests.swift`, `JumpAnalysis.swift`, `SprintAnalysis.swift`, `SprintWatchStart.swift`,
`VideoTestStrings*.swift`; iPhone `iOSApp/VideoTests/`, `AppModel+VideoTests.swift`. Results live in the app store
(`SwiftDataStateStore`, key `videoTests`) and in backups (section 30). Entry points: Trends → Fitness test →
Camera tests, and the workout library's *Top speed* and *Acceleration* goals. Demo screens: `jumptest`, `sprinttest`.

## Privacy

Everything runs on the phone (Vision body pose, `VNDetectHumanBodyPoseRequest`). The movie is a temporary file,
deleted after the analysis, on retake and on cancel; it is copied to Photos only when the player taps
"Save video to Photos" (add-only access). No audio is recorded, so no microphone permission. Only numbers are
stored: frames, crossing times, start, clap time, body mass and height.

## Jump test (CMJ)

1. Phone on the ground or a low step, 2–3 m to the side, filming side-on; whole body and feet in the picture.
2. Tap *Record*: 5 s countdown with beeps, a start beep, then 4 s of slow motion (highest rate up to 240 fps).
3. Hands on hips, dip and jump; legs straight in the air, land on the balls of the feet.
4. The phone finds take-off and landing, shows the height and a frame scrubber for both frames; the player keeps the
   jump or retakes it. Three jumps; the best counts.

**Height:** h = g·t²/8 from the flight time (My Jump; Balsalobre-Fernández et al. 2015: ICC 0.997, bias
1.1 ± 0.5 cm vs force plate). One frame changes h by g·t/(4·fps), about 0.5 cm at 240 fps.

**Detection** [Inferred]: ankle midpoint height along the body's up axis (ankles → hips), so the phone may be held
either way. A parabola through the clearly airborne part gives the flight velocity line (and the image scale, since
it falls with g). Take-off is where the line through the push-off velocities (30–70 % of the flight line's speed)
meets it; landing likewise with the landing deceleration. On synthetic jumps: ±1 frame clean, ±3 frames with 4 mm
keypoint noise. If the implied hip-to-ankle length is not 0.6–1.2 m, the legs were bent in the air (a known flight-time
error) and the app says so. Frame differencing of the feet region was not built; Vision has no toe points.

**Trend:** latest best vs the mean of up to 3 earlier tests in 12 weeks. Probable change beyond 2.8 % (single-trial
CV, Markovic et al. 2004), clear beyond 5.6 % (2×; Haugen & Buchheit 2016, Fig. 2 logic) [Inferred transfer].

## 30 m sprint

**Setups** (`SprintSetup`):
- *Whole 30 m*: flat markers on the running line every 5 m (F–v profile) or 10 m (no profile: Morin's spreadsheet
  needs ≥ 4 splits); phone side-on at 15 m, landscape, level at hip height. The app computes the distance from the
  chosen camera's field of view so 0–33 m fit (`SprintPlacement`): about 26 m for a 64° wide camera, about 12 m for a
  108° ultra-wide. The sprint prefers the widest camera that still films ≥ 120 fps.
- *Finish zone*: phone at 25 m, sees 20–30 m. Gives top speed; the 30 m time needs the watch's start.

**Player steps:** set up markers → choose setup, spacing, "I'm wearing the watch", body mass and height (for air
resistance) → place the phone as told → *Record* → walk to the start, (clap once in view if wearing the watch), stand
still 2 s, sprint through 30 m → *Stop* → tap each marker on the first frame in order → the phone finds the run
(30 fps pass), times it (full rate in the run window, crop following the runner because a runner 25 m away is only
~100 px tall), shows splits; with the watch the player confirms the clap frame → *Save*.

**Timing:** the torso point (Vision root/hip centre) crosses each marker's line; lines are perpendicular to the lane
in the picture, right when the runner runs over the markers (same depth as the torso). Crossing times are interpolated
between frames and must hold for 0.1 s. Movement start from video: the torso leaves its still band; for a forward
start √displacement is extrapolated to zero, a lean back counts as the start [Inferred].

**Results:** split and segment times, segment speeds, top speed = fastest segment not starting at 0 m, 30 m time.
**F–v profile** (Samozino et al. 2016): fit v(t) = vmax(1 − e^(−t/τ)) to the split times (least squares on time,
as shorts' `model_timing_gates`); F(v) = m(vmax − v)/τ + k·v², k = ½ρ·Af·0.9, Af = 0.2025·h^0.725·m^0.425·0.266;
F0 = m·vmax/τ, V0 = root of F(v) = 0, Pmax = F0·V0/4, Sfv = −(F0/m)/V0. Tests reproduce the shorts site example
(Kimberley: MSS 8.591, TAU 0.811; F0 635 N, V0 8.85 m/s, Pmax 1405 W at 60 kg, 1.70 m). No profile with RMSE > 0.06 s.
With a video start the profile is shown **approximate** (Stockdale et al. 2025: misjudged onset inflates F0, lowers V0).

**Trend:** same setup, spacing and kind of start only; mean of up to 3 earlier tests. 30 m time: typical error 2.0 %
(1.9 % for 20 m in Haugen & Buchheit 2016 Table 2 plus ~0.7 % automatic video timing) [Inferred]; top speed 2.9 %
(MSS, same table); smallest worthwhile change 1 %. Probable beyond the typical error, clear beyond twice it.

## Start from the watch

The watch already keeps 800 Hz accelerometer windows (±1 s) around every burst above 3 g while a session runs with
kick data on (Series 8 / Ultra and newer). A clap and the first sprint steps both make such bursts. The phone's and
the watch's clocks are not known to agree to 10 ms, so the **clap** ties them: start on the video clock = clap video
time + (watch onset − watch clap spike). The clap spike must lie within 2 s of where the clocks put it; the onset
0.5–30 s after the clap and before the first marker crossing; it must agree with the video start within 0.5 s,
otherwise the video start stays [all Inferred]. Onset = the last moment before the burst that the smoothed |a| − 1 g
was inside the stance band (mean + max(4 SD, 0.08 g)). The refinement runs when the watch session reaches the phone
(or at save if it is already there); the result says why the watch start was not used. A start beep was considered
but the watch cannot hear the phone, so it does not sync clocks. Fallback: the video start.

## Top speed and MSS

A camera top speed (fastest segment, km/h) joins the personal MSS only when it agrees with the GPS
(`VideoSprintMSSRule`): at least 3 sessions with a GPS top speed in 12 months, and the camera value within 90–108 %
of the GPS robust top speed. Why: the zones are applied to 1 Hz GPS speeds, which under-read sprints, so a much higher
camera value would lift the sprint threshold above what GPS can show; 108 % is FITNESS.md §2.9's plausibility bound,
90 % allows a 30 m run that ends before top speed [Inferred]. A counted test joins the GPS values as one more session
(MSS stays the second best, so one test never sets it alone) and calibrates the MSS for zones before 5 GPS sessions
("≥ 5 good-GPS sessions or 1 guided sprint", FITNESS.md §2.9). New sessions use it; old sessions keep their stored
thresholds.

## Limits and open points

- Nothing here ran on a real phone yet: the 240 fps format choice, the ultra-wide at 240 fps, Vision on a small
  distant runner, the crop, the clap frame, the watch's 3 g windows around a sprint start and a clap.
- Detection thresholds were tuned on synthetic signals only; a small set of real clips with manual frame picks (or a
  contact mat / photocells) is needed to measure the real error.
- Lens distortion and a phone that is not level move the marker lines; the app does not check the level.
- Temperature for air resistance defaults to 20 °C (the weather lookup is not wired here).
