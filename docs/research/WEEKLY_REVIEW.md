# Weekly review: is there a practice worth following?

State: 29 Nov 2026. Background for `WeeklyReview` (AppCore) and the "Your week" screen.

## What the research supports

Almost nothing tests a weekly review itself. No study I found compared a weekly summary with daily numbers or with no summary, in amateur footballers or anyone else, on performance, adherence or anything else. Sunday evening and Monday to Sunday are the app's own choice: they follow the team's match week, not a study. The nearest are two small randomised trials of a wearable tracker with weekly support e-mails: in one the difference against the tracker alone was not significant, in the other it appeared only in 2 months of the year ([Black & Brunet 2021, JMIR Mhealth Uhealth 9(12):e28128](https://doi.org/10.2196/28128); [DiFrancisco-Donoghue et al. 2018, Prev Med Rep 12:122–127](https://doi.org/10.1016/j.pmedr.2018.09.004); abstracts; women who are overweight or obese, and future physicians, not footballers). *Confidence: high that no direct trial in athletes turned up in my searches; it may still exist.*

What does exist is weaker and comes from elite sport. It is about feeding back the data athletes log, not about a weekly cadence:

- **Athletes stop logging when nothing comes back.** In interviews with nine elite athletes, the main reasons for poor buy-in to training monitoring were too little feedback on their data and unclear use of it in decisions ([Neupert, Cotterill, Jobson 2019, IJSPP 14(1):99–104](https://doi.org/10.1123/ijspp.2018-0098)). In a survey of UK practitioners (about 25 respondents), 44 % said athletes did not get enough feedback, and how much feedback athletes got correlated with how well they kept to the monitoring (ρ = 0.675) ([Neupert et al. 2022, J Sports Sci](https://doi.org/10.1080/02640414.2022.2085435)). *Confidence: medium. Small samples, elite sport, a correlation; not tested in amateurs.*
- **Feedback should be structured, informative, actionable and tied to the player's goal.** That is what players in a qualitative study of a mobile self-report system asked for; a coach's "contact" about the logged data was not enough for them ([Duignan et al. 2019, J Sports Sci Med 18(3):405–412](https://pmc.ncbi.nlm.nih.gov/articles/PMC6683625/)). *Confidence: low to medium. Interviews (21 participants), perceptions, not measured adherence.*
- **Keep it simple and compare with the athlete's own meaningful change.** A narrative review on monitoring systems in team sports argues for rapid reporting of simple, scientifically valid feedback, judged against meaningful changes rather than raw numbers ([Thornton et al. 2019, IJSPP 14(6):698–705](https://doi.org/10.1123/ijspp.2018-0169)). *Confidence: medium. Expert opinion, not an outcome study.*
- **Self-monitoring works best together with another self-regulation technique.** In a meta-regression of 122 physical-activity and healthy-eating interventions in adults, self-monitoring explained the most between-study variation, and interventions that combined it with another self-regulation technique (such as feedback on performance or reviewing goals) did better ([Michie et al. 2009, Health Psychol 28(6):690–701](https://doi.org/10.1037/a0016136)). *Confidence: medium for the general finding; not football, not trained players.*
- **Monitoring progress helps reach goals.** A meta-analysis of experiments found that monitoring progress towards a goal promoted goal attainment (d = 0.40), more when progress was also written down or shared ([Harkin et al. 2016, Psychol Bull 142(2):198–229](https://doi.org/10.1037/bul0000025), abstract). A meta-regression in adults with overweight or obesity also points to feedback and goal review as techniques that matter for the lasting effect ([Samdal et al. 2017, Int J Behav Nutr Phys Act 14:42](https://doi.org/10.1186/s12966-017-0494-y), abstract). *Confidence: medium. General populations, not football.*

## What the app takes from it

- Show the player's own numbers back, regularly, in one short place: the review only repeats what the app already computes and links to the screens that explain each number (Today, Trends, Recovery, Fitness test, Training plan, Week plan).
- Compare with the player's own usual, never with norms: the usual week, usual hard days and usual sleep are the same values Today and Trends use.
- Tie it to what comes next: the review ends with next week's fixtures, team sessions and plan week, so it is actionable without adding advice of its own. On days a break plan pauses the team (`TrainingPlanner.pausesTeam`) it lists no team session, as the week plan, and the Sunday reminder does not wait for one.
- Highlights reward regularity and clear personal bests only, like the achievements: no "hardest week" or "most load" highlight.
- No injury, risk or medical wording (LOAD.md "No injury claims"), and the pain log never appears in the review or its notification.

## Not found or not verified

- Any trial of weekly summaries or weekly feedback in amateur team sport.
- Whether a Sunday evening notification changes how often players open the app or rate their sessions. If the app ever measures this, it is product data, not evidence about training.
- The full texts of Neupert 2019 and Thornton 2019; the points above come from their abstracts and citing summaries.

## One "when and where" plan (P52, Dec 2026)

The review card offers one plan for one extra thing (Copenhagen, Nordic, or part 2 of the 11+): a weekday, a part of the day, a place, and one fallback slot. The app sends at most one quiet reminder a week for it (no sound, passive delivery), moved to the fallback when the first slot is a match day or the day before. It is never thinned, because the app cannot see whether the exercise was done (`docs/research/algorithms/REMINDERS.md`); it is counted there. Evidence is small and the card says so: a plan "helps only a little" and promises nothing. Sources, each number with its own study: Sheeran, Listrom and Gollwitzer 2024 (642 tests in all, 64 of them on physical activity: d = 0.14, 95 % CI 0.05 to 0.22; read in the authors' repository copy); Belanger-Gravel et al. 2013 (26 studies, d = 0.31, read from the abstract and a secondary source only); Silva et al. 2018 (13 trials in the review, 11 in the pooled analysis: overall 0.15, 95 % CI -0.01 to 0.31, I2 54 %, not significant; with reinforcement of the plan 0.25, CI 0.05 to 0.45). The app text uses no number. Parts of the day are 8, 15 and 19 o'clock (our choice).
