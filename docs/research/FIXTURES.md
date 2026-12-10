# Rozpisy zápasů: odkud je brát bez vlastního serveru

Stav k 28. 11. 2026. Cíl: hráč při prvním spuštění zadá zemi, soutěž a klub, aplikace si stáhne rozpis jeho týmu (datum, čas, soupeř, doma/venku, hřiště) a `DayPlanner` podle něj plánuje týden (MD+1, MD−1 atd.). Aplikace nemá vlastní server.

Značky jistoty: **ověřeno** = sám jsem otevřel stránku nebo stáhl data; **zdroj třetí strany** = tvrdí to cizí stránka, neověřil jsem; **odvozeno** = můj závěr.

## Shrnutí

1. **Výběr „země → soutěž → klub“ ze seznamu přímo v aplikaci jde bez serveru jen tam, kde existuje veřejné strojově čitelné rozhraní.** Z prověřených zemí to splňuje jen Slovensko (nedokumentované JSON API bez klíče, podmínky nejasné). Česko, Německo a Anglie mají data za ochranou proti botům nebo s podmínkami, které strojové čtení zakazují.
2. **Nejširší a právně nejčistší cesta je kalendářový odkaz (iCal/ICS, webcal), který si hráč jednou vloží.** Rakouský svaz takový odkaz pro každý tým vydává oficiálně a funguje (ověřeno). Stejný formát dávají týmové aplikace (SpielerPlus/TeamPlus) a sdílené kalendáře Google/iCloud.
3. **Druhá cesta je kalendář v iPhonu přes EventKit.** Hráč si rozpis přidá do Kalendáře (odběr nebo aplikace jako Spond, která zapisuje přímo do kalendáře) a ve Football Buddy jen vybere, který kalendář jsou zápasy. Potřebuje to plný přístup ke kalendáři.
4. **Profesionální ligy:** OpenLigaDB (bez klíče, licence ODbL) je použitelná přímo z aplikace; football-data.org a TheSportsDB potřebují klíč a mají limity, které se pro veřejnou aplikaci bez serveru nehodí.
5. **Vždy musí zůstat ruční zadání** (datum dalšího zápasu už aplikace umí) a doplnit opakování („každou sobotu v 15:00“).

## Země po zemích

| Země | Oficiální systém | Formát použitelný v aplikaci | Jak hráč najde odkaz | Podmínky a legalita | Stabilita odkazu | Jistota |
|---|---|---|---|---|---|---|
| **Rakousko** | ÖFB, stránky klubů `vereine.oefb.at`, data `fussballoesterreich.at` | **iCal pro každý tým** (`webcal://www.fussballoesterreich.at/netzwerk/icalendar/<id>.ics`) | Stránka klubu na oefb.at → „Termine“ → ikona kalendáře u týmu → odkaz končící `.ics` | Odkaz je určený k odběru do kalendáře; `robots.txt` blokuje jen AI a SEO roboty, ne `/netzwerk/` | **Velmi dobrá:** odkaz ze stránky starší cca 9 let vrací aktuální sezónu 2026/27 | **Ověřeno** (stažený soubor) |
| **Slovensko** | SFZ, ISSF → Futbalnet na `sportnet.sme.sk/futbalnet` | JSON API bez klíče `sutaze.api.sportnet.online/api/v2` (týmy klubu, zápasy týmu) | V aplikaci by šlo vyhledat klub; klub má stálé ID (`issf_club_…`) | Nedokumentované; veřejné podmínky Futbalnetu jsem nenašel; Sportnet plánoval placený přístup s klíčem | ID klubu stálé, **ID týmu se mění každou sezónu** | **Ověřeno**, že API odpovídá; podmínky **neověřeny** |
| **Česko** | FAČR, `fotbal.cz` / `is.fotbal.cz` | Podle cizího popisu má kalendář soutěže „Export do kalendáře“ (.ics) | Stránka soutěže na fotbal.cz v Safari | Web je za Cloudflare (ověřeno, i `robots.txt` vrací výzvu); patička zakazuje převzetí obsahu bez souhlasu FAČR (text zmiňuje články a fotografie) | Neověřeno | Export: **zdroj třetí strany**; Cloudflare: **ověřeno** |
| **Německo** | DFB, `fussball.de`, DFBnet | Žádný export ani API; oficiálně jen widgety pro nekomerční klubové weby s klíčem vázaným na doménu | – | Podmínky aplikace FUSSBALL.DE zakazují obsah „maschinell auszulesen“; výsledky jsou schválně zakódované písmem; komunitní převodníky na ICS existují, ale jsou neoficiální | ID týmu v URL, platí pro sezónu | **Zdroje třetích stran + citace podmínek** |
| **Anglie** | The FA, Full-Time (`fulltime.thefa.com`), aplikace Matchday | Žádný kalendářový export; Full-Time nabízí JavaScriptové widgety; synchronizace s kalendářem v Matchday je roky „Planned“ | – | Full-Time vrací běžnému HTTP klientovi 403 (ověřeno) | – | **Ověřeno** (403) + fórum FA |
| **Polsko** | PZPN, `laczynaspilka.pl`, regionální svazy, aplikace mPZPN | Žádné ICS ani veřejné API nenalezeno; mPZPN umí uložit zápas do kalendáře v telefonu (zřejmě jednorázově) | Stará stránka týmu `www2.laczynaspilka.pl/terminarz,druzyna,<ID>.html` | Nenalezeno | Neznámá | **Zdroje třetích stran** |
| **Profi ligy** | OpenLigaDB | JSON bez klíče, licence **ODbL** (uvést zdroj, odvozená databáze pod stejnou licencí) | Výběr ligy a týmu v aplikaci | Volné | Dobrá | **Ověřeno** z titulní stránky |
| | football-data.org | JSON s klíčem; zdarma 12 soutěží, 10 dotazů za minutu; povinný kredit „Data provided by football-data.org“ | – | Komerční použití zdarma nejasné; klíč v aplikaci by byl veřejný a limit sdílený všemi uživateli → potřeba serveru | Dobrá | Zdroje se rozcházejí |
| | TheSportsDB | Testovací klíč `123`, 30 dotazů za minutu, omezené výsledky | – | Podle třetí strany vydání v App Store vyžaduje placený klíč | Dobrá | Střední |
| **Týmové aplikace** | SpielerPlus/TeamPlus | `webcal://…/events/ics?…` (odběr kalendáře) | V aplikaci „Termine → Kalender abonnieren“ (Premium) | Funkce určená k odběru | Dobrá | Zdroje třetích stran |
| | Spond | Žádný odkaz; aplikace zapisuje události přímo do kalendáře v telefonu | – | – | – | Nápověda Spondu |

**Obecný vzor pro další země:** hledat (1) iCal/webcal u týmu na webu svazu, (2) veřejné JSON, ze kterého čte oficiální web nebo aplikace, (3) podmínky a `robots.txt`. Kde nic z toho není, zbývá kalendář v iPhonu (EventKit) nebo ruční zadání.

## Detaily k zemím

### Rakousko (doporučeno podporovat jako první s Českem)
- Návod klubu SC Hochwolkersdorf na vereine.oefb.at obsahuje odkaz `webcal://www.fussballoesterreich.at/netzwerk/icalendar/670725461856634215_485215725~665233785138604646-T-x.ics`. Stažení 28. 11. 2026 vrátilo `text/calendar` s `X-WR-CALDESC:Spielplan SC Hochwolkersdorf/Bromberg 2026/2027`, `X-PUBLISHED-TTL:PT6H` a událostmi s `DTSTART` v UTC, `SUMMARY:Domácí : Hosté`, `DESCRIPTION` = soutěž (např. „Freundschaftsspiel“), `UID` = číslo utkání, `LOCATION` = hřiště s adresou, `URL` = zápis o utkání. **Ověřeno.**
- Podle nápovědy TeamPlus se odkaz u každého týmu najde na stránce klubu v záložce „Termine“ pod červenou ikonou kalendáře (zdroj třetí strany, článek se nepodařilo otevřít, citováno z výsledku hledání).
- Bundesliga a 2. Liga mají vlastní kalendáře na oefbl.at.
- **Kontrola kódu 2. 12. 2026 (stejný odkaz stažený znovu, 1041 událostí):** názvy zápasů jsou „Domácí : Hosté“
  („Hochwolkersdorf : Wiesmath“). `FixtureTitle` dvojtečku s mezerami jako oddělovač týmů neznal, takže z tohoto
  kalendáře nenačetl žádný zápas („No matches found“) a nenašel ani klub. Opraveno, test `austrianFederationFeed`.
  Zrušené zápasy mají „Abgesagt - “ v názvu a zároveň `STATUS:CANCELLED`, aplikace je proto vynechá. **Ověřeno.**
- **Otevřené rozhodnutí F1 (kontrola 2. 12. 2026): kalendář za celý klub.** Ověřený odkaz obsahuje kromě A-týmu
  i rezervu („Hochwolkersdorf Res : Weikersdorf Res“), mládež U10–U15 a tréninky. Za zápas hráčova týmu aplikace
  bere každý název, kde jedna strana odpovídá klubu (shoda ≥ 0,5), takže hráč A-týmu dostane i zápasy rezervy
  a mládeže: o víkendu 3–5 „zápasů“ a plán týdne podle nich. Totéž obráceně pro hráče rezervy.
  **Možnosti:** (1) po načtení ukázat týmy nalezené v kalendáři („Hochwolkersdorf“, „… Res“, „… U13“) a hráč
  jeden vybere; strana s jiným označením týmu se pak nepočítá · (2) hráč označení týmu dopíše do názvu klubu
  a platí stejné pravidlo · (3) nechat. **Doporučení:** (1), jedno klepnutí bez psaní. Jistota střední, že jiné
  svazy a týmové aplikace dávají podobné klubové kalendáře (ověřený je jen tento). **Rozhodnuto 4. 12. 2026 (L22): (1), hotovo.** Po načtení kalendáře aplikace najde týmy klubu v názvech zápasů (strana, která odpovídá klubu; stejná slova bez zkratek jako SC nebo TJ jsou jeden tým, označení „Res“, „B“, „U13“ týmy odliší; `ClubTeams`). Když jsou aspoň dva, Klub a zápasy nabídne „Tvůj tým“ (nejvíc zápasů první, a „Všechny týmy“) a obrazovka Zápasy ho ukazuje nahoře, dokud hráč nevybere. Po výběru se počítají jen názvy, kde je jednou stranou vybraný tým; názvy s jedním týmem a zápasy bez strany klubu pak ne. Když nový kalendář vybraný tým nemá, volba se zruší a počítají se zase všechny týmy klubu.

### Slovensko
- `GET https://sutaze.api.sportnet.online/api/v2/public/issf_club_12264/teams?limit=3` vrátil týmy FK Senica pro sezónu 2026/2027 a `GET …/futbalnet/matches?teamIds=<id>` zápasy s `startDate`, `homeTeam`, `awayTeam`, `competition`, `round`. Bez klíče. **Ověřeno.** Endpoint jsem převzal z neoficiálního projektu klubového webu na GitHubu.
- Vývojáři Sportnetu v GitLabu popisují plánovaný placený přístup přes `futbalnet.sportnet.online/api` s klíčem `ApiKey`. Veřejné API tedy může kdykoli zmizet nebo zpoplatnit. Před vydáním je potřeba souhlas SFZ/Sportnetu (**odvozeno**).

### Česko
- `www.fotbal.cz` vrací běžnému klientovi stránku Cloudflare „Just a moment…“ (403), i pro `robots.txt`. **Ověřeno** z tohoto počítače; jiná IP nebo prohlížeč mohou projít.
- README projektu futsalového týmu: „fotbal.cz se automaticky nečte: je za ochranou Cloudflare a jeho podmínky převzetí obsahu bez souhlasu FAČR zakazují“ a rozpis je „nejrychleji z kalendáře soutěže na fotbal.cz („Export do kalendáře“, .ics)“. **Zdroj třetí strany.**
- Patička fotbal.cz: „Jakékoliv užití obsahu včetně převzetí, šíření či dalšího zpřístupňování článků a fotografií je bez výslovného souhlasu FAČR zakázáno.“ Data o zápasech výslovně nezmiňuje.
- Oficiální aplikace FAČR se střídají (Můj fotbal → FotbalCZ 2024 → Fotbal+); export do kalendáře u nich nenalezen.
- **Potřeba ověřit ručně (Martin, Safari na iPhonu):** má stránka soutěže nebo týmu tlačítko „Export do kalendáře“? Je to odkaz k odběru (webcal), nebo jednorázový soubor? Projde odběr v Kalendáři iPhonu přes Cloudflare?

### Německo
- Podmínky aplikace FUSSBALL.DE Premium, oddíl 4: obsah není dovoleno „in anderen Datenbanken einzustellen, maschinell auszulesen, zu veröffentlichen“. Pro web odkazují na obecné podmínky DFB (neotevřel jsem).
- Widgety: návod DFBnet je pro „Webmaster einer nicht kommerziellen Vereins-Website“, klíč je vázaný na adresu webu. Pro aplikaci nepoužitelné (**odvozeno**).
- Komunitní projekty (fussballcal, Kobe/fussball-de-fixtures-exporter) převádějí rozpisy na ICS dekódováním písma; neoficiální a v rozporu s duchem podmínek.

### Anglie
- `fulltime.thefa.com/robots.txt` vrací 403 „Attention Required!“ (**ověřeno**). Projekt fixtures-ical-feed: Full-Time „returns a 403 to any plain HTTP client“.
- Fórum FA: synchronizace zápasů z Matchday do kalendáře je ve stavu „Planned“ (žádost cca 3 roky stará).

## Doporučená architektura (bez serveru)

1. **Model:** místo jednoho `nextMatchDate` seznam `Fixture` (začátek, soupeř, doma/venku, hřiště, soutěž, zdroj, UID). `DayPlanner` už pracuje s posledním a dalším zápasem; ze seznamu je vezme sám a navíc pozná nahuštěné týdny (dva zápasy ≤ 4 dny).
2. **Zdroj A – kalendářový odkaz (první na řadě):** hráč vloží odkaz (nebo naskenuje QR, nebo sdílí .ics do aplikace). Aplikace stáhne ICS přes `URLSession`, parser v AppCore (podmnožina RFC 5545: `VEVENT`, `DTSTART`/`DTEND`/`DURATION`, `TZID`, `SUMMARY`, `LOCATION`, `UID`, zalamování řádků, rozbalené na bajtech, aby se nerozbil znak rozdělený uprostřed podle RFC 5545 3.1, a escapování) s testy na reálném rakouském souboru. Obnova při otevření aplikace a přes `BGAppRefreshTask`; deduplikace podle `UID`; zápasy rozezná podle tvaru `A : B` / `A - B` a jména klubu, v kalendáři za celý klub hráč vybere svůj tým (L22, F1).
   **Kontrola kódu 2. 12. 2026:**
   - *Kódování.* Výchozí je UTF-8 a jiné musí v MIME přenosu říct parametr `charset` (RFC 5545 3.1.4). Aplikace hlavičku dřív nečetla, takže kalendář poslaný jako ISO-8859-1 nebo windows-1250 měl rozbité diakritiky v názvech týmů a klub se v nich nenašel. Teď čte ISO-8859-1/-2 a windows-1250/-1252 podle hlavičky, ostatní dál jako UTF-8. Že takové kalendáře existují, je odvozené; ověřený rakouský kalendář je v UTF-8.
   - *Přesunutý výskyt.* Výskyt série přesunutý nebo zrušený zvlášť (stejné `UID` s `RECURRENCE-ID`, RFC 5545 3.8.4.4) dřív přepsal celou sérii (deduplikace podle `UID`). Teď je to vlastní zápas s ID „UID|začátek“ a první výskyt série nahradí, jen když přesouvá nebo ruší právě ten.
   - *Názvy tréninků (opraveno 10. 12. 2026).* Slova tréninku a schůzky („trénink“, „training“, „schůzka“ ...) nikdy nedělají zápas, při načtení zápasů stejně jako v detektoru kalendáře (`FixtureTitle.trainingWords`). Dvě strany bez klubu hráče („Trénink - hřiště B“, „Oslava v hospodě“) jsou zápas jen se skóre, zkratkou klubu (FC, SK ...) nebo slovem zápasu. To platí i pro opakovanou událost z EventKitu, která jinak dá „zápas“ do každého týdne.
   - *Velikost a pásma.* Stažení nad 10 MB se odmítne (`ICalendar.maxFeedBytes`), hlavička `BEGIN:VCALENDAR` se hledá v prvních 8 kB. Windowsové názvy pásem z Outlooku („Central Europe Standard Time“ ...) se čtou podle malé tabulky (CLDR windowsZones, evropská a hlavní severoamerická pásma); jiný neznámý název dál padá na pásmo telefonu.
   - *Opakování (`RRULE`) aplikace nerozbaluje* (zůstává jako omezení): ze série vezme jen první výskyt a výskyty přesunuté zvlášť; `RDATE` a `EXDATE` taky ne. Celé RRULE je velké (FREQ až po BYSETPOS) a i jen týdenní série by přidala riziko: klubové kalendáře opakují hlavně tréninky a název jako „Trénink - hřiště B“ se čte jako zápas, takže by zápas přibyl do každého týdne. Rakouský svaz dává každý zápas jako samostatnou událost s vlastním `UID` (ověřeno), u dalších svazů to čekám taky (odvozeno). Opakovaný zápas jde přidat ručně („každý týden“) nebo přes kalendář v iPhonu, kde výskyty rozbalí EventKit.
3. **Zdroj B – kalendář v iPhonu (EventKit):** hráč vybere kalendář, kde má zápasy (odběr webcal, Spond, klubový Google kalendář). Vyžaduje `requestFullAccessToEvents` a `NSCalendarsFullAccessUsageDescription`; aplikace čte jen vybraný kalendář. Pokryje i aplikace bez odkazu (Spond) a zdroje, které aplikace sama nestáhne.
   **Kontrola kódu 2. 12. 2026:** aplikace četla kalendář jen 90 dní zpět a každé obnovení nahradí jeho zápasy, takže starší zápasy zmizely: ze seznamu „Odehrané“ (u kalendáře vybraného uprostřed sezóny chyběl její začátek) a po zimní pauze delší než tři měsíce i poslední zápas sezóny, ze kterého dotazník plánu pauzy bere datum konce sezóny. Teď čte rok zpět a rok dopředu (`Fixtures.deviceCalendarWindow`; EventKit hledá v jednom dotazu nejvýš čtyři roky, [Apple](https://developer.apple.com/documentation/eventkit/ekeventstore/predicateforevents(withstart:end:calendars:))). Nic jiného staré zápasy nepotřebuje: připravenost se dívá nejvýš 88 dní zpět (28 dní grafu + 60 dní základny HRV), měsíční výzvy jen na aktuální měsíc, sezóna rozpis nečte a den po zápase bere jen poslední dny.
4. **Zdroj C – vyhledání klubu v aplikaci:** jen kde je veřejné JSON bez klíče a souhlas provozovatele: Slovensko (po souhlasu), profesionální ligy přes OpenLigaDB (s uvedením zdroje podle ODbL).
5. **Zdroj D – ručně:** datum dalšího zápasu (už je), přidat opakování a výjimky.
6. **Onboarding „Kde hraješ?“:** země → pro danou zemi návod, kde najít odkaz týmu (Rakousko: oefb.at → Termine; Česko: po ověření fotbal.cz; ostatní: kalendář v iPhonu nebo týmová aplikace) → pole pro odkaz / výběr kalendáře / ručně. Výběr ze seznamu soutěží a klubů jen pro Slovensko a profi ligy.
7. **Soukromí:** rozpis zůstává v telefonu, nic se neposílá na server.

## Co by potřebovalo server nebo svolení

- Výběr klubu ze seznamu pro Česko, Německo, Anglii a Polsko: data jsou za ochranou proti botům nebo podmínky strojové čtení zakazují; bez dohody se svazem (licence dat) to v aplikaci nedoporučuji. **L18 (4. 12. 2026):** zůstáváme u odkazu ICS, kalendáře v iPhonu a ručního zadání; svazová data aplikace číst nebude.
- football-data.org a TheSportsDB pro veřejnou aplikaci: klíč by nebyl tajný a limit by sdíleli všichni uživatelé → server s cache a placený plán nebo dohoda.
- Slovenské API: souhlas SFZ/Sportnetu; jinak hrozí, že po zavedení placených klíčů přestane fungovat.

## Co se nepodařilo ověřit

- Zda fotbal.cz nabízí export do kalendáře pro tým (nebo jen pro soutěž) a zda odkaz projde Cloudflare při odběru v iPhonu.
- Podmínky Futbalnetu/Sportnetu pro veřejná data.
- Obecné podmínky DFB pro web fussball.de (citoval jsem jen podmínky aplikace).
- Polský web laczynaspilka.pl: zda nový web má JSON nebo export; mPZPN ukládá do kalendáře jednorázově, nebo synchronizuje.
- Zda Apple Kalendář projde ochranou Cloudflare u odebíraných kalendářů.
- Ceník a podmínky football-data.org pro komerční použití free plánu (zdroje se rozcházejí).

## Zdroje

- ÖFB, návod klubu s odkazem webcal: https://vereine.oefb.at/ScHochwolkersdorfBromberg/Anleitung-fuer-Kalender.html
- ÖFB iCal (staženo 28. 11. 2026): https://www.fussballoesterreich.at/netzwerk/icalendar/670725461856634215_485215725~665233785138604646-T-x.ics
- TeamPlus, import z oefb.at: https://support.spielerplus.de/hc/en-us/articles/37344415879825--Import-dates-from-Austrian-Football-Association-at-into-TeamPlus
- Bundesliga Rakousko, kalendář: https://www.oefbl.at/de/kalender
- Sportnet API (použití v neoficiálním projektu): https://github.com/matuslenicky/fk-senica
- Plánovaný placený přístup Sportnet: https://gitlab.bart.sk/groups/sportnet/-/milestones/19
- Odkud má futbalnet data: https://blog.bart.sk/odkial-mame-data-pre-futbalnet-sk/
- README s popisem fotbal.cz (Cloudflare, export .ics): https://github.com/rstix/tequilky-landing
- fotbal.cz patička (Klubové licence): https://www.fotbal.cz/klc/
- Aplikace FAČR: https://souteze.fotbal.cz/aplikace-muj-fotbal/a3644, https://apps.apple.com/cz/app/fotbal/id6761420608
- FUSSBALL.DE podmínky aplikace: https://www.fussball.de/nutzungsbedingungen.app
- DFBnet widgety: https://portal.dfbnet.org/fileadmin/content/downloads/Kurzanleitung_fuer_Widget_Generierung.pdf
- Komunitní převodníky fussball.de: https://github.com/JanuszKornath/fussballcal, https://github.com/Kobe/fussball-de-fixtures-exporter, https://www.astro.ru.nl/~falcke/fussball2csv/index.html
- FA Full-Time a kalendář: https://grassrootstechnology.thefa.com/support/discussions/topics/48000563653, https://github.com/elliegdickinson/fixtures-ical-feed, https://github.com/touchlineHQ/fulltimeFeeds
- FA Matchday, synchronizace „Planned“: https://grassrootstechnology.thefa.com/support/discussions/topics/48000565571
- PZPN: https://www.laczynaspilka.pl/mpzpn, https://www2.laczynaspilka.pl/terminarz,druzyna,495801.html
- OpenLigaDB: https://www.openligadb.de/
- football-data.org: https://www.football-data.org/coverage, https://www.football-data.org/documentation/faq
- TheSportsDB: https://www.thesportsdb.com/documentation
- Spond, synchronizace kalendáře: https://help.spond.com/app/en/articles/115529-calendar-synchronisation
- SpielerPlus, odběr kalendáře: https://www.spielerplus.de/site/index, https://github.com/sesceu/SpielerPlusPlus
- EventKit od iOS 17 (plný přístup): https://developer.apple.com/forums/thread/742371
