# Výkon s realistickým množstvím dat (kontrola 8)

Stav 2. 12. 2026. Co stojí čas se dvěma sezónami dat, co je opravené a co čeká na rozhodnutí. Následné opravy V3, V4,
V6, V7 a V8 jsou v části „Následné opravy“. Přepočet na pozadí (T1, T2) a záloha mimo hlavní vlákno (V5) jsou v části „Přepočet na pozadí“ (4. 12.).

## Data a měření

- **Data:** `PerfData` (testy AppCore), deterministická. Hráč trénuje v úterý a ve čtvrtek (60–100 min), v sobotu hraje
  zápas na poločasy, na začátku měsíce pohárový zápas. Dvě sezóny = 294 záznamů s GPS a tepem 1 Hz (1,46 mil. bodů GPS),
  rok ranních dotazníků a ranního HRV, 60 nocí a 70 dní klidového tepu ze Zdraví (tolik aplikace čte), 60 dní deníku
  doplňků, posilovna, rozpis sezóny, 12 záznamů bolesti. Seznamy jsou od nejstaršího, jak je načítá úložiště.
- **Co se měří:** `PhoneMirror` dělá totéž co `AppModel.reload()` a karty obrazovky Dnes, se stejnými voláními AppCore,
  a počítá, kolikrát se která hodnota spočítá. Radu dne, týdenní plán, krok tréninku, cíl zátěže, dny zápasů a nastavení
  hodinek skládá `PhoneDay` z AppCore, který volá i aplikace; v `PhoneMirror` zůstává jen cache kolem nich. `PerfTable` vypíše tabulku.
- **Jak spustit:** `FB_PERF=1 swift test --filter PerfBenchmark` (debug; `FB_PERF_OUT=<soubor>` tabulku i uloží).
  Release testy na Windows nejdou (test target se s optimalizací překládal 39 minut a `swift test` pak žádné testy
  nenašel), proto čísla níže jsou z malého spustitelného balíčku mimo repo, který bere `PerfData.swift`,
  `PhoneMirror.swift` a `PerfTable.swift` beze změny a AppCore překládá `-c release -Xswiftc -enable-testing`.
- **Pozor na čísla:** Windows, release, jeden běh, počítač byl při druhém běhu vytíženější (kalibrace kalendáře +30 %),
  úspory jsou spíš podhodnocené. `Calendar.startOfDay` tu trvá 70–90 µs; na iPhonu je kalendář řádově rychlejší
  (odhad, neměřeno), a protože většina času připravenosti je kalendář, absolutní časy na iPhonu budou mnohem menší.
  Počty výpočtů za vykreslení na platformě nezávisí.

## Tabulka

„Před“ je main `e513179`, „po“ tato větev. U obrazovky Dnes jsou v „po“ i obě změny v kódu iPhonu (mirror).

| Operace | Data | Před | Po | Jak často (kde) |
|---|---|---|---|---|
| Analýza zápasu (`SessionAnalysis`) | 5 400 bodů | 11 ms | 11 ms | příchod z hodinek, otevření, úprava |
| Záznam do JSON a zpět (`SessionCodec`) | 1 zápas | 172 ms | beze změny | každé uložení a otevření |
| Přeindexování (`SessionLibrary.reindex`) | 294 záznamů | 69–81 s, 295× čtení všech souhrnů | 40–54 s, 1× | jednou po nové verzi analýzy, změna nastavení analýzy nebo hřiště; od 4. 12. na pozadí (`SessionReindex`) |
| Čtení všech souhrnů (`store.summaries()`) | 294 souhrnů | 61 ms | beze změny | 1× na reload (`AppModel.swift:1069`; do V6 2×) |
| `reload()` bez čtení souhrnů | | 2,5 s | 1,1 s | příchod záznamu, úprava, smazání, změna nastavení, import |
| z toho snímek pro widget | | 2,3 s | 1,0 s | reload, dotazník, HRV, Zdraví, každé otevření a zavření aplikace (`FootballBuddyApp.swift:94`, `:107`) |
| z toho odznaky a výzvy | | 44 ms | 37 ms | reload, každá změna deníku |
| z toho nastavení hodinek | | 110 ms | 74 ms | reload, každé otevření aplikace |
| Dnes, první vykreslení po reloadu | | 11,4 s | 3,4 s | po reloadu, pak při každé změně, kterou Dnes čte |
| Dnes, další vykreslení | | 11,2 s | 2,5 s | |
| Dnes s běžícím plánem přípravy | | 21,5 s | 7,1 s | totéž, když běží plán |
| rada dne (`advice`) | | 1,0 s | 0,43 s | na Dnes 6× → 1× |
| semafor (`ReadinessCalculator.evaluate`) | rok dat | 150 ms | 114 ms | na Dnes 21× → 10×; od V3 1× za změnu klíče |
| krok úpravy (`trainingAdjustment`, 7 rán) | | 850 ms | 503 ms | na Dnes 8× → 3×; od V3 1× za změnu klíče |
| číslo připravenosti | | 92 ms | 58 ms | Dnes, widget |
| zátěž a únava (`LoadCalibration` + `TrainingMemory`) | | 337 ms | 409 ms (šum) | jednou za reload a hodinu (cache v `AppModel`) |
| rekordy (`Trends.records`) | 294 | 65 ms | 79 ms (šum) | 3× na vykreslení Trendů |
| sezóna, karta hráče | | < 1 ms | < 1 ms | Sezóna, karta |
| grafy Zotavení (`RecoveryTrends.all`, 4 týdny) | | 5,2 s | 2,2 s | každé vykreslení Trendů (`TrendsViews.swift:69`) a Zotavení; od V4 1× za změnu klíče |
| číslo připravenosti za 4 týdny | | 5,4 s | 2,5 s | Zotavení |
| Týden v kostce | | 0,95 s | 0,43 s | obrazovka Týden |
| záloha: zápis / čtení | 13 MB | 0,49 / 0,24 s | beze změny | ruční záloha, iCloud 30 s po reloadu (zatím vypnuto; od V5 mimo hlavní vlákno), obnovení |

Dnes zvlášť: jen změny AppCore 11,4 → 4,6 s, jen změny iPhonu 11,4 → 5,4 s, obojí 3,4 s. Přeindexování je ze dvou
kol střídavě main a větev (`Bench reindex`): 81 a 69 s proti 54 a 40 s.

## Co je opravené (výsledky beze změny)

1. **Přeindexování četlo před každým záznamem všechny souhrny znovu** (`SessionLibrary.reindex` → `context(excluding:)`).
   Na telefonu to je dekódování všech souhrnů ze SwiftData pro každý záznam, tedy N² dekódování. Teď jedno čtení;
   kotvy každého záznamu se berou z ostatních souhrnů tak, jak v tu chvíli stojí, i těch už přepočítaných, jako dřív.
   Nový záznam z hodinek čte souhrny jednou místo dvakrát.
2. **Hledání dne v ročním seznamu** (`first { calendar.isDate($0.day, inSameDayAs: day) }`) volalo kalendář pro každý
   záznam. `Calendar.isSameDay` nejdřív levně porovná, jestli jsou data méně než dva dny od sebe (den má nejvýš
   25 hodin), a kalendář volá jen u nich. Použito ve výpočtech semaforu, čísla, grafů Zotavení, osobních postřehů
   a spánku; úrovně minulých rán se nejdřív ptají na „nemocný“ a pak teprve na den. Potřeba spánku
   (`SleepPlanner.need`) hledá dobré noci jen u dotazníků poblíž svého 28denního okna.
3. **iPhone, obrazovka Dnes.** Nápovědy pod ukazateli (`AppModel.personalHint`) počítaly pro každý řádek celou radu
   dne a paměť zátěže, které vůbec nečtou. Cíl zátěže (`loadTarget(for:)`, `DayPlanViews.swift`) bere radu, kterou
   karta už má (`TodayViews.swift:106`), místo počítání znovu. Rada dne se tak na Dnes počítá 1× místo 6×.

**Shoda výsledků.** Testy: přeindexování dává stejné souhrny jako starý postup (i když se kotvy během něj mění),
`isSameDay` odpovídá kalendáři i ve dnech změny času a ve dni, který Samoa vynechala. Navíc výpis všech měřených
výstupů za 60 dní (semafor, číslo, úrovně rán, rada, týden, krok, snímek, cíl zátěže, spánek, nápovědy, grafy, postřehy,
odznaky, rekordy) z main a z větve: shodný; nápovědy a cíl zátěže po změně iPhonu (300 dvojic) také. Liší se jen to, co se liší i mezi dvěma běhy nezměněného main: pořadí ve
vypsaných slovnících, náhodná `id` rozpisu týmu a poslední číslice desetinných čísel v grafech Zotavení (V7). Na 13
platných číslic jsou výpisy totožné.

## Následné opravy (V3, V4, V6, V7, V8)

Mění jen cenu, výsledky zůstávají.

- **V3. Semafor a krok úpravy se počítají jednou za změnu klíče.** `AppModel.readiness` a `trainingAdjustment`
  (`PlanningModel.swift`) si pamatují výsledek jako `loadState`. Klíč semaforu je `ReadinessInput.Key` (AppCore):
  dotazníky, spánek, klidový tep, ranní tep a HRV tak, jak je výpočet čte, zápasy odehrané k teď, den, hodina, kalendář
  a jazyk textů. Hodina kvůli klidovému tepu z Apple Watch, který se pro dnešek počítá od 14:00. Odehrané zápasy kvůli
  zápasu z rozpisu: je odehraný v okamžiku předpokládaného konce (výkop + 2 h), tedy i uvnitř hodiny. Klíč kroku úpravy
  (`AdjustmentKey`) k tomu přidává zátěž z paměti zátěže (jak ji dá její vlastní cache), souhrny, deník doplňků, rozpis,
  nastavení a den příštího zápasu (ten se taky mění uvnitř hodiny, když zápas skončí). Další porovnání kroku úpravy
  s hodinami jsou „ne později než teď“ u začátku zátěže a dne dotazníku. Ty se ukládají, až když proběhly, takže uvnitř
  hodiny nic nezmění; výjimkou by byly jen hodiny telefonu posunuté dozadu. Klíč čte stejná pozorovaná data jako
  výpočet, takže SwiftUI překresluje při stejných změnách jako dřív.
- **V4. Grafy Zotavení** (`recoveryTrends`) mají cache se stejným klíčem jako semafor. Trendy kvůli počtu odchylek
  (`TrendsViews.swift:69`) grafy počítají jen po změně klíče, ne při každém vykreslení; pomáhá to i obrazovce Zotavení.
- **V6.** `reload()` předá právě načtené souhrny nastavení hodinek (`SessionLibrary.context(now:settings:summaries:)`).
  Když čtení selže, nastavení hodinek čte úložiště jako dřív. Ostatní volání (návrat do aplikace, `update()`) čtou
  úložiště beze změny.
- **V7.** `ReadinessCalculator.postMatchTotals` bere dny zápasů od nejstaršího, takže pásma grafů Zotavení vycházejí
  při každém spuštění stejně.

**Shoda výsledků.** `PerfCacheTests`: klíč obsahuje každé pole `ReadinessInput` (test selže, když pole přibude)
a mění se s každým z nich, s hodinou, dnem, kalendářem a jazykem, uvnitř hodiny ne. Průchod po 10 minutách přes konec
zápasu z rozpisu, půlnoc a 14:00: kde je klíč stejný, je stejný semafor, úrovně rán i grafy Zotavení. `PhoneMirror`
s cache projde 13 změnami (čas přes konec zápasu, půlnoc a 14:00, dotazník, noc, HRV, doplněk, nový záznam, důležitý
zápas, smazané budoucí zápasy rozpisu, ručně zadaný zápas, nemoc) a po každé dá totéž co mirror bez cache; krok
úpravy se po každé změně počítá znovu, semafor jen po změně svých dat, zápasů nebo hodin. Kontrola testů: bez hodiny
v klíči, bez doplňků, nastavení a dne příštího zápasu v klíči kroku úpravy nebo bez řazení ve V7 testy selžou.
Výpis všech měřených výstupů za 60 dní z main a z větve (mirror si teď cache nechává ze dne na den, takže klíč, který
by přehlédl nový den, by se tu ukázal): shodný kromě pásem grafů Zotavení v 8 řádcích, která se liší o 1 ulp
(relativně ≤ 2,1·10⁻¹⁶, text stejný); na 13 platných číslic totožný. Grafy Zotavení ze dvou spuštění s různým seedem
hashování: main se liší v 9 řádcích, větev v žádném, ani bez srovnání pořadí slovníků.

**Měření** (Windows, release, `PerfTable` z balíčku mimo repo, dvě kola střídavě main `ab11902` a větev; kalibrace
kalendáře 649 a 424 ms u main, 401 a 456 ms u větve, první běh main byl tedy na vytíženějším počítači). „Dnes“ je
aplikace, jak je, tedy se změnami iPhonu z kontroly 8. Na iPhonu budou absolutní časy menší (kalendář je tam
rychlejší; odhad, neměřeno), počty výpočtů na platformě nezávisí.

| Operace | main | větev | Co se změnilo |
|---|---|---|---|
| `reload()` bez čtení souhrnů | 862 / 753 ms | 453 / 427 ms | semafor 3× → 1×, nastavení hodinek bez čtení |
| z toho nastavení hodinek | 63 / 50 ms | 1 / 1 ms | V6: o jedno dekódování všech souhrnů méně (39–53 ms) |
| z toho snímek pro widget | 533 / 798 ms | 442 / 425 ms | V3 |
| Dnes, první vykreslení po reloadu | 1 775 / 1 653 ms | 713 / 647 ms | semafor 10× → 1×, krok úpravy 3× → 1× |
| Dnes, další vykreslení | 1 350 / 1 753 ms | 361 / 353 ms | semafor i krok z cache |
| Dnes s plánem přípravy, první vykreslení | 5 100 / 4 140 ms | 2 457 / 2 393 ms | semafor 17× → 1×, krok 6× → 1× |
| semafor | 67 / 57 ms každé čtení | 40–45 ms po změně klíče, jinak 5–7 ms | čtení = vstup (odehrané zápasy) + porovnání klíče |
| krok úpravy | 309 / 207 ms každé čtení | 185–192 ms po změně klíče, jinak 6 ms | |
| Trendy, podtitulek Zotavení (V4) | 1 000 / 859 ms každé vykreslení | 854–904 ms po změně klíče, jinak 5 ms | |

Dnes s plánem stál dál hlavně `planSnapshot` (4× za vykreslení, každé s úrovněmi rán od začátku plánu přes
`planHistory`); to V3 neřešila, řeší to V8.

### V8. Plán přípravy a minulá rána

- **Snímek plánu se počítá jednou za změnu klíče.** `AppModel.planSnapshot` (`PlanViews.swift`) si pamatuje výsledek
  jako krok úpravy. Klíč `PlanKey` je klíč kroku úpravy (data připravenosti, zápasy odehrané k teď, den, hodina,
  kalendář, jazyk, zátěž, souhrny, deník doplňků, rozpis, nastavení včetně plánu, týmu a ambice, den příštího zápasu)
  a k tomu kalibrace zátěže (zátěž zápasu, kotva plánu uloženého bez ní), tep při referenční rychlosti teď a týdenní
  kalendář s časovým pásmem telefonu. Tep při rychlosti počítá běhy v oknech, která končí přesně v „teď“, takže se může
  změnit uvnitř hodiny; v klíči je proto jeho hodnota. Ostatní porovnání snímku s hodinami jsou po dnech a týdnech
  (týden plánu, rána od začátku plánu nebo 63 dní zpět, zátěž týdne, tvar týdne v sezóně).
- **Minulá rána se nepočítají znovu.** `ReadinessCalculator.levels(_:from:calendar:memory:)` (AppCore) drží úrovně
  minulých rán v `ReadinessLevelMemory`, dokud se nezmění dotazníky, spánek, klidový a ranní tep, HRV, odehrané zápasy,
  kalendář nebo jazyk (`pastMorningsKey`: klíč semaforu bez dne a hodiny). Výsledek je stejný, ne přibližný: minulé
  ráno se hodnotí ve 23:59 svého dne a `now` nečte (ukazatele dostanou jen ten den a data); dnešní ráno hodiny čte,
  proto se počítá pokaždé. Paměť sdílí krok úpravy (7 rán) a plán (rána od jeho začátku), takže nová hodina nebo nový
  den přidá jen dnešek a ráno, které ještě nebylo spočítané.

**Shoda výsledků.** `PerfCacheTests`: klíč minulých rán se s hodinami nemění, s každým polem dat, kalendářem
a jazykem ano. Jedna paměť přes kroky po 10 minutách přes půlnoc a 14:00, střídavě od týdne zpět a od začátku plánu,
po změně dotazníku, noci a zápasu a o den zpět dává totéž co výpočet bez paměti; úroveň vložená do paměti se vrátí
(minulé ráno se opravdu bere z ní), dnešek nikdy, po změně dat zmizí. `PhoneMirror` s plánem přípravy na dva týdny
projde 16 kroky (den před začátkem, první den, stejná hodina, půlnoc, běh, který uvnitř hodiny vypadne z okna tepu při
rychlosti, nemoc v prvním dni plánu, doplněk, nový záznam, ambice, poslední týden, konec plánu, stejná hodina,
zastavení, nový plán návratu): snímek se spočítá jednou za změnu klíče, podruhé jde z cache a je stejný jako u mirroru
bez cache. Kontrola testů: bez tepu při rychlosti v klíči, s dneškem z paměti nebo bez vymazání paměti po změně dat
testy selžou. Výpis za 60 dní z main a z větve (`PerfTable.fingerprint` a nový `planFingerprint`; mirror si cache
i paměť nechává ze dne na den): všechny měřené výstupy bez plánu (úrovně rán teď jdou přes paměť) shodné
(1 125 řádků); s plánem přípravy (začátek před 50 dny, 6 týdnů) a pak s plánem návratu (před 26 dny, 3 týdny), které
v těch 60 dnech začnou i skončí, snímek, úrovně od začátku plánu, rada, krok úpravy pro radu i pro plán, cíl týdne,
týden a cíl zátěže také shodné (962 řádků), na plnou přesnost. Liší se jen to, co i mezi dvěma běhy main: pořadí ve
slovnících a náhodná `id` rozpisu týmu.

**Měření V8** (Windows, release, `PerfTable` z balíčku mimo repo, dvě kola střídavě main `d313186` a větev; kalibrace
kalendáře 379 a 671 ms u main, 486 a 445 ms u větve, druhé kolo main bylo tedy na vytíženějším počítači). Aplikace,
jak je (se změnami iPhonu z kontroly 8), běžící plán přípravy od 15 dní zpět. Na iPhonu budou absolutní časy menší
(odhad, neměřeno), počty výpočtů na platformě nezávisí.

| Operace | main | větev | Co se změnilo |
|---|---|---|---|
| Dnes s plánem, první vykreslení po reloadu | 2 254 / 3 406 ms | 1 027 / 1 489 ms | snímek plánu 4× → 1×, 6 rán z paměti kroku úpravy |
| Dnes s plánem, další vykreslení | 2 090 / 2 870 ms | 373 / 383 ms | snímek z cache; jako Dnes bez plánu (425 / 370 ms) |
| Dnes s plánem, o hodinu později | 2 251 / 3 178 ms | 677 / 766 ms | z rán jen dnešek |
| Dnes s plánem, další den | 2 320 / 3 038 ms | 649 / 737 ms | z rán jen včerejšek (teď celý den) a dnešek |
| snímek plánu | 389 / 513 ms každé čtení | 6 ms čtení z cache | od nuly i se semaforem a krokem úpravy 578 / 745 ms na main, 604 / 573 ms na větvi |

Řádek `readiness levels, 7 mornings` tabulky teď na větvi měří čtení s pamětí (40–46 ms, jen dnešek), na main celý
výpočet (141 / 206 ms).

## Přepočet na pozadí (T1, T2, V5; rozhodnuto 4. 12. 2026)

- **Kdy:** po nové verzi analýzy (souhrn s nižší `analysisVersion`, bez profilu tepu nebo bez vazby na hřiště,
  `SessionSummary.isOutdated`) a po každé změně nastavení přes `AppModel.update`, která dál přepočítá všechny záznamy
  (nové hřiště, zóny, rok narození…). Běží jen s aplikací v popředí: začne při aktivaci scény (`resumeReindex`),
  při odchodu na pozadí se zastaví (`pauseReindex`), aby iOS neuspal aplikaci uprostřed zápisu do úložiště ve sdíleném
  kontejneru (0xdead10cc). Aplikace probuzená na pozadí hodinkami nepřepočítává.
- **Jak:** `SessionReindex` (AppCore) jde po jednom záznamu od nejnovějšího. Na hlavním vlákně jen přečte uložené bajty
  záznamu (`SessionStore.storedRecord`) a uloží nový souhrn (`saveSummary`); záznam se znovu nekóduje ani nezapisuje.
  Dekódování a analýza (`ReindexWork.run`) běží mimo hlavní vlákno. Kotvy každého záznamu jsou z ostatních souhrnů, jak
  v tu chvíli stojí, stejně jako dřív, takže výsledek je stejný jako u přepočtu v kuse.
- **Co hráč vidí:** do konce přepočtu staré souhrny (seznamy se načtou znovu až na konci) a na obrazovce Tréninky
  nenápadný řádek „Přepočítávám záznamy…“, když přepočet trvá déle než půl sekundy.
- **Navázání:** přepočítaný souhrn nese aktuální verzi analýzy, takže po zabití aplikace přepočet pokračuje prvním
  zastaralým záznamem. Přepočet všech záznamů po změně nastavení si navíc pamatuje zbývající záznamy v UserDefaults
  (`pendingReindex`, jen v zařízení, ne v zálohách), protože jejich verze je už aktuální. Formát dat se nemění.
- **Souběh:** uložení nebo smazání záznamu během kroku (příchod z hodinek, úprava, import) krok zahodí a zopakuje ho
  s novými souhrny; smazaný záznam vypadne. Nový záznam se analyzuje při příchodu jako dřív a přepočet ho znovu
  nepočítá. Další změna nastavení běžící přepočet zastaví a začne nový přes všechny záznamy. Nečitelný záznam si nechá
  starý souhrn a zkusí se při další aktivaci.
- **Změna proti dřívějšku:** po aktualizaci se přepočítají jen zastaralé souhrny. Dřív stačil jeden zastaralý (třeba
  trénink sloučený ze záložního úložiště) a přepočítaly se všechny.
- **Záloha, ruční i do iCloudu (V5):** hlavní vlákno načte bajty vždy jen jednoho záznamu; dekódování, odstranění
  pohybových oken, kódování po záznamech, komprese a zápis běží mimo něj. V paměti je tak nejvýš jeden dekódovaný záznam.
  Export kick dat zapisuje soubor po záznamech.
- **Neověřeno:** doba přepočtu na iPhonu a chování na zařízení (kontrolní seznam na zařízení, T1).

- **Obnova zálohy (#433, 10.-11. 12. 2026):** dřív každý nový záznam šel přes `library.save`, tedy N× čtení všech souhrnů
  (u 294 záznamů 295× čtení). `SessionLibrary.saveAll` čte souhrny jednou a kotvy dalšího záznamu bere i ze souhrnů už
  uložených v dávce, takže souhrny vyjdou stejné jako po smyčce `save`. Aplikace teď používá krokový tvar
  `SessionRestore` (AppCore), stejný jako přepočet: `next()` na hlavním vlákně dá záznam a uložené souhrny (čtou se
  jednou, znovu až po uložení nebo smazání přes knihovnu, to krok zopakuje), `RestoreWork.run()` ho analyzuje mimo
  hlavní vlákno (`Task.detached`, `.utility`), `finish` ho uloží na hlavním vlákně. Kotvy jsou stejné jako u `saveAll`
  (test to porovnává). Záznam, jehož uložení selže, se počítá jako neuložený.
  Nastavení, zápisníky a ostatní data se z zálohy použijí hned, sezení přibývají po jednom. Dokud to trvá, Tréninky
  ukazují řádek „Přepočítávám záznamy…“ (po půl sekundě), a hlášku o obnově hráč dostane až po posledním záznamu
  (stejné texty jako dřív). Přepočet a obnova neběží zároveň: obnova zastaví přepočet, přepočet vyžádaný během obnovy
  (změna nastavení) počká a po konci obnovy začne přepočet zastaralých souhrnů, nebo všech, pokud ho nastavení žádalo.
  **Pozadí a zabití (#558):** obnova si při startu sezení uloží do souboru `PendingRestore.fbr` v Application Support
  (`PendingRestoreFile` v AppCore: kompaktní tvar záznamů + počty pro hlášku; mimo zálohy iCloudu i zálohy aplikace,
  nikam se neposílá; zapisuje se mimo hlavní vlákno) a po konci (i po „Smazat vše“) ho smaže. Při přechodu na pozadí
  aplikace požádá o `beginBackgroundTask`, obnova běží dál, dokud iOS čas nevezme (pak se krok v ruce zahodí, nic se
  nezapisuje při uspání) a při další aktivaci pokračuje. Když se aplikace zabije, další aktivace soubor najde a obnova
  pokračuje z něj (`SessionLibrary.resumeRestore`: už uložené záznamy se přeskočí a počítají se jako uložené), nakonec
  přijde obvyklá hláška. Přepočet všech souhrnů, který si obnova vyžádá změnou nastavení, se hned zapíše jako
  nedokončený (`pendingReindex` se všemi uloženými id a s id záznamů, které obnova ještě neuložila:
  `SessionReindex.owedDuringRestore`), takže ho kill neztratí ani pro sezení uložená až po změně nastavení (#569).
  **Čtení souboru (#571):** dokud se soubor po zabití čte (`restoreResume`), přepočet se odkládá stejně jako za běhu
  obnovy; přepočet, který už běžel, se při startu obnovy ze souboru zastaví a jeho rozsah se zapamatuje (`.all` vyhrává),
  takže obě úlohy neběží zároveň. Když hráč potvrdí obnovu, ještě než čtení skončí, čtení se neruší (#577): obnova se rozběhne
  hned, a až čtení doběhne, běžící obnova záznamy ze souboru převezme na místě (`SessionRestore.adopt`, #581): přidá ty, jejichž
  id není uložené ani v obnově (vyhrává záznam běžící obnovy), a zvýší `total`. Obnova se nezastavuje ani nerozbíhá znovu,
  její čas na pozadí zůstává a krok v ruce si nechá práci (`finish` pozná záznam podle pozice, která se nemění). Smyčka
  `runRestore` si záznamy vezme sama a počty do hlášky čte ze stavu běhu až na konci. Po čtení se soubor vždy zapíše znovu
  (#580), ať obnova běží ze souboru, nebo ho převzala; zápis je ve frontě, takže přijde až po smazání, které mezitím zařadil
  skončený běh. Počty „už na telefonu“ a poškozených se sečtou; u téže zálohy otevřené podruhé se proto mohou započítat
  dvakrát (jen text; soubor nenese identitu zálohy a bez ní nejde spolehlivě rozlišit stejnou zálohu od jiné s překryvem).
  Odložený přepočet tak vždy skončí na konci obnovy nebo ve `startDeferredReindex`. Záloha do iCloudu se během obnovy
  neplánuje (měla by jen část sezení), naplánuje se po jejím konci. Soubor používá kompaktní kodek jako záloha sama
  (sezení v záloze jsou už jím prošlá), takže z něj sezení nic dalšího neztratí; test to ověřuje na záznamech po průchodu kodekem.
  **Druhá obnova a záloha během obnovy (#560):** druhá obnova převezme nezapsané záznamy první (sjednocení podle id,
  vyhrává záznam první, jak říká pravidlo sloučení) a sečte počty do jedné hlášky. Ruční záloha během obnovy přidá
  i záznamy, které se ještě neuložily (menší změna než vypínat tlačítka a nový text).
  **Smazat vše během obnovy (#557):** `deleteAll` obnovu zruší (úloha, zbylé záznamy, soubor) a žádnou hlášku neukáže.
  Řádek v tabulce zatím není, protože čas obnovy jsem na žádném stroji neměřil; chování na iPhonu neověřeno.
- **Nečitelný souhrn (#439):** řádek, jehož souhrn aplikace nepřečte, se v přepočtu (`.outdated` i `.all`) postaví znovu
  ze svého záznamu (`makeReindex` bere i id z `storedIDs()` bez čitelného souhrnu; `SessionReindex.next()` je po změně
  revize neztratí). Obnova zálohy bere za „už na telefonu“ všechna uložená id, takže takové sezení nepřepíše. Záznam,
  který se nedá dekódovat, se přeskočí; aplikace si ho pamatuje (`UnreadableRow`: id + razítko řádku
  (`updatedAt`; u `FileSessionStore` datum změny souboru záznamu), `SessionReindex.skippedRows`, UserDefaults jen na
  zařízení) a nezkouší ho znovu, dokud se řádek nezmění (#563), takže nečitelný řádek nespouští při každé aktivaci
  přepočet, smazání cache a reload. Seznam je svázaný s verzí a buildem aplikace, která záznam nepřečetla
  (`UnreadableRows`); jiný build ho zahodí a řádky zkusí znovu (#570).
- **Kontrola mezí (#436):** zálohu větší než 64 MiB aplikace nepřečte a rozbalený proud přes 256 MiB zastaví
  (`TransferCompression`). Obojí je volba návrhu: záloha dvou sezón měří 13 MB (tabulka výš), meze jsou 5× a 20× tolik.
  Záloha se rozbaluje jednou, pro náhled, krok se souhlasem i obnovu.

## Hlídání

- `PerfGuardTests`: přeindexování čte souhrny jednou, nový záznam jednou. Přeindexování nezapisuje záznamy, jen souhrny. Jsou to počty, ne časy, takže na rychlosti
  CI nezávisí. K tomu shoda se starým přeindexováním, shoda `isSameDay` s kalendářem a test, že nápovědy pod
  ukazateli nezávisí na radě dne ani na paměti zátěže (kdyby začaly, iPhone by jim je musel zase předávat).
- `PerfGuardTests.restoreSavesASessionBatchWithOneSummaryRead` (#433): dávka čte souhrny jednou a dá souhrny smyčky `save`.
- `RestoreTests` (#433): krokový `SessionRestore` dá souhrny `saveAll`, přerušená obnova se druhou obnovou doplní, soubor přečtený za běhu obnovy se jí předá (#577), uložení uprostřed kroku krok zopakuje, selhané uložení se počítá.
- `ReindexTests` (#439): řádek s nečitelným souhrnem se přepočtem postaví znovu, i po změně revize uprostřed běhu.
- `PerfCacheTests` (V3, V4, V6, V7, V8, viz výše): klíč cache pokrývá vstupy, cache a paměť minulých rán dávají totéž
  co výpočet bez nich, nastavení hodinek z načtených souhrnů nic nečte, pásmo po zápase nezávisí na pořadí.
- `ReindexTests` (T1, T2): přepočet přerušený uprostřed pokračuje a dá stejné souhrny jako přepočet v kuse, i po
  změně nastavení se seznamem zbývajících záznamů; záznam uložený během kroku dá totéž, co uložení mezi kroky; smazaný
  vypadne; nečitelný si nechá souhrn. `PersistenceTests` (iPhone): bajty záznamu ze SwiftData jdou dekódovat mimo hlavní
  vlákno, uložení souhrnu nemění bajty záznamu.
- Časový limit jsem nepřidal: na tomhle počítači kolísá čas mezi běhy o desítky procent a limit bezpečný pro CI by
  nechytil ani dvojnásobné zpomalení.

## Co zůstává (rozhodnutí)

- **V1. Přeindexování blokuje spuštění.** Hotovo 4. 12. (T1): přepočet na pozadí, viz „Přepočet na pozadí“.
- **V2. Každé nové hřiště přeindexuje všechno.** Rozhodnuto 4. 12. (T2): dál se přepočítá vše, ale na pozadí jako V1. Přepočítat jen záznamy na tom hřišti by bylo
  levnější, ale ostatní by si nechaly staré kotvy (MSS, max. tep) — změna chování. Opraveno 2. 12.: už uložené
  hřiště, které aplikace po tréninku najde na mapě znovu, seznam nemění (dřív posunulo `savedAt` a přepočítalo vše
  po každém tréninku na takovém hřišti), a přepínač „Find pitches automatically“ nepřepočítává.
  Od 10. 12. 2026 to platí pro každé nastavení, které analýza nečte (datum příštího zápasu, minuty poločasu, ukládání do Zdraví,
  připomínky, sběr dat z hodinek, zdroj spánku): `AppModel.update` přepočítá záznamy jen když
  `AppSettings.changesAnalysis` řekne, že se změnil vstup analýzy. Nové nastavení se bere jako vstup analýzy, dokud ho někdo
  výslovně nepřidá do seznamu nesouvisejících polí; test hlídá, že souhrn záznamu se jejich změnou nezmění.
- **V3. Dnes počítá semafor 10× a krok úpravy 3× za vykreslení.** Hotovo, viz Následné opravy.
- **V4. Grafy Zotavení na každém vykreslení Trendů.** Hotovo, viz Následné opravy.
- **V5. Záloha do iCloudu čte všechny záznamy na hlavním vlákně.** Hotovo 4. 12., viz „Přepočet na pozadí“.
- **V6. `reload()` dekóduje souhrny dvakrát.** Hotovo, viz Následné opravy.
- **V7. Poslední číslice pásem v grafech Zotavení se mění mezi spuštěními.** Hotovo, viz Následné opravy.
- **V8. Dnes s plánem přípravy počítá snímek plánu 4× za vykreslení, pokaždé s ranními úrovněmi od začátku plánu.**
  Hotovo, viz Následné opravy.
