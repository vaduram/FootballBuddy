# Achievements, endless levels and monthly challenges

State: 20 Dec 2026 (returns, swap and season goal added, package D4a). Background for `Achievements`, `AchievementLadders`, `MonthlyChallenges` and `AchievementLedger` (AppCore) and the Achievements screen (Trends → Achievements). Story #302.

## What the research supports

- **Gamification raises physical activity a little, and some of it lasts.** A meta-analysis of 16 randomised trials (2407 participants, mean 12 weeks) found a small to medium effect of gamified interventions on physical activity (Hedges g = 0.42, 95 % CI 0.14–0.69). After the interventions ended the effect was very small (g = 0.15, 0.07–0.23) and came from a sensitivity analysis; the unadjusted follow-up estimate was not significant, and the follow-up came from only 5 studies. Against an active control the effect was smaller (g = 0.23) ([Mazeas, Duclos, Pereira, Chalabaev 2022, J Med Internet Res 24(1):e26779](https://doi.org/10.2196/26779)). The newer and larger meta-analysis is the main reference: the same app with and without game elements, 36 RCTs, 10 079 people, +489 steps a day (95 % CI 64–914), which the authors call trivial ([Nishi et al. 2024, eClinicalMedicine 76:102798](https://doi.org/10.1016/j.eclinm.2024.102798)). *Confidence: medium. General populations, step counts, not football.*
- **When the game ends, the gain fades.** In the STEP UP trial (adults with overweight or obesity across the US), points and levels for step goals raised daily steps during the 24-week game; activity fell in every arm after it, and only the competition arm clearly stayed above control; the support arm was +428 steps (95 % CI 19–837, P = 0.04), which the authors do not count as significant (stricter threshold for several comparisons), so "only competition" is the authors' reading ([Patel et al. 2019, JAMA Intern Med 179(12):1624–1632](https://doi.org/10.1001/jamainternmed.2019.3505)). *Confidence: medium. Not athletes.* The app takes from it that the game must not end: levels never run out and a new month always brings new challenges.
- **Autonomous motivation and feeling competent keep people exercising.** A systematic review of 66 studies found that more autonomous forms of motivation, competence satisfaction and intrinsic motives were consistently linked with more exercise, intrinsic motivation especially with long-term adherence ([Teixeira et al. 2012, Int J Behav Nutr Phys Act 9:78](https://doi.org/10.1186/1479-5868-9-78)). *Confidence: medium to high for the association; mostly correlational, non-athletes.* The app takes from it: badges are feedback on what the player did (competence), the player chooses nothing under pressure, and the community part rewards joining, never ranking.
- **Expected rewards for doing a task can crowd out the wish to do it; informational feedback does not.** A meta-analysis of 128 experiments found that expected tangible rewards contingent on doing or completing a task lowered free-choice intrinsic motivation, while verbal (informational) rewards tended to raise it in adults ([Deci, Koestner, Ryan 1999, Psychol Bull 125(6):627–668](https://doi.org/10.1037/0033-2909.125.6.627)). The size of this effect has been disputed (Cameron and Pierce). *Confidence: medium.* Achievements are therefore only informational: no points to spend, no unlocks of features, no rewards traded for training.
- **A broken streak lowers what people do next; a break they can blame on outside causes, or repair, hurts less.** Seven experiments: an intact streak shown in a behaviour log raised subsequent engagement compared with a broken one, independent of how much the person actually did; the effect grew when people blamed the break on themselves and shrank when they could "repair" it ([Silverman & Barasch 2023, J Consumer Research 49(6):1095–1117](https://doi.org/10.1093/jcr/ucac029)). *Confidence: medium. Short streaks, lab and online studies, consumers.*
- **Missing one day does not undo a habit.** In 96 volunteers forming a daily habit over 12 weeks, missing one opportunity did not materially affect habit formation ([Lally et al. 2010, Eur J Soc Psychol 40(6):998–1009](https://doi.org/10.1002/ejsp.674)). *Confidence: medium (from the abstract).*
- **Goals set from the person's own recent data beat fixed goals.** In a randomised trial, daily step goals set at the 60th percentile of the person's previous 9 days raised activity more than a fixed 10 000-step goal ([Adams et al. 2017, BMC Public Health 17:286](https://doi.org/10.1186/s12889-017-4197-8); pilot: [Adams et al. 2013, PLOS ONE 8(12):e82901](https://doi.org/10.1371/journal.pone.0082901)). *Confidence: medium. Walking, not football.* The monthly targets come from the player's own last eight weeks.

Not found: any study of badges, levels or challenges in amateur footballers, or any evidence that a badge changes training quality or injuries. Nothing here claims either.

## Rules the code follows

1. **Reward regularity, recovery and variety, never load.** No badge, level or challenge counts hard days, weekly load, high-speed running, speed, distance per week or body weight. Distance and sessions appear only as lifetime totals that never ask for a bigger week. Tests (`challengesAndLevelsNeverAskForLoad`) keep words like "harder", "faster", "load", "interval" and "sprint" out of every rule.
2. **Hard-day limits stay with the planner.** The only training a challenge asks for is light: mobility, an easy run, swim or ride (effort 4 or less when rated), or a recorded session rated 3 or less after a match. "A rest day every week" asks for less, not more. "Rate your sessions" asks for 75 % of the player's usual sessions in a month (3–12) and is offered only when that share makes 3 or more, so it never needs more sessions than usual.
3. **Records are recognition, not targets.** Top speed and longest sprint stay as personal bests that "come on their own" (beat the best by about 1 km/h or 5 m after 5 sessions); no level or challenge asks for a record.
4. **Illness and pain pause, they never break.** A day is paused when the check-in says "ill", when the pain log leaves the day at recovery (4/10 or more, or a yes to a safety question; from the day it started until a pain-free update, a doctor's clearance or 14 days without an update), and on every day of a season-break plan, also after the player stops or replaces the plan: its past days stay paused (decided 4 Dec 2026, O2). A paused day neither counts nor breaks a daily streak; a week with 3 or more paused days does the same for weekly streaks (follows Silverman & Barasch: an outside cause should not cost the streak). In a challenge month, paused days lower count targets proportionally (6 mobility days with 10 ill days in 30 → 4; not check-ins, as the check-in is where the player marks the day ill), and a mostly paused week counts as done for weekly challenges. The pain log is only read on the phone; nothing about it is shown in the achievements beyond "adjusted for N days of illness, pain or a break" (O5).
5. **The game never ends.** Levels continue for ever: hand-picked first levels, then a fixed step (`LadderKind.levels`). Names: Bronze, Silver, Gold, Platinum, then "Level 5", "Level 6" …
6. **Short streaks only, long counts.** Streak badges stay short (7 days, 4 and 12 weeks). Everything endless is a cumulative count that a missed day never lowers (Lally 2010; Silverman & Barasch 2023).
7. **Community without pressure.** Community badges and the friends level exist only while the player already shares (opted in); a player who does not share never sees a badge that asks them to. Nothing rewards a rank or beating someone.
8. **Celebrate only what just happened.** The toast on Today shows the newest unlock dated within 3 days; restored backups and the first evaluation after an update are saved quietly.

## What exists

### Badges (one-off)

| Area | Badges |
|---|---|
| Streaks | Check-in week (7 days), check-in 4 weeks (at least 5 check-ins in each of 4 weeks in a row), FIFA 11+ habit (twice a week, 4 weeks), every week (4), season rhythm (12 weeks), sleep week (7 nights of 7 h+) |
| Milestones | First match, first check-in, first FIFA 11+, home ground (first pitch), first morning HRV, whole pitch (≥ 30 s in each of the 9 zones in one session on a saved outline; not for goalkeepers), full month (every challenge of a month), returns (a count, shown once the first return has happened; no levels, see "Returns" below) |
| Community (only while sharing) | Community member, first friend, in your competition |
| Personal bests | Top speed record, longest sprint record |

The milestones "10/50/100 sessions" and "100/500 km" became levels; their saved dates move to the level keys (`sessions@10`, `distance@100` …) without a toast.

### Levels (endless)

| Level | Counts | First levels, then every |
|---|---|---|
| Sessions | recorded sessions | 10, 25, 50, 100, 250, 500, 1000, +500 |
| Matches | recorded matches | 5, 10, 25, 50, 100, 200, +100 |
| Distance | km of all recorded sessions | 50, 100, 250, 500, 1000, 2500, +2500 |
| Active weeks | weeks with a recorded session (not in a row) | 4, 12, 26, 52, 104, 156, +52 |
| Seasons | July–June seasons with sessions in 8 different weeks | 1, 2, 3, 5, 10, +5 |
| Pitches | saved pitches with a session | 2, 3, 5, 10, 20, +10 |
| Check-ins | mornings with a check-in | 7, 30, 100, 200, 365, 500, 750, 1000, +250 |
| FIFA 11+ | days with the warm-up | 5, 10, 25, 50, 100, 200, 300, +100 |
| Rated sessions | sessions with an effort rating | 10, 25, 50, 100, 250, 500, +250 |
| Match diary | matches with a diary entry | 1, 5, 10, 25, 50, +25 |
| Morning HRV | morning HRV measurements (shown once the player has one) | 7, 30, 100, 200, 365, +200 |
| Monthly challenges | challenges completed | 1, 5, 10, 25, 50, 100, +50 |
| Sleep 7 h+ | nights of 7 hours or more | 7, 30, 100, 200, 365, 500, +250 |
| Mobility | days with mobility | 5, 10, 25, 50, 100, 200, +100 |
| Recovery after matches | matches followed within 2 days by something light | 1, 5, 10, 25, 50, +25 |
| Guided workouts | weeks with a completed guided workout or a mobility or yoga set over 10 min (decided 4 Dec 2026, M13; short sets and breathing don't count), one a week is enough, dated by the week's first one | 1, 4, 10, 25, 50, +25 |
| Fitness tests | fitness or camera tests at least 21 days apart (FITNESS.md: retest every 3–6 weeks); tests, never scores | 1, 3, 6, 10, 15, 20, +5 |
| Friends (only while sharing) | accepted follows either way | 3, 5, 10, 20, 35, 50, +25 |

All thresholds, the 8 weeks of a season and the 21 days between tests (lower end of FITNESS.md's 3–6 weeks) are app defaults, not research values.

### Monthly challenges

Two or three a month, chosen when the month is first seen and then kept, from the 56 days before the month (and the fixtures in it):

| Challenge | Offered when | Target (app default) |
|---|---|---|
| Morning check-ins | always | usual per month + 3, between 8 and days − 4 |
| Morning HRV | ≥ 4 measurements in the window | usual + 2, between 6 and days − 8 |
| 7-hour nights | ≥ 14 nights of sleep data | share of 7 h nights × days + 2, between 6 and days − 6 |
| Mobility | extras suggestions on, or mobility in the window | usual + 2, between 4 and 12 days |
| Recover after matches | ≥ 2 matches expected (fixtures, else the usual rate) | 2 matches |
| A rest day every week | sessions in the window | every week of the month |
| FIFA 11+ twice a week | always | weeks of the month − 1, at least 2 |
| Rate your sessions | 75 % of the usual sessions makes 3 or more | 75 % of the usual sessions, at most 12 |
| Match diary | ≥ 2 matches expected | 2 matches |

A month first seen after it began (a newcomer, weeks without the app) asks no more than its days can still bring: what the days before today already hold plus a perfect rest of the month (fixtures or the usual rate for matches and sessions). A challenge nothing could complete any more is left out, so such a month can have just one.

Choice: each kind gets a need score from the player's own data (for example the share of matches without a light recovery), plus 0.5 × a stable per-month jitter (SplitMix64 of the month and the kind, the same on every device), minus 0.4 if last month had it; a kind the two months before both had sits the month out. The best of each area (mornings, recovery, football) comes first, then the next best up to three. A week belongs to the month that holds 4 or more of its days. Months stay open to late data for 7 days after they end, then freeze. All weights and windows are app defaults.

## Storage

- `AppSettings.achievementDates`: unlock dates (badges by kind, levels as `kind@threshold`); earlier unlocks survive trimmed data.
- `AppSettings.achievementLedger`: the day (or week) numbers each level that reads trimmed data has counted (check-ins and HRV are kept a year, Health sleep and the extras log 60 days (completed library workouts and gym sets stay, `ActivityLogRetention`), FIFA 11+ 200 entries), stored as ranges, the days season-break plans paused (entry `breakDays`, kept after the plan is stopped, O2), and every month's challenges with their best progress and completion. Only ever added to; backups merge both sides. When the two sides chose a month's challenges apart (a backup restored on a new phone that had already picked the month from no history), the side further on keeps the month, the backup on a tie. "Done" on a planned day stores that day's local midnight; it is read like a check-in stamp, so a flight west does not add a shifted copy of the day.
- The ledger also holds the days of the returns (entry `returns`, `AchievementLedger.returnsKey`; only added to, merged like the levels' days, kept by an older version that saves the ledger again). Each stored challenge keeps the two numbers of its "why this one" line (`ChallengeRecord.basisDone` and `basisOf`), and a month keeps the kind that was swapped out (`ChallengeMonth.swappedFrom`). All three are optional keys: an older version ignores them and shows the month as it is.
- `AppSettings.welcomeBackClosed` (the return whose card was closed) and `AppSettings.seasonGoals` (the player's own lines, one per half-season): on the device and in the player's own backup, in no export.
- `SessionSummary.pitchZonesVisited`: one bit per pitch zone with 30 s or more; filled for sessions analysed from this version on (older ones count once they are reanalysed).

## Not verified or open

- Whether these badges, levels or challenges change anything for amateur footballers. Nothing in the literature tests it; if the app ever measures engagement, that is product data.
- A break plan's days are kept from its first day to the day the player stopped or replaced it (or its last planned week). A plan started by mistake and stopped the same day pauses its days so far; a template plan starts on Monday of its week.
- Full text of Lally 2010 not read; its point above comes from the abstract. Silverman & Barasch 2023: one research pass read the accepted manuscript (the field study was correlational; the authors recommend weekly units and no alerts about a break), a later check saw only the abstract. The direction is confirmed, the numbers are not verified.
- STEP UP found competition the most effective arm. The app leaves competition out of the achievements on purpose (rule 7); that is a design choice, not a finding.
- Days counted from a moment (a session, a set logged with its length) take their day from the time zone the phone is in. After a long flight, a session or set logged close to midnight can add a second day to a level that keeps counted days (mobility, recovery after matches). Stamped days (check-ins, sleep, HRV, "Done" on a planned day) are not affected.
- Days, Monday weeks, months and seasons are Gregorian in the phone's time zone, also when the phone runs another calendar (Japanese, Buddhist, Hebrew…).
- Rozhodnuto 4. 12. 2026 (O5): poznámka u výzvy zní „Upraveno: N dní s nemocí, bolestí nebo pauzou“ (en „Adjusted for N days of illness, pain or a break“) ve všech 6 jazycích, protože dny pozastavuje i plán přestávky.
- Rozhodnutí: výzva „Hodnoť jednotky“ se teď nenabízí hráči, který má obvykle méně než asi 4 jednotky za měsíc (dřív dostal cíl 3 i při 2 jednotkách měsíčně, a musel by tedy trénovat víc než obvykle). Druhá možnost: nabídnout mu menší cíl 1–2. Doporučení: nechat, jak je teď (výzvu nenabízet).

## Check-in badge: 4 weeks with at least 5 days (C21, Dec 2026)

- Before: "check-in month" needed 30 days in a row; one missed morning sent the count to 0. Now `checkIn4Weeks` needs at least 5 check-ins (distinct days, Monday weeks) in each of 4 weeks in a row. The 5 days and the 4 weeks are our choice. It follows the weekly counting that Silverman and Barasch (2023) recommend instead of a daily chain: a missed day costs nothing as long as the week still has 5. Ill, pain and break weeks still pause as in rule 4.
- Players who already earned "check-in month" keep it: the stored key `checkIn30` is migrated to `checkIn4Weeks` with its date (`renamedKeys`).
- No text in the app says a series was "broken" or "lost" (searched all six languages; guard test in `PresentationTests`).
- "Swap one challenge per month" (C21) was not built here; it is built in package D4a, see "Challenge swap" below.

## Returns, "Welcome back", challenge swap and season goal (D4a, Dec 2026)

Package D4a of the December 2026 research (report chapter 4.6; decisions C21 and C25). It changes no training advice and no load number: the comeback plan after 14 days without football (`TrainingPlanner`) is untouched. Every value marked "our choice" is a design choice, not a research value.

### What the sources support

- **Milkman et al. 2021** ([Nature 600(7889):478-483, doi 10.1038/s41586-021-04128-4](https://doi.org/10.1038/s41586-021-04128-4); read in the author manuscript, PMC8822539, by the coordinator on 20 Dec 2026): a megastudy of 54 four-week programmes with about 61 000 gym members (the report gives 61 293). The top programme gave a micro-reward for returning after a missed workout: 0.40 more weekly visits (27 %); the points were worth about 9 US cents. 45 % of the programmes raised weekly visits; a measurable change after the four weeks showed in only 8 %; forecasts did not predict what would work. The paper says the effects of the top programmes are probably inflated, because they were picked as the top. *Confidence: medium. Gym members, material points.*
- **No reward here.** The study's reward was material. The app gives no points and no reward: expected tangible rewards lower intrinsic motivation and positive informational feedback raises it (Deci, Koestner, Ryan 1999, above; verified in the abstract). So "Welcome back" and the Returns badge rest on **indirect support: our choice, not proven**.
- **Fresh start.** Temporal landmarks (the start of a week, a month, a season) motivate aspirational behaviour ([Dai, Milkman, Riis 2014, Management Science 60(10):2563-2582](https://doi.org/10.1287/mnsc.2014.1901)). The phenomenon is verified from the abstract; the percentages of the paper were not verified, so none is quoted. Used for the offer to write a new season goal at the start of a half-season.
- **A broken series lowers what people do next** (Silverman & Barasch 2023, above; direction verified from the abstract only). The app never announces a broken series, and no new text mentions a break, a series, missed days or failing.
- **Process goals.** The numbers of Williamson 2024 were not verified by anyone; none is quoted. The season-goal hint ("a goal about what you do is in your own hands; a result depends on others too") quotes no study and no number and claims no measured effect: it says only who the goal depends on.

### Welcome back and Returns

- **A return** is a recorded or logged session (training, match or test: a `SessionSummary`) with 14 or more days without any session before it (`Returns.gapDays`; its day is more than 14 days after the day of the session before it, so a match every second weekend, 14 days apart, is not a return). The comeback suggestion uses the same number (`TrainingPlanner.comebackDays`: it appears on the 14th day without football) and also looks only at recorded sessions: extras in the activity log do not count. The first session ever is not a return. Two sessions on one day count once.
- **The card** "Welcome back" shows on Today on the day of the return and the next day (`Returns.shownDays` = 2, our choice) until the player closes it. One title and two plain sentences; no count of days, no "missed", no advice about load, nothing about health: a break spent ill or with logged pain gets the same card. No notification, nothing on the watch. It sits below the advice card, so on a match day the match-day card is the only card above the advice. The comeback plan card (`PlanTodayCard`) is a separate card with its own advice; the Welcome back card says nothing about training, so the two never say the same thing.
- **The badge** "Returns" counts every return. The first return unlocks it and is celebrated once; later returns raise the number on the badge and are not celebrated again. Returns before this version count from the stored history, quietly. **No levels, on purpose** (our choice): a ladder would make a break look like a goal. For the same reason the badge is not listed before the first return.
- **Delete all data** removes the sessions and the ledger, so the count and the badge go with them; the closed-card mark goes too.

### Challenge swap

- Once a month the player may swap one of the month's challenges that is not done. The replacement is the next candidate the generator would have picked for that month from the same history (the generator's ranked list, `MonthlyChallenges.ranked`, then the same rule as the choice: first a kind from an area the month does not have, then the best of the rest). It is never a kind the month already has and never the swapped kind again; it counts from the start of the month, and the swapped challenge leaves the month with its progress (the dialog says so); if the replacement would be done at once, the next candidate is taken; if none is left the swap is not offered. The same history gives the same replacement.
- Each challenge shows one "why this one" sentence built from the two numbers the generator used (for example mornings with a check-in in the 8 weeks before the month: 20 of 56; the month's own progress is a separate number). The numbers are stored with the challenge. A challenge with nothing to go on says so. No new kinds, no points, no penalty, no count of swaps shown.
- A swapped month is stored in the ledger like any month; an older version shows its challenges as they are and may forget that the swap was used.
- The swap changes no badge rule: "full month" counts the challenges the month has at the end.

### Season goal

- On the Season screen the player may write one line (up to 80 characters, our choice) for the half-season. `Season.swift` knows only whole seasons, so a half-season is six months from the season's start (July-December and January-June by default, our choice). The old line stays with its half-season and is shown when that season is picked. The app never judges a line in the player's own words. Instead of one, the player may choose a counted goal (1-4 trainings or 1-2 matches a week, our choice): the Season screen then shows up to ten weeks with a dot per recorded session and how many finished weeks met it, from the first recording on; no "missed", no reminder. The line also shows as one quiet line at the top of the weekly review.
- It stays on the device and in the player's own backup (`AppSettings.seasonGoals`); it is not in the community profile or week, the shared recording, the player card or any export (test `theGoalIsInNoExportThatLeavesTheDevice`). "Delete all data" removes it (`clearSeasonGoals`).

### Not verified or open

- That a "Welcome back" card or a count of returns changes whether players come back: nothing here tests it; the support is indirect (Milkman 2021 used material points; the effects of its top programmes are probably inflated). Real weeks of use are needed to see whether players find it warm or odd.
- The 14 days, the two days of the card, the 80 characters and the six-month halves are our choices.
- A player who has no session yet in a new season sees the previous season on the Season screen (the picker lists seasons with sessions), so the offer to write the new half-season's goal waits for the first session of the season.
