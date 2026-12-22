# Exercise animations (story #294, groundwork)

Status: built on `feature/exercise-animation`, 2026-11-30. Our own drawings, no third-party assets: a 2D stick
figure that moves between keyframe poses, with cues bound to phases. Eight sample exercises. The full gym catalogue
and any external animation source are decided separately.
**Verified:** AppCore model and every pose with Swift Testing (bone lengths, planted feet and hands, floor,
joint directions, technique checks below); poses reviewed as drawings on Windows.
**Not verified:** how it looks and plays on a real iPhone (one macOS CI screenshot run only), VoiceOver with a real user.

Code: AppCore `ExerciseAnimation.swift` (model, playback, interpolation), `ExerciseAnimationCatalog.swift` (the eight
exercises), `ExerciseAnimationStrings*.swift`; iPhone `iOSApp/ExerciseAnimationViews.swift`. Entry points: Add a
training → *Exercise technique*, and *How to do it* under a workout step whose exercise has a drawing.
Demo screens: `exercises` (list + one frame mid-movement), `exercise` (Nordic, paused mid-lowering),
`exercisestill` (reverse lunge, Reduce Motion pictures), `workoutmobility` (M1 workout with *How to do it*).

## Model

- **Units:** body height H = 1, y up, floor at y = 0. A side view faces +x with the right side toward the viewer;
  a front view shows the athlete's front.
- **Joints:** head (centre), neck (base, shoulder height), pelvis (hip joint centre), shoulders, elbows, wrists, hips,
  knees, ankles, heels, toe tips. Seen from the side, both shoulders sit at the neck and both hips at the pelvis.
- **Segment lengths** (Winter 2009, Fig. 4.1, after Drillis & Contini 1966): upper arm 0.186, forearm 0.146,
  thigh 0.245 (0.530 − 0.285), shank 0.246 (0.285 − 0.039), spine 0.288 (0.818 − 0.530), neck to head centre 0.117,
  head radius 0.065 (head 0.130), ankle height 0.039, foot 0.152 (heel 0.04 behind the ankle, toe 0.112 in front),
  half shoulder width 0.1295. Half hip width 0.09 is a design choice (joint centres; Winter's 0.191 is the full
  width). The grip sits 0.05 beyond the wrist.
- **Out of plane:** a bone that leaves the drawing plane (hands on a bar behind the neck, crossed arms, flared elbows,
  a shin pointing away in the front view) is listed per exercise; it may look shorter, never longer.
- **Keyframes and phases:** a phase walks through a path of keyframes at equal time steps with one easing curve
  (linear, ease in, ease out, ease in-out); a single keyframe holds still. Each phase has a kind (down, up, hold,
  pause, step back, step in, catch, push back, shift forward, ease off), seconds, an optional cue and the joint the
  Reduce Motion arrow follows. The loop repeats.
- **Equipment:** barbell and dumbbell in the hand (grip point), bench, box and mat on the floor, band from an anchor to
  a joint. `box` is in the model but not used by the eight.
- **Mirroring:** x flips and left and right swap (the Reduce Motion arrow's joint too): the other side does the work,
  facing the other way.
- **Interpolation:** every bone turns about its parent (angle and length blended separately, the shorter way round)
  from a root joint, usually the planted foot. A joint that is in the same place at both ends of a step (a planted
  foot, a hand on the floor) is held there by bending the two bones above it. Linear blending of points would
  shorten a limb by up to 30 % at a 90° turn.
- **Reduce Motion:** each movement phase as a still: start pose solid, end pose faint, an arrow along the focus
  joint. VoiceOver reads the exercise name, the view and a sentence describing the whole movement; phase and cue
  are visible text.

## Tests (ExerciseAnimationTests)

Bone lengths within 0.003 H in every keyframe and in frames at 60 fps (out-of-plane bones never longer); planted
joints within 0.002 H during each step; nothing below the floor; seen from the side, knees bend forward and in-plane
elbows backward; the loop ends where it starts; the scaled drawing area holds every frame; mirroring twice is the
identity; the other side's stills follow the mirrored joint; every cue used, none listed twice under How to do it;
timing text per language; workout lines carry the drawing. Per exercise, the checks in the table below. LocalizationAuditTests covers the strings; no cue or description names pain or injury.

## The eight exercises

| Exercise | Key positions drawn (and tested) | Timing (s) | Source |
|---|---|---|---|
| Back squat (high bar), side | Bar at the base of the neck; heels down throughout; bar over the foot (between heel + 0.02 and toe − 0.04) throughout; thighs parallel at the bottom; shin and trunk lean about equal (32°, within 6°); knee no more than 0.03 H past the toes. | down 2, hold 0.4, up 1.2, pause 0.8 | NSCA lifting proficiency checklist: back squat |
| Romanian deadlift, side | Knees 15–22° bent and held (tested 12–24°); bar 0–0.06 H in front of the legs; shoulders over or ahead of the bar once it is below mid-thigh; bottom at the knee (within 0.03 H). | down 2.5, hold 0.4, up 1.5, pause 0.7 | NSCA Exercise Technique Manual (RDL); Bird & Barrington-Higgs 2010 |
| Reverse lunge, side, dumbbells | Step back onto the ball of the foot; back knee 0.03–0.07 H above the floor; front knee between the front ankle and toes; front thigh within 8° of level; trunk within 5° of vertical. Each side. | step back 1, down 1.4, hold 0.4, up 1, step in 1, pause 0.6 | ACE reverse lunge; NSCA checklist: forward lunge |
| Push-up, side, mat | Hands under the shoulders at the top; body straight from heels to head in every frame (within 1°); shoulders 0.11 H above the floor at the bottom; elbows flare (upper arm drawn shorter). | down 2, hold 0.2, up 1, pause 0.8 | ACE push-up |
| Nordic hamstring curl, side | Kneeling, ankles held (a strap stands in for the partner); arms crossed on the chest; straight from knees to head and the head in line while lowering; lowest controlled position 40° above the floor; hands catch at 30° and the elbows give to 20°; push back up. | down 3.5, catch 0.7, push back 1.8, pause 1 | FIFA 11+ manual, exercise 9 |
| Copenhagen plank, short lever, front | Lying on the left side, forearm under the shoulder, top knee on a bench; up: top thigh in line with the trunk (within 2°), upper arm vertical, bottom knee brought up to the top one (within 0.12 H); down: bottom hip within 0.12 H of the floor. Each side. | up 1.2, hold 1.5, down 3, pause 0.6 | Polglass et al. 2019 (level 2); WORKOUTS.md S5 L2 |
| Glute bridge, side, mat | Upper back stays put; feet flat throughout; top: shoulders, hips and knees in one line (within 1°), knees 80–100°. | up 1, hold 1.5, down 2, pause 0.6 | ACE glute bridge |
| Half-kneeling hip flexor stretch, side | Back knee under the hip, front knee over the ankle at the start; trunk vertical (within 1°); hips shift 0.02–0.06 H forward and hold. Each side. | setup 1.2, shift 2, hold 4 (shown; hold 30–45 s), ease off 1.5 | ACE kneeling hip-flexor stretch; NASM |

### Where I am unsure (design choices, not from the sources)

- **Back squat:** NSCA says "until the thighs are parallel"; Kushner et al. 2015 say "at least parallel" (search
  summary only, paywalled). Keeping the bar over mid-foot and the shin about parallel to the trunk at the bottom is
  common coaching, not NSCA text. Real shin and trunk angles vary with limb proportions and ankle mobility. The hands
  on the bar are foreshortened and only approximate.
- **RDL:** the NSCA page (nsca.com) returned 403 to the fetch; its wording ("knees slightly flexed", bar close, hips
  back, shoulders over or ahead of the bar, down to just below the knees or sooner) comes from a search summary.
  The 15° is Bird & Barrington-Higgs ("approximately 15 degrees"). With Winter's proportions the trunk ends about 23°
  above horizontal and the hips only about 0.045 H behind the heel; many lifters push the hips further back.
- **Reverse lunge:** the 3–5 cm back-knee height and "lead knee over the lead foot" are NSCA's *forward* lunge items,
  transferred. The back-foot angle (50° heel up), the stride (back toe 0.48 H behind the front ankle) and the
  swing are derived to fit those numbers.
- **Push-up:** ACE lets the elbows flare; drawn as a shorter upper arm. ACE's alternative (elbows close to the
  sides) is not drawn. Shoulder height at the bottom (0.11 H) stands for "chest close to the floor".
- **Nordic:** the break point (40°) and the catch (30° → 20°) are design choices; real break points vary with strength.
  The 11+ asks for a partner pressing the lower legs down.
- **Copenhagen:** the app's level 2 says "top knee on the bench"; Polglass used a 30 cm box. The rigid trunk turns
  16° between down and up, more than a real spine that also bends sideways. The top shin lies along the bench
  away from the viewer and shows only as a stub. Unsure whether the bottom foot should touch the floor between reps.
- **Glute bridge:** "shoulders, hips and knees in a line" is common coaching (ACE's basic page only warns against
  arching); the knee angle at the top (about 90°) is a design choice.
- **Hip flexor stretch:** the shift (4.5 cm for 1.8 m) follows physio pages' "an inch or two"; ACE gives no number.
  The pelvic tuck cannot be seen with a rigid trunk; the cue carries it.

### Library links (decision for Martin)

`ExerciseAnimationID(exercise:)` maps library steps to drawings: `squat` (the library says "half or back squat, or
trap-bar deadlift") → back squat to parallel; `nordic` → Nordic; `copenhagenShort` → Copenhagen short lever;
`gluteBridge` → glute bridge; `hipStretches` ("hip flexor and adductor stretches") → the hip flexor stretch only.
Not drawn yet: RDL, reverse lunge and push-up have no library step of their own (`singleLegDeadlift`,
`splitSquat` and `benchPress` differ).

## Gym drawings (G3)

Every `GymCatalog` row has a drawing (`ExerciseAnimationID(exercise:)`). The raw value of a gym drawing is the `Exercise` it
is named after, and its title is that exercise's title. Holds reuse the dynamic drawing (they stop at the same top or bottom
position): Copenhagen hold = Copenhagen plank, split squat hold = split squat, push-up hold = push-up, chin-up hold = pull-up,
Pallof hold = Pallof press, calf raise hold = standing calf raise.
**Verified:** the same pose tests as above for every drawing and both sides; drawings of the poses reviewed on Windows.
**Not verified:** how they look and play on a real iPhone; any pose against a real athlete or video.

Additions to the model: equipment `weight` (kettlebell, a weight held at the chest) and `ball` (medicine ball, ab wheel) drawn
as discs, `cable` (a tether like the band), a block that follows a joint (`follow`); phases step forward, press, pull, jump,
in the air, land, swing, step. Cues and descriptions of the gym drawings are in `ExerciseAnimationGym*.swift` (six languages).
Poses are built by two-bone IK on Winter's segment lengths from where the pelvis, feet and hands are, so no bone stretches.

Unless a source is named, the position is a **design choice** (a standard textbook position, nothing measured) and the cue is
general coaching wording; sources below were read only as search summaries.

### Squats and single-leg work

| Exercise | Key positions drawn (and tested) | Source |
|---|---|---|
| Goblet squat | Weight at the chest, elbows in; heels down; thighs level at the bottom, trunk more upright than the back squat (70°) | ACE goblet squat (search summary) |
| Leg press | Seated at 45°, feet on the platform; knees about 90° at the bottom, nearly straight (not locked) at the top | design choice |
| Wall sit | Back flat on the wall, thighs level, shins vertical; hold shown 4 s (cue says 15–45 s, the catalogue's hold) | design choice |
| Isometric squat against pins | Back squat pose at 0.55 depth, bar on pins, 4 s push (catalogue: 3–5 s) | design choice |
| Leg extension | Seated, thigh level; shin from hanging (90°) to nearly straight | design choice |
| Split squat | The reverse lunge's split stance with both feet planted: front thigh level, back knee 3–7 cm up | NSCA lunge checklist; ACE |
| Split squat, rear foot up | Back foot on a 0.25 H bench on the ball of the foot; front shin vertical and thigh level at the bottom | design choice |
| Forward lunge | Step forward into the same split stance as above; bottom as the reverse lunge | NSCA forward lunge checklist |
| Step-up | Working foot flat on a 0.18 H box, knee about 105° at the start; stand tall, other knee forward; lower the free foot | design choice |

### Hinge, leg curl and isometric pull

| Exercise | Key positions drawn (and tested) | Source |
|---|---|---|
| Trap-bar deadlift | Bar at the sides at mid-shin height, hips higher than the knees, trunk about 45°; stand tall | NSCA TSAC module, deadlift (search summary) |
| Single-leg deadlift | Standing leg slightly bent, trunk and free leg in one line, hands hanging under the shoulders | design choice |
| Hip thrust | Upper back on a 0.25 H bench, shins vertical at the top, trunk and thighs in one line | ACE hip thrust article (search summary) |
| Kettlebell swing | Hike back between the legs, hips snap forward, bell to chest height with straight arms | design choice |
| Isometric mid-thigh pull | Bar at mid-thigh, knees about 135°, hips about 145°, trunk leaning slightly forward; pull 4 s | Comfort 2019 (search summary; the paper also gives 120–135° elsewhere) |
| Lying leg curl | Face down, heels towards the buttocks (shin about 90°), then back to straight | design choice |

### Jumps, calves and adduction

| Exercise | Key positions drawn (and tested) | Source |
|---|---|---|
| Squat jump | Start in a squat (knees about 90°), roll onto the toes, take off, land on the whole foot | design choice |
| Countermovement jump | Quick dip with the arms back, then jump with the arms driving up | design choice |
| Trap-bar jump | As the countermovement jump with the bar hanging in the hands | design choice |
| Box jump | Dip, take off, land softly on the box with the hips back, stand tall, step down | design choice |
| Broad jump | Arms back, jump forward and up, stick the landing; the figure slides back to the line | design choice |
| Split squat jump | Split stance, jump, land in the opposite split | design choice |
| Lateral bound | Front view, push off one leg sideways, land on the other, hold | design choice |
| Single-leg hop | Hop forward off one leg and stick it; other side offered | design choice |
| Pogo hops | Stiff, quick hops from the ankles, knees almost straight | design choice |
| Standing / single-leg calf raise | Heels up to the toes of the forefoot, pause, lower slowly | design choice |
| Side-lying adduction | Front view lying on the side, top leg resting, lower leg lifted to the top | design choice |

### Pushes and shoulders

| Exercise | Key positions drawn (and tested) | Source |
|---|---|---|
| Barbell bench press | Head, upper back and hips on the bench, feet flat; bar to the chest, press straight up | NSCA TSAC module (search summary) |
| Dumbbell bench press | As above, dumbbells beside the chest | NSCA TSAC module (search summary) |
| Incline dumbbell press | Bench at 45°, dumbbells to the upper chest | design choice |
| Chest fly | Arms in a wide arc, elbows slightly bent | design choice |
| Dips | Straight arms on parallel bars, lower until the upper arms are about level, slight forward lean | ACE dips (search summary) |
| Plyometric push-up | Push-up with a flight phase, hands off the floor | design choice |
| Medicine ball chest pass | Ball at the chest, pushed out with both arms and a small step | design choice |
| Overhead press / push press | Bar from the collarbones to straight arms overhead; the push press adds a knee dip and leg drive | NSCA TSAC module, PTQ (search summary) |
| Dumbbell shoulder press | Dumbbells from shoulder height to straight arms | design choice |
| Lateral raise | Front view, arms out to shoulder height, elbows slightly bent | ACE lateral raise (search summary) |
| Face pull | Cable at face height, pull to the face with high elbows | design choice |
| Band pull-apart | Front view, band at shoulder height pulled apart with nearly straight arms | design choice |

### Pulls

| Exercise | Key positions drawn (and tested) | Source |
|---|---|---|
| Pull-up (and chin-up hold) | Full hang with straight arms, pull until the chin is over the bar, lower to the hang | ACE pull-up article (search summary) |
| Lat pulldown | Seated, bar from straight arms overhead to the upper chest, elbows down and back | NSCA TSAC module (search summary) |
| Barbell row | Hinged forward (trunk 35°) with a flat back, bar from hanging to the lower ribs, elbows back | NSCA TSAC module (search summary) |
| Dumbbell row | One hand on a bench, dumbbell from hanging to the hip; both feet on the floor (simplified); other side offered | ACE dumbbell row article (search summary) |
| Seated cable row | Seated tall, knees slightly bent, handle from arms forward to the abdomen | design choice |
| Inverted row | Body straight from heels to head under a low bar, chest pulled up to the bar | design choice |

### Trunk, carries and rotation

| Exercise | Key positions drawn (and tested) | Source |
|---|---|---|
| Front plank | From forearms and knees to forearms and toes, elbows under the shoulders, one straight line; hold shown 4 s | ACE front plank (search summary) |
| Side plank | Front view, elbow under the shoulder, hips lifted to one straight line, free arm up; other side offered | ACE side plank, modified version (search summary) |
| Hollow hold | Lying on the back, lower back down, shoulders and straight legs lifted a little, arms overhead | design choice |
| Dead bug | Table-top start, opposite arm and leg lowered; other side offered | ACE dead bug article (search summary) |
| Bird dog | Hands under shoulders, knees under hips, opposite arm and leg out in one line; other side offered | ACE bird dog (search summary) |
| Ab wheel roll-out | Kneeling, roll out to a long straight body, back with the abs | design choice |
| Pallof press / hold | Hands from the chest straight out; the cable is out of the drawing plane and not drawn | design choice |
| Suitcase carry | Walking in place with one weight, trunk upright | design choice |
| Cable woodchop | Front view, low-to-high diagonal across the body, hips and shoulders turning together | design choice |
| Rotational throw | Front view, load one hip, turn and throw across the body (ball stays in the hands) | design choice |
| Medicine ball slam | Ball overhead, thrown down in front of the feet with hips and trunk, picked up again | design choice |

### Arms

| Exercise | Key positions drawn (and tested) | Source |
|---|---|---|
| Underhand chin-up | The pull-up poses with the elbows tucked a little more; the underhand grip is not visible from the side (stated in the cue) | ACE pull-up and chin-up articles (search summary) |
| Close-grip push-up | Push-up with the hands under the chest and the elbows kept along the ribs (in the drawing plane) | ACE push-up; elbow path is a design choice |
| Biceps curl | Upper arms still at the sides, forearms from hanging to about 75° above level; the palm turn is not drawn | design choice |
| Hammer curl | Front view, elbows at the sides, forearms curl towards the viewer (shortened); neutral grip not drawn | design choice |
| Triceps pushdown | Cable from above, elbows at the sides, forearms from level to straight down | design choice |
| Overhead triceps extension | One dumbbell in both hands, upper arms pointing up and still, forearms from behind the head to straight overhead | design choice |

## Sources

1. Winter DA. *Biomechanics and Motor Control of Human Movement*, 4th ed. Wiley, 2009, Fig. 4.1 (after Drillis R,
   Contini R, 1966). Figure read in a course copy: https://courses.grainger.illinois.edu/me481/sp2021/Anthro-Winter.pdf
2. NSCA lifting proficiency checklist ("NSCA Lifting Proficiencies for Various Strength Movements": back squat,
   forward lunge, stiff-leg deadlift), university-hosted PDF (author and year not given; file dated 2005):
   https://www.wiu.edu/coehs/healthwellness/documents/exercise_science/lift.pdf — read in full.
3. NSCA. *Exercise Technique Manual for Resistance Training*, 3rd ed. Human Kinetics, 2016: Romanian deadlift excerpt,
   https://www.nsca.com/education/articles/kinetic-select/romanian-deadlift-rdl/ — search summary only (403).
4. Bird SP, Barrington-Higgs B. Exploring the deadlift. *Strength Cond J* 2010;32(2):46–51.
   doi:10.1519/SSC.0b013e3181d59582 — search summary of the publisher page.
5. Kushner AM, et al. The back squat part 2: targeted training techniques to correct functional deficits and technical
   factors that limit performance. *Strength Cond J* 2015;37(2). — search summary only.
6. ACE Exercise Library: Reverse Lunge (#319) https://www.acefitness.org/resources/everyone/exercise-library/319/reverse-lunge/ ;
   Push-up (#41) https://www.acefitness.org/resources/everyone/exercise-library/41/push-up/ (page read);
   Glute Bridge (#49) https://www.acefitness.org/resources/everyone/exercise-library/49/glute-bridge/ ;
   Kneeling Hip-flexor Stretch (#142) https://www.acefitness.org/resources/everyone/exercise-library/142/kneeling-hip-flexor-stretch/
   — the other three via search summaries.
7. FIFA. *The "11+" manual*, exercise 9 Hamstrings (Nordic). Copy hosted by a club:
   https://dt5602vnjxv0c.cloudfront.net/portals/80647/docs/coaches%20corner/fifa%2011%20manual.pdf — search summary.
8. Polglass G, Burrows A, Willett M. Impact of a modified progressive Copenhagen adduction exercise programme on hip
   adduction strength and postexercise muscle soreness in professional footballers. *BMJ Open Sport Exerc Med*
   2019;5:e000570. doi:10.1136/bmjsem-2019-000570 — read in full (Table 1, Figure 1).
9. Harøy J, et al. 2019 (WORKOUTS.md reference 35): the Copenhagen programme behind S5.
10. NASM. Lower crossed syndrome (half-kneeling hip flexor stretch with a posterior pelvic tuck and a glute squeeze):
    https://www.nasm.org/resource-center/blog/recovery/lower-crossed-syndrome — search summary.
11. ACE Exercise Library and articles (goblet squat, front plank, bird dog, lateral raise, side plank; pull-up, dumbbell row,
    hip thrust, dips, dead bug, step-up): https://www.acefitness.org/resources/everyone/exercise-library/ — search summaries only.
12. NSCA *TSAC Report* / *Personal Training Quarterly* technique articles (bench press, overhead press, barbell row,
    deadlift, lat pulldown) — search summaries only.
13. Comfort P, et al. Standardization and methodological considerations for the isometric mid-thigh pull. *Strength Cond J*
    2019;41(2):57–79 — search summary only; knee and hip angles quoted from it were not checked against the full text.
