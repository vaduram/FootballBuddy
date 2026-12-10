# Football Buddy – integrace dalších zařízení (hodinky, senzory, náramky, prsteny)

Rešerše k otázce „kolik práce by stálo podporovat i jiná zařízení než Apple Watch“. Stav k 28. 11. 2026. Nejde o návrh kódu, ale o podklad pro rozhodnutí: co z kterého ekosystému reálně dostaneme, jakou cestou, s jakým zpožděním, za kolik práce a co tomu brání.

Přímé čtení Bluetooth hrudního pásu přes standardní Heart Rate Service (včetně RR) pokrývá jiná zpráva; tady se opakuje jen tam, kde je potřeba pro srovnání.

**Jak číst tento dokument**

- **Jistota** u netriviálních tvrzení: *vysoká* (oficiální dokumentace nebo podmínky výrobce, které jsem otevřel), *střední* (sekundární zdroj, nebo oficiální zdroj, který věc říká jen nepřímo), *nízká* (jeden blog, fórum, vlastní úvaha).
- **Ověřeno** = stojí to ve zdroji, který jsem otevřel (značka [Xn], seznam na konci). **Odvozeno** = můj závěr, ve zdroji přímo není. **Anekdotické** = fórum nebo jediný uživatelský zdroj.
- **Odhady pracnosti jsou vždy odvozené** (moje odhady), předpoklady jsou v kapitole 4.
- Kde jsem zdroj otevřít nemohl, je to výslovně uvedeno (hlavně WHOOP support, část Garmin dokumentace).

---

## Shrnutí pro rychlé čtení

1. **Nejvíc zařízení pokryje import souborů FIT/GPX/TCX.** Garmin, Polar, Suunto, COROS i Strava umí exportovat aktivitu jako soubor s GPS a tepem [F1–F5]. Nepotřebuje to backend, schválení ani smlouvu s výrobcem. GPX import už v AppCore existuje (`GPX.importSession`), jen není napojený na UI. FIT parser existuje oficiálně ve Swiftu (`garmin/fit-swift-sdk`) [F6]. *Jistota: vysoká (formáty), střední (licence FIT SDK, viz 1.2).*
2. **Apple Health je pro cizí hodinky na analýzu zápasu skoro bezcenný.** Garmin do HealthKitu posílá u aktivit jen nejvyšší a nejnižší tep a nikdy GPS trasu [D1]. Polar posílá tep během tréninku, ale trasu v seznamu nemá [D2]. Strava posílá trasu jen u aktivit nahraných v aplikaci Strava [D4]. Výjimkou je Oura (tep po minutách, trasy) [D6]. Na denní data (spánek, klidový tep) Apple Health použitelný je, HRV ale cizí výrobci do HealthKitu nezapisují (Oura, Garmin, Polar ji v seznamu nemají, Google Health ji podle zpráv vynechává [D1, D2, D6, D7]). *Jistota: vysoká.*
3. **Strava API pro Football Buddy nepoužívat.** Od 1. 6. 2026 smí aplikace držet data ze Stravy nejvýš 7 dní a nesmí je kombinovat s jinými daty uživatele; aplikace pro hobby úroveň mají povinné předplatné Stravy [C12, C13]. Trvalá knihovna záznamů tomu odporuje. Soubor, který si uživatel ručně exportuje ze Stravy, je jiná věc (soubor je jeho). *Jistota: vysoká pro znění podmínek, výklad je můj.*
4. **Garmin v říjnu 2026 znovu otevřel Connect Developer Program**: tier Personal (zdarma, jen vlastní data, „not intended for commercial applications serving multiple end users“), Starter (data přes push, tedy nutný server) a Enterprise (placený) [C1, C2, C3]. Pro aplikaci s více uživateli to znamená backend. *Jistota: vysoká pro tiery, střední pro ceny (jen DC Rainmaker).*
5. **Polar BLE SDK je nejlepší cesta k živým i offline datům z Polar senzorů**: H10 (tep + RR 1 Hz, EKG 130 Hz, akcelerometr), Verity Sense a OH1 (tep, PPI, akcelerometr; Verity Sense umí offline záznam do paměti) [L3–L6]. Licence povoluje komerční použití zdarma [L2]. **watchOS SDK oficiálně nepodporuje** [L1, L12], takže jen iPhone. Verze 9.0.0 z 26. 11. 2026 vyžaduje Xcode 27, který na CI runnerech zatím není; použít 8.x [L11]. *Jistota: vysoká.*
6. **Polar Loop (2025) je pro data o zotavení dobrý, pro zápas skoro nic nedá.** Nemá GPS, jeho jediné BLE spojení je vyhrazené aplikaci Polar Flow (žádný broadcast tepu) [L13]. Data jdou ven přes Polar Flow → Apple Health (spánek, kroky, energie, tep během tréninku, ne HRV) [D2] nebo přes Polar AccessLink (Nightly Recharge s HRV, spánek, 5min tep) [C5]. *Jistota: střední až vysoká (podpora Loopu v AccessLink jsem přímo neověřil).*
7. **Oura je nejsnazší cloudové API**: OAuth s možností „client-side“ toku bez serveru (token na 30 dní, bez refresh) [C23], data o spánku s průměrnou HRV a HRV vzorky, readiness, tepová řada [C22]. Omezení: 10 uživatelů do schválení, uživatel musí mít aktivní předplatné, osobní tokeny skončily v prosinci 2025, a podmínky zakazují účtovat uživatelům za funkce postavené na datech Oura a držet data déle, než je „strictly necessary“ [C22, C24]. *Jistota: vysoká.*
8. **WHOOP API dá denní zotavení (RMSSD, klidový tep, spánek), ale u tréninku jen souhrn** (strain, průměrný a maximální tep, čas v zónách), žádnou časovou řadu tepu ani GPS [C17, C18]. Sandbox na 10 členů, pak ruční schválení [C16]. *Jistota: vysoká pro API, nízká pro to, co WHOOP zapisuje do Apple Health (stránku podpory jsem otevřít nemohl).*
9. **Samsung Galaxy Watch4 a novější ani Pixel Watch s iPhonem nefungují** [D10, D11]. Bez vlastní aplikace pro Android/Wear OS je nepodpoříme. Fitbit trackery ano: aplikace Google Health (dřív Fitbit) od verze 5.05 (srpen 2026) zapisuje do Apple Health [D8, D9]; staré Fitbit Web API je od 2. 11. 2026 vypnuté [C25]. *Jistota: vysoká.*
10. **Kvalita dat je u cizích zdrojů horší, než se zdá**: Garmin má výchozí „Smart“ záznam (body jen při změně směru, tempa nebo tepu) [F12], zápěstní optický tep ve fotbale ve studii s Fitbit Charge 4 podhodnocoval o 16,5 tepu/min (MAPE 17,5 %, ICC 0,49), zatímco při běhu o 0,1 tepu/min [Q1]. *Jistota: vysoká pro Garmin manuál, střední pro přenos studie na jiná zařízení (jedna studie, jedno zařízení).*

### Souhrnná tabulka

Odhady pracnosti jsou moje (viz kapitola 4), v člověkodnech, bez čekání na schválení výrobců a App Review.

| Zařízení / ekosystém | Co reálně dostaneme | Cesta | Živě / po zápase | Odhad (dny) | Hlavní blokery | Jistota |
|---|---|---|---|---|---|---|
| **Garmin hodinky** | GPS (1 s při „Every Second“, jinak nepravidelně), tep, volitelně RR („Log HRV“), kola | FIT soubor (export z Garmin Connect webu) | po zápase | 4–7 (FIT) + 3–5 (společný import) | ruční export přes web; licence FIT SDK nejasná; Smart záznam | vysoká |
| Garmin přes Apple Health | workout, jen min/max tep, **bez trasy**; spánek, celodenní tep | HealthKit | po synchronizaci (Garmin Connect musí běžet v popředí) | 3–5 (obecný HK import) | pro analýzu zápasu nepoužitelné | vysoká |
| Garmin cloud (Starter) | FIT aktivit, JSON souhrny zdraví (HRV jen neověřeně) | Connect Developer Program, push | po synchronizaci | 8–15 + backend 5–10 | backend povinný, schválení, atribuce „Garmin [model]“, nad 1 000 uživatelů placený Enterprise | střední |
| Garmin živě | podle vlastní Connect IQ aplikace | Connect IQ app + iOS companion SDK | živě i po | 20–40 | nový jazyk (Monkey C), Health SDK je jen pro enterprise s licenčním poplatkem | střední |
| **Polar hodinky** (Vantage, Grit X2, Pacer, Ignite 3) | GPS + tep (FIT/TCX/GPX), přes AccessLink i Nightly Recharge | FIT soubor (Flow web) nebo AccessLink | po zápase | soubor: jako Garmin; AccessLink 4–7 + backend | AccessLink potřebuje client secret (server), data jen 30 dní zpětně od registrace | vysoká |
| Polar přes Apple Health | workout, tep během tréninku, spánek; trasa ani HRV v seznamu nejsou | HealthKit | po synchronizaci | 3–5 (obecný HK import) | bez trasy nelze heatmapa ani sprinty | vysoká |
| **Polar H10 / Verity Sense / OH1** | H10: tep + RR 1 Hz, EKG 130 Hz, ACC; Verity/OH1: tep, PPI, ACC (Verity i gyro, mag, offline záznam) | Polar BLE SDK na iPhonu | živě (telefon poblíž) nebo offline záznam stažený po zápase | 3–5 nad standardní HRS; offline záznam +5–8 | **ne watchOS**; telefon zůstává v šatně; SDK 9.0 chce Xcode 27 | vysoká |
| **Polar Loop** | spánek, Nightly Recharge (HRV), 24/7 tep (5 min), tep při tréninku; bez GPS | Polar Flow → Apple Health nebo AccessLink | denně, po synchronizaci | HK: 1–2; AccessLink 4–7 + backend | jediné BLE spojení drží Flow, SDK prakticky nepoužitelné | střední |
| **Suunto** | GPS + tep (FIT, GPX) | FIT soubor z aplikace (i na iPhonu) | po zápase | jako FIT import | Cloud API jen pro firmy; Apple Health bez GPS (anekdotické) | vysoká (soubor), nízká (HK) |
| **COROS** | GPS + tep (FIT, TCX, GPX, KML) | soubor z aplikace | po zápase | jako FIT import | Partner API jen pro „established platform“ | vysoká |
| **Strava** (agregátor) | soubor: originál (často FIT), GPX s tepem, TCX | ruční export na webu | po zápase | 0 navíc (stejný import) | **API nevhodné**: 7denní cache, zákaz kombinace dat, předplatné | vysoká |
| **Samsung Galaxy Watch4+, Pixel Watch** | nic (s iPhonem nespárujete) | – | – | mimo rozsah (Android app) | Wear OS nepodporuje iOS | vysoká |
| **Fitbit / Google Health** | workouty, spánek, „vitals“, kroky; HRV ne (sekundární zdroj) | HealthKit (Google Health ≥ 5.05) | po synchronizaci | 3–5 (obecný HK import) | rozlišení tepu a trasy nezdokumentované; Fitbit Web API vypnuté | střední |
| **WHOOP** | zotavení (RMSSD, klidový tep, SpO2, teplota kůže), spánek, souhrn tréninku (strain, průměr/max tep, zóny) | WHOOP API v2 | denně / po tréninku | 3–5 + případně backend | 10 členů do schválení; bez časové řady tepu a GPS | vysoká (API) |
| **Oura** | readiness, spánek (průměrná HRV, HRV vzorky, nejnižší tep), tepová řada, workouty; do Apple Health tep po 1 min, spánek, trasy | Oura API v2 nebo HealthKit | denně (spánek až po otevření aplikace Oura) | API 3–5 (na zařízení); HK 1–2 | předplatné Oura; zákaz účtovat za funkce z dat Oura; 10 uživatelů do schválení | vysoká |
| **Most „Health Sync“** (appyhapps) | aktivity z Garmin/Polar/Suunto/COROS/Oura/Strava/Google Health do Apple Health včetně GPS (podle výrobce aplikace) | cizí aplikace → HealthKit → náš HK import | zpoždění „několikrát za hodinu“ | 0 navíc | závislost na cizí placené aplikaci (3,99 USD) | střední |

---

## 1. Import záznamů z jiných hodinek

### 1.1 Přes Apple Health (HealthKit)

**Technika (ověřeno, Apple dokumentace).** Aplikace smí číst trasu libovolného workoutu v HealthKitu. Trasa (`HKWorkoutRoute`) se k workoutu může přidat až později a jiné aplikace ji mohou přepisovat, proto Apple doporučuje `HKAnchoredObjectQuery` a pak `HKWorkoutRouteQuery`, které vrací polohy po dávkách [A2, A3]. Aplikace **nemůže zjistit, zda jí uživatel odepřel čtení**: odepřená data vypadají, jako by neexistovala [A4]. Na změny od jiných aplikací lze reagovat přes `HKObserverQuery` [A5]. *Jistota: vysoká.*

**Co jednotliví výrobci zapisují:**

| Zdroj | Workout | Tep | GPS trasa | Denní data | Zpoždění | Zdroj / jistota |
|---|---|---|---|---|---|---|
| **Garmin Connect** | ano („activities uploaded to Garmin Connect“) | celodenní tep ano, **u aktivit jen „high/low HR values“** (Apple pak ukáže „Chart Unavailable“) | **„Any associated GPS track will NOT be written to Apple Health“** | spánek, kroky, energie, váha, voda, patra; HRV, klidový tep, Body Battery v seznamu nejsou | po každé synchronizaci hodinek, ale jen když je Garmin Connect **v popředí**; při zapnutí doplní 2 týdny zpět | [D1], vysoká |
| **Polar Flow** | ano (typ, délka, vzdálenost, čas, energie, průměrný tep) | „heart rate during workouts“, celodenní tep se nesynchronizuje | v seznamu není (na Androidu přes Health Connect trasa je) | spánek (délka, usnutí, probuzení), kroky, energie, váha; HRV ani Nightly Recharge v seznamu nejsou | „all new data“, interval neuveden; „Sync now“ znovu pošle 2 týdny | [D2], vysoká (seznam), střední (trasa chybí jen „mlčky“) |
| **COROS** | v seznamu typů výslovně není | „Heart Rate“ | v seznamu není | spánek, kroky, vzdálenosti | neuvedeno | [D3], střední (stránka vyjmenovává jen typy dat; jiné zdroje tvrdí, že workouty jdou, neověřeno) |
| **Suunto** | podle uživatelů ano | podle uživatelů ano | podle uživatelů ne („routes don't sync even when checked“) | neověřeno | neověřeno | [D5], **anekdotické** (oficiální stránku jsem nenašel) |
| **Strava** | ano | v textu podpory není zmíněn | jen u aktivit nahraných ve Stravě; „route information from activities recorded with an app from another company … will not sync“ | – | automaticky | [D4], vysoká |
| **Oura** | ano (ruční, „Activity Heart Rate“, automaticky detekované) | **„Heart Rate: in one-minute intervals“** | „Workout Routes“ ano | spánek vč. fází, dech, kroky; HRV v seznamu není | po dokončení aktivity | [D6], vysoká (aktualizace 14. 10. 2026) |
| **Google Health (Fitbit)** | „exercise records“ | „vitals“ (rozlišení neuvedeno) | neuvedeno | spánek, kroky; HRV podle novinářů ne | neuvedeno | [D7–D9], střední (oficiální seznam typů jsem nenašel; verze 5.05 ze srpna 2026) |
| **WHOOP** | podle výsledku vyhledávání workouty, tep jen během aktivit, klidový tep, spánek; HRV ne | | | | | **neověřeno**: support.whoop.com mi vrátil jen JavaScript / 401 |
| **Samsung Galaxy Watch4+** | – | – | – | – | – | s iPhonem nefunguje: „These watches rely on Google Play services which is not supported on iOS“ [D10], vysoká |

**Závěr pro Football Buddy (odvozeno):**

- Pro **analýzu zápasu** (vzdálenost, sprinty, heatmapa) z HealthKitu použitelné prakticky jen Oura (a to hlavně tep, ne pohyb po hřišti) a data, která tam dostane most typu Health Sync. Garmin a Polar posílají bez trasy, Garmin navíc bez průběhu tepu. *Jistota: vysoká.*
- Pro **připravenost** (klidový tep, spánek) je HealthKit levná cesta pro Garmin, Polar, COROS, Oura, Google Health. HRV od cizích výrobců v HealthKitu nebude. *Jistota: vysoká pro výčet, střední pro COROS.*
- `HealthReader` jen načte vzorky s názvem a typem zdroje (`isAppleWatch` = `productType` začíná na „Watch“); zdroj vybírá `HealthSourceSelector` (AppCore). **Spánek:** jedna noc na den od jednoho zdroje. Je to zdroj zvolený v Nastavení (Zdroje dat ze Zdraví), když tu noc má, jinak zdroj s nejdelším hlavním spánkem; Apple Watch vyhrají, když je rozdíl do 10 min (`tieMargin`). Fáze spánku bere výběr ze zařízení, které je měří (Z10), a to může být jiné než zdroj noci. **Klidový tep:** jedna hodnota na den, poslední vzorek jednoho zdroje: zvolený zdroj, jinak Apple Watch, jinak zdroj s nejvíc dny. Zdroje se nikdy nesčítají. *Ověřeno v kódu (`HealthSources.swift`).*

**Most přes cizí aplikaci (ověřeno jen z App Store popisu).** Aplikace *Health Sync by appyhapps* synchronizuje z Garmin Connect, Polar Flow, Suunto, COROS, Oura, Stravy a Google Health do Apple Health a uvádí „Activity GPS data is synced to Apple Health when the phone screen is unlocked“; běží „a few times per hour“, doživotní licence 3,99 USD, z Polar Flow neumí historii [D13]. Kvalitu (rozlišení tepu, přesnost trasy) jsem neověřil. *Jistota: střední (tvrzení výrobce aplikace).* HealthFit podle svého popisu FIT do Apple Health neimportuje, jen exportuje [D14].

### 1.2 Přes soubory (FIT, GPX, TCX)

**Kdo co exportuje (ověřeno, oficiální stránky výrobců):**

| Zdroj | Formáty | Kde | Poznámka | Zdroj |
|---|---|---|---|---|
| Garmin Connect | originál (typicky .fit), TCX, GPX, CSV kol | web (Activities → ozubené kolo) | hromadný export celého účtu jako FIT v ZIPu, odkaz do 48 h, až 30 dní; mobilní export stránka nezmiňuje | [F1] |
| Polar Flow | TCX, CSV, FIT, GPX | web (Diary → Export) | trasa jen v GPX a FIT; tep v TCX, CSV, FIT | [F2] |
| Suunto app | FIT, GPX (trénink), GPX (trasa) | přímo v aplikaci, i na iOS | „FIT … the preferred export format“; bez GPS jen FIT | [F3] |
| COROS app | GPX, TCX, FIT, KML | přímo v aplikaci; hromadně FIT/TCX z Training Hubu | COROS radí GPX, „if heart rate is not included or important“, tedy GPX od COROS tep možná nemá (odvozeno) | [F4] |
| Strava | originál (často FIT), GPX (s tepem), TCX (`/export_tcx`) | jen web | export „only available on the Strava website“ | [F5] |

*Jistota: vysoká.* Pro uživatele na iPhonu to znamená: u Suunto a COROS „Sdílet → Football Buddy“ přímo z aplikace; u Garminu, Polaru a Stravy přes web (případně v Safari na telefonu) a pak „Otevřít v…“. *Odvozeno.*

**Formáty:**

- **GPX** nese polohu a čas; tep přes Garmin TrackPointExtension (`gpxtpx:hr`, plus `cad`, `speed`, `atemp`) [F10]. Nenese přesnost polohy, takže `horizontalAccuracy` zůstane `nil` (model to už umí). V AppCore už je `GPX.export` i `GPX.importSession` (každý segment = aktivní interval), jen bez UI. *Ověřeno v kódu.*
- **TCX** má `Trackpoint` s `Time`, `Position`, `HeartRateBpm` a kola (`Lap`) [F11]. Jednoduché XML, stejný přístup jako GPX. *Vysoká.*
- **FIT** je binární, nejbohatší: zprávy `record` (poloha, tep, rychlost), `lap`, `session`, `event` (start/stop časovače), a `hrv` s RR intervaly v sekundách (pole `time`, škála 1000) [F6, ověřeno ve zdrojovém kódu SDK]. Na Garminu se RR do aktivity zapisují jen při zapnutém „Log HRV“ [F12].

**Import v aplikaci (kontrola kódu 2. 12. 2026):**

- **Čas bez pásma.** GPX i TCX mají čas jako `xsd:dateTime`, kde pásmo může chybět [F11, F13]; schéma GPX 1.1 říká,
  že je to UTC [F13]. Takový soubor aplikace dřív odmítla („no GPS track“), teď ho čte jako UTC (u TCX to schéma
  neříká, UTC je volba aplikace). *Ověřeno ve schématech.*
- **Neplatná poloha.** Bod mimo zeměkouli (NaN, šířka nad 90°) přijde o polohu a nechá si tep, teď i ve FIT
  (semikruhy pojmou ±180°, rozbitá šířka se do pole vejde).
- **Duplicita.** Soubor se odmítne, když v aplikaci už je trénink, který začal do minuty (stejný soubor znovu),
  nebo se s ním časově překrývá aspoň z poloviny **importovaného souboru** (stejný zápas z druhých hodinek; dřív se
  naimportoval a zápas i zátěž se započítaly dvakrát). Polovina je volba aplikace; do 4. 12. 2026 se měřila
  polovina kratšího z obou (viz I3 níže). Trénink v aplikaci zná jen aktivní čas, takže jeho konec je počítaný bez
  pauzy (o poločas dřív).
- **Duplicita v opačném pořadí (kontrola 2. 12. 2026).** Když hráč zápas z druhých hodinek naimportuje dřív, než
  dorazí přenos z Apple Watch, příjem z hodinek překryv nehlídal: zápas byl v aplikaci dvakrát a zátěž se počítala
  dvakrát. Teď záznam z hodinek zaujme místo importu (`ActivityFile.importRepeated`), když pokryje aspoň polovinu
  importovaného tréninku. Proč hodinky: mají poločasy, značky, hřiště poznané při startu a námahu z hodinek, import
  jen trasu a tep. Co hráč u importu zadal (námaha, poznámky, pití, teplota, vybrané hřiště, směr útoku, u zápasu
  soupeř, skóre a deník), přejde na záznam z hodinek tam, kde hodinky nic nemají; název ne (u souboru nejde poznat,
  jestli ho psal hráč, nebo exportér). Aplikace to oznámí hláškou. Import pozná tak, že nemá údaje o zařízení
  (`capabilities`) ani záznam fitness testu; hodinky jedno z toho posílají vždy (odvozeno z kódu, jistota vysoká).
  Rozcvička z hodinek uvnitř dlouhého importovaného zápasu import nenahradí (pokryje méně než polovinu), zůstanou
  oba. Dva záznamy z hodinek se nespojí nikdy: hodinky nahrávají jeden trénink naráz.
- **Otevřené rozhodnutí I2: import, když potom dorazí stejný zápas z hodinek.** **Možnosti:** (1) záznam z hodinek
  import nahradí a převezme hráčovy údaje · (2) zeptat se hráče („nechat záznam z hodinek / nechat oba“) ·
  (3) nechat import a záznam z hodinek zahodit. **Doporučení:** (1); obrácené pořadí se už chová stejně (import se
  odmítne, když záznam z hodinek existuje) a hodinky mají víc dat. Ztratí se jen trasa a tep z druhých hodinek
  (např. tep z hrudního pásu Garminu, který může být přesnější). Jistota střední, že hráčům druhý záznam nechybí.
  **Dnes:** (1).
- **Rozhodnuto 4. 12. 2026 (I3, ROZHODNUTI.md Z19): krátký záznam z hodinek uvnitř dlouhého importu import
  neblokuje.** Překryv se měří vůči polovině importovaného souboru (`ActivityFile.existing`), ne vůči kratšímu z obou.
  Rozcvička z Apple Watch (20 min) uvnitř zápasu z druhých hodinek (120 min) tak zápas nezablokuje a v aplikaci zůstanou
  oba záznamy. Přijatá cena: rozcvička se započítá dvakrát a zápas z Apple Watch uvnitř importu delšího než dvojnásobek
  (zapomenutý stop) projde dvakrát. Úsudek, ne zdroj: ztráta celého zápasu je horší. Zjištěno při kontrole #355.
- **Bez GPS** (jen tep, hala) soubor dál odmítá s hláškou „no GPS track“; **bez tepu** se naimportuje.
- **Rozhodnuto 4. 12. 2026 (I1, ROZHODNUTI.md Z15): pauza uvnitř jednoho segmentu se dělí.** Mezera bez bodů delší
  než 2 min (`ActivityFile.pauseGap` = 120 s, volba aplikace) rozdělí `<trkseg>` GPX i `<Track>` TCX na dva aktivní
  intervaly, takže poločas, který je v souboru jen mezerou v časech bodů, se nepočítá jako hraný čas (dřív 90 + 15 min,
  minuty i zátěž asi o 17 % výš). Mezera přesně 2 min interval nedělí. U TCX se počítají i body bez polohy (jen tep):
  zařízení dál nahrávalo. FIT zná pauzy z událostí časovače; bez nich se body dělí po stejné mezeře (kontrola #435, 10. 12. 2026). Že Garmin Connect a Strava dávají celý zápas
  do jednoho segmentu, je odvozené; Garmin „Smart recording“ zapisuje body nepravidelně, ale minutové mezery při hře
  čekám jen výjimečně. **Jistota nízká: ověřit na 2–3 skutečných exportech z Garmin Connect a Stravy**; kdyby dělení
  trhalo i hru, upravit konstantu.
- **Vstupní kontroly importu (kontrola #434, #435, 10. 12. 2026).** GPX a TCX berou tep jen v rozsahu, který počítá
  analýza (`HeartRateProfile.validBpm`, 25–250; mez je volba aplikace); jinak ho zahodí a bod zůstane bez tepu.
  FIT: kontroluje se CRC hlavičky a souboru (nenulové a různé = soubor se odmítne; nulové = nezapsané, volba aplikace
  kvůli zařízením, která CRC nepíšou; neověřeno na skutečných souborech), body s časem pod 0x10000000 (čas zařízení
  od zapnutí, ne od epochy 1989, [Garmin FIT SDK, Date and Time](https://developer.garmin.com/fit/articles/cookbook/datetime.html))
  a komprimované časy před první plnou značkou se ignorují a záznam delší než 24 h se odmítne (24 h je volba
  aplikace, ne zdroj). Nic z toho nemění analýzu uložených záznamů, verze analýzy se nezvedá.
- **Importované zápasy a karta hráče (rozhodnuto 4. 12. 2026, ROZHODNUTI.md O9).** Záznam z GPX, TCX nebo FIT nese
  `SessionRecord.importedFrom` (formát souboru; hodinky ho nikdy nenastaví, starší záznamy ho nemají). Takový zápas se
  nepočítá do karty hráče, čísel na 90 minut, trendů ani srovnání v soutěži, v součtech sezóny zůstává
  (`SeasonCalculator.exclusion`). Obrazovka Sezóna to napíše. Záznamy naimportované před touto změnou značku nemají a
  počítají se dál (mimo vývojové buildy žádné nejsou).

**Parsery pro Swift:**

| Knihovna | Licence | Stav | Poznámka |
|---|---|---|---|
| **garmin/fit-swift-sdk** (oficiální) | *FIT Protocol License Agreement* (vlastní licence Garminu, ne open-source) | verze 21.222.0 z 17. 11. 2026; Swift tools 6.0, iOS 14 / macOS 12; závislost jen `swift-collections`; dekódování i kódování | zdrojáky importují jen `Foundation`, takže by měly jít přeložit i na Windows/Linuxu (**odvozeno, nezkoušeno**) [F6, F7] |
| **roznet/FitFileParser** | MIT (podle GitHubu) | poslední push 21. 9. 2026; postavené na C kódu z oficiálního FIT SDK, generované z `Profile.xlsx` | MIT pokrývá obal; zabalený kód z FIT SDK může spadat i pod licenci Garminu (**odvozeno**) [F8] |
| oficiální FIT SDK v C, C++, C#, Java, JS, Objective-C, Python, Swift | FIT licence | | [F9] |

**Licence FIT SDK (ověřeno, text licence).** Licence je bezúplatná, ale „for Licensee's internal business purposes, including to use the FIT protocol in any software created by Licensee“; zakazuje mimo jiné „distribute, publish … the Licensed Technology … to any third party“ a odchylky od protokolu; odpovědnost Garminu je omezena na 100 USD [F7]. Vložit FIT parser do aplikace v App Store je běžná praxe (**odvozeno, neověřeno**), ale text licence to výslovně neříká. Dvě praktická doporučení (odvozená): (1) brát SDK jako SPM závislost, **ne kopírovat jeho zdrojáky do veřejného repa** (repo je zatím veřejné, to by mohlo být „publish“); (2) před vydáním si výklad potvrdit u Garminu. *Jistota výkladu: nízká až střední.*

### 1.3 Přes cloudová API výrobců

**Garmin Connect Developer Program (ověřeno, oficiální stránky; ceny jen sekundárně).**

- Od 21. 10. 2026 tři tiery [C1, C3]:
  - **Personal**: Activity (JSON i .FIT), Health, Women's Health; jen pull; vlastní API klíč z Garmin Connect webu. FAQ: „intended for individual Garmin users who want programmatic access to their own data. It is not intended for commercial applications serving multiple end users.“ Tokeny platí 24 h, klíče 30 dní až 1 rok [C2]. Pro Martina osobně použitelné (např. skript na vlastní data), pro aplikaci s více hráči ne.
  - **Starter**: navíc Training a Courses API; **jen push** (Garmin posílá data na náš server), historie „Not included“, kapacita „Limited“ [C1]. Podle DC Rainmakera zdarma do 1 000 uživatelů a schválení „virtually instant“ [C3]. *Střední (sekundární zdroj).*
  - **Enterprise**: push i ping/pull, historie 1 měsíc+, podpora; podle DC Rainmakera vstupní poplatek 1 000 USD započtený do měsíční platby za aktivního uživatele, splatnost od 1. 4. 2027 [C3]. *Střední.*
- Program byl od března 2026 zavřený kvůli záplavě žádostí (DC Rainmaker) [C3].
- Data: overview stránka uvádí jen kategorie (Activity JSON & .FIT, Health JSON). Konkrétní typy (HRV summary, Body Battery, spánek) jsem na oficiální stránce neověřil; komentáře pod článkem DC Rainmakera tvrdí, že HRV, spánek a Body Battery přes Personal klíč chodí, „training status“ a „readiness“ ne. *Nízká (anekdotické).* DC Rainmaker uvádí, že Garmin z FIT souborů v API odstraňuje některá „proprietární“ data [C3]. *Střední.*
- Podmínky (PDF smlouvy, text jsem vytáhl jen částečně; tahle verze obsahuje i čínskou přílohu o přeshraničním přenosu, takže může jít o regionální variantu): licence „solely for internal business purposes“ (čl. 4.1), každé zobrazení dat musí mít atribuci podle Garmin API Brand Guidelines (čl. 6.4), a při práci s AI nutné „AI Transparency Statement“ se souhlasem uživatele (čl. 15.10) [C4]. *Střední.*

**Polar AccessLink (ověřeno, dokumentace a licence).**

- „Any registered Polar Flow user can create API client“; OAuth2; přístupové tokeny „will not expire unless explicitly revoked“; token endpoint chce client ID a secret [C5].
- Data v3: tréninky (souhrn, tepové zóny, vzorky s `recording-rate`, trasa) a stažení **FIT, TCX, GPX**; 24/7 tep „in 5 minute intervals“; spánek (fáze, hypnogram, tepové vzorky); **Nightly Recharge** (`heart_rate_variability_avg`, `beat_to_beat_avg`, `breathing_rate_avg`, ANS charge, vzorky HRV); cardio load; SleepWise; Elixir biosensing (teplota, EKG test, SpO2) [C5].
- Omezení: tréninky jen pokud byly nahrány do Flow v posledních 30 dnech **a až po registraci uživatele** u našeho klienta; jeden webhook na klienta; limity 500 + 20 × uživatelé za 15 min a 5000 + 100 × uživatelé za 24 h [C5].
- Nové **AccessLink v4** má tréninkové relace včetně RR vzorků (`trainingsessionRRSample`) a PPI endpoint; tokeny 12 h s refresh; limity 3 000 / 15 min a 100 000 / 24 h na klienta [C6]. Stav (beta/GA) stránka neuvádí. *Střední.*
- Licence (aktualizace 22. 8. 2025): zdarma „at the moment“ (čl. 6); povinně „credit Polar Ecosystem as the source of Data“ (3.1.5); zákaz služby „similar to or competing with Polar Ecosystem“ (2.2); na žádost uživatele zrušit token a smazat (3.3); jméno a logo Polaru ne pro marketing bez souhlasu (7.4) [C7]. *Vysoká.*

**Suunto (ověřeno, FAQ API Zone).** Partner program jen pro firmy a organizace: „we do not provide this for personal use“. Data: tréninky jako FIT (GPS, tep, kola), denní kroky a kalorie; spánek „not supported yet“. Odpověď do dvou týdnů [C8]. *Vysoká.*

**COROS (ověřeno, podpora COROS).** Partner API pro „established platform with demonstrated user base“ a registrovanou firmu; nabízí OAuth pro více uživatelů, push tréninků do ~5 min, stažení FIT, denní data, 1 000 volání/min; výpis tréninků max. 30 dní na dotaz a 3 měsíce zpět [C9, C10]. Pro menší vývojáře COROS odkazuje na „Build on COROS MCP“ (samoobslužné, ale určené pro AI nástroje, ne pro běžnou aplikaci; **odvozeno**). *Vysoká.*

**Strava (ověřeno, API Agreement a API Policy platné od 1. 6. 2026).**

- Limity: nová aplikace začíná na 1 sportovci („Single Player Mode“), po upgradu 10, nad 10 povinná kontrola; výchozí 200 požadavků / 15 min a 2 000 / den (čtení 100 / 1 000) [C11].
- Policy čl. 3.3: „Standard Tier“ (do 10, resp. do 9 999 uživatelů) „subject to subscription requirements … including a requirement that the developer or specified end users maintain an active Strava subscription“ [C13].
- Policy čl. 6.2: „You may not retain Strava Data in your cache for longer than seven (7) days.“ Čl. 5.4: „You may not combine Strava Data with other customer data for these or any other purposes.“ Čl. 5.8: zákaz účtovat uživatelům za přístup k funkcím ze Stravy. Agreement: data uživatele smí vidět jen on, zákaz aplikací, které „compete with or replicate Strava functionality“ [C12, C13].
- Token exchange vyžaduje `client_secret`, PKCE dokumentace nezmiňuje [C14].
- **Závěr (odvozeno):** importovat aktivity ze Stravy do trvalé knihovny Football Buddy a počítat z nich trendy je s Policy v rozporu. Neintegrovat. *Jistota: vysoká pro text, výklad střední.*

**Fitbit / Google (ověřeno, Google dokumentace).** „As of November 2, 2026, the legacy Fitbit Web API and Fitbit OAuth endpoints have been turned off“; náhradou je Google Health API (Google OAuth 2.0, nové scopes) [C25, C26]. Na stejné stránce je i starší text se 30. 9. 2026, takže přesné datum se v dokumentaci liší. Pro iOS aplikaci je levnější cesta přes Apple Health (Google Health ≥ 5.05). *Vysoká.*

---

## 2. Živá data z vybavení výrobců

### 2.1 Polar BLE SDK

**Ověřeno (GitHub repozitář, dokumentace produktů, licence):**

- Podporovaná zařízení: Polar 360 / Polar Loop, H10, H9, Verity Sense, OH1, Ignite 3, Vantage V3 / M3, Grit X2 Pro / Grit X2, Street X, Pacer / Pacer Pro [L1].
- Co který produkt dává:

| Zařízení | Online stream | Offline / export | Zdroj |
|---|---|---|---|
| **H10** (hrudní pás) | tep + **RR v ms, 1 Hz**; **EKG 130 Hz** (µV); ACC 25–200 Hz, ±2/4/8 G | interní záznam tepu (1 s), jeden záznam najednou | [L4] |
| **Verity Sense** (paže, optický) | tep, PPG, **PPI**, ACC 52 Hz, gyro 52 Hz, magnetometr | **offline záznam** stejných dat do paměti zařízení | [L5] |
| **OH1** (starší optický) | tep, PPG, PPI, ACC 50 Hz | – | [L6] |
| **Hodinky Vantage V3 / Grit X2 / Street X** | tep, ACC, PPG, PPI, gyro, mag, tlak, teplota kůže | export spánku, kroků, Nightly Recharge, 24/7 tepu a PPI | [L7] |
| Ignite 3, Pacer / Pacer Pro | tep, PPI, ACC 50 Hz | – | [L8, L9] |
| **Polar 360 / Loop** | tep, ACC 50 Hz, PPI, teplota kůže, PPG 22 Hz | spánek, tréninky, aktivita, 24/7 tep (5min průměry, při vysoké aktivitě 60 vzorků/min), 24/7 PPI, Nightly Recharge | [L3] |

- **Omezení, která pro fotbal rozhodují:**
  - Verity Sense a OH1: při zapnutém PPI se tep aktualizuje jen každých 5 s a první dávka přijde asi za 25 s; u Verity „if movement is detected, the heart rate is fixed to the last reliable value“; spuštění PPI zruší probíhající trénink [L5, L6].
  - Hodinky Polar: streamovat jde jen po speciálním spárování (Flow vypnout, v hodinkách „SDK → Share“) a jen z obrazovky výběru sportu; zahájením tréninku se PPI stream zastaví [L10]. Pro záznam zápasu nepoužitelné (**odvozeno**).
  - Polar 360 / Loop: „designed to be used with 1 peer device only“ [L3]; produktová stránka Loopu: jediné BLE spojení drží Flow, broadcast tepu není [L13]. Spotřebitelský Loop spárovaný s Polar Flow tedy naše aplikace přes SDK nejspíš neuvidí (**odvozeno, střední**).
- **Platformy:** iOS (README: iOS 14+, Swift 5.5+, SPM; RxSwift od 8.x není nutný, SDK používá async/await). **watchOS:** v manifestu je, ale „not fully supported; see issue #479“; issue z roku 2024 je stále otevřené [L1, L12]. Release **9.0.0 (26. 11. 2026)**: konec CocoaPods, minimum iOS 15 a „removed the support for pre-Xcode 27 versions“ [L11]. CI projektu má Xcode 26.6, takže do příchodu Xcode 27 na runnery zůstat na 8.x (**odvozeno**).
- **Licence:** „You are allowed to use the SDK for the development of software for your private as well as for commercial use“; zdarma (čl. 6); povinné copyright označení v produktu (4.3); jméno Polar ne jako ochranná známka ani v marketingu bez souhlasu (4.4); odpovědnost Polaru max. 50 EUR [L2]. *Vysoká.*

**Co to znamená pro Football Buddy (odvozeno):** telefon zůstává v šatně, takže živý stream na iPhone během zápasu nedává smysl. Smysl má (a) **offline záznam Verity Sense** (paže, bez telefonu) stažený po zápase a sloučený s GPS z Apple Watch, nebo (b) **interní záznam H10** (jen tep, 1 s). RR během zápasu z H10 přes SDK jen živě. Pro hodinky Polar je lepší FIT soubor nebo AccessLink.

### 2.2 Garmin

- **Connect IQ Mobile SDK pro iOS** (zdarma, `garmin/connectiq-companion-app-sdk-ios`, binární xcframework přes SPM, verze dokumentace 1.8.0): umožní iOS aplikaci posílat zprávy **vlastní Connect IQ aplikaci** (Monkey C) na hodinkách. iOS aplikace je samostatná, ale k objevení zařízení a instalaci aplikace potřebuje aplikaci Garmin Connect Mobile (URL scheme nebo universal link) [L15, L16]. Znamená to napsat fotbalovou aplikaci pro Garmin v Monkey C. *Vysoká.*
- **Garmin Health SDK** (Standard a Companion, živé streamy včetně beat-to-beat): „available for enterprise use“, „Evaluation is free, but commercial use requires either a license fee or device minimum order quantity commitment“ [L14]. Pro malou aplikaci nereálné. *Vysoká.*
- Broadcast tepu z hodinek Garmin je standardní HRS (pokrývá jiná zpráva).

### 2.3 Funguje něco z toho na watchOS?

- Polar BLE SDK: ne (oficiálně nepodporováno) [L1, L12]. *Vysoká.*
- Connect IQ Mobile SDK: jen iOS (dokumentace mluví o iOS aplikaci a `CBCentralManager`) [L15]; watchOS nezmiňuje. *Střední.*
- Samsung Health Sensor SDK: jen Galaxy Watch4+ s Wear OS, „does not support other mobile devices, such as smartphones“ [D12]. *Vysoká.*
- Na Apple Watch tedy zůstává jen standardní BLE HRS (jiná zpráva).

---

## 3. Náramky a prsteny pro denní zotavení

| Zařízení | Co měří (podle výrobce) | Jak data opouštějí zařízení | Do HealthKitu | Zdroj / jistota |
|---|---|---|---|---|
| **Polar Loop** (2. gen., 2025) | 24/7 tep (Precision Prime), noční HRV, spánek (fáze, skóre), Nightly Recharge, Daily Alertness, Training Load, automatická detekce tréninku; bez displeje, bez GPS (trasa jen z telefonu při startu ve Flow), bez předplatného, baterie až 8 dní | jen přes Polar Flow (Apple Health, Strava, TrainingPeaks, Google Health); AccessLink (odvozeno: data jsou ve Flow) | spánek (délka, časy), kroky, energie, tep během tréninku; **HRV ani Nightly Recharge ne** | [L13, D2, C5]; střední (podporu Loopu v AccessLink jsem přímo neověřil) |
| **WHOOP** | zotavení (`recovery_score`, `resting_heart_rate`, `hrv_rmssd_milli`, `spo2_percentage`, `skin_temp_celsius`), spánek, cykly, tréninky | WHOOP API v2 (OAuth 2.0, webhooky) | neověřeno (stránka podpory nedostupná) | [C15–C21]; vysoká pro API |
| **Oura** | readiness, spánek (`average_hrv`, `lowest_heart_rate`, vzorky `hrv` a `heart_rate` s intervalem), denní aktivita, stres, resilience, SpO2, VO2max, workouty, tepová řada | Oura API v2 (jen OAuth, webhooky ~30 s po synchronizaci; spánek se synchronizuje až po otevření aplikace Oura) | tep po 1 min, spánek s fázemi, workouty, trasy, dech; HRV v seznamu není | [C22, D6]; vysoká |
| **Garmin** (denní data) | HRV status, spánek, Body Battery, stres (v Garmin Connect) | Garmin Connect Developer Program (Health API) | spánek, celodenní tep; HRV, klidový tep a Body Battery v seznamu nejsou | [D1, C1]; vysoká pro HK, nízká pro obsah Health API |

**WHOOP API – detail (ověřeno).** Sandbox „up to 10 WHOOP members“, vyšší tier po ruční žádosti; od tieru Build je potřeba mít připojeno aspoň 50 % limitu současného tieru [C16]. Limity 100 požadavků/min a 10 000/den [C19]. Trénink: `strain`, `average_heart_rate`, `max_heart_rate`, `kilojoule`, `distance_meter`, `zone_durations` (zóny 0–5 v ms); časovou řadu tepu ani GPS stránka neuvádí [C18]. Refresh token jen se scope `offline`, každý refresh zneplatní předchozí tokeny [C20]; PKCE dokumentace nezmiňuje. Podmínky (účinné od 6. 10. 2026): API „currently provided at no charge“; zákaz „create permanent copies of WHOOP Data, or keep cached copies longer than permitted by the cache header“, pokud to nepovolí „WHOOP Data owner“ (výklad, zda je vlastníkem uživatel, je nejasný); zákaz použití pro trénink AI modelů [C21]. *Vysoká pro text, nízká pro výklad retence.*

**Oura API v2 – detail (ověřeno, OpenAPI 1.43 a stránka autentizace).**

- „Personal access tokens were deprecated in December 2025 and are no longer available for use.“ „API Applications are limited to 10 users before requiring approval from Oura.“ 403 znamená mimo jiné, že uživateli vypršelo předplatné [C22].
- OAuth: serverový tok vyžaduje `client_secret` (PKCE je „Recommended“, ale secret pořád „Required if not using Basic Authorization“); **„client-side only flow“ nevyžaduje secret, ale nemá refresh token a token vyprší za 30 dní** [C23]. Tedy jde to bez backendu, jen s měsíčním opětovným přihlášením.
- Scope `heartrate` = „Time series heart rate for Gen 3 users“ [C23].
- Podmínky (účinné od 8. 6. 2026): zákaz „charging Users in any manner for access to or use of … services or functionality included in or related to … Oura API“; data „may not be stored or retained beyond the duration strictly necessary“; zákaz posílat data z API do AI modelů (pro LLM jen přes jejich MCP server); zákaz „deriving the … scoring methodologies“ Oura [C24]. *Vysoká pro text.*

**Garmin denní data do HealthKitu:** jen spánek a celodenní tep (plus kroky, energie) [D1]. HRV status a Body Battery jen přes Garmin API (obsah Health API oficiálně neověřen) nebo z FIT souborů z hromadného exportu účtu („Wellness data … exported as original .fit files“ podle výsledku vyhledávání ke stránce [F1], v otevřené části stránky jsem to nenašel). *Střední.*

---

## 4. Odhady pracnosti

### Předpoklady (všechno v této kapitole je odvozené)

- Jeden vývojář, který zná kód Football Buddy. Den = 6–7 hodin čisté práce. Rozptyl ±50 %.
- Logika jde do AppCore s testy (Swift Testing, lokálně na Windows), iOS vrstva zůstává tenká; UI se ověřuje v CI (macOS runner) do příchodu Macu (17.–18. 12. 2026). Čekání na CI není v odhadu.
- Nezahrnuje čekání na schválení výrobců, App Review, právní kontrolu podmínek ani provoz backendu.
- Sjednocení na `SessionRecord`: import vytvoří záznam se zdrojem (nové pole, např. `source`, s migrací schématu na v2), `intervals` z kol/pauz, `locations` s `horizontalAccuracy = nil`, `heartRates`. Poločasy z cizích souborů nebudou, pokud je hráč neoznačil kolem (Lap); jinak je doplní ručně nebo heuristika z pauz.

### Odhady

| # | Položka | Dny | Co obsahuje | Hlavní rizika |
|---|---|---|---|---|
| A | Společný základ importu | 3–5 | `fileImporter` / „Otevřít v…“ / share sheet, UTType pro .fit/.gpx/.tcx, volba trénink/zápas, deduplikace podle času, náhled, pole `source` v záznamu | rozhodnutí o modelu (zdroj, chybějící poločasy) |
| B | GPX napojení | 1–2 | logika existuje (`GPX.importSession`), jen UI a testy na skutečné exporty Garmin/Polar/Suunto/COROS/Strava | rozdíly v rozšířeních (gpxtpx v1 vs. v2, COROS GPX možná bez tepu) |
| C | TCX parser | 1–2 | XML jako GPX, kola → intervaly | Strava TCX jen pro aktivity s GPS |
| D | FIT import | 4–7 | závislost (oficiální SDK nebo FitFileParser), `record` → poloha a tep, `event`/`lap` → intervaly, `session` → sport, volitelně `hrv` → RR pro budoucí připravenost | licence FIT SDK; překlad na Windows (odvozeno: jen Foundation, nejspíš OK); Smart záznam s nepravidelnými body |
| E | HealthKit import cizích workoutů | 3–5 | `HKWorkout` z cizích zdrojů, tep v časovém okně, trasa přes anchored query + `HKWorkoutRouteQuery`, odlišení od vlastních záznamů, UX pro odepřené čtení | u Garminu jen min/max tep a bez trasy (malá hodnota); typy aktivit u cizích zdrojů |
| F | Připravenost z cizích zdrojů v HealthKitu | 1–2 | pravidla výběru zdroje pro spánek a klidový tep (dnes preference Apple Watch) | duplicitní spánek ze dvou zařízení |
| G | Polar BLE SDK, živě na iPhonu | 3–5 | nad rámec standardního HRS z jiné zprávy: H10 EKG/ACC, Verity/OH1 PPI | SDK 9.0 vyžaduje Xcode 27, zůstat na 8.x; jen iOS |
| G2 | Polar offline záznam (Verity Sense, H10) + sloučení s GPS z Apple Watch | +5–8 | spuštění záznamu před zápasem, stažení po něm, synchronizace času, sloučení do `SessionRecord` | posun hodin mezi zařízeními; UX dvou zařízení na hřišti |
| H | Minimální backend pro OAuth a webhooky | 5–10 | výměna kódu za token (secret mimo aplikaci), uložení tokenů, webhook, mazání na žádost uživatele | projekt dnes nemá backend; GDPR, provoz, náklady; veřejné repo = tajemství jen v GitHub Secrets |
| I | Polar AccessLink | 4–7 (+H) | OAuth, registrace uživatele, tréninky (FIT přes D), Nightly Recharge, spánek | data jen 30 dní zpět a až po registraci; jeden webhook |
| J | Oura API v2 | 3–5 na zařízení (client-side tok); 4–6 + H se serverem | OAuth, readiness, spánek s HRV, tepová řada, workouty | přihlášení každých 30 dní; předplatné uživatele; zákaz účtovat; retence |
| K | WHOOP API | 3–5 (+H kvůli secretu) | OAuth s `offline`, recovery, spánek, souhrn tréninku | 10 členů do schválení (a schválení může trvat, jedna zpráva o 64 dnech bez odpovědi je anekdotická) |
| L | Garmin Connect API (Starter) | 8–15 + H | push webhooky, OAuth, Activity FIT (přes D) a Health souhrny, atribuce „Garmin [model]“ | backend povinný; nad 1 000 uživatelů placený Enterprise (sekundární zdroj) |
| M | Strava API | – | nedoporučeno | podmínky (7denní cache, zákaz kombinace, předplatné) |
| N | Connect IQ aplikace pro Garmin + iOS companion | 20–40 | Monkey C aplikace pro záznam zápasu, publikace v Connect IQ Store, zprávy do iOS | nový jazyk a toolchain, testování na mnoha modelech |
| O | Samsung Galaxy Watch / Pixel Watch | mimo rozsah | vyžaduje vlastní Android + Wear OS aplikaci | s iPhonem nefungují |

**Potřebuje to backend?** (odvozeno)

- **Ne:** soubory (A–D), HealthKit (E, F), Polar SDK (G, G2), Oura v client-side toku (J).
- **Prakticky ano:** Polar AccessLink (secret na token endpointu), WHOOP (secret u refresh), Strava (secret), Garmin Starter (push na náš server). Secret v aplikaci lze z binárky vytáhnout, takže pro veřejnou aplikaci to nedoporučuji.

---

## 5. Omezení a rizika

### 5.1 App Store a HealthKit (ověřeno, App Review Guidelines)

- 5.1.3(i): data z HealthKitu a „Motion and Fitness“ se nesmí použít ani předat třetím stranám pro reklamu, marketing nebo „use-based data mining“ kromě zlepšení péče o zdraví nebo výzkumu (a to jen se svolením); aplikace musí uvést, jaká zdravotní data sbírá [A1].
- 5.1.3(ii): nezapisovat do HealthKitu nepravdivá data; „may not store personal health information in iCloud“ [A1]. Pokud bychom importované cizí záznamy zapisovali zpět do HealthKitu jako workouty, je to legitimní jen s pravdivým zdrojem (odvozeno). Zda se zákaz iCloudu týká i lokálních souborů zálohovaných do iCloudu, guideline neříká (otevřená otázka).
- 5.1.2(vi): data z HealthKitu nepoužít pro marketing a reklamu ani třetími stranami [A1].
- 2.5.1: HealthKit jen pro zdraví a fitness a integraci uvést v popisu aplikace [A1].

### 5.2 Podmínky výrobců (ověřeno, výklad odvozený)

| Výrobce | Komerční použití | Uložení dat | Branding | AI | Poplatky |
|---|---|---|---|---|---|
| Polar (SDK) | ano, výslovně | odpovědnost za GDPR na nás | copyright označení; jméno Polar ne v marketingu | – | zdarma |
| Polar (AccessLink) | „proprietary application or services development“, ne konkurence Polaru | informovat uživatele; na žádost smazat | „credit Polar Ecosystem as the source of Data“ | nezmíněno | zdarma „at the moment“ |
| Garmin (Connect API) | „internal business purposes“; Personal tier ne pro více uživatelů | – | povinná atribuce podle Brand Guidelines | AI Transparency Statement | Starter zdarma, Enterprise placený (sekundárně) |
| Garmin (FIT SDK) | „internal business purposes … in any software created by Licensee“ | – | nemazat značky | – | zdarma |
| Strava | ne „compete with or replicate Strava“; nelze účtovat za funkce ze Stravy | **max. 7 dní**, nekombinovat | jen podle Brand Guidelines | podle sekundárních zdrojů zakázáno (v otevřeném textu jsem výslovný zákaz nenašel) | API zdarma, ale hobby tier vyžaduje předplatné Stravy |
| Oura | ne účtovat uživatelům za funkce z dat Oura | „strictly necessary“ | jméno Oura ne v názvu ani logu aplikace | zakázáno přes API | zatím zdarma, vyhrazeno |
| WHOOP | ano, lze účtovat za vlastní funkce | bez trvalých kopií (výjimka jen se svolením vlastníka dat) | WHOOP Design and Brand Guidelines | zakázáno | zdarma |
| Suunto, COROS | jen firmy / zavedené platformy | – | – | – | neuvedeno |

Pokud by Football Buddy někdy bylo placené, Oura a Strava to komplikují nejvíc. Polar a WHOOP placenou vlastní funkcionalitu nad jejich daty připouštějí. *Odvozeno.*

### 5.2a Ochrana osobních údajů (odvozeno)

Jakmile data odcházejí z telefonu na náš server (cloudová API), Football Buddy se stává správcem zdravotních údajů s povinnostmi GDPR (zpracovatelská smlouva s hostingem, mazání na žádost, zabezpečení). Polar, WHOOP i Strava mazání a zabezpečení výslovně vyžadují [C7, C13, C21]. Cesty bez backendu (soubory, HealthKit, Polar SDK, Oura client-side) tohle obcházejí, protože data zůstávají v zařízení.

### 5.3 Kvalita dat

- **Garmin Smart záznam (ověřeno, manuál Forerunner 570):** „The Smart frequency recording option (default) allows for longer activity recordings“, „Every Second … provides more detailed activity recordings“ [F12]. U Smart jsou body jen při změně směru, tempa nebo tepu (formulace z manuálů jiných modelů v souhrnu vyhledávání). Pro sprinty a rychlostní zóny to znamená zkreslení: import by měl detekovat nepravidelný interval a uživateli doporučit „Every Second“ (odvozeno). *Vysoká pro existenci nastavení, střední pro dopad.*
- **Optický tep na zápěstí ve fotbale (ověřeno, abstrakt):** Ceugniez a kol. 2025 (JMIR mHealth uHealth), Fitbit Charge 4 proti Polar H10, 26 účastníků, 77,5 h. Fotbal: bias −16,5 tepu/min, MAPE 17,5 %, ICC 0,49, CCC 0,81; běh: bias 0,1 tepu/min, MAPE 1,2 %, ICC 0,90. Autoři přičítají chyby „sharp and random arm movements“ [Q1]. Jedno zařízení a jedna studie; přenést na Garmin, Polar nebo Apple Watch lze jen jako varování, ne jako číslo. *Střední.* Zóny a zátěž z tepu cizích zápěstních zařízení je proto vhodné označit nižší důvěrou a doporučovat hrudní pás nebo pažní senzor (odvozeno).
- **Rozlišení tepu podle cesty:** Garmin → HealthKit jen min/max u aktivity [D1]; Oura → HealthKit po 1 min [D6]; Polar AccessLink 24/7 po 5 min, tréninkové vzorky s `recording-rate` (v příkladu 5) [C5]; WHOOP API jen souhrn [C18]; Polar H10 přes SDK 1 Hz + RR [L4].
- **GPS:** GPX/TCX nenesou přesnost polohy (`horizontalAccuracy` = nil). Polar AccessLink trasa obsahuje počet satelitů a fix [C5]. HealthKit polohy jsou podle Apple „accurate within 50 meters“ a mohou potřebovat vyhlazení [A2].
- **Synchronizace času** při slučování Apple Watch (GPS) + Polar senzor (tep): hodiny zařízení se mohou lišit; Polar dokumentace u Loopu sama doporučuje po vypnutí znovu nastavit čas [L3]. Odvozeno: zarovnat podle začátku a konce aktivity nebo podle korelace tepu.

---

## 6. Doporučené pořadí integrací

Optimalizuji pro **počet hráčů, které pokryjeme, na den práce**, a pro **žádný backend** (projekt ho nemá a repo je veřejné). Obětuji tím živá data z cizích hodinek a pohodlí automatické synchronizace.

1. **Import souborů: GPX (napojit) → TCX → FIT** (A + B + C + D ≈ 9–16 dní). Pokryje Garmin, Polar, Suunto, COROS i Stravu jednou funkcí, bez schvalování a smluv. Cena: ruční export (u Garminu, Polaru a Stravy přes web). Před vydáním FIT části vyjasnit licenci FIT SDK. *Jistota doporučení: vysoká.*
2. **HealthKit: připravenost z jakéhokoli zdroje** (F ≈ 1–2 dny), pak **obecný import cizích workoutů** (E ≈ 3–5 dní). Pokryje Oura, Google Health/Fitbit, Polar Loop (spánek) a uživatele s mostem typu Health Sync. Garmin z této cesty nedostane trasu ani průběh tepu, takže pro Garmin zůstává hlavní cestou soubor. *Vysoká.*
3. **Polar BLE SDK** (G ≈ 3–5, G2 +5–8), až bude hotová standardní integrace hrudního pásu z druhé zprávy a pokud bude zájem o EKG/ACC z H10 nebo o offline záznam z Verity Sense (paže, bez telefonu na hřišti). *Střední: hodnota závisí na tom, kolik hráčů má Polar senzor.*
4. **Oura API v client-side toku** (J ≈ 3–5) pro HRV a readiness, pokud o Oura uživatelé stojí: jediné cloudové API bez backendu. Hlídat podmínky (neúčtovat za tyto funkce). *Střední.*
5. **Backend + Polar AccessLink / WHOOP** (H + I / K) až když bude důvod mít backend i z jiných příčin. AccessLink je samoobslužný a zdarma, WHOOP má sandbox na 10 členů. *Střední.*
6. **Garmin Connect API (Starter)** jen při větším počtu Garmin uživatelů, kteří nechtějí exportovat soubory. Vyžaduje backend a atribuci. *Střední.*
7. **Nedělat:** Strava API (podmínky), Suunto a COROS API (jen pro firmy/zavedené platformy), Garmin Health SDK (enterprise licence), Samsung/Pixel (bez Androidu nelze), Connect IQ aplikace (20–40 dní, jen pokud by Garmin uživatelé byli hlavní cílovka).

---

## 7. Co se nepodařilo ověřit

- **WHOOP → Apple Health**: stránka podpory WHOOP vrací jen JavaScript / 401. Tvrzení z výsledků vyhledávání (workouty a tep jen během aktivit, klidový tep, spánek, bez HRV) jsou neověřená.
- **Suunto → Apple Health**: oficiální stránku jsem nenašel; vše z fóra (anekdotické).
- **COROS → Apple Health**: zda jdou workouty (oficiální seznam je neuvádí, sekundární zdroje ano).
- **Strava → Apple Health**: zda Strava zapisuje tep (podpora ho nezmiňuje).
- **Rozlišení tepu** v HealthKitu u Polaru, COROSu a Google Health.
- **Obsah Garmin Health API** (HRV summary, Body Battery) na oficiální stránce; stránky Health/Activity API vracely 404 a srovnávací PDF má text jako obrázek.
- **Ceny Garmin Starter/Enterprise** jen z DC Rainmakera.
- **Polar Loop v AccessLink**: dokumentace seznam podporovaných zařízení u jednotlivých zdrojů neukazuje v textu.
- **Stav AccessLink v4** (beta vs. GA).
- **Licence FIT SDK pro distribuci v App Store**: text licence to výslovně neřeší.
- **Překlad FIT Swift SDK na Windows/Linuxu**: odvozeno ze zdrojáků (jen Foundation), nezkoušeno.
- **Garmin Connect Developer Program Agreement**: PDF jsem vytáhl jen částečně a obsahuje čínskou přílohu; může jít o regionální variantu.
- **Strava a AI**: sekundární zdroje mluví o výslovném zákazu; v otevřeném textu API Agreement a API Policy (2026) jsem ho jako samostatnou větu nenašel (Policy řeší jen soulad s AI zákony a vlastní MCP).

---

## Zdroje

Všechny odkazy jsem otevřel (WebFetch nebo stažení stránky). Kde šlo o sekundární nebo anekdotický zdroj, je to uvedeno.

**Apple Health a kompatibilita**

- [D1] Garmin Support – Sharing Your Garmin Connect Data With Apple Health: https://support.garmin.com/en-US/?faq=lK5FPB9iPF5PXFkIpFlFPA
- [D2] Polar Support – Connecting Polar Flow with Apple Health: https://support.polar.com/en/support/connecting_polar_flow_with_apple_health
- [D3] COROS Support – Connecting Apple Health with COROS App (aktualizace 23. 11. 2026): https://support.coros.com/hc/en-us/articles/360041549551-Connecting-Apple-Health-with-COROS-App
- [D4] Strava Support – Apple Health and Strava: https://support.strava.com/hc/en-us/articles/216917527-Health-App-and-Strava
- [D5] Suunto fórum – Suunto App is not pushing data to Apple Health (anekdotické): https://forum.suunto.com/topic/2599/suunto-app-is-not-pushing-data-to-apple-health
- [D6] Oura Support – Apple Health Integration (aktualizace 14. 10. 2026): https://support.ouraring.com/hc/en-us/articles/360025438734-Apple-Health-Integration
- [D7] TechTimes, 4. 8. 2026 – Fitbit Reaches Apple Health in New Google Health Update, HRV Still Blocked (sekundární): https://www.techtimes.com/articles/322971/20260804/fitbit-reaches-apple-health-new-google-health-update-hrv-still-blocked.htm
- [D8] 9to5Mac, 3. 8. 2026 – Google Health adds two-way Apple Health syncing (sekundární): https://9to5mac.com/2026/08/03/google-health-adds-two-way-apple-health-syncing-on-iphone/
- [D9] App Store – Google Health (Fitbit): https://apps.apple.com/us/app/google-health-fitbit/id462638897
- [D10] Samsung US – Galaxy smart watch and phone compatibility: https://www.samsung.com/us/support/answer/ANS10004668/
- [D11] Google – Compatibility requirements for Pixel Watch: https://support.google.com/googlepixelwatch/answer/12652073?hl=en
- [D12] Samsung Developer – Health Sensor SDK FAQ: https://developer.samsung.com/health/sensor/faq.html
- [D13] App Store – Health Sync by appyhapps (tvrzení výrobce aplikace): https://apps.apple.com/us/app/health-sync-by-appyhapps/id6480174471
- [D14] App Store – HealthFit: https://apps.apple.com/us/app/healthfit/id1202650514

**Soubory a parsery**

- [F1] Garmin Support – How Do I Export Data Out of Garmin Connect?: https://support.garmin.com/en-US/?faq=W1TvTPW8JZ6LfJSfK512Q8
- [F2] Polar Support – Export training sessions from Flow: https://support.polar.com/en/export-training-sessions-flow
- [F3] Suunto – What type of files can I export from the Suunto app?: https://www.suunto.com/Support/faq-articles/suunto-app/what-type-of-files-can-i-export-from-the-suunto-app/
- [F4] COROS Support – Exporting Workout Data and Uploading to 3rd Party Apps: https://support.coros.com/hc/en-us/articles/360043975752-Exporting-Workout-Data-and-Uploading-to-3rd-Party-Apps
- [F5] Strava Support – How Do I Export My Strava Data?: https://support.strava.com/en-us/articles/15401919-how-do-i-export-my-strava-data
- [F6] GitHub – garmin/fit-swift-sdk (README, Package.swift, zdrojáky, release 21.222.0): https://github.com/garmin/fit-swift-sdk
- [F7] FIT Protocol License Agreement (LICENSE.txt): https://raw.githubusercontent.com/garmin/fit-swift-sdk/main/LICENSE.txt
- [F8] GitHub – roznet/FitFileParser: https://github.com/roznet/FitFileParser
- [F9] Garmin – FIT SDK Overview: https://developer.garmin.com/fit/overview/
- [F10] Garmin – TrackPointExtension v2 XSD: https://www8.garmin.com/xmlschemas/TrackPointExtensionv2.xsd
- [F11] Garmin – Training Center Database v2 XSD: https://www8.garmin.com/xmlschemas/TrainingCenterDatabasev2.xsd
- [F12] Garmin – Forerunner 570 Owner's Manual, Data Recording Settings: https://www8.garmin.com/manuals/webhelp/GUID-25E3235D-44D2-4384-A591-DD1D71BEBCB1/EN-US/GUID-62E32BA1-D258-421A-A192-D7DB5453F7EB.html
- [F13] TopoGrafix – GPX 1.1 Schema (`wptType/time`: „Date and time in are in Univeral Coordinated Time (UTC), not local time!“), staženo 2. 12. 2026: https://www.topografix.com/GPX/1/1/gpx.xsd

**Cloudová API a podmínky**

- [C1] Garmin – Connect Developer Program Overview: https://developer.garmin.com/gc-developer-program/overview/
- [C2] Garmin – Connect Personal API FAQ: https://developer.garmin.com/gc-developer-program/personal/personal-faq/
- [C3] DC Rainmaker, 21. 10. 2026 – Garmin Revamps and Opens Up Connect Developer API Program (sekundární): https://www.dcrainmaker.com/2026/10/garmin-connect-api-revamps-connect-developer.html
- [C4] Garmin Connect Developer Program Agreement (PDF, FRM-0952 Rev. B, text vytažen částečně): https://www8.garmin.com/en-US/GARMINCONNECTDEVELOPERPROGRAMAGREEMENT/GARMINCONNECTDEVELOPERPROGRAMAGREEMENT_EN.pdf
- [C5] Polar AccessLink API v3: https://www.polar.com/accesslink-api/
- [C6] Polar AccessLink Dynamic API v4: https://www.polar.com/polar-api-v4/
- [C7] Polar API Limited License Agreement (aktualizace 22. 8. 2025): https://www.polar.com/en/legal/polar-api-agreement
- [C8] Suunto API Zone – FAQ: https://apizone.suunto.com/faq
- [C9] COROS Support – Partner API Access: https://support.coros.com/hc/en-us/articles/53181766856724-Partner-API-Access
- [C10] COROS Support – Submit an API Application: https://support.coros.com/hc/en-us/articles/17085887816340-Submit-an-API-Application
- [C11] Strava Developers – Rate Limits: https://developers.strava.com/docs/rate-limits/
- [C12] Strava – API Agreement (účinná od 1. 6. 2026): https://www.strava.com/legal/api
- [C13] Strava – API Policy (účinná od 1. 6. 2026): https://www.strava.com/legal/api_policy
- [C14] Strava Developers – Authentication: https://developers.strava.com/docs/authentication/
- [C15] WHOOP Developer Platform: https://developer.whoop.com/
- [C16] WHOOP – App Approval: https://developer.whoop.com/docs/developing/app-approval
- [C17] WHOOP – Recovery: https://developer.whoop.com/docs/developing/user-data/recovery
- [C18] WHOOP – Workout: https://developer.whoop.com/docs/developing/user-data/workout
- [C19] WHOOP – API Rate Limiting: https://developer.whoop.com/docs/developing/rate-limiting
- [C20] WHOOP – OAuth: https://developer.whoop.com/docs/developing/oauth
- [C21] WHOOP – API Terms of Use (účinné od 6. 10. 2026): https://developer.whoop.com/api-terms-of-use/
- [C22] Oura API Documentation 2.0 (OpenAPI 1.43): https://cloud.ouraring.com/v2/docs
- [C23] Oura – OAuth2 Authentication: https://cloud.ouraring.com/docs/authentication
- [C24] Oura API and MCP Agreement (účinná od 8. 6. 2026): https://cloud.ouraring.com/legal/api-agreement
- [C25] Google Health API – Developer Newsletter: https://developers.google.com/health/newsletters
- [C26] Google Health API – API specifications (migrace z Fitbit Web API): https://developers.google.com/health/migration/api-specifications

**Živá data**

- [L1] GitHub – polarofficial/polar-ble-sdk (README): https://github.com/polarofficial/polar-ble-sdk
- [L2] Polar SDK License: https://github.com/polarofficial/polar-ble-sdk/blob/master/Polar_SDK_License.txt
- [L3] Polar 360 & Polar Loop (SDK dokumentace): https://github.com/polarofficial/polar-ble-sdk/blob/master/documentation/products/Polar360.md
- [L4] Polar H10 (SDK dokumentace): https://github.com/polarofficial/polar-ble-sdk/blob/master/documentation/products/PolarH10.md
- [L5] Polar Verity Sense (SDK dokumentace): https://github.com/polarofficial/polar-ble-sdk/blob/master/documentation/products/PolarVeritySense.md
- [L6] Polar OH1 (SDK dokumentace): https://github.com/polarofficial/polar-ble-sdk/blob/master/documentation/products/PolarOH1.md
- [L7] Polar Vantage V3 / Grit X2 (SDK dokumentace): https://github.com/polarofficial/polar-ble-sdk/blob/master/documentation/products/PolarVantageV3andGritX2Pro.md
- [L8] Polar Ignite 3 (SDK dokumentace): https://github.com/polarofficial/polar-ble-sdk/blob/master/documentation/products/PolarIgnite3.md
- [L9] Polar Pacer / Pacer Pro (SDK dokumentace): https://github.com/polarofficial/polar-ble-sdk/blob/master/documentation/products/PolarPacerAndPacerPro.md
- [L10] Using SDK with Polar watches: https://github.com/polarofficial/polar-ble-sdk/blob/master/documentation/UsingSDKWithWatches.md
- [L11] Polar BLE SDK release 9.0.0 (26. 11. 2026): https://github.com/polarofficial/polar-ble-sdk/releases/tag/9.0.0
- [L12] Polar BLE SDK issue #479 – WatchOS target: https://github.com/polarofficial/polar-ble-sdk/issues/479
- [L13] Polar Loop (produktová stránka a FAQ): https://www.polar.com/us-en/loop
- [L14] Garmin Health SDK – Questions & Answers: https://developer.garmin.com/health-sdk/questions-answers/
- [L15] GitHub – garmin/connectiq-companion-app-sdk-ios (včetně documentation/ConnectIQ_iOS_SDK.html): https://github.com/garmin/connectiq-companion-app-sdk-ios
- [L16] GitHub – garmin/connectiq-companion-app-example-ios: https://github.com/garmin/connectiq-companion-app-example-ios

**Apple**

- [A1] App Review Guidelines: https://developer.apple.com/app-store/review/guidelines/
- [A2] HealthKit – Reading route data: https://developer.apple.com/documentation/healthkit/reading-route-data
- [A3] HealthKit – HKWorkoutRouteQuery: https://developer.apple.com/documentation/healthkit/hkworkoutroutequery
- [A4] HealthKit – authorizationStatus(for:): https://developer.apple.com/documentation/healthkit/hkhealthstore/authorizationstatus(for:)
- [A5] HealthKit – HKObserverQuery: https://developer.apple.com/documentation/healthkit/hkobserverquery

**Kvalita dat**

- [Q1] Ceugniez M, Devanne H, Hermand E. Reliability and Accuracy of the Fitbit Charge 4 Photoplethysmography Heart Rate Sensor in Ecological Conditions: Validation Study. JMIR mHealth uHealth 2025. doi:10.2196/54871 (četl jsem abstrakt přes Europe PMC): https://pmc.ncbi.nlm.nih.gov/articles/PMC11735015/
