# Komunita: srovnání v soutěži a kamarádi

Stav k 28. 12. 2026. Issues #77 (žebříček), #79 (kamarádi), #256 (opravy vypnutého kódu), #237 (souhrnné
záznamy), epic „Komunita a srovnání“.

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

**Synchronizace mezi hráči:** hotová přes CloudKit (veřejná databáze), ale vypnutá: zapne ji jen build
z `scripts/testflight.sh --community`. Se skutečným serverem ještě neběžela, potřebuje placený Apple Developer Program.

**Nezávislé na backendu:** rozhraní `CommunityService` je v AppCore (`CommunityService.swift`). Implementují
ho `CloudKitCommunityService` (iOSApp) a `InMemoryCommunityService` (AppCore, demo a testy). Paměťová verze
dodržuje stejná pravidla jako veřejná databáze CloudKitu (záznam mění a maže jen jeho autor), takže testy
v AppCore (`CommunityServiceTests`) ověřují celé toky: žádost, odpověď, nová žádost po odmítnutí, odebrání
sledujícího, blokování, smazání a úklid po smazání. Jiný backend (např. vlastní server) jen implementuje
stejné rozhraní.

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
   **Riziko (rešerše 12/2026, téma 14, jistota střední):** je to cíl srovnání vzhůru. Srovnání vzhůru může inspirovat i srazit a velká vzdálenost od lepších odrazuje ([Arigo et al. 2020, JMIR](https://doi.org/10.2196/15642); [Edenne et al. 2026, Digit Health](https://doi.org/10.1177/20552076261490728): po zhlédnutí žebříčku mělo nízkou motivaci asi 21 %, prostřední pořadí se odpojují). Proto před zapnutím držet informaci v procentech a bez hodnocení „nestačíš“ a nabízet žebříček na přání, výchozí jsou kamarádi a malé skupiny.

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
  - Data pro kamarády jsou ve veřejné databázi jen zašifrovaná (kapitola „Data pro kamarády“).

### Soukromí a GDPR (výklad, ne právní rada)

- **Zdravotní data:** jestli jsou kroky nebo vzdálenost zdravotní údaj, záleží na kontextu. Ve spojení s tepem nebo hodnocením zdraví se jimi stávají (GDPR čl. 9 a bod odůvodnění 35 „bez ohledu na zdroj“, [znění](https://www.legislation.gov.uk/eur/2016/679/pdfs/eur_20160679_adopted_en.pdf); stačí, že údaje mohou zdravotní stav odhalit „prostřednictvím intelektuální operace spočívající ve spojení nebo dedukci“, SDEU C-21/23, bod 83, [rozsudek](https://collab.dpa.gr/wp-content/uploads/2024/10/CJEU_C-21.23-Lindenapotheke_en.pdf); rešerše 12/2026, téma 18). Proto **nesdílíme tep, HRV, spánek ani dotazníky** a sdílené metriky neprovazujeme se zdravím.
- **Výslovný souhlas:** obrazovka přesně vyjmenuje, co se sdílí a co ne (přezdívka, země, klub, soutěž, pozice; za týden minuty, vzdálenost, rychlý běh, sprinty, top rychlost, zrychlení, počet tréninků a zápasů a zvlášť součty ze zápasů; mediány soutěže). Co `WeekStats` obsahuje, musí souhlas jmenovat; změna schématu mění i text souhlasu. Bez souhlasu se nic neodešle.
- **Minimalizace:** jen týdenní součty a profil (přezdívka, země, klub, soutěž, pozice). Nesdílí se jméno, datum narození, poloha, trasy, hřiště, názvy tréninků ani soupeři.
- **Smazání na žádost:** „Přestat sdílet a smazat sdílená data“ odstraní vše, co hráč vytvořil (profil, týdny, žádosti, odpovědi). Co o něm vytvořili jiní, smazat nesmí; podrobně v kapitole „Smazání sdílených dat“ níže.
- Souhlas a minimalizace: GDPR čl. 5, čl. 7 a čl. 9 odst. 2 písm. a) (výslovný souhlas), informace subjektům čl. 13 ([znění](https://www.legislation.gov.uk/eur/2016/679/pdfs/eur_20160679_adopted_en.pdf)). U práva na výmaz číslo článku rešerše neověřila. Před vydáním je potřeba připravit informaci o zpracování, záznamy o činnostech a screening DPIA (rešerše 12/2026, téma 18, jistota střední).
- **Veřejná komunita je hostingová služba podle DSA:** potřebuje mechanismus „oznámení a opatření“ (čl. 16); mikropodniky a malé podniky jsou vyňaty z dalších povinností online platforem (čl. 19), kromě čl. 24 odst. 3 ([DSA čl. 16, neoficiální zrcadlo](https://www.eu-digital-services-act.com/Digital_Services_Act_Article_16.html)). Apple u obsahu od uživatelů chce filtr, nahlášení, blokování a zveřejněný kontakt (pravidlo 1.2, [App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/), znění z 16. 10. 2026). Jistota vysoká u textu, nejde o právní posouzení.

## Datový model (AppCore)

| Typ | Obsah |
|---|---|
| `PlayerShareProfile` | náhodné stabilní UUID, `#přezdívka`, krátké ID `FB-XXXXXX` (Crockford base32 z celého UUID), země, soutěž, klub, pozice, volby sdílení, čas souhlasu |
| `SharedWeekStats` | týden hráče: minuty, vzdálenost, rychlý běh, sprinty, nejvyšší rychlost, zrychlení, počet tréninků a zápasů, zvlášť součty zápasů (`matchTotals`). Bez tepu. |
| `LeagueComparison` | tabulka, robustní z se smrštěním, skóre, pořadí se shodami, `improvement` |
| `FollowGraph` | žádosti (čeká / přijato / odmítnuto), jednosměrné sledování, vzájemné jen při dvou přijatých žádostech, blokování, `forget`. Nová žádost po odmítnutí má nové ID. |
| `FollowAnswer` | odpověď na žádost: ID žádosti, kdo odpovídá (cíl), přijato/odmítnuto, datum. Je to vlastní záznam cíle, žádost patří žadateli. |
| `CommunityService` | rozhraní backendu podle záměrů: `publish`, `competition`, `competitionMedians`, `search`, `profiles`, `shareWithFriends`, `friendWeeks`, `report`, `follows`, `send`, `withdraw`, `answer`, `deleteAll`. Obecné chyby: `notConfigured`, `notSignedIn`, `rateLimited(retryAfter:)`, `notOwner`. |
| `FollowRecords` | sestaví graf sledování ze záznamů backendu, zahodí záznamy od cizího účtu a vrátí vlastní záznamy k úklidu |
| `CommunityRecords` | `schemaVersion`, ověření týdnů (autor = účet hráče, fyzicky možné hodnoty) |
| `CompetitionMedians` | mediány soutěže; zároveň souhrnný záznam, který může backend uložit po soutěžích (`Codable` se `schemaVersion`) |
| `CommunityIdentity` | ID hráče: zdroj pravdy je `AppSettings.communityPlayerID`, starší verze ho předají z uloženého profilu; profil s ID cizího účtu pokračuje pod novým ID |
| `CommunityStrings` | texty v 6 jazycích (oddělené od `Strings`, aby se tabulky nebily s jinými větvemi) |

**ID hráče a blokování v nastavení:** `AppSettings.communityPlayerID`, `communityBlocked` a
`communityRetiredIDs` (ID, pod kterými hráč sdílená data smazal) jsou v nastavení, takže je nese záloha
`.footballbuddy` i automatická záloha do iCloud Drive.

- Po obnově vyhrává ID, které už v telefonu je. Telefon bez ID převezme ID ze zálohy, ale nikdy ID, které
  je mezi smazanými. Seznam smazaných ID se při obnově slučuje (jako blokování).
- Profil (přezdívka, volby, souhlas) zůstává jen v telefonu (`UserDefaults`). Po obnově hráč souhlas
  potvrdí znovu a pokračuje pod stejným ID.
- Dokud souhlas nepotvrdí, záložka Komunita nabízí smazání dat sdílených pod obnoveným ID.

**Změny v Nastavení:** když hráč sdílí a změní klub, soutěž, pozici nebo zemi (třeba po přestupu),
profil se pošle znovu s novými hodnotami (`PlayerShareProfile.updated(from:)`, stejná pole jako při
souhlasu) a týdny ve srovnání (posledních 6) se pošlou znovu pod novou soutěží, takže se další týdny
počítají do ní. Souhlas tato pole pokrývá; nic dalšího z Nastavení se do profilu nedostane. Při psaní
názvu klubu se profil pošle 2 s po poslední změně. Když odeslání selže, pošle ho záložka Komunita.

## Data pro kamarády

Týdny pro kamarády nesmí číst nikdo jiný, ale veřejná databáze neumí omezit čtení na vybrané lidi. Proto:

- Každý iPhone má vlastní klíč (Curve25519) v klíčence, veřejná část je v profilu (`friendKey`).
- Týdny jdou do jednoho záznamu `FriendWeeks` na hráče: `box` je zašifrovaný obsah (AES-GCM), `keys` je klíč k němu,
  pro každého schváleného kamaráda zvlášť (HPKE, `iOSApp/Community/FriendSeal.swift`). Čí který klíč je, záznam neříká.
- Každé uložení dělá nový klíč. Kdo už kamarádem není, nové týdny neotevře. Co viděl předtím, viděl.
- Po schválení, odebrání nebo zablokování se týdny hned zašifrují znovu. Bez kamarádů se záznam smaže.
- Když se klíč ztratí (nový iPhone bez zálohy), appka si udělá nový. Kamarádovy týdny se vrátí, až si kamarád otevře appku.
- Veřejné `WeekStats` posílá jen hráč, který je ve srovnání. Když srovnání vypne, smažou se.

Proč ne `CKShare`: vyžaduje přijetí pozvánky mimo appku a účastníci sdílení mají v rozhraní i jméno z Apple ID.
Šifrování funguje se stávajícím „požádat a schválit“ a jde otestovat bez účtu. Cena: kdo koho požádal, zůstává čitelné.

Je to šifrování vestavěné v systému; vývoz podle Applu obvykle nevyžaduje nahrát dokumentaci
([Apple](https://developer.apple.com/documentation/security/complying-with-encryption-export-regulations)), proto
`ITSAppUsesNonExemptEncryption` zůstává `false`. Před vydáním v App Storu projít otázky Applu znovu.

## Filtr, nahlášení, blokování

- `CommunityFilter`: hrubé přezdívky appka nepustí a u ostatních je neukáže; hrubý název klubu vynechá. Krátký vlastní seznam slov.
- Nahlásit a Zablokovat je v nabídce u každého cizího hráče. Nahlášení je záznam `Report`, který hráči nemohou číst;
  čte ho role `Moderator` v CloudKit Console. Zablokovaní jsou dole v Kamarádech a dají se odblokovat.
- Kontakt na provozovatele, který Apple chce u obsahu od uživatelů, je kontakt podpory v App Storu (musí vybrat Martin).

## Pravidla zápisu a čtení (platí pro každý backend)

1. **Každý zapisuje jen svoje záznamy.** Veřejný záznam CloudKitu smí měnit a mazat jen jeho autor (role
   Creator). Proto:
   - odpověď na žádost je `FollowAnswer` cíle, ne změna žádosti,
   - odebrání sledujícího je odmítnutí, které zapíše cíl,
   - odvolání žádosti nebo zrušení sledování smaže žadatel svoji žádost.
2. **Čtenář ověřuje autora.** Kdokoli přihlášený může vytvořit záznam s cizím ID hráče. Klient proto
   bere týden, žádost nebo odpověď jen tehdy, když autor záznamu (`creatorUserRecordID`) je stejný účet,
   který vytvořil profil daného hráče (u odpovědi profil cíle). Bez profilu tedy hráčovy týdny ani
   sledování nikdo nevidí: když se profil při souhlasu neuloží, aplikace ho pošle znovu při dalším
   obnovení záložky Komunita.
   Týden je jedno pondělí jako 00:00 UTC (`CommunityRecords.canonicalWeekStart`), stejné pro každé časové pásmo, a podle něj
   se jmenuje záznam. Dřív to bylo pondělí 00:00 v pásmu hráče, takže po cestě vznikl druhý záznam téhož týdne. Čtenář
   (`verifiedWeeks`) starší hodnotu převede na pondělí (rozsah UTC+14 až UTC-12) a týden jednoho hráče započítá jednou:
   vyhrává záznam s novým názvem, mezi dvěma starými ten s víc minutami. Dotazy čtou o den dál (`queryStart`), aby starý
   záznam na hraně okna nevypadl. Staré záznamy zmizí do 6 týdnů; starší verze aplikace u kamaráda je do té doby
   může sečíst dvakrát. Nové záznamy nepřidávají žádné pole.
3. **Nemožné hodnoty se zahazují:** rychlost nad 45 km/h, víc než 16 km za 90 minut zápasu, záporné
   nebo nekonečné hodnoty, rychlý běh delší než celá vzdálenost. Prahy jsou výchozí hodnoty aplikace
   z `docs/research/BACKEND_ARCHITECTURE.md` kap. 6.3. Smyšlené, ale možné hodnoty pozná jen server.
4. **Dotazy bez OR, po stránkách.** CloudKit z logických spojek umí jen `AND` a `NOT`.
   - Graf sledování jsou dva dotazy (`from`, `to`).
   - Soutěž jsou dva stránkované dotazy: hráči a týdny se `groupKey`.
   - Týdny kamarádů se čtou podle názvu záznamu, bez dotazu.
   - Klient čte všechny stránky (kurzor).
5. **Výsledek každého záznamu se kontroluje.** Veřejná databáze nezná atomické dávky a hlásí chybu
   u každého záznamu zvlášť. Dávky mají nejvýš 400 položek (doporučení Apple u `limitExceeded`).
6. **Blokování zná jen blokující telefon** (a jeho zálohy). Blokující smaže svoji žádost, odmítne
   přijatou žádost blokovaného a jeho další žádosti nevidí.
7. **`schemaVersion` v každém záznamu:** čtenář přeskočí záznam novějšího schématu.
8. **Pole, která zmizí, se mažou výslovně.** Uložení s `.allKeys` přepíše jen klíče, které záznam nastaví;
   klíče, které lokální záznam nemá, zůstanou na serveru beze změny ([Apple: allKeys](https://developer.apple.com/documentation/cloudkit/ckmodifyrecordsoperation/recordsavepolicy/allkeys):
   „It's possible for a server record to contain keys that aren't present locally … saving that same
   record modifies only those keys that you include in the fetch and any keys you add to the record after
   that“). Hodnota `nil` pole smaže ([Apple: setObject(_:forKey:)](https://developer.apple.com/documentation/cloudkit/ckrecord/setobject(_:forkey:)):
   „If you specify nil, CloudKit removes any object that the record associates with the key“). Týden,
   který přišel o zápas, proto posílá všechna pole `match…` jako `nil` (`SharedWeekStats.recordFields`);
   jinak by soutěž dál počítala starý zápas.

## Smazání sdílených dat

- **Co se smaže hned:** všechno, co hráčův účet vytvořil: profil, týdny, zašifrované týdny pro kamarády, jeho žádosti a jeho odpovědi. Odeslaná nahlášení zůstanou do vyřízení.
  Blokování se vymaže z telefonu. Když smazání selže, nic se lokálně nezahodí a hráč dostane hlášku.
  Po dobu mazání se neposílá profil ani týdny (příznak `deleting`, odložené odeslání se ruší) a mazání se po prvním
  průchodu zopakuje, aby se smazalo i to, co mezitím dokončilo odeslání.
- **Nové ID:** po smazání dostane hráč při dalším souhlasu nové UUID. Záznamy jiných hráčů se starým
  UUID pak nejsou spojené s žádným profilem.
  - Staré ID se vyřadí (`CommunityIdentity.retire` → `communityRetiredIDs`), takže ho nevrátí ani obnova
    zálohy z doby před smazáním (test `aDeletedCommunityIDDoesNotComeBackFromAnOlderBackup`).
  - Hranice: seznam zná jen telefon a zálohy pořízené po smazání. Kdo telefon vymaže a obnoví jen
    starší zálohu, dostane staré ID zpět (aplikace bez serveru nemá jak to poznat).
- **Úklid u druhé strany:** když klient najde svoji žádost na hráče, který už neexistuje, nebo svoji
  odpověď na žádost, která zmizela, smaže je (`FollowRecords.Assembly.staleRequests` a `staleAnswers`).
  Stane se to ale až ve chvíli, kdy ten druhý hráč otevře aplikaci.
- **Co chybí:** okamžitý a úplný výmaz záznamů, které o hráči vytvořili jiní (jejich žádosti na něj).
  - Umí ho jen serverový job se server-to-server klíčem.
  - Apple u mazání účtu chce smazat i obsah sdílený s ostatními. Když výmaz trvá, má aplikace říct, jak
    dlouho ([5.1.1(v) Offering account deletion](https://developer.apple.com/support/offering-account-deletion-in-your-app/)).
  - Potvrzení mazání proto říká, že žádosti od jiných zmizí, až si otevřou appku.

## Co zbývá a čeká na rozhodnutí

| Problém | Proč zůstal |
|---|---|
| Kdo koho sleduje, může dotazem zjistit kdokoli přihlášený (rešerše kap. 1.2, bod 5) | Oprávnění se nastavují jen pro typ záznamu a cíl žádost číst musí. Možnosti: (a) přijmout; (b) šifrovat žadatele veřejným klíčem cíle (CryptoKit HPKE, iOS 17) a klíč držet v iCloud Keychain; (c) kamarádi přes `CKShare`; (d) vlastní backend s řízením přístupu (#252). Odpovědi už žadatele neobsahují. Zatím platí (a), souhlas to říká. |
| Mediány soutěží stahují týdny všech sdílejících (#237) | Už bez dotazu na každého hráče, ale objem roste s počtem hráčů. Rozhraní vrací souhrny (`competitionMedians`), takže přechod na záznamy `CompetitionMedians` od serverového jobu se týká jen `CloudKitCommunityService`. Job je rozhodnutí (#237, #252). |
| Smyšlené, ale možné hodnoty | Zachytí jen server. |
| Obsazení názvu záznamu | `WeekStats` (`UUID-týden`) a `FollowAnswer` (`answer-ID žádosti`) mají předvídatelné názvy. Kdokoli přihlášený může takový záznam vytvořit dřív a pravý autor ho pak nezapíše (`notOwner`). Čtenáři cizí záznam zahodí a zápis týdnů ho přeskočí (`permissionFailure` jednoho záznamu v dávce nezastaví ostatní týdny), takže škodou je jen chybějící týden nebo odpověď. Chyba zápisu týdnů také nezastaví čtení při obnovení záložky. Řešení: náhodné názvy a dotaz na vlastní záznamy, nebo server. |
| Záloha obnovená pod jiným Apple ID | Staré záznamy patří starému účtu a nový je nesmí změnit ani smazat. Aplikace pokračuje pod novým ID (`CommunityIdentity.publish`). Staré záznamy zůstanou, dokud je nesmaže starý účet nebo serverový job. |
| ID v telefonu vyhrává nad ID ze zálohy | Kdo na novém telefonu začne sdílet dřív, než obnoví zálohu, pokračuje pod novým ID a staré záznamy aplikace nenajde. |

## Schéma CloudKit (až po zaplacení účtu)

| Typ záznamu | recordName | Pole | Indexy (queryable) |
|---|---|---|---|
| `Player` | UUID hráče | schema, friendKey, handle, handleKey, shortID, groupKey, country, competition, club, position, inCompetition (0/1), acceptsFollowers (0/1) | groupKey, handleKey, shortID, inCompetition, acceptsFollowers |
| `WeekStats` | `UUID-epochPondělí00:00UTC` | schema, playerID, groupKey, weekStart, minutes, distance, highSpeed, sprints, topSpeed, accelerations, sessions, matches, matchMinutes, matchDistance, matchHighSpeed, matchSprints, matchAccelerations, matchTopSpeed | playerID, groupKey, weekStart |
| `FriendWeeks` | `friends-UUID` | schema, playerID, box, keys | žádné |
| `FollowRequest` | UUID žádosti | schema, from, to, date | from, to |
| `FollowAnswer` | `answer-UUID žádosti` | schema, request, by, accepted (0/1), date | by |
| `Report` | UUID nahlášení | schema, by, about, reason, date | about, reason, čas vytvoření |

Schéma k nahrání je `cloudkit/schema.ckdb` i s oprávněními. `weekStart` a `handleKey` mají i index `SORTABLE`, který
Apple popisuje jako index pro rozsahy ([jazyk schématu](https://developer.apple.com/documentation/cloudkit/integrating-a-text-based-schema-into-your-workflow)).

## Zapnutí krok za krokem

**Rozhodnutí Martina (31. 12. 2026):** komunita bude už v první verzi v App Storu. Data hráčů, kteří souhlasí, tedy smí do CloudKitu.

1. App ID → iCloud → Include CloudKit support, kontejner `iCloud.app.footballbuddy.player` (docs/TESTFLIGHT.md, krok 3).
2. [CloudKit Console](https://icloud.developer.apple.com) → kontejner → Development → Schema → Import Schema → `cloudkit/schema.ckdb`.
   Potom Deploy Schema Changes do Production. Build z TestFlightu používá Production a typy ani pole z ní už nejdou odebrat.
3. V Console přidat svému uživateli roli `Moderator`, aby šla číst nahlášení a mazat závadné profily.
4. `bash scripts/testflight.sh --community`
5. Zkouška se dvěma Apple ID na dvou iPhonech:
   - souhlas, srovnání, žádost, schválení; druhý vidí týdny, po odebrání nové týdny už ne,
   - třetí účet ani Console v `FriendWeeks` nepřečte čísla,
   - odmítnutí a nová žádost, blokování a odblokování, nahlášení se objeví v Console,
   - vypnutí srovnání smaže `WeekStats`,
   - smazání: u druhého zmizí žádosti i odpovědi; obnova zálohy na stejném a jiném Apple ID.
6. **Z dokumentace nepotvrzené, sledovat při zkoušce:** `creatorUserRecordID` je u vlastních záznamů v jedné odpovědi
   všude stejné; zápis cizího záznamu končí `permissionFailure`; nahlášení jde uložit bez práva číst; chování s vypnutým iCloud Drive.
7. **Před externími testery a App Storem:** odpovědi o soukromí v App Store Connect podle
   `PrivacyManifests/iOSAppCommunity/PrivacyInfo.xcprivacy` (zařazení země, klubu a žádostí je můj výklad), GDPR a DSA
   podle kapitoly výše, kontakt podpory. Souhlas mladších 16 let je jen věta v appce, ne ověření věku.
8. **Před větším počtem hráčů:** souhrnné záznamy `CompetitionMedians` od serverového jobu (#237).

Přezdívky nejsou unikátní (CloudKit nemá unikátní omezení). Hledání proto ukazuje i krátké ID a klub.

### Zdroje Apple k pravidlům výše (čteno 30. 11. 2026)

- Operátory dotazů (`AND`, `NOT`, žádné `OR`; `IN`; `BEGINSWITH` rozlišuje velikost písmen): [CKQuery](https://developer.apple.com/documentation/cloudkit/ckquery)
- Role World, Authenticated, Creator a oprávnění pro typ záznamu: [Designing apps using CloudKit](https://developer.apple.com/icloud/cloudkit/designing)
- Veřejná databáze je „world readable, owner writable“, role se nastavují jen ve webovém rozhraní: [CKDatabase.Scope.public](https://developer.apple.com/documentation/cloudkit/ckdatabase/scope/public)
- Zápis bez oprávnění: [CKError.Code.permissionFailure](https://developer.apple.com/documentation/cloudkit/ckerror/code/permissionfailure)
- Autor záznamu: [CKRecord.creatorUserRecordID](https://developer.apple.com/documentation/cloudkit/ckrecord/creatoruserrecordid)
- Kurzor u dotazů: [CKDatabase.records(matching:inZoneWith:desiredKeys:resultsLimit:)](https://developer.apple.com/documentation/cloudkit/ckdatabase/records(matching:inzonewith:desiredkeys:resultslimit:))
- Výsledek každého záznamu zvlášť, atomicky jen v zónách s touto schopností: [CKDatabase.modifyRecords(saving:deleting:savePolicy:atomically:)](https://developer.apple.com/documentation/cloudkit/ckdatabase/modifyrecords(saving:deleting:savepolicy:atomically:))
- 400 položek na operaci: [CKError.Code.limitExceeded](https://developer.apple.com/documentation/cloudkit/ckerror/code/limitexceeded)
- Mazání účtu a sdíleného obsahu: [Offering account deletion in your app](https://developer.apple.com/support/offering-account-deletion-in-your-app/)
- Sdílení ze soukromé databáze: [CKShare](https://developer.apple.com/documentation/cloudkit/ckshare)
