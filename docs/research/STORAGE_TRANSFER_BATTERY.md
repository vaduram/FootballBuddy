# Football Buddy – úložiště, přenos a baterie na Apple Watch

Rešerše pro záznam zápasu na hodinkách (watchOS 10+, iOS 17+, Apple Watch Series 4 a novější). Stav k 28. 11. 2026. Nejde o kód, ale o podklad pro rozhodnutí: jak data na hodinkách ukládat, jak je dostat do iPhonu, jak přežít pád aplikace a kolik to stojí baterie.

**Jak číst tento dokument**

- **Jistota** u netriviálních tvrzení: *vysoká* (dokumentace Apple, WWDC, technické specifikace Apple), *střední* (víc nezávislých vývojářských zpráv, sekundární zdroj, nebo opakovaně pozorované chování bez potvrzení od Apple), *nízká* (jedna zpráva, jeden blog, jeden test).
- **Ověřeno** = stojí to ve zdroji, který jsem otevřel (značky [A…] dokumentace Apple, [V…] WWDC, [S…] Apple Support, [F…] Apple Developer Forums, [R…] ostatní). Dokumentaci Apple jsem četl přes JSON verzi stránek; dostupnost API (verze OS) je převzatá odtud.
- **Anekdotické** = jediný vývojář, fórum, README nebo blog. Vždy výslovně označeno.
- **Odvozeno** = můj závěr nebo návrh, který ve zdrojích přímo není.
- **Můj výpočet** = čísla, která jsem spočítal sám (velikosti, procenta za hodinu). Postup je v kapitole 5.

---

## Shrnutí

1. **Formát: z JSONu na binární sloupcový formát s pevnou desetinnou čárkou, delta + zigzag + varint, rozdělený do rámců s CRC.** Podle mé simulace klesne GPS za 90 minut z ~460 KB (JSON, ~87 B na fix) na ~33 KB (~6,2 B na fix), po LZFSE/zlib na ~25 KB. Tep je zanedbatelný (2–11 KB). *Jistota techniky: vysoká; čísla jsou můj výpočet na simulovaných datech.*
2. **Přesnost: 1e-6 stupně (~11 cm) pro souřadnice stačí s velkou rezervou**, GPS v hodinkách má chybu v řádu metrů. 1e-7 (~1,1 cm) nic nepřidá a v mé simulaci stojí ~20 % víc bajtů. Pro IMU int16 s měřítkem zvoleným podle naměřeného rozsahu. *Jistota: vysoká pro GPS, střední pro IMU (Apple nezveřejňuje rozlišení senzoru).*
3. **Komprese: LZFSE** (Compression framework, na watchOS od verze 2). Apple uvádí poměr jako zlib úrovně 5, 2–3× rychlejší a „podstatně energeticky úspornější“ [A3]. LZ4 jen tam, kde záleží čistě na rychlosti, LZMA na hodinkách ne (řádově pomalejší) [A6]. Nové LZMESH/LZRAVEN existují až od watchOS 27 [A9, A10]. Kompresi dělat po samostatných blocích, protože streamové API nemá „sync flush“ [A12]. *Jistota: vysoká.*
4. **Velikost s IMU je o tři řády jinde:** 800 Hz akcelerometr + 200 Hz device motion jako `Double` ≈ 260 MB na zápas, jako int16 ≈ 41 MB, po delta + LZFSE odhadem 13–23 MB (můj výpočet). Při jediném změřeném tempu `transferFile` ~34 KB/s (anekdotické) to je 6–11 minut přenosu. **Doporučuji IMU ukládat jen v oknech kolem kandidátů na kop** (~1 MB na zápas) a plný záznam jen v „laboratorním“ režimu. Výhrada (rešerše 12/2026): spouštěč okna jen z prahové špičky velikosti zrychlení, bez gyroskopu, bude na zápěstí málo výběrový; v literatuře se kandidáti vybírají podle rotace (gyroskop), proto spouštěč z rotace. *Odvozeno.*
5. **Přenos: `transferFile` zůstává hlavní cesta, ale s vlastní frontou a potvrzením.** Background přenosy nepotřebují dosažitelný iPhone a systém je odešle, „když to dovolí napájení a další podmínky“ [V1]; načasování vývojář neovlivní [F1]. Podle vývojářských zpráv se data do neběžící iOS aplikace doručí až po jejím spuštění (Apple to nepotvrzuje ani nevyvrací); dokumentovaně probudit iOS aplikaci umí jen `sendMessage` z hodinek [A16, V1]. Mazat na hodinkách až po potvrzení z iPhonu, nespoléhat na `didFinish` (chyba v iOS 17.5 / watchOS 10.5) [F3]. *Jistota: vysoká pro dokumentované chování, nízká až střední pro chování při neběžící iOS aplikaci.*
6. **Pád uprostřed zápasu: `handleActiveWorkoutRecovery()` → `recoverActiveWorkoutSession()` obnoví session a builder ve stavu před pádem** (Apple, WWDC18), datový zdroj a delegáty je ale nutné nastavit znovu [V4, A28]. Vlastní data aplikace (GPS, IMU v paměti) pád nepřežijí. **Proto žurnál na disk: zápis (`write`) každých 10 s, bariéra (`F_BARRIERFSYNC`) každých 60 s, žádné `fsync` po každém zápisu** [A45]. Ochrana souboru `completeUntilFirstUserAuthentication`. *Jistota: vysoká pro API, interval je odvozený.*
7. **Baterie:** Apple pro aktuální modely uvádí venkovní běh bez iPhonu 7 h (SE 3), 10 h (Series 12) a 18 h (Ultra 4) [S1]; to je ~8–21 % baterie na 90 minut (můj výpočet). Series 4 měly při uvedení 6 h s GPS (~25 % na zápas) [R8]. Kolik přidá CMBatchedSensorManager, nikde změřené není. *Jistota: vysoká pro tvrzení Apple, nízká pro vliv IMU.*
8. **Nastavení polohy:** `desiredAccuracy = kCLLocationAccuracyBest` nastavit výslovně (na watchOS je výchozí hodnota jen `kCLLocationAccuracyHundredMeters` [A35]), `activityType = .fitness`, nepoužívat `kCLLocationAccuracyBestForNavigation` („jen při nabíjení“ [A39]). `pausesLocationUpdatesAutomatically` na watchOS není [A38]. *Jistota: vysoká.*
9. **Měření energie na hodinkách je slabé místo:** Power Profiler je jen pro iPhone/iPad [A53], MetricKit podle dokumentace watchOS nepodporuje [A55]. Zbývá terénní A/B test s logováním `WKInterfaceDevice.batteryLevel` [A56] a profilování CPU v Instruments [A30]. *Jistota: vysoká.*

---

## 1. Kompaktní úložiště

### 1.1 Techniky

| Technika | Co dělá | Pro které proudy | Zdroj |
|---|---|---|---|
| Pevná desetinná čárka (fixed-point) | Hodnotu vynásobit měřítkem a uložit jako celé číslo (např. stupně × 10^6 do `Int32`, g × 2048 do `Int16`). | Všechny | Odvozeno, běžná praxe |
| Delta kódování | Ukládat rozdíl od předchozí hodnoty; u pravidelně vzorkovaných dat jsou rozdíly malé. | Čas, GPS, tep, IMU | [R3] |
| Delta-of-delta (2. řád) | Rozdíl rozdílů; u časových značek s pevnou periodou je výsledek téměř vždy 0. Gorilla (Facebook) díky tomu kóduje většinu časových značek jediným bitem. | Časové značky, poloha při konstantní rychlosti | [R3, R4] |
| ZigZag | Mapuje záporná čísla na lichá a kladná na sudá (0→0, −1→1, 1→2, −2→3), aby malé záporné rozdíly zůstaly malé. | Všechny delty | [R2] |
| Varint | 7 bitů dat na bajt, nejvyšší bit říká „pokračuje další bajt“. Hodnoty 0–127 zaberou 1 bajt, do 16 383 2 bajty. Se ZigZag tedy rozdíl −64…63 = 1 bajt. | Všechny delty | [R2] (rozsahy jsou můj výpočet) |
| Sloupcové uspořádání | Ukládat stejné veličiny za sebou (všechny časy, pak všechny šířky…), ne záznam po záznamu. Podobné hodnoty u sebe lépe komprimuje i obecný kompresor. | Všechny | Odvozeno; [R3] popisuje příbuzné „pole místo řádků“ |
| XOR pro floaty (Gorilla) | XOR po sobě jdoucích `Double`, ukládají se jen změněné bity. Facebook uvádí průměr 1,37 B na bod (čas + hodnota) místo 16 B, tedy ~12× méně. | Nevhodné pro nás: fixed-point + delta je jednodušší a u senzorů s omezeným rozlišením stejně účinné (odvozeno). | [R3, R4] |
| Specializované kodeky pro senzory | Např. Sprintz cílí na časové řady ze senzorů IoT, deklaruje < 1 KB paměti a dekompresi přes 3 GB/s. | Spíš inspirace než knihovna k použití | [R5] (jen abstrakt) |

**Gorilla v číslech** (Facebook, VLDB 2015, citováno podle [R3]): přes 50 % hodnot `Double` se zkomprimovalo na jediný bit, ~30 % na 26,6 bitu, zbytek na 39,6 bitu. Platí pro jejich monitorovací data; u dat s častými změnami hodnot je režie řídicích bitů vysoká [R3]. *Jistota: vysoká, že čísla v článku jsou; pro naše data nepřenositelná.*

### 1.2 Jaká přesnost stačí

**GPS.** 7 desetinných míst stupně = 11,1 mm na rovníku, 6 míst = 111 mm, 5 míst = 1,11 m [R6]. Na 49° s. š. (Brno) je stupeň délky ~0,66× kratší, takže 1e-6° délky ≈ 7 cm (můj výpočet). Chytré telefony mají podle GPS.gov za otevřené oblohy typicky přesnost v okruhu ~4,9 m; zdroj, který jsem otevřel, je sekundární [R7]. Series 8 má jen L1 GPS (plus GLONASS, Galileo, QZSS, BeiDou) [S3]. *Jistota: vysoká, že chyba polohy je v metrech.*

- **1e-7° (`Int32`, ~1 cm):** zbytečná přesnost. V mé simulaci 7,2–7,7 B/fix proti 6,2 B/fix u 1e-6° (kap. 5).
- **1e-6° (~11 cm / ~7 cm):** doporučeno. Kvantovací chyba je o dva řády menší než chyba GPS. *Odvozeno.*
- **1e-5° (~1,1 m):** nedoporučuji. Kvantovací chyba ±0,55 m na každém fixu může při 1 Hz změnit rychlost spočítanou z polohy až o ~1 m/s, což zkresluje sprinty. *Můj výpočet, odvozeno.*
- Pro rychlost použít `CLLocation.speed` (cm/s stačí), ne rozdíly poloh. Ukládat i `horizontalAccuracy` (stačí krok 0,25 m v `UInt8`), protože Apple doporučuje zahazovat fixy s přesností horší než 50 m [A31]. *Odvozeno + [A31].*
- Nadmořská výška: na hřišti bez užitku, nanejvýš jednou za rámec, krok 1 m. *Odvozeno.*

**Tep.** Celé tepy za minutu (`UInt8`) stačí. Frekvenci vzorků při workoutu Apple v dokumentech, které jsem otevřel, neuvádí, jen že „all workout sessions generate high-frequency heart rate samples“ [A30]. Počítám proto s rozpětím 1 vzorek za 1–5 s. *Jistota formátu: vysoká; frekvence: neověřeno.*

**IMU.** `CMAcceleration` je v g, `CMLogItem.timestamp` v sekundách od startu zařízení [A34]. Rozlišení a rozsah akcelerometru, který dodává 800 Hz data, Apple neuvádí. Series 8 má „high-g accelerometer“ do 256 g pro detekci pádu a nehody [S3], zda z něj jde i 800 Hz proud, nevím.

- Akcelerometr: `Int16` s měřítkem 1/2048 g (rozsah ±16 g, krok ~0,5 mg), pokud naměřené maximum při kopu nepřesáhne ~15 g; jinak 1/1024 g (±32 g). *Odvozeno.*
- Rotation rate: `Int16` v krocích 0,001 rad/s (rozsah ±32,7 rad/s ≈ ±1 875 °/s). *Odvozeno.*
- Orientace: kvaternion 4× `Int16` (/32767), nebo jen gravitace 3× `Int16`, pokud nepotřebujete azimut. `userAcceleration` lze dopočítat z 800 Hz akcelerace minus gravitace, není nutné ji ukládat. *Odvozeno.*
- **Kalibrační pokus před volbou měřítka:** nahrát 5 minut surových `Double` (kopy, sprinty), z histogramu rozdílů zjistit nejmenší nenulový krok (skutečné LSB senzoru) a maximum. Kvantovat jemněji než LSB senzoru nemá smysl. Ověřit také, zda jsou časové značky v dávce rovnoměrné; pokud ano, stačí ukládat čas začátku dávky a počet vzorků. *Odvozeno.*

### 1.3 Komprese na watchOS (Compression framework)

Framework je na watchOS od verze 2.0, Swift API `Algorithm`/`OutputFilter` od watchOS 6, `NSData.CompressionAlgorithm` (`compressed(using:)`) také od watchOS 6 [A1, A11]. *Jistota: vysoká.*

| Algoritmus | Co o něm říká Apple | API | Na watchOS 10? | Doporučení pro nás |
|---|---|---|---|---|
| `COMPRESSION_LZFSE` | Poměr jako zlib úrovně 5, 2–3× rychlejší kódování i dekódování, „substantially more energy-efficient than zlib“, „good default for mobile and battery-powered devices“ [A3]. Open-source referenční implementace (BSD-3) [R1]. | buffer i stream | ano | **Výchozí volba.** |
| `COMPRESSION_LZ4` | Rychlá komprese, horší poměr; vlastní jednoduchý rámec kolem LZ4 bloku (hlavičky `bv41`, `bv4-`, `bv4$`) [A4]. | buffer i stream | ano | Jen pokud by LZFSE vadila na CPU (nečekám, odvozeno). |
| `COMPRESSION_ZLIB` | Jen úroveň 5, surový DEFLATE (RFC 1951) [A5]. | buffer i stream | ano | Pokud bude data dekódovat server mimo Apple a nechcete LZFSE knihovnu. |
| `COMPRESSION_LZMA` | Výrazně lepší poměr, „roughly an order of magnitude slower“, jen úroveň 6, kontejner XZ [A6]. | buffer i stream | ano | Na hodinkách ne. Na iPhonu pro archiv případně ano. |
| `COMPRESSION_LZBITMAP` | Mezi LZ4 a LZMESH, jen Apple, **jen buffer API** [A7]. | buffer | ano (verze neuvedena) | Nepotřebujeme. |
| `COMPRESSION_BROTLI` | Kodér jen úrovně 2, cílí na text a web [A8]. | – | ano (verze neuvedena) | Ne (binární data). |
| `COMPRESSION_LZMESH` | Nástupce LZFSE i zlib: lepší poměr, výrazně rychlejší kódování [A9]. | jen buffer | **ne, až watchOS/iOS 27** | Později za `#available`, pokud zvednete minimum. |
| `COMPRESSION_LZRAVEN` | Nástupce LZMA, dekódování 3× rychlejší [A10]. | jen buffer | **ne, až 27** | Ne na hodinkách. |

Další důležitá fakta:
- **Buffer API** je podle Apple vhodné pro nekomprimovaná data do 8 MB, **stream API** pro větší nebo průběžně přicházející data [A1]. *Jistota: vysoká.*
- Streamové API má jediný příznak `COMPRESSION_STREAM_FINALIZE` [A12], tedy žádný „sync flush“ jako zlib. Proud, který není ukončený, nejde po pádu dekódovat. **Pro žurnál proto komprimovat každý blok samostatně** (buffer API) a teprve na konci zápasu případně vytvořit jeden velký komprimovaný soubor. *Odvozeno z [A12], jistota vysoká.*
- U malých bloků (jednotky KB) slovníkové kompresory ztrácejí, protože nemají historii. U GPS/tepu ve žurnálu kompresi vynechat (delta + varint už udělá většinu práce), komprimovat jen IMU bloky (desítky KB) a finální export. *Odvozeno; v simulaci zlib z delta-varint GPS ubral jen ~25 % (kap. 5).*
- Energetická čísla pro jednotlivé algoritmy na hodinkách jsem nenašel. Při datovém toku IMU ~7,6 KB/s (int16) je zátěž CPU jakýmkoli z kodeků LZFSE/LZ4/zlib malá. *Odvozeno, jistota střední; ověřit profilem CPU (kap. 4.5).*

### 1.4 Jak to dělají jiní (IMU na hodinkách)

Konkrétní binární formáty komerčních aplikací (tenis, golf, švih) jsem veřejně popsané nenašel. Dohledal jsem jen open-source projekty a blogy, všechno *anekdotické*:

| Zdroj | Co ukládá | Velikost | Poznámka |
|---|---|---|---|
| tennis-tracker (GitHub README) [R13] | CSV: akcelerometr 800 Hz (g včetně gravitace), device motion 200 Hz (user acc., gravitace, rotace, kvaternion) | „roughly **200 MB per hour** with the 800 Hz stream“ | Po skončení `transferFile`, po doručení maže kopii na hodinkách. |
| Tenisový blog Pavla Shadrina [R11, R12] | 800 Hz akcelerometr + gyroskop, `Codable` přes `sendMessage` po každé dávce | ~1–1,5 MB CSV na ~19 s výměny (15 651 vzorků), tj. ~70–95 B na vzorek (můj výpočet) | iPhone aplikace musela být v popředí, jinak zprávy nedorazily. Autor plánuje ukládat na disk a posílat soubor. |
| madegood (GitHub PR) [R15] | Pohybový proud z hodinek | 35 MB soubor | Přenos 23 % za 4 minuty; soubory nad 1 MiB posílá po částech (viz kap. 2.4). |
| footballwatchos (GitHub) [R14] | Fotbalový záznamník pro Series 8: HealthKit + `CMBatchedSensorManager`, průběžný zápis do „checksummed, recoverable“ balíčku, odchozí fronta na disku | neuvedeno | Architektonicky blízko tomu, co doporučuji; čísla o velikosti a baterii autor teprve plánuje změřit. |

Můj výpočet pro syrová data (bez komprese, 1 hodina):
- 800 Hz akcelerometr jako 4× `Double` (x, y, z, čas) = 32 B × 800 × 3600 ≈ **92 MB/h**; jako 3× `Int16` ≈ **17 MB/h**.
- 200 Hz device motion jako 14× `Double` (rotace, gravitace, user acc., kvaternion, čas) ≈ **81 MB/h**; jen rotace + kvaternion jako 7× `Int16` ≈ **10 MB/h**.
- CSV s ~80 B na řádek: 800 Hz + 200 Hz ≈ **288 MB/h**, což je řádově shodné s ~200 MB/h z [R13].

### 1.5 Doporučení: formát Football Buddy (návrh „FBR1“)

*Celé je to odvozený návrh, ne převzatý standard.*

**Dvě vrstvy: žurnál (bezpečnost) ≠ export (velikost).**

1. **Složka na zápas** v `Application Support/Sessions/<UUID>/`:
   - `manifest.json` (malý, zapsaný atomicky na startu a na konci): verze formátu, UUID, model hodinek, verze watchOS, start jako dvojice `Date()` + `ProcessInfo.systemUptime` (pro převod časů `CMLogItem` z „od startu zařízení“ na reálný čas), vzorkovací frekvence, měřítka všech sloupců, stav (`recording` / `recovered` / `finished` / `acked`).
   - `core.fbj`: žurnál GPS + tep + události.
   - `imu-000.fbj`, `imu-001.fbj`…: žurnál IMU, nový segment každých ~5 minut (rozumná velikost pro přenos po částech).
2. **Rámec žurnálu:** `magic (2 B) | typ proudu (1 B) | příznaky (1 B, např. komprimováno) | délka (varint) | data | CRC32 (4 B)`. Každý rámec je **samostatně dekódovatelný**: první vzorek absolutně, zbytek delty. Po pádu stačí číst rámce, dokud sedí CRC, a zbytek uříznout.
3. **Sloupce GPS v rámci** (10 fixů = 10 s): čas v ms od startu (delta − 1000, zigzag varint), šířka a délka v 1e-6° (delta 2. řádu, zigzag varint), `horizontalAccuracy` v krocích 0,25 m, `speed` v cm/s, `speedAccuracy` volitelně, kurz v 1° (delta s přetečením přes 360°) nebo vynechat.
4. **Tep:** čas v ms (delta), bpm (`UInt8`, delta).
5. **Události:** pauza, poločas, kandidát na kop, „mezera po pádu“ (čas začátku a konce výpadku), stav baterie každou minutu (pro měření, kap. 4.5).
6. **IMU rámec:** jedna až pět dávek `CMBatchedSensorManager` (Apple doručuje jednu dávku za sekundu [V5]): čas první dávky, počty vzorků, sloupce `Int16` jako delta zigzag varint, celý rámec zkomprimovaný LZFSE přes `compression_encode_buffer`.
7. **Export na konci zápasu:** z žurnálu postavit souvislý sloupcový proud bez režie rámců (v mé simulaci ušetří 3–11 KB podle délky rámce, kap. 5), přidat SHA-256 a zkomprimovat LZFSE. Pokud bude data číst i server mimo Apple, buď zlib, nebo LZFSE s open-source dekodérem [R1].
8. **IMU v režimu „okna“ (doporučený výchozí):** na hodinkách běží levný detektor kandidátů (např. prahová špička akcelerace; ta bez gyroskopu bude na zápěstí málo výběrová, lepší je spouštěč z rotace), do žurnálu jdou jen okna ±0,5 s kolem kandidátů (s 1–2 s kruhovým bufferem v paměti). Plný 800 Hz záznam jen v explicitním „sběrném“ režimu pro trénink modelu.

---

## 2. Přenos

### 2.1 Metody WatchConnectivity

| Metoda | Chování podle Apple | Dosažitelnost protistrany | Pořadí / fronta | Pro nás |
|---|---|---|---|---|
| `updateApplicationContext(_:)` | Jeden slovník „aktuálního stavu“, nová hodnota přepíše starou, pokud ještě neodešla [A13, V1]. | Nepotřebná | Jen poslední hodnota | Potvrzení z iPhonu → hodinky („mám zápasy X, Y“). |
| `transferUserInfo(_:)` | Garantované doručení slovníku, fronta, doručení v pořadí odeslání; „transfers continue when the current app is suspended or terminated“ [A13, A15]. | Nepotřebná | FIFO | Malá metadata, potvrzení. |
| `transferFile(_:metadata:)` | Soubory ve frontě, odeslány „when power and other conditions permit“; systém může rychlost omezit kvůli výkonu a energii [A14, V1]. | Nepotřebná | Fronta, `outstandingFileTransfers` [A18] | **Hlavní cesta pro záznam.** |
| `sendMessage` / `sendMessageData` | Okamžitě, jen když `isReachable == true`; jinak chyba. **Z hodinek probudí iOS aplikaci na pozadí**, z iPhonu hodinky neprobudí [A16, V1]. | Nutná | Sériově | Jen „ping“ pro probuzení iOS aplikace. |
| Mirroring workoutu (`startMirroringToCompanionDevice`, `sendToRemoteWorkoutSession(data:)`) | watchOS 10 / iOS 17: spustí iOS aplikaci na pozadí; data mezi primární a zrcadlenou session [A24–A27]. | Při výpadku spojení se hodinky automaticky pokusí znovu připojit [A26]. | Pořadí, ve kterém je systém přijal [A27] | Volitelná živá záloha během zápasu (kap. 2.5). |

Další ověřená fakta:
- `isReachable` na hodinkách = iPhone v dosahu **a** watch aplikace v popředí nebo „running with a high priority in the background (for example, during a workout session…)“ [A17]. Během workoutu tedy hodinky mohou posílat `sendMessage`, pokud je iPhone v dosahu. *Jistota: vysoká.*
- Přijatý soubor je v „Inbox“ a **systém ho smaže, jakmile se vrátí `session(_:didReceive:)`**; přesunout ho musíte synchronně v této metodě [A19, V1]. *Jistota: vysoká.*
- `transferFile` ani `transferUserInfo` v Simulátoru nefungují, testovat jen na spárovaných zařízeních [A14, A15]. *Jistota: vysoká.*
- Na hodinkách se WC data doručují i přes `WKWatchConnectivityRefreshBackgroundTask` (nebo SwiftUI `.backgroundTask`); úlohu je nutné dokončit, jinak dojde rozpočet a aplikace spadne [A22, A23]. *Jistota: vysoká.*
- Hodinky komunikují s iPhonem přes Bluetooth, když je iPhone blízko; jinak přes známou Wi-Fi (Series 5 a starší a SE jen 2,4 GHz; ne sítě s přihlášením); jinak přes mobilní síť u cellular modelů [S4]. WatchConnectivity podle Apple funguje v dosahu Bluetooth nebo na stejné Wi-Fi [V1]. *Jistota: vysoká.*

### 2.2 iPhone mimo dosah, vypnutý, nebo iOS aplikace neběží

- **Mimo dosah / vypnutý:** background metody dosažitelnost nepotřebují, „think of them like posting a letter“ [V1]. Kdy se přenos provede, rozhoduje systém a vývojář to nemůže ovlivnit (DTS Apple) [F1]. Vývojář ve stejném vlákně popisuje, že fronta se často odeslala až po otevření watch aplikace do popředí; Apple to nepotvrdil ani nevyvrátil [F1]. *Jistota: vysoká pro „rozhoduje systém“, nízká pro „otevření aplikace pomůže“.*
- **iOS aplikace neběží:** Apple výslovně píše jen to, že `sendMessage` z hodinek iOS aplikaci probudí [A16, V1]. U background metod mluví jen o doručení „in the background“ [A13]. Že `transferFile`/`transferUserInfo` iOS aplikaci **nespustí** a data čekají, až aplikace poběží, tvrdí vývojářský zdroj [R17] (autor sám píše, že na zařízení neověřil). Ve vlákně [F2] DTS předvádí doručení, ale data čte až po přepnutí iOS aplikace do popředí, takže otázku nerozhoduje. Oficiální věta chybí. *Jistota: nízká až střední; ověřit na zařízení (iOS aplikace ukončená systémem, ne násilně).*
- **Uživatel aplikaci na iPhonu násilně ukončil** (swipe up): pro WatchConnectivity jsem nic nenašel. Pro background `URLSession` Apple píše, že po násilném ukončení se přenosy ruší a aplikace se sama nespustí [A46]; přenášet to na WC by byl odhad. *Neověřeno.*
- Mirroring workoutu iOS aplikaci spustí na pozadí [A24, A26] a během session ji HealthKit „periodicky probouzí“, i když mezi doručeními mohou být minuty [A27]. To je jediná dokumentovaná cesta, jak mít iOS aplikaci během zápasu „naživu“. *Jistota: vysoká.*

### 2.3 Přežije fronta ukončení aplikace nebo restart hodinek?

- **Ukončení / uspání aplikace:** u `transferUserInfo` Apple výslovně píše, že přenosy pokračují i po uspání nebo ukončení aplikace [A13, A15]. U `transferFile` je to „queued… sent when power and other conditions permit“ [V1], výslovná věta o ukončení chybí. Systémové logy z chyby v iOS 17.5 ukazují interní `-[WCFileStorage persistOutgoingFileTransfer:]` [F3], což naznačuje, že odchozí přenosy systém ukládá na disk. *Jistota: vysoká pro userInfo, střední pro soubory.*
- **Restart hodinek:** oficiální informaci jsem nenašel. *Neověřeno*, proto vlastní odchozí fronta (kap. 2.7).
- **Známé chyby (anekdotické + DTS):**
  - iOS 17.5 / watchOS 10.5: `session(_:didFinish:error:)` [A20] se nezavolá, ačkoli soubor často dorazí. Hlášeno i na watchOS 11 RC. DTS radí sledovat `WCSessionFileTransfer.progress`; vývojáři posílají vlastní potvrzení a ruší dokončené přenosy [F3]. Zda je opraveno, jsem nezjistil. *Jistota: střední.*
  - Přenos se „zasekne“ bez chyby i bez callbacku; autor projektu doporučuje detekovat, že se `progress` několik minut nehýbe, přenos zrušit a zařadit znovu [R16]. *Jistota: nízká.*
  - V Simulátoru se `outstandingFileTransfers` hromadí s každým spuštěním; na zařízení to fungovalo [F4]. *Jistota: nízká.*

### 2.4 Limity velikosti a rychlost

- **Limit velikosti:** existuje chyba `WCError.Code.payloadTooLarge` („exceeds the maximum size limit“, i pro soubory) [A21], ale **hodnotu limitu Apple nikde neuvádí**. RunPlan píše, že `updateApplicationContext` v praxi končí kolem 256 KB a větší data tiše zmizí, nad 200 KB proto přepínají na `transferFile` [R18]. *Jistota: vysoká, že limit není dokumentován; nízká pro 256 KB.*
- **Rychlost:** Apple žádné číslo nedává, jen „may throttle delivery speeds“ [A14]. Jediné konkrétní měření, které jsem našel: 35 MB soubor, **23 % za 4 minuty s otevřenou aplikací** (Apple Watch Ultra, watchOS 26.6.1 → iPhone, iOS 27.2.1) [R15]. To je **~34 KB/s**, celý soubor by trval ~17 minut (můj výpočet). Stejný PR uvádí, že WatchConnectivity posílá soubory po jednom, takže velký soubor blokuje malé za sebou; proto rozdělili soubory nad 1 MiB na části [R15]. *Jistota: nízká (jedna zpráva), ale je to řádově jediné číslo, které máme.*
- **Kdy uvažovat přímý upload z hodinek:** když IMU dělá desítky MB (minuty až desítky minut přes WC), když uživatel nemá iPhone poblíž (cellular model, Wi-Fi) a hlavně pokud bude existovat server. Bez serveru nemá přímý upload kam jít. *Odvozeno.*

### 2.5 Mirroring workoutu jako živá záloha (volitelné)

- `startMirroringToCompanionDevice()` (watchOS 10) spustí iOS aplikaci na pozadí; iOS aplikace musí mít `workoutSessionMirroringStartHandler` nastavený hned po startu [A24, A26]. WWDC23: iOS aplikace dostane **10 sekund** na start Live Activity a zavolání handleru [V3].
- `sendToRemoteWorkoutSession(data:)` funguje oběma směry (iOS 17 / watchOS 10) [A25]. Když je iOS aplikace uspaná, HealthKit data shromažďuje a doručí je pole najednou, i s odstupem několika minut [A27].
- Při ztrátě spojení se hodinky pokusí znovu připojit a iOS aplikace může dostat handler víckrát, pokaždé s novou instancí session [A26].
- **Limit velikosti zpráv není dokumentovaný** a energetickou cenu jsem nenašel. *Jistota: vysoká pro API, neověřeno pro limity.*
- **Pro Football Buddy:** posílat jednou za 60 s malý souhrn (posledních 60 GPS fixů + tep v exportním formátu, ~0,4–0,5 KB). Pokud je iPhone během zápasu v dosahu (např. v tašce u hřiště), má po skončení většinu dat dřív, než doběhne `transferFile`. Na hřišti 105 × 68 m ale bude telefon často mimo dosah Bluetooth (uživatelé uvádějí ~10 m, Apple číslo neuvádí). Doporučuji až jako experiment ve v2 s A/B měřením baterie. *Odvozeno.*

### 2.6 Přímý upload z hodinek (`URLSession` na pozadí)

- `URLSessionConfiguration.background(withIdentifier:)` a `uploadTask(with:fromFile:)` jsou na watchOS od verze 2 [A46, A58]. Background přenosy běží v samostatném procesu a pokračují i po ukončení aplikace; Apple na watchOS doporučuje **vždy** background přenosy, protože aplikace běží krátce [A49]. *Jistota: vysoká.*
- `isDiscretionary = true` pro velká data: systém může přenos odložit, „until the device is plugged in and connected to the network via Wi-Fi“; přenosy zahájené na pozadí jsou vždy discretionary [A47]. Apple doporučuje to uživatelům říct [V1].
- `allowsExpensiveNetworkAccess = false` odloží přenos z mobilní sítě [A48].
- Nízkoúrovňové sítě (Network framework, WebSocket, `URLSessionStreamTask`) jsou na watchOS mimo audio streaming, VoIP a tvOS listener blokované; HTTP(S) přes `URLSession` mohou používat všechny aplikace [A50].
- Plánované background úlohy: s komplikací na ciferníku až 4 za hodinu, plánovat aspoň 15 minut od sebe [A49, V1].
- **Pro Football Buddy:** teprve až bude backend. Pak: export „core“ (desítky KB) nahrát hned na konci zápasu, nediscretionary, pokud je aplikace v popředí; IMU segmenty `isDiscretionary = true`, `allowsExpensiveNetworkAccess = false`. iPhone v tom případě stahuje ze serveru, WC zůstává záložní cesta. *Odvozeno.*

### 2.7 Doporučená strategie přenosu

*Odvozený návrh, opřený o fakta výše.*

1. **Vlastní odchozí fronta na hodinkách** (`Outbox/` + stav v `manifest.json`). Soubor se na hodinkách maže **až po potvrzení z iPhonu**, ne po `didFinish` (kvůli [F3]).
2. **Pořadí:** nejdřív `core` (desítky KB), pak IMU segmenty (každý ≤ 1–4 MB). Velký soubor nesmí blokovat malý [R15]. `metadata` u `transferFile`: `sessionId`, `part`/`parts`, `sha256`, `formatVersion`.
3. **Probuzení iOS aplikace:** pokud je na konci zápasu `isReachable == true` (workout ještě běží), poslat malý `sendMessage` „session finished“. Ten iOS aplikaci prokazatelně probudí [A16, V1]; že se tím zároveň doručí čekající soubory, je odhad. *Jistota: střední.*
4. **iPhone:** v `session(_:didReceive:)` soubor synchronně přesunout [A19], ověřit SHA-256, importovat idempotentně (podle `sessionId` + `part`), potom potvrdit přes `updateApplicationContext(["acked": [posledních N ID]])`. Latest-wins a idempotentní, takže nevadí duplicitní doručení. *Odvozeno.*
5. **Srovnání při každém spuštění watch aplikace a v background úloze WC:** co není potvrzené a není v `outstandingFileTransfers`, zařadit znovu. Když se `progress` několik minut nehýbe, přenos zrušit a zařadit znovu [R16 – anekdotické].
   **Stav (prosinec 2026):** soubor, jehož přenos skončil bez chyby (doručen, nepotvrzen), se při dalším návratu do popředí znovu nezařazuje: znovu se zařadí jen po chybě přenosu, nebo když od posledního zařazení uběhlo 6 hodin (`OutboxResend.wait`, volba návrhu, žádný zdroj hodnotu neudává). Čas zařazení se pamatuje podle souboru v zařízení (UserDefaults) a po chybě se maže.
6. **UI:** na hodinkách stav „Čeká na iPhone / Odesílám 40 % / Uloženo v iPhonu“; na iPhonu „Synchronizuji…“ při otevření. Uživatel ví, že má aplikaci otevřít.
7. **Záložní kanál pro tep a trasu:** `HKLiveWorkoutBuilder` sám ukládá vzorky tepu a dalších veličin do HealthKitu [A30]; trasu lze uložit přes `HKWorkoutRouteBuilder` [A31]. HealthKit se synchronizuje na iPhone systémově (načasování jsem neověřoval). I bez vlastního souboru tak má iPhone tep a trasu. IMU tímto kanálem nepřenesete.

---

## 3. Bezpečnost při pádu a ukončení

### 3.1 Obnova workoutu: co přežije

- Když aplikace spadne během aktivní workout session, systém ji **automaticky znovu spustí** a zavolá `handleActiveWorkoutRecovery()` (`WKApplicationDelegate`, watchOS 7+, dříve na extension delegate) [A29, V4].
- V něm zavolat `HKHealthStore.recoverActiveWorkoutSession()` (watchOS 5+), které vrátí **novou instanci** session [A28].
- WWDC18: „The workout session as well as the builder will be recovered in their previous state, so you should not call startActivity or beginCollection… If you are using a data source… you do need to set it up again“ [V4]. Dokumentace dodává: znovu nastavit datový zdroj **a delegáty** [A28, A29]. *Jistota: vysoká.*
- **Nepřežije** nic, co bylo jen v paměti aplikace: fixy GPS, IMU, vlastní stav UI, `CLLocationManager`, `CMBatchedSensorManager` (všechno nutné znovu spustit). *Odvozeno, jistota vysoká.*
- **Nejasné:** zda přežije rozpracovaný `HKWorkoutRouteBuilder`. Ani WWDC18, ani dokumentace to neříkají. *Neověřeno*, proto doporučuji trasu do HealthKitu vkládat **až na konci** z vlastního žurnálu. Apple doporučuje fixy s přesností horší než 50 m vynechat a držet odstup bodů ≤ 3 s [A31], což při 1 Hz splníme. **Stav (prosinec 2026):** trasa se do HealthKitu vkládá průběžně, jen s fixy, které prošly filtrem záznamu a mají přesnost ≤ 50 m (`RouteFixFilter`); po obnově workoutu se do nového route builderu vloží znovu trasa z žurnálu (jen když workout přežil).
- Obnova platí pro **pád** během aktivní session. Pokud systém aplikaci ukončí jinak, nebo když session mezitím skončila, obnova nepřijde. Při každém startu aplikace proto hledat žurnály ve stavu `recording` a uzavřít je jako „nedokončené“. *Odvozeno.*
- Systém může workout aplikaci na pozadí **uspat** při nadměrném využití CPU [A30]. Vývojáři opakovaně hlásí práh **15 % průměrně za 60 s** [F5]; Apple číslo nezveřejňuje. *Jistota čísla: nízká až střední.*

### 3.2 Žurnálování: jak často zapisovat

Fakta z dokumentace Apple „Reducing disk writes“ [A45] (psaná pro iOS, předpokládám stejné chování na watchOS, odvozeno):
- Disk zapisuje po blocích, „frequently 4 KB“, takže i změna jednoho bajtu zapíše 4 KB.
- Vytvoření nebo smazání souboru zapíše 8 KB metadat, přejmenování až 16 KB. Atomický zápis (dočasný soubor + přejmenování) přidává další zápisy.
- Serializované formáty (JSON, plist) se při každé změně přepisují celé, pro často měněná data nevhodné.
- Zapsaná data jdou nejdřív do sjednocené vyrovnávací paměti (unified buffer cache). Vyhnout se `fsync` a `F_FULLFSYNC`; pro „write barrier“ stačí `fcntl(F_BARRIERFSYNC)`. `F_FULLFSYNC` je i tak jen „best-effort“ a při náhlé ztrátě napájení může dojít ke ztrátě dat.
- `FileHandle.write(contentsOf:)` a `seekToEnd()` jsou na watchOS od 6.2, `synchronize()` od 6.0 [A44].

Závěry (*odvozeno*, jistota střední až vysoká):
- **Pád procesu** (crash, ukončení systémem) neztratí nic, co už prošlo voláním `write()`: data jsou v jádře, ne v procesu (běžné POSIX chování, Apple to výslovně nepíše). Ztratí se jen buffer v paměti aplikace.
- **Vybití baterie / restart hodinek** může ztratit i data v systémové cache. Proti tomu `F_BARRIERFSYNC` v delším intervalu.
- Doporučení:
  - `core.fbj`: buffer v paměti, **`write()` každých 10 s** (jeden rámec), **`F_BARRIERFSYNC` každých 60 s** a při pauze, poločasu a konci. Riziko: pád ≤ 10 s dat, výpadek napájení ≤ ~60 s.
  - IMU: **`write()` každých 5 s** (pět dávek, jeden komprimovaný rámec), bariéra každých 60 s.
  - Soubor držet otevřený (jeden `FileHandle` na proud), nepřepisovat, nevytvářet soubor na každý rámec; nové segmenty IMU jen po ~5 minutách.
  - Fyzický zápis core žurnálu: 360 rámců za hodinu × 4 KB blok ≈ 1,4 MB/h (můj výpočet), z hlediska opotřebení zanedbatelné.
- **Energie zápisů:** změřená čísla pro disk na hodinkách jsem nenašel. Pár zápisů za 10 s je proti GPS a displeji zanedbatelných. *Odvozeno, jistota střední; ověřit A/B testem (kap. 4.5).*
- **Dnešní stav** (celý JSON v paměti do konce zápasu) znamená, že pád aplikace nebo vybití ztratí celý zápas a paměť roste s délkou záznamu. U 800 Hz IMU by v paměti bylo ~260 MB `Double` (kap. 5), což je na hodinkách nereálné. *Odvozeno, jistota vysoká.*

### 3.3 Ochrana souborů (file protection)

- Apple Watch má hardwarově šifrované úložiště a ochranu souborů podle tříd jako iOS [S5]. **S detekcí zápěstí se hodinky zamknou brzy po sundání** [S5]. *Jistota: vysoká.*
- `.complete`: soubor nejde číst ani zapisovat, když je zařízení zamčené [A42]. **Pro žurnál nevhodné:** po sundání hodinek by zápis i odeslání selhaly. *Odvozeno z [A42, S5].*
- `.completeUnlessOpen`: otevřený soubor jde používat i po zamčení, nový soubor jde vytvořit i zamčený; zavřený soubor ale znovu otevřete až po odemčení. **Apple ho výslovně uvádí jako příklad pro fitness aplikaci, která na pozadí loguje polohu** [A42, A43].
- `.completeUntilFirstUserAuthentication`: přístupné po prvním odemčení od startu až do vypnutí. Na iOS je to výchozí třída [A43].
- **Doporučení:** žurnál i odchozí frontu `.completeUntilFirstUserAuthentication`. Po pádu při zamčených hodinkách jde žurnál znovu otevřít (u `completeUnlessOpen` ne), a systémový démon WatchConnectivity může soubor číst, i když hodinky po zápase leží zamčené na nabíječce. Že démon potřebuje přístup, je odhad; chybový kód `fileAccessDenied` existuje [A21]. *Odvozeno, jistota střední.*

### 3.4 Doporučený tok obnovy

*Odvozený návrh.*

1. Start zápasu: vytvořit složku, `manifest.json` (atomicky, `recording`), otevřít `core.fbj`, spustit session, builder, polohu, IMU, volitelně mirroring.
2. Za běhu: rámce podle 3.2, každou minutu událost se stavem baterie.
3. `handleActiveWorkoutRecovery()` → `recoverActiveWorkoutSession()` → znovu `associatedWorkoutBuilder()`, datový zdroj, delegáti; **nevolat** `startActivity` / `beginCollection` [V4]. Otevřít žurnál, projít rámce s platným CRC, uříznout poškozený konec, zapsat událost „mezera“ (od posledního platného rámce do teď), znovu spustit polohu a IMU, `manifest.state = recovered`.
4. Konec: zastavit senzory, zapsat poslední rámce + bariéru, uložit workout, vložit trasu z žurnálu do `HKWorkoutRouteBuilder`, postavit export, `manifest.state = finished`, zařadit do odchozí fronty (kap. 2.7).
5. Každý start aplikace: najít žurnály ve stavu `recording` bez aktivní session → uzavřít jako „nedokončené“ a také odeslat.

**V kódu (kontrola nahrávání 2. 12. 2026):** po obnově se znovu nastaví datový zdroj builderu (bod 3), žurnál se před dalším zápisem uřízne na celé rámce a nepovedený zápis se vrátí zpět. Header a start jdou jedním zápisem. Když odchozí složka trénink nepřijme (plné úložiště), jeho žurnál se před dalším tréninkem odloží jako `Journal/<id>.fbj` a odešle se při startu aplikace nebo po dalším úspěšném odeslání. Bariéra při pauze a poločasu (kap. 3.2) v kódu není, jen každých 60 s a plný `F_FULLFSYNC` při uložení kvůli baterii.

### 3.5 Otevřená rozhodnutí

1. **Obnova po pádu, když HealthKit workout nepřežil a od posledních dat uběhlo méně než 5 minut.** Dnes záznam pokračuje bez workout session: bez tepu z hodinek a aplikace se se spuštěnou rukou uspí, takže GPS stojí. Možnosti: (a) spustit nový workout od chvíle obnovy (ve Zdraví budou dva workouty, do telefonu jde jeden trénink), (b) trénink ukončit tam, kde data končí, (c) nechat. **Doporučuji (a).** Kdy přesně HealthKit session nepřežije (vynucené ukončení, restart), jsem neověřil. **Rozhodnuto 4. 12. 2026 (H13): (a).** Když HealthKit workout po obnově chybí a od posledních dat uběhlo méně než 5 min, hodinky spustí nový workout od chvíle obnovy (`InterruptedSession.recovery` → `.newWorkout`); v pauze nebo o poločase ho hned pozastaví. Ověřit na hodinkách (vynucené ukončení, restart).
2. **Strop pro okna pohybu (sběr pro detekci kopů, jen Series 8+ a jen se zapnutým sběrem).** Okno má 2 s při 800 Hz, podle mého odhadu 5–10 KB; práh 3 g s odstupem 1 s dovolí až asi jedno okno za sekundu, tedy desítky MB za zápas v paměti hodinek i v přenosu. Jak často práh při běhu spouští, nevím (neověřeno). **Doporučuji strop 500 oken na trénink (asi 5 MB, volba návrhu) a změřit počet oken na zařízení.** **Rozhodnuto 4. 12. 2026 (H14):** strop 500 oken na záznam (`SessionRecorder.maxMotionWindows`); další okna se zahodí a 800Hz proud se zastaví. Velikost okna a počet oken za zápas změřit na hodinkách Series 8+.

3. **Kód se ve čtyřech bodech odchyluje od doporučení kap. 1.5 a 2.7, rozhodnutí o tom není zapsané (kontrola 10. 12. 2026, #437).** Nejde o chybu: formát funguje a má testy. Jde o to, že doporučení výzkumu a kód se rozcházejí bez důvodu na papíře.

   | Doporučení výzkumu | Kód (`Binary.swift`, `SessionJournal.swift`, `WorkoutServices.swift`) |
   |---|---|
   | souřadnice v 1e-6° (kap. 1.2, 1.5 bod 3) | 1e-7° |
   | čas v ms od startu (bod 3) | 0,01 s od startu |
   | rámec žurnálu končí CRC32 (bod 2); po pádu se čte, dokud CRC sedí | část žurnálu = značka + délka + data, bez kontrolního součtu; po pádu se uřízne roztržený konec podle délek (`validLength`) |
   | SHA-256 a `formatVersion` v `metadata` přenosu (kap. 2.7 bod 2, 4) | `metadata` nese jen `type` a `id` |

   Co z toho plyne (odvozeno z kódu, na zařízení neměřeno): 1e-7° stojí podle tabulky v kap. 5 asi o pětinu víc bajtů GPS než 1e-6°; čas po 10 ms posune rychlost z kroků po 1 s až o ~1 % (odhad z revize, neměřeno; test v `JournalTests` to sám přiznává); bez CRC se poškozený bajt uprostřed žurnálu nepozná (chybná délka ukončí čtení a zbytek záznamu se ztratí, chybná data uvnitř části dají skok polohy nebo tepu). Poškození uprostřed žurnálu je podle mého odhadu vzácné, ale jak vzácné, jsem neověřil. Že by ECC flash kontrolní součet nahradila, tvrdit nemohu: zdroj to neříká.

   **Zdroj nedoporučuje (CRC32 i 1e-6° doporučuje). Můj návrh:** (a) nechat 1e-7° a 0,01 s (jednodušší kód, větší soubory o desítky KB na zápas) a zapsat to jako rozhodnutí; (b) CRC32 přidat aspoň k částem žurnálu, protože stojí 4 B na část a zachrání zbytek záznamu při poškození, to bude změna formátu žurnálu (nová magie, čtení obou verzí); (c) SHA-256 v `metadata` až s prvním důkazem poškozeného přenosu, protože `transferFile` už souborový přenos hlídá sám (neověřeno u Apple, viz kap. 6). **Čeká na rozhodnutí Martina.** Do `docs/ROZHODNUTI.md` to zapíše Claude.

---

## 4. Baterie

### 4.1 Doporučení Apple pro workout aplikace

- Workout session drží aplikaci naživu na pozadí po celou dobu zápasu; aplikace musí mít background mode „Workout processing“ [A30, V2].
- **Always On:** aplikace s aktivní workout session se v režimu Always On aktualizuje **nejvýš jednou za sekundu**. Skrýt desetiny sekundy a ovládací prvky stránkování [V2]. `TimelineView` s vlastním plánem: v `.lowFrequency` interval 1 s, jinak 1/30 s; podle `context.cadence` přepínat zobrazení (`.live` / `.seconds` / `.minutes`) [V2, A51]. *Jistota: vysoká.*
- V Always On systém displej ztlumí a UI aktualizuje mnohem méně často, „to preserve battery life“. Pozastavit animace, odstranit aktualizace pod sekundu, používat `isLuminanceReduced` [A51].
- **Always On není na Apple Watch SE a Series 4 a starších**; tam displej zhasne [A51]. Pro naši minimální podporu (Series 4) to znamená, že UI na Series 4 v pozadí nestojí nic. *Jistota: vysoká.*
- OLED: tmavý obsah spotřebuje méně. Apple na příkladu iPhonu uvádí „up to 70% display power savings“, číslo pro hodinky nemáme [V6]. *Jistota: vysoká pro princip, nízká pro velikost úspory na hodinkách.*
- Obecné zásady Apple: dělat méně práce, dělat ji efektivněji, nepoužívat API špatně [A54]; polohu ukončit, jakmile není potřeba [V6]; při `isLowPowerModeEnabled` omezit činnost (watchOS 2+) [A57].
- CPU na pozadí: profilovat Xcode CPU reportem a Time Profilerem v Instruments [A30]. Práh 15 %/60 s je anekdotický [F5].

### 4.2 Nastavení polohy

| Nastavení | Fakta | Doporučení |
|---|---|---|
| Workout session | Session „fine-tunes the watch's sensors for the specified activity“, venkovní aktivity „generate accurate location data“ [A30]. Trasu ale musí aplikace sbírat sama přes `CLLocationManager` + `HKWorkoutRouteBuilder` [A31]. U `.soccer` dokumentace mluví jen o kaloriích [A32]. | `HKWorkoutConfiguration(activityType: .soccer, locationType: .outdoor)`. **Zda session sama drží GPS a náš `CLLocationManager` pak nic nepřidá, Apple neříká.** *Neověřeno.* |
| `desiredAccuracy` | **Výchozí na watchOS je `kCLLocationAccuracyHundredMeters`** (na iOS Best). Nižší přesnost šetří baterii [A35]. | Nastavit výslovně `kCLLocationAccuracyBest`, jako v ukázce Apple pro trasu workoutu [A31]. |
| `kCLLocationAccuracyBestForNavigation` | „Because of the extra power requirements, use this level of accuracy only while the device is plugged in.“ [A39] | Nepoužívat. |
| `activityType` | `.fitness` = „dedicated fitness sessions“, vypíná indoor positioning; systém může aktualizace pozastavit, když se uživatel delší dobu nepohne [A36]. | `.fitness`. |
| `pausesLocationUpdatesAutomatically` | Dokumentace uvádí iOS, iPadOS, Mac Catalyst, macOS, visionOS, **ne watchOS** [A38]. | Nic nenastavovat; ověřit na zařízení, že se aktualizace při stání (např. brankář) nezastaví. |
| `distanceFilter` | Výchozí `kCLDistanceFilterNone`, filtr jen omezuje doručování [A37]. Že by šetřil energii GNSS čipu, dokumentace neříká. | `kCLDistanceFilterNone`: chceme pravidelný 1 Hz kvůli rychlosti a sprintům. Stání vyjde v delta kódování levně. |
| Nové API | `CLLocationUpdate.liveUpdates(.fitness)` (watchOS 10+) [A41]. | Rovnocenná alternativa k delegátu. |
| Pozadí | `allowsBackgroundLocationUpdates` (watchOS 4+) vyžaduje `UIBackgroundModes` = `location`, jinak pád; bez něj aktualizace na pozadí „may or may not continue… depending on other factors, including other background modes“ [A40]. | Hodinky mají v `UIBackgroundModes` `location` a `audio` (haptika během tréninku) a `LocationFeed` příznak zapíná jen při záznamu. Zbývá ověřit na zařízení: 90 minut se spuštěnou rukou bez mezer v GPS. |

### 4.3 CMBatchedSensorManager, zápisy na disk, WatchConnectivity

- **CMBatchedSensorManager** (watchOS 10): 800 Hz akcelerometr a 200 Hz device motion, **jedna dávka za sekundu**, „higher rate data at a lower overhead to your app“; data jen během aktivní HealthKit workout session; Apple Watch Series 8 a Ultra (novější modely v transkriptu nejsou, kontrolovat `isAccelerometerSupported` / `isDeviceMotionSupported` za běhu) [V5, A33]. API: `accelerometerUpdates()` / `deviceMotionUpdates()` (async) a `startAccelerometerUpdates(handler:)` [A33]. *Jistota: vysoká.*
- **Energetická cena CMBatchedSensorManager: žádné změřené číslo jsem nenašel** (Apple ani vývojáři). Weby s čísly typu „sensor overload“ vypadají jako generovaný obsah, nepoužívám je. *Neověřeno*, nutné vlastní A/B měření. Jediné příbuzné měření z Apple Watch (rešerše 12/2026, nejde o 800 Hz): aplikace LEAN se 40 Hz pohybem a klasifikací měla asi 10 % baterie za 70 min proti asi 11 % u aplikace Cvičení od Apple (3 běhy; Coates W, Wahlström J. LEAN: Real-Time Analysis of Resistance Training Using Wearable Computing. Sensors 2023;23(10):4602, https://doi.org/10.3390/s23104602). Nové hledání 19. 12. 2026 jiné číslo nenašlo.
- **Disk:** viz 3.2. Apple doporučuje dávkovat zápisy a vyhýbat se `fsync` [A45]. Energetická čísla nemám.
- **WatchConnectivity:** „All transfers involve sending data wireless to the counterpart app, which consumes power“, posílat jen změny [A13]. Bluetooth je nejúspornější spojení, Wi-Fi a cellular jsou záložní [S4]. Během zápasu bez mirroringu WC nepoužívat vůbec. *Jistota: vysoká pro princip, kvantifikace chybí.*

### 4.4 Čísla: baterie při GPS workoutu

| Model | Zdroj | Tvrzení / měření | %/h (můj výpočet) | 90 min (můj výpočet) | Jistota |
|---|---|---|---|---|---|
| Series 4 (2018) | Apple podle 9to5Mac [R8]; Apple specifikace uvádí jen 18 h celkem [S2] | do 6 h venkovní workout s GPS (5 h s GPS + LTE) | ~16,7 | ~25 % | střední (sekundární citace Apple); u 6 let staré baterie bude realita horší (odvozeno) |
| SE 3 | Apple [S1] | do 7 h „workout tracking“ (venkovní běh, bez iPhonu, tep zapnutý) | ~14,3 | ~21 % | vysoká (tvrzení Apple) |
| Series 12 | Apple [S1] | do 10 h | ~10 | ~15 % | vysoká (tvrzení Apple) |
| Ultra 4 | Apple [S1] | do 18 h (25 h Extended, 45 h Max Extended s Low Power Mode) | ~5,6 | ~8 % | vysoká (tvrzení Apple) |
| Ultra 2 | Running with Miles [R9] | 10 h 12 min, 95 % → 13 % (Bluetooth vypnutý, bez LTE, AOD zapnuté) | ~8,0 | ~12 % | nízká (jeden test, anekdotické) |
| Ultra (1. gen.) | DC Rainmaker [R10] | Low Power Mode s plnou přesností: „6–7 %/hour“ při 14h túře | 6–7 | ~10 % | nízká (jeden test, zvláštní režim) |

Poznámky:
- Apple testuje **vestavěnou aplikaci Cvičení při venkovním běhu bez iPhonu**. Aplikace třetí strany s vlastním UI, IMU a zápisem může mít spotřebu jinou. O kolik, nevím. *Odvozeno.*
- Ultra v Low Power Mode s omezenými daty měří tep jednou za minutu a GPS jednou za 2 minuty [R10]. Pokud uživatel zapne Low Power Mode, naše 1 Hz data mohou být řidší; sledovat `isLowPowerModeEnabled` [A57] a do manifestu zapsat, že byl zapnutý. *Jistota: střední (DC Rainmaker, Ultra 2022).*
- Procenta za hodinu předpokládají lineární vybíjení. Pro odhad stačí, pro slib uživateli ne.

### 4.5 Jak měřit energii

- **Power Profiler (Instruments):** jen iPhone s iOS 26+ a iPad s iPadOS 26+ [A53]. Pro hodinky ne, pro příjem a import na iPhonu ano.
- **MetricKit:** dokumentace uvádí iOS, iPadOS, Mac Catalyst, macOS, visionOS, **ne watchOS** [A55].
- **Xcode Energy Impact gauge a Organizer (Battery Usage, Energy reports):** popsané obecně [A52], zda fungují pro watchOS aplikaci, jsem neověřil. *Neověřeno.*
- **CPU:** Xcode CPU report a Time Profiler v Instruments na hodinkách, jak doporučuje Apple pro workout aplikace [A30].
- **Doporučený terénní protokol** (*odvozeno*):
  1. Logovat `WKInterfaceDevice.current().batteryLevel` (watchOS 4+, nejdřív `isBatteryMonitoringEnabled = true`) [A56] jednou za minutu do žurnálu, spolu s `isLowPowerModeEnabled` a `isLuminanceReduced`.
  2. Stejné hodinky, start na 100 %, 90 minut venku, telefon vždy stejně (v tašce u hřiště), bez připojení k Xcode.
  3. Konfigurace: A = tep + GPS; B = A + akcelerometr 800 Hz; C = B + device motion 200 Hz; D = C bez komprese, nebo s plným záznamem místo oken; E = A + mirroring. Každou aspoň 3× a střídat pořadí.
  4. Porovnávat sklon poklesu baterie (%/h) regresí přes celý zápas, ne konečný stav. Rozlišení `batteryLevel` dokumentace neuvádí; pokud je po 1 %, je potřeba delší měření.
  5. Výsledek zapsat k modelu hodinek a ke stavu (kapacitě) baterie.

### 4.6 Doporučená nastavení pro Football Buddy

*Odvozeno, opřeno o fakta výše.*

- Session: `.soccer`, `.outdoor`; tep z `HKLiveWorkoutBuilder` (žádné další dotazy na tep).
- Poloha: `kCLLocationAccuracyBest`, `.fitness`, `kCLDistanceFilterNone`, zastavit při pauze a na konci; nikdy `BestForNavigation`.
- IMU: výchozí stav **vypnuto** nebo jen **okna kolem kandidátů**; plný záznam jako „sběrný režim“. Při `isLowPowerModeEnabled` IMU vypnout.
- UI: tmavé, `TimelineView` podle `cadence`, v Always On jen celé sekundy, žádné animace; UI neobnovovat při každém fixu, nejvýš 1× za sekundu.
- Zápisy: podle 3.2, žádné `fsync` za rámec, žádné přepisování celého JSONu.
- WatchConnectivity: během zápasu nic, mirroring až jako experiment; přenos až po skončení.
- Komprese: LZFSE jen na IMU rámce a finální export; LZMA ne.

---

## 5. Odhad velikosti na jeden zápas (90 min) – můj výpočet

**Metoda.** Python skript v pracovním adresáři relace (není součástí repozitáře) simuloval:
- **GPS 1 Hz, 5 400 fixů:** pohyb po hřišti 105 × 68 m, stavy stání/chůze/klus/běh/sprint (0,3–7,5 m/s), plynulé změny směru, pomalu se měnící chyba polohy (~1–2 m), časový jitter ±3 ms. Pole: čas, šířka, délka, přesnost, rychlost, kurz. JSON vyšel na 87 B/fix, odpovídá dnešním ~80 B.
- **Tep:** 1 Hz a 1/5 Hz.
- **Akcelerometr 800 Hz:** 10 minut simulace × 9: gravitace podle švihu paže, dynamická složka podle intenzity, kop jednou za minutu (tlumený impuls ~6 g), bílý šum 1, 3 a 10 mg; kvantování 1/2048 g a 1/512 g.
- **Device motion 200 Hz:** rotace (0,001 rad/s) + kvaternion (/32767), šum gyroskopu 0,003–0,03 rad/s.
- Komprese: `zlib` úroveň 5, surový DEFLATE (stejná konfigurace jako `COMPRESSION_ZLIB` [A5]), a `lzma` preset 6 (jako `COMPRESSION_LZMA` [A6]). **LZFSE jsem měřit nemohl**; podle Apple má poměr jako zlib 5 [A3], proto sloupec „LZFSE ≈ zlib 5“. LZ4 neměřeno (podle Apple horší poměr).

**Omezení:** simulovaná data nejsou skutečná. Hlavně u IMU záleží na skutečném šumu a rozlišení senzoru, takže rozpětí je široké. Před rozhodnutím o formátu to přepočítat na 5–10 minutách reálného záznamu z Series 8+ (kap. 1.2). *Jistota: střední pro GPS a tep, nízká až střední pro IMU.*

### 5.1 Bez IMU (GPS + tep)

| Proud | JSON (dnes) | Pevný binární záznam | Sloupcový delta + varint | + LZFSE (≈ zlib 5) | + LZMA 6 |
|---|---|---|---|---|---|
| GPS, 1e-7° | 460 KB (87 B/fix) | 90 KB (17 B/fix) | 38–41 KB (7,2–7,7 B/fix) | 31–33 KB | 27–28 KB |
| **GPS, 1e-6° (doporučeno)** | – | – | **33 KB (6,2 B/fix)** | **25–26 KB** | 23 KB |
| GPS, 1e-5° (nedoporučeno) | – | – | 33 KB (6,2 B/fix) | 21 KB | 19 KB |
| Tep 1 Hz | 150 KB | – | 10,5 KB | 2,2 KB | 2,0 KB |
| Tep 1/5 Hz | 31 KB | – | 2,1 KB | 0,5 KB | 0,5 KB |
| Režie rámců žurnálu (≈ 20 B/rámec) | – | – | +11 KB (rámce po 10 s) / +3,6 KB (po 30 s) | v exportu 0 | – |

**Součet bez IMU:**
- dnes JSON: **~0,5–0,6 MB**;
- žurnál na hodinkách (1e-6°, rámce po 10 s): **~46–55 KB**;
- export k přenosu (LZFSE): **~26–30 KB**, tedy ~16–23× méně než dnes.

Pozorování: u GPS po delta + varint už zbývá jen ~1 bajt na sloupec a fix, takže obecný kompresor přidá jen ~20–25 %. Pro ~1 bajt méně na fix by bylo potřeba bitové balení nebo entropické kódování; nevyplatí se. *Odvozeno.*

### 5.1a Rychlost a kurz od přijímače (formát FBS2, B1)

Od prosince 2026 ukládá každý fix navíc čtyři volitelná pole z `CLLocation`: `speed` (m/s), `speedAccuracy` (m/s), `course` (°) a `courseAccuracy` (°). Core Location hlásí neplatnou hodnotu jako zápornou; ukládá se jako `nil` (`LocationSample.receiverValue`, nula zůstává nulou). Nic tato pole zatím nečte a žádná metrika se kvůli nim nemění.

- **Formát.** Přenos a záloha: značka `FBS2` místo `FBS1`; sloupce polohy mají za přesností bajt příznaků (bit 0 rychlost, 1 přesnost rychlosti, 2 kurz, 3 přesnost kurzu) a pro každý nastavený příznak jeden varint: rychlost a její přesnost v 0,01 m/s, kurz a jeho přesnost v 0,1°. Žurnál: nová značka části `locationsWithReceiver` (7); část `locations` (3) se čte dál. Záznam, jehož fixy žádné z polí nemají (import, starší záznam), se píše dál jako `FBS1`, takže ho přečte i starší aplikace. Čtečka rozumí oběma.
- **Velikost.** Měřeno na simulovaných 5 400 fixech (90 min, 1 Hz; rychlost 0–8 m/s, kurz plynule se měnící, přesnost kurzu 5–35°; test `ReceiverFieldsTests.sizeOfAnHourAndAHalfAtOneHertz`): sloupce polohy bez polí 8,2 B/fix, se čtyřmi poli 15,6 B/fix, tedy +7,4 B/fix a asi +40 KB na zápas před kompresí. Čísla jsou ze simulace, ne z hodinek; skutečný záznam bude mít jiné rozdělení (stání = samé nuly). Pole se ukládají absolutně, ne jako delty; delty by ušetřily asi bajt na pole, ale nevyplatí se to měnit před ověřením na hodinkách.
- **Model hodinek.** `SessionRecord.watchModel` nese `hw.machine` hodinek, které záznam pořídily (např. „Watch7,5“); je v JSON metadatech, import ho nemá.
- **Co neopouští zařízení.** Sdílený soubor „Full recording for analysis“ se staví z `SessionRecord.withoutReceiverData`, tedy bez čtyř polí a bez modelu. GPX, CSV, komunitní záznamy a CloudKit se z těchto polí nestavějí. Záloha je soubor hráče pro obnovu a pole nese (jinak by se obnovou ztratila).

### 5.2 S IMU (akcelerometr 800 Hz + device motion 200 Hz, rotace + kvaternion)

| Reprezentace | Akcelerometr 800 Hz | Device motion 200 Hz | **Celkem / zápas** |
|---|---|---|---|
| `Double` jak je doručí Core Motion (akc. 4 × 8 B, DM 14 × 8 B) | 138 MB | 121 MB | **~260 MB** |
| CSV (~80 B/řádek) | ~346 MB | ~86 MB | **~430 MB** (srovnej ~200 MB/h z [R13]) |
| `Int16` bez komprese | 25,9 MB | 15,1 MB (7 hodnot) | **41 MB** |
| `Int16` + LZFSE bez delty (≈ zlib 5) | 10,8–20,5 MB | – | – |
| Delta + zigzag varint | 13,0–15,9 MB | 10,9–11,3 MB | **24–27 MB** |
| **Delta + LZFSE (≈ zlib 5)** | **5,2–13,7 MB** | **8,2–8,9 MB** | **~13–23 MB** |
| Delta + LZMA 6 | 4,1–12,4 MB | 6,1–7,1 MB | ~10–20 MB |
| **Jen okna kolem kandidátů** (předpoklad: 200 oken × 1 s, `Int16`) | | | **~1,5 MB surově, ~0,7–1 MB komprimovaně** |

Rozpětí u akcelerometru: dolní hranice = šum 1 mg a hrubší kvantování 1/512 g, horní = šum 10 mg a 1/2048 g.

### 5.3 Co to znamená pro přenos (můj výpočet)

| Balík | Při ~34 KB/s (jediné měření, anekdotické [R15]) | Při ~250 KB/s (teoretické maximum Bluetooth 5 ~2 Mb/s, ne měření) |
|---|---|---|
| Core export ~30 KB | ~1 s | < 1 s |
| Okna IMU ~1 MB | ~30 s | ~4 s |
| Plné IMU ~13–23 MB | ~6–11 min | ~1–1,5 min |
| Dnešní JSON s IMU (~430 MB) | > 3 h | ~30 min |

Paměť a úložiště hodinek: 13–23 MB na zápas se vejde, ale proto je potřeba politika mazání po potvrzení. Držet celý zápas v paměti (dnešní přístup) by s IMU nešlo. *Odvozeno.*

---

## 6. Co se nepodařilo ověřit

- **Limit velikosti** `transferFile`, `transferUserInfo`, `sendMessage` a `sendToRemoteWorkoutSession`: chybový kód existuje [A21], hodnota není dokumentovaná.
- **Rychlost `transferFile`:** jen jedno anekdotické měření (~34 KB/s) [R15]; nic o Bluetooth vs. Wi-Fi.
- **Přežití fronty WatchConnectivity po restartu hodinek** a chování po násilném ukončení iOS aplikace.
- **Že background přenos nespustí iOS aplikaci:** jen vývojářské zprávy, oficiální věta chybí.
- **Energetická cena CMBatchedSensorManager, zápisů na disk a komprese** na hodinkách: žádná změřená čísla.
- **Zda workout session sama drží GPS**, takže vlastní `CLLocationManager` nic nepřidá, a zda u `.soccer` session GPS vůbec používá.
- **Rozlišení a rozsah akcelerometru** pro 800 Hz proud a pravidelnost časových značek v dávce.
- **Frekvence vzorků tepu** během workoutu.
- **Zda Xcode Energy Impact gauge / Organizer** fungují pro watchOS aplikace.
- **Osud rozpracovaného `HKWorkoutRouteBuilder`** po obnově workoutu.
- Dokumentace „Reducing disk writes“ je psaná pro iOS; že platí stejně pro watchOS, je odhad.
- Číslo 4,9 m pro přesnost GPS mám jen ze sekundárního zdroje [R7]; stránka GPS.gov se mi neotevřela (404 / nedostupná).
- Gorilla paper [R4] jsem otevřel, ale PDF nešlo převést na text; čísla beru z [R3].
- Plné texty WWDC15 sessions o WatchConnectivity a kompresi se nenačetly (vrátila se jen stránka se seznamem videí); proto je necituji.

---

## 7. Zdroje (všechny jsem otevřel)

### Dokumentace Apple [A]

- [A1] Compression – https://developer.apple.com/documentation/compression
- [A2] compression_algorithm – https://developer.apple.com/documentation/compression/compression_algorithm
- [A3] COMPRESSION_LZFSE – https://developer.apple.com/documentation/compression/compression_lzfse
- [A4] COMPRESSION_LZ4 – https://developer.apple.com/documentation/compression/compression_lz4
- [A5] COMPRESSION_ZLIB – https://developer.apple.com/documentation/compression/compression_zlib
- [A6] COMPRESSION_LZMA – https://developer.apple.com/documentation/compression/compression_lzma
- [A7] COMPRESSION_LZBITMAP – https://developer.apple.com/documentation/compression/compression_lzbitmap
- [A8] COMPRESSION_BROTLI – https://developer.apple.com/documentation/compression/compression_brotli
- [A9] COMPRESSION_LZMESH – https://developer.apple.com/documentation/compression/compression_lzmesh
- [A10] COMPRESSION_LZRAVEN – https://developer.apple.com/documentation/compression/compression_lzraven
- [A11] Algorithm (Swift) – https://developer.apple.com/documentation/compression/algorithm ; OutputFilter – https://developer.apple.com/documentation/compression/outputfilter ; NSData.CompressionAlgorithm – https://developer.apple.com/documentation/foundation/nsdata/compressionalgorithm ; compression_encode_buffer – https://developer.apple.com/documentation/compression/compression_encode_buffer(_:_:_:_:_:_:)
- [A12] compression_stream_flags – https://developer.apple.com/documentation/compression/compression_stream_flags
- [A13] WCSession – https://developer.apple.com/documentation/watchconnectivity/wcsession
- [A14] transferFile(_:metadata:) – https://developer.apple.com/documentation/watchconnectivity/wcsession/transferfile(_:metadata:)
- [A15] transferUserInfo(_:) – https://developer.apple.com/documentation/watchconnectivity/wcsession/transferuserinfo(_:)
- [A16] sendMessageData(_:replyHandler:errorHandler:) – https://developer.apple.com/documentation/watchconnectivity/wcsession/sendmessagedata(_:replyhandler:errorhandler:)
- [A17] isReachable – https://developer.apple.com/documentation/watchconnectivity/wcsession/isreachable
- [A18] outstandingFileTransfers – https://developer.apple.com/documentation/watchconnectivity/wcsession/outstandingfiletransfers ; WCSessionFileTransfer – https://developer.apple.com/documentation/watchconnectivity/wcsessionfiletransfer
- [A19] session(_:didReceive:) – https://developer.apple.com/documentation/watchconnectivity/wcsessiondelegate/session(_:didreceive:) ; WCSessionDelegate – https://developer.apple.com/documentation/watchconnectivity/wcsessiondelegate
- [A20] session(_:didFinish:error:) – https://developer.apple.com/documentation/watchconnectivity/wcsessiondelegate/session(_:didfinish:error:)-6dtcu
- [A21] WCError.Code.payloadTooLarge – https://developer.apple.com/documentation/watchconnectivity/wcerror/code/payloadtoolarge ; fileAccessDenied – https://developer.apple.com/documentation/watchconnectivity/wcerror/code/fileaccessdenied ; insufficientSpace – https://developer.apple.com/documentation/watchconnectivity/wcerror/code/insufficientspace ; transferTimedOut – https://developer.apple.com/documentation/watchconnectivity/wcerror/code/transfertimedout
- [A22] Transferring data with Watch Connectivity – https://developer.apple.com/documentation/watchconnectivity/transferring-data-with-watch-connectivity
- [A23] WKWatchConnectivityRefreshBackgroundTask – https://developer.apple.com/documentation/watchkit/wkwatchconnectivityrefreshbackgroundtask
- [A24] startMirroringToCompanionDevice(completion:) – https://developer.apple.com/documentation/healthkit/hkworkoutsession/startmirroringtocompaniondevice(completion:)
- [A25] sendToRemoteWorkoutSession(data:completion:) – https://developer.apple.com/documentation/healthkit/hkworkoutsession/sendtoremoteworkoutsession(data:completion:)
- [A26] workoutSessionMirroringStartHandler – https://developer.apple.com/documentation/healthkit/hkhealthstore/workoutsessionmirroringstarthandler
- [A27] workoutSession(_:didReceiveDataFromRemoteWorkoutSession:) – https://developer.apple.com/documentation/healthkit/hkworkoutsessiondelegate/workoutsession(_:didreceivedatafromremoteworkoutsession:) ; Building a multidevice workout app – https://developer.apple.com/documentation/healthkit/building-a-multidevice-workout-app
- [A28] recoverActiveWorkoutSession(completion:) – https://developer.apple.com/documentation/healthkit/hkhealthstore/recoveractiveworkoutsession(completion:)
- [A29] handleActiveWorkoutRecovery() – https://developer.apple.com/documentation/watchkit/wkapplicationdelegate/handleactiveworkoutrecovery()
- [A30] Running workout sessions – https://developer.apple.com/documentation/healthkit/running-workout-sessions
- [A31] Creating a workout route – https://developer.apple.com/documentation/healthkit/creating-a-workout-route
- [A32] HKWorkoutActivityType.soccer – https://developer.apple.com/documentation/healthkit/hkworkoutactivitytype/soccer
- [A33] CMBatchedSensorManager – https://developer.apple.com/documentation/coremotion/cmbatchedsensormanager ; accelerometerUpdates() – https://developer.apple.com/documentation/coremotion/cmbatchedsensormanager/accelerometerupdates() ; deviceMotionUpdates() – https://developer.apple.com/documentation/coremotion/cmbatchedsensormanager/devicemotionupdates() ; isAccelerometerSupported – https://developer.apple.com/documentation/coremotion/cmbatchedsensormanager/isaccelerometersupported ; startAccelerometerUpdates(handler:) – https://developer.apple.com/documentation/coremotion/cmbatchedsensormanager/startaccelerometerupdates(handler:)
- [A34] CMLogItem.timestamp – https://developer.apple.com/documentation/coremotion/cmlogitem/timestamp ; CMAcceleration – https://developer.apple.com/documentation/coremotion/cmacceleration ; CMSensorRecorder – https://developer.apple.com/documentation/coremotion/cmsensorrecorder
- [A35] desiredAccuracy – https://developer.apple.com/documentation/corelocation/cllocationmanager/desiredaccuracy
- [A36] activityType – https://developer.apple.com/documentation/corelocation/cllocationmanager/activitytype ; CLActivityType.fitness – https://developer.apple.com/documentation/corelocation/clactivitytype/fitness
- [A37] distanceFilter – https://developer.apple.com/documentation/corelocation/cllocationmanager/distancefilter
- [A38] pausesLocationUpdatesAutomatically – https://developer.apple.com/documentation/corelocation/cllocationmanager/pauseslocationupdatesautomatically
- [A39] kCLLocationAccuracyBestForNavigation – https://developer.apple.com/documentation/corelocation/kcllocationaccuracybestfornavigation ; kCLLocationAccuracyBest – https://developer.apple.com/documentation/corelocation/kcllocationaccuracybest
- [A40] allowsBackgroundLocationUpdates – https://developer.apple.com/documentation/corelocation/cllocationmanager/allowsbackgroundlocationupdates
- [A41] CLLocationUpdate – https://developer.apple.com/documentation/corelocation/cllocationupdate ; liveUpdates(_:) – https://developer.apple.com/documentation/corelocation/cllocationupdate/liveupdates(_:) ; LiveConfiguration.fitness – https://developer.apple.com/documentation/corelocation/cllocationupdate/liveconfiguration/fitness
- [A42] FileProtectionType – https://developer.apple.com/documentation/foundation/fileprotectiontype ; .complete – https://developer.apple.com/documentation/foundation/fileprotectiontype/complete ; .completeUnlessOpen – https://developer.apple.com/documentation/foundation/fileprotectiontype/completeunlessopen ; .completeUntilFirstUserAuthentication – https://developer.apple.com/documentation/foundation/fileprotectiontype/completeuntilfirstuserauthentication
- [A43] Encrypting Your App's Files – https://developer.apple.com/documentation/uikit/encrypting-your-app-s-files
- [A44] FileHandle.synchronize() – https://developer.apple.com/documentation/foundation/filehandle/synchronize() ; write(contentsOf:) – https://developer.apple.com/documentation/foundation/filehandle/write(contentsof:) ; seekToEnd() – https://developer.apple.com/documentation/foundation/filehandle/seektoend()
- [A45] Reducing disk writes – https://developer.apple.com/documentation/xcode/reducing-disk-writes
- [A46] URLSessionConfiguration.background(withIdentifier:) – https://developer.apple.com/documentation/foundation/urlsessionconfiguration/background(withidentifier:)
- [A47] isDiscretionary – https://developer.apple.com/documentation/foundation/urlsessionconfiguration/isdiscretionary
- [A48] allowsExpensiveNetworkAccess – https://developer.apple.com/documentation/foundation/urlsessionconfiguration/allowsexpensivenetworkaccess
- [A49] WKURLSessionRefreshBackgroundTask – https://developer.apple.com/documentation/watchkit/wkurlsessionrefreshbackgroundtask
- [A50] TN3135: Low-level networking on watchOS – https://developer.apple.com/documentation/technotes/tn3135-low-level-networking-on-watchos
- [A51] Designing your app for the Always On state – https://developer.apple.com/documentation/watchos-apps/designing-your-app-for-the-always-on-state
- [A52] Analyzing your app's battery use – https://developer.apple.com/documentation/xcode/analyzing-your-app-s-battery-use
- [A53] Measuring your app's power use with Power Profiler – https://developer.apple.com/documentation/xcode/measuring-your-app-s-power-use-with-power-profiler
- [A54] Reducing your app's battery use – https://developer.apple.com/documentation/xcode/reducing-your-app-s-battery-use
- [A55] MetricKit – https://developer.apple.com/documentation/metrickit ; MXMetricManager – https://developer.apple.com/documentation/metrickit/mxmetricmanager
- [A56] WKInterfaceDevice.batteryLevel – https://developer.apple.com/documentation/watchkit/wkinterfacedevice/batterylevel ; isBatteryMonitoringEnabled – https://developer.apple.com/documentation/watchkit/wkinterfacedevice/isbatterymonitoringenabled
- [A57] ProcessInfo.isLowPowerModeEnabled – https://developer.apple.com/documentation/foundation/processinfo/islowpowermodeenabled
- [A58] uploadTask(with:fromFile:) – https://developer.apple.com/documentation/foundation/urlsession/uploadtask(with:fromfile:)

### WWDC [V]

- [V1] WWDC21 – There and back again: Data transfer on Apple Watch – https://developer.apple.com/videos/play/wwdc2021/10003/
- [V2] WWDC21 – Build a workout app for Apple Watch – https://developer.apple.com/videos/play/wwdc2021/10009/
- [V3] WWDC23 – Build a multi-device workout app – https://developer.apple.com/videos/play/wwdc2023/10023/
- [V4] WWDC18 – New Ways to Work with Workouts – https://developer.apple.com/videos/play/wwdc2018/707/
- [V5] WWDC23 – What's new in Core Motion – https://developer.apple.com/videos/play/wwdc2023/10179/
- [V6] WWDC22 – Power down: Improve battery consumption – https://developer.apple.com/videos/play/wwdc2022/10083/

### Apple Support a specifikace [S]

- [S1] Apple Watch – Battery (Ultra 4, Series 12, SE 3) – https://www.apple.com/watch/battery/
- [S2] Apple Watch Series 4 – Technical Specifications – https://support.apple.com/en-us/111984
- [S3] Apple Watch Series 8 – Technical Specifications – https://support.apple.com/en-al/111848
- [S4] About Bluetooth, Wi-Fi, and cellular on your Apple Watch – https://support.apple.com/en-us/109319
- [S5] Apple Platform Security – System security for watchOS – https://support.apple.com/guide/security/system-security-for-watchos-secc7d85209d/web

### Apple Developer Forums [F] (anekdotické, pokud není uvedena odpověď Apple)

- [F1] Trigger data transfer from watchOS when connectivity is restored (odpověď DTS) – https://developer.apple.com/forums/thread/758334
- [F2] WatchConnectivity Background – https://developer.apple.com/forums/thread/766559
- [F3] File transfer issue from iPhone to Watch after iOS 17.5 & WatchOS 10.5 update (odpovědi Apple) – https://developer.apple.com/forums/thread/751623
- [F4] WatchOS 6.1 session:didReceiveFile… – https://developer.apple.com/forums/thread/126295
- [F5] scenePhase change on display cadence change (práh CPU 15 %/60 s) – https://developer.apple.com/forums/thread/764431

### Ostatní [R]

- [R1] lzfse/lzfse (referenční implementace, BSD-3) – https://github.com/lzfse/lzfse
- [R2] Protocol Buffers – Encoding (varint, ZigZag) – https://protobuf.dev/programming-guides/encoding/
- [R3] TigerData – Time-series compression algorithms, explained – https://www.tigerdata.com/blog/time-series-compression-algorithms-explained
- [R4] Pelkonen et al., Gorilla, VLDB 2015 (PDF otevřen, text nešel extrahovat) – https://www.vldb.org/pvldb/vol8/p1816-teller.pdf
- [R5] Blalock et al., Sprintz (abstrakt) – https://arxiv.org/abs/1808.02515
- [R6] Wikipedia – Decimal degrees (tabulka přesnosti; článek má štítek „needs more citations“) – https://en.wikipedia.org/wiki/Decimal_degrees
- [R7] Coordinately – GPS Accuracy Explained (sekundární) – https://www.coordinately.org/learn/gps-accuracy-explained
- [R8] 9to5Mac – Apple Watch Series 4 battery life details (2018) – https://9to5mac.com/2018/09/12/apple-watch-series-4-iphone-xs-battery-life/
- [R9] Running with Miles – Apple Watch Ultra 2, 50 mil (anekdotické) – https://runningwithmiles.boardingarea.com/i-ran-a-50-mile-ultra-testing-the-new-apple-watch-ultra-2-heres-how-it-did/
- [R10] DC Rainmaker – Apple Watch Ultra lower-power HR/GPS mode (2022, anekdotické) – https://www.dcrainmaker.com/2022/10/apple-watch-ultra-lower-power-hr-gps-mode.html
- [R11] Pavel Shadrin – Getting High-Frequency Tennis Motion Data from Apple Watch (anekdotické) – https://pavelshadrin.hashnode.dev/getting-high-frequency-tennis-motion-data-from-apple-watch
- [R12] Tamtéž, Part 2 – https://hackernoon.com/getting-hiqh-frequency-tennis-motion-data-from-apple-watch-part-2
- [R13] tennis-tracker (README, anekdotické) – https://github.com/souravsubudhi36/tennis-tracker
- [R14] footballwatchos (README, anekdotické) – https://github.com/prateekranka/footballwatchos
- [R15] madegood PR #167 – Send large recording files in parts (anekdotické) – https://github.com/esaueng/madegood/pull/167
- [R16] parso-tonearm issue #316 – stalled WatchConnectivity transfer (anekdotické) – https://github.com/johnarleyburns/parso-tonearm/issues/316
- [R17] recly PR #22 – Apple Watch recordings without opening the iPhone app (anekdotické, autor sám píše „not verified“) – https://github.com/rokrokss/recly/pull/22
- [R18] RunPlan – The iPhone–Watch Sync War Story (anekdotické) – https://www.runplan.app/blog/iphone-watch-sync-war-story
