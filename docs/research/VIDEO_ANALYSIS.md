# Video for Football Buddy: Veo match footage and phone-camera technique analysis

Feasibility report, 29 Nov 2026. Read-only research; no repo changes.

**Evidence labels.** **[source]** = stated in a source I opened (linked). **[snippet]** = seen only in a search-engine excerpt because the page blocked automated reading; treat as unverified. **[inferred]** = my reasoning, not stated anywhere. Confidence: high / medium / low.

**Context from the repo (read only).** The watch records GPS at about 1 Hz, heart rate, and accelerometer data (`CMBatchedSensorManager`: 800 Hz, Series 8 / Ultra and newer, only during a workout session). It has the submax HR test and the 30-15 IFT. The docs already say that 1 Hz GPS under-reads sprints and short efforts (`docs/research/SENSORS_AND_SAMPLING.md`, `FITNESS_TESTS.md`, `ACCELERATIONS.md`).

---

## 0. Short answers

1. **Veo: can we get data out?** Video, yes: the full match downloads as an MP4. Data, not in any supported way. Veo has no CSV/JSON export for players, and its API is for invited partners only. The only download is the **follow-cam** video, which moves with the ball. The fixed panorama, which would be much easier to analyse, cannot be downloaded (third-party source; Veo's own help centre blocked automated reading). Doing our own computer vision on the follow-cam video is a **research-grade, L-sized** job with modest accuracy. A **cheap, useful step exists:** use the watch's timestamps to jump straight to your sprints and other moments in the Veo video. That needs no computer vision at all.
2. **Phone camera + watch for running technique: how hard?** It depends on the part:
   - **Timing** (sprint splits, jump height, 505): **easy to medium, and well validated.** Phone apps that time from 120/240 fps video already match photocells and force plates.
   - **Technique checks** (trunk lean, overstriding, shin angle, back kick, thigh separation): **medium to hard.** They are feasible as *beta hints* from a side-on 240 fps video. The scientific basis exists: the S-MAS 12-item screening score, designed for footballers and filmed on an iPhone at 240 fps. But nobody has validated automated pose estimation for maximal sprinting filmed with one phone. Several items (pelvic tilt, trunk rotation, frontal-plane knee) are not measurable reliably from a single side-on phone.
   - **The watch** can add cadence, start detection and time sync. Its ground-contact estimates are not trustworthy for sprinting.

---

## A. Veo

### A1. What Veo officially offers

| Item | What I found | Evidence |
|---|---|---|
| Veo Analytics 2 | Paid add-on, football only. Match report, team stats, per-player stats (minutes, goals, assists, attempts, passes, dribbles, recoveries, interceptions, tackles, duels, high-intensity runs, distance tracked; also top speed and sprints), team or player heatmaps, shot and pass maps, a clickable event log ("AI detects every shot, pass and tackle and attributes it to the player who made it"), Veo Vision (speed and distance drawn over the video). Requires Veo Editor and a Veo Cam. | [source] [Veo Analytics 2 product page](https://www.veo.com/product/veo-analytics-2); [Analytics 2 announcement, 19 Aug 2026](https://updates.veo.co/announcements/veo-analytics-2-is-here) ("Veo Cam as the only equipment you need"). High. |
| Version split | Video processed from Aug 2026 onwards gets Analytics 2. Per-player heatmaps and distance are Analytics 2 only. Physical stats "are AI-generated and cannot be edited manually". | [snippet] Veo help centre ("What you get with each version of Veo Analytics", "Veo Vision"); the pages returned HTTP 403. Medium. |
| Veo Go (two iPhones) | Produces a panorama and follow-cam, but "does not support the Veo Analytics, Veo Player Spotlight, and Veo Live add-ons". | [source] [Veo Go page](https://www.veo.com/product/veo-go). High. |
| Data export (CSV/JSON/XML) | Not offered. The public ideas board post "Export analytics data" (CSV, PDF, …) is still **unassigned**, i.e. not built. Similar requests were merged into it (export to files, XML, PDF). | [source] [veo.nolt.io/1415](https://veo.nolt.io/1415) (status read from the page data); [veo.nolt.io/1146](https://veo.nolt.io/1146). High that no export exists today. |
| API | "Veo API documentation is currently available to invited integration partners only." Veo's terms mention "partner applications through Veo's application programming interface". On the ideas board Veo marked an API request "completed" ("released a first version of our API"). An older request got the answer "not something we currently support". | [source] [api.veo.co](https://api.veo.co/); [Veo terms §1.1](https://www.veo.com/legal/terms); [veo.nolt.io/1151](https://veo.nolt.io/1151); [veo.nolt.io/614](https://veo.nolt.io/614). High. |
| Unofficial access | One open-source club app syncs matches and per-player stats from Veo's **private web-app API** with a captured session ("no usable public API exists"). Its per-player schema was "researched/inferred" without live access. | [source] [playerboard PR #29](https://github.com/haexhub/playerboard/pull/29), [PR #63](https://github.com/haexhub/playerboard/pull/63). High that it exists; **not a route for us** (see A2). |
| Video download | The full game downloads as an **MP4 of the follow-cam view only**. Panoramic and interactive views cannot be downloaded. Retention is 12 months on Team/Club plans and 6 months on Starter and Veo Go. | [source] [Squono's Veo guide](https://www.squono.com/cameras/veo) (third party; it marks resolution as "unverified"). The Veo Go page contradicts itself on full-match downloads. Veo's help article said the same in a [snippet] (403). Medium-high. |
| Camera | Veo Cam 3 has two 4K lenses and a panorama, from which the AI renders a ball-following "broadcast view". Delivered resolution and frame rate of the download are **unknown**. | [snippet] veo.com "12 reasons" article; a reseller claims 4K at 30 fps. Low. Must be checked on a real file. |

**Conclusion for A1:** if the club has Analytics 2, the per-player numbers exist, but only inside Veo's apps. The supported ways to bring them into Football Buddy are (a) the player types the 3–4 numbers in by hand, or (b) the app reads a screenshot with on-device text recognition (Vision `VNRecognizeTextRequest`). Option (b) is **[inferred]**: it is feasible, but brittle whenever Veo changes its layout.

### A2. Terms of service and law (relevant to processing exported video)

- **Who controls the footage.** The customer (the club) is the data controller and Veo the processor. Veo is the controller only for its own product and AI development (GTC §8.1, §8.3; User Terms §10.1–10.2). Content belongs to "the customer or the User" (§7.2, §3.8). Veo owns the insights and results it derives from processing Content (GTC §6.3). [source] [Veo terms, dated 29 May 2026](https://www.veo.com/legal/terms). High.
- **Scraping the private API.** The terms limit use to accessing the Services "as offered by Veo" (User Terms §8.1.2) and forbid reverse engineering (§8.1.5). They also restrict downloading or using any part of the Service except as permitted (§7.4). **[inferred]** Pulling Veo's per-player stats (which Veo says it owns, §6.3) through the undocumented API is a clear ToS risk and could break at any time. Don't build on it.
- **Processing the downloaded MP4 ourselves.** **[inferred]** Using a file the club let you download, on your own device, for your own review conflicts with no clause I found. Ask the club anyway, because the club is the controller of the people in it.
- **GDPR, other people in the video.** Video showing identifiable people is personal data. Filming that covers even part of a public space falls outside the "purely personal or household" exemption. [source] [Ryneš C-212/13 summary (Helbing)](https://www.thomashelbing.com/en/wissen/dsgvo-hub/rechtsprechung/1.4.20-eugh-rynes) (CJEU, 11 Dec 2014). Recital 18 adds two things: the exemption covers individuals acting with "no connection to a professional or commercial activity", **and** the GDPR "applies to controllers or processors which provide the means for processing" for such activities. [source] [Recital 18](https://gdpr-info.eu/recitals/no-18/). Biometric data means data from "specific technical processing … which allow or confirm the unique identification" of a person. [source] [Art. 4(14)](https://gdpr-info.eu/art-4-gdpr/). The EDPB video guidelines exist ([Guidelines 3/2019, final 30 Jan 2020](https://www.edpb.europa.eu/our-work-tools/our-documents/guidelines/guidelines-32019-processing-personal-data-through-video_en)), but I could not machine-read the PDF, so I quote nothing from it.
- **Design consequences** **[inferred; needs a lawyer before a commercial launch]**:
  1. Do all processing **on the device** (iPhone or the user's Mac). Never upload frames or other people's tracks. If our servers never receive the data, we are much less likely to be a controller or processor of it. If we offered cloud processing, Recital 18 would clearly make us one.
  2. Keep only **the user's own** derived track. Discard everyone else's tracks and detections after matching.
  3. No face recognition, no cross-match re-identification, no stored jersey numbers of others. That keeps us clear of Art. 4(14) "unique identification".
  4. Youth teams: minors get extra protection under the GDPR (general knowledge, not checked here). Default the Veo feature off for youth teams, or require the club's confirmation.
  5. Ask the club or coach for permission and tell teammates. The club is the controller of the footage.

### A3. If we do it ourselves: state of the art

**What we would actually need.** We do not need full "game state reconstruction". We need *one* player's position over time in pitch coordinates. The watch already says roughly where he is each second, and the job is to find which video track is him. That is a much easier problem than identifying all 22 players **[inferred]**.

Pipeline building blocks, and how hard each one is:

| Step | State of the art | Difficulty on Veo follow-cam |
|---|---|---|
| Player detection | YOLO-family detectors. A recent full-pitch pipeline used RF-DETR. [source] [SoccerTrack v2](https://arxiv.org/html/2508.01802) | Low. Players are small and blurry in wide shots. |
| Tracking | ByteTrack associates even low-score boxes. On MOT17 (a standard multi-object tracking benchmark): 80.3 MOTA, 77.3 IDF1, 63.1 HOTA, at 30 FPS on a V100. [source] [ByteTrack, arXiv 2110.06864](https://arxiv.org/abs/2110.06864). BoT-SORT and DeepSORT with ReID are used in soccer pipelines. [source] [SoccerTrack v2](https://arxiv.org/html/2508.01802); [Constructor Tech GSR winner, arXiv 2504.06357](https://arxiv.org/abs/2504.06357) | Medium. Identity switches in packs and at the edges of the frame. |
| Team assignment | Colour or embedding clustering is standard. "Per-detection team-assignment variant" in SoccerTrack v2. [source] | Low-medium. Not needed for us if GPS gives identity **[inferred]**. |
| Pitch registration (image to pitch metres) | Needed **per frame** for a moving, zooming camera. The GSR winner used a SegFormer-based camera-parameter estimator. [source] [arXiv 2504.06357](https://arxiv.org/abs/2504.06357). Somers et al. say a single view makes it hard to infer both player positions and the camera viewpoint. [source] [SoccerNet-GSR, arXiv 2404.11335](https://arxiv.org/abs/2404.11335) | **High.** This is the crux. On a fixed panorama one calibration would serve the whole match, but that view cannot be downloaded. Amateur pitches have faded or extra lines (multi-sport markings). |
| Jersey number recognition | 2023 SoccerNet challenge: the best team reached 92.85 on clean player tracklets (2,853 tracklets; "-1" when not visible). [source] [SoccerNet/sn-jersey](https://github.com/SoccerNet/sn-jersey) | Medium-high on wide amateur footage **[inferred]**. Not needed if GPS gives identity. It also has privacy cost (identifies others). |
| End-to-end quality | SoccerNet-GSR (30 s broadcast clips) and GS-HOTA (combines position within 5 m with role/team/jersey). [source] [arXiv 2404.11335](https://arxiv.org/abs/2404.11335). On **fixed 4K panoramic** university matches, a pipeline from published components scored GS-HOTA **12.25 over full halves** vs 31.35 on 30 s clips. With attributes off it scored 21.66, and localisation accuracy (LocA) was 82.71. "In every half the full-half score lies below the 30-second score". The authors tuned on released footage, so the numbers are optimistic. [source] [SoccerTrack v2](https://arxiv.org/html/2508.01802) | Even the easier fixed-camera case degrades badly over 45 minutes, mainly through identity association. **Position** accuracy (LocA) is the strong part, and position is what we need. |

**Identifying THE player by matching watch GPS to video tracks.** I found **no** paper that matches wrist GPS to video tracks in football (medium confidence that none is easy to find). The closest work:

- **Vi-Fi** links people in camera footage to their phones using WiFi FTM (fine timing measurement) plus IMU, reaching 81 % (real time) to 91 % association accuracy. It compares against a bipartite trajectory-matching baseline. [snippet] of the paper ([PDF](https://winlab.rutgers.edu/~mibrahim/papers/vi-fi_ipsn.pdf); my fetch failed on file size). Medium.
- **CorVS / CorVS+** matches visual-trajectory velocity to wearable acceleration and orientation for identity, in warehouses. [snippet] [arXiv 2510.26369](https://arxiv.org/abs/2510.26369). Medium.

How it would work for us **[inferred]**:

- Project every track into pitch coordinates and resample to 1 Hz.
- Score each tracklet against the watch track: position distance with a GPS error of several metres, plus speed-profile correlation, which is robust to GPS offset.
- Stitch the best-scoring tracklets over time (a Hungarian or Viterbi-style assignment).
- Use the 800 Hz accelerometer's sprint onsets as sharp time anchors.

Expected weak spots: crowded set pieces; periods when the follow-cam does not show the player at all (it follows the ball); positional error from 1 Hz GPS of several metres, comparable to the spacing between players.

**Compute for a 90-minute match** **[inferred from the sources below]**:

- Frames: 90 min at 25–30 fps = 135k–162k.
- iPhone: sustained live YOLO detection on an iPhone 17 Pro is about 11–16 ms per frame end-to-end. Model inference is about 7 ms in-app vs 1.8 ms isolated, because of "thermal + live-pipeline contention". [source] [Ultralytics yolo-ios-app performance.md](https://github.com/ultralytics/yolo-ios-app/blob/main/docs/performance.md). So detection alone at full frame rate takes roughly 25–45 min. Calibration, ReID and tracking would probably multiply that by 2–4, giving **about 1–3 h on a recent iPhone, on a charger, with throttling**.
- Cut it down: detect at 5 fps and interpolate, since GPS matching only needs 1–5 Hz. That gives roughly 15–40 min.
- An Apple-silicon Mac: same order or faster.
- A cloud GPU would be fastest, but it breaks the local-only privacy design (A2).
- Verdict: feasible on-device as an **overnight or background job**, not interactive.

**Accuracy limits** **[inferred]**:

- Video-derived *top speed* of the user on follow-cam footage is likely worse than the watch until calibration is solid. Zoom and pan errors turn directly into speed errors.
- The realistic payoffs:
  - (a) a better position heatmap than 1 Hz GPS, when the player is in view;
  - (b) sprint events confirmed visually;
  - (c) automatic clips of *me*.

### A4. Veo verdict

- **Worth doing early (S): "watch-indexed Veo clips."** The user imports the MP4 from Files and marks kick-off once; the app already knows the halves. The app then lists the watch's sprints, top-speed moments and accelerations with jump-to-time and local clip export. There is no computer vision, no processing of other people beyond displaying the user's own club video, and it runs on-device. Limitation: the follow-cam may not show the player at that moment.
- **Optional (S): manual or screenshot entry of Veo's own per-player stats**, if the club has Analytics 2, to compare Veo distance and top speed with the watch.
- **Last (L, research): our own tracking + GPS association.** Only after a sample file shows the downloaded follow-cam resolution and frame rate, and after a prototype on a Mac shows we can keep the user's track for most of a half.
- **Don't:** scrape Veo's private API.

---

## B. Phone camera + watch: sprints, jumps, running technique

### B1. What is validated for timing with a phone

| Test | Method | Validity | Evidence |
|---|---|---|---|
| CMJ jump height | Flight time from take-off and landing frames in high-speed video (My Jump; iPhone 5s) | Force plate vs app: ICC 0.997, bias 1.1 ± 0.5 cm, r = 0.995 (20 recreationally active men). Newer: a meta-analysis of 21 studies (839 people) found no difference against the criterion (Hedges g = −0.047, r = 0.989; [Gençoğlu et al. 2023, Sci Rep 13:20137](https://doi.org/10.1038/s41598-023-46935-x)); My Jump Lab (AI) r = 0.982 against force plates, +2.0 ± 1.3 cm ([Balsalobre-Fernández & Varela-Olalla 2024, Sensors 24:7897](https://doi.org/10.3390/s24247897), by the app's author). Flight time reads 1–4 cm higher than the impulse-momentum method (fine for a player's own trend, not for comparing with force-plate norms). | [source] [Balsalobre-Fernández 2015, J Sports Sci 33:1574](https://doi.org/10.1080/02640414.2014.996184) (abstract via [Europe PMC](https://europepmc.org/article/MED/25555023)). Systematic review: My Jump / My Jump 2 valid for height and RSI, less so for power. [source] [Silva 2021, Sensors](https://pmc.ncbi.nlm.nih.gov/articles/PMC8070051/). High. |
| 40 m sprint splits + F–v profile | MySprint: manual frame selection of the start and six markers; 240 fps 720p on an iPhone 6; Samozino model | Splits vs photocells r = 0.989–0.999, SEE 0.007–0.015 s. F0, V0, Pmax, DRF vs radar r = 0.974–0.999 (12 sprinters) | [source] [Romero-Franco 2017, EJSS 17:386](https://doi.org/10.1080/17461391.2016.1249031) (abstract via Europe PMC); model: [Samozino 2016, SJMSS](https://doi.org/10.1111/sms.12490) (bias < 5 % vs force plates). High. |
| Same, in elite academy footballers | MySprint at **60 Hz** on an iPhone XR, tripod at 1 m height, 10 m from the midpoint, poles at 5–30 m; 10 Hz GPS (STATSports); radar reference | MySprint **inflated F0 and reduced V0** vs radar, attributed to misidentified movement onset. Inter-rater ICC 0.986/0.988. GPS was closest to radar. n = 11. The first author was part-employed by a club. | [source] [Stockdale 2025, PLOS ONE 20:e0325611](https://journals.plos.org/plosone/article?id=10.1371%2Fjournal.pone.0325611). High for the numbers, medium for generalising. |
| Automatic line-crossing timing | Photo Finish app (camera detects crossing) | Bias 0.005–0.012 s vs photocells at 10 and 20 m; ICC 0.999 between two phones (n = 5) | [source] [Marco-Contreras 2024, Sensors](https://doi.org/10.3390/s24206719) (abstract via Europe PMC). Medium (tiny sample). |
| Automatic timing via pose | MediaPipe: body-landmark crossing of virtual lines | MAE 0.04 s (5 m), 0.03 s (10 m, 20 m), r > 0.95 (n = 20) | [source] [Yamaki 2025, Research Square **preprint**](https://doi.org/10.21203/rs.3.rs-7513017/v1). Low-medium (not peer reviewed). |
| Video clock accuracy | iPhone 240 fps vs fully automatic timing | SD ±0.001 s, max −0.003 s ("start on light"); at 120 fps SD ±0.003 s | [source] [Johansen 2022, Sensors](https://doi.org/10.3390/s22072774). High. |
| 505 change of direction | Asstrapp (AI app, real time, iPhone) | ICC ≥ 0.91, r = 0.97 vs timing gates; small but significant differences on the traditional 505 | [source] [Barrera-Domínguez 2025, EJSS](https://doi.org/10.1002/ejsc.12252). CODTimer (5+5 test): r = 0.998 in adolescent footballers [source] (via the Silva 2021 review). Medium. |

**Takeaways:**

- Phone video timing is accurate at 120/240 fps. The **error budget is dominated by deciding the start moment and the "crossing" body point**, not by the camera.
- Automatic detection (pose or line crossing) removes the manual subjectivity, but its error (about 0.03 s) is larger than careful manual 240 fps work.
- Sprint performance changes year to year are smaller than the typical variation and the smallest worthwhile change, even in elite sprinters. [source] [Haugen 2019, Sports Med Open](https://doi.org/10.1186/s40798-019-0221-0) (abstract). **So the app must show trends against typical error, not single-trial "improvements"** [inferred].

### B2. Markerless pose: how accurate for running and sprinting

| Setting | Result | Evidence |
|---|---|---|
| Running, meta-analysis (8 studies; markerless vs marker-based) | Pooled sagittal RMSE: hip 3.84°, knee 4.30°, ankle 3.93°. "No consistent advantage observed for higher frame rates or greater camera numbers". Mostly lab or treadmill. | [source] [Gao 2026, Front Bioeng Biotechnol](https://doi.org/10.3389/fbioe.2026.1915559). Medium (few studies). |
| Single smartphone, BlazePose, running vs Vicon | Contact, swing and step time, knee flexion and foot-strike location: ICC > 0.75 to > 0.90. Temporal error 0.01–0.014 s on the camera-side foot; **far-side foot worse (occlusion)**. | [source] [Young 2023, Sensors 23:696](https://doi.org/10.3390/s23020696). Medium. |
| OpenCap (≥ 2 iPhones, 60 Hz; since 2026 also OpenCap Monocular with one phone, but it computes in the cloud, so the video would leave the phone and the app would break its own rule: [Gilon, Miller, Uhlrich 2026, arXiv:2603.24733](https://doi.org/10.48550/arXiv.2603.24733), secondary summary) | Walking, squat, sit-to-stand, drop jump: joint angle MAE 4.5° (range 1.7–10.3°). Running and sprinting **not** in the original validation. Treadmill running at 8 and 14 km/h (2026): waveform RMSE about 1–4°, ROM bias −4.5° to 2.9°. | [source] [Uhlrich 2023, PLOS Comp Biol](https://journals.plos.org/ploscompbiol/article?id=10.1371/journal.pcbi.1011462); [Borba 2026, J Appl Biomech](https://doi.org/10.1123/jab.2026-0021). High. |
| **Sprinting**, multi-camera markerless (Theia) vs markers | Reasonable for most angles, **except hip, pelvis and foot at top speed**. "Greater discrepancies at top speed touchdown". No clear conclusion for the pelvis. | [source] [Crespeau & Morin 2026, J Sports Sci](https://doi.org/10.1080/02640414.2025.2528439). High that sprinting is harder than jogging. |
| Sprinting, single camera, 2D (VideoRun2D / MoveNet vs manual labelling) | Angle errors 3.2–5.5°; "may not be yet enough for highly demanding applications" | [source] [arXiv 2409.10175](https://arxiv.org/abs/2409.10175). Medium (reference is manual, not markers). |
| Centre-of-mass velocity from pose (OpenPose) | Raw errors large; Kalman smoothing cut mean error to 0.041 m/s but "the precision remained poor" | [source] [Needham 2021, Sensors](https://doi.org/10.3390/s21082889). Don't use pose for speed. |
| Apple Vision | 2D `VNDetectHumanBodyPoseRequest` (iOS 14+): 19 joints, **no heel or toe points**. 3D `VNDetectHumanBodyPose3DRequest` (iOS 17+): "relative to the camera", uses `AVDepthData` when available, estimates body height; its 17 joints end at the ankles too (checked 30 Nov 2026, [VIDEO_TESTS.md](../VIDEO_TESTS.md), "The ankle and the foot"). **I found no peer-reviewed validation of Apple Vision joint angles in running** (medium confidence; still true for running). Validation exists for shoulder range of motion (R² above 0.93 against 12-camera Vicon, over-estimates large ranges; [van den Hoorn 2024, Sensors 24:534](https://doi.org/10.3390/s24020534); [van den Hoorn 2026, Shoulder Elbow](https://doi.org/10.1177/17585732251360746), abstracts) and indirectly for jump height through My Jump Lab, which uses Apple Vision ([Balsalobre-Fernández & Varela-Olalla 2024, Sensors 24:7897](https://doi.org/10.3390/s24247897); [Tan, Onn, Montalvo 2024, J Strength Cond Res 38(9):e529](https://doi.org/10.1519/JSC.0000000000004854)). | [source] [Apple docs, 3D request](https://developer.apple.com/documentation/vision/vndetecthumanbodypose3drequest), [joint names](https://developer.apple.com/documentation/vision/vnhumanbodyposeobservation/jointname) |
| MediaPipe Pose Landmarker | 33 landmarks **including heel and foot index**; iOS SDK available | [source] [Google AI Edge docs](https://developers.google.com/edge/mediapipe/solutions/vision/pose_landmarker) |

**Frame rate** **[inferred from B1/B3 sources]**:

- Sprint contacts are short (on the order of 0.1 s). At 60 fps a contact spans about 6 frames; at 240 fps about 24 frames. So touchdown and toe-off events and contact time need 240 fps, as used by My Jump, MySprint and S-MAS.
- Angles at a chosen frame tolerate lower rates better, which fits the meta-analysis finding of no consistent frame-rate advantage.
- iPhones record 240 fps slow-motion (used at 240 fps in Romero-Franco 2017, Johansen 2022 and Bramah 2024). The Pro models also offer 4K at 120 fps. The iPhone Air has no ultra-wide camera, and according to Apple's comparison page neither do the 16e and 17e ([Apple iPhone Air specs](https://www.apple.com/iphone-air/specs/); the comparison page was shortened, so treat the two other models as medium confidence). The app should check for the ultra-wide lens at run time. [source] [Apple compare page](https://www.apple.com/iphone/compare/) (row mapping per model inferred).

**Camera placement** (S-MAS protocol, the best template for footballers):

- Tripod 0.8 m high, 7 m from the lane and perpendicular to it.
- Capture the 25–30 m section: "the end of the sprint transition phase … particularly for team sport athletes who attain maximum speed earlier than track sprinters".
- [source] [Bramah 2024, AJSM full text](https://europepmc.org/article/PMC/PMC11064464)

### B3. Which technique variables matter for footballers, and which one phone can measure

**Evidence that technique matters**

- **S-MAS (Sprint Mechanics Assessment Score).** 12 yes/no items scored from slow-motion side video:
  - Toe-off: trailing-limb over-extension.
  - Flight (MVP): back kick, trunk/pelvic rotation.
  - Late swing: thigh separation, lumbar extension / anterior pelvic tilt.
  - Touchdown: forward lean > 15°, anterior pelvic tilt, thigh separation, foot contact far ahead of the CoM ("space for another foot"), extended shin, foot inclination.
  - Midstance: vertical collapse.

  Reliability: inter-rater ICC 0.799, SEM 1 point (136 elite footballers; 36 double-rated). [source] [Bramah 2024](https://doi.org/10.1177/03635465241235525).
  Prospective study, 126 professional male footballers: each +1 S-MAS point raised the rate of sprint-related hamstring strain injury by **IRR 1.33 (95 % CI 1.01–1.76)**, adjusted for age and previous injury. [source] [Bramah 2026, BJSM](https://doi.org/10.1136/bjsports-2024-108600). High for the association, but **group-level, professionals, one assessor**.
- **Early acceleration.** In 14 male sprinters starting from blocks, these were related to a better ratio of forces:
  - foot further behind the CoM at touchdown: r = −0.672;
  - more forward-inclined shank at touchdown: r = −0.764;
  - more early-stance dorsiflexion: r = 0.728.

  The authors' advice is to "focus on lower leg configurations". [source] [King 2022, J Sports Sci](https://doi.org/10.1080/02640414.2023.2172797). Transfer to footballers starting standing is **[inferred]**.
- **Step length, step rate and contact time** are standard sprint determinants. Models of sprint mechanics have "pitfalls", and fitting a model is "not proof of the mechanism". [source] [Haugen, McGhie & Ettema 2019, EJAP](https://doi.org/10.1007/s00421-019-04139-0) (abstract).

**What a single side-on phone + pose can deliver** **[inferred; mapping is mine]**

| Variable | Measurable? | Why |
|---|---|---|
| Sprint split times, max speed over a 5–10 m zone, F–v profile (Samozino) | **Yes** | Timing from line crossings is validated (B1). Needs cones in a line and a calibration tap. |
| Step frequency, step length (with cone scale), contact and flight time | **Yes, camera-side leg best** | 240 fps; far-leg occlusion (Young 2023). |
| Trunk forward lean at touchdown (S-MAS > 15°) | **Yes** | Shoulder–hip line; 2D sagittal angle errors are about 4°. |
| Overstriding: foot ahead of the CoM at touchdown | **Yes, approximate** | CoM approximated by the hip midpoint; needs a heel or foot point (MediaPipe, not Apple 2D). |
| Shin angle at touchdown | **Yes** | Knee–ankle segment. |
| Thigh separation, back kick, trailing-limb extension | **Mostly** | Back kick needs a heel point. |
| Vertical collapse at midstance | **Weak** | Small changes in knee angle near the error size. |
| Anterior pelvic tilt / lumbar extension | **No** | Pose models give hip *joint centres*, not pelvis orientation; markerless pelvis is unreliable even in 3D at top speed (Crespeau 2026). |
| Trunk and pelvic rotation, frontal-plane knee valgus, crossover | **No** (side view) | Needs a front or back camera; out-of-plane motion. |
| Foot inclination (heel vs forefoot strike) | **No** with Apple Vision (no foot points); **low confidence** with a heel/toe model | Small segment, motion blur. |

### B4. What the watch adds (and does not)

- **Useful:**
  - Movement-onset time from the 800 Hz accelerometer, which addresses the MySprint start-identification error (**[inferred]**, needs testing against video).
  - A shared sync event: a jump or clap visible on video and in the IMU.
  - Cadence.
  - HR load for the session.
  - Repo note: 800 Hz needs an active workout session and Series 8 / Ultra or newer; 100 Hz otherwise.
- **Not trustworthy:**
  - Wrist-based **ground contact time** and stride length. Smartwatch vs lace-mounted IMUs: GCT and stride-length agreement was poor (MAPE 14.9–19.0 %, CCC 0.30–0.39). Only average cadence agreed acceptably. [source] [Meingast 2025, Sensors](https://doi.org/10.3390/s25175553).
  - Apple's own `runningGroundContactTime` and `runningStrideLength` are recorded "during outdoor running workouts" on SE / Series 6 and later. [source] [HealthKit docs](https://developer.apple.com/documentation/healthkit/hkquantitytypeidentifier/runninggroundcontacttime). So they are probably absent in a football-type session, and they are not validated for sprints **[inferred]**.
  - 1 Hz GPS for sprint speed (already documented in the repo).

### B5. What feedback we can give honestly

- **Numbers with error bars:** "30 m: 4.62 s (± about 0.03 s)". Trend only with the same setup, and against typical error (Haugen 2019 on noise).
- **Technique as "hints (beta)"**, at most 3 per video, each shown on the actual frame with the skeleton overlay. Wording like "Your foot lands well ahead of your hips at touchdown (overstriding)". The player or coach can dismiss a hint.
- **No injury prediction for the individual.** S-MAS links scores to hamstring injuries only at group level in professionals. Say "coaches screen for this pattern", not "you will get injured".
- Refuse to analyse when setup checks fail: camera not perpendicular, fps below 120, runner too small or cut off, or the near leg is the wrong side. Tell the user how to fix it.

---

## C. Recommendation

What the plan optimises for: **validated, on-device features first**, with no dependence on Veo or the club. What it gives up: the "wow" of automatic match analysis, which stays last because it is the most expensive, least accurate and most legally loaded.

| Phase | What | Size (components) | On-device? | Needs from the owner |
|---|---|---|---|---|
| **1. Jump test (CMJ)** — *first slice* | 240 fps capture → pose pass (MediaPipe for foot points) → auto take-off/landing detection → My Jump-style frame-correction UI → height = g·t²/8 → new `FitnessTestKind`, trend vs typical error. Optional cross-check with the watch's free-fall detection. | **S–M**: capture-format picker, pose runner, event detector, correction UI, scoring + trend | Yes | A few test videos plus force-plate or contact-mat reference if available (a club or university lab); otherwise compare against manual frame picking. |
| **2. 30 m sprint with auto gates + F–v profile** | Setup wizard (cones every 5–10 m, phone on tripod perpendicular; per-device FOV check). Pose-based hip line crossing. Start from watch IMU onset or the first video movement. Samozino fit. Flying-zone max speed. **Caution:** F0 from video is not reliable enough for one player (ICC 0.50, smallest detectable change 17 % in 17 elite rugby players; [Grimbert Le Mer et al. 2026, Sports 14(8):339](https://doi.org/10.3390/sports14080339)), and the profile slope and DRF had ICC 0.31–0.33 between days ([Šarabon et al. 2021, J Sports Sci Med 20:357](https://doi.org/10.52082/jssm.2021.357)). Show only V0, Pmax and MSS as results; F0 at most as a rough hint, and no training advice from the profile. | **M**: setup and calibration UI, crossing detector, watch–phone time sync, F–v solver, results UI | Yes | Tripod, cones, two or three recorded sessions. A friend's phone helps for a 2-camera check. |
| **3. Technique hints (beta)** | S-MAS-inspired automatic checks on the 25–30 m zone (7 m, 0.8 m, 240 fps): lean, overstride, shin angle, thigh separation, back kick, trailing limb. Spatiotemporal: step rate, step length, contact time. Frame overlay, at most 3 hints. | **M–L**: phase segmentation (toe-off, MVP, touchdown), per-item rules, quality gates, overlay UI, a small hand-labelled test set to tune thresholds | Yes | 20–30 sprint videos (self + willing teammates **with consent**), ideally scored once by a coach or physio using S-MAS for comparison. |
| **4a. Veo clips by watch timeline** | Import MP4, kick-off alignment, event list with jump-to and clip export | **S** | Yes | One full-match Veo MP4 + the matching watch session; the club's OK; which Veo camera and plan; whether Analytics 2 is active. |
| **4b. Veo stats entry** | Manual fields, or OCR of a Veo player-stats screenshot | **S** | Yes | A screenshot of the Veo player stats screen. |
| **5. Own tracking on Veo video + GPS association** | Detector + tracker + per-frame pitch calibration + watch-track association + background processing. Outputs: video-based heatmap, verified sprints, "my clips". | **L (research)**: 4–5 models or pipelines, offline batch scheduler, evaluation harness | Yes (overnight; Mac optional) | Several full matches with watch data; a test of whether the panorama can be downloaded on their plan; club and teammate notice; youth-team policy. |

**Why phase 4a can come early despite "Veo last":** it is small and needs no computer vision. Its only risk is the follow-cam not showing the player. If the owner sends a sample file soon, it can be built in parallel with phase 1. The CV pipeline (5) stays last.

**Risks**

1. Pose accuracy at top speed (pelvis, foot) is unproven. Mitigate with beta labels, quality gates and showing the frame.
2. Watch–phone clock sync at the ~10 ms level is **unverified**. Mitigate with a visible sync event (jump or clap) and video-only start detection as a fallback.
3. FOV, parallax and lens distortion when one phone covers 30 m. MySprint uses poles for parallax. Mitigate with a per-device check, or two phones.
4. Veo may change its download options or terms. The downloaded video's resolution and frame rate are unknown.
5. GDPR: other players in the footage; minors.
6. Thermal throttling during long on-device batches.
7. Users over-reading technique hints as medical advice.

**What I could not verify** (open items): Veo help-centre pages (HTTP 403 to automated reading); the delivered resolution and frame rate of Veo downloads; whether any Veo plan allows a panorama download; any Apple Vision running validation; a football study matching GPS to video tracks; EDPB guideline paragraphs (the PDF was not machine-readable).
