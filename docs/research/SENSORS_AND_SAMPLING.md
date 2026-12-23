# Football Buddy – co a jak často lze měřit během tréninku

*Rešerše k 28. 11. 2026. Cílová platforma: Apple Watch Series 4+ (watchOS 10+), iPhone iOS 17+, build Xcode 26.6 (později Xcode 27). Navazuje na [SPORTS_SCIENCE.md](SPORTS_SCIENCE.md); jeho odkazy ve tvaru `SPORTS_SCIENCE.md [Rxx]` mají vlastní číslování.*

**Legenda**
- **[ověřeno]** = tvrzení jsem četl v otevřeném primárním zdroji (dokumentace Apple, bílá kniha, přepis WWDC, odpověď Apple DTS, studie).
- **[odvozeno]** = můj závěr z ověřených faktů, nikde výslovně nenapsaný.
- **[anekdotické]** = jediný příspěvek na fóru nebo jediný blog, bez potvrzení od Apple.
- *Jistota: vysoká / střední / nízká* = jak moc bych na tvrzení stavěl produktové rozhodnutí.
- Odkazy `[D..]` jsou dokumenty Apple, `[F..]` vlákna Apple Developer Forums, `[W..]` weby třetích stran, `[P..]` odborné články, `[L..]` pravidla. Seznam je na konci; jsou v něm jen zdroje, které jsem skutečně otevřel.

---

## Shrnutí

1. **Během tréninku dostane aplikace třetí strany z hodinek jen tepovou frekvenci, GPS a pohybové senzory.** HRV, SpO2, dechová frekvence, teplota ani EKG se během `HKWorkoutSession` neměří a není API, které by měření spustilo. Apple DTS: HRV, dechová frekvence a teplota „are not workout metrics“; dechovou frekvenci hodinky měří jen ve spánku a „I don't see any way to tell an Apple Watch that the body is asleep“ [F1]. *Jistota: vysoká.*
2. **Tep přichází zhruba jednou za 5 s a rychleji to nejde.** Bílá kniha Apple: během tréninku hodinky „attempt to report one heart rate every five seconds“ [D1]. Apple DTS (podzim 2026): „There is currently no API that can have the frequency go even higher“ a mimo HealthKit k tepu jiné API není [F2]. `HKAnchoredObjectQuery` čte stejné úložiště, víc vzorků nedá. *Jistota: vysoká.*
3. **HRV z hodinek vzniká jen v klidu,** buď na pozadí (výchozí interval 4 h, 2 h se zapnutými upozorněními na nepravidelný rytmus, 15 min s AFib History), nebo během sezení Dýchání (Breathe) v aplikaci Všímavost. K hodnotě SDNN ukládá Apple i řadu jednotlivých úderů (`HKHeartbeatSeriesSample`) [D1]. Series 12 a Ultra 4 (září 2026) měří HRV až každých 5 min v klidu a watchOS 27 přidává `heartRateVariabilityRMSSD` [D3, D11, D2]. Během hry to nepomůže. *Jistota: vysoká.*
4. **Oficiální cesta k surovým datům existuje jen pro výzkum.** SensorKit (iOS 14+, data i z hodinek, včetně PPG od iOS 17.4 a EKG) vyžaduje soukromý entitlement, schválenou výzkumnou studii s etickou komisí a data drží 24 h [D27–D32]. Pro spotřebitelskou aplikaci to nepřipadá v úvahu. Soukromá API zakazuje licenční smlouva (3.3.1) i App Review 2.5.1 [D36, D37]. *Jistota: vysoká.*
5. **Jediný praktický způsob, jak získat tep po 1 s a RR intervaly během fotbalu, je hrudní pás přes Bluetooth přímo v naší watchOS aplikaci.** Během aktivní `HKWorkoutSession` aplikace běží na pozadí a spojení drží [D19, F4]. Standardní charakteristika Heart Rate Measurement nese RR intervaly s rozlišením 1/1024 s [W12]. Že to funguje, dokazuje WorkOutDoors (HRV z pásu, limit 2 BLE spojení) [W3]. Polar BLE SDK watchOS oficiálně nepodporuje [W5, W8]. *Jistota: vysoká pro technickou proveditelnost, střední pro spolehlivost v kontaktu a v okrajovém dosahu.*
6. **Ostatní aplikace (HRV4Training, Athlytic, Bevel, Welltory, Training Today) HRV během tréninku z hodinek neměří.** Čtou noční a klidové hodnoty z Apple Health, vyzývají k ranní minutě Dýchání, měří kamerou telefonu nebo hrudním pásem [W13–W19]. *Jistota: vysoká.*
7. **Z 5s tepu lze legitimně spočítat TRIMP, čas v zónách a vlastní zotavení tepu (HRR), pokud workout po konci zápasu ještě 1–2 min poběží.** HRV ani dechovou frekvenci z něj spočítat nelze: obě potřebují jednotlivé údery nebo průběh signálu, 5s průměr je nemá [D1, D10, P2]. *Jistota: vysoká.*
8. **Pozor na watchOS 27:** vývojáři hlásí výpadky tepu během workoutů, i u WorkOutDoors na Series 12; externí pás přitom fungoval [F3]. *[anekdotické], jistota nízká až střední.* Aplikace by měla mezery v tepu detekovat a ukazovat.

### Přehledová tabulka

| Signál | Co Apple dělá sám | Co dostane naše aplikace během tréninku | Jak často | Obchvat | Jistota |
|---|---|---|---|---|---|
| Tepová frekvence | Na pozadí v klidu pokus o 1 hodnotu / 5 min; Series 12 a Ultra 4 až každých 5 s celý den; při workoutu 1 hodnota / 5 s [D1, D3] | `heartRate` vzorky přes `HKLiveWorkoutBuilder` | ~1 / 5 s; rychleji nelze [F2]; latence nedokumentována | BLE hrudní pás: 1 Hz + RR [W6, W12] | vysoká |
| HRV / RR intervaly | Tachogram jen v klidu: výchozí 1× / 4 h (2 h s IRN, 15 min s AFib History), Dýchání ≥ 1 min; SDNN + řada úderů v HealthKitu [D1]; Series 12/Ultra 4 až 1× / 5 min v klidu [D3, D2] | **Nic.** Lze jen číst starší SDNN a `HKHeartbeatSeriesSample` | – | BLE pás (RR); ranní Dýchání; noční data | vysoká |
| SpO2 | Series 6+ (ne SE): občas na pozadí v klidu, na vyžádání 15 s v klidu; US kusy od 18. 1. 2024 počítá iPhone [D7, D6] | **Nic.** Jen čtení `oxygenSaturation` | – | žádný schválený | vysoká |
| Dechová frekvence | Jen ve spánku [F1] | **Nic** | ~1× za noc *[odvozeno]* | výzkumné pásy s tenzometrem [P3]; prakticky nic | vysoká |
| Teplota zápěstí | Series 8+ a Ultra; jen ve spánku, 1 hodnota za noc, jen ke čtení [D14] | **Nic** | 1× za noc | žádný | vysoká |
| EKG | Aplikace EKG na vyžádání (prst na korunce), Series 4+ kromě SE, Ultra [D2] | **Nic.** `HKElectrocardiogram` jen ke čtení [D17] | – | Polar H10 EKG 130 Hz přes vlastní protokol Polar [W6, W11]; na watchOS neověřeno | vysoká |
| VO2max | Odhad jen po venkovní chůzi, běhu a turistice [D15] | Z fotbalu **nic** | – | vlastní test (submax. běh, Yo-Yo); zápis s `HKMetadataKeyVO2MaxTestType` [D15, D16] | vysoká |
| Zotavení TF (HRR) | „Cardio recovery“: 3 min po konci workoutu, *predikce* 60s HRR při 85 % TFmax, strop 55 bpm [D1]; `HKLiveWorkoutBuilder` vzorek ukládá automaticky [D22] | Vlastní HRR z 5s tepu, pokud session běží i po hře | rozlišení ~5 s | pás: 1 Hz | střední |
| Klidová TF | 1 hodnota denně, na konci dne [D1] | čtení | 1× / den | – | vysoká |
| GPS | – | `CLLocation` | ~1 Hz, Apple rychlost negarantuje [F11, F12] | Ultra (všechny generace) dvoufrekvenční [W20, W23, D39, D40] | vysoká (dvoufrekvenční), střední (rychlost 1 Hz) |
| Pohyb | – | `CMMotionManager` ≤ 100 Hz (všechny); `CMBatchedSensorManager` 800 Hz akcelerometr, 200 Hz device motion (Series 8, Ultra a novější, jen ve workoutu); `CMSensorRecorder` 50 Hz [D24, D26] | jak uvedeno; batch 1× / s | – | vysoká |

---

## 1. Co aplikace třetí strany získá během tréninku, jak často a s jakou latencí

### 1.1 Tepová frekvence

- **Měření:** Apple Watch má tři tepové algoritmy. *Foreground* dává 1 bpm „every five seconds“ a běží v aplikaci Tep a během workoutů. *Background* hlásí v klidu 1 hodnotu „every 5 minutes“. *Tachogram* měří intervaly mezi pulzy pro HRV. Rozsah je 30–210 bpm [D1]. Během workoutů svítí zelené LED, na pozadí infračervené [D1]. V režimu „extended workout“ hodinky LED střídavě vypínají a rozestupy mezi vzorky se mohou prodloužit [D1]. **[ověřeno]** *Jistota: vysoká.*
- **Co dostane aplikace:** dokumentace Apple: „all workout sessions generate high-frequency heart rate samples“ a delegát `HKLiveWorkoutBuilderDelegate` se volá „whenever the builder receives a new sample“ [D19]. V praxi to znamená ~1 vzorek za 5 s. Vývojář na podzim 2026 naměřil medián rozestupu ~5 s na iPhonu s AirPods Pro 3 a Apple DTS potvrdil, že se stejný mechanismus týká Apple Watch: „When an active `HKWorkoutSession` is running, the system already measures the heart rate at a high frequency. There is currently no API that can have the frequency go even higher.“ a „Other than HealthKit, the system doesn't provide any other API to access the heart rate data“ [F2]. Stejná pozorování (~5 s, nelze změnit) se na fórech opakují od watchOS 2 [F8, F10]. **[ověřeno]** *Jistota: vysoká.*
- **`HKAnchoredObjectQuery` víc vzorků nedá.** Čte stejné úložiště HealthKitu, do kterého zapisuje systém; jiný kanál k tepu Apple nemá [F2]. **[odvozeno]** *Jistota: vysoká.* Hodí se ale na čtení jednotlivých vzorků s vlastními časy `startDate`/`endDate`, zatímco `statistics(for:)` vrací agregace. Pro výpočty (HRR, TRIMP) ukládat vzorky s jejich časovými značkami, ne čas doručení.
- **Latence:** Apple ji nedokumentuje. Z konstrukce (jedna hodnota za 5s okno) plyne zpoždění aspoň několika sekund plus doručení. **[odvozeno]** *Jistota: nízká až střední.* Starší neoficiální odpověď na fóru (2020) uváděla, že tep se z hodinek přenáší „every few seconds“, ostatní data až „up to 30 minutes later“ [F14]. **[anekdotické]**
- **Novinky 2026:** Series 12 a Ultra 4 měří tep „every five seconds, all day long“ [D3, D4]. Během workoutu to rychlost nemění, ta je 5 s i u starších hodinek [D1]. Elektrický senzor (prst na Digital Crown) dává v aplikaci Tep „a measurement every second instead of every 5 seconds“ [D2]. API pro třetí strany k tomu není a při hře je to nepoužitelné. **[ověřeno]**
- **Archivace:** HealthKit může u **first-party** workoutů starších „a few months“ vzorky tepu sloučit („condensed and/or coalesced“), statistiky ale zůstávají stejné [D8, D9]. Naše workouty se to netýká, zápasová data si ale stejně ukládat i ve vlastním úložišti. **[ověřeno]**
- **Riziko watchOS 27:** vlákno FB24834050: na Series 10 s watchOS 27.0.1 přišel ve workoutu jeden vzorek a pak už nic; stále se to opakuje na 27.2. Druhý vývojář hlásí na Series 12 1–2minutové výpadky ve WorkOutDoors i v aplikaci Workout, přičemž BLE pás fungoval. Apple neodpověděl [F3]. **[anekdotické]** *Jistota: nízká až střední.*

### 1.2 HRV a RR intervaly (`HKHeartbeatSeriesSample`, `HKHeartbeatSeriesQuery`)

- **Kdy Apple měří:** tachogram vzniká „while the user is still“, příležitostně na pozadí a vždy během sezení Dýchání (Breathe) v aplikaci Všímavost (≥ 1 min). Při sezení Dýchání se do HealthKitu zapíše „estimated HRV and a tachogram“. Sezení Reflect používá foreground algoritmus a tachogram nevytváří [D1]. Výchozí interval na pozadí je „every four hours, increasing to two hours or 15 minutes“ se zapnutými upozorněními na nepravidelný rytmus, resp. AFib History [D1]. **[ověřeno]** *Jistota: vysoká.*
- **Co se ukládá:** SDNN (`heartRateVariabilitySDNN`, „The system automatically records samples on Apple Watch“ [D10]) a podle bílé knihy „SDNN is stored alongside the sequence of individual beat-to-beat measurements, used to calculate other HRV metrics“ [D1]. Aplikace si tedy může z `HKHeartbeatSeriesSample` přes `HKHeartbeatSeriesQuery` sama spočítat RMSSD. Tím se zodpovídá otevřená otázka v `SPORTS_SCIENCE.md` (kap. 2.7 a 10). **[ověřeno]** *Jistota: vysoká.*
- **Workout HRV nespustí.** Workout používá foreground algoritmus (bpm po 5 s), ne tachogram [D1]. Apple DTS: HRV „is not a workout metric“ [F1]. Dotazy vývojářů, zda lze ve vlastní workout aplikaci zachytit řady úderů, zůstaly bez odpovědi; data viděli jen ze sezení Dýchání a z měření na pozadí [F6, F7]. Marco Altini (HRV4Training): „no third-party app can control the Apple Watch or take an HRV reading“ [W14]. **[ověřeno]** pro dílčí výroky, **[odvozeno]** pro závěr. *Jistota: vysoká.*
- **Novinky 2026:** Series 12 a Ultra 4 měří HRV „as often as every five minutes — 24x more frequently“ [D3]. Aplikace Tep na nich ukazuje „Recovery HRV“ a „HRV is sampled while you're still“ [D2]. HealthKit má nový identifikátor `heartRateVariabilityRMSSD` (iOS/watchOS 27.0; stránka dokumentace je zatím bez popisu) [D11]. **Na Xcode 26.6 symbol není dostupný, potřeba je SDK 27.** **[odvozeno]** z „introduced 27.0“. Athlytic i Bevel uvádějí, že na Series 12/Ultra 4 čtou nativní RMSSD [W15, W19]. **[ověřeno]** pro výroky Apple, ostatní jsou tvrzení výrobců aplikací.
- **Zápis vlastních RR:** `HKHeartbeatSeriesBuilder` (iOS 13+, watchOS 6+) umožňuje zapsat řadu úderů z vlastního zdroje: `addHeartbeatWithTimeInterval(sinceSeriesStartDate:precededByGap:completion:)`, `finishSeries`, limit `maximumCount` (hodnotu stránka neuvádí) [D12]. **[ověřeno]** Použití: RR z hrudního pásu.
- **AFib History jako „hack“:** Athlytic zmiňuje, že ho někteří zapínají kvůli častějšímu měření HRV [W15]. Bílá kniha ale funkci určuje „for adult users with a diagnosis of AFib“ [D1]. **Football Buddy nesmí doporučovat zapnout zdravotní funkci určenou pro diagnostikované pacienty.** **[odvozeno]**

### 1.3 SpO2 (okysličení krve)

- Series 6 a novější a všechny Ultra; „not supported on Apple Watch SE“. Měření na pozadí probíhá „occasionally“, obvykle v klidu; měření na vyžádání vyžaduje 15 s klidu; pohyb měření znemožní [D7]. U amerických kusů koupených od 18. 1. 2024 (díly LW/A, LS/A) se výpočet dělá na iPhonu [D7, D6]. **[ověřeno]**
- Aplikace může číst `oxygenSaturation` [D18]. **API pro spuštění měření neexistuje** a během hry by měření kvůli pohybu stejně selhalo. **[odvozeno]** z absence API a požadavku na klid. *Jistota: vysoká.*
- Series 4, 5 a SE SpO2 nemají [D7].

**Co s tím aplikace dělá (23. 12. 2026).** Karta „Okysličení krve“ v Regeneraci a řádek před výkopem v den zápasu (`BloodOxygen.swift`, demo obrazovka `bloodoxygen`): poslední hodnota mimo spánek s časem, obvyklé rozmezí (42 dní, nejméně 7 dní s hodnotou, medián ± 1,4826 × MAD, nejméně ±0,5 %; volba návrhu), průměr z poslední noci a návod, jak se změřit v aplikaci Apple. Hodnota nevstupuje do připravenosti ani zátěže a neříká „jsi připravený“ ani „nehraj“.

- Apple: většina lidí má 95–100 %, někdo má běžně méně, ve spánku bývá o něco níž, měření není pro lékařské účely. [Apple Support 120358, *How to use the Blood Oxygen app on Apple Watch*](https://support.apple.com/en-us/120358). Nízká hodnota = pod 95 % (volba návrhu, ne diagnostický práh; vlastní obvyklé rozmezí je užší než chyba hodinek, proto se s ním neporovnává). Karta pak nabídne: sedět v klidu se zahřátou rukou a utaženým řemínkem a po minutě či dvou změřit znovu. Novější hodnota do 30 minut po nízké se ukáže vedle ní bez tvrzení o příčině. Před zápasem připomene rozcvičku (ne v den nemoci nebo po varování z deníku bolesti). Řádek v den zápasu je jen při dnešním měření; k měření před zápasem aplikace nevyzývá.

**„Změřit, prodýchat se, změřit znovu a hrát líp“: podklady to nepodporují (rešerše plných textů 23. 12. 2026).** Studii přímo tohoto postupu jsme nenašli.

- **Hodinky:** metaanalýza Series 6–8 (n = 969) má průměrnou odchylku −0,04 a meze shody −4,01 až +3,94 bodu ([PMC12823594](https://pmc.ncbi.nlm.nih.gov/articles/PMC12823594/)). U 38 zdravých lidí ukázaly pod 95 % ve 14 % měření, běžný oxymetr jednou ([PMC10082785](https://pmc.ncbi.nlm.nih.gov/articles/PMC10082785/)). Ojedinělých 92–94 % u zdravého člověka je tedy spíš chyba měření. *Jistota: střední až vysoká.* Naopak ani běžná hodnota nedostatek kyslíku nevylučuje.
- **Dýchání a číslo u hladiny moře:** z 98,37 na 98,90 % při 6 deších za minutu, n = 17 ([PMC3655580](https://pmc.ncbi.nlm.nih.gov/articles/PMC3655580/)). Ve výšce 80,2 → 89,5 % ([PMC3495772](https://pmc.ncbi.nlm.nih.gov/articles/PMC3495772/)), na nížinu to přenést nejde. *Jistota: vysoká, že je efekt malý.*
- **Hyperventilace před výkonem:** souhrn krátkodobých zásahů g = 0,06 (−0,02 až 0,14), k = 20 ([Laborde et al.](https://eprints.bournemouth.ac.uk/38164/)); opakované sprinty beze změny a lidem bylo hůř, n = 36 ([PMC13327302](https://pmc.ncbi.nlm.nih.gov/articles/PMC13327302/)). Proti tomu Wingate 12,7 proti 11,9 W/kg, n = 17, bez zaslepení ([PMC12219970](https://pmc.ncbi.nlm.nih.gov/articles/PMC12219970/)). Se zádržemi (Wim Hof) kleslo SpO2 na 60 % a sprinty se nezlepšily ([PMC8424088](https://pmc.ncbi.nlm.nih.gov/articles/PMC8424088/)). Aplikace hyperventilaci ani zádrže nenabízí. *Jistota: střední.*
- **Pomalé dýchání:** pět minut burpees beze změny výkonu, méně chyb v testu pozornosti ([PMC6715106](https://pmc.ncbi.nlm.nih.gov/articles/PMC6715106/)). Nabízí se jen ke zklidnění, odděleně od čísla. *Jistota: nízká až střední.*
- **Rozcvička** má na sprint silnější oporu: 8 minut 1,78 → 1,72 s na 10 m, 25 minut zhoršení 1,71 → 1,78 s, n = 15 ([PMC6561232](https://pmc.ncbi.nlm.nih.gov/articles/PMC6561232/)). Přímé srovnání s dýcháním jsme nenašli.
- Měření na pozadí mimo okno spánku se počítá jako mimo spánek; zdřímnutí, které Zdraví nevede jako noc, se od bdění neodliší.

### 1.4 Dechová frekvence

- „An Apple Watch only collects `.respiratoryRate` ... samples during sleep“, protože jde o jemné pohyby zápěstí detekovatelné jen ve spánku. Hodinkám nelze „říct“, že uživatel spí [F1, Apple DTS 2024]. **[ověřeno]** *Jistota: vysoká.*
- Aplikace smí zapisovat vlastní vzorky `respiratoryRate`, pokud je změří jinak [F1].

### 1.5 Teplota zápěstí / kůže

- `appleSleepingWristTemperature`: Series 8 a Ultra (podle srovnávací stránky Apple i SE 3) [D14, D40]; měří „every five seconds overnight during sleep“, ale do HealthKitu ukládá **jednu** hodnotu za noc korigovanou na prostředí; vyžaduje režim Spánek; „These samples are read-only“ [D14]. **[ověřeno]**
- `.bodyTemperature` hodinky nezapisují nikdy, jen uživatel nebo jiná zařízení [F1]. Teplotu kůže za běhu žádné API nedává (SensorKit `wristTemperature` je také „while the user sleeps“ [D28]). *Jistota: vysoká.*

### 1.6 EKG

- Aplikace EKG: Series 4+ kromě SE, všechny Ultra [D2]. „HealthKit provides read-only access to electrocardiogram (ECG) data saved by Apple Watch.“ [D17]. Záznam vyžaduje prst na korunce. **Aplikace třetí strany EKG spustit nemůže** (API pro záznam v dokumentaci není). **[ověřeno]** pro read-only, **[odvozeno]** pro „nelze spustit“. *Jistota: vysoká.*

### 1.7 VO2max

- „The system can generate VO2max samples after an outdoor walk, outdoor run, or hiking workout“, na rovném terénu (sklon < 5 %), s dobrým GPS a tepem a s TF ≳ 130 % klidové; rozsah 14–60 ml/kg/min; ne z prvního workoutu [D15]. Workout `soccer` tedy VO2max nevytvoří. **[ověřeno]** pro podmínky, **[odvozeno]** pro fotbal. *Jistota: vysoká.*
- Aplikace smí zapisovat vlastní VO2max s `HKMetadataKeyVO2MaxTestType` [D15]; typy `maxExercise`, `predictionSubMaxExercise`, `predictionNonExercise`, `predictionStepTest` [D16]. Pozor na App Review 5.1.3(ii), viz kap. 5.

### 1.8 Zotavení tepové frekvence (HRR)

- Apple: po konci „user-initiated workout“ běží foreground algoritmus ještě 3 min a z dat vzniká „cardio recovery“. Jde o **predikci** 60s HRR po submaximální zátěži na 85 % predikované TFmax se stropem 55 bpm, ne o surový rozdíl tepů [D1]. **[ověřeno]**
- WWDC22: „When using `HKLiveWorkoutBuilder` on Apple Watch, a heart rate recovery sample, along with its surrounding context, is automatically saved in HealthKit after a workout.“ Aplikace ho může i sama zapsat (`heartRateRecoveryOneMinute`, metadata typu testu a délky aktivity) [D22, D13]. **[ověřeno]**
- **Neověřeno:** zda systém vzorek vytvoří i pro typ `soccer`. Weby třetích stran tvrdí, že jen pro venkovní chůzi, běh a turistiku, ale nejsou zdrojem Apple. *Jistota: nízká.* Ověřit na zařízení.

### 1.9 GPS

- **Rychlost:** Apple DTS (2024): „The update rate of the GPS module in iOS devices is 1Hz“ a varuje, ať aplikace nepovažuje převzorkovaná data za skutečná [F12]. Jiný inženýr Apple (2023): „the Core Location API does not commit to a particular update rate“ [F11]. Pro hodinky Apple číslo neuvádí; 1 Hz je **[odvozeno]** z iOS. *Jistota: střední.* Doporučení Apple: měřit skutečný rozestup a `horizontalAccuracy` za běhu [F11].
- **Dvoufrekvenční GPS (L1 + L5)** mají jen Ultra: Ultra 4 „Precision dual-frequency GPS“ [D39]; srovnávací stránka uvádí L1+L5 u Ultra 3 a 4 [D40]; podle Apple (tisková zpráva k Ultra, 9/2022) má dvoufrekvenční L1 + L5 už Ultra 1 [W23] a podle the5krunner všechny Ultra od první generace [W20]. Series/SE ji nemají. „Precision L1 GPS“ mají Series 10, 11 a 12 [D38, D40]. **[ověřeno]** pro všechny Ultra (Apple); *jistota vysoká.*
- **Přesnost polohy (ne jen rychlosti), rešerše 12/2026:** šest hodinek proti geodetickému přijímači (pěší trasa): na otevřené louce průměrná odchylka asi 2,5 m, nejlepší Apple Watch SE 2 s 1,46 m; v uliční „soutěsce“ mezi budovami 6,7–13 m a místy přes 25 m [W21]. U Garminu byla směrodatná odchylka 1,2 m při RMSE 2,8 m, tedy chyba je hlavně pomalu se měnící posun, ne šum [W22]. Pro nás: poloha z hodinek je pod otevřeným nebem v řádu metrů, u budov v řádu desítek metrů; průměrování bodů na místě posun neodstraní. *Jistota: střední (malé studie, jiné hodinky).*
- Omezení 1 Hz GPS u sprintů a krátkých úseků popisuje `SPORTS_SCIENCE.md [R70]`.

### 1.10 Pohyb (CoreMotion)

| API | Rychlost | Hodinky | Podmínky | Zdroj |
|---|---|---|---|---|
| `CMMotionManager` | max. 100 Hz, po vzorcích, nízká latence | všechny | i mimo workout | [D24] |
| `CMBatchedSensorManager` | akcelerometr 800 Hz, device motion 200 Hz; „a batch of data per second“ | „Apple Watch Series 8 and Ultra“ (WWDC23); novější modely jsou pravděpodobné, ale ověřit za běhu přes `isAccelerometerSupported` / `isDeviceMotionSupported` | watchOS 10+; „you need to have an active HealthKit workout session to get data“ | [D24, D25] |
| `CMSensorRecorder` | akcelerometr 50 Hz | watchOS 2+ | nahrává i když je aplikace pozastavená; max. 12 h; data dostupná až 3 dny | [D26] |

- **[ověřeno]** *Jistota: vysoká.* Na Series 4–7 je tedy strop 100 Hz.
- Prakticky: autor tenisového projektu musel kvůli objemu posílat 800Hz data na iPhone po jednotlivých dávkách [W2]. **[anekdotické]** V betě watchOS 10 vracelo API chybu `CMErrorDomain 109`, ve finální verzi už fungovalo [F13]. **[anekdotické]**
- Na pozadí watchOS při nadměrném využití CPU aplikaci se session pozastaví („watchOS may suspend it“) [D19]. Zpracování 800 Hz proto dělat dávkově a jednoduše.

### 1.11 Klidová TF a další denní hodnoty

- Klidová TF: „a single daily resting heart rate published to HealthKit at the end of the day“; průměrná tepová frekvence při chůzi také jednou denně [D1]. **[ověřeno]**
- Aplikace Vitals (watchOS 11) ukazuje noční metriky a upozorní, když jsou dvě a více mimo běžné pásmo [D5].

---

## 2. Existuje schválená cesta k surovým nebo častějším datům?

### 2.1 SensorKit

- **Platforma:** iOS/iPadOS 14+ (Mac Catalyst volání ignoruje). Na watchOS framework není; data z hodinek čte iPhone („from sensors on an iPhone, or paired Apple Watch“) [D27, D28]. **[ověřeno]**
- **Senzory (`SRSensor`):** mimo jiné `accelerometer`, `rotationRate`, `heartRate`, `photoplethysmogram`, `electrocardiogram`, `wristTemperature` („while the user sleeps“), `onWristState`, `pedometerData`, `ambientPressure`, `sleepSessions` [D28]. `SRPhotoplethysmogramSample` (iOS 17.4+) obsahuje optické vzorky, akcelerometr a teplotu; `usage` rozlišuje `foregroundHeartRate`, `deepBreathing`, `foregroundBloodOxygen`, `backgroundSystem` [D30]. **[ověřeno]** Vzorkovací frekvence PPG/EKG v dokumentaci není. Ze seznamu `usage` lze usoudit, že PPG vzniká jen při měřeních, která spouští systém nebo funkce Apple. Zda se zachytí i během workoutu třetí strany, nevím. **[odvozeno]** *Jistota: nízká.*
- **Zpoždění:** „SensorKit places a 24-hour holding period on newly recorded data before an app can access it.“ Data jsou dostupná jen od chvíle, kdy aplikace zavolá `startRecording()` [D29]. **[ověřeno]**
- **Schválení:** entitlement `com.apple.developer.sensorkit.reader.allow` „required by your app's preapproved research study“ [D27, D31]. Žádá se vyplněným formulářem výzkumného návrhu na sensorkitrequest@apple.com. Distribuční entitlement přijde až po schválení IRB nebo obdobné etické komise. Držitelem musí být výzkumník, instituce nebo firma, aplikace musí jít pod jejich účtem a projít běžnou App Review [D32]. **[ověřeno]**
- **Závěr pro Football Buddy:** nepoužitelné. Jde o výzkum, ne o spotřebitelskou funkci; data přicházejí se zpožděním 24 h; každý uživatel by musel být účastníkem studie. Apple DTS v roce 2026 na dotaz po „health monitoring“ entitlementu odkázal jen na SensorKit pro výzkum [F5]. *Jistota: vysoká.*

### 2.2 Další frameworky a entitlementy

- **Entitlement pro „health monitoring“ neexistuje:** Apple DTS (březen 2026): „No, I don't think we have any entitlement for health monitoring.“ DTS dále upozornil, že spouštět `HKWorkoutSession` v aplikaci, která necvičí, jen kvůli běhu na pozadí, „risks an App Review rejection“ [F5]. **[ověřeno]** Pro Football Buddy problém není, trénink je legitimní workout.
- **`WKExtendedRuntimeSession`:** typy self care (10 min), mindfulness (1 h), physical therapy (1 h, na pozadí), smart alarm (30 min, „monitor the user's heart rate and motion“). Pro náročnou aktivitu Apple doporučuje `HKWorkoutSession` [D35]. Častější tep ani HRV žádný typ nedává. **[ověřeno]**
- **Veřejné cesty k častějším datům:** `CMBatchedSensorManager` (800/200 Hz ve workoutu) a `CMSensorRecorder` (50 Hz, až 12 h) [D24–D26]. Pro tep a ostatní vitální funkce veřejná cesta neexistuje [F2].
- **Zrcadlení workoutu na iPhone:** `HKWorkoutSession.startMirroringToCompanionDevice` (watchOS 10+) pošle běžící session do aplikace na iPhonu [D20]. Data tím nepřibudou, jen se dají ukazovat na telefonu u lajny. **[ověřeno]**

### 2.3 Co říkají pravidla Apple

- **Licenční smlouva (DPLA), 3.3.1 „APIs, Functionality, and User Interface“:** „Applications may only use Documented APIs in the manner prescribed by Apple and must not use or call any private APIs.“ HealthKit a Motion & Fitness API smí sloužit jen „health, motion, and/or fitness purposes“ a data nesmí jít inzerentům ani datovým brokerům [D37]. **[ověřeno]**
- **App Review 2.5.1:** „Apps may only use public APIs ... HealthKit should be used for health and fitness purposes“ [D36]. **[ověřeno]**
- **App Review 1.4.1:** „apps that claim to take x-rays, measure blood pressure, body temperature, blood glucose levels, or blood oxygen levels using only the sensors on the device are not permitted“; tvrzení o přesnosti musí mít doložená data a metodiku [D36]. **[ověřeno]** Důsledek: netvrdit, že aplikace sama měří SpO2, teplotu nebo „stres“. Čtení hodnot Apple z HealthKitu je něco jiného. **[odvozeno]**
- **App Review 5.1.3(ii):** „Apps must not write false or inaccurate data into HealthKit“ [D36]. Vlastní odhady (VO2max, dechová frekvence) do HealthKitu zapisovat jen tehdy, když jsou metodicky obhajitelné a správně označené. **[odvozeno]**
- **App Review 2.5.4:** služby na pozadí jen pro zamýšlený účel [D36].

**Závěr:** pro spotřebitelskou aplikaci neexistuje schválená cesta k častějším datům z vlastních senzorů hodinek (tep, HRV, SpO2, teplota, dech). *Jistota: vysoká.*

---

## 3. Externí senzory (hrudní pás, pažní senzor)

### 3.1 Funguje BLE pás přímo ve watchOS aplikaci během workoutu?

**Ano.** **[ověřeno]** z několika zdrojů, *jistota: vysoká.*

- Core Bluetooth na watchOS: „You can only connect to Bluetooth devices while your app is in the foreground or during a background session.“ Při odchodu z aplikace se spojení ukončí. Nové zařízení se musí poprvé najít v popředí; na pozadí aplikace nové periferie neskenuje, jen se připojuje ke známým [D33].
- Během aktivní `HKWorkoutSession` aplikace „continues to run in the background“ a dostává data ze senzorů [D19]. Vývojář s aktivní `HKWorkoutSession` popisuje BLE spojení stabilní celé hodiny; `bluetoothd` aplikaci vedl jako `background-running` [F4]. **[anekdotické]** jako popis, ale s logy.
- **Limit spojení:** WWDC22: „there is a limit of two Bluetooth connections for each app“ [D34]. WorkOutDoors píše přísněji: „a limit of 2 bluetooth connections in total across all third party apps“, do kterého se nepočítají sluchátka a pásy spárované přes watchOS [W3]. Zdroje se v rozsahu limitu liší; prakticky počítat s **max. 2 senzory** a s tím, že je může blokovat jiná aplikace. *Jistota: vysoká, že limit je 2.*
- **Zmenšený dosah pro opětovné připojení:** „If your device is on the edge of Bluetooth range and repeatedly disconnects ..., the reconnection range will be reduced“ [D34]. Vývojář v roce 2026 doložil, že se omezení uplatní i během workoutu (po 5 timeoutech v okně ~5,8 h; vyřešilo ho jen vypnutí a zapnutí Bluetooth) a Apple to prošetřuje [F4]. **[anekdotické]** U pásu na hrudi a hodinek na zápěstí téhož hráče je vzdálenost malá, takže riziko je nízké. **[odvozeno]**
- **Důkaz z praxe:** WorkOutDoors připojuje BLE senzory (tep, kadence, tempo, výkon) přímo na hodinkách [W4] a jako hlavní výhodu proti párování přes watchOS uvádí, že „can read heart rate variability (HRV) from sensors that provide it“ [W3].

### 3.2 Standardní Heart Rate Measurement a RR intervaly

- Služba Heart Rate (0x180D), charakteristika Heart Rate Measurement (0x2A37): bit 0 příznaků určuje formát tepu (UINT8/UINT16), bit 4 přítomnost RR. RR jsou `uint16` s „Resolution of 1/1024 second“ a jedna notifikace jich může nést víc, nejstarší první [W12]. **[ověřeno]** (kopie XML definice Bluetooth SIG, ne přímo bluetooth.com).
- Polar H10 posílá tep a RR „Sample rate 1Hz“ (notifikace), EKG 130 Hz a akcelerometr 25–200 Hz přes proprietární službu PMD [W6, W11]. **[ověřeno]**

### 3.3 Dvě cesty připojení pásu

| Cesta | Co aplikace dostane | Limit | Jistota |
|---|---|---|---|
| **A. Spárovat ve watchOS** (Nastavení > Bluetooth > Health Devices) | Tep z pásu jako zdroj ve workoutu; vzorky v aplikaci Zdraví ukazují zdroj [W3] | Nepočítá se do limitu 2 spojení [W3]; **RR intervaly aplikace nedostane** (proto WorkOutDoors doporučuje pro HRV přímé připojení) [W3] | střední: že tep z pásu spárovaného ve watchOS dorazí do `HKLiveWorkoutBuilder` naší aplikace, Apple výslovně nepotvrzuje; plyne to z dokumentace WorkOutDoors a z [F3] |
| **B. Přímo přes Core Bluetooth v naší aplikaci** | Tep 1 Hz + RR intervaly; můžeme zapisovat `heartRate` vzorky [D8] a `HKHeartbeatSeriesSample` [D12] | 1 ze 2 spojení; párování v popředí; pás nesmí být připojený jinde (H10 umí 2 současná spojení) [W9, W3] | vysoká |

### 3.4 Konkrétní senzory

- **Polar H10** (EKG hrudní pás): 2 současná Bluetooth spojení, ANT+, paměť na 1 trénink [W9]. Kvalita RR: ve studii Gilgen-Ammann 2019 (n = 10, podle shrnutí v [P1]) měl H10 při vysoké intenzitě lepší kvalitu signálu než Holter. Schaffarczyk 2022 (n = 25, rampový test na kole): odchylka RR < 1 ms, u DFA α1 při vysoké intenzitě větší chyba [P1]. **[ověřeno]** *Jistota: střední až vysoká* (malé vzorky, ne fotbal).
- **Polar H9:** jen 1 Bluetooth spojení [W9].
- **Polar Verity Sense** (optický senzor na paži): 2 spojení [W9]. RR posílá jen jako „PPI“ přes Polar SDK, ne standardní službou; „When PPI recording is enabled, HR is only updated every 5 seconds“, první data až po ~25 s a zapnutí PPI „will abort any ongoing training“ [W7]. **Pro HRV během fotbalu nevhodný.** **[ověřeno]**
- **Garmin HRM-Pro / HRM-Dual, Wahoo TICKR:** Welltory je uvádí jako pásy posílající RR přes Bluetooth; zařízení jen s ANT+ nefungují [W17]. **[ověřeno]** jen jako tvrzení Welltory.

### 3.5 Polar SDK

- Oficiální Polar BLE SDK je pro Android a iOS (iOS 14+). Upozornění v README: „watchOS is listed in the package manifest but is not fully supported; see issue #479.“ Issue #479 (červenec 2024) je otevřené a Polar na něj neodpověděl [W5, W8]. **[ověřeno]**
- **Doporučení:** na hodinkách číst standardní službu 0x180D sami, SDK nepotřebujeme. EKG z H10 přes protokol PMD by šlo implementovat přímo nad Core Bluetooth (popis protokolu je v repozitáři SDK pod MIT, komunitní shrnutí [W11]). Na watchOS jsem to neověřil a pro amatérskou aplikaci to nedoporučuji. **[odvozeno]** *Jistota: nízká.*

### 3.6 Je to ve fotbale praktické?

- **Pravidla:** IFAB Law 4: „All items of jewellery (necklaces, rings, bracelets, earrings, leather bands, rubber bands, etc.) are forbidden“. Hráči nesmějí nosit „any form of electronic or communication equipment (except where EPTS is allowed)“. V oficiálních soutěžích musí wearable technologie jako součást EPTS splňovat „FIFA Quality Programme for EPTS“ a za bezpečnost odpovídá pořadatel soutěže [L1]. **[ověřeno]** Hodinky pravidla výslovně nejmenují. Zda je rozhodčí v amatérském mistrovském zápase povolí, záleží na soutěži a rozhodčím; spíš ne. **[odvozeno]** *Jistota: nízká až střední.* Na tréninku a v přátelských zápasech omezení není.
- **Nošení:** profesionální týmy běžně používají hrudní pás nebo tričko s elektrodami a kapsou na senzor na zádech (Polar Team Pro). Polar u trička píše, že ho lze nosit ve všech sportech, pokud senzor není „in an area that absorbs contact“ [W10]. **[ověřeno]**
- **Pohodlí a ochota nosit:** fotbalová data o komfortu ani o tom, kolik hráčů pás opravdu nosí, jsem nenašel. Přehledy zmiňují sesouvání a podráždění kůže při kontaktu, ale tyto zdroje jsem neotevřel. **Neověřeno.** *Jistota: nízká.* *[odvozeno]* Pás pod dresem je při kontaktu bezpečnější než hodinky na zápěstí.
- **Brankáři a hodinky na zápěstí (D8, prosinec 2026):** přímá data o zraněních hodinkami ve fotbale jsem nenašel. Jediná nalezená kazuistika: těsné hodinky pod rukavicí fungovaly při pádu jako páka a předloktí se zlomilo [G1] (jen abstrakt; poznámka 22 uvádí snowboard, report lyže, sport jsem neověřil). Brankáři mají zranění ruky, zápěstí a předloktí častěji než hráči v poli: mužští profesionálové z 120 evropských týmů, 6 754 hráčů, z toho 702 brankářů, 558 týmových sezón [G2]. Čísla z tabulky 3 plného textu (výskyt na 1 000 hodin, poměr výskytu brankáři ku hráčům v poli): celkem 0,265 proti 0,038, poměr 7,0 (95% interval 5,4–9,0); v tréninku 0,228 proti 0,015, poměr 15,7 (10,8–22,8); **v zápase 0,533 proti 0,167, poměr 3,2 (2,1–4,9)**. Report a poznámky uvádějí jen 7× a 15,7×; 7× je souhrn zápasů a tréninků, pro zápas samotný je poměr 3,2. Jde o profesionály, o amatérech data nemám. Z toho nevyplývá nic o tom, jak velké riziko hodinky přidávají: ani to, že vůbec nějaké. **[ověřeno: tabulka a věty z plného textu; odvozeno: nic]** *Jistota: vysoká pro vyšší výskyt zranění ruky u profesionálních brankářů, žádná pro hodinky.* Aplikace proto má jen poznámku bez čísla (`WatchPlayStrings.goalkeeperNote`): brankáři mají tato zranění častěji, o vlivu hodinek nevíme o žádném měření, kdo se hodně vrhá, může chtít hrát zápasy bez hodinek na zápěstí, deník, hodnocení úsilí a týdenní plán fungují bez záznamu. Neradí, kam hodinky dát místo zápěstí: nikdo netestoval, co má záznam z kapsy nebo tašky za cenu. Brankář uběhne asi polovinu vzdálenosti hráče v poli a GPS hodinek nezachytí pády a výskoky (poznámka 23 [26][32]), takže záznam říká brankáři míň než ostatním.
- **Alternativa bez hodinek:** H10 má paměť na 1 trénink a SDK uvádí „Recording supports HR with one second sampletime“ (jen tep, ne RR) [W6, W9]. Hráč bez hodinek by si mohl nahrát zápas do pásu a synchronizovat ho po zápase přes iPhone (Polar SDK pro iOS). **[odvozeno]** *Jistota: nízká až střední*, neověřeno v praxi.

---

## 4. Co dělají existující aplikace

| Aplikace | Odkud bere data | Jak obchází limity Apple | Zdroj |
|---|---|---|---|
| **HRV4Training** | Ranní měření **kamerou iPhonu** nebo **sezení Dýchání** na hodinkách, pak „Read from Health“ (dívá se jen na poslední 3 h) | RR z Dýchání čte z Health a sama počítá rMSSD; kameru a hodinky považuje za rovnocenné | [W13, W14] |
| **Elite HRV** | Jen **BLE pásy s RR** (doporučuje Polar H10) | Apple Watch výslovně nepodporuje: optická zařízení „do not accurately measure (or do not support) R-R intervals“ | [W18] |
| **Athlytic** | Čte Apple Health | Priorita: 1 sezení Všímavosti před polednem, pak průměr HRV ve spánku, pak všechny vzorky; volitelně RMSSD z řad úderů s filtrováním artefaktů; zmiňuje „hack“ s AFib History; Series 12/Ultra 4 prý měří HRV „roughly every 5 minutes“ | [W15] (aktualizováno 18. 11. 2026) |
| **Bevel** | Čte Apple Health (spánek) | Výchozí HRV ze spánku, RMSSD; sezení Všímavosti volitelně; na Series 12/Ultra 4 nativní RMSSD | [W19] |
| **Welltory** | **Kamera telefonu**, Apple Watch, BLE pásy (H10, H7, HRM-Pro, HRM-Dual, TICKR) | Na hodinkách doporučuje Dýchání **≥ 3 min** (5 min pro frekvenční metriky) | [W17] |
| **Training Today** | Čte HRV z Apple Health | Návod: „force Apple Watch to take an HRV reading by using the Breath App – just 1 minute“ (stránka z roku 2021) | [W16] |
| **WorkOutDoors** | Vlastní watchOS workout + **BLE senzory přímo na hodinkách** (tep, výkon, Stryd…) | HRV čte z pásů, které ji posílají; limit 2 spojení | [W3] |

**Vzorec:** žádná z těchto aplikací nezískává HRV během tréninku ze samotných hodinek. Obchvaty jsou čtyři: (1) noční nebo klidová data z HealthKitu, (2) ruční sezení Dýchání v klidu, (3) kamera telefonu, (4) hrudní pás. *Jistota: vysoká.*

**Zkušenosti vývojářů (fóra, blogy):**
- *Apple DTS, 2024:* HRV, dechová frekvence ani teplota nejsou metriky workoutu; dechová frekvence a teplota zápěstí jen ve spánku [F1].
- *Apple DTS, 2026:* tep ~1× za 5 s, rychleji ani jiným API nejde [F2]; entitlement pro monitorování zdraví neexistuje [F5].
- *Vývojáři 2019 a 2024:* vlastní workout aplikace řady úderů nezachytí; řady viděli jen z Dýchání nebo z měření na pozadí; bez odpovědi Apple [F6, F7].
- *Vývojáři 2015 a 2023:* tep po ~5 s, nelze změnit [F8, F10]; v betě watchOS 2 se tep při zhasnutém displeji negeneroval [F9].
- *Vývojáři 2026:* výpadky tepu ve workoutech na watchOS 27 [F3]; omezení BLE dosahu během workoutu [F4].
- *Blog Blake Crosley (9/2026):* v jeho datech 639 vzorků tepu za 53 min běhu (~1 / 5 s); varuje, že hustší BPM nejsou RR intervaly a nepatří do `HKHeartbeatSeriesSample` [W1]. **[anekdotické]**
- *Blog Pavel Shadrin:* 800Hz data z `CMBatchedSensorManager` jen během workoutu, posílání po dávkách na iPhone [W2]. **[anekdotické]**
- **Stack Overflow:** stránky se mi nepodařilo otevřít (nástroj je blokoval), proto z nich nic necituji.

---

## 5. Co lze spočítat místo měřit

| Odvozená veličina | Ze 5s tepu hodinek | S RR z pásu | Hodnocení |
|---|---|---|---|
| **TRIMP (Edwards, Banister), čas v zónách** | Ano. Zóny i TRIMP potřebují jen tepovou křivku; 5 s rozlišení stačí. Vzorce a validita jsou v `SPORTS_SCIENCE.md` kap. 1. Od iOS/watchOS 27 počítá čas v zónách i HealthKit (`zoneGroupsByType`, živě `didUpdateWorkoutZone`, vlastní zóny 3–9, nastavit před `beginCollection`) [D23] | Ano, přesněji | **Valídní**, *jistota vysoká* (princip); vlastní zóny z watchOS 27 vyžadují SDK 27 a Series 9+, Ultra 2+ nebo SE 3 |
| **HRR po tréninku** | Ano, pokud po závěrečném hvizdu workout ještě 60–120 s poběží („fáze vydýchání“ uvnitř `HKWorkoutSession`). HRR60 = TF na konci − TF za 60 s, s nejistotou ~±5 s v časování. Hodnota závisí na intenzitě posledních minut, teplotě a věku (`SPORTS_SCIENCE.md [R27, R28]`) | Ano, 1 Hz | **Valídní jako vlastní trend**, *jistota střední*. Nesrovnávat s „Cardio Recovery“ od Apple, ta je standardizovaná predikce [D1] |
| **HRV (RMSSD, SDNN)** | **Ne.** HRV je definována z intervalů mezi jednotlivými údery [D10]; foreground algoritmus vybere v každém 5s okně jednu hodnotu s nejvyšší kvalitou (ne průměr) a hodnoty při pohybu zadržuje, když je signál poškozený [D1]. Variabilita 5s tepu není HRV a nesmí se tak jmenovat. Varuje před tím i [W1] | Ano. V klidu (ráno, před tréninkem vsedě, ve fázi vydýchání) je RMSSD z H10 validní [P1]. Během hry s kontaktem nevím; i ve studii při vysoké intenzitě rostla chyba nelineárních metrik [P1] | *Jistota: vysoká*, že ze 5s tepu ne |
| **Dechová frekvence** | **Ne.** Algoritmy potřebují průběh EKG/PPG signálu nebo detekci jednotlivých úderů (modulace AM, FM, BW) [P2]. Při cvičení je signál „greatly contaminated with motion artifact“ a cvičení je „a particularly challenging setting“ [P2] | Teoreticky z RR (respirační sinusová arytmie) v klidu; pro fotbal nevalidováno. Validní výsledky měl jen pás s tenzometrem na hrudníku, testovaný na běžícím pásu u hráčů Serie A (MAE 1,85 dechu/min, meze shody ±4,7) [P3] | *Jistota: vysoká*, že ze 5s tepu ne; *nízká*, že z RR během hry |
| **SpO2, teplota** | Ne | Ne | Nelze; navíc App Review 1.4.1 [D36] |
| **VO2max** | Z fotbalových dat validní metodu neznám: tep a rychlost nejsou v ustáleném stavu. **[odvozeno]** Možnosti: poměr TFmax/TFklid (Uth, *jistota nízká*), standardizovaný submaximální běh (trend HRex) nebo Yo-Yo IR1 / 30-15 IFT (`SPORTS_SCIENCE.md` kap. 4) | stejné | Zapisovat do HealthKitu jen výsledky testu s odpovídajícím `HKVO2MaxTestType` [D15, D16], jinak riziko 5.1.3(ii) |
| **Připravenost** | Ze 5s tepu ne; čte se noční HRV (SDNN, od 27 RMSSD), klidová TF, dechová frekvence, teplota a SpO2 z HealthKitu | ranní RMSSD z pásu | Viz `SPORTS_SCIENCE.md` kap. 2 |

---

## 6. Doporučení pro Football Buddy

### 6.1 Postavit hned (jen hodinky, Xcode 26.6)

1. **Tep z `HKLiveWorkoutBuilder` po ~5 s.** Ukládat jednotlivé vzorky s `startDate`/`endDate` (anchored query na `heartRate` za dobu workoutu) do vlastního úložiště. Na displeji ukazovat stáří poslední hodnoty a mezery delší než ~15 s zaznamenat do diagnostiky. Důvod jsou výpadky hlášené na watchOS 27 [F3]. **Hotovo jen displej:** živý tep starší než 15 s hodinky ukážou jako „--“ (`SessionRecorder.heartRateStaleSeconds`). **Mezery:** do záznamu se nic nového neukládá; mezera se odvodí z časů uložených vzorků tepu (`HeartRateGaps`, `SessionAnalysis.heartRateGaps`): úsek odehraného času bez vzorku delší než 15 s (stejný práh jako displej, volba návrhu podle „~15 s“ výše), včetně začátku a konce úseku. Pauza a poločas se nepočítají. Obrazovka záznamu zatím mezery neukazuje (chybí vhodný text). Čtení jednotlivých vzorků anchored query zatím chybí.
2. **Fáze vydýchání po zápase/tréninku:** po „Konec“ nechat session běžet 120 s (uživatel stojí nebo jde), spočítat HRR60 a HRR120 a ukazovat je jako vlastní trend. Pokud Apple zapíše `heartRateRecoveryOneMinute` [D22], ukázat ho odděleně s popiskem „odhad Apple“.
3. **sRPE + Edwards TRIMP + čas v zónách** (detaily v `SPORTS_SCIENCE.md`). Až bude Xcode 27, nabídnout na watchOS 27 (Series 9+, Ultra 2+ a SE 3) zóny HealthKitu [D23], na starších hodinkách vlastní výpočet.
4. **Ranní připravenost z dat Apple:** číst `heartRateVariabilitySDNN` a `HKHeartbeatSeriesSample` (vlastní RMSSD), `restingHeartRate`, `respiratoryRate`, `appleSleepingWristTemperature`, `oxygenSaturation`. Volitelně nabídnout návod: „ráno vsedě spusť 1–3 min Dýchání v aplikaci Všímavost“. Uživatel ho spouští sám; API pro spuštění jsem nenašel a podle Altiniho žádná aplikace třetí strany měření HRV spustit neumí [W14]. S Xcode 27 přidat `heartRateVariabilityRMSSD` [D11] pro Series 12/Ultra 4.
5. **Pohyb:** pro kopy a změny směru 100–200 Hz device motion s gyroskopem (rozhodnuto 19. 12. 2026, C6); 800 Hz ze zápěstí nic nepřidá a kopy a změny směru se ze zápěstí v literatuře spolehlivě rozpoznat nedaří. Device motion jde i na starších hodinkách (`CMMotionManager`); `CMBatchedSensorManager` (Series 8+/Ultra) jen jako volba; podporu vždy ověřit za běhu. Hlídat CPU, ať watchOS session nepozastaví [D19].
6. **GPS:** počítat s ~1 Hz a měřit skutečné rozestupy a `horizontalAccuracy` [F11]. Ukládat i `speed` a `speedAccuracy` (kód je dnes zahazuje; rozhodnuto 19. 12. 2026, C1). Sprinty a HSR prezentovat jako vlastní trend.
7. **Zrcadlení na iPhone** (`startMirroringToCompanionDevice`, watchOS 10+) pro trenéra nebo spoluhráče u lajny [D20].

### 6.2 S externím senzorem (fáze 2)

1. **Přímé připojení BLE pásu (služba 0x180D) ve watchOS aplikaci:** tep 1 Hz a RR intervaly. Párovat v popředí před tréninkem, za běhu se jen znovu připojovat. Počítat s limitem 2 spojení a se ztrátou spojení: zobrazit stav a při výpadku přepnout na tep z hodinek. Doporučený model: Polar H10 (2 spojení, dobrá kvalita RR); funguje ale každý pás, který posílá RR ve standardní charakteristice.
2. **Z RR počítat:** RMSSD v klidových oknech (ranní měření s pásem, 1–2 min vsedě před tréninkem, fáze vydýchání), přesné HRR (1 Hz). RR zapisovat do HealthKitu jako `HKHeartbeatSeriesSample` a tep jako `heartRate` s `HKDevice` pásu, aby data mohly číst Athlytic, HRV4Training a další.
3. **Nedělat:** HRV a DFA α1 během hry jako ukazatel únavy (u nelineárních metrik roste chyba s intenzitou [P1] a pro fotbal s kontaktem validace chybí), EKG přes PMD na hodinkách, Verity Sense pro HRV [W7].

### 6.3 Co neslibovat

- HRV, SpO2, dechovou frekvenci, teplotu ani EKG **během tréninku** z hodinek.
- Tep z hodinek rychleji než ~1× za 5 s, ani „živé“ HRV nebo „stres během zápasu“ bez pásu.
- VO2max z fotbalových tréninků.
- Jakékoli tvrzení, že aplikace *sama měří* SpO2 nebo teplotu, a zdravotní tvrzení (App Review 1.4.1) [D36].
- Spoléhání na funkce jen pro diagnostikované pacienty (AFib History) jako trik na častější HRV.
- Že hodinky (nebo pás) budou povolené v mistrovských zápasech [L1].

### 6.4 Co umí které hodinky (pro cílovou skupinu Series 4+)

| Hodinky | Nejvyšší watchOS | SpO2 | Teplota zápěstí | EKG | 800 Hz pohyb | Dvoufrekvenční GPS | HRV každých ~5 min / RMSSD |
|---|---|---|---|---|---|---|---|
| Series 4, 5 | 10 (watchOS 11 až od Series 6 [D5]) | ne | ne | ano | ne | ne | ne |
| Series 6, 7 | 26 (watchOS 27 až od Series 9 [D3]) | ano | ne | ano | ne | ne | ne |
| SE (2. gen.) | 26 | ne | ne | ne | ověřit za běhu (čip S8, high-g 256 g jako Series 8) | ne | ne |
| Series 8, Ultra (1) | 26 | ano | ano | ano | ano | Ultra ano [W20, W23] | ne |
| Series 9–11, Ultra 2–3, SE 3 | 27 | ano (ne SE 3) | ano | ano (ne SE 3) | Series 9+/Ultra 2+ pravděpodobně, ověřit za běhu | Ultra ano; Precision L1 u Series 10, 11 [D38, D40] | ne (watchOS 27 dá typ RMSSD, ale „Recovery HRV“ jen na Series 12/Ultra 4 [D2]) |
| Series 12, Ultra 4 | 27 | ano | ano | ano | pravděpodobně | Ultra 4 ano, Series 12 ne (L1) [D38, D39]; Apple potvrzuje dvoufrekvenční GPS u všech Ultra | ano [D2, D3] |

Zdroje: SpO2 [D7], teplota [D14, D40], EKG [D2], 800 Hz [D24], GPS [D38–D40, W20], podpora watchOS [D3, D5]. U SpO2 v USA viz [D6, D7]. *Jistota: vysoká, kromě sloupce „800 Hz“ u modelů po Series 8 (střední).*

---

## 7. Co se nepodařilo ověřit

- **Latence** doručení tepu do `HKLiveWorkoutBuilder` (Apple ji nedokumentuje).
- **Rychlost GPS na hodinkách:** 1 Hz má Apple potvrzené jen pro iOS [F12].
- Zda **tep z pásu spárovaného ve watchOS** dorazí do `HKLiveWorkoutBuilder` aplikace třetí strany (nepřímo podle [W3, F3], *jistota střední*).
- Zda systém zapíše `heartRateRecoveryOneMinute` i po workoutu typu `soccer`.
- Podpora `CMBatchedSensorManager` na Series 9+, Ultra 2+ a SE 3 (WWDC23 jmenuje jen Series 8 a Ultra).
- Zda SensorKit PPG pokrývá i workouty třetích stran a s jakou frekvencí.
- Stav chyby FB24834050 (výpadky tepu na watchOS 27) a zda se týká jen některých modelů. Mezitím vyšly watchOS 27.2, 27.2.1 a 27.3; stav chyby je dál neověřený (vlákno fóra vrátilo 429).
- Data o komfortu a ochotě nosit hrudní pás ve fotbale a pravidla konkrétních amatérských soutěží (např. FAČR) pro hodinky a pásy.
- Implementace protokolu Polar PMD (EKG) na watchOS.
- Odpovědi na Stack Overflow (stránky nešly otevřít).
- Zda existuje veřejný způsob, jak z aplikace spustit sezení Dýchání (nenašel jsem žádný).

---

## 8. Zdroje (všechny otevřené při rešerši)

**Apple – dokumentace, bílé knihy, WWDC, podpora, newsroom**
- [D1] Apple. *Using Apple Watch to measure heart rate, calorimetry, and activity.* Listopad 2024. https://www.apple.com/health/pdf/Heart_Rate_Calorimetry_Activity_on_Apple_Watch_November_2024.pdf
- [D2] Apple Support. *Monitor your heart rate with Apple Watch* (aktualizováno 14. 9. 2026). https://support.apple.com/en-us/120277
- [D3] Apple Newsroom. *Apple advances health and fitness capabilities using Apple Intelligence.* 9. 9. 2026. https://www.apple.com/newsroom/2026/09/apple-advances-health-and-fitness-capabilities-using-apple-intelligence/
- [D4] Apple Newsroom. *Introducing Apple Watch Series 12 with the all-new Health Sensing System.* 9. 9. 2026. https://www.apple.com/newsroom/2026/09/introducing-apple-watch-series-12-with-the-all-new-health-sensing-system/
- [D5] Apple Newsroom. *watchOS 11 is available today.* 16. 9. 2024. https://www.apple.com/newsroom/2024/09/watchos-11-is-available-today/
- [D6] Apple Newsroom. *An update on Blood Oxygen for Apple Watch in the U.S.* 14. 8. 2025. https://www.apple.com/newsroom/2025/08/an-update-on-blood-oxygen-for-apple-watch-in-the-us/
- [D7] Apple Support. *How to use the Blood Oxygen app on Apple Watch.* https://support.apple.com/en-us/120358
- [D8] HealthKit: `heartRate`. https://developer.apple.com/documentation/healthkit/hkquantitytypeidentifier/heartrate
- [D9] HealthKit: *Accessing condensed workout samples.* https://developer.apple.com/documentation/healthkit/accessing-condensed-workout-samples
- [D10] HealthKit: `heartRateVariabilitySDNN`. https://developer.apple.com/documentation/healthkit/hkquantitytypeidentifier/heartratevariabilitysdnn
- [D11] HealthKit: `heartRateVariabilityRMSSD` (iOS/watchOS 27.0). https://developer.apple.com/documentation/healthkit/hkquantitytypeidentifier/heartratevariabilityrmssd
- [D12] HealthKit: `HKHeartbeatSeriesBuilder`. https://developer.apple.com/documentation/healthkit/hkheartbeatseriesbuilder
- [D13] HealthKit: `heartRateRecoveryOneMinute`. https://developer.apple.com/documentation/healthkit/hkquantitytypeidentifier/heartraterecoveryoneminute
- [D14] HealthKit: `appleSleepingWristTemperature`. https://developer.apple.com/documentation/healthkit/hkquantitytypeidentifier/applesleepingwristtemperature
- [D15] HealthKit: `vo2Max`. https://developer.apple.com/documentation/healthkit/hkquantitytypeidentifier/vo2max
- [D16] HealthKit: `HKVO2MaxTestType`. https://developer.apple.com/documentation/healthkit/hkvo2maxtesttype
- [D17] HealthKit: `HKElectrocardiogram`. https://developer.apple.com/documentation/healthkit/hkelectrocardiogram
- [D18] HealthKit: `oxygenSaturation`. https://developer.apple.com/documentation/healthkit/hkquantitytypeidentifier/oxygensaturation
- [D19] HealthKit: *Running workout sessions.* https://developer.apple.com/documentation/healthkit/running-workout-sessions
- [D20] HealthKit: `HKWorkoutSession.startMirroringToCompanionDevice(completion:)`. https://developer.apple.com/documentation/healthkit/hkworkoutsession/startmirroringtocompaniondevice(completion:)
- [D22] WWDC22 *What's new in HealthKit* (10005). https://developer.apple.com/videos/play/wwdc2022/10005/
- [D23] WWDC26 *Deliver workout insights with HealthKit workout zones* (207). https://developer.apple.com/videos/play/wwdc2026/207/
- [D24] WWDC23 *What's new in Core Motion* (10179). https://developer.apple.com/videos/play/wwdc2023/10179
- [D25] Core Motion: `CMBatchedSensorManager`. https://developer.apple.com/documentation/coremotion/cmbatchedsensormanager
- [D26] Core Motion: `CMSensorRecorder` a `recordAccelerometer(forDuration:)`. https://developer.apple.com/documentation/coremotion/cmsensorrecorder
- [D27] SensorKit (framework). https://developer.apple.com/documentation/sensorkit
- [D28] SensorKit: `SRSensor`. https://developer.apple.com/documentation/sensorkit/srsensor
- [D29] SensorKit: `SRFetchRequest`. https://developer.apple.com/documentation/sensorkit/srfetchrequest
- [D30] SensorKit: `SRPhotoplethysmogramSample` a `Usage`. https://developer.apple.com/documentation/sensorkit/srphotoplethysmogramsample
- [D31] SensorKit: *Configuring your project for sensor reading.* https://developer.apple.com/documentation/sensorkit/configuring-your-project-for-sensor-reading
- [D32] Apple Health Research. *Accessing SensorKit Data.* https://healthresearch.apple.com/resources/accessing-sensorkit-data/
- [D33] WWDC21 *Connect Bluetooth devices to Apple Watch* (10005). https://developer.apple.com/videos/play/wwdc2021/10005/
- [D34] WWDC22 *Get timely alerts from Bluetooth devices on watchOS* (10135). https://developer.apple.com/videos/play/wwdc2022/10135/
- [D35] WatchKit: *Using extended runtime sessions.* https://developer.apple.com/documentation/watchkit/using-extended-runtime-sessions
- [D36] App Review Guidelines (1.4.1, 2.5.1, 2.5.4, 5.1.2, 5.1.3). https://developer.apple.com/app-store/review/guidelines/
- [D37] Apple Developer Program License Agreement (3.3.1; HealthKit APIs). https://developer.apple.com/support/downloads/terms/apple-developer-program/Apple-Developer-Program-License-Agreement-English.pdf
- [D38] Apple Watch Series 12 – Tech Specs. https://www.apple.com/apple-watch-series-12/specs/
- [D39] Apple Watch Ultra 4 – Tech Specs. https://www.apple.com/apple-watch-ultra-4/specs/
- [D40] Apple Watch – Compare Models. https://www.apple.com/watch/compare/

**Apple Developer Forums**
- [F1] *HKLiveWorkoutBuilder only reporting heart rate – No other measurements* (2024, odpovědi Apple DTS). https://developer.apple.com/forums/thread/764078
- [F2] *Can an iPhone app receive AirPods Pro 3 heart-rate updates once per second…* (2026, odpovědi Apple DTS). https://developer.apple.com/forums/thread/855185
- [F3] *watchOS 27 Workout sessions record almost no heart rate samples (Series 10) – FB24834050* (10/2026). https://developer.apple.com/forums/thread/849181
- [F4] *watchOS CoreBluetooth: BLE link stability, AutoReconnect and reduced reconnection range* (9–10/2026, odpověď Apple DTS). https://developer.apple.com/forums/thread/847700
- [F5] *Extended Runtime API – Health Monitoring* (2026, odpovědi Apple DTS). https://developer.apple.com/forums/thread/816544
- [F6] *Can we capture beat to beat intervals in a workout app?* (2/2024, bez odpovědi). https://developer.apple.com/forums/thread/746218
- [F7] *Heart Rate Variability measurements using Apple Watch* (9/2019, bez odpovědi). https://developer.apple.com/forums/thread/123345
- [F8] *HKworkoutSession Heartrate updating frequency* (2015). https://developer.apple.com/forums/thread/8115
- [F9] *HKWorkoutSession with HKAnchoredObjectQuery has very infrequent updates* (2015). https://developer.apple.com/forums/thread/4792
- [F10] *HealthKit Refresh Rate* (2/2023, bez odpovědi). https://developer.apple.com/forums/thread/724724
- [F11] *iPhone GPS or Location Update Rate?* (2023, odpověď inženýra Apple). https://developer.apple.com/forums/thread/722855
- [F12] *Location interval on the iOS platform, with Flutter's Geolocator* (2024, odpověď Apple DTS). https://developer.apple.com/forums/thread/760242
- [F13] *How to use CMBatchedSensorManager* (2023). https://developer.apple.com/forums/thread/733858
- [F14] *HealthKit API, HRV Research* (2020). https://developer.apple.com/forums/thread/658101

**Weby třetích stran**
- [W1] B. Crosley. *Five-Second Heart Rate: What Changes for HealthKit Apps.* 9. 9. 2026. https://blakecrosley.com/blog/five-second-heart-rate-healthkit
- [W2] P. Shadrin. *Getting High-Frequency Tennis Motion Data from Apple Watch.* https://pavelshadrin.hashnode.dev/getting-high-frequency-tennis-motion-data-from-apple-watch
- [W3] WorkOutDoors – Sensors. http://www.workoutdoors.net/Sensors.html
- [W4] WorkOutDoors – Workout („Bluetooth sensors can be connected for pace, cadence, distance, heart rate and power“). http://www.workoutdoors.net/Workout.html
- [W5] Polar BLE SDK – README. https://github.com/polarofficial/polar-ble-sdk
- [W6] Polar BLE SDK – PolarH10.md. https://github.com/polarofficial/polar-ble-sdk/blob/master/documentation/products/PolarH10.md
- [W7] Polar BLE SDK – PolarVeritySense.md. https://github.com/polarofficial/polar-ble-sdk/blob/master/documentation/products/PolarVeritySense.md
- [W8] Polar BLE SDK – issue #479 (watchOS). https://github.com/polarofficial/polar-ble-sdk/issues/479
- [W9] Polar Support – Polar heart rate sensors (srovnání). https://support.polar.com/en/polar-heart-rate-sensors
- [W10] Polar Support – Polar Team Pro shirt. https://support.polar.com/en/polar-team-pro-shirt
- [W11] MesmerPrism/PolarH10 – protocol overview (komunitní shrnutí dokumentace Polar SDK). https://github.com/MesmerPrism/PolarH10/blob/main/docs/protocol/overview.md
- [W12] Heart Rate Measurement – XML definice charakteristiky (kopie GATT definic Bluetooth SIG). https://github.com/oesmith/gatt-xml/blob/master/org.bluetooth.characteristic.heart_rate_measurement.xml
- [W13] HRV4Training. *Apple Watch update: improved HRV analysis using iOS13, Watch OS6 and RR intervals available in Health.* 30. 10. 2019. https://www.hrv4training.com/blog2/apple-watch-update-improved-hrv-analysis-using-ios13-watch-os6-and-rr-intervals-available-in-health
- [W14] M. Altini. *Apple Watch and Heart Rate Variability (HRV): a complicated relationship.* 22. 2. 2023. https://marcoaltini.substack.com/p/apple-watch-and-heart-rate-variability
- [W15] Athlytic Help – *Setting Your Recovery Preferences* (aktualizováno 18. 11. 2026). https://athlyticapp.helpscoutdocs.com/article/21-recovery-preferences
- [W16] Training Today Docs – *When Does Apple Watch Read My HRV?* (2021). https://trainingtodayapp.helpscoutdocs.com/article/20-when-does-apple-watch-read-my-hrv
- [W17] Welltory. *How to measure HRV: camera, chest strap, watch or ring* (11/2026). https://welltory.com/blog/how-to-measure-hrv
- [W18] Elite HRV – FAQ. https://elitehrv.com/faq
- [W19] Bevel Help – *Common Questions.* https://help.bevel.health/en/articles/11257601
- [W20] the5krunner. *Apple Watch Ultra 4 upgrade guide* (9–10/2026). https://the5krunner.com/apple-watch/ultra-4-upgrade-guide/
- [W21] Antoń K, Nosidlak T, Abazeed A, Maciuk K. 2026. Accuracy of satellite positioning using GNSS smartwatches. Applied Geomatics. https://doi.org/10.1007/s12518-026-00807-x (plný text preprintu: https://doi.org/10.21203/rs.3.rs-9446244/v1)
- [W22] Alkan RM, Erol S, Mutlu B, Cihan B. 2026. GNSS positioning performance analysis of smartwatches. ISPRS Archives XLVIII-4/W17-2025:21–. https://doi.org/10.5194/isprs-archives-XLVIII-4-W17-2025-21-2026 (plný text)
- [W23] Apple Newsroom. 2022. Introducing Apple Watch Ultra. https://www.apple.com/newsroom/2022/09/introducing-apple-watch-ultra/ (plný text)

**Odborné články**
- [P1] Schaffarczyk M, Rogers B, Reer R, Gronwald T. Validity of the Polar H10 Sensor for Heart Rate Variability Analysis during Resting State and Incremental Exercise in Recreational Men and Women. *Sensors* 2022;22(17):6536. https://pmc.ncbi.nlm.nih.gov/articles/PMC9459793/ (obsahuje shrnutí Gilgen-Ammann et al. 2019, *Eur J Appl Physiol* 119:1525–1532; originál jsem neotevřel)
- [P2] Charlton PH et al. Breathing Rate Estimation From the Electrocardiogram and Photoplethysmogram: A Review. *IEEE Rev Biomed Eng* 2018;11:2–20. https://pmc.ncbi.nlm.nih.gov/articles/PMC7612521/
- [P3] Di Paco A et al. Validity and Reliability of a New Wearable Chest Strap to Estimate Respiratory Frequency in Elite Soccer Athletes. *Sports* 2024;12(10):277. https://pmc.ncbi.nlm.nih.gov/articles/PMC11511132/

**Zranění brankářů a hodinky (D8)**
- [G1] Cope 2013, *Wilderness & Environmental Medicine* (kazuistika, těsné hodinky pod rukavicí jako páka při pádu), https://doi.org/10.1016/j.wem.2012.08.017, jen abstrakt a ten jsem v této práci neotevřel (údaj je z reportu ř. 1142 a poznámky 22).
- [G2] Andersson JK, Bengtsson H, Waldén M, Karlsson J, Ekstrand J. 2021. Hand, Wrist, and Forearm Injuries in Male Professional Soccer Players: A Prospective Cohort Study of 558 Team-Seasons From 2001-2002 to 2018-2019. *Orthop J Sports Med* 9(1):2325967120977091. https://pmc.ncbi.nlm.nih.gov/articles/PMC7841683/ (stránka PMC, plný text; čteno 20. 12. 2026 dvakrát nezávisle přes výtah stránky nástrojem, při práci a při revizi, obě čtení dala stejná čísla tabulky 3; PDF neotevřeno).

**Pravidla**
- [L1] IFAB. *Laws of the Game – Law 4: The Players' Equipment.* https://www.theifab.com/laws/latest/the-players-equipment/
