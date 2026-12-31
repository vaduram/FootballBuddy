# Camera tests: countermovement jump and 30 m sprint

Status: built on `feature/video-jump-sprint`, 2026-11-29 (plan slices 1 and 2 of
[research/VIDEO_ANALYSIS.md](research/VIDEO_ANALYSIS.md), which has the sources and evidence labels).
**Verified:** AppCore logic with Swift Testing (synthetic signals, the published shorts example).
**Not verified:** detection accuracy, Vision on real clips, the watch clap sync. [Inferred] marks app defaults that
no source gives. The first real sprint test (23 Dec 2026) saved no result; what changed after it is in
[30 m sprint](#30-m-sprint).

Code: AppCore `VideoTests.swift`, `JumpAnalysis.swift`, `SprintAnalysis.swift`, `SprintWatchStart.swift`,
`SprintMotion.swift`, `SprintTechnique.swift`, `VideoTestStrings*.swift`, `TechniqueStrings.swift`; iPhone `iOSApp/VideoTests/`,
`AppModel+VideoTests.swift`. Results live in the app store
(`SwiftDataStateStore`, key `videoTests`) and in backups (section 30). Entry points: Trends → Fitness test →
Camera tests, and the workout library's *Top speed* and *Acceleration* goals. Demo screens: `jumptest`, `sprinttest`,
`sprintmarkers` (the marker editor on a drawn picture).

## Privacy

Everything runs on the phone (Vision body pose, `VNDetectHumanBodyPoseRequest`). The movie is a temporary file,
deleted after the analysis, on retake and on cancel (also when the player cancels while it is still recording, counting
down or analysing, and the copy to Photos finishes first); a movie a killed test left behind goes at the next launch
(`TemporaryExports`). It is copied to Photos only when the player taps "Save video to Photos" (add-only access); with
iCloud Photos on, Photos then uploads it like any other video (a system setting the app does not control). No audio is recorded, so no microphone permission. Only numbers are
stored: frames, crossing times, start, clap time, body mass and height.

A sprint clip can also be chosen from the library (*Choose a video*, `PhotosPicker`, no photo permission: the system
picker hands the app only that video). The app works on a temporary copy named like a filmed clip, so it is deleted at
the same moments, also by `TemporaryExports` at the next launch. The original stays in Photos untouched.

## Jump test (CMJ)

1. Phone on the ground or a low step, 2–3 m to the side, filming side-on; whole body and feet in the picture.
2. Tap *Record*: 5 s countdown with beeps, a start beep, then 4 s of slow motion (highest rate up to 240 fps).
3. Hands on hips, dip and jump; legs straight in the air, land on the balls of the feet.
4. The phone finds take-off and landing, shows the height and a frame scrubber for both frames; the player keeps the
   jump or retakes it. Three jumps; the best counts. When nothing was found, both marks start on the same frame
   (0 cm, "Use jump" off) until the player sets them (`JumpDetection.reviewMarks`); before 2 Dec 2026 they started a
   sixth of the clip apart, which read as a plausible 54.5 cm that could be kept untouched.

**Height:** h = g·t²/8 from the flight time (My Jump; Balsalobre-Fernández et al. 2015: ICC 0.997, bias
1.1 ± 0.5 cm vs force plate). One frame changes h by g·t/(4·fps), about 0.5 cm at 240 fps.
The flight time is the difference of the two frames' own presentation times (`JumpTrial.takeOffTime`/`landingTime`), so a
frame the camera dropped inside the flight does not shorten it; the frame scrubber shows the frame at that time. Trials
saved without the times (older ones) use index ÷ nominal rate.

**Detection** [Inferred]: ankle midpoint height along the body's up axis (ankles → hips), so the phone may be held
either way. A parabola through the clearly airborne part gives the flight velocity line (and the image scale, since
it falls with g). Take-off is where the line through the push-off velocities (30–70 % of the flight line's speed)
meets it; landing likewise with the landing deceleration. On synthetic jumps: ±1 frame clean, ±3 frames with 4 mm
keypoint noise. If the implied hip-to-ankle length is not 0.6–1.2 m, the legs were bent in the air (a known flight-time
error) and the app says so. Frame differencing of the feet region was not built; Vision has no toe points.
The jumper is the tallest person (hips to ankles) where someone is first seen, then followed by the hips from frame to
frame (`JumpSeries.jumper`), so a bystander in the picture never takes over; until 2 Dec 2026 each frame took whoever
showed the most joints. The scrubber asks the movie for the middle of each frame, so rounding the time to 1/600 s
never shows the frame before.

**Trend:** latest best vs the mean of up to 3 earlier tests in 12 weeks. Probable change beyond 2.8 % (single-trial
CV, Markovic et al. 2004), clear beyond 5.6 % (2×; Haugen & Buchheit 2016, Fig. 2 logic) [Inferred transfer].
**Research note (Dec 2026, topic 07, confidence medium):** Markovic et al. 2004 measured the CV between trials in one session (2.4–4.6 % across jumps, [abstract](https://pubmed.ncbi.nlm.nih.gov/15320660/)), not between days. Between weeks My Jump showed a typical error of 4.6 % in men and 7.5 % in women (cited in [Pueo et al. 2023](https://doi.org/10.5114/biolsport.2023.118023)). The research suggests thresholds of about 5 % / 10 %, or a personal typical error from the first tests. The code still uses 2.8 % / 5.6 % (`JumpTrend.typicalErrorPercent`); changing them needs code (decision C7).

## 30 m sprint

**Setups** (`SprintSetup`):
- *Whole 30 m*: splits every 5 m (F–v profile) or 10 m (no profile: Morin's spreadsheet
  needs ≥ 4 splits; the research found this stricter than needed: 10, 20 and 30 m are enough for the profile in team-sport athletes, [Haugen et al. 2020](https://doi.org/10.1519/JSC.0000000000002890), abstract only; the code still requires ≥ 4 splits, changing it needs code, decision C7); phone side-on at 15 m, landscape, level at hip height. The app computes the distance from the
  chosen camera's field of view so 0–33 m fit (`SprintPlacement`): about 26 m for a 64° wide camera, about 12 m for a
  108° ultra-wide. The sprint prefers the widest camera that still films ≥ 120 fps.
- *Finish zone*: phone at 25 m, sees 20–30 m. Gives top speed; the 30 m time needs the watch's start.

**Markers.** Only two things on the ground are needed: at 0 m and at 30 m (finish zone: 20 m and 30 m), measured by
tape or steps; pitch lines help (the penalty area is 16.5 m deep,
[IFAB Law 1](https://www.theifab.com/laws/latest/the-field-of-play/)). The splits every 5 or 10 m are computed lines,
not markers. On a frame of the clip (a slider picks it, if somebody covers a marker) the two markers lie already
placed at 20 % and 80 % of the width; the player drags each by a handle below the point, with a 3× magnifier above
the finger, and moves the chosen one by single video pixels with arrow buttons (VoiceOver: adjustable handles). The
lines every 5 m are drawn on the picture so a bad fit shows. An optional middle marker (15 m, finish zone 25 m) is
for a phone that does not stand square to the lane: with it, positions come from the 1-D projective map through the
three points (exact for a flat lane seen in perspective), otherwise they are linear (`LaneMapping(points:)`).

**Player steps:** set up → choose setup, splits, "I'm wearing the watch", body mass and height (for air resistance;
body mass is pre-filled from the scale or the previous test, and under 18 it is neither shown nor asked for, the
after-training card's rule from BODY_COMPOSITION.md §4: the model then uses 75 kg for the air resistance and the
profile shows N/kg and W/kg without newtons and watts) → *Next*, place the phone as told → *Record* → walk to the start
(clap once in view if wearing the watch), stand still 2 s, sprint through 30 m → *Stop*; or *Choose a video* → place
the markers → the phone finds the run and times it → check the splits (with the watch also the clap frame) → *Save*.
When the analysis fails, the clip is kept: *Adjust the markers* goes back to them as they were, *Retake* deletes it.
The reason is shown: nobody ran the whole lane, or the times are not a plausible run.

**Finding the runner** (`LaneMotion`, since 23 Dec 2026). Before, the app followed the person nearest the start marker
in the first frame; a friend standing near the start would be followed instead of a runner who walked in later. Now
the runner is whoever moves down the whole lane:
- A band from 2.3 m above to 0.3 m below the marker line is read from the luma plane at about 23 samples per metre,
  about 15 times a second, and compared with the frame 0.1 s earlier; changed samples (more than 14 grey levels) are
  counted per column. This needs a phone that stands still.
- Dynamic programming over (time, metres) finds the path of most movement from the start to past the last marker at
  2–12 m/s. It is no run when under 75 % of the path shows movement, when it has a still stretch longer than 3 m, or
  when it averages under 2 m/s [all Inferred].
- Vision then searches a crop around that path, and the body track is seeded a third of the way down the lane and
  followed both ways, so somebody standing at the start is not picked up.
- Where Vision finds nobody at a line, the time comes from the centre of the moving shape; with fewer than two body
  times it times every line. The result is then marked **less accurate** (`SprintTest.approximateTiming`). The
  movement start still needs the body pose: without it there is no 30 m time, only segments (or the watch's start).

**Verified:** Swift Testing with synthetic column data (a runner; a bystander moving near the start; the runner
walking in first; nobody; somebody jogging back; stopping half way; running right to left), synthetic perspective
points, and band sampling in all four frame orientations. The motion search was first tried as a script on one real
30 fps clip. **Not verified:** the iPhone code on a device (reading the frames, the picker, the editor's gestures),
more than one real clip, other light, wind moving the background or camera shake, the accuracy of the shape times
(their bias against body or photocell times is unknown), and slow-motion videos from the library: an exported slow
motion may have stretched time, which the app cannot detect (times that are too slow end as implausible).

**Timing:** the torso point (Vision root/hip centre) crosses each marker's line; lines are perpendicular to the lane
in the picture, right when the runner runs over the markers (same depth as the torso). Crossing times are interpolated
between frames and must hold for 0.1 s. Frame times are the frames' own presentation times (`FrameClock(times:fps:)`),
so a frame the camera dropped does not shift every later crossing (before 2 Dec 2026: index ÷ nominal rate). A clip
under 100 fps shows that a crossing time can be off by one frame (1/fps s). The clap
scrubber opens on the found clap, also when it came in the first 1.5 s (`SprintDetector.clapScrubber`).
Movement start from video: the torso leaves its still band; for a forward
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

- Only one real run was tried (above); not checked on devices: the 240 fps format choice, the ultra-wide at 240 fps, Vision on a small
  distant runner, the crop, the clap frame, the watch's 3 g windows around a sprint start and a clap.
- Detection thresholds were tuned on synthetic signals only; a small set of real clips with manual frame picks (or a
  contact mat / photocells) is needed to measure the real error.
- Lens distortion and a phone that is not level move the marker lines; the app does not check the level.
- Air resistance takes the temperature of a session that covers the test (the player's own value, else the
  looked-up weather); without one it stays 20 °C. The profile card says which, and names the weather service of a
  looked-up value.

## Technique hints (beta)

Status: built on `feature/sprint-technique`, 2026-11-29 (plan slice 3 of
[research/VIDEO_ANALYSIS.md](research/VIDEO_ANALYSIS.md)). **Verified:** AppCore with simulated side-on runners
(`VideoTechniqueTests`: hint, no hint, both running directions, a tilted phone, 120 and 240 fps, 3 px keypoint noise,
every notice). **Not verified:** Vision on real sprint clips, the touchdown frames it picks, and agreement with a coach
scoring the same video. Sources were checked on 29 Nov 2026; [Inferred] marks app defaults no source gives.
Measures shown without judging them (contact and flight time, foot at touchdown, trunk in the first steps) and the
answer to "isn't the ankle position important?" were added on `feature/sprint-technique-2`, 2026-11-30, verified the
same way (simulated runners only); sources checked on 30 Nov 2026.

### What the app judges and shows

| Item | Shown as | Rule |
|---|---|---|
| Foot lands in front of the knee (S-MAS "shin angle") | **Hint**, medium or high confidence | Touchdowns with the hip between 20 and 30 m. Shin angle = knee→ankle line against the picture's vertical; the hint when the median over ≥ 3 measured steps is over 5° with the ankle in front, in ≥ 60 % of them [Inferred]. |
| Foot ahead of the hips at touchdown | Number in the hint (cm) | Hip centre to ankle along the lane. Not a trigger: the hip centre stands in for the centre of mass and the ankle for the contact point. |
| Step rate, step length, trunk lean at touchdown | Numbers, "not judged" | Step rate from touchdown to touchdown (0.15–0.45 s apart; skipped when toe-off came more than 0.25 s before the next touchdown found, i.e. a contact in between was missed [Inferred]), length = zone speed / rate, trunk = hip centre → Vision neck. |
| Foot at touchdown, ground contact and flight, trunk in the first steps | Rows "Measured, not judged" with confidence | See [Measured, not judged](#measured-not-judged). |

- At most three hints per video (`TechniqueAnalyzer.maxHints`); today one check can fire.
- Confidence [Inferred]: **high** with ≥ 4 steps, ≥ 75 % showing it, median ≥ 10°, hip-to-ankle ≥ 140 px and ≥ 80 % of
  zone frames with clear joints; otherwise **medium**. Anything weaker gives no hint.
- No hint, with the reason shown, when: the analysed rate is under 100 fps; the 20–30 m part is not seen; hip-to-ankle
  is under 100 px [Inferred; the whole-run picture at 1080p gives about 50 px, so technique needs the finish-zone setup];
  under half the zone frames have hip, neck, a knee and an ankle at Vision confidence ≥ 0.5 [Inferred]; fewer than 3
  touchdowns are found or measured.
- Touchdown [Inferred]: the lower ankle (Vision's left and right swap from the side, so no labels) counts as planted
  while it moves along the lane at under a quarter of the hip speed (±20 ms window); a planted run of 0.05–0.30 s is a
  contact; touchdown is its first frame that is not more than 3 cm above the contact's median ankle height. The stance
  knee: with both knees and both ankles seen, the knee–ankle pairing whose longer shank is shorter, else the knee nearest
  the planted ankle. At touchdown the swing knee can be as near the planted ankle as the stance knee ("knees together"),
  where "nearest knee" picked the wrong leg on the simulated runner (found 30 Nov; the first version used it). Axes come
  from the placed markers, so a tilted phone does not tilt the angles. When filmed at 240 fps the app reads 20–30 m again at the full rate (the run pass reads every second frame).
- Speed reasons shown in the app: Hunter et al. 2005 and Clark et al. 2025 (below). The cue ("step down under the hips",
  the foot coming down and back just before landing) is coaching language for the "active touchdown" Hunter et al.
  describe; no source tested it. It is an internal focus (a body part); the research (topic 23, confidence low to medium) favours an external wording, e.g. "push the ground back under you": in sprinting an external focus was slightly faster in less experienced runners (ES 0.22) and an internal one was not better in any reviewed study (Porter et al. 2015; Benz et al. 2016, via secondary sources), but the effect is small and disputed ([McKay et al. 2024](https://sportrxiv.org/index.php/server/preprint/download/304/version/396/612/550), secondary source). No speed gain can be promised. Hints never talk about injuries (`TechniqueLocalizationTests`).
- Only numbers are stored: the hint, the medians and a stick figure of the example touchdown (joint positions in metres
  from the hip). The review screen opens the clip at that frame (frame scrubber); after saving, the clip is deleted as
  before and the results screen draws the stick figure.

### Measured, not judged

Numbers the camera can measure but no source turns into a cue, or the camera cannot measure well enough to judge.
Each has a confidence [all rules Inferred] and opens a sheet: the numbers, the frame (the clip on the review screen,
else the stored stick figure: touchdown and toe-off side by side for the contact, a dashed vertical through the knee
for the shin, up from the hip for the trunk), how it is measured, what studies say, the confidence. Code:
`TechniqueAnalyzer.touchdownMeasure`, `contactMeasure`, `startLean`; stored as `SprintTechnique.measures` (optional,
so tests saved before it decode).

| Measure | Where | Rule | Confidence |
|---|---|---|---|
| Foot at touchdown | 20–30 m, only when the foot-ahead hint does not fire | Median shin angle and median ankle ahead of the hips over ≥ 3 measured steps (as the hint) | High: ≥ 4 steps, hip–ankle ≥ 140 px, ≥ 80 % clear frames; else medium |
| Ground contact and flight | 20–30 m | Contact = touchdown → toe-off, flight = toe-off → next touchdown (steps 0.15–0.45 s apart, flight ≤ 0.25 s: a longer one spans a missed contact [Inferred]); medians over ≥ 3 contacts of 0.06–0.25 s; flight needs ≥ 2; the toe-off figure is kept only with its touchdown figure | High: ≥ 4 contacts, analysed at ≥ 200 fps, hip–ankle ≥ 140 px, ≥ 80 % clear, ≥ 75 % of contacts within 20 ms of the median; else medium |
| Trunk in the first steps | Whole run, hips 1–5 m | Median over the frames of hip centre → neck against the vertical from the markers; ≥ 8 frames with hip and neck at ≥ 0.5, covering ≥ 60 % of 1–5 m, ≥ 50 % of the zone's frames clear, trunk ≥ 25 px | High: trunk ≥ 50 px and ≥ 80 % clear; else medium (the 1080p whole run gives about 30 px) |

- **Toe-off** [Inferred for sprinting]: the frame where the stance knee (hip centre–knee–ankle) is straightest, from
  40 % of the planted run (at least 30 ms after touchdown) until the stance ankle is 20 cm above where it landed or
  0.30 s; 3-frame median then 3-frame mean, a parabola for the sub-frame time; it counts only when the knee then bends
  by 4°. Peak knee extension is the best joint-centre toe-off rule in running gait ([Fellin et al. 2010, J Sci Med
  Sport](https://doi.org/10.1016/j.jsams.2010.03.006), abstract: 3.35 m/s, markers, 4.9 ms error overground), and
  [Young et al. 2023, Sensors](https://pmc.ncbi.nlm.nih.gov/articles/PMC9866353/) (methods read) found contacts from
  the BlazePose hip–knee–ankle angle of one iPhone (treadmill, 8–14 km/h; contact time error 11–14 ms, slightly
  short). Neither tested sprinting. The end of the planted ankle is not used: the heel rises while the toes still push,
  so the ankle moves before toe-off [Inferred].
- **Why no hints:** contact time is a result, not a cue: faster runners reach top speed by pushing harder into the
  ground, not by repositioning their legs faster ([Weyand et al. 2000, J Appl Physiol](https://doi.org/10.1152/jappl.2000.89.5.1991),
  abstract: 33 runners, 6.2–11.1 m/s, swing time did not vary with top speed); in 98 college athletes contact time,
  step rate, step length, flight length and duty factor correlated with top speed (0.51 ≤ |r| ≤ 0.78; the abstract
  gives no sign) and team-sport players at the same speed had longer contacts and shorter flights than track athletes
  ([Meng et al. 2024, Sports Biomech](https://doi.org/10.1080/14763141.2024.2423281), abstract). No source gave a cue
  that changes them. Trunk lean: sources conflict (below). Foot at touchdown: the hint rule covers it.
- Simulated runner (the swing knee now bends right after toe-off, the stance knee straightens until it): contact and
  flight within 1.5 frames at 240 and 120 fps, within 3 frames with 3 px noise; trunk lean within 1.5° on a 30 px trunk
  (2.5° with 3 px noise), both directions and a tilted phone. With every contact of one leg missed (that ankle under
  0.5 confidence, 4.6 steps/s) the first version showed a flight of about 0.33 s and 2.3 steps/s; now neither is shown
  (review, 1 Dec 2026).
- The results screen shows the latest whole run's trunk lean in the technique card when the card shows a finish-zone
  run (`VideoTestLog.startLeanTest`).

### The ankle and the foot (Martin, 30 Nov 2026)

"Isn't the ankle position important?" Short answer, medium-high confidence:

1. **Where the ankle lands is what the app already measures**, and it is the foot-related feature with the most
   evidence: ankle in front of the knee (shin angle, S-MAS item 10) and how far ahead of the hips it lands (Hunter et
   al. 2005; Clark et al. 2025). In acceleration, sprinters whose foot landed further behind the centre of mass (r =
   −0.672) and whose shank leaned further forward at touchdown (r = −0.764) had a better ratio of forces
   ([King et al. 2023, J Sports Sci](https://doi.org/10.1080/02640414.2023.2172797), abstract; 14 male sprinters from
   blocks).
2. **How the foot itself is angled cannot be measured with Apple Vision.** `VNDetectHumanBodyPoseRequest` returns 19
   joints (nose, eyes, ears, neck, shoulders, elbows, wrists, root, hips, knees, ankles;
   [docs](https://developer.apple.com/documentation/vision/vnhumanbodyposeobservation/jointname)),
   `VNDetectHumanBodyPose3DRequest` 17 (top and centre of the head, centre shoulder, shoulders, elbows, wrists, spine,
   root, hips, knees, ankles; [docs](https://developer.apple.com/documentation/vision/vnhumanbodypose3dobservation/jointname)),
   the iOS 18 Swift `HumanBodyPoseObservation` the same 19. No heel, toe or foot point anywhere (Apple docs read 30 Nov
   2026). So dorsiflexion at touchdown ("toe up"), foot strike (heel, mid or forefoot) and foot angle are invisible.
   ARKit body tracking names `leftFoot` and `rightFoot`, but it runs on a live AR session, not on a recorded 240 fps
   clip [Inferred from the API, not tried].
3. **The evidence for foot angle is weaker and mixed.** Within team-sport players, foot angle at touchdown correlated
   with top speed (Clark et al. 2025), but the text gives no sign convention (Fig. 1C), so the direction cannot be read;
   the authors call the team-sport players' contact "more flat-footed" than the track athletes' and link it to longer
   contacts. In acceleration, early-stance dorsiflexion range went with a better ratio of forces (r = 0.728; King et al.
   2023) while the ankle angle at touchdown did not [search snippet of the full text]. At top speed, nine athletes who
   got faster over six months had stiffer ankles, i.e. less dorsiflexion in stance
   ([Nagahara & Zushi 2017, J Sports Med Phys Fitness](https://doi.org/10.23736/S0022-4707.16.06622-6), abstract);
   in sprinters, plantarflexion velocity at toe-off went with sprint times and peak dorsiflexion velocity did not
   ([Martín-Fuentes & van den Tillaar 2022, IJERPH](https://doi.org/10.3390/ijerph19116786), IMU, abstract). No study
   found that tests a "toe up" cue for speed (search 30 Nov 2026; medium confidence that none exists).
4. **What it would take:** a pose model with heel and toe points (MediaPipe Pose Landmarker: 33 points with heel and
   foot index, iOS SDK; see [research/VIDEO_ANALYSIS.md](research/VIDEO_ANALYSIS.md) B2) run on the clip on the phone,
   ≥ 240 fps, the finish-zone setup (a 25 cm foot is about 45 px at the ~175 px/m the hint needs, where 3 px tilts the
   heel–toe line by about 5° [Inferred]), and a check on 20–30 real clips against manual digitising, because the foot is
   where even multi-camera markerless systems disagree most at top-speed touchdown (Crespeau & Morin 2026). Effort M–L
   and a new dependency: a decision for Martin.

**Other features considered** (30 Nov 2026):

| Feature | Evidence | Side phone + Vision | Decision |
|---|---|---|---|
| Touchdown distance, shin angle at top speed | Hunter 2005; Clark 2025; S-MAS items 9–10 | Joint centres, 20–30 m | Hint, or the "foot at touchdown" measure |
| Shin angle in the first steps | King 2023 (sprinters, blocks) | Whole-run picture: shank about 25 px, 3 px error is about 10° per step | Not built: too small. Needs a start-zone setup (phone near 5 m) |
| Dorsiflexion, foot strike, foot angle | Mixed (above) | No foot points | Not possible |
| Contact and flight time | Meng 2024; Weyand 2000 | Ankle and knee, approximate | Measure |
| Trunk lean in acceleration | Conflicting (Calderbank 2023; Kugler & Janshen 2010) | Trunk about 30 px, median over about 100 frames | Measure |
| Thigh / knee drive, back-side mechanics | Thigh angles not related to top speed in team sport (Clark 2025); front-side mechanics did not predict sprint performance (Haugen 2018) | Far leg often hidden | Not built |
| Swing-knee angle at the other leg's touchdown | Correlated with top speed within team sport (Clark 2025; direction not in the text) | Needs the swing leg's hip–knee–ankle through left/right swaps | Not built; a candidate once real clips exist |
| Arm action | "Ambiguous and underinvestigated" ([Macadam et al. 2018, Strength Cond J](https://ro.ecu.edu.au/ecuworkspost2013/6770/), abstract) | Far arm hidden | Not built |

### Research: S-MAS and 2D pose

**S-MAS** ([Bramah et al. 2024, Am J Sports Med, PMC full text](https://pmc.ncbi.nlm.nih.gov/articles/PMC11064464/);
[doi](https://doi.org/10.1177/03635465241235525)), read in full except the per-item kappa figure and the appendix.
Twelve yes/no items (1 = present), total 0–12, scored from iPhone 13 Pro slow motion at 240 fps, tripod 0.8 m high and
7 m from the lane, on the 25–30 m section of a 35 m sprint ("the end of the sprint transition phase"), i.e. **maximal
velocity only**; it does not cover acceleration. Reliability: intra-rater ICC 0.828, inter-rater 0.799, inter-trial
0.74, SEM 1 point; back kick, trunk rotation and trailing-leg extension had "poor to fair" inter-rater kappa. The paper
is framed around hamstring injury and does **not** test any item against sprint speed. A newer study does: [Nishioka et al. 2026, J Strength Cond Res](https://doi.org/10.1519/JSC.0000000000005614) (abstract only; 30 strength-trained people, 240 fps phone video) found the total S-MAS correlated with the 30 m time, ρ = 0.63. Nobody has validated an automatic S-MAS from pose.

| # | Phase | S-MAS item (criterion) | Side camera + Vision joint centres | In the app |
|---|---|---|---|---|
| 1 | Contralateral toe-off | Trailing-limb extension: hip ≥ 45° from vertical with a fully extended knee | Measurable, often the far leg | No: poor-fair kappa; more thigh extension at lift-off went with *better* acceleration (Haugen 2018) |
| 2 | Maximal vertical projection | Back kick: heel above the trailing calf | No heel point (ankle proxy) | No: poor-fair kappa, no speed evidence found |
| 3 | MVP | Trunk and pelvic rotation | Out of plane | No |
| 4 | Late swing | Thigh separation: trailing knee behind the gluteals | Needs the far thigh | No: occluded joints, no speed link (below) |
| 5 | MVP–late swing | Lumbar extension / anterior pelvic tilt | No pelvis orientation | No |
| 6 | Touchdown | Forward lean > 15° (trochanter–C7) | Yes (hip centre–neck) | Number only: no speed evidence; sources conflict |
| 7 | Touchdown | Lumbar extension / APT | No | No |
| 8 | Touchdown | Thigh separation > 20° or trailing knee behind the back | Needs the far thigh | No |
| 9 | Touchdown | Foot contact far ahead of the CoM ("space for another foot") | Proxies (hip centre, ankle) | Number in the hint |
| 10 | Touchdown | Shin angle: "ankle joint center in front of the knee" | **Yes**: both are Vision joints | **Hint** |
| 11 | Touchdown | Foot inclination | No foot points | No |
| 12 | Midstance | Vertical collapse | Knee-angle change near the pose error | No |

**Why foot placement matters for speed.**
- [Hunter, Marshall & McNair 2005, J Appl Biomech 21:31](https://www.bisp-surf.de/Record/PU200907003590) (abstract
  only): 36 athletes at the 16 m mark; lower relative braking impulse went with a smaller touchdown distance (p < 0.01)
  and a more active touchdown, i.e. low forward foot speed before landing (p < 0.001); braking explained 7 % and
  propulsion 57 % of the variance in speed.
- [Clark et al. 2025, Front Sports Act Living](https://pmc.ncbi.nlm.nih.gov/articles/PMC11994691/) (read in full; r
  values only in figures): 98 male athletes (70 team sport incl. 18 soccer), iPhone 240 fps, one camera 10 m away,
  30–40 m, manual 2D digitising (re-digitising error 1.73 %). Within team sport, the centre-of-mass–foot angle at
  touchdown, the foot angle at touchdown and the swing-knee angle correlated with top speed; thigh angles did not.
  COM–foot angle: fast team sport 16.1 ± 1.8°, slow 17.9 ± 2.1°, fast track 12.7 ± 2.4°. Team-sport athletes ran "with a
  less front-side and more ground-based strategy".
- [Haugen et al. 2019, Sports Med Open](https://pmc.ncbi.nlm.nih.gov/articles/PMC6872694/) (first half read): lists
  "increased foot touchdown distance relative to center of mass" as a possible negative effect of assisted sprinting,
  and warns that "no single variable is associated with better performance" and that very few studies show how better
  mechanics are reached.

**Left out on purpose.**
- *Trunk lean.* At top speed no source tied it to speed; a secondary citation (Kunz & Kaufmann 1981, search snippet
  only) points the other way. In acceleration the evidence conflicts for team sports:
  [Calderbank et al. 2023, JSES](https://doi.org/10.36905/jses.2023.02.04) (full PDF text; 19 academy rugby players,
  first three steps, 100 Hz) found a *more upright* trunk at take-off with higher step velocity (r = −0.489; 34 ± 4°
  from vertical) and touchdown distance trivial, while
  [Kugler & Janshen 2010, J Biomech](https://doi.org/10.1016/j.jbiomech.2009.07.041) (abstract only) tied whole-body
  forward lean at toe-off to the force direction (r = 0.93) in PE students. So the app shows the trunk angle and does
  not judge it, at touchdown in 20–30 m and since 30 Nov also in the first steps (whole run, hips 1–5 m).
- *Acceleration in general.* Only the whole-run picture sees 0–10 m, where the runner is about 50 px from hip to ankle.
  The trunk (about 30 px) is measured as a median over about 100 frames; the shank (about 25 px) at single touchdowns
  is not.
- *Front-side mechanics, thigh at toe-off, heel recovery.* They need the far leg; within team-sport players thigh angles
  did not relate to top speed (Clark 2025); "front-side mechanics did not predict maximal linear sprinting performance"
  in sprinters ([Haugen et al. 2018, IJSPP](https://doi.org/10.1123/ijspp.2016-0812), search snippets only).
- *Contact time.* Clark, Meng & Stearne 2020 ([Biol Open, read](https://pmc.ncbi.nlm.nih.gov/articles/PMC7595692/))
  measured it from heel and ball markers at 200 Hz; Vision has no foot points, and an ankle-only contact has an unknown
  bias, so the first version did not show it. Since 30 Nov it is shown as approximate numbers, not judged, with toe-off
  from the straightest knee instead of the foot ([Measured, not judged](#measured-not-judged)); its bias on real
  sprints is still unknown.
- *Pelvis drop, trunk rotation, knee valgus, arm crossing.* Not visible from the side.

**2D pose accuracy.**
- [VideoRun2D, Garrido-Lopez et al. 2024, arXiv 2409.10175](https://arxiv.org/html/2409.10175) (read in full): MoveNet
  on side video at 100 fps (resized to 720p), 5 amateur football players, 40 sprints filmed at 5–15 m, against manual
  labelling: mean absolute error trunk 3.4°, knee 3.2–3.8°, hip 5.3–5.5°, up to about 10° at the hip for some players;
  left/right confusion and occlusion named; "may not be yet enough for highly demanding applications".
- [Wade et al. 2023, PLOS ONE](https://pmc.ncbi.nlm.nih.gov/articles/PMC10635560/) (results read; OpenPose, walking):
  the occluded side's SD of bias was 40 %, 69 % and 108 % larger at ankle, knee and hip; "occluded joints should be
  discounted".
- [Crespeau & Morin 2026](https://doi.org/10.1080/02640414.2025.2528439) (via VIDEO_ANALYSIS.md): even multi-camera
  markerless capture disagrees most at top-speed touchdown for hip, pelvis and foot.
- [Gao et al. 2026 meta-analysis](https://doi.org/10.3389/fbioe.2026.1915559) (read): multi-camera 3D systems only (2D
  excluded); ≤ 60 Hz vs > 60 Hz showed no consistent difference. It says nothing about 2D at 120–240 fps.
- Apple Vision: no peer-reviewed validation of its joint angles for the lower limb or running found (search, 29 Nov 2026). Dec 2026 update (topic 07): validations exist for shoulder range of motion ([van den Hoorn et al. 2024](https://doi.org/10.3390/s24020534), [van den Hoorn et al. 2026](https://doi.org/10.1177/17585732251360746), both abstract only) and, indirectly, for jump height (My Jump Lab uses Vision; [Balsalobre-Fernández & Varela-Olalla 2024](https://doi.org/10.3390/s24247897)).
- Person size: keypoint accuracy falls as people get smaller in the picture
  ([Neumann & Vedaldi, "Tiny People Pose"](https://www.robots.ox.ac.uk/~vedaldi/assets/pubs/neumann18tiny.pdf), search
  snippet only); hence the pixel gate.
- Frame rate: S-MAS and Clark 2025 used 240 fps. [Inferred] At touchdown the shin turns fast, so one 120 fps frame
  moves it by several degrees, about the size of the 5° margin; hence the full-rate pass.

**Still needed:** 20–30 real finish-zone clips (own and willing teammates, with consent), scored once by a coach or
physio on S-MAS items 9 and 10, to set the 5° margin, the confidence levels and the touchdown rule on real Vision output.
For the contact times, the same clips with touchdown and toe-off picked by hand at 240 fps (or a contact mat) give the
toe-off rule's real bias; for the trunk in the first steps, a few whole runs with the angle digitised by hand.
