# Pain log (variant A, wellness scope)

Status: built on `feature/pain-log`, 2026-11-29. Research and sources: [research/algorithms/PAIN.md](research/algorithms/PAIN.md).
Everything marked **(LI)** is legal interpretation and must be confirmed by a regulatory professional before release.

## What it does

The player logs what hurts: body area (`BodyRegion`), worst pain in the last 24 h (0–10), onset (sudden or gradual),
since when, an optional note (≤ 140 characters), and answers the safety questions R1–R10 (PAIN.md 1.2) every time an
episode starts or the level rises, and once more at the first update two days or more after a sudden pain was first
answered (PAIN.md 5.2 row 4; S6, `PainLog.recheckDays`). The log then does exactly three things:

1. **Refers.** A yes answer shows only a referral: "have a doctor or physio look at it before you train this area"
   (today for R1, R2, R10), or the full-screen emergency text with call buttons for the region's emergency numbers for R5 (back pain with saddle
   numbness or bladder/bowel problems) and R8 (chest pain, fainting, racing heart or unusual breathlessness during
   exercise). No exercise, no training suggestion for that area, no reassurance. The area stays locked until the
   player taps "a doctor or physio has checked it and said I may train" (self-declared; nothing about the visit is
   stored) or answers the questions again.
2. **Manages load.** Today's suggestion gets lighter and names the reason first:
   pain 1–3/10 → one step lighter (a match day, the day before one and a recovery day cannot get lighter: the line, the result screen and the Today status then leave
   the step out, and before a match they say "talk to your coach", S8, `PainKeptDay`); 4/10 or more anywhere, a worse trend, a morning that did not settle, any referral
   → recovery only plus "see a professional if it persists" (the week plan's line for today says the same, the pain
   log's "only easy recovery today", not the hard days' rest call); an emergency or a knock to the head → no training
   suggestion at all (the FIFA 11+ button, today's load target, today's extras and every day's suggestions in the week
   plan disappear, `PainLog.gate`, `TargetContext.noTraining`; the week plan and the library say "Pain log: no training
   suggestions today", `WorkoutBlock.painLogStop`; with another yes answer Today keeps the head-knock line next to the
   referral). `AppModel.painLevels` exposes
   `[BodyRegion: Int]` for the extras gate of the workout library: missing area = free, 10 = keep everything off it
   (open yes answer; every area after an emergency or a head knock), at least 4 for an area that leaves the day at
   recovery (a worse trend or a morning that did not settle below 4/10), so the library offers recovery only too.
   The week plan reads the same levels (`PainLog.areaFilter`, `PainAreaFilter`, S5): today it leaves
   out every extra that loads a logged area, on the following days every extra that loads an area at 4/10 or more, until
   an update brings it below 4/10. Every week-plan extra knows the areas it loads (`ActivityKind.regions`,
   WORKOUTS.md §3.3).
3. **Guards training with pain.** Any guided routine stops above 3/10 (`PainGuard.stopAbove`, stricter than
   Silbernagel's 5/10 because no clinician is in the loop). The FIFA 11+ screen shows the rule and a
   "Stop: pain above 3/10" button that does not count the warm-up and opens the pain form. The morning after the
   player trained with logged pain, the check-in and Today ask whether it settled; "No, worse" leaves recovery only.

### Routing (PainLog.assess, first match wins for the area; the day takes the worst area)

| Rule | When | Area | Day |
|---|---|---|---|
| 1 emergency | R5 or R8 | Emergency call, full screen | no training, nothing suggested |
| 2 referral | R1, R2, R3 (90°, pop + swelling, locking/giving way), R4, R6, R7 fall/collision at ≥ 4/10, R9 (≥ 7/10, or ≥ 2 points worse two entries running), R10 | see a doctor or physio; locked | recovery only |
| 3 head knock | R7 knock to the head | professional decides the return; the screen shows the UK 2024 grassroots timeline (24 h, 14 days, match from day 21) and warning signs, text only (C19) | no training, nothing suggested |
| 4 sudden, recent | sudden onset ≤ 72 h, ≥ 4/10 | update in two days, when the safety questions come again (S6); physio if not clearly better in a week | recovery only |
| 6 rest the area | 4–6/10, or ≥ 2 points worse than the last entry, or not settled the morning after training | extras off this area | recovery only |
| 7 mild | 1–3/10, stable or better, no yes answer | extras off this area, stop above 3/10 | one step lighter; a match day, the day before one or a recovery day stays, and the line, result and status say so ("talk to your coach" before a match; S8) |
| 9 persistent (extra line) | sore ≥ 14 days, or a 3rd episode in 8 weeks | "a physio can look at it" | — |
| 10 pain free | 0/10 | — | usual plan |

Variant A is stricter than the PAIN.md table in three places, as the product owner asked: rows 4 and 6 give
recovery instead of one step down, row 2 gives recovery instead of light, and row 7 lightens the day instead of
leaving it. Row 8 (soreness after unusual exercise) is not used: the log does not ask for the inputs it needs.
An entry without a yes answer stops counting after 14 days without an update; Today then asks how it is.
"Worse than the last entry" and "two entries running" compare entries of the current episode only: an earlier
entry counts while it was still ongoing (pain or an open yes answer, updated within 14 days) when the next one came.
Entries older than a year are deleted.

## What it deliberately does not do

- It never suggests, selects, links to or opens an exercise or routine "for" the pain. The body-area programmes live
  in the extras library (feature/workout-library), which the pain log can only block, never trigger.
- It never names a diagnosis (no sprain, tear, fracture, concussion, tendinopathy) and never says "it's fine" after
  a yes answer. A negative screen says: "Nothing on the safety list applies … It can't tell what is wrong."
- No words treat/treatment, heal, rehab/rehabilitation, therapy, relieve pain, cure, diagnosis in any language;
  `PainLogTests` checks every pain text in en, cs, de, fr, es, pl.
- It never offers a library card of the safety cards (docs/research/SAFETY_CARDS.md: collapse, heart, recovery, ankle sprain) because of an entry. Those cards are opened by the player only, and `SafetyCardsTests` checks that no pain code mentions them.
- No pain charts, trend alerts or "insights" (PAIN.md 4.2: "monitoring … of an injury" is risky).
- Nothing leaves the phone except in a backup file or CSV the player makes and in the iPhone's own backup (iCloud or a
  computer), which the agreement names (S10). Community, league, friends and the
  watch settings never read it; widgets get only today's suggestion type ("Recovery"), never the area or level;
  the automatic iCloud Drive copy leaves it out.

## Why it is shaped like this (regulatory reasoning, LI)

Software whose intended purpose includes the "treatment, alleviation of, or compensation for, an injury" is a
medical device under the EU MDR (Regulation (EU) 2017/745, Art. 2(1)), and the intended purpose is read from the
label, instructions and all promotional material (Art. 2(12)); software for "life-style and well-being purposes is
not a medical device" (Recital 19). The Commission's guidance MDCG 2019-11 rev.1 (June 2025) lists as medical device
software an app that uses a patient's musculoskeletal data and "is intended to alleviate pain … by recommending
personalised rehabilitation exercises", and names wellness or fitness apps as not medical device software. Choosing
exercises from what the player says hurts would therefore very likely be medical device software, probably class IIa
under Annex VIII Rule 11 with a notified body (PAIN.md 4.1–4.2). Variant A keeps the log to referral, load management
of a fitness plan and a stop rule, and keeps the exercise library generic and player-chosen.

Pain entries are "data concerning health" (GDPR Art. 4(15)), a special category under Art. 9; the realistic basis is
explicit consent for a stated purpose (Art. 9(2)(a)). Whether GDPR binds the developer for data that never leaves the
device is not settled, so the app behaves as if it does: a separate opt-in before the first entry (what is stored,
why, only on this iPhone and in its iPhone backup, never shared with the community or analytics, included in backup files the player makes,
delete any time), its own SwiftData store that never syncs (`PainLogStore`, outside `PersistenceSchema`), export to
CSV, "Delete the pain log", "Withdraw agreement and delete", and "Delete all data" removes it too, with the CSV, the
backup files made for the share sheet and the copies iOS leaves in the app's inbox when a backup is opened from
Files, Mail or AirDrop (each copy is also removed as soon as it is read; the CSV and the backup files left in the
temporary folder also go at the next launch, `TemporaryExports`). A restore leaves out entries past the
one-year retention. A restore onto an iPhone without the agreement (never given, or withdrawn)
shows the agreement first; "Not now" restores the rest without the pain log, and the agreement date a backup carries
never comes back (S7, `BackupMerge.painRestoreNeedsConsent`).

Sources (verified in PAIN.md, section 7): Regulation (EU) 2017/745, OJ L 117, 5.5.2017
(https://eur-lex.europa.eu/eli/reg/2017/745/oj/eng); MDCG 2019-11 rev.1
(https://health.ec.europa.eu/document/download/b45335c5-1679-4c71-a91c-fc7a4d37f12b_en?filename=mdcg_2019_11_en.pdf);
Manual on borderline and classification v5, April 2026; Regulation (EU) 2016/679 Art. 4(15), 9, 35; clinical
sources for R1–R10: Ottawa ankle and knee rules (Bachmann 2003, 2004), Finucane 2020 spinal red flags, Patricios 2023
concussion consensus, Silbernagel 2007 pain-monitoring model.

## Needs review before release

1. **Regulatory (MDR):** whether the conditional red-flag screen counts as "information used for diagnosis decisions"
   (PAIN.md 4.2 rates it low–moderate confidence), and whether "sore area → day lighter, extras paused" stays fitness
   load management. Get an MDR consultant or notified-body pre-assessment; UK MHRA and US FDA were not researched.
2. **Clinical (sports physio):** the R1–R10 wording in all six languages, the self-applied Ottawa questions (not
   validated for self-use), the 3/10 stop rule, the 4/10 recovery threshold, the 72 h / 14 day / 3 episodes / 2 point
   thresholds (all inferred in PAIN.md), and the emergency-call copy.
3. **GDPR / privacy:** the consent text, the free-text note (PAIN.md recommends none; kept at 140 characters with a
   "no other people's details" hint because the brief asked for it), and the backup file, which is **not encrypted or
   password-protected** today. The consent says so; encrypting the pain section or the file is open work. A DPIA is
   needed before any sync or server feature.
4. **Copy and marketing:** App Store text, screenshots and onboarding must follow the same word rules (Art. 2(12)).
5. **Self-declared clearance:** "a doctor or physio has checked it" lifts the lock on the player's word; a reviewer
   should confirm that is acceptable.
6. **Plán týdne a bolavé místo (rozhodnuto 4. 12. 2026, S5, hotovo):** Každý doplněk plánu týdne zná partie, které
   zatěžuje (`ActivityKind.regions`: posilovna podle cviků v návodu z katalogu posilovny, ostatní podle karty knihovny;
   doplněk plánu pauzy podle své karty). Plán týdne dnes vynechá doplňky, které zatěžují jakoukoli zapsanou partii, a
   v dalších dnech ty, které zatěžují partii se 4/10 a víc (otevřená odpověď „ano“ se počítá jako 10), dokud aktualizace
   bolest nesníží pod 4/10 (`PainAreaFilter`). Uvolněné místo může dostat doplněk, který partii nezatěžuje.
7. **Znovu otázky po dvou dnech (rozhodnuto 4. 12. 2026, S6, hotovo):** U náhlé bolesti se bezpečnostní otázky ukážou
   ještě jednou při první aktualizaci 2 a víc dní po prvních odpovědích dané epizody, i při stejné nebo nižší úrovni;
   jednou za epizodu (`PainLog.recheckDays`).
8. **Obnova zálohy bez souhlasu (rozhodnuto 4. 12. 2026, S7, hotovo):** Když iPhone souhlas nemá (nikdy nedaný nebo
   odvolaný) a záloha by vrátila záznamy deníku, obnova nejdřív ukáže souhlas. „Souhlasím“ deník obnoví s dnešním datem
   souhlasu, „Teď ne“ obnoví zbytek zálohy bez deníku. Datum souhlasu ze zálohy se nevrací nikdy, ani s nastavením ze
   zálohy (`BackupMerge.painRestoreNeedsConsent`).
9. **Mírná bolest v den zápasu (rozhodnuto 4. 12. 2026, S8, hotovo):** V den zápasu, den před ním a v den regenerace
   (i když regeneraci určí deník kvůli jiné partii) řádek deníku vynechá „o stupeň lehčeji“. V den zápasu za ním
   následuje „Dnes zápas: před hrou to prober s trenérem.“, den před zápasem „Zítra zápas: před hrou to prober
   s trenérem.“ Stejně mluví obrazovka výsledku a stav na kartě Dnes (doplněk 4. 12. 2026, `PainKeptDay`): v den
   zápasu a den před ním nadpis „Prober to s trenérem“ a stav „Prober to s trenérem, stop nad 3/10“, v den regenerace
   nadpis „Bez doplňků, které tuhle oblast zatěžují“ a stav „Bez zatěžujících doplňků, stop nad 3/10“; první řádek
   výsledku říká, že dnešní doporučení zůstává stejné.
10. **Úprava cviku podle bolavého místa (rozhodnuto 19. 12. 2026, V8, hotovo):** Knihovna už neradí, jak cvik upravit
    kvůli bolavému místu (krátká páka u Copenhagenu při bolavém koleni, vynechat prsový kop při bolavých tříslech).
    Platí jen obecné cviky: Copenhagen při bolavém koleni a plavání při bolavých tříslech se vynechají stejnou
    neutrální větou jako každá jiná zatížená oblast („… je označeno jako bolavé a tento trénink to místo zatěžuje, teď
    tedy ne“; `WorkoutRules.evaluate`, `WorkoutBlock.sore`). Nic dalšího v deníku se nemění.
11. **Deník v záloze celého iPhonu (rozhodnuto 4. 12. 2026, S10, hotovo):** Deník v záloze iPhonu zůstává (při přechodu
    na nový iPhone se neztratí). Souhlas i patička v Nastavení to říkají: „jen v tomhle iPhonu a v záloze tvého
    iPhonu“.

12. **Text o ráně do hlavy (rozhodnuto 19. 12. 2026, C19, hotovo jen jako text):** Výsledek ukazuje časovou osu a varovné
    příznaky z britské příručky pro amatérský sport (aktualizace 2024); plánovač se nezměnil. Text potřebuje před
    veřejným vydáním právní kontrolu (V7 je odložené) a kontrolu odborníkem.

## Code map

- AppCore: `BodyRegion.swift` (shared with the workout library), `PainLog.swift` (entries, questions, assessment,
  day adjustment, extras gate, week-plan area filter (`PainAreaFilter`), guard, CSV, backup merge), `PainStrings*.swift` (six languages), `AppSettings.painLogConsent`,
  backup section 12 in `Backup.swift`. The week plan's extras know their areas in `ActivitySuggester.swift`
  (`ActivityKind.regions`, `ActivitySuggestion.regions`).
- iPhone: `PainViews.swift` (Today card, check-in section, consent, consent on restore (`BackupViews.swift`, `RestoreSheet`), form, result, settings, routine guard),
  `PainModel.swift` (AppModel extension), `Persistence/PainLogStore.swift`; demo screens `painconsent`, `pain`,
  `painresult`, `painmild` (a mild knee on a day that stays, S8).
- Tests: `PainLogTests.swift` (every red flag, table rows, guard, morning check, backup with and without the section,
  banned words in six languages, no exercise returned), `iOSAppTests/PainLogStoreTests.swift`.

## Emergency numbers and the direct safety texts

`EmergencyNumbers` picks the number from the device's region, never from the app's language. Official sources, read 30 Dec 2026:

| Region | Numbers | Source |
|---|---|---|
| EU | 112 | [European Commission](https://digital-strategy.ec.europa.eu/en/policies/112) |
| Czechia | 155, 112 | [gov.cz](https://portal.gov.cz/en/sluzby-vs/emergency-calls-S2824) |
| Iceland | 112 | [112.is](https://www.112.is/en) |
| Liechtenstein | 112 | [National Administration brochure, 2010](https://www.llv.li/serviceportal2/amtsstellen/amt-fuer-soziale-dienste/benvenuti-nel-liechtenstein-2010-.pdf) |
| Norway | 113, 112 | [Helsenorge](https://www.helsenorge.no/en/healthcare/), [Politiet](https://www.politiet.no/en/english/contact-the-police) |
| Switzerland | 144, 112 | [ch.ch](https://www.ch.ch/en/safety-and-justice/emergencies-and-danger/) |
| UK | 999, 112 | [GOV.UK](https://www.gov.uk/guidance/999-and-112-the-uks-national-emergency-numbers) |
| US | 911 | [GOV.UK travel advice](https://www.gov.uk/foreign-travel-advice/usa/getting-help) |
| Canada | 911 | [GOV.UK travel advice](https://www.gov.uk/foreign-travel-advice/canada/getting-help) |
| Australia | 000 | [GOV.UK travel advice](https://www.gov.uk/foreign-travel-advice/australia/getting-help) |
| New Zealand | 111 | [NZ Police](https://www.police.govt.nz/call-111) |

Any other region gets 112 with "or your local emergency number".

The pain log opens with two rows, a knock to the head and chest pain, also before consent. They show the same words as the
result screen and store nothing. With consent, "Record it" saves the yes answer under the area "other", so the usual rules
stop every suggestion until a professional's check or a new answer.
