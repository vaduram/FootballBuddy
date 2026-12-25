# Reminders that thin out, and counts kept on the phone (P36)

## Rule

- If the player ignores the same kind of reminder 3 times in a row, the next one of that kind is sent after twice the usual interval. When the player acts on one, the kind goes back to normal at once. The app never sends more often than before.
- Both numbers (3 ignored, factor 2) are our choice. They follow the aim of the design, not a study of a threshold. The reasoning: Mildner 2024 (dark patterns) and Silverman and Barasch 2023 (authors advise against pressure) argue against nagging. Timing studies are not used as thresholds: Klasnja et al. 2019 (44 adults, 6 weeks) found that a walking suggestion raised the steps of the next 30 minutes by 24 % (not every suggestion did); Bidargaddi et al. 2018 (1 255 users of a workplace wellness app, 89 days) found that a push notification raised the chance of opening the app in the next 24 hours by 3.9 %, at midday on weekends by 11.8 % (exploratory).
- Usual intervals (our choice): check-in 1 day, bedtime 1, weekly review 7, plan 7, warm-up 3, effort 3, supplements 1. A candidate is kept when at least twice the interval minus 3 h has passed since the last one sent.
- Bedtime, plan and supplement reminders are never thinned (our choice). The app cannot see whether the player went to bed, did the exercise or took something without a tick, so it cannot tell a followed reminder from an ignored one, and thinning on a tap alone would punish the players who follow it without tapping. They are still counted (sent, opened).
- While the check-in is thinned it is sent as 10 days of one-off notifications (prefix `morning-check-in-`) instead of a repeating one; the app refreshes them each time it opens.
- Known limit: while the check-in is thinned it is scheduled 10 days ahead, so a player who does not open the app for 10 days gets no check-in reminder until the app is opened again.

## What counts

- "Sent" means the reminder's time came. iOS does not tell the app about delivery, so this is inferred from the scheduled time.
- "Acted on" means the player opened the reminder, or did what it asks (our choice, so that following a reminder without tapping it does not count as ignoring it):
  - check-in: a check-in saved on that day;
  - warm-up: a warm-up logged within 24 hours after the reminder's time;
  - effort: the session the reminder names now has an effort rating, a recorded session or a guided workout the watch logged without one (looked up in the activity log by workout and end time);
  - weekly review: the weekly review screen was opened within 24 hours after the reminder (`ReminderEngagement.opened`, called when the screen appears; not in the demo);
  - supplements: something ticked off on that day, on Today or with the notification's own button;
  - bedtime and plan: only a tap counts.
- Counts cover the last 28 days; records are kept 56 days. They live only in UserDefaults (`reminderEngagement`), not in `AppSettings`, so they are not in backups or exports and nothing is sent anywhere. Shown in Settings under Reminders.
- No analysis version change: no stored session value changed.

## Quiet hour before a kickoff (D3a)

- From 60 minutes before a kickoff from the schedule (a fixture with a kickoff time) to the kickoff, the iPhone delivers none of its own reminders (`QuietBeforeKickoff`). The report's rule (5.2); the 60 minutes are our choice. It only changes the time of a reminder; the thinning above is untouched.
- Moved to the minute before the hour starts (dropped when that minute is no longer ahead): the check-in, the warm-up and the supplements, which are about getting ready. Dropped: bedtime, the weekly review, the plan and the effort reminder, which can wait. A reminder moved into another match's hour moves again.
- Match-day warm-up: reminders are already left out for a team training on a match day. The evening-before one (20:00, for a training at 09:00 or earlier) can fall in the hour before an evening kickoff; it moves earlier.
- The daily check-in is a repeating trigger, which cannot skip or move one day. While a kickoff's quiet hour holds the check-in time within the next 10 days it is sent as one-off notifications, as while thinned; the app refreshes them each time it opens (same limit: none after 10 days without opening the app).
- The effort reminder comes 30 minutes after a session; one that would fall in a quiet hour is not sent. An effort reminder scheduled before the kickoff was known is not rebuilt when the fixtures change.
- Left as it is: the watch's "start the match" prompt, 20 minutes before kickoff (`TrainingPrompts.matchLead`). It asks to start a recording, not to do something, and the watch is outside this package.
- A fixture without a kickoff time and the date set by hand have no quiet hour.

## Supplement reminders

- One notification for everything due at the same minute, for known adults only and only after the safety notice is confirmed. The times and what they rest on: `docs/research/SUPPLEMENTS.md`.
- Rebuilt for 7 days and at most 14 notifications (our choice; iOS keeps 64 for the whole app) when the app opens and when the answers, the ticks, the fixtures or the team week change. A player who does not open the app for 7 days gets none until then.
- What is ticked off today is left out. "Taken" on the notification ticks its items without opening the app; on a notification from an earlier day it does nothing.
- iOS is asked for permission only when there is something to schedule.

## Plan reminder (P52)

See `docs/research/WEEKLY_REVIEW.md`. One reminder per Monday week, none if the slot has passed. It is never thinned (see above).

## Presentation checks (same change)

- Heat map legend: the pitch canvas is the same dark colour in light and dark mode. Lime #DDFF6B over pitch #132119: contrast ratio 1.54 at opacity 0.15, 3.47 at 0.40, 5.35 at 0.55, 12.14 at 0.90 (our calculation, relative luminance, `rs-small/cvd.py`). The lowest drawn opacity is now 0.36 (about 3:1, our choice) and the top is 0.90. The legend states the peak cell's share of the time, 1 / sum of the grid.
- Colour-vision deficiency: simulated with Machado 2009 matrices at severity 1.0, CIELAB difference (dE76). Readiness green vs orange: dE 76 normal, 40 protan, 23 deutan, 72 tritan. Orange vs red: dE 6, 6, 5, 5, so they are nearly the same; the score chart now uses a circle, square and triangle per level. About 8 % of men and 0.5 % of women have a deficiency (Crameri 2020). This is a simulation, not a test with people.
- Labels completed with a number: "Within your usual" (value / total, usual), "Still learning your normal" (n of m signs), "Provisional" on the player card (matches).
- Steady-run chart: a shaded band of the player's mean plus or minus one spread (our choice) with a caption, drawn when there are enough runs.
