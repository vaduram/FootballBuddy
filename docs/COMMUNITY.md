# Komunita: srovnání v soutěži a kamarádi

Stav k 28. 11. 2026. Issues #77 (žebříček), #79 (kamarádi), epic „Komunita a srovnání“.

## Co Martin rozhodl

- **#77:** jedno číslo za všechny metriky; po rozkliknutí jednotlivé metriky.
- **#79:** hledání přes `#přezdívku` nebo ID. Jeden požádá, druhý povolí. Sleduje jen ten, kdo žádal; vzájemné sledování jen když požádají oba.

## Co aplikace umí teď

Komunita má vlastní záložku (Dnes, Tréninky, Trendy, Komunita, Nastavení). Nahoře je vlastní karta
hráče (docs/research/PLAYER_CARD.md), pod ní souhlas se sdílením, soutěž a kamarádi; v Nastavení zůstal
jen řádek, který do záložky přepne. Karta ani fotka se nesdílí.

**Bez placeného účtu:** v demo režimu a v paměti funguje všechno:
- 7 vymyšlených hráčů z „I. A třída, skupina B“, obrazovky `league`, `levels` a `friends`,
- dalších 7 vymyšlených soutěží pro „Úrovně“ (Divize D, Krajský přebor, I. B třída, Okresní přebor,
  ČFL se 3 hráči, která se kvůli soukromí neukáže, Kreisliga A a Klasa okręgowa),
- souhlas se sdílením, přezdívka a ID,
- žebříček se skóre a rozpadem,
- „co zlepšit“,
- hledání, žádosti, schválení, sledování, blokování, smazání.

**Synchronizace mezi hráči:** připravená přes CloudKit (veřejná databáze), ale vypnutá (`CloudKitCommunityService.isEnabled = false`). iCloud v aplikaci vyžaduje placený Apple Developer Program.

## Rešerše

### Férové srovnání běžeckých metrik

Na 90 minut přepočítáváme všechno, co se sčítá (vzdálenost, rychlý běh, sprinty, zrychlení), a to jen ze zápasů: trénink se se zápasem nedá srovnávat. Nejvyšší rychlost je maximum období (držená 2 s) ze všech záznamů.

- **Pozice se výrazně liší** (jistota střední až vysoká, shoda více studií):
  - Střední záložníci naběhají nejvíc celkové vzdálenosti.
  - Krajní obránci a krajní záložníci mají nejvíc rychlého běhu a sprintů.
  - Stopeři mají rychlého běhu a sprintů nejméně.
  - MLS, 2025: celkem 9 950 ± 990 m, CM 10 510 ± 1 000 m, krajní hráči nejvíc HSR a sprintů ([PLOS ONE / PMC12551844](https://pmc.ncbi.nlm.nih.gov/articles/PMC12551844/)).
  - Nižší soutěž s 10 Hz GPS ([Frontiers 2026](https://www.frontiersin.org/journals/sports-and-active-living/articles/10.3389/fspor.2026.1890629/xml)).
  - Rozdíly mezi úrovněmi mizí po přepočtu na efektivní čas hry ([PMC11167472](https://www.ncbi.nlm.nih.gov/pmc/articles/PMC11167472/)).
  - Rychlostní pásma se mezi systémy liší, absolutní čísla se proto nedají srovnávat napříč zdroji.
- **Malé vzorky zkreslují:** pár minut dá na 90 minut nesmyslné hodnoty. Analytici používají minimum minut, typicky 450–900, ale pevný standard neexistuje ([FBPlot](https://fbplot.com/blog/small-samples-football-analytics), [Sportmonks](https://www.sportmonks.com/blogs/building-player-comparison-pages/)). Volíme 180 minut zápasů za 6 týdnů (většina hráčů tak má aspoň 3 zápasy) a k tomu smrštění podle minut. Je to vědomý kompromis pro malé skupiny, aplikace ho hráči ukazuje.
- **Srovnání v rámci pozice** doporučuje i praxe ([Sportmonks](https://www.sportmonks.com/blogs/building-player-comparison-pages/)). Percentily ale při 3–10 hráčích skáčou o 10–33 bodů a zahazují velikost rozdílů, proto robustní z (docs/research/algorithms/FITNESS.md §2.12). Zobrazujeme, s kým se hráč srovnává a kolik jich je.

### Souhrnné skóre (jedno číslo)

1. **Data:** jen zápasy od 30 odehraných minut za posledních 6 týdnů (`matchTotals`), rychlý běh a sprinty ve standardních pásmech (19,8 / 25,2 km/h, sprint držený 2 s), nejvyšší rychlost jako 2s hodnota.
2. **Kdo se hodnotí:** hráči s alespoň 180 minutami takových zápasů. Brankáři jsou v seznamu, ale v běžeckých metrikách se nehodnotí. Pod 4 hodnocenými hráči tabulka není, hráč vidí jen svá čísla.
3. **S kým se srovnává:** se stejnou pozicí, pokud je na ní aspoň 5 hodnocených hráčů. Jinak se všemi hodnocenými a hodnoty se vydělí průměrem pozice: ze studie Miguel 2022 (vzdálenost, rychlý běh), jinak mediánem pozice ve skupině (od 3 hráčů).
4. **z metriky:** (hodnota − medián) / (1,4826 · MAD), pod 5 hráči průměr a SD; smrštěné podle minut jako na kartě hráče (n = minuty / 90).
5. **Skóre:** 50 + 10 × vážený průměr z (výchozí váhy stejné), oříznuté na 1–99. Hráči do 3 bodů od sebe sdílí místo („2=“). Rozpad ukazuje u každé metriky hodnotu na 90 minut a slovy, jak je daleko od skupiny („jasně nad skupinou, +0,9 SO“).
6. **„Co zlepšit“:** nejmenší zvýšení jedné metriky (po půl SD skupiny, nejvýš 2 SD), které hráče posune před nejbližšího hráče jasně před ním.

Je to **srovnání běžeckého výkonu, ne zdraví ani kondice**. Žádný text netvrdí nic o zranění nebo zdraví, hlídá to test `communityTextMakesNoHealthClaims`.

### Úrovně: jak náročná je soutěž (29. 11. 2026)

Martin chtěl na kartě vidět soutěž a srovnání mediánů mezi soutěžemi („o kolik bych se musel zlepšit,
abych postoupil“). Rešerše a pravidla: `docs/research/LEAGUE_LEVELS.md`, kód `LeagueLevels.swift`,
obrazovka `iOSApp/Community/LevelsView.swift` (z karty, z editoru karty, demo `levels`).

- **Mediány soutěží** jen ze zápasů a podle pravidel srovnání výše (6 týdnů, zápasy od 30 minut,
  hráči od 180 minut, bez brankářů). Soutěž dostane medián až od **5 takových hráčů**; jinak se
  neukáže vůbec (ani počet). U cizích soutěží aplikace ukazuje jen název, zemi, počet hráčů a mediány,
  nikdy přezdívky; profily a týdny hráčů z cizích soutěží si model po výpočtu mediánů nenechává.
- **Kdo je vidí:** jen hráč, který sám sdílí ve své soutěži (bez sdílení vidí jen studie). Souhlas
  nově vyjmenovává i „mediány tvé soutěže (z aspoň 5 hráčů, bez jmen) pro hráče jiných soutěží“.
- **Žádné nové osobní pole:** soutěž a země už jsou v profilu (`PlayerShareProfile.competition`,
  `country`, `groupKey`), mediány se počítají ze sdílených `matchTotals`.
- **Náročnost:** pořadí soutěží podle mediánu každé metriky (nejdřív stejná země) a index
  100 × průměr poměrů medián / střed všech soutěží. **Další úroveň:** nejbližší soutěž nad hodnotou
  hráče i nad mediánem jeho soutěže, s nejistotou mediánu; bez ní krok o úroveň výš ze studií
  v procentech (rychlý běh až +30 %, vzdálenost až +3 %, sprinty až +25 %, rychlost bez rozdílu).
- **Studie** jsou zvlášť a označené „jiné přístroje, orientačně“; sprinty (počty) ze studií nejsou.

### CloudKit veřejná databáze

- **Role:**
  - **World** (kdokoli, i bez přihlášení) smí číst.
  - **Authenticated** (přihlášený iCloud) smí vytvářet.
  - **Creator** (autor záznamu) smí upravovat a mazat.
  - Oprávnění se nastavují **pro typ záznamu, ne pro jednotlivý záznam**. Po nasazení do produkce role nejdou smazat ([Apple: Designing for CloudKit](https://developer.apple.com/icloud/cloudkit/designing), [Apple Developer Forums](https://developer.apple.com/forums/thread/816523), [M. Krzyżanowski](https://blog.krzyzanowskim.com/2016/03/08/cloudkit-security/)).
- **Placený účet:** iCloud capability nemají bezplatné „Personal Team“ účty ([Apple Developer Forums](https://developer.apple.com/forums/thread/675512); viz `docs/ICLOUD.md`). Jistota vysoká.
- **Co z toho plyne:**
  - Cokoli ve veřejné databázi může přečíst každý, kdo zná schéma, zúžit to podle hodnoty pole nejde.
  - Do veřejné databáze proto patří jen data hráčů, kteří **souhlasili s veřejným srovnáním v soutěži**.
  - Pro „jen pro kamarády“ je správná cesta sdílená zóna (`CKShare`) ze soukromé databáze hráče, do které se schválení kamarádi přidají jako účastníci.

### Soukromí a GDPR (výklad, ne právní rada)

- **Zdravotní data:** jestli jsou kroky nebo vzdálenost zdravotní údaj, záleží na kontextu. Ve spojení s tepem nebo hodnocením zdraví se jimi stávají ([GDPRhub čl. 9](https://gdprhub.eu/Article_9_GDPR), [GDPR Local](https://gdprlocal.com/gdpr-for-wearable-technology/)). Proto **nesdílíme tep, HRV, spánek ani dotazníky** a sdílené metriky neprovazujeme se zdravím.
- **Výslovný souhlas:** obrazovka přesně vyjmenuje, co se sdílí a co ne. Bez souhlasu se nic neodešle.
- **Minimalizace:** jen týdenní součty a přezdívka. Nesdílí se jméno, datum narození, poloha, trasy, hřiště, názvy tréninků ani soupeři.
- **Smazání na žádost:** „Přestat sdílet a smazat sdílená data“ odstraní profil, týdny, žádosti i sledování.
- Obecné zásady GDPR (souhlas, minimalizace, právo na výmaz) uvádím z obecné znalosti. Před vydáním je potřeba ověřit znění a připravit informaci o zpracování.

## Datový model (AppCore)

| Typ | Obsah |
|---|---|
| `PlayerShareProfile` | náhodné stabilní UUID, `#přezdívka`, krátké ID `FB-XXXXXX` (Crockford base32 z celého UUID), země, soutěž, klub, pozice, volby sdílení, čas souhlasu |
| `SharedWeekStats` | týden hráče: minuty, vzdálenost, rychlý běh, sprinty, nejvyšší rychlost, zrychlení, počet tréninků a zápasů, zvlášť součty zápasů (`matchTotals`). Bez tepu. |
| `LeagueComparison` | tabulka, robustní z se smrštěním, skóre, pořadí se shodami, `improvement` |
| `FollowGraph` | žádosti (čeká / přijato / odmítnuto), jednosměrné sledování, vzájemné jen při dvou přijatých žádostech, blokování, `forget` |
| `CommunityStrings` | texty v 6 jazycích (oddělené od `Strings`, aby se tabulky nebily s jinými větvemi) |

## Schéma CloudKit (až po zaplacení účtu)

| Typ záznamu | recordName | Pole | Indexy |
|---|---|---|---|
| `Player` | UUID hráče | handle, handleKey, shortID, groupKey, country, competition, club, position, inCompetition (0/1), acceptsFollowers (0/1) | queryable: groupKey, handleKey, shortID, inCompetition, acceptsFollowers |
| `WeekStats` | `UUID-epochZačátkuTýdne` | playerID, weekStart, minutes, distance, highSpeed, sprints, topSpeed, accelerations, sessions, matches, matchMinutes, matchDistance, matchHighSpeed, matchSprints, matchAccelerations | queryable: playerID, weekStart |
| `FollowRequest` | UUID žádosti | from, to, date, status | queryable: from, to |

## Než se CloudKit zapne (kontrolní seznam)

1. Apple Developer Program, App ID s iCloud (CloudKit), kontejner `iCloud.com.martin.footballbuddy` (stejný jako v `docs/ICLOUD.md`), entitlementy v `project.yml`.
2. V CloudKit Dashboardu vytvořit typy záznamů a indexy podle tabulky:
   - `Player` a `WeekStats`: World read, Authenticated create, Creator write.
   - `FollowRequest`: Authenticated read/create, Creator write.
   - Před nasazením odškrtnout zbytečná oprávnění Authenticated a nasadit schéma do produkce.
3. **Odpověď na žádost:** veřejný záznam smí měnit jen jeho autor, takže cíl nemůže přepsat `status` v žádosti. Doplnit typ `FollowAnswer` (vytváří ho cíl). Klient přijme odpověď jen tehdy, když `creatorUserRecordID` odpovědi patří cílovému hráči.
4. **Data jen pro kamarády:** `WeekStats` posílat do veřejné databáze jen při `appearInCompetition`. Pro hráče, kteří sdílejí jen s kamarády, použít sdílenou zónu (`CKShare`) a schválené sledující přidávat jako účastníky.
5. Přezdívky nejsou ve veřejné databázi unikátní (CloudKit nemá unikátní omezení). Hledání proto ukazuje i krátké ID a klub.
6. **Mediány soutěží:** `competitions(since:)` teď čte všechny hráče s `inCompetition == 1` a jejich
   týdny (jeden dotaz na hráče). Data jsou ve veřejné databázi stejně čitelná, ale stahovat je kvůli
   mediánům je zbytečné a s více hráči pomalé: před větším spuštěním přejít na souhrnné záznamy
   (např. `CompetitionMedians` po soutěžích, které zapisuje a podepisuje jediný zdroj), nebo aspoň
   filtrovat podle země.
7. Nastavit `CloudKitCommunityService.isEnabled = true` a otestovat se dvěma Apple ID: souhlas, srovnání, žádost, schválení, odmítnutí, blokování, smazání.
