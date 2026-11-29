# Football Buddy – co dělat automaticky (audit vstupů)

Stav k 28. 11. 2026 (main 00dc974). Cíl: hráč má co nejméně psát, vybírat a pamatovat si. U každého vstupu je uvedeno, k čemu slouží, jak často se na něj aplikace ptá a odkud ho vzít automaticky. Úroveň jistoty u faktů o API Apple je u zdrojů na konci; co není ověřené, je tak označené.

Legenda: náročnost **S** = do dne, **M** = pár dní, **L** = týden a víc. Priorita **1** = nejvíc ubere práce hráči.

## 1. Přehled vstupů

| Vstup | Dnes | Automatický návrh | Zdroj / API | Náročnost | Riziko / soukromí | Priorita |
|---|---|---|---|---|---|---|
| **Rok narození** (onboarding, nastavení; odhad max. tepu) | ruční pole při prvním spuštění | načíst ze Zdraví, pole jen jako záloha | HealthKit `dateOfBirthComponents()` (charakteristika, jen čtení, potřebuje souhlas ke čtení) | S | čtení zdravotního údaje; bez souhlasu zůstává pole | 1 |
| **Maximální tep** (onboarding „znáš svůj max?“, nastavení) | otázka v onboardingu | neptat se: zóny jedou z odhadu a automaticky přejdou na naměřené maximum (to už aplikace umí – robustní medián z 5 vrcholů) | vlastní data (`PlayerProfile`) | S | žádné | 1 |
| **Pozice, silnější noha** (onboarding, nastavení) | povinný krok onboardingu | přesunout do nastavení jako nepovinné; v analýze se dnes nikde nepoužívají | – | S | žádné | 2 |
| **Délka poločasu, počet poločasů** (watch setup, nastavení) | krokování na hodinkách před každým zápasem | výchozí 2 × 45; učit se z minulých zápasů (medián délky period zaokrouhlený na 5 min); u zápasu z rozpisu předvyplnit | historie `SessionRecord.intervals`, rozpis | S | žádné | 2 |
| **Zápas vs. trénink** (start na hodinkách) | volba při každém startu | předvybrat „Zápas“, když je v rozpisu výkop ±3 h, jinak „Trénink“; jedním klepnutím start | rozpis (`Fixture`) synchronizovaný do hodinek přes `WatchSettings` | M | žádné | 1 |
| **Spuštění záznamu** | hráč musí na hodinkách otevřít aplikaci a zvolit typ | upozornění 20 min před výkopem / v obvyklý čas tréninku s akcí „Spustit na hodinkách“; komplikace a Smart Stack ukáže Football Buddy ve správný čas a na hřišti | iPhone: lokální notifikace + `HKHealthStore.startWatchApp(with:)`; hodinky: `TimelineEntryRelevance` (watchOS 10), RelevanceKit (watchOS 26, čas/místo); příchod na hřiště: `CLMonitor` na iPhonu | M | poloha (už ji aplikace má); `startWatchApp` má hlášený problém s výchozí konfigurací (neověřeno, zda trvá) | 1 |
| **Poločas a konec** (watch) | hráč musí klepnout „Half-time“ a „End“ | rozpoznat dlouhou pauzu (žádný pohyb > 5 min, pokles tepu) a nabídnout „Poločas?“ haptikou; když hráč zapomene, rozdělit periody dodatečně podle pauzy; po 20 min bez pohybu po 2. poločase nabídnout konec | GPS + tep během workoutu (`SessionRecorder`) | M | falešné nabídky – vždy jen návrh s potvrzením nebo dodatečná úprava | 1 |
| **Označení hřiště** (watch, 4 rohy; editor na iPhonu) | ruční obchůzka rohů | **hotovo:** OSM + proložení trasy + editor nad Apple Maps; každý potvrzený obrys si aplikace zapamatuje (viz bod 8) | OSM Overpass, `PitchMemory` | – | – | – |
| **Přiřazení hřiště k tréninku** (detail) | ruční výběr | **hotovo:** hodinky předvyberou uložené hřiště podle polohy startu (na hřišti nebo do 100 m), iPhone po synchronizaci ověří pravidlem ≥ 60 % trasy | trasa záznamu, `WatchSettings.pitches` | S | žádné | 2 |
| **Hrudní pás** (párování na hodinkách i iPhonu) | výběr ze seznamu, pak se pamatuje a sám se připojuje | když je v dosahu právě jeden pás, připojit bez ptaní | CoreBluetooth (už je `StrapConnection`) | S | jiný pás v šatně – připojit jen pokud je jediný, ukázat jméno | 3 |
| **Značky během hry** (střela, gól…) | ručně na hodinkách | zůstává ručně, dokud detektor kopů není ověřený; kandidáti kopů už se sbírají (beta) | `KickCandidateDetector` | L | – | 4 |
| **Název tréninku** (detail) | ruční pole, výchozí „Friendly match“/„Training“ | „vs FK Dubina“ z rozpisu, jinak „Trénink“ | rozpis | S | žádné | 2 |
| **Soupeř, doma/venku** (detail) | ruční pole | z rozpisu podle času výkopu | `Fixture.opponent`, `isHome` | S | žádné | 1 |
| **Skóre** (detail) | ruční krokování | z aktualizovaného kalendáře, pokud v názvu události přibude výsledek („2:1“ – `FixtureTitle` ho už umí oddělit) | ICS / kalendář iPhonu | S | neúplné u kalendářů bez výsledků | 3 |
| **Náročnost (RPE)** (detail na iPhonu) | ruční volba 1–10 po tréninku | zůstává hodnocení hráče, ale jedním klepnutím na hodinkách hned po konci + připomínka za 30 min, když chybí; pokud Apple u našeho workoutu uloží svůj odhad, ukázat ho jako nápovědu | `HKQuantityType(.workoutEffortScore)` / `.estimatedWorkoutEffortScore` (iOS 18 / watchOS 11) | S–M | odhad Apple pro fotbal není potvrzený | 1 |
| **Poznámky** (detail) | ruční | nechat ručně, nepovinné | – | – | – | – |
| **Import: zápas, nebo trénink** | dialog po výběru souboru | rozhodnout podle rozpisu (datum odpovídá zápasu) nebo podle průběhu (dvě části s pauzou ~15 min, ~90 min); ptát se jen když nejde rozhodnout | rozpis, intervaly v GPX/TCX/FIT | S | žádné | 2 |
| **Ranní dotazník** | 5 otázek denně | **musí zůstat ručně** (hodnotou je pocit hráče); zrychlit: odpověď z notifikace nebo z komplikace na hodinkách, připomínka v čas obvyklého probuzení | spánek ze Zdraví (čas probuzení) | S | – | 2 |
| **Ranní HRV s pásem** | ruční spuštění měření | spustit samo, když se ráno (okno po probuzení) připojí pás a je otevřená obrazovka Dnes | CoreBluetooth + čas probuzení ze Zdraví | S | – | 3 |
| **Datum dalšího zápasu** (Dnes) | ruční, pokud chybí rozpis | z rozpisu (hotovo); bez rozpisu navrhnout podle vzoru minulých zápasů („obvykle v sobotu“) | historie zápasů | S | špatný odhad → jen návrh | 3 |
| **FIFA 11+ „hotovo“** | ruční klepnutí | zeptat se jedním klepnutím na konci tréninku („Dal jsi FIFA 11+?“) | – | S | – | 3 |
| **Klub, soutěž, zdroj rozpisu** (onboarding, nastavení) | ruční text + výběr zdroje | země z `Locale.current.region`; když hráč povolí kalendář, najít kalendář se zápasy (události typu „A – B“) a navrhnout ho i s názvem klubu (nejčastější tým v názvech) | EventKit, `FixtureTitle` | M | čtení celého kalendáře – až po souhlasu, zpracování jen v telefonu | 2 |
| **Tréninkové dny** (nastavení připomínky FIFA 11+) | ruční výběr dnů | odvodit z historie (den v týdnu s tréninkem ve ≥ 50 % z posledních 6 týdnů) a nabídnout k potvrzení | historie tréninků | S | žádné | 2 |
| **Čas připomínky dotazníku** | ruční krokování hodin | obvyklý čas probuzení + 15 min | spánek ze Zdraví | S | – | 3 |
| **Zóny, délka sprintu** | výchozí, lze měnit | nechat výchozí, osobní zóny zapnout samy po naučení top rychlosti (s oznámením) | `PlayerProfile` | S | – | 4 |
| **Jednotky, jazyk, vzhled** | jazyk a vzhled podle systému | jednotky z `Locale.measurementSystem` | Foundation | S | – | 4 |
| **Sběr dat pro kopy (beta)** | ruční přepínač | nechat jako volbu (baterie, ~1 MB/zápas) | – | – | – | – |
| **Zálohy** | ruční „Back up all data“ | automaticky: týdenní lokální záloha + iCloud (připravené, čeká na placený vývojářský účet) | `CloudBackup`, později SwiftData + CloudKit | S | – | 2 |
| **Oprávnění** (Zdraví, poloha, Bluetooth, notifikace, kalendář) | systémové dialogy | ptát se až ve chvíli, kdy funkci hráč použije (Bluetooth už takhle je); nic víc automatizovat nelze | systém | S | musí zůstat | – |

## 2. Top 10 změn podle toho, kolik práce ubere

1. **Zápas z rozpisu všude (M).** Co ubere: volba Zápas/Trénink při startu, soupeř, doma/venku, název, typ při importu.
   Náčrt: přidat nejbližší zápasy (±1 den) do `WatchSettings` (application context už existuje); `StartView` předvybere „Zápas“ a délku poločasu; `AppModel.ingest` po příjmu záznamu najde fixture podle `startDate` (±3 h) a vyplní `details.name/opponent/isHome`; import použije stejnou funkci. Logika v AppCore (`Fixtures.match(for:)`) s testy.
   **Stav (#95):** hotovo. Hodinky nabídnou zápas od hodiny před výkopem do půl hodiny po něm (soupeř, čas výkopu, délka poločasu). Zápas z hodinek po synchronizaci dostane soupeře, název, doma/venku, soutěž a skóre (`FixtureAutofill` nad `MatchDiaryPrefill.fixture`, ±3 h). Import GPX/TCX/FIT pozná typ podle rozpisu a tréninkového týdne a ptá se jen, když neví. Druh zvolený na hodinkách aplikace nemění.
2. **Start v pravou chvíli (M).** Co ubere: hledání aplikace na hodinkách.
   Náčrt: iPhone naplánuje lokální notifikaci 20 min před výkopem a v obvyklý čas tréninku (z historie) s akcí, která zavolá `HKHealthStore.startWatchApp(with:)` s konfigurací fotbal/venku; hodinky v `handle(_ workoutConfiguration:)` otevřou předvybraný start. Komplikace: `TimelineEntryRelevance` na čas výkopu, na watchOS 26 RelevanceKit podle času a místa. Ověřit na zařízení hlášený problém s výchozí konfigurací.
3. **Poločas a konec bez klepání (M).** Co ubere: zapomenuté „Half-time“/„End“ a rozbité statistiky poločasů.
   Náčrt: v `SessionRecorder` detektor nečinnosti (rychlost < 1 km/h a pokles tepu > 5 min) → na hodinkách haptická nabídka „Poločas?“; na iPhonu po přijetí dodatečně rozdělit periody podle nejdelší pauzy uprostřed zápasu, když hráč poločas neoznačil. Testy na syntetických zápasech.
4. **Kratší onboarding (S).** Co ubere: 4–5 otázek při prvním spuštění.
   Náčrt: rok narození ze Zdraví (`dateOfBirthComponents()`, pole jen když chybí); otázku na max. tep vypustit (výchozí odhad, pak naměřené); pozici a nohu přesunout do nastavení; země rozpisu z `Locale`.
   **Stav (#98):** hotovo. Úvod má 3 kroky místo 4: Přístup (rok narození ze Zdraví, pole jen když tam chybí) → Kde hraješ (země podle telefonu) → Hodinky. Max. tep: nový zdroj `automatic` = odhad podle věku, zvýší se, když trénink naměří víc (nikdy se nesníží). Pozice a noha jen v Nastavení. Jednotky aplikace nemá (vše metricky), takže z telefonu není co brát.
5. **RPE jedním klepnutím na hodinkách (S–M).** Co ubere: otevírání iPhonu po tréninku a dohledávání tréninku.
   Náčrt: na `FinishedView` řada 1–10 (digital crown), hodnota jde s přenosem; když chybí, iPhone za 30 min pošle notifikaci s rychlou volbou. Na iOS 18+ přečíst k našemu workoutu `estimatedWorkoutEffortScore` a ukázat jako nápovědu, nikoli předvyplnit (aby se nezkreslilo hodnocení).
6. **Tréninkové dny a časy připomínek se naučí samy (S).** Co ubere: nastavování dnů a hodin.
   Náčrt: AppCore funkce nad historií (dny v týdnu s tréninkem ve ≥ 50 % z 6 týdnů); čas dotazníku = medián probuzení ze spánku + 15 min; nabídnout jednou k potvrzení, pak udržovat.
   **Stav (#100):** hotovo (`RoutineLearner`). Bez nastaveného rozvrhu nabídne Dnes kartu „Vypadá to, že trénuješ …“ (den a začátek tréninku ve ≥ 3 různých týdnech z 6, začátky do 90 min = jeden termín, zaokrouhleno na 15 min). Připomínka dotazníku jde podle mediánu probuzení za 14 dní + 15 min, dokud hráč čas sám nezmění.
7. **Rozpis najde aplikace sama (M).** Co ubere: hledání odkazu a psaní názvu klubu, ruční zadávání skóre.
   Náčrt: po povolení kalendáře projít kalendáře, spočítat události s fotbalovým názvem (`FixtureTitle`), nabídnout ten nejlepší a nejčastější název týmu jako klub; skóre převzít z aktualizovaného názvu události.
   **Stav (#101):** hotovo. Když je kalendář povolený a rozpis není nastavený, Klub a zápasy nabídne nalezený kalendář i s klubem (`FixtureCalendarDetector`). Klub se doplní i z ICS odkazu. Skóre z názvu události se po obnovení rozpisu propíše do zápasu, pokud ho hráč nezadal.
8. **Hřiště samo + paměť hřišť (S).** Co ubere: obchůzku rohů, výběr hřiště v detailu a opakované zadávání stejného hřiště.
   Náčrt: automatickou detekci dělá jiný agent; doplnit přiřazení nejbližšího uloženého hřiště podle polohy při příjmu záznamu.
   **Stav (#106 + paměť hřišť):** hotovo (`PitchMemory` v AppCore, testy `PitchMemoryTests`).
   - **Pamatuje si samo.** Každý obrys, který hráč potvrdí (Uložit v editoru, rohy z hodinek, hřiště z OpenStreetMap), se uloží jako hřiště. Přepínač „Uložit i jako hřiště na příště“ (dřív vypnutý) nahradila volba „Nepamatovat si toto hřiště“ (výchozí vypnutá, obrys pak platí jen pro jeden trénink).
   - **Bez duplicit.** Stejné hřiště je obrys se shodou IoU ≥ 0,6 (průnik / sjednocení) nebo stejná cesta/relace OSM. Pak se neuloží nové, ale aktualizuje existující: obrys potvrzený hráčem nahradí starý, `savedAt` se posune; obrys, který aplikace našla sama (OSM po synchronizaci), obrys od hráče nikdy nepřepíše. Pravidlo „≥ 60 % menšího obrysu“ jsem nepoužil: sloučilo by malé hřiště (5+1, polovinu) s velkým, ve kterém leží (IoU 0,1–0,5).
   - **Název sám.** Pořadí: `name` hřiště v OSM → jeho `operator` (často klub) → název areálu nebo stadionu kolem (`leisure=sports_centre|stadium` s `name`, dotaz Overpass je teď vrací taky) → adresa z Apple Map (`CLGeocoder`, ulice → čtvrť → obec): „Pitch at Polní“ / „Hřiště – Polní“ → „Hřiště N“. Klíč `club=*` název nenese (je to druh klubu, [OSM wiki](https://wiki.openstreetmap.org/wiki/Key:club)), proto `operator` ([OSM wiki](https://wiki.openstreetmap.org/wiki/Key:operator)). Dva stejné názvy dostanou „ 2“. Geokodér dostane jen střed hřiště a ptá se jen se zapnutým „Hledat hřiště automaticky“. Hráč může přejmenovat.
   - **Pozná hřiště při startu.** iPhone posílá hodinkám v `WatchSettings.pitches` nejvýš 8 uložených hřišť nejblíž hřišti, kde hráč hrál naposledy (~0,3 KB na hřiště). Hodinky vezmou medián prvních 5 fixů s přesností ≤ 25 m; leží-li na hřišti (z vnořených to menší) nebo do 100 m od jeho čar, pošlou trénink s `pitchID` a `pitchChoice = automatic` a ukážou název na obrazovce Uloženo.
   - **Kontrola po synchronizaci.** Pravidlo ≥ 60 % trasy na hřišti zůstává: když trasa leží na jiném uloženém hřišti, aplikace volbu hodinek přepíše; když na žádném, volbu zahodí a zkusí OSM. Při méně než 60 fixech rozhodne poloha startu. Volbu hráče (výběr v detailu, Uložit v editoru) a starší záznamy bez `pitchChoice` aplikace nemění. Hřiště jde v tréninku kdykoli změnit (detail, editor na obrazovce Hřiště).
   - **Seznam hřišť.** Řazení podle posledního použití; u každého počet tréninků a datum posledního (z `SessionSummary.pitchLink`, starší index se jednou přepočítá). Přejmenovat, sloučit do jiného (cíl si nechá obrys a název, tréninky sloučeného přes `mergedIDs` ukazují na cíl, i když hodinky později pošlou staré ID), smazat (tréninky se vrátí k obrysu odhadnutému z trasy).
   - **Limit kontextu hodinek:** Apple velikost `updateApplicationContext` nedokumentuje, chyba `WCError.payloadTooLarge` existuje ([Apple](https://developer.apple.com/documentation/watchconnectivity/wcerror/payloadtoolarge)); neoficiálně (zpětně zjištěno z privátních symbolů) 262 144 B, v praxi se uvádí ~200–256 KB ([M. P., blog](https://blog.martinp7r.com/posts/size-limits-for-watchconnectivity-data-transfers/), [RunPlan](https://www.runplan.app/blog/iphone-watch-sync-war-story)). 8 hřišť ≈ 2,5 KB, test hlídá < 4 KB. Jistota střední (limit není oficiální, naše velikost je změřená).
9. **Pás a ranní HRV bez ovládání (S).** Co ubere: párování v šatně a spouštění měření.
   Náčrt: když skenování najde právě jeden pás, připojit; obrazovka HRV spustí odpočet sama, jakmile je pás připojený a je ranní okno (do 2 h po probuzení).
   **Stav (#103):** hodinky v PR #137. Telefon: obrazovka Ranní HRV po připojení pásu odpočítá 10 s (zrušit / spustit hned, haptika) a měření spustí sama; jen s otevřenou obrazovkou, jednou za otevření a ne, když je dnešní hodnota uložená. Ranní okno se nehlídá: obrazovku hráč otevírá sám.
10. **Automatické zálohy a jednotky (S).** Co ubere: myslet na zálohu a nastavovat jednotky.
    Náčrt: týdenní automatická záloha do souborů aplikace (+ iCloud po zakoupení vývojářského účtu); jednotky podle `Locale.measurementSystem`.

## 3. Co musí zůstat na hráči a proč

- **Ranní dotazník** – měří subjektivní pocit (únava, spánek, bolest, stres, nálada); právě ten je v týmových sportech nejcitlivější ukazatel. Automaticky ho nahradit nejde, jen zrychlit (notifikace, komplikace).
- **Náročnost (RPE)** – metoda sRPE je validní, protože jde o vnímanou náročnost hráče; dopočítat ji z tepu by z ní udělalo jinou metriku. Jen zjednodušit zadání.
- **Souhlasy** – oprávnění Zdraví, polohy, Bluetooth, kalendáře a notifikací jsou systémová; sdílení dat s testery vyžaduje výslovný souhlas (tep je zdravotní údaj, čl. 9 GDPR).
- **Pozice, noha, poznámky, značky** – zná je jen hráč; jsou nepovinné.
- **Sběr dat pro kopy** – stojí baterii a místo, má zůstat volbou.
- **Mazání dat, obnova ze zálohy, převzetí nastavení ze zálohy** – nevratné kroky, vždy s potvrzením.

## 3a. Výhled: sdílená databáze hřišť (zatím nic neodesíláme)

Dnes si hřiště pamatuje jen telefon (nastavení, zálohy). Další krok: hřiště, které už někdo potvrdil, dostane další hráč automaticky, i když chybí v OpenStreetMap.

- **Kde:** (a) veřejná databáze CloudKit – iCloud v aplikaci vyžaduje placený Apple Developer Program (`docs/ICLOUD.md`, `docs/COMMUNITY.md`); (b) vlastní server (API + databáze) – provoz, náklady, zabezpečení a GDPR jsou na nás; (c) doplnit chybějící hřiště přímo do OpenStreetMap – veřejné (ODbL), ale potřebuje účet OSM a ruční editaci podle pravidel OSM, není to automat.
- **Co sdílet:** jen geometrii obrysu (4 rohy, zaokrouhlené na ~1 m) a případně název z OSM. Nikdy kdo na hřišti hrál, kdy, jak často, trasu, tep, název napsaný hráčem („Martinovo hřiště“) ani počítadla použití.
- **Proč jen geometrie:** záznam „hráč X byl na hřišti Y v čase T“ prozradí, kde a kdy člověk pravidelně trénuje: kdy je pryč z domova, kde ho najít (u mládeže zvlášť citlivé). Poloha přiřazená k osobě je osobní údaj podle GDPR. Obrys veřejného hřiště sám o sobě nikoho neidentifikuje.
- **Past CloudKitu:** každý záznam ve veřejné databázi nese od serveru `creatorUserRecordID` a `creationDate` a nejde je vypnout ([Apple Developer Forums 776487](https://developer.apple.com/forums/thread/776487), [CloudKit 101](https://www.rambo.codes/posts/2020-02-25-cloudkit-101)). ID je pseudonym v rámci kontejneru, ale stálý: dá se z něj složit, kdo kdy které hřiště nahrál. Ochrana: nahrávat až po několika použitích a se zpožděním v týdenní dávce, nikdy záznam neaktualizovat při dalším tréninku, a raději slučovat na vlastním serveru, který autora a čas neukládá. Jistota střední (oficiální dokumentace Applu to přímo neříká).
- **Čtení:** stejně jako dnes u Overpass jen box kolem tréninku, nic o hráči. Slučovat stejným pravidlem IoU ≥ 0,6; hřiště ukázat dalším až po potvrzení aspoň dvěma nezávislými hráči (proti nesmyslům), bez ukládání, kdo potvrdil.
- **Rozhodnutí na Martinovi:** placený účet (CloudKit), nebo vlastní server; do té doby zůstává paměť hřišť jen v telefonu.

## 4. Zdroje a jistota

- `workoutEffortScore` / `estimatedWorkoutEffortScore` (iOS 18 / watchOS 11), čtení přes `predicateForWorkoutEffortSamplesRelated`, zápis přes `relateWorkoutEffortSample`: [Apple Developer Forums 763539](https://developer.apple.com/forums/thread/763539), [Sasquatch Studio](https://sasq.ca/blog/2025/4/28/reading-writing-workout-effort-scores). Jistota vysoká u názvů a dostupnosti; **neověřeno**, zda Apple odhaduje náročnost u fotbalových workoutů z aplikací třetích stran – Apple uvádí odhad „pro většinu kardio tréninků“ ([bílá kniha Apple, 11/2024](https://www.apple.com/health/pdf/Heart_Rate_Calorimetry_Activity_on_Apple_Watch_November_2024.pdf)), fotbal výslovně nejmenuje ([typy tréninků](https://support.apple.com/en-us/105089)). Ověřit na zařízení.
- `HKHealthStore.startWatchApp(with:)`: [Apple sample SpeedySloth](https://developer.apple.com/library/archive/samplecode/SpeedySloth/Listings/SpeedySloth_SpeedySloth_WorkoutViewController_swift.html); hlášený problém s výchozí konfigurací od iOS 14 ([Developer Forums 662634](https://developer.apple.com/forums/thread/662634)) – **neověřeno**, zda trvá.
- Smart Stack: `TimelineEntryRelevance` ([WWDC23](https://developer.apple.com/videos/play/wwdc2023/10029/)), RelevanceKit ve watchOS 26 – relevance podle času, místa a kategorií míst ([WWDC25 What's new in watchOS 26](https://developer.apple.com/videos/play/wwdc2025/334/), [What's new in widgets](https://developer.apple.com/videos/play/wwdc2025/278/)); přesné API **neověřeno**.
- `CLMonitor` (iOS 17+), limit 20 podmínek, na iOS 18 nutné `CLServiceSession` pro události na pozadí: [Developer Forums 757002](https://developer.apple.com/forums/thread/757002). Jistota střední.
- Charakteristiky HealthKitu (`dateOfBirthComponents()`, `biologicalSex()`), jen čtení, stav souhlasu se ke čtení nezjistí: [Developer Forums 716779](https://developer.apple.com/forums/thread/716779), [DevFright](https://www.devfright.com/reading-characteristic-data-from-healthkit/). Jistota vysoká.
- Automatická detekce tréninku ve watchOS funguje jen pro aplikaci Cvičení od Apple; aplikace třetích stran ji nemají – proto návrh přes notifikace a Smart Stack (odvozeno, oficiální vyjádření Apple k tomu nemám).
