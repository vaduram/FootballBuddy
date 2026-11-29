# Camera tests: countermovement jump and 30 m sprint

Status: built on `feature/video-jump-sprint`, 2026-11-29 (plan slices 1 and 2 of
[research/VIDEO_ANALYSIS.md](research/VIDEO_ANALYSIS.md), which has the sources and evidence labels).
**Verified:** AppCore logic with Swift Testing (synthetic signals, the published shorts example).
**Not verified:** anything on a real phone: camera formats, Vision on real clips, detection accuracy, the watch clap
sync. [Inferred] marks app defaults that no source gives.

Code: AppCore `VideoTests.swift`, `JumpAnalysis.swift`, `SprintAnalysis.swift`, `SprintWatchStart.swift`,
`SprintTechnique.swift`, `VideoTestStrings*.swift`, `TechniqueStrings.swift`; iPhone `iOSApp/VideoTests/`,
`AppModel+VideoTests.swift`. Results live in the app store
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
- Air resistance takes the temperature of a session that covers the test (the player's own value, else the
  looked-up weather); without one it stays 20 °C. The profile card says which.

## Technique hints (beta)

Status: built on `feature/sprint-technique`, 2026-11-29 (plan slice 3 of
[research/VIDEO_ANALYSIS.md](research/VIDEO_ANALYSIS.md)). **Verified:** AppCore with simulated side-on runners
(`VideoTechniqueTests`: hint, no hint, both running directions, a tilted phone, 120 and 240 fps, 3 px keypoint noise,
every notice). **Not verified:** Vision on real sprint clips, the touchdown frames it picks, and agreement with a coach
scoring the same video. Sources were checked on 29 Nov 2026; [Inferred] marks app defaults no source gives.

### What the app judges and shows

| Item | Shown as | Rule |
|---|---|---|
| Foot lands in front of the knee (S-MAS "shin angle") | **Hint**, medium or high confidence | Touchdowns with the hip between 20 and 30 m. Shin angle = knee→ankle line against the picture's vertical; the hint when the median over ≥ 3 measured steps is over 5° with the ankle in front, in ≥ 60 % of them [Inferred]. |
| Foot ahead of the hips at touchdown | Number in the hint (cm) | Hip centre to ankle along the lane. Not a trigger: the hip centre stands in for the centre of mass and the ankle for the contact point. |
| Step rate, step length, trunk lean at touchdown | Numbers, "not judged" | Step rate from touchdown to touchdown, length = zone speed / rate, trunk = hip centre → Vision neck. |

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
  knee is the knee nearest the planted ankle. Axes come from the tapped markers, so a tilted phone does not tilt the
  angles. When filmed at 240 fps the app reads 20–30 m again at the full rate (the run pass reads every second frame).
- Speed reasons shown in the app: Hunter et al. 2005 and Clark et al. 2025 (below). The cue ("step down under the hips",
  the foot coming down and back just before landing) is coaching language for the "active touchdown" Hunter et al.
  describe; no source tested it. Hints never talk about injuries (`TechniqueLocalizationTests`).
- Only numbers are stored: the hint, the medians and a stick figure of the example touchdown (joint positions in metres
  from the hip). The review screen opens the clip at that frame (frame scrubber); after saving, the clip is deleted as
  before and the results screen draws the stick figure.

### Research: S-MAS and 2D pose

**S-MAS** ([Bramah et al. 2024, Am J Sports Med, PMC full text](https://pmc.ncbi.nlm.nih.gov/articles/PMC11064464/);
[doi](https://doi.org/10.1177/03635465241235525)), read in full except the per-item kappa figure and the appendix.
Twelve yes/no items (1 = present), total 0–12, scored from iPhone 13 Pro slow motion at 240 fps, tripod 0.8 m high and
7 m from the lane, on the 25–30 m section of a 35 m sprint ("the end of the sprint transition phase"), i.e. **maximal
velocity only**; it does not cover acceleration. Reliability: intra-rater ICC 0.828, inter-rater 0.799, inter-trial
0.74, SEM 1 point; back kick, trunk rotation and trailing-leg extension had "poor to fair" inter-rater kappa. The paper
is framed around hamstring injury and does **not** test any item against sprint speed.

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
  not judge it.
- *Acceleration in general.* Only the whole-run picture sees 0–10 m, where the runner is about 50 px from hip to ankle.
- *Front-side mechanics, thigh at toe-off, heel recovery.* They need the far leg; within team-sport players thigh angles
  did not relate to top speed (Clark 2025); "front-side mechanics did not predict maximal linear sprinting performance"
  in sprinters ([Haugen et al. 2018, IJSPP](https://doi.org/10.1123/ijspp.2016-0812), search snippets only).
- *Contact time.* Clark, Meng & Stearne 2020 ([Biol Open, read](https://pmc.ncbi.nlm.nih.gov/articles/PMC7595692/))
  measured it from heel and ball markers at 200 Hz; Vision has no foot points, and an ankle-only contact has an unknown
  bias, so the app does not show it.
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
- Apple Vision: no peer-reviewed validation of its joint angles found (search, 29 Nov 2026).
- Person size: keypoint accuracy falls as people get smaller in the picture
  ([Neumann & Vedaldi, "Tiny People Pose"](https://www.robots.ox.ac.uk/~vedaldi/assets/pubs/neumann18tiny.pdf), search
  snippet only); hence the pixel gate.
- Frame rate: S-MAS and Clark 2025 used 240 fps. [Inferred] At touchdown the shin turns fast, so one 120 fps frame
  moves it by several degrees, about the size of the 5° margin; hence the full-rate pass.

**Still needed:** 20–30 real finish-zone clips (own and willing teammates, with consent), scored once by a coach or
physio on S-MAS items 9 and 10, to set the 5° margin, the confidence levels and the touchdown rule on real Vision output.
