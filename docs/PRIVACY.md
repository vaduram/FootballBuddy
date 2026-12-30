# Soukromí: co opouští zařízení, co kde leží a co smaže „Smazat všechna data“

Stav 2. 12. 2026 (kontrola soukromí, vlna 8), souhlas s počasím a hledáním hřiště 4. 12. 2026 (S1). Pravidlo: data zůstávají v zařízení, pokud Martin nerozhodl jinak;
video zůstává v telefonu; nic nového nesmí zařízení opustit bez jeho rozhodnutí. Otevřené otázky jsou
v ROZHODNUTI.md, kap. 9 (S1–S14). Nejde o právní posouzení.

## 1. Co odchází ze zařízení

| Kam | Co přesně | Kdy | Přepínač, souhlas | Kde je to popsané |
|---|---|---|---|---|
| **Open-Meteo** (`api.open-meteo.com`, `archive-api.open-meteo.com`) | medián polohy tréninku zaokrouhlený na 0,01° (asi 1 km), den (`past_days` nebo datum v UTC), User-Agent aplikace, IP adresa | po každém tréninku s aspoň 10 body GPS; opakování při otevření aplikace nebo příchodu dalšího tréninku (nejvýš 5×, 30 dní; pak už jen tlačítkem Zkusit znovu u tréninku, Z22) | souhlas „Počasí a hledání hřiště“ (krok úvodního průvodce, u starší instalace jednou po aktualizaci; S1), pak přepínač „Fill in weather automatically“. Do odpovědi nic neodchází a dotazy čekají ve frontě; „Nepovolit“ frontu vyprázdní | krok průvodce a text u přepínače, manifest (Coarse Location), S1; `WeatherFill.swift`, `OpenMeteo.url`, `LookupConsent.swift`. Open-Meteo maže logy serveru po 90 dnech (podmínky, https://open-meteo.com/en/terms, čteno 4. 12. 2026) |
| **Overpass API** (`overpass-api.de`, OpenStreetMap) | výřez ±300 m kolem středu trasy (6 desetinných míst, střed jde dopočítat), User-Agent, IP; POST | po tréninku, jehož hřiště aplikace nezná; fronta opakování (při otevření aplikace nebo příchodu dalšího tréninku); tlačítko „Find automatically“ v editoru jen se zapnutým přepínačem; když uložená odpověď nemá shodu, zeptá se serveru znovu (Z23) | souhlas „Počasí a hledání hřiště“ (S1), pak „Find pitches automatically“; do odpovědi fronta čeká, „Nepovolit“ ji vyprázdní | patička Pitches v Nastavení, manifest (Precise Location), S1, AUTOMATION.md bod 8; `PitchLookup.swift`, `OverpassPitchQuery`, krok průvodce; Overpass podle pravidel instance eviduje, který „(anonymized) user“ posílá který dotaz; délku logů jsem nenašel (stránka FOSSGIS blokuje roboty); viz „Podmínky služeb“ níže ([Overpass Commons](https://dev.overpass-api.de/overpass-doc/en/preface/commons.html), rešerše 12/2026, téma 25) |
| **Geokodér Applu** (`CLGeocoder`) | střed nového hřiště | nové hřiště bez jména z OSM (i rohy z hodinek); bez souhlasu si nové hřiště nechá číslo nebo název z hodinek | souhlas S1 a „Find pitches automatically“ | patička Pitches, S1; `PitchPlaces`, `AppModel.nameFromAddress` |
| **Apple Maps** (MapKit, satelitní mapa) | oblast zobrazená v editoru hřiště (dlaždice mapy) | jen když hráč otevře editor | akce hráče | AUTOMATION.md („editor nad Apple Maps“); `PitchMapEditor.swift` |
| **Server s kalendářem klubu** (odkaz https/webcal, který hráč vložil) | GET na ten odkaz, IP, systémový User-Agent; nic o hráči | při otevření aplikace (nejvýš 1× za 30 min), stažením dolů, po změně odkazu | zdroj rozpisu „odkaz na kalendář“ | zde; `FixtureSync.download`, `AppModel.refreshFixtures` |
| **Hodinky ↔ iPhone** (WatchConnectivity, přenos přes Apple) | tréninky (GPS, tep, pohyb), nahrávky opakování, nahrávky kopů (3 minuty pohybu zápěstí, druh a počet kopů, model hodinek, bez tepu a polohy; jen se zapnutým „Sbírat data o kopech“, které je během testování od potvrzení karty zapnuté, dokud ho hráč nevypne; s tréninkem jdou i 2s okna pohybu zápěstí kolem možných a silných kopů, časy silných kopů a zápěstí), nahrávky vedených běhů (GPS, tep, časy úseků; od 22. 12. 2026, telefon z nich uloží jen souhrn, zjednodušenou trasu a tepovou čáru, RUN_LOG.md); hodinkám nastavení (max. tep, zápasy na 14 dní, uložená hřiště) a snímek připravenosti; od 23. 12. 2026 také „Moje běhy“ (názvy a složení běhů, kdy se naposled běžely, ID smazaných) oběma směry | průběžně | — | CLAUDE.md (tok dat) |
| **Apple Zdraví** | iPhone čte spánek, klidový tep, datum narození, od 23. 12. 2026 také tep ve spánku, VO2max, pokles tepu po tréninku, aktivní energii a délku běžeckého kroku (jen k zobrazení, do žádného skóre), od 22. 12. 2026 také HRV (SDNN), dechovou frekvenci, teplotu zápěstí a okysličení krve (jen do grafů na obrazovce Spánek z doby spánku, do žádného skóre; od 23. 12. 2026 okysličení krve i z doby mimo spánek, jen k zobrazení na kartě v Regeneraci a v den zápasu na Dnes; nikam neodchází; ověřit na Zdraví s daty z hodinek), tréninky (aby k nim přiřadil hodnocení úsilí a od 22. 12. 2026 také aby ukázal běhy uložené jinými aplikacemi, viz níže) a při zapnutém měření těla hmotnost, tuk a beztukovou hmotu; tep a HRV mimo spánek ze Zdraví nežádá ani nečte (od 10. 12. 2026), s jedinou výjimkou: u běhu uloženého jinou aplikací (Apple Trénink, Strava, Garmin Connect, …) iPhone od 22. 12. 2026 přečte jeho trasu, vzdálenost a tep jen z doby toho běhu, za posledních 90 dní a jen ty běhy, které ještě nezná a které nezapsala tato aplikace nebo její hodinky; běh se spočítá na telefonu (vzdálenost, tempo, zóny, tepové zóny, trasa zhuštěná na nejvýše 400 bodů), ukládá se v seznamu běhů jako vedené běhy (záloha, „Smazat všechna data“, sloučení při obnově) a nikam neodchází; surové body trasy se neukládají; smazaný běh se nečte znovu (ukládá se jen jeho identifikátor); od 23. 12. 2026 se započítává do tréninkové zátěže (odhad úsilí z tepu, na telefonu), do odznaků ne; o všechna povolení Zdraví, i ta pro hodinky a pro vypnutá tělesná měření, žádá iPhone od 23. 12. 2026 najednou v jednom okně (`HealthAccess`), vypnutá měření se dál nečtou, ranní HRV pro připravenost bere jen z pásu; hodinky ukládají tréninky a vedené tréninky s trasou GPS, iPhone k nim hodnocení úsilí; hodinky čtou jen tep a od 22. 12. 2026 při vedeném běhu také počet kroků (jen pro kadenci v přehledu po běhu na hodinkách a v detailu běhu na iPhonu; počet kroků jde v záznamu běhu do iPhonu hráče a nikam jinam) (aktivní energii od S14, 4. 12. 2026, už nežádají; kalorie k tréninku ve Zdraví zapisuje systémový záznam tréninku, ověřit na hodinkách; od 23. 12. 2026 hodinky aktivní energii čtou jen u vlastního běhu (Běh na hodinkách, docs/RUNS.md): ukazují ji během běhu a v přehledu a počítají s ní cíl v kaloriích) | po tréninku, po hodnocení | systémové povolení; přepínač „Save effort to Health“ (česky „Ukládat náročnost do Zdraví“) řídí jen hodnocení z iPhonu; hodinky trénink ukládají vždy a Nastavení to pod přepínačem říká (S11, 4. 12. 2026) | texty povolení (opravené 2. 12.); synchronizace Zdraví do iCloudu je systémové nastavení hráče |
| **Sdílení** (share sheet) | záloha `.footballbuddy` (bez hesla, s deníkem bolesti; od 22. 12. 2026 i se záznamy vedených běhů (souhrn, zjednodušená trasa, tep); od B9 i se záznamem nemoci a s odpovědí a poznámkou o AED u hřiště; od D2 i s volitelnými značkami večera a cyklu v ranním dotazníku), CSV tréninků, CSV deníku bolesti, nahrávky JSON (celý záznam: GPS, tep, zadaný název, soupeř, skóre, poznámky, obrys hřiště (bez odpovědi a poznámky o AED, B9; ty zůstávají v zařízení a v záloze hráče), přiřazený zápas, deník zápasu (bez formátu, typu a odpovědi „jak moc tě to bavilo“, B7a, a bez tří počítadel a dvou odpovědí „Co se povedlo?“ a „Co zkusím příště?“, D7a; to všechno zůstává v zařízení a v záloze hráče), úseky na hřišti tak, jak je po úpravě vidí hráč (bez původních úseků z hodinek, D1; ty zůstávají v zařízení a v záloze hráče), počasí, vypité litry a výsledek testu; souhlas to od 10. 12. 2026 vyjmenovává), GPX, obrázek karty | jen na pokyn hráče | u nahrávek souhlas | ICLOUD.md, PAIN_LOG.md, S2 |
| **Fotky** | video testu | jen po „Save video to Photos“; se zapnutými Fotkami na iCloudu ho systém nahraje | povolení jen pro přidání | VIDEO_TESTS.md |
| *Spící:* **komunita** (veřejná databáze CloudKit) | profil (přezdívka, země, soutěž, klub, pozice), týdenní součty (minuty, vzdálenost, rychlý běh, sprinty, top rychlost, zrychlení, počet tréninků a zápasů, zvlášť součty ze zápasů; souhlas to vyjmenovává), žádosti o sledování; žádný tep, poloha ani bolest | vypnuto (`CloudKitCommunityService.isEnabled = false`) | souhlas v záložce Komunita | COMMUNITY.md (i úprava manifestu, bod 9) |
| *Spící:* **automatická kopie v iCloud Drive** a SwiftData + CloudKit | celá záloha bez deníku bolesti; plán pro zdravotní data je zastavený (V1, část 6) | vypnuto bez entitlementu | P3 | ICLOUD.md |
| *Spící:* **WeatherKit** | jako Open-Meteo | nepřeloženo (`FOOTBALLBUDDY_WEATHERKIT`) | — | `WeatherFill.swift` |

- **Souhlas S1 (4. 12. 2026):** krok „Počasí a hledání hřiště“ v úvodním průvodci (a jednou po aktualizaci u instalací
  z doby před ním, také po obnově starší zálohy) vysvětlí, co dostane Open-Meteo, Overpass a geokodér Applu. Povolit zapne
  oba přepínače, Nepovolit oba vypne a vyprázdní fronty; dokud hráč neodpoví, nic z toho neodchází (`LookupGate`,
  `AppSettings.lookupConsentAnswered`). Obnova zálohy s nastavením ze zálohy odpověď z telefonu nepřepíše. Podklad: App
  Review 5.1.2(i) a 5.1.1(i); jistota střední, nejde o právní posouzení. Mapové dlaždice Applu v editoru hřiště souhlas
  nepotřebují (editor otevírá hráč).
- **Podmínky služeb (rešerše 12/2026, jistota vysoká u textu podmínek, nejde o právní posouzení):**
  - **Open-Meteo** je zdarma jen pro nekomerční použití; komerční je aplikace s předplatným nebo reklamou, dobrovolné příspěvky (tip jar) podmínky výslovně dovolují ([Terms](https://open-meteo.com/en/terms), [Pricing](https://open-meteo.com/en/pricing)). Licence CC BY 4.0 chce viditelnou atribuci „Weather data by Open-Meteo.com“ u zobrazených dat ([Licence](https://open-meteo.com/en/licence)); aplikace u počasí ukazuje název služby s odkazem a „CC BY 4.0“ s odkazem na licenci (`WeatherViews.swift`). Rozhodnutí V4 (19. 12. 2026): Open-Meteo zůstává, dokud je aplikace zdarma a nekomerční, s viditelnou atribucí CC BY 4.0. Před placenou verzí se rozhodne znovu (placený tarif Open-Meteo, nebo WeatherKit).
  - **Overpass:** veřejná instance není backend pro aplikaci „for more than just OSM mappers“; limit asi 10 000 dotazů a 1 GB denně na uživatele a server eviduje „(anonymized) user“ u každého dotazu ([Commons](https://dev.overpass-api.de/overpass-doc/en/preface/commons.html)). Rozhodnutí V5: pro TestFlight stačí, před veřejným vydáním nahradit (jiný poskytovatel, vlastní instance, nebo jen ruční hřiště). Výřez nese střed trasy na 6 desetinných míst; rešerše doporučuje dlaždici na pevné mřížce.
  - **OpenStreetMap:** data pod ODbL vyžadují viditelnou atribuci „OpenStreetMap“ ([Attribution Guidelines](https://osmfoundation.org/wiki/Licence/Attribution_Guidelines)); aplikace ji ukazuje u editoru a u obrysu hřiště.
- **GDPR (rešerše 12/2026, téma 18, jistota střední; nejde o právní posouzení):** dokud data zůstávají v zařízení, GDPR se na hráče jako uživatele nevztahuje (čl. 2 odst. 2 písm. c) a bod odůvodnění 18; [GDPR](https://www.legislation.gov.uk/eur/2016/679/pdfs/eur_20160679_adopted_en.pdf)). Bod 18 ale platí pro toho, kdo „poskytuje prostředky“ zpracování, a správcem může být i ten, kdo určil účely a prostředky a údaje sám nevidí (EDPB 07/2020, bod 45; SDEU C-683/21, [rozsudek](https://collab.dpa.gr/wp-content/uploads/2023/12/CJEU-C-683-21_en.pdf)). Proto může být vývojář správcem samotného přenosu k Open-Meteo, Overpass a Applu (odhad rešerše). Kde data skutečně dostává (zpětná vazba testerů, nahrávky od kamarádů, záloha poslaná kvůli chybě), je správcem.
- **Karta zápasového dne (D3a):** vlastní rutina, cíl a klíčové slovo hráče leží v nastavení (`AppSettings.matchDay`), tedy na iPhonu a v hráčově vlastní záloze. Nejdou na hodinky, do komunity, do sdílené nahrávky, CSV ani GPX a nikam na server; hlídají to testy v `MatchDayTests`. „Smazat všechna data“ ta slova smaže (`MatchDaySettings.clearWords`); přepínač karty je nastavení a zůstane.
- **Doplňky stravy:** co má hráč doma, zvolené časy, potvrzení upozornění a dnešní odškrtnutí leží v nastavení (`AppSettings.supplements`), tedy na iPhonu a v hráčově vlastní záloze. Nejdou na hodinky, do komunity, do sdílené nahrávky, CSV ani GPX a nikam na server. Starší dny se neukládají. Názvy doplňků jsou v textu notifikace, takže je může být vidět na zamčené obrazovce. „Smazat všechna data“ je smaže i s čekajícími notifikacemi.
- **Počítadla a dvě otázky v deníku zápasu (D7a):** střely na branku, zákroky a inkasované góly (nepovinná čísla) a odpovědi „Co se povedlo?“ a „Co zkusím příště?“ (značky a text do 140 znaků) jsou hráčův vlastní záznam o zápase. Leží u zápasu v iPhonu a v hráčově vlastní záloze. Nejdou na hodinky, do komunity (týdenní součty), do sdílené nahrávky (`SessionRecord.forSharing` je vynechá jako odpověď o radosti), do GPX ani CSV a nikam na server; hlídá to `DiaryReflectionTests`. Smazání jednoho zápasu smaže i jeho deník, „Smazat všechna data“ smaže všechny. Starší aplikace čtoucí novější zálohu nová pole přeskočí a zbytek deníku si nechá.
- **Cíl na půlsezónu a karta „Vítej zpět“ (D4a):** vlastní řádek hráče na obrazovce Sezóna (nejvýš 80 znaků) leží v nastavení (`AppSettings.seasonGoals`), tedy na iPhonu a v hráčově vlastní záloze. Nejde na hodinky, do komunity (profil ani týdenní součty), do sdílené nahrávky, na kartu hráče ani do žádného exportu; hlídá to test v `ReturnTests`. „Smazat všechna data“ ho smaže (`clearSeasonGoals`). Karta „Vítej zpět“ čte jen data tréninků v telefonu; pamatuje si jen, který návrat hráč zavřel (`AppSettings.welcomeBackClosed`), a žádné oznámení neposílá. Počet návratů je v hráčově kartě odznaků (`AchievementLedger`, záznam `returns`) a se „Smazat všechna data“ zmizí spolu s ní.
- **Hodnoty z: mužský / ženský fotbal (D12b):** volba v Nastavení (`AppSettings.valuesFrom`, nepovinný klíč) leží v nastavení na iPhonu a v hráčově vlastní záloze. Nejde do komunity (profil ani týdenní součty), do sdílené nahrávky, souhrnu tréninku, CSV ani GPX a na hodinky nejde jako pole: hodinky dostanou jen dvě rychlostní čísla (`WatchSettings.standardHighSpeedKmh`, `standardSprintKmh`), a to jen u ženských hodnot. Komunitní čísla mají pro všechny stejná pásma (19,8 a 25,2 km/h). „Smazat všechna data“ volbu odstraní. Hlídá to `ReferenceValuesTests`. Nejde o právní posouzení.
- **Štítek „Data Not Collected“ (R1, 19. 12. 2026):** platí pro fázi 1. Komunitní normy, sdílená databáze hřišť a sběr dat brankářů se teď nestaví; později jen jako dobrovolná volba, která štítek vědomě změní.
- **Štítek a data o kopech (23. 12. 2026):** data o kopech odcházejí z telefonu jen vlastním sdílením hráče nebo do složky, kterou si sám vybral. Se složkou je ale majitel dostává průběžně po jednom souhlasu, a to podle [Apple: App privacy details](https://developer.apple.com/app-store/app-privacy-details/) je sběr, který se v štítku uvádí („Data Not Collected“ by neplatilo). Před vydáním v App Store rozhodnout: funkci odebrat, nebo štítek a `PrivacyInfo.xcprivacy` upravit (manifest zatím beze změny). Nejde o právní posouzení.
- **Posilování doma podle partií:** vybrané partie, vybavení doma, výměny cviků a čas připomenutí leží v nastavení (`AppSettings.homeStrength`), tedy na iPhonu a v hráčově vlastní záloze; odcvičené tréninky (partie a úroveň) v deníku aktivit, i v záloze a CSV. Z telefonu odchází jen plán poslaný na hráčovy hodinky přes „Spustit na hodinkách“ (cviky, dávky, partie, úroveň, max. tep). Připomenutí je místní oznámení. „Smazat všechna data“ volby, záznamy i čekající připomenutí smaže. Deník bolesti tuhle funkci jen blokuje, nikdy ji nenabízí.
- Žádné SDK pro analytiku ani hlášení pádů: jediný balíček je AppCore (`project.yml`). Hlášení pádů „Sdílet
  s vývojáři“ je systémové nastavení.
- Kalendář iPhonu (EventKit) nic neposílá. Po povolení přístupu čte názvy a časy událostí všech kalendářů
  (4 měsíce zpět, 6 dopředu), aby našel ten se zápasy; u vybraného kalendáře čte i místo (hřiště zápasu).
- Privacy manifest iPhonu uvádí přesnou i přibližnou polohu (bez vazby na hráče, funkce aplikace). Ostatní
  manifesty nic nesbírají. Důvody API: všechny čtyři balíčky UserDefaults a časy souborů v kontejneru aplikace
  (`C617.1`, `SessionStore.modifiedAt` v AppCore); hodinky navíc čas od spuštění na uplynulý čas (`35F9.1`) a na převod
  časů vzorků pohybu na datum a čas (`8FFB.1`, `MotionCollector`). Kódy ověřeny na developer.apple.com 30. 12. 2026.

### Typy ze Zdraví

| Typ (HealthKit) | Čte / zapisuje | K čemu |
|---|---|---|
| tréninky (`HKWorkoutType`) | iPhone čte; hodinky zapisují | hodnocení úsilí k tréninku, běhy z jiných aplikací; záznam tréninku na hodinkách |
| trasa tréninku (`HKSeriesType.workoutRoute`) | iPhone čte; hodinky zapisují | trasa běhu z jiné aplikace; trasa vlastního tréninku |
| `workoutEffortScore` (iOS 18+) | iPhone zapisuje | hráčovo hodnocení úsilí |
| `heartRate` | iPhone i hodinky čtou | živý tep na hodinkách; na iPhonu tep ve spánku a tep běhu z jiné aplikace |
| `restingHeartRate` | iPhone čte | regenerace a tepové zóny |
| `heartRateVariabilitySDNN` | iPhone čte | graf na obrazovce Spánek |
| `heartRateRecoveryOneMinute` | iPhone čte | jen k zobrazení |
| `vo2Max` | iPhone čte | jen k zobrazení |
| `sleepAnalysis` | iPhone čte | spánek a regenerace |
| `respiratoryRate` | iPhone čte | graf na obrazovce Spánek |
| `appleSleepingWristTemperature` | iPhone čte | graf na obrazovce Spánek |
| `oxygenSaturation` | iPhone čte | jen k zobrazení (Spánek, Regenerace, Dnes v den zápasu) |
| `distanceWalkingRunning` | iPhone čte | vzdálenost běhu z jiné aplikace |
| `stepCount` | hodinky čtou | kadence při vedeném běhu |
| `activeEnergyBurned` | iPhone čte; hodinky čtou u vlastního běhu | jen k zobrazení; kalorie a cíl vlastního běhu |
| `runningStrideLength` | iPhone čte | jen k zobrazení |
| datum narození (`dateOfBirth`) | iPhone čte | věk pro tepové zóny |
| `bodyMass` | iPhone čte | tělesná měření z váhy (jen se zapnutou volbou) |
| `bodyFatPercentage`, `leanBodyMass` | iPhone čte | tělesné složení (jen se samostatnou volbou) |

## 2. Data v klidu

Apple (Platform Security, „Data Protection classes“, 12/2024,
https://support.apple.com/guide/security/data-protection-classes-secb010e978a/web): třída C (Protected Until First
User Authentication) „is the default class for all third-party app data not otherwise assigned“; klíč zůstane
v paměti i po zamčení. Třída A (Complete) je po zamčení nečitelná. Třída B (Complete Unless Open) dovolí dopsat
soubor otevřený při zamčení; po zavření se klíč smaže.

| Úložiště | Obsah | Třída |
|---|---|---|
| SwiftData `Application Support/FootballBuddy.store` (+ `-wal`, `-shm`, externí soubory záznamů) | tréninky (GPS, tep), dotazníky (i volitelné značky večera a cyklu: zdravotní údaj), HRV, nastavení, rozpis, posilovna, testy | C (výchozí); píše se i na pozadí při přenosu z hodinek |
| `FootballBuddyPainLog.store` | deník bolesti | C (S13) |
| `Body/restored.json`, `PlayerCard/photo.bin` | měření z obnovené zálohy, fotka na kartě | A (spuštění na pozadí v zamčeném telefonu je do dalšího spuštění neuvidí; odvozeno, neověřeno) |
| `RepRecordings/` | pohyb zápěstí u počítaných setů | C |
| `KickRecordings/` | pohyb zápěstí v nahrávkách kopů, jejich druh, počet a časy nalezených silných kopů; okna kolem kopů z tréninků a zápasů jsou v záznamech (SwiftData) a v záloze iPhonu, do souboru zálohy aplikace nejdou | C |
| Moje běhy (v nastavení: SwiftData na iPhonu, UserDefaults na hodinkách) | nejvýš 50 uložených běhů (název, složení, cíle tempa a tepu, data) a nejvýš 200 ID smazaných; jsou v záloze hráče, při obnově se sloučí, „Smazat všechna data“ je smaže i na hodinkách, jakmile se k nim dostanou | C |
| `pitch-lookup-cache.json` | odpovědi Overpass: hřiště v okolí tréninků, 180 dní, nejvýš 60 oblastí | C; patří k hřištím, „Smazat vše“ ji nechá |
| `Sessions/` + klíče v UserDefaults | kopie z doby před SwiftData | C; smaže ji „Smazat vše“ |
| `SessionsFallback/` + suite `com.martin.footballbuddy.fallback` | zápisy ze spuštění, kdy SwiftData nešla otevřít | C; sloučí se při dalším spuštění, smaže ji „Smazat vše“ |
| UserDefaults aplikace | nastavení (rok narození, max. tep, hřiště, smazaná hřiště (obrys a OSM ID, nejvýš 50, Z20), odpověď na souhlas S1, volitelně přibližná hmotnost), fronty s ID tréninků (vzdané počasí do 30 dní kvůli Zkusit znovu, Z22) | C |
| App Group `group.com.martin.footballbuddy` | snímek pro widgety: úroveň a skóre připravenosti, stav 4 signálů, typ doporučení, nemoc, zátěž 7 dní, další dva zápasy; na iPhonu navíc plán na 7 dní (druh a název) a souhrn posledního zápasu nebo tréninku (datum, soupeř, čas, vzdálenost, nejvyšší rychlost, sprinty), ty na hodinky nejdou | C; widgety nic jiného nečtou, z deníku bolesti jen typ dne |
| `tmp` | kopie pro sdílení (souhrn tréninku je zapisuje při každém otevření), záloha, CSV deníku bolesti, video testu (natočené i kopie videa vybraného z knihovny přes systémový výběr, bez povolení k Fotkám) | C; mažou se při spuštění aplikace a se „Smazat vše“ (`TemporaryExports`) |
| Hodinky: `Journal/`, `Outbox/`, fronta nahrávek opakování | běžící a neodeslané tréninky | C výslovně: žurnál se musí otevřít i na zamčených hodinkách po pádu (research/STORAGE_TRANSFER_BATTERY.md); žurnál se smaže po předání do fronty, fronta po potvrzení z iPhonu |
| Hodinky: UserDefaults, App Group | nastavení z iPhonu, snímek pro komplikace, co se dnes na hodinkách dokončilo | C |
| Hodinky: `watch-catalogue.json` (Application Support); iPhone: `watch-catalogue-sent.json` (kopie naposledy odeslaného) | plány všech tréninků s osobními tepy a tempy, program na 7 dní (soupeř, čas týmového tréninku), proč se co nedoporučuje (může jmenovat bolavou partii nebo nemoc), dnešní sada do posilovny s váhami | C; jde jen mezi iPhonem a jeho hodinkami přes WatchConnectivity; po „Smazat všechna data“ ho nahradí prázdný, jakmile se k hodinkám dostane |

Běžná záloha iPhonu (iCloud, Finder) obsahuje Application Support, UserDefaults i App Group, `tmp` ne. Deník bolesti v ní zůstává; souhlas i patička v Nastavení to od 4. 12. 2026 říkají
(„a v záloze tvého iPhonu“, S10).

**Sdílení dat o kopech** (od 23. 12. 2026): z iPhonu odejdou jen vlastním sdílením hráče („Sdílet nasbíraná data o kopech“) nebo do složky, kterou si sám vybral (viz níže); jinam nic. Jeden soubor JSON s nahrávkami kopů a okny z tréninků a zápasů: kdy se nahrávalo, zápas nebo trénink, zápěstí, model hodinek a náhodné číslo hráče (vznikne při prvním sdílení, z ničeho se neodvozuje, „Smazat všechna data“ ho smaže). Bez jména, data narození, polohy, tepu a názvu tréninku.

**Posílat automaticky** (od 23. 12. 2026): když hráč vybere složku (typicky sdílenou na iCloud Drive), aplikace do ní sama zapisuje nová data o kopech: jeden soubor na trénink nebo zápas a na nahrávku kopů, se stejným obsahem jako výše. Výběr složky je souhlas; kdo složku sdílí, soubory vidí; synchronizaci dělá iOS, aplikace nemá síťový kód ani server. „Vypnout posílání“ a „Smazat všechna data“ složku a přehled zapsaného zapomenou, soubory ve složce zůstanou. Záložka a přehled nejsou v záloze aplikace (záloha iPhonu je obsahuje).

## 3. Co smaže „Smazat všechna data“

**Smaže v iPhonu:** tréninky, dotazníky, ranní HRV a tep, rozcvičky, záznam doplňků, odmítnuté návrhy poločasu,
testy z kamery, posilovnu, deník bolesti (s CSV, zálohami v `tmp` a kopiemi v Inboxu), nahrávky opakování, záznamy vedených běhů, měření
z obnovené zálohy a nastavení měření těla, přibližnou hmotnost, odznaky, fotku na kartě, kopie v `tmp`, staré
úložiště a nesloučené záložní úložiště (`Persistence.removeInactiveCopies`, od 2. 12. 2026), čekající připomínky
hodnocení, volbu „Hodnoty z“ (D12b), kopie hodnot, které tato verze nepřečetla (`<klíč>-unreadable`), a tréninky s nečitelným souhrnem. Widgety a hodinky dostanou nový snímek a nastavení.

**Nesmaže:**
- ostatní nastavení, hřiště (i mezipaměť Overpass) a rozpis (nastavení měření těla a přibližná hmotnost se smažou, viz výše); text potvrzení od 10. 12. 2026 vyjmenovává všechno, co se smaže, i co zůstane, a hlídá ho s tímto seznamem člověk (jeden společný seznam v kódu není);
- zálohy uložené mimo aplikaci;
- Apple Zdraví: tréninky z hodinek s trasou a hodnocení úsilí. Aplikace smí mazat jen objekty, které sama uložila
  („Your app can delete only those objects that it has previously saved“, dokumentace `HKHealthStore.delete`,
  citováno z druhé ruky); tréninky ukládají hodinky. Text potvrzení teď říká, že zůstanou ve Zdraví; běhy z jiných aplikací se ve Zdraví nemění;
- hodinky: trénink, který ještě nepřenesly, po smazání dorazí;
- spící komunitu (mazání je v záložce Komunita) a spící kopii v iCloud Drive (ICLOUD.md, K rozhodnutí 1);
- SQLite může smazané řádky fyzicky přepsat až později (odhad, neověřeno).

## 4. Logy

`os.Logger` jen v iPhonu (kategorie sync, backup, persistence, pitch, weather); hodinky ani widgety nelogují,
`print` v aplikacích není. Veřejné (`privacy: .public`) jsou chybové kódy, ID přenosu a počty. Počasí dřív logovalo
celý popis chyby; `URLError` v něm nese URL dotazu, tedy zaokrouhlenou polohu tréninku a den. Teď loguje jen druh
a kód chyby (`ErrorLogText`). Overpass posílá polohu v těle POST, URL v chybě ji nenese.

## 5. Zamčená obrazovka

- Upozornění neobsahují zdravotní hodnoty ani nic z deníku bolesti: ranní dotazník, FIFA 11+, „Jak náročné to
  bylo?“, týdenní přehled, večerka (čas a potřeba spánku v hodinách), na hodinkách výzva k tréninku (čas, soupeř).
- Widgety na zamčené obrazovce, ciferníku a ve Smart Stacku mají skóre a úroveň připravenosti, ukazatele
  (stav, body, počet mimo normál) a den „Není mi dobře“ označené jako citlivé (`privacySensitive`, S12, 4. 12. 2026). Systém
  je skryje, když to hráč v Nastavení iPhonu (Allow Access When Locked → Lock Screen Widgets) nebo hodinek zvolí; typ
  doporučení, zápas a výzva k dotazníku zůstávají vidět. Skrytí je ověřené jen na zařízení; do té doby počítat s tím, že
  se může ukazovat.
- Siri a Zkratky s daty (plán dne, poslední trénink) vyžadují odemčení.

## 6. Texty, které po zapnutí iCloudu (P3, K2) přestanou platit

Automatická kopie v iCloud Drive i synchronizace CloudKit by poslaly do iCloudu data, o kterých texty dnes říkají,
že iPhone neopustí:
- otázky na návyky: „The answers stay on your iPhone and in your own backups and are never sent anywhere.“ (Nastavení)
  a `habitNote` v `DayPlanStrings` („never sent anywhere“);
- značky večera (studená voda, sauna) a značka cyklu: `EveningStrings` („never sent anywhere“, Nastavení a ranní dotazník);
- fotka na kartě: `photoPrivacy` („It is never uploaded“);
- úroveň týmu: `whyWeAsk` („Neither leaves your iPhone.“);
- měření z váhy a hmotnost se zapnutou volbou „Zahrnout do záloh“ (ICLOUD.md, K rozhodnutí 2).

Deník bolesti automatická kopie vynechává a má vlastní úložiště bez synchronizace.

**Rozhodnutí V1 (19. 12. 2026): zdravotní data zůstávají jen v zařízení.** Dřívější plán poslat zdravotní data do iCloudu (SwiftData + CloudKit, automatická kopie v iCloud Drive) zastavují pravidla App Review 5.1.3(ii) („may not store personal health information in iCloud“, [App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/), znění z 16. 10. 2026) a licenční smlouva Applu 3.3.3(D), která jmenuje iCloud i CloudKit a bez písemného svolení Applu zakazuje přes ně „create, receive, maintain or transmit“ citlivé zdravotní informace ([DPLA](https://developer.apple.com/support/terms/apple-developer-program-license-agreement/), aktualizovaná 29. 10. 2026). Apple veřejně nerozhodl, zda to platí i pro soukromou databázi CloudKitu; jistota výkladu střední, nejde o právní posouzení (rešerše 12/2026, téma 18, kap. 3.12). Záloha je ruční export `.footballbuddy`. Případná synchronizace se omezí na nezdravotní data. Písemný dotaz Applu je úkol Martina; do odpovědi se nic nestaví.
