# Widgety připravenosti

Widget „Připravenost“ ukazuje dnešní semafor s číslem připravenosti 0–100, doporučený trénink a další zápas (nebo výzvu k rannímu dotazníku). Číslo je stejné jako na kartě Dnes (`ReadinessScoring`, docs/research/algorithms/IMPLEMENTED_READINESS.md 3a); v den „Není mi dobře“ a dokud nemá výsledek aspoň 2 ukazatele, widget ukazuje jen semafor jako dřív.

## Kde je

| Zařízení | Velikosti | Obsah |
|---|---|---|
| iPhone, plocha | malý | semafor s číslem („82 · Připraven“), „Dnes“ + typ tréninku, počet ukazatelů mimo normál nebo výzva k dotazníku |
| iPhone, plocha | střední | totéž + čtyři ukazatele se stavem a body v čísle, zátěž týdne v % obvyklé, další zápas |
| iPhone, zamčená obrazovka | kruh, obdélník, řádek | kruh: číslo v ukazateli 0–100 (bez čísla semafor); obdélník: „82 · Připraven“, trénink, zápas/dotazník; řádek: „54 · Ubrat · Lehký trénink“ |
| Apple Watch | obdélník (i Smart Stack), kruh, roh, řádek | totéž jako zamčená obrazovka; roh: číslo (bez čísla semafor) a zahnutý popisek s krátkým názvem tréninku „Nalehko“ |

Klepnutí otevře záložku Dnes od začátku: zavře otevřené podstránky a odroluje nahoru, kromě rozběhnuté posilovny (U3). Když dnes chybí dotazník, na iPhonu ho rovnou otevře (`footballbuddy://checkin`) a řádek widgetu říká „Klepni a vyplň“; hodinky dotazník nemají, takže tam řádek jen připomíná „Ranní dotazník“ a klepnutí otevře Dnes. Na iPhonu ráno (5–11 h) i se snímkem ze včerejška, protože ten znamená, že dnešní dotazník ještě není (H15). Během úvodního nastavení jen otevře aplikaci, dotazník by jinak vyskočil až po jeho konci (docs/AUTOMATION.md §6).

**Dlouhé názvy tréninku.** Nejdelší plný název má v každém jazyce 14–27 znaků (en „Main training day“ 17, cs „Hlavní tréninkový den“ 21, de „Mittleres Training“ 18, fr „Séance modérée“ 14, es „Día de entrenamiento fuerte“ 27, pl „Główny dzień treningowy“ 23). Proto má každý typ ještě krátký název (`WidgetStrings.shortAdvice`, např. „Hlavní den“, „Haupttag“, „Día fuerte“) s nejvýš 12 znaky; hlídá to test `shortAdviceTitlesFitTheWatchCorner`. Limit 12 je rozhodnutí aplikace, ne číslo od Applu: [HIG Complications](https://developer.apple.com/design/human-interface-guidelines/complications) udává pro roh jen výchozí velikost písma, délku textu ne. 12 znaků mají jednoslovné názvy regenerace v němčině, francouzštině a španělštině, kratší být nemůžou. Roh ukazuje vždy krátký název, protože popisek v rohu je jediný text, ukazatel nebo průběh a z několika pohledů si vybere systém sám ([`widgetLabel(label:)`](https://developer.apple.com/documentation/swiftui/view/widgetlabel(label:))), takže `ViewThatFits` tam nejde. Řádek zkouší přes `ViewThatFits` (Apple ho pro různé velikosti doporučuje v [Migrating ClockKit complications to WidgetKit](https://developer.apple.com/documentation/widgetkit/converting-a-clockkit-app)) postupně „54 · Ubrat · Lehký trénink“, „54 · Ubrat · Nalehko“ a „Nalehko“; obdélník plný název, a když se nevejde, krátký. Jak dlouhý text se do rohu a řádku na skutečných hodinkách vejde, je potřeba ověřit na zařízení (CI widgety nefotí).

**Soukromí (S12, 4. 12. 2026).** Číslo a úroveň připravenosti, stav a body ukazatelů, počet ukazatelů mimo normál a den „Není mi dobře“ jsou ve všech velikostech označené `privacySensitive`. Systém je skryje jen tam, kde to hráč v Nastavení iPhonu (Allow Access When Locked → Lock Screen Widgets) nebo hodinek zvolí; barva úrovně je pak neutrální a řádek (inline) ukáže jen krátký název tréninku. Doporučený trénink, zápas a výzva k dotazníku zůstávají vidět. Jestli to systém skrývá spolehlivě (vývojáři hlásí potíže s Face ID), je potřeba ověřit na zařízení.

Rozšíření widgetů na hodinkách (`WatchComplication`) nese ještě komplikaci Start a od watchOS 26 ovládací prvky Spustit zápas a Spustit trénink (Ovládací centrum, Smart Stack, Akční tlačítko na Ultra), viz `docs/AUTOMATION.md` §5.

Rozšíření widgetů na iPhonu (`iOSWidgets`) nese od iOS 18 ovládací prvky Ranní dotazník a Přidat trénink (Ovládací centrum, zamčená obrazovka, Akční tlačítko). Když systém spustí jejich akci v rozšíření (aplikace neběží), rozšíření nechá obrazovku v App Group (`ControlRequest`, platí 2 minuty) a aplikace ji otevře, jakmile se zobrazí. Podrobnosti v `docs/AUTOMATION.md` §5.

## Další zápas, Můj týden, Poslední výkon

Revize 24. 12. 2026: Připravenost zůstává. Zápas ukazovala jen na posledním řádku (a ten ráno zabere výzva k dotazníku), plán na týden ani odehrané výkony žádný widget neměl.

| Widget | Velikosti | Obsah | Klepnutí |
|---|---|---|---|
| Další zápas | malý, střední, zamčená obrazovka (kruh, obdélník, řádek); hodinky (obdélník, kruh, roh, řádek) | kolik dní zbývá, soupeř, den, výkop, doma/venku; střední i zápas po něm | Zápasy |
| Můj týden | malý, střední, obdélník na zamčené obrazovce | střední: 7 dní ikonami, dnešek a další den s programem slovy; malý a obdélník: tři nejbližší dny | plán týdne |
| Poslední výkon | malý, střední, obdélník na zamčené obrazovce | vzdálenost (bez GPS čas), soupeř nebo druh, datum, nejvyšší rychlost, sprinty; střední i čas a kolik % obvyklé vzdálenosti to bylo | ten trénink nebo zápas |

- **Proč tyhle tři:** jeden widget má podle [HIG Widgets](https://developer.apple.com/design/human-interface-guidelines/widgets) nést jednu jednoduchou myšlenku spojenou s účelem aplikace a otevřít přesně to, co ukazuje. Odpočet do zápasu je u fotbalových widgetů běžný ([Clubscreen](https://skoroapps.com/clubscreen/), [FanBadge](https://apps.apple.com/gh/app/fanbadge-football-fan-widgets/id6761380741)), skóre regenerace, zátěže a spánku mají [WHOOP](https://support.whoop.com/s/article/How-to-Add-the-WHOOP-iOS-Widget) a [Athlytic](https://apps.apple.com/us/app/athlytic-fitness-recovery/id1543571755). Které widgety lidé opravdu používají, průzkum nedoložil; výběr je úsudek.
- **Bez otevření aplikace:** odpočet i týden se posunou o půlnoci samy. Známé jsou dva zápasy a sedm dní od posledního otevření, pak widget požádá o otevření aplikace.
- **Obvyklá vzdálenost** je medián 3–8 předchozích výkonů stejného druhu za 90 dní; výkony s GPS jen z části se nepočítají. Volba aplikace, ne číslo ze studie.
- **Soukromí:** čísla posledního výkonu jsou `privacySensitive` jako připravenost (S12). `PlayerWidgetData` zůstává v App Group iPhonu, na hodinky nejde.
- **Snímky:** obrazovka `widgets` v demo režimu ukazuje widgety uvnitř aplikace, protože CI plochu nefotí.
- **Nepřidáno:** spánek zvlášť (je v Připravenosti), odznaky a série (netýkají se dneška), Live Activity (nahrává se na hodinkách).

## Jak se data dostanou do widgetu

1. Aplikace na iPhonu spočítá `ReadinessSnapshot` (AppCore) ze stejných výpočtů jako obrazovka Dnes (včetně příznaku „nemocný“: widget pak píše „Dnes odpočinek“ místo počtu ukazatelů mimo normál; číslo `score` a body ukazatelů `points` jsou volitelné, takže starší snapshot se dál přečte): po dotazníku, ranním HRV, načtení Zdraví, synchronizaci tréninku, změně nastavení nebo rozpisu, při každém otevření aplikace a při odchodu z ní (tím se do widgetu dostanou i změny, které snapshot samy neposílají, třeba důležitý zápas nebo otázky na úroveň). Snapshot nese další zápas a zápas po něm (`followingMatch`, volitelný).
2. iPhone: snapshot uloží do sdíleného úložiště App Group `group.com.martin.footballbuddy` a zavolá `WidgetCenter.shared.reloadAllTimelines()` jen když se obsah změnil nebo se změnil den (šetří rozpočet obnov widgetů).
3. Hodinky: snapshot jde v application contextu WatchConnectivity spolu s nastavením; aplikace na hodinkách ho uloží do App Group na hodinkách a obnoví widgety. Neznámou úroveň nebo stav ukazatele z novějšího iPhonu přečte jako „neznámá“ / „málo dat“, takže snapshot nezahodí (`docs/AUTOMATION.md` §3b).
4. Widget má záznamy na teď, o půlnoci, v 5:00 a 11:00 a na konci dnešního zápasu (výkop + 2 h, jako `Fixture.assumedEnd`), takže sám přejde do stavu „Otevři Football Buddy pro aktualizaci“, když je snapshot ze včerejška, po zápase ukáže zápas po něm místo „dnes“ a mění relevanci ve Smart Stacku (vysoká v den zápasu do jeho konce a ráno, dokud chybí dotazník, na hodinkách také, i když se tam dotazník vyplnit nedá: úroveň a trénink ve Smart Stacku platí dál, otevřená otázka je rozhodnutí pro Martina; na iPhonu ráno 80 i se snímkem ze včerejška, H15; na hodinkách starý snímek dál 5, protože otevření aplikace na hodinkách snímek neobnoví).

## Co potřebuje účet vývojáře

- Widgety potřebují **App Group** (sdílené úložiště mezi aplikací a rozšířením widgetu, na iPhonu i na hodinkách). Bez něj widget jen ukazuje výzvu otevřít aplikaci.
- Zda App Group funguje i s **bezplatným** účtem (Personal Team), se zdroje rozcházejí: blog Expo a hlášení z října 2026 podle tabulky Apple „Supported capabilities“ uvádějí, že ano; jiné (starší) návody tvrdí, že ne. Tabulku Apple se nepodařilo strojově přečíst. Proto je App Group v `project.yml` zapnutá a kód se bez něj chová bezpečně (`containerURL` vrátí `nil`).
- **Když Xcode při podpisu s bezplatným účtem App Group odmítne:** odeber řádky `com.apple.security.application-groups` u cílů `iOSApp`, `iOSWidgets`, `WatchApp` a `WatchComplication` v `project.yml` a spusť `xcodegen generate`. Aplikace pak funguje dál, jen widgety ukazují výzvu otevřít aplikaci a ovládací prvky na iPhonu možná při studeném startu otevřou aplikaci tam, kde byla, místo dotazníku. Po zaplacení Apple Developer Programu řádky vrať.
- iCloud (zálohy, synchronizace) placený účet potřebuje vždy, viz `docs/ICLOUD.md`.

## Ověřit na zařízení

- Widget se objeví v galerii widgetů (plocha, zamčená obrazovka, hodinky) v jazyce telefonu.
- Po vyplnění dotazníku se widget do pár sekund změní (výzva zmizí).
- Na hodinkách se snapshot objeví po spárování a otevření aplikace na iPhonu; ve Smart Stacku je widget ráno nahoře.
- Druhý den ráno bez otevření aplikace widget ukáže „Otevři Football Buddy pro aktualizaci“.
- Podpis s bezplatným účtem: projde App Group? (viz výše)
- iOS 18+: Ranní dotazník a Přidat trénink jsou v galerii ovládacích prvků (Ovládací centrum, zamčená obrazovka, Nastavení > Akční tlačítko > Ovládací prvky) v jazyce telefonu. Klepnutí otevře dotazník (nebo Přidat trénink), i když aplikace předtím neběžela (vynutit ukončení a zkusit znovu).
- iOS 17: widget připravenosti funguje dál a ovládací prvky se nenabízejí.
- H15: ráno bez otevření aplikace od včerejška je widget na iPhonu ve Smart Stacku nahoře a klepnutí otevře dotazník; na hodinkách widget nahoru nejde.
- S12: s vypnutými widgety na zamčené obrazovce (Allow Access When Locked) zamčený iPhone skryje číslo, úroveň a ukazatele, doporučení a zápas zůstanou; na hodinkách totéž ve sníženém jasu. VoiceOver přitom přečte jen „Připravenost“ a doporučení, ne číslo, úroveň, počet ukazatelů ani nemoc (popisky se při skrytí přepínají podle `redactionReasons`); zda je při redakci čte i systém jinak, ověřit. Když ne: nahlásit (WP10 §10).
- U3: s otevřenou podstránkou na Dnes ukáže klepnutí na widget Dnes nahoře; s rozběhnutou posilovnou zůstane posilovna.

## Rozhodnutí

- **W1 (H15), rozhodnuto 4. 12. 2026, hotovo:** na iPhonu ráno (5–11 h) se snímkem ze včerejška relevance 80 a klepnutí rovnou na dotazník (`ReadinessSnapshot.awaitsTodaysCheckIn`); na hodinkách dál 5, protože otevření aplikace na hodinkách snímek neobnoví. Starší snímek (předevčírem a dřív) dál 5. Text widgetu zůstává „Otevři Football Buddy pro aktualizaci“.
