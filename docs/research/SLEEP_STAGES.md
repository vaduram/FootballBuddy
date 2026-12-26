# Fáze spánku: co znamenají, co je mění a jak přesně je hodinky měří

Podklad pro zobrazení fází spánku (bdění / REM / core / hluboký) z Apple Health. Stav k 29. 11. 2026. Navazuje na [SPORTS_SCIENCE.md](SPORTS_SCIENCE.md) (kapitola 5, spánek) a [DAY_PLANNING.md](DAY_PLANNING.md) (kapitola 4, deník návyků). Značky [Rn] odkazují do seznamu literatury SPORTS_SCIENCE.md, [Dn] do DAY_PLANNING.md. Nové zdroje mají značky [S1]–[S69] na konci tohoto dokumentu.

**Jak číst tento dokument**

- **Jistota** je *vysoká*, *střední* nebo *nízká*.
- **Ověřeno** znamená, že to stojí ve zdroji, který jsem otevřel. U každého zdroje je v seznamu uvedeno, zda jsem četl [abstrakt], nebo [plný text].
- **Odvozeno** je náš závěr nebo návrh, který ve zdrojích přímo není. Všechny prahy, okna a počty nocí v kapitole 6 jsou odvozené, tedy naše volba.
- **Anekdotické** jsou zprávy uživatelů, fóra a podobně, ne oficiální dokumentace ani studie.
- U tvrzení o funkci fází rozlišuji **experiment u lidí**, **asociaci** (pozorování, korelace), **hypotézu** a **pokusy na zvířatech**.
- Dokument neobsahuje medicínská tvrzení ani diagnózu. Aplikace je wellness/fitness (SPORTS_SCIENCE.md, shrnutí bod 9).

---

## Shrnutí pro rychlé čtení

1. **Hodinky odhadují fáze z pohybu, ne z mozku.** Apple Watch klasifikuje každých 30 s jen ze signálu akcelerometru (pohyb a dýchání) [S15]. Podle vlastní validace Apple správně určí 62 % epoch hlubokého spánku a 38 % zařadí jako core. Nový algoritmus (watchOS 26) to zlepšil na 68 % a 32 %. Kappa pro čtyři stavy stoupla z 0,63 na 0,68 [S15]. **Ověřeno.** *Jistota: vysoká (od výrobce).*
2. **Nezávislé studie (Series 8, starý algoritmus) hluboký spánek podhodnocují a core nadhodnocují.** Hluboký spánek vyšel o 43 min [S25], resp. o 25 min [S26] kratší než v polysomnografii (PSG). Lehký spánek vyšel o 45 min, resp. o 59 min delší. Shoda minut hlubokého spánku mezi lidmi byla velmi slabá (ICC 0,13) [S25]. Meze shody pro jednu noc sahají u hlubokého spánku od −86 do +36 min, u REM od −79 do +52 min [S26]. **Ověřeno.** *Jistota: vysoká.*
3. **Ani PSG z jedné noci není stabilní.** U dobrých spáčů se kromě podílu hlubokého spánku architektura spánku mezi nocemi výrazně měnila [S31]. **Ověřeno** (abstrakt). *Odvozeno:* minuty fází z jedné noci skoro nic neříkají. Smysl má jen hráčův vlastní trend za několik týdnů. *Jistota: střední až vysoká.*
4. **K čemu fáze jsou, je prokázané méně, než se běžně tvrdí.**
   - S hlubokým spánkem souvisí hlavní noční pulz růstového hormonu. To je dobře doložená **asociace** [S33, S34].
   - „Hluboký spánek opravuje svaly“ je **hypotéza** [S35, S36].
   - REM a paměť nebo zpracování emocí jsou **modely a hypotézy** [S45, S46].
   - S N2 a motorickým učením je **korelace** [S47]. Metaanalýza nenašla důkaz, že spánek motorické učení zlepšuje [S48].
   - *Jistota: střední.*
5. **Co fáze spolehlivě mění:**
   - **Alkohol** zkracuje REM už od dávky asi dvou standardních nápojů, s dávkou se to zhoršuje [S58].
   - **Kofein** zkracuje hluboký spánek o 11,4 min a celkový spánek o 45 min. Doba před spaním závisí na dávce: 8,8 h je modelový odhad z metaanalýzy pro kávu se 107 mg [S59]; randomizovaný pokus (Gardiner 2025, Sleep 48(4):zsae230) ukázal, že 100 mg ani 4 h před spaním spánek v průměru nezměnilo, kdežto 400 mg 4 h před spaním ho zkrátilo o 50,6 min.
   - **Zkrácená noc** bere hlavně REM a N2, hluboký spánek se zachová [S39].
   - **Teplo s vlhkostí** ubírá hluboký spánek [S67].
   - **Večerní cvičení** spánku obecně neškodí [S60]. Intenzivní trénink končící 0,5–4 h před spaním snížil REM o 2,34 % [S61].
   - **Ověřeno.** *Jistota: střední až vysoká.*
6. **Bez dobrých důkazů** jsou doplňky na „zvýšení hlubokého spánku“, cílové podíly fází a optimalizace výkonu podle fází. Fáze u fotbalistů skoro nikdo neměřil [S44]. *Jistota: střední (absence důkazu).*
7. **HealthKit:**
   - Hodnoty `asleepCore`, `asleepDeep`, `asleepREM` a `asleepUnspecified` existují od iOS 16 / watchOS 9. Hodinky musí být Series 4 nebo novější [S1–S9, S12].
   - Noc kratší než 3 h zapíšou hodinky jen jako spánek a bdění, bez fází [S15].
   - Od watchOS 26 běží nový algoritmus, takže se může posunout hráčův obvyklý rozsah [S15].
   - **Ověřeno.** *Jistota: vysoká.*
8. **Cizí zdroje v Apple Health:**
   - Oura posílá „Sleep Stages“ [S16]. **Ověřeno.**
   - Polar posílá jen délku spánku a časy usnutí a probuzení [S18]. **Ověřeno.**
   - Garmin uvádí jen „Sleep Analysis“ [S17]. **Neověřeno.**
   - WHOOP podle uživatelů posílá jen čas v posteli a čas spánku [S19]. **Anekdotické.**
   - U Google Health (Fitbit) a Withings jsem nic neověřil.
9. **Ortosomnie:** sledování spánku může u části lidí vést k úzkostné snaze o „dokonalý“ spánek [S68]. Noční skóre bez výkladu může riziko zvyšovat [S69]. *Odvozeno:* aplikace neukazuje cíle, skóre ani hodnocení fází, jen hráčův vlastní rozsah s poznámkou o přesnosti (kapitola 5).

---

## 1. Data v HealthKitu

### 1.1 Hodnoty `HKCategoryValueSleepAnalysis`

Ověřeno na developer.apple.com, stránky jsem četl přes jejich JSON verzi [S1–S9].

| Hodnota | Popis podle Apple | Vztah ke stadiím AASM | Od iOS / watchOS | Zdroj |
|---|---|---|---|---|
| `inBed` | „The user is in bed.“ | – | 8.0 / 2.0 | [S8] |
| `asleep` (zastaralá) | „The user is sleeping.“ | – | 8.0 / 2.0, zastaralá od 16.0 / 9.0, přejmenovaná na `asleepUnspecified` | [S6] |
| `awake` | „The user is awake.“ | bdění | 10.0 / 3.0 | [S7] |
| `asleepUnspecified` | „The user is asleep, but the specific stage isn’t known.“ | – | 16.0 / 9.0 | [S5] |
| `asleepCore` | „The user is in light or intermediate sleep.“ | N2, včetně N1 | 16.0 / 9.0 | [S2] |
| `asleepDeep` | „The user is in deep sleep.“ | N3 | 16.0 / 9.0 | [S3] |
| `asleepREM` | „The user is in REM sleep.“ | REM | 16.0 / 9.0 | [S4] |
| `allAsleepValues` (množina) | „A set of values that represents the possible stages of sleep.“ Obsahuje `asleep`, `asleepCore`, `asleepDeep`, `asleepREM`, `asleepUnspecified`. | – | 16.0 / 9.0 | [S9] |

- **Struktura vzorků:** jeden vzorek `inBed` pokrývá čas v posteli a podrobné vzorky (bdění, core, deep, REM) leží uvnitř něj. Podrobné vzorky se navzájem nepřekrývají [S1]. **Ověřeno.**
- **Bdění z Apple Watch:** „Samples recorded by Apple Watch only include awake samples that occur between two sleep samples.“ Na začátku a konci času v posteli proto podrobné vzorky chybět mohou [S1]. **Ověřeno.** *Odvozeno:* „bdění“ z hodinek je jen bdění po usnutí (blíží se WASO). Doba usínání v něm není.
- **`asleepCore`** podle Apple odpovídá N2 a zahrnuje i N1, která tvoří „only a small portion of the night“ [S2]. **Ověřeno.**
- *Odvozeno, jistota střední:* `asleep` je v dokumentaci vedená jako přejmenovaná na `asleepUnspecified` [S6]. Starší vzorky bez fází by proto při čtení novým SDK měly vypadat jako `asleepUnspecified`. Přímo jsem to nezkoušel.
- **Rozpoznání verze algoritmu:** `HKSourceRevision.productType` (typ zařízení, které vzorek uložilo) a `HKSourceRevision.operatingSystemVersion` (verze systému) jsou dostupné od iOS 11 / watchOS 4 [S10, S11]. **Ověřeno.** *Odvozeno:* z nich lze poznat, jestli noc zapsaly hodinky se starým (watchOS < 26), nebo novým algoritmem.

### 1.2 Které hodinky a verze watchOS fáze zapisují

- **Dýchací poruchy ve spánku (zmínka, nepoužívat):** HealthKit má typ `appleSleepingBreathingDisturbances` (iOS 18 / watchOS 11, https://developer.apple.com/documentation/healthkit/hkquantitytypeidentifier/applesleepingbreathingdisturbances) a Apple Watch umí upozornit na možnou spánkovou apnoi (zdravotnická funkce Apple, bez diagnózy; https://support.apple.com/en-us/120031). Aplikace je nečte a nepoužívá; apnoe a její upozornění jsou zdravotnická věc.
- **watchOS 9 (12. 9. 2022):** „Apple Watch can estimate when users are in REM, Core, or Deep sleep, and when they are awake.“ Vyžaduje Apple Watch Series 4 nebo novější a iPhone s iOS 16 [S12]. **Ověřeno.** *Jistota: vysoká.*
- **Historie podle Apple [S15]:**
  - watchOS 7 (2020) rozlišoval jen spánek a bdění. Funguje od Series 3.
  - watchOS 9 (2022) přidal čtyři stavy.
  - watchOS 11 (2024) sleduje spánek i mimo nastavený rozvrh, včetně krátkých spánků. Při celkovém spánku 1–3 h zapíše do HealthKitu jen spánek a bdění, fáze až nad 3 h.
  - watchOS 26 (2025) má nový klasifikátor postavený na „foundation models“ z Apple Heart and Movement Study. Stále používá jen akcelerometr, lépe rozpozná „quiet wake“ a fáze určí i po odložení budíku.
  - **Ověřeno.** *Jistota: vysoká.*
- **Podmínky podle Apple Support:**
  - zapnuté „Track Sleep with Apple Watch“,
  - hodinky na ruce aspoň 1 h za noc,
  - nabití aspoň na 30 %.
  - Ranní Sleep Score (0–100) skládá Apple z délky spánku (50 bodů), pravidelnosti času usínání (30) a přerušení (20) [S13]. **Ověřeno.** *Odvozeno:* Apple sám fáze do skóre nezahrnuje.
- **watchOS 27** podporuje Apple Watch SE 3, Series 9 a novější a Ultra 2 a novější [S14]. **Ověřeno.** Seznam modelů pro watchOS 26 jsem na stránkách Apple neotevřel, stránka už ukazuje jen watchOS 27. Vyhledávání uvádělo Series 6 a novější, SE 2 a novější a všechny Ultra. **Neověřeno.**
- *Odvozeno:* projekt cílí na watchOS 10+. Hráči tak budou mít data ze dvou generací algoritmu: watchOS 10/11 se starým a watchOS 26/27 s novým. Starší hodinky zůstanou na starém algoritmu.

### 1.3 Cizí aplikace a zařízení: kdo do Apple Health posílá fáze

| Zdroj | Fáze v Apple Health | Stav | Zdroj |
|---|---|---|---|
| Apple Watch | ano (core, deep, REM, bdění), jen pro spánek nad 3 h | **Ověřeno** | [S15] |
| Oura (aplikace Oura) | seznam „Sleep: Sleep Duration, Start Time, End Time, **Sleep Stages**“; které hodnoty HealthKitu používá, neuvádí | **Ověřeno** (že fáze posílá), mapování **neověřeno** | [S16] (aktualizace 14. 10. 2026) |
| Polar Flow | „Sleep Analysis: sleep duration, time of falling asleep, time of waking up“; fáze v seznamu nejsou | **Ověřeno** (fáze nejsou uvedeny) | [S18] |
| Garmin Connect | v seznamu jen „Sleep Analysis“, bez upřesnění | **Neověřeno** | [S17] |
| WHOOP | uživatelé na fóru WHOOP (2025–2026): v Apple Health jen „Time in Bed“ a „Time Asleep“, fáze prázdné; odpověď WHOOP ve vlákně není; oficiální stránku jsem neotevřel | **Anekdotické** | [S19] |
| Google Health (Fitbit) | poznámky k verzi 5.05: „exercise records, sleep, vitals, steps, and more“; o fázích nic | **Neověřeno** | [S20, S21] (sekundární) |
| Withings | stránka podpory vrátila 403 | **Neověřeno** | – |
| Samsung Galaxy Watch4 a novější | s iPhonem nefungují („rely on Google Play services which is not supported on iOS“) | **Ověřeno**, pro nás irelevantní | [S22] |
| AutoSleep | umí použít „Apple Sleep Stages“; v režimu fází „updates have been made to the way Apple Health records the data“; co přesně zapisuje, neuvádí | **Neověřeno** | [S23] |
| Pillow | fáze ukazuje v aplikaci; co zapisuje do Zdraví, stránka neuvádí | **Neověřeno** | [S24] |

- *Odvozeno, jistota střední:* zdroj bez fází zapíše spánek jako `asleepUnspecified`, případně ještě `inBed` a `awake`. Jen `asleepUnspecified` znamená podle Apple spánek bez známé fáze [S5]. Aplikace má rozpoznat, že zdroj fáze dodává, podle přítomnosti vzorků `asleepCore`, `asleepDeep` nebo `asleepREM` v dané noci. Seznamy výrobců nestačí.
- **Různé značky mají různé chyby.** Ve stejné studii WHOOP 4.0 hluboký spánek nadhodnotil o 31 min a Apple Watch ho podhodnotily o 25 min [S26]. Withings Scanwatch v této studii spojoval N3 a REM do jednoho „hlubokého“ spánku [S26]. **Ověřeno.** *Odvozeno, jistota vysoká:* minuty fází z různých zdrojů nelze míchat do jednoho obvyklého rozsahu.

---

## 2. Přesnost proti polysomnografii

### 2.1 Validace Apple (výrobce) [S15] = [R59]

- **Data:** vývoj na 1 171 nocích od 858 lidí, validace na 299 nocích od 166 jiných lidí. Validační soubor tvořily z 78 % laboratorní a z 22 % domácí PSG. Lidé byli i se spánkovou apnoí a periodickými pohyby končetin. Průměrný věk validačního souboru byl 47 (SD 16,5) let. **Ověřeno.**
- **Složení spánku ve validačním souboru podle PSG** (průměr, SD; % celkového spánku): core 65,9 (10,7), REM 21,4 (7,0), hluboký 12,8 (8,7). WASO 35,5 (31,5) min. **Ověřeno.** Tabulka v PDF je po převodu na text rozházená, hodnoty jsem přiřadil podle pořadí a součtu (100,1 %). *Jistota: střední až vysoká.*
- **Spánek proti bdění:** medián citlivosti 97,9 % a specificity 75,0 %. Nový algoritmus má 96,8 % a 78,9 %. **Ověřeno.**
- **Matice záměn po epochách** v procentech skutečných epoch daného stavu. Čísla jsem přečetl z obrázků v PDF. První hodnota je původní algoritmus (2022), druhá nový (watchOS 26).

| Skutečnost (PSG) ↓ / odhad hodinek → | Bdění | REM | Core | Hluboký |
|---|---|---|---|---|
| Bdění | **70 / 79** | 3 / 3,4 | 27 / 17 | 0,37 / 0,78 |
| REM | 1,2 / 1,9 | **78 / 82** | 21 / 16 | 0,28 / 0,36 |
| Core (N1+N2) | 4,3 / 5,3 | 6,3 / 5,4 | **83 / 82** | 6 / 7,5 |
| Hluboký (N3) | 0,13 / 0,51 | 0,57 / 0,34 | 38 / 32 | **62 / 68** |

- **Nejčastější chyba:** „The most common misclassification overall was true Deep sleep being classified as Core sleep.“ Každý stav se nejčastěji zaměňuje s core [S15]. **Ověřeno.**
- **Kappa pro čtyři stavy:** 0,63 (SD 0,13), s novým algoritmem 0,68 (SD 0,11).
  - Klinická kohorta (236 pacientů, 390 nocí) měla kappa 0,55 a s novým algoritmem 0,66 (SD 0,16).
  - Shodu nejvíc zhoršovaly časté přechody mezi fázemi a vyšší AHI. Mužské pohlaví a věk ji zhoršovaly jen málo. Model hodinek na ni vliv neměl.
  - **Ověřeno.**
- „Apple Watch sleep stages aren’t intended for clinical use.“ [S15] **Ověřeno.**
- **Odchylku v minutách pro jednotlivé fáze** (Bland-Altman) Apple v dokumentu neuvádí. **Ověřeno** (chybí v dokumentu).
- *Odvozeno, jistota nízká až střední:* matici jsem přepočítal na dvě typická složení noci. Předpokládám, že souhrnná procenta platí i pro jednotlivce.
  - Při složení jako ve validaci Apple (hluboký 12,8 % spánku) vychází hluboký spánek v průměru asi o 6 % nižší (starý algoritmus), resp. o 8 % vyšší (nový). Chyby se v průměru téměř vyruší.
  - Při složení mladších zdravých lidí z [S25] (94 min hlubokého spánku z 434 min) vychází podhodnocení asi 21 min (starý), resp. 11 min (nový).
  - **Chyba tedy závisí na tom, kolik hlubokého spánku člověk skutečně má.** Mladý hráč s hodně N3 ho uvidí spíš méně, než má.

### 2.2 Nezávislé studie

| Studie | Zařízení a algoritmus | Lidé | Kappa (4 stavy) | Hluboký | REM | Lehký / core | Bdění |
|---|---|---|---|---|---|---|---|
| Robbins 2024 [S25] | Apple Watch Series 8 (*odvozeno:* starý algoritmus) | 35 zdravých, 20–50 let, 1 noc v laboratoři; data z Apple Watch u 29 | 0,60 | citlivost 50,5 %; **−43 min** (PSG 94 → 51) | citlivost 82,6 %; +6 min, nevýznamně | citlivost 86,1 %; **+45 min** | citlivost 52,4 %; −7 min |
| Schyvens 2025 [S26] | Apple Watch Series 8, měřeno 4/2023–8/2024 (*odvozeno:* starý algoritmus) | 62 dospělých, 46 ± 12,6 let, 52 mužů, část s podezřením na apnoi; data z Apple Watch u 20 z 35 | 0,53 | 50,66 % epoch správně, 47,73 % jako lehký; **−25,2 min** (meze shody −86,5 až +36,1) | 68,57 % správně; **−13,4 min** (meze −78,9 až +52,2) | 83,27 % správně; **+58,8 min** (meze −39,1 až +156,6) | 52,15 % správně; −20,2 min (meze −77,9 až +37,6) |
| Lee 2023 [S28] | Apple Watch 8 a 10 dalších zařízení | 75 lidí v Koreji, včetně lidí se stížnostmi na spánek; Apple n = 26 | 0,30 („fair“) | – | – | – | – |
| Miller 2022 [S27] | Apple Watch S6 přes **aplikaci třetí strany Sleep Watch** (3 stavy, hluboký = N3 + REM); Garmin, Polar, Oura Gen2, WHOOP 3.0 | 53 zdravých aktivních, 25,4 ± 5,9 let | Apple 0,20, Garmin 0,25, Polar 0,28, Oura 0,43, WHOOP 0,44 | Garmin −52,4, Polar −40,4, Oura +2,4, WHOOP −19,6 min | Garmin +20,2, Polar −2,2, Oura −20,7, WHOOP +22,9 min | Garmin +76,0, Polar +41,8, Oura +19,8, WHOOP −15,6 min | – |

- **Robbins 2024, další výsledky** [S25]:
  - ICC minut pro Apple Watch: celkový spánek 0,85, hluboký 0,13, REM 0,37, lehký 0,37. Shoda minut hlubokého a REM spánku byla u všech tří zařízení „poor“ (ICC 0,13–0,37).
  - Oura Gen3 se od PSG v žádné fázi významně nelišil. Fitbit Sense 2 nadhodnotil lehký spánek o 18 min a podhodnotil hluboký o 15 min.
  - Studii financovala společnost Oura a první autorka je v jejím poradním sboru.
  - Autoři uvádějí, že jedna noc u zdravých lidí shodu nadhodnocuje.
  - **Ověřeno** (plný text). *Jistota: vysoká, s výhradou střetu zájmů.*
- **Schyvens 2025, další výsledky** [S26]:
  - Kappa ostatních zařízení: Fitbit Sense 0,42, Charge 5 0,41, WHOOP 4.0 0,37, Withings Scanwatch 0,22, Garmin Vivosmart 4 0,21.
  - WHOOP hluboký spánek nadhodnotil o 31,5 min a REM o 15,3 min. Garmin nadhodnotil hluboký spánek o 44,4 min.
  - Autoři píší, že zařízení s vyšší kappou (Apple, Fitbit) „could be effectively used to track prolonged and significant changes in sleep architecture“.
  - Autoři neuvádějí střet zájmů.
  - **Ověřeno** (plný text). *Jistota: vysoká.*
- **Miller 2022, výhrady** [S27]:
  - Výsledek Apple Watch nevychází z fází Apple, ale z aplikace třetí strany v 5min epochách.
  - Studii financoval Australian Institute of Sport. Skupina autorů dostává podporu od WHOOP, ten se ale na studii nepodílel.
  - **Ověřeno** (plný text).
- **Lee 2023, výhrady** [S28]: autoři jsou z firmy Asleep, jejíž aplikace v testu vyšla nejlépe. **Ověřeno** (plný text).
- **Chinoy 2021** [S29]: 34 zdravých mladých lidí (28,1 ± 3,9 let), 3 noci včetně narušené. Zařízení: Fitbit Alta HR, Garmin Fenix 5S a Vivosmart 3 a další. Výsledky: „sleep stage comparisons were mixed“, „Device sleep stage assessments were inconsistent“, na horších nocích byla zařízení horší. **Ověřeno** (abstrakt). *Jistota: střední.*
- **Metaanalýza Lambe 2026** [S30] = [R46]: hodnotila tři studie fází z Apple Watch (n = 221). Spánek a bdění rozlišují hodinky dobře, podobné fáze „moderate-to-poor“, hluboký spánek často jako lehký. **Ověřeno** (plný text). Shoda Apple Watch s PSG je tam označená za nižší než u WHOOP, Fitbit a Garmin. Opírá se ale mimo jiné o Miller 2022 s aplikací třetí strany [S27]. *Odvozeno:* toto srovnání je pro fáze od Apple slabý argument.
- **Nový algoritmus (watchOS 26):** nezávislou validaci proti PSG jsem nenašel (jedno vyhledávání). *Jistota: střední.*

**Souhrn chyb Apple Watch** (Series 8, starý algoritmus; **ověřeno** v [S25, S26], *jistota vysoká*):

- hluboký spánek: podhodnocený o 25–43 min,
- core / lehký: nadhodnocený o 45–59 min,
- bdění: podhodnocené o 7–20 min,
- REM: nekonzistentně (+6 min nevýznamně, resp. −13 min).

U jiných značek má chyba v hlubokém spánku různý směr [S26, S27]. *Odvozeno:* směr i velikost chyby jsou vlastnost konkrétního zařízení a algoritmu, ne obecné pravidlo.

### 2.3 Jak moc se fáze mění samy od sebe, noc od noci

- **Israel 2012** [S31]: 22 dobrých spáčů a 54 lidí s insomnií v laboratoři. „With the exception of percent stage 3+4 sleep; visually scored sleep outcomes did not exhibit short-term stability across study nights.“ Závěr: „one night of data is unlikely to generate reliable estimates of PSG-assessed sleep duration, continuity or architecture, with the exception of slow wave sleep.“ **Ověřeno** (abstrakt). *Jistota: střední (malý soubor).*
- **Alavi 2026** [S32]: dvě PSG do 10 dnů u 147 lidí s podezřením na střední až těžkou apnoi. Metriky architektury spánku patřily k nejproměnlivějším. **Ověřeno** (abstrakt). *Jistota: nízká pro zdravé lidi (jiná populace).*

### 2.4 Jedna noc proti trendu: co z toho plyne (odvozeno)

- **Jedna noc:** průměrná absolutní chyba Apple Watch proti PSG za jednu noc byla 31,2 min u hlubokého spánku, 26,0 min u REM, 61,4 min u lehkého spánku a 28,3 min u bdění; meze shody sahají u hlubokého spánku až k −86 min [S26]. Navíc se skutečné fáze mění noc od noci [S31]. Minuty fází z jedné noci proto nemá smysl hodnotit. *Jistota: vysoká.*
- **Trend:** užitečný je, jen pokud je chyba u daného člověka hlavně stálá (stejné hodinky, algoritmus, ruka, podobné noci). Že tomu tak je, žádný zdroj neukazuje. Všechny studie porovnávaly jen jednu noc na člověka. Jde o **předpoklad** (kapitola 7). *Jistota: nízká.*
- **Navíc chyba závisí na skutečném množství** hlubokého spánku (2.1). Skutečné změny se proto v datech z hodinek mohou jevit menší, než jsou. *Odvozeno, jistota nízká.*
- **Minimální smysluplnou změnu** žádný zdroj neuvádí. Prahy v kapitole 6 jsou naše volba.
- **Změna algoritmu:** watchOS 26 posunul klasifikaci (bdění 70 → 79 %, hluboký 62 → 68 %) [S15]. *Odvozeno:* po aktualizaci hodinek se obvyklý rozsah hráče může posunout, aniž by se jeho spánek změnil.

---

## 3. K čemu jednotlivé fáze jsou

### 3.0 Jak vypadá noc

- **Cykly:** NREM a REM se během noci střídají 4–6×, jeden cyklus trvá v průměru 90 min [S41]. **Ověřeno** (abstrakt). *Jistota: vysoká.*
- **Hluboký spánek je hlavně na začátku noci:** stadium 3 „occurs in longer periods during the first half of the night“ [S40]. SWS „predominates in the initial segment of sleep“, pozdější část noci je „where REM is dominant“ [S67]. **Ověřeno.** *Jistota: vysoká.*
- **REM je hlavně na konci noci:** „REM sleep first occurs about 90 minutes after falling asleep“, delší REM úseky přicházejí „later in the sleep session“ [S40]. **Ověřeno.** *Jistota: vysoká.*
- **Zkrácená noc bere hlavně REM a N2 (experiment u lidí):**
  - Brunner 1990 omezil spánek na první 4 h obvyklé doby. Stadia 1 a 2 i REM se zkrátila, SWS se významně nezměnil. V první noci zotavení se zvýšil SWS, REM se zvýšil v první i druhé noci [S39].
  - Při omezení na zhruba 5 h se N1, N2 a REM zkracují a podíl SWS často roste [S38].
  - **Ověřeno.** *Jistota: střední až vysoká (malé experimenty, ale konzistentní).*
  - *Odvozeno:* brzký budík před ranním zápasem nebo prací ubere hlavně REM a pozdní N2, hluboký spánek skoro ne.

### 3.1 Hluboký spánek (N3, SWS), u Apple „Deep“

- **Co to je:** stadium N3 podle AASM [S3]. Apple ho popisuje jako „Stage N3 or slow-wave sleep“ [S15]. **Ověřeno.**
- **Růstový hormon (asociace u lidí, silná):**
  - U dospělých přichází nejpravidelnější pulz růstového hormonu krátce po usnutí, s první fází SWS. U mužů se s SWS kryje asi 70 % spánkových pulzů a množství vyloučeného hormonu koreluje s množstvím SWS [S34].
  - U 149 zdravých mužů souviselo množství růstového hormonu se SWS nezávisle na věku (P < 0,001) [S33].
  - **Ověřeno** (abstrakty). *Jistota: vysoká pro asociaci.*
- **„Regenerace svalů“ (hypotéza):**
  - Dattilo 2011 to v názvu i textu nazývá „a new and promising hypothesis“: spánkový dluh podle ní posouvá rovnováhu k odbourávání bílkovin a zhoršuje obnovu svalů po zátěži [S35].
  - Halson 2014: „It has been hypothesized that sleep, and in particular slow-wave sleep (SWS) or deep sleep, is important for recovery in athletes. While there is minimal research specifically in athletes…“ [S36].
  - Podporou je hlavně studie 6 ultramaratonců: po závodě na 92 km se jim prodloužil celkový spánek i SWS [S37].
  - Přehled pro fotbal (Giannaki 2026) píše, že N3 je „essential for physical recovery“ [S44]. Primární důkazy tak silné tvrzení nepodporují.
  - **Ověřeno.** *Jistota, že je to prokázané: nízká.*
- **Homeostatická regulace:** množství SWS odpovídá délce předchozího bdění [S36]. Při omezení spánku se SWS zachová a v noci zotavení stoupne [S39, S38]. **Ověřeno.** *Jistota: vysoká.* Přehled Dijk 2009 jsem otevřít nemohl (kapitola 7).
- **Pocit odpočinutí (asociace):** podle přehledu Ishii 2024 je SWS „the only sleep stage associated with subjective feelings of rest“ (cituje Keklund a Åkerstedt 1997) [S38]. **Ověřeno** (sekundárně). *Jistota: nízká až střední.*
- **Paměť (model):** během SWS pomalé oscilace, vřetena a ripply koordinují přesun paměťových stop z hipokampu do kůry [S45]. **Ověřeno** (abstrakt). Jde o model z pokusů na lidech i zvířatech. *Jistota: střední.*
- **Věk:**
  - U mužů klesl podíl SWS z 18,9 % ve věku 16–25 let na 3,4 % ve věku 36–50 let, s paralelním poklesem růstového hormonu [S33]. Hodnoceno staršími pravidly skórování.
  - Metaanalýza Ohayon 2004 uvádí u dospělých pokles podílu SWS s věkem [S42].
  - Metaanalýza Boulos 2019 (pravidla AASM 2007/2012, 5 273 lidí) změnu podílu N3 s věkem jako významnou nenašla (−0,1 % za dekádu, 95% CI −0,1 až 0,0) [S43].
  - **Ověřeno** (abstrakty). *Odvozeno:* velikost poklesu s věkem závisí na pravidlech skórování a výběru lidí. Ohayon sám píše, že kvalita výběru účastníků velikost efektu výrazně mění. *Jistota: střední.*
- **Pro fotbalistu (odvozeno):** hluboký spánek je přirozeně hlavně v první polovině noci a při krátké noci se zachová. Hráč s pozdním usínáním po večerním zápase tedy pravděpodobně přichází hlavně o REM, ne o hluboký spánek. Vztah minut hlubokého spánku z hodinek k regeneraci nebo výkonu nikdo neukázal.

### 3.2 REM

- **Co to je:** REM podle AASM [S4]. Svaly jsou ochablé, oči se rychle pohybují, mozková aktivita se blíží bdění [S15, S40]. **Ověřeno.**
- **Paměť (model, hypotéza):**
  - Během REM podle modelu lokálně stoupá aktivita genů spojených s plasticitou, což by mohlo podporovat „synaptic consolidation“ [S45].
  - NINDS: „Memory consolidation most likely requires both non-REM and REM sleep.“ [S40]
  - Apple: výzkum „has long suggested“ zapojení REM a hlubokého spánku do kognice, „but many questions remain unanswered“ [S15].
  - **Ověřeno.** *Jistota: nízká až střední pro konkrétní roli REM.*
- **Emoce (hypotéza):** Walker a van der Helm navrhují „a REM sleep hypothesis of emotional-memory processing“ [S46]. **Ověřeno** (abstrakt). *Jistota: nízká (sami autoři to nazývají hypotézou).*
- **Kdy v noci:** hlavně v druhé polovině (3.0). Zkrácení noci a alkohol REM ubírají nejvíc (kapitola 4).
- **Věk:**
  - NINDS: „As you age, you spend less of your time in REM sleep.“ [S40]
  - Ohayon 2004: podíl REM u dospělých s věkem klesá [S42].
  - Boulos 2019: změna podílu REM s věkem nevýznamná [S43].
  - Van Cauter 2000: REM ubývá hlavně ve vyšším věku (−10 min za dekádu mezi středním a pozdním věkem) [S33].
  - **Ověřeno.** *Jistota: střední.*
- **Sport:** u 13 profesionálních ragbistů (domácí PSG, 3 zápasy) souvisel každý střet s REM kratším o 2 min. Každých 500 m celkové vzdálenosti navíc souviselo s REM delším o 6 min, každých 100 m vysokou rychlostí s REM kratším o 7 min [S53]. **Ověřeno** (abstrakt). *Asociace, malý soubor, kontaktní sport. Jistota: nízká.*

### 3.3 Core (N1 + N2)

- **Co to je:** Apple „Core“ odpovídá N1 a N2. N2 „is predominant (often making up more than 50 percent of a night’s sleep), normal, and an important aspect of sleep physiology, containing sleep spindles and K-complexes“. Název „Core“ Apple zvolil, aby se vyhnul nevhodnému vyznění slova „light“ [S15]. **Ověřeno.**
- **Motorické učení:**
  - Walker 2002: noc spánku zrychlila naučený pohybový úkol o 20 % bez ztráty přesnosti, stejně dlouhé bdění ne. Zlepšení korelovalo s množstvím N2, hlavně pozdě v noci [S47]. *Experiment u lidí (spánek proti bdění) a korelace se stadiem.*
  - Metaanalýza Pan a Rickard 2015 (34 článků, 1 296 lidí) ale po zohlednění metodických artefaktů „no evidence that sleep enhances learning“. Spánek možná paměť stabilizuje, výsledky jsou ale nekonzistentní [S48].
  - Boutin a Doyon 2020 popisují roli spánkových vřeten při upevňování pohybové paměti. Jde o teoretický rámec [S49].
  - **Ověřeno** (abstrakty). *Jistota: nízká, že více N2 znamená lepší pohybové učení.*
  - *Odvozeno:* přenos na učení fotbalové techniky je naše úvaha, studie na sportovní dovednosti jsem nenašel.
- **Měření:** core je u Apple Watch „sběrná“ kategorie: sem padají chybně zařazené epochy všech ostatních stavů. Proto je core nejvíc nadhodnocený [S15, S25, S26]. **Ověřeno.**
- **Zkrácená noc** ubírá i N2 [S39]. **Ověřeno.**

### 3.4 Bdění (Awake)

- **Krátká probuzení jsou normální:** „brief awakenings are common in normal sleep, but they may go unrecognized by the sleeper“ [S15]. **Ověřeno.** *Jistota: vysoká.*
- **Kolik bývá bdění po usnutí (WASO) podle PSG:**
  - 32 min u zdravých lidí 20–50 let v laboratoři [S25],
  - 35,5 min ve validaci Apple (průměrný věk 47 let) [S15],
  - každou dekádu věku přibude 9,7 min WASO a 2,1 probuzení z hlubšího spánku (arousal) za hodinu [S43].
  - **Ověřeno.**
- **Kolik probuzení za noc** je u zdravých dospělých obvyklé, jsem ve zdrojích nenašel. **Neověřeno.**
- **Měření:** hodinky bdění podhodnocují: o 7 min [S25], o 20 min [S26]. Nový algoritmus správně pozná 79 % epoch bdění místo 70 % [S15]. **Ověřeno.**

### 3.5 Typické podíly fází podle zdrojů

Jen pro kontrolu věrohodnosti dat, **ne jako cíl pro hráče** (kapitola 5). Procenta z minut jsem dopočítal sám.

| Zdroj | Lidé | Metoda | N1+N2 (core) | N3 (hluboký) | REM | WASO |
|---|---|---|---|---|---|---|
| Giannaki 2026 [S44], přehled | mladí dospělí | souhrn literatury | N1 asi 5 %, N2 asi 50 % | 20–25 %, s věkem ubývá | neuvedeno | – |
| Robbins 2024 [S25] | 20–50 let, zdraví, n = 29 | PSG, 8 h v posteli | 244 min (56 %) | 94 min (22 %) | 96 min (22 %) | 32 min |
| Apple, validace [S15] | 47 ± 16,5 let, včetně poruch spánku | PSG | 65,9 % | 12,8 % | 21,4 % | 35,5 min |
| Schyvens 2025 [S26], podsoubor s Apple | celý soubor 46 ± 12,6 let, převaha mužů | PSG | 246 min (59 %) | 71 min (17 %) | 101 min (24 %) | 58 min |
| Van Cauter 2000 [S33] | zdraví muži | PSG, starší pravidla | – | 18,9 % (16–25 let); 3,4 % (36–50 let) | – | – |

- **Ověřeno** (čísla). *Odvozeno:* pro hráče 18–40 let lze čekat zhruba 15–25 % hlubokého spánku a 20–25 % REM podle PSG. Apple Watch hluboký spánek u takových lidí spíš podhodnotí (2.1, 2.2). *Jistota: střední.*
- Konkrétní procenta ze StatPearls a z tabulek Ohayon 2004 jsem neověřil. Četl jsem jen abstrakty, které je neobsahují.

### 3.6 Fáze spánku u sportovců: co je známo

- **Konsenzus Walsh 2021:** doporučuje individuální přístup a odmítá jednotné „7–9 h“ [S50] = [R54]. V abstraktu o fázích nic není. **Ověřeno** (abstrakt).
- Halson 2014: „minimal research specifically in athletes“ [S36]. **Ověřeno.**
- Giannaki 2026 (fotbal): „there are very limited data on sleep architecture in soccer players“. Studie s pásky WHOOP nenašla rozdíl v architektuře spánku po domácích a venkovních zápasech [S44]. **Ověřeno.**
- Přehledy Vitale 2019 a Fullagar 2015 řeší dopad nedostatku spánku na výkon, ne fáze [S51, S52]. **Ověřeno** (abstrakty).
- *Závěr, odvozeno:* údaje o fázích u sportovců jsou vzácné a malé (6 ultramaratonců [S37], 13 ragbistů [S53]). Pro žádné cílové hodnoty fází u fotbalistů nic nemluví. *Jistota: střední až vysoká.*

---

## 4. Co fáze spolehlivě mění

### 4.1 Přehled

| Faktor | Vliv na fáze | Dávka a podmínky | Typ důkazu | Jistota | Zdroj |
|---|---|---|---|---|---|
| **Alkohol** | REM nastupuje později a je ho méně; hluboký spánek v první polovině noci přibývá; druhá polovina noci je neklidnější | REM narušený už při ≤ 0,50 g/kg (asi 2 standardní nápoje), s dávkou hůř; usínání a nástup N3 se zkrátí až od ≥ 0,85 g/kg (asi 5 nápojů); vliv na celkový spánek nejistý | metaanalýza 27 studií + přehled laboratorních studií | vysoká | [S58], [S57] = [D2] |
| **Kofein** | hluboký spánek (N3) −11,4 min (−1,4 % spánku), N1 +6,1 min (+1,7 %); celkový spánek −45 min, účinnost spánku −7 %, usínání +9 min, WASO +12 min | modelový odhad (podle dávky): káva (107 mg / 250 ml) 8,8 h před spaním, aby celkový spánek neklesl; předtréninkový nápoj (217,5 mg) 13,2 h před spaním | metaanalýza 24 studií | vysoká pro směr, střední pro přesné hranice | [S59] |
| **Večerní cvičení** | SWS +1,3 p. b., stadium 1 −0,9 p. b., REM nastupuje o 7,7 min později | intenzivní cvičení končící ≤ 1 h před spaním může prodloužit usínání a zhoršit celkový spánek a účinnost spánku | metaanalýza 23 experimentů | střední až vysoká | [S60] |
| **Večerní intenzivní trénink** | REM −2,34 %, jinak beze změny | intenzivní trénink končící 0,5–4 h před spaním; 2–4 h před spaním spánek nenarušil; pravidelný večerní intenzivní trénink spánek nenarušil | metaanalýza 15 akutních studií, 194 lidí 18–50 let | střední | [S61] |
| **Cvičení obecně** | jednorázové cvičení: malý příznivý vliv na SWS, stadium 1 a celkový spánek, „small effect“ na REM (směr v abstraktu neuveden) | – | metaanalýza 66 studií | střední | [S62] |
| **Zkrácená noc, pak zotavení** | zkrácení: N1, N2 a REM ubude, SWS se zachová; zotavení: SWS stoupne v první noci, REM v první i druhé | spánek omezený na první 4 h, 2 noci | experiment | střední až vysoká | [S39], [S38] |
| **Horko a vlhkost v ložnici** | s přikrývkou a oblečením horko přidá bdění a ubere SWS i REM; 32 °C a 80 % vlhkosti ubere SWS, REM ne; chlad s přikrývkou fáze nemění | – | přehled laboratorních studií | střední | [S67] |
| **Obrazovka před spaním** | tablet se čtečkou (LE-eBook) „reduces the amount and delays the timing of REM sleep“, prodlouží usínání a posune vnitřní hodiny; čtení na mobilu bez modrého filtru ubralo N3 v první čtvrtině noci u mladých mužů | asi 4 h čtení na tabletu (podle sekundárního zdroje); 90 min na mobilu | malé experimenty (12 lidí podle sekundárního zdroje; 35 mužů) | nízká až střední, studie se liší v tom, kterou fázi zasáhnou | [S63], [S64] |
| **Jídlo** | málo sacharidů: více N3; hodně sacharidů: více REM; kvalita sacharidů fáze nemění | – | metaanalýza 11 článků | nízká až střední | [S66] |
| **Pozdní tučné jídlo** | korelace s REM a dalšími ukazateli, u žen a mužů odlišná | – | asociace, 52 lidí | nízká | [S65] |
| **Pravidelný rozvrh** | doporučován jako zásada spánkové hygieny („consistent sleep pattern“, „consistent bedtime“); přímý vliv na fáze jsem nenašel | – | přehledy | nízká pro fáze | [S56], [S44] |

### 4.2 Poznámky k jednotlivým faktorům

- **Alkohol a definice „standardního nápoje“:** převod na nápoje (≤ 0,50 g/kg ≈ 2, ≥ 0,85 g/kg ≈ 5) je od autorů [S58]. V různých zemích se standardní nápoj liší. *Odvozeno:* kategorie „3 a víc“ z deníku návyků (DAY_PLANNING.md, kapitola 4) leží nad dávkou, kde už metaanalýza vidí úbytek REM.
- **Kofein a hranice „po 14:00“:** DAY_PLANNING.md původně používal hranici 14:00; kód dnes bere osobní čas (obvyklé usínání − 9 h, 14:00 jen bez dat). Při usínání ve 22:45 je to 8,75 h, tedy zhruba odpovídá modelovému odhadu 8,8 h z [S59] pro kávu se 107 mg (pro menší dávku neplatí tak přísně, pro větší nestačí). Pro předtréninkové nápoje (13,2 h) by hranice musela být dřív. *Odvozeno.* O vlivu kofeinu na REM abstrakt [S59] nic neříká, takže to nevím.
- **Večerní zápasy ve fotbale:**
  - Nédélec 2019: po zápasech s výkopem po 18:00 klesl čas v posteli o 1:39 h a celkový spánek o 1:32 h proti tréninkovým dnům. 90 % hráčů hlásilo horší spánek [S54]. Měřeno **jen aktigrafií, bez fází**.
  - Fullagar 2016: 20 vysoce trénovaných amatérů, výkop ve 20:45. Bez zvláštní spánkové hygieny měli v noci po zápase kratší spánek než obvykle. Krátká spánková hygiena spánek prodloužila, ale fyzickou regeneraci nezlepšila [S55]. Spánek se měřil objektivně, metodu abstrakt neuvádí, fáze ne.
  - PSG studii fází po večerním fotbalovém zápase jsem nenašel. Nejbližší je ragby [S53].
  - **Ověřeno.** *Jistota: střední.*
  - *Odvozeno, jistota nízká až střední:* když se po večerním zápase usne později a vstává se ve stejný čas, podle [S39] se ztratí hlavně REM a N2. Hluboký spánek spíš neubude: samotné cvičení ho mírně zvyšuje [S60, S62] a zkrácení noci ho nemění [S39]. Po fotbalovém zápase to ale nikdo nezměřil.
- **Zotavení po nedostatku spánku:** často se uvádí, že se nejdřív vrací SWS a REM až později. Brunner 1990 ukazuje SWS v první noci zotavení a REM v první i druhé noci. Autoři píší, že „a REM sleep deficit gives rise to an immediate rebound when 'slow wave pressure' is low“ [S39]. **Ověřeno.** *Odvozeno:* návrat REM se táhne déle, ale začíná hned.
- **Světlo:** přesná čísla REM ze studie Chang 2015 jsem v plném textu neotevřel. Ověřil jsem jen větu z části „Significance“ a abstrakt [S63]. Studie Höhn 2024 na mladých mužích nenašla vliv na upevnění paměti [S64].

### 4.3 Co dobré důkazy nemá

- **Doplňky, které mají zvýšit hluboký spánek:**
  - Halson 2014 uvádí sacharidy, tryptofan, kozlík a melatonin jako „promising potential interventions“ a volá po dalším výzkumu [S36].
  - Vitale 2019 varuje, že sportovci mohou sahat po „supplements with potentially serious side effects“ [S51].
  - Ve zdrojích, které jsem četl, žádný doplněk prokazatelně nezvýšil N3 s přínosem pro výkon. Systematicky jsem doplňky nevyhledával.
  - *Jistota: střední (absence důkazu v přečtených zdrojích).*
- **Optimalizace výkonu podle fází:** žádnou studii, která by ukázala, že sledování nebo „zvyšování“ fází zlepší sportovní výkon, jsem nenašel. Gottlieb 2026 naopak varuje před nočními skóre bez výkladu [S69]. *Jistota: střední.*
- **Cílové podíly fází** (např. „20 % hlubokého“) pro konkrétního člověka: zdroje uvádějí jen populační průměry s velkým rozptylem (3.5). Validní individuální cíl neexistuje. *Odvozeno, jistota vysoká.*
- **Nikotin a konopí:** nehledal jsem.

---

## 5. Ortosomnie a pravidla formulací

### 5.1 Co je ortosomnie

- **Baron 2017** [S68], kazuistiky z ambulance pro insomnii:
  - Přibývá pacientů, kteří hledají léčbu kvůli potížím, jež si sami určili podle „periods of light or restless sleep“ v datech ze sledovače.
  - Spojení dat ze sledovače s denní únavou se může změnit v „a perfectionistic quest for the ideal sleep“.
  - Data ze sledovače pacientům často připadala věrohodnější než PSG nebo aktigrafie.
  - **Ověřeno** (abstrakt). *Typ důkazu: kazuistiky. Jistota: střední, že jev existuje; nízká pro jeho četnost.*
- **Gottlieb 2026** [S69], narativní přehled odborníků z akademické sféry a průmyslu:
  - Ortosomnie nemá jednotnou definici ani ověřená data o četnosti.
  - Nejčastěji uváděným rizikovým faktorem je opakované používání spánkových technologií.
  - Možné faktory zranitelnosti jsou perfekcionismus, úzkost o zdraví a špatné snášení nejistoty.
  - „Many current CST designs may not be benign; nightly scores without interpretive context may amplify risk.“ Riziko podle autorů „may be product-modifiable“ a nejrizikovější uživatelé mohou potřebovat sledování omezit nebo ukončit.
  - **Ověřeno** (abstrakt). *Jistota: střední.*

### 5.2 Pravidla formulací v aplikaci (odvozeno z [S68, S69] a z kapitoly 2)

1. **Žádné cíle ani normy.** Ne „cíl 20 % hlubokého spánku“, ne „doporučeno 1,5–2 h REM“, ne populační pásmo vedle hráčových dat.
2. **Žádné skóre fází, známky ani semafor.** Fáze nejsou součástí připravenosti ani doporučení tréninku (SPORTS_SCIENCE.md 5.3, bod 3).
3. **Jen vlastní rozsah:** „Obvykle u tebe 48–71 min hlubokého spánku (polovina tvých nocí).“
4. **Vždy poznámka o přesnosti,** krátce a stále viditelně: „Hodinky fáze odhadují z pohybu. Hluboký spánek často ukazují kratší. Jedna noc toho říká málo.“
5. **Žádné „měl bys“, „musíš“, „špatný“, „nedostatečný“, „málo“, „pozor“.** Hlídá to test ve všech jazycích, stejně jako v DAY_PLANNING.md.
6. **Nikdy nehodnotit stav.** Ne „tvůj hluboký spánek je špatný“, ale „posledních 7 nocí méně hlubokého spánku, než je u tebe obvyklé“.
7. **Rady jen z chování s důkazy** (alkohol, kofein, intenzivní trénink těsně před spaním, horko v ložnici, zkrácená noc), vždy s krátkým štítkem zdroje. Žádné doplňky, žádné „triky na hluboký spánek“.
8. **Vzorce, ne příčiny:** „U tebe po 3 a více nápojích: REM medián 72 min (6 nocí), bez alkoholu 95 min (21 nocí).“ Pod tím: „Je to vzorec v tvých datech, ne důkaz příčiny.“
9. **Bez upozornění a notifikací o fázích.** Fáze se jen zobrazí, když se hráč podívá.
10. **Fáze půjdou skrýt** jedním přepínačem (Gottlieb: nejrizikovějším pomůže sledovat méně [S69]).
11. **Fotbalová tvrzení přesně:** ne „hluboký spánek opravuje svaly“, ale „s hlubokým spánkem souvisí uvolňování růstového hormonu. Jestli to urychluje regeneraci svalů, zatím není prokázané.“

| Ano | Ne |
|---|---|
| „Hluboký spánek dnes 41 min. Obvykle u tebe 45–68 min.“ | „Málo hlubokého spánku! Cíl je 90 min.“ |
| „Posledních 7 nocí víc času v REM než obvykle.“ | „Skvělý REM, tvůj mozek se dobře zotavil.“ |
| „Po večerních zápasech u tebe zatím žádný jasný rozdíl v hlubokém spánku (5 a 23 nocí).“ | „Večerní zápasy ti ničí hluboký spánek.“ |
| „Kofein večer v průměru zkracuje hluboký spánek (Gardiner 2023, metaanalýza).“ | „Vyhni se kávě, jinak nebudeš regenerovat.“ |
| „Tvůj zdroj spánku (Polar Flow) do Zdraví neposílá fáze, jen délku spánku.“ | „Pro sledování regenerace potřebuješ Apple Watch.“ |

---

## 6. Co z toho plyne pro aplikaci (odvozeno)

Všechna čísla v této kapitole jsou **naše volba**. Pro amatérské fotbalisty validované hodnoty neexistují.

### 6.1 Co ukazovat

- **Za noc:** minuty v core, hlubokém spánku, REM a bdění a jejich podíl ze spánku, stejně jako to ukazuje Apple [S13]. Primární jsou minuty, procenta jsou doplněk. Volitelně jednoduchý časový průběh noci.
- **Jen z jednoho zdroje za noc:** přednost mají vzorky s fázemi, Noc vybírá `HealthSourceSelector`: zvolený zdroj, jinak nejdelší hlavní spánek, Apple Watch při rozdílu do 10 min; fáze podle Z10 ze zařízení, které je měří (DEVICE_INTEGRATIONS.md §1.1). Minuty fází z různých zdrojů se nikdy nemíchají (1.3).
- **Noc s fázemi** = aspoň jeden vzorek `asleepCore`, `asleepDeep` nebo `asleepREM`. Noci kratší než 3 h spánku a krátké spánky přes den se do statistik fází nepočítají (Apple je stejně píše bez fází [S15]).
- **Pozdní usínání po zápase** ukázat u délky spánku, ne jako „málo REM“.

### 6.2 Obvyklý rozsah hráče

- **Výpočet:** pro každou fázi medián a mezikvartilové rozpětí (25.–75. percentil) z posledních **28 nocí** s fázemi ze stejného zdroje. Rozsah se ukáže až od **14 nocí**, do té doby „sbíráme data (9/14 nocí)“.
- **Proč IQR:** je odolné vůči odlehlým nocím a dá se vysvětlit větou „polovina tvých nocí byla v tomto rozmezí“.
- **Nová řada:** když se změní typ hodinek (`productType`) nebo se změní hlavní verze watchOS (`operatingSystemVersion`; nejen přechod přes 26) [S10, S11, S15], obvyklý rozsah se začne počítat znovu. Totéž platí pro každou další hlavní verzi, i watchOS 27 (Apple hlásí další změnu měření spánku, jak, neřekl; rešerše 12/2026). Starší rozsah se ukáže s poznámkou „změnil se algoritmus hodinek, srovnání nemusí sedět“.
- **Implementováno (B10b, rozhodnutí C10):** nová řada podle hlavní verze systému zdroje (viz 6.7 a 6.8); typ hodinek se zatím nerozlišuje.

### 6.3 Kdy upozornit na odchylku (naše pravidlo)

- **Nikdy kvůli jedné noci.** Jedna noc má chybu v desítkách minut [S26] a sama o sobě je proměnlivá [S31].
- **Odchylka** = medián posledních 7 nocí (aspoň 5 z nich s fázemi) leží mimo IQR předchozích 28 nocí **a zároveň** se od mediánu těch 28 nocí liší aspoň o:
  - 15 min u hlubokého spánku a REM,
  - 30 min u core,
  - 10 min u bdění.
- **Text** je jen popis bez barev a hodnocení: „Posledních 7 nocí méně REM, než je u tebe obvyklé (medián 68 min, obvykle 82–104).“ K tomu případně souvislost s délkou spánku: „Spal jsi taky kratší dobu.“
- **Zdůvodnění prahů:** 7denní medián tlumí náhodnou chybu jednotlivých nocí. Prahy jsou zhruba polovina (u bdění třetina) průměrné absolutní chyby jedné noci u Apple Watch v [S26]: hluboký 31,2 min, REM 26,0 min, lehký 61,4 min, bdění 28,3 min. Opírají se o předpoklad stálé chyby u jednoho člověka (kapitola 7). *Jistota: nízká.*

### 6.4 Vzorce podle chování (deník návyků a kalendář zápasů)

- **Podmínky:** aspoň **5 nocí v každé skupině** za posledních 90 dní, vždy s uvedením počtu nocí. Deník návyků (kapitola 4 DAY_PLANNING.md) bere stejných 5 nocí; fáze mají stejný práh, i když jsou zatíženy větší chybou.
- **Metrika:** medián minut dané fáze v obou skupinách. Rozdíl pod 10 min se označí „zatím žádný jasný rozdíl“.
- **Zobrazit se vždy, ať vyjde rozdíl jakýmkoli směrem.** Pod tím je jedna věta, co v průměru ukazují studie, se štítkem zdroje. Neukazovat jen výsledky, které odpovídají literatuře.

| Vzorec | Skupiny | Fáze | Co v průměru ukazují studie (štítek v UI) |
|---|---|---|---|
| Alkohol | „3 a víc“ proti „žádný“ (1–2 nápoje se nepočítají) | REM | „Alkohol v průměru zkracuje REM, už od asi 2 nápojů (Gardiner 2025, metaanalýza).“ |
| Večerní zápas | noc po zápase s výkopem od 18:00 proti nocím po dnech bez zápasu | délka spánku, hluboký spánek, REM | „Po večerních zápasech hráči v průměru spí kratší dobu (Nédélec 2019, aktigrafie). Večerní cvičení samo spánek obecně nezhoršuje (Stutz 2019, metaanalýza).“ |
| Pozdní kofein | „po osobním čase kofeinu ano“ proti „ne“ (stejný návyk jako v deníku) | hluboký spánek, délka spánku | „Kofein v průměru zkracuje hluboký i celkový spánek (Gardiner 2023, metaanalýza).“ |
| Volitelně: trénink těsně před spaním | konec tréninku méně než 1 h před usnutím proti ostatním tréninkovým dnům | délka spánku, REM | „Intenzivní trénink těsně před spaním může zhoršit usínání (Stutz 2019); 0,5–4 h před spaním v průměru mírně ubírá REM (Frimpong 2021, metaanalýza).“ |

- **Vzor textu:** „U tebe po 3 a více nápojích: REM medián 72 min (6 nocí), bez alkoholu 95 min (21 nocí).“ Pod kartou je poznámka: vzorec, ne důkaz příčiny, a fáze z hodinek jsou odhad.

### 6.5 Zdroje bez fází

- Pokud hráčův zdroj spánku nedodává `asleepCore`, `asleepDeep` ani `asleepREM`, karta fází se nezobrazí. Místo ní je jedna věta: „Tvůj zdroj spánku (Polar Flow) posílá do Zdraví jen délku spánku, ne fáze.“ Délka spánku a všechno ostatní (DAY_PLANNING.md) funguje dál.
- Zdroj, který posílá jen `inBed`: ani délku spánku nepočítat jako spánek.
- Nepodsouvat nákup hodinek ani prstenu.

### 6.6 Štítky zdrojů pro UI

- „Apple 2025, validace výrobce“ [S15]
- „Robbins 2024, laboratorní studie“ [S25]
- „Schyvens 2025, laboratorní studie“ [S26]
- „Gardiner 2025, metaanalýza“ (alkohol) [S58]
- „Gardiner 2023, metaanalýza“ (kofein) [S59]
- „Stutz 2019, metaanalýza“ [S60]
- „Frimpong 2021, metaanalýza“ [S61]
- „Brunner 1990, experiment“ [S39]
- „Van Cauter 2000, studie s PSG“ [S33]
- „Okamoto-Mizuno 2012, přehled“ [S67]
- „Nédélec 2019, aktigrafie“ [S54]
- „Baron 2017, kazuistiky“ [S68]

### 6.7 Co je implementováno (29. 11. 2026)

Kód: `Packages/AppCore/Sources/AppCore/SleepStages.swift`, texty `SleepStageStrings*.swift` (6 jazyků), UI `iOSApp/SleepStageViews.swift`, testy `SleepStagesTests`. Odchylky od návrhů výše jsou záměrné:

- **Noc:** fáze jen z hlavního spánku vybraného zdroje (od prvního do posledního vzorku spánku; u rozdělené noci, tedy s bděním nad 2 h mezi částmi, od začátku první do konce poslední části, a stejný konec je čas probuzení `SleepNight.endedAt`, od něhož se počítají „minuty po probuzení“ u ranního HRV; část před polednem se bere jako součást noci). Zdřímnutí se počítají do celkové délky spánku, do fází ne. Kde se vzorky jednoho zdroje překrývají, vyhrává hluboký > REM > core > bdění; `inBed` se ignoruje. Noc má fáze, jen když je aspoň 80 % jejího spánku s fází.
- **Jedno zařízení:** porovnávají se jen noci zařízení, které zapsalo fáze poslední noci s fázemi (1.3), podle zařízení fází (`SleepNight.stageSource`), ne podle zdroje délky spánku.
- **Obvyklý rozsah:** medián ± robustní rozptyl (1,4826 × MAD), tedy zhruba prostřední dvě třetiny nocí, z 28 nocí před minulou nocí, bez dnů nemoci; ukáže se od 14 nocí. Zvolili jsme ho místo IQR ze 6.2 kvůli zadání a shodě s ostatními ukazateli aplikace (`Stats.robustSpread`).
- **Odchylka:** nikdy za jednu noc. Medián posledních 7 nocí (aspoň 5 s fázemi) musí ležet mimo obvyklý rozsah (v celých minutách, jak je řádek ukazuje, takže „medián 105 min“ nikdy nestojí vedle „obvykle 45–105“) **a** od mediánu se lišit aspoň o 15 min (hluboký, REM), 30 min (core) nebo 10 min (bdění). Text je neutrální („Posledních 7 nocí méně než obvykle (medián 30 min)“), bez barev. Když je týden pod obvyklým rozsahem a jeho noci jsou zároveň aspoň o 30 min kratší, přidá se věta o kratších nocích (Brunner 1990). 7 nocí se s 28 nocmi rozsahu překrývá stejně jako u délky spánku; posun se tím jen tlumí.
- **Řádek fáze:** minuty a pod nimi pásmo obvyklého rozsahu s tečkou minulé noci (`SleepStageGauge`); rozsah v číslech je na kartě fáze po klepnutí.
- **Poznámka o přesnosti** (5.2, bod 4) je vidět vždy, když sekce ukazuje minuty fází: u pruhu minulé noci i u vzorců, také když minulá noc fáze nemá (`SleepStageReport.showsAccuracyNote`). Viditelná je krátká věta (`estimateNote`, s řádky doplněná o význam pásma a tečky), celý text a vysvětlení jsou pod „i“.
- **Vzorce (aspoň 8 nocí v každé skupině, 90 dní):** REM po 3 a více drincích proti večerům bez alkoholu, při méně než 8 takových nocích po jakémkoli alkoholu; hluboký spánek a REM po večerních zápasech (výkop od 18:00), při méně než 8 po zápasových dnech; hluboký spánek po pozdním kofeinu. Alkohol a kofein vynechávají noci po zápase jako deník návyků. Vzorec se ukáže jen při rozdílu aspoň 10 min (core 20 min), v obou směrech, se štítkem „jasné / náznak“ z `PatternTest` („jasné“ jen při 90% intervalu potvrzeném v obou polovinách nocí). Věta „zatím žádný jasný rozdíl“ (6.4) se neukazuje, aby sekce nerostla.
- **Karty fází:** k čemu fáze je, co pomáhá, co ji narušuje (se štítky zdrojů z 6.6 a dalších: Ebrahim 2013, Chang 2015, Walker 2002, Pan a Rickard 2015, Boulos 2019, Halson 2014), jak přesné to je a síla důkazů.
- **Nezavedeno (otevřené):** přepínač na skrytí fází (5.2, bod 10), nová řada rozsahu po změně typu hodinek (po změně hlavní verze watchOS je od B10b, 6.8), vzorec „trénink těsně před spaním“ (6.4).
- **Hodinky a prsten zároveň (rozhodnuto 4. 12. 2026, Z10):** délka noci se dál vybírá podle nejdelšího hlavního spánku (hodinky vyhrají při rozdílu do 10 min). Fáze se berou zvlášť: ze zvoleného zdroje spánku, pokud tu noc fáze zapsal, jinak z hodinek, které je zapsaly, jinak z jiného zařízení s fázemi (nejdelší hlavní spánek). Kdo nosí obojí, má fáze každou noc z hodinek.

### 6.8 Sleep sheet: sbalené fáze, pravidelnost, směny, nová řada (B10b)

Kód: `SleepProfile.swift` (profil a pravidelnost), `SleepStages.swift` (řady), `SleepPlan.swift`, `ReadinessScoreReport.swift` (pořadí vět), UI `SleepSettingsViews.swift`, `SleepStageViews.swift`; texty `SleepProfileStrings*.swift` (6 jazyků); testy `SleepPresentationTests`.

- **Sbalené fáze (C10):** sekce s fázemi je ve výchozím stavu sbalená, jedno klepnutí ji otevře. Poznámka o přesnosti a celková délka spánku nahoře zůstávají vidět vždy. Schované se nic neztrácí, jen se otevírá záměrně.
- **Otázka na potřebu spánku (C10):** „Kolik hodin spánku potřebuješ pro dobré odpočinutí?“ v úvodu a v Nastavení spánku (neutrální formulace v každém jazyce). Odpověď je výchozí odhad potřeby, dokud není dost dobrých nocí (5, viz DAY_PLANNING.md 2); potom se spočtená hodnota ukazuje a odpověď vedle ní jako kontrola, když se liší o 1 h a víc (**naše volba**). Meze 7 až 10 h platí dál. Zdroj: Walsh 2021 [R54] (individualizovat), Sargent 2021: 175 elitních sportovců, potřeba zjištěná jedinou otázkou, potřeba 8,3 h proti spánku 6,7 h (doi 10.1123/ijspp.2020-0896; poznámka 05 ř. 45).
- **Pravidelnost (P21):** průměrný čas usnutí a probuzení až od 7 nocí v posledních 28 dnech (**7 nocí podle Leota 2026, doi 10.1093/sleep/zsag040, jen abstrakt, část autorů z WHOOP; okno 28 dní je naše volba**). Kolísání mezi nocemi až od 44 nocí v posledních 84 dnech (44 nocí je počet z téže studie pro SD času usnutí; okno 84 dní je naše volba), jen u času usnutí. Jen informace, bez cíle, odznaku a hodnocení. Průměr se počítá kruhově (po půlnoci nevznikají chyby). Čas usnutí je začátek první části hlavního spánku (`SleepNight.startedAt`).
- **Směny (P22):** přepínač „Pracuji na směny“ a štítek noci („noční směna“, „neobvyklá noc“, jen pro posledních 10 nocí; **10 nocí je naše volba**). Označená noc se nepočítá do pravidelnosti, obvyklého rozsahu, spánkové potřeby ani obvyklého vstávání a s obvyklými nocemi se nesrovnává (pravidlo „pod obvyklým“ se na ni nepoužije, skóre ji bez odchylky vynechá); dospávání se nikdy nepopisuje jako chyba; texty o pravidelnosti pro pracujícího na směny nikdy nejsou cíl. **Krátká noc zůstává krátkou nocí:** pravidlo 6 hodin a méně i třídenní dluh platí i pro označenou noc, v semaforu, v grafu regenerace i ve skóre (**naše volba po revizi 20. 12. 2026**: štítek nesmí schovat čtyřhodinovou noc před tréninkem; rešerše říká jen „vyřadit z pravidelnosti a z obvyklého rozsahu“). Zdroj: konsenzus NSF (Sletten 2023, 63 prací, upravená metoda Delphi; velikost panelu abstrakt neuvádí; doi 10.1016/j.sleh.2023.07.016; jen abstrakt).
- **Čas odjezdu (P23):** volitelný u zápasu venku (v kalendáři zápasů i v editoru). Vstávání je nejpozději **hodinu před odjezdem** (`SleepPlanner.wakeBeforeDepartureMinutes`), když je to dřív než 3 h před výkopem; při shodě platí pravidlo výkopu. Rešerše (poznámka 32, ř. 445) říká jen „odvodit vstávání a večerku od odjezdu“, studie o brzkém odjezdu amatérů nenašla; **hodina na přípravu je naše volba**, text ji označuje jako odhad. Tři hodiny patří jen k výkopu (první verze B10b je použila i na odjezd, revize 20. 12. 2026 to opravila). Žádná nová notifikace ani připomínka nabíjení (nedoporučeno); připomínky jdou jen přes stávající výpočet času do postele.
- **Nová řada po hlavní verzi watchOS (C10):** `HealthSleepSample.osMajor` z `HKSourceRevision.operatingSystemVersion.majorVersion` [S10], jen u Apple Watch (aplikace prstenu běží na telefonu, jeho verze je verze iOS). Nejnovější hlavní verze mezi vzorky fází noci je `SleepNight.stagesOSMajor`; obvyklý rozsah fází a vzorce se počítají jen z nocí stejné řady, noc bez známé verze patří do každé. Když jsou starší noci stejného zdroje, ukáže se jedna věta s „pravděpodobně“. **Celková délka spánku si řadu drží** (naše volba: měření celku se mění méně než fáze). **Cena:** hráč na několik týdnů (do 14 nocí) přijde o srovnání fází. Neověřeno na skutečných hodinkách: že verze u vzorků fází je verze watchOS.
- **Rozhodnutí o verzi analýzy:** nic uloženého se nemění (`SleepNight` se počítá z HealthKitu při každém spuštění), verze analýzy zůstává.
- **Kde jsou nová pole:** všechna v `AppSettings.sleepProfile` (jen telefon a vlastní záloha; chybějící pole se dekódují jako prázdná). Čas odjezdu je podle id zápasu mimo `Fixture`, takže ho obnovení kalendáře nesmaže a hodinky ho nedostanou. Nesdílí se do sdílené nahrávky (`SessionRecord.forSharing` nemá nastavení), komunitní profil bere z nastavení jen zemi, soutěž, klub a post, `WatchSettings` se skládá z vybraných polí. `sleepProfile` nevynucuje přepočet (`changesAnalysis`).
- **Ráno v den zápasu (C10):** negativní hodnocení noci není nikdy první věta ranní obrazovky v den zápasu. Pořadí: nejdřív číslo proti obvyklému, potom věta o zápase, spánek až poslední; nic se neskrývá. Texty, které mohou otevírat hodnocením spánku: první řádek karty připravenosti (`ReadinessScoreReport.sentences`), poznámky `readiness.notes` (sdílená příčina „krátká noc“, dny mimo pro spánek), řádek komponenty spánku, hlavička spánku v PersonalInsights (`slShort`, `slBelow`; jen v listu Spánek, ten se otevírá záměrně), postřeh `ciShortNight`, důvod `reasonShortNight` (v den zápasu se nepoužije) a nápověda `slHintShortNights` pod řádkem spánku. Věta B10a `eveningMatchExpected` je pro ráno po večerním zápase a zůstává beze změny.

---

## 7. Předpoklady a co zůstalo neověřené

### Předpoklady (co by je vyvrátilo)

- **Chyba hodinek je u jednoho člověka převážně stálá, takže trend má smysl.** Vyvrátila by ho studie s více nocemi na člověka, která ukáže velkou náhodnou složku chyby i u stejných hodinek a algoritmu.
- **Nový algoritmus (watchOS 26) je přesnější.** Zatím jen podle Apple [S15]. Nezávislá studie s horšími výsledky by to změnila.
- **Okna 28 a 14 nocí, IQR, 7denní medián a prahy 15/30/10 min a 10 min u vzorců jsou naše volba.** Změnit je, pokud se v datech ukáže, že upozornění chodí příliš často (víc než asi jednou měsíčně u stabilního hráče) nebo nikdy.
- **Zdroj bez vzorků core, deep ani REM fáze nemá.** Vyvrátil by ho zdroj, který fáze zapisuje jinou hodnotou. To by se ukázalo v datech testerů.

### Neověřeno

- Dijk 2009, „Regulation and functional correlates of slow wave sleep“ (J Clin Sleep Med 5(2 Suppl):S6–S15). PubMed nemá abstrakt, stránka vydavatele vyžaduje přihlášení. Nic z něj necituji.
- StatPearls „Physiology, Sleep Stages“: plný text blokuje reCAPTCHA. Četl jsem jen abstrakt (4–6 cyklů po 90 min) [S41]. Procenta N1/N2/N3/REM odtud neuvádím.
- Ohayon 2004: jen abstrakt, procenta podle věku neuvádím [S42].
- Chang 2015: minuty REM v plném textu nejsou dostupné. Počet 12 účastníků a 4 h čtení pocházejí z výsledku vyhledávání.
- Oficiální stránky WHOOP a Withings o Apple Health. U Garmin a Google Health chybí upřesnění, zda posílají fáze.
- Seznam modelů pro watchOS 26 na stránkách Apple.
- Obvyklý počet probuzení za noc u zdravých dospělých.
- Plné texty metaanalýz Gardiner 2023 a 2025, Stutz 2019 a Frimpong 2021. Četl jsem jen abstrakty, takže podskupiny (například dávky a časy) jsem nekontroloval.
- Plný text Walsh 2021 [S50].
- Nikotin a konopí jsem nehledal.
- Robbins 2024 je v SPORTS_SCIENCE.md vedený jako [abstrakt]. Tentokrát jsem četl plný text a čísla 43 a 45 min sedí.

---

## Zdroje (nové)

**Apple: HealthKit, podpora, validace**
- [S1] Apple Developer. HKCategoryValueSleepAnalysis. https://developer.apple.com/documentation/healthkit/hkcategoryvaluesleepanalysis (JSON: https://developer.apple.com/tutorials/data/documentation/healthkit/hkcategoryvaluesleepanalysis.json) [plný text]
- [S2] Apple Developer. HKCategoryValueSleepAnalysis.asleepCore. https://developer.apple.com/documentation/healthkit/hkcategoryvaluesleepanalysis/asleepcore [plný text]
- [S3] Apple Developer. HKCategoryValueSleepAnalysis.asleepDeep. https://developer.apple.com/documentation/healthkit/hkcategoryvaluesleepanalysis/asleepdeep [plný text]
- [S4] Apple Developer. HKCategoryValueSleepAnalysis.asleepREM. https://developer.apple.com/documentation/healthkit/hkcategoryvaluesleepanalysis/asleeprem [plný text]
- [S5] Apple Developer. HKCategoryValueSleepAnalysis.asleepUnspecified. https://developer.apple.com/documentation/healthkit/hkcategoryvaluesleepanalysis/asleepunspecified [plný text]
- [S6] Apple Developer. HKCategoryValueSleepAnalysis.asleep (deprecated). https://developer.apple.com/documentation/healthkit/hkcategoryvaluesleepanalysis/asleep [plný text]
- [S7] Apple Developer. HKCategoryValueSleepAnalysis.awake. https://developer.apple.com/documentation/healthkit/hkcategoryvaluesleepanalysis/awake [plný text]
- [S8] Apple Developer. HKCategoryValueSleepAnalysis.inBed. https://developer.apple.com/documentation/healthkit/hkcategoryvaluesleepanalysis/inbed [plný text]
- [S9] Apple Developer. HKCategoryValueSleepAnalysis.allAsleepValues. https://developer.apple.com/documentation/healthkit/hkcategoryvaluesleepanalysis/allasleepvalues [plný text]
- [S10] Apple Developer. HKSourceRevision.operatingSystemVersion. https://developer.apple.com/documentation/healthkit/hksourcerevision/operatingsystemversion [plný text]
- [S11] Apple Developer. HKSourceRevision.productType. https://developer.apple.com/documentation/healthkit/hksourcerevision/producttype [plný text]
- [S12] Apple Newsroom, 12. 9. 2022. watchOS 9 is available today. https://www.apple.com/newsroom/2022/09/watchOS-9-is-available-today/ [plný text]
- [S13] Apple Support. Track your sleep on Apple Watch and use Sleep on iPhone (publikováno 14. 9. 2026). https://support.apple.com/en-us/108906 [plný text]
- [S14] Apple Support. Update your Apple Watch (publikováno 12. 11. 2026). https://support.apple.com/en-la/108926 [plný text]
- [S15] Apple. 2025 (říjen, aktualizace verze 2023). Estimating Sleep Stages from Apple Watch. https://www.apple.com/health/pdf/Estimating_Sleep_Stages_from_Apple_Watch_Oct_2025.pdf = [R59] [plný text včetně matic záměn, které jsou v PDF jen jako obrázky]

**Cizí zařízení a aplikace**
- [S16] Oura Support. Apple Health Integration (aktualizace 14. 10. 2026). https://support.ouraring.com/hc/en-us/articles/360025438734-Apple-Health-Integration [plný text]
- [S17] Garmin Support. Sharing Your Garmin Connect Data With Apple Health. https://support.garmin.com/en-US/?faq=lK5FPB9iPF5PXFkIpFlFPA [plný text]
- [S18] Polar Support. Connecting Polar Flow with Apple Health. https://support.polar.com/en/support/connecting_polar_flow_with_apple_health [plný text]
- [S19] WHOOP Community. Apple Health – Missing Sleep Stage Data from WHOOP (vlákno od 14. 9. 2025, poslední příspěvek 2. 7. 2026). https://www.community.whoop.com/t/apple-health-missing-sleep-stage-data-from-whoop/8192 [plný text; anekdotické]
- [S20] 9to5Mac, 3. 8. 2026. Google Health adds two-way Apple Health syncing on iPhone. https://9to5mac.com/2026/08/03/google-health-adds-two-way-apple-health-syncing-on-iphone/ [plný text; sekundární]
- [S21] TechTimes, 4. 8. 2026. Fitbit Reaches Apple Health in New Google Health Update, HRV Still Blocked. https://www.techtimes.com/articles/322971/20260804/fitbit-reaches-apple-health-new-google-health-update-hrv-still-blocked.htm [plný text; sekundární]
- [S22] Samsung US. Galaxy smart watch and phone compatibility. https://www.samsung.com/us/support/answer/ANS10004668/ [plný text]
- [S23] App Store. AutoSleep Track Sleep on Watch. https://apps.apple.com/us/app/autosleep-track-sleep-on-watch/id1164801111 [plný text; tvrzení výrobce]
- [S24] App Store. Pillow: Sleep Tracker. https://apps.apple.com/us/app/pillow-sleep-tracker/id878691772 [plný text; tvrzení výrobce]

**Přesnost měření**
- [S25] Robbins R, Weaver MD, Sullivan JP, Quan SF, Gilmore K, Shaw S, Benz A, Qadri S, Barger LK, Czeisler CA, Duffy JF. 2024. Accuracy of three commercial wearable devices for sleep tracking in healthy adults. Sensors 24(20):6532. https://doi.org/10.3390/s24206532 = [R60] [plný text]
- [S26] Schyvens AM, Peters B, Van Oost NC, Aerts JM, Masci F, Neven A, Dirix H, Wets G, Ross V, Verbraecken J. 2025. A performance validation of six commercial wrist-worn wearable sleep-tracking devices for sleep stage scoring compared to polysomnography. Sleep Adv 6(2):zpaf021. https://doi.org/10.1093/sleepadvances/zpaf021 [plný text]
- [S27] Miller DJ, Sargent C, Roach GD. 2022. A validation of six wearable devices for estimating sleep, heart rate and heart rate variability in healthy adults. Sensors 22(16):6317. https://doi.org/10.3390/s22166317 [plný text]
- [S28] Lee T, Cho Y, Cha KS, et al. 2023. Accuracy of 11 wearable, nearable, and airable consumer sleep trackers: prospective multicenter validation study. JMIR Mhealth Uhealth 11:e50983. https://doi.org/10.2196/50983 [plný text]
- [S29] Chinoy ED, Cuellar JA, Huwa KE, et al. 2021. Performance of seven consumer sleep-tracking devices compared with polysomnography. Sleep 44(5):zsaa291. https://doi.org/10.1093/sleep/zsaa291 [abstrakt]
- [S30] Lambe R, Baldwin M, O’Grady B, Schumann M, Caulfield B, Doherty C. 2026. The accuracy of Apple Watch measurements: a living systematic review and meta-analysis. NPJ Digit Med 9:63. https://doi.org/10.1038/s41746-025-02238-1 = [R46] [plný text]
- [S31] Israel B, Buysse DJ, Krafty RT, Begley A, Miewald J, Hall M. 2012. Short-term stability of sleep and heart rate variability in good sleepers and patients with insomnia: for some measures, one night is enough. Sleep 35(9):1285–1291. https://doi.org/10.5665/sleep.2088 [abstrakt]
- [S32] Alavi A, Costa E, Matsumoto MMS, et al. 2026. Comprehensive evaluation of night-to-night variability in polysomnography metrics and apnea-hypopnea index-based diagnostic reclassification. Chest 170(5):1599–1613. https://doi.org/10.1016/j.chest.2026.06.004 [abstrakt]

**Fyziologie fází**
- [S33] Van Cauter E, Leproult R, Plat L. 2000. Age-related changes in slow wave sleep and REM sleep and relationship with growth hormone and cortisol levels in healthy men. JAMA 284(7):861–868. https://doi.org/10.1001/jama.284.7.861 [abstrakt]
- [S34] Van Cauter E, Plat L. 1996. Physiology of growth hormone secretion during sleep. J Pediatr 128(5 Pt 2):S32–S37. https://doi.org/10.1016/s0022-3476(96)70008-2 [abstrakt]
- [S35] Dattilo M, Antunes HK, Medeiros A, et al. 2011. Sleep and muscle recovery: endocrinological and molecular basis for a new and promising hypothesis. Med Hypotheses 77(2):220–222. https://doi.org/10.1016/j.mehy.2011.04.017 [abstrakt]
- [S36] Halson SL. 2014. Sleep in elite athletes and nutritional interventions to enhance sleep. Sports Med 44(Suppl 1):S13–S23. https://doi.org/10.1007/s40279-014-0147-0 [plný text]
- [S37] Shapiro CM, Bortz R, Mitchell D, Bartel P, Jooste P. 1981. Slow-wave sleep: a recovery period after exercise. Science 214(4526):1253–1254. https://doi.org/10.1126/science.7302594 [abstrakt]
- [S38] Ishii T, Taweesedt PT, Chick CF, O’Hara R, Kawai M. 2024. From macro to micro: slow-wave sleep and its pivotal health implications. Front Sleep 3:1322995. https://doi.org/10.3389/frsle.2024.1322995 [plný text]
- [S39] Brunner DP, Dijk DJ, Tobler I, Borbély AA. 1990. Effect of partial sleep deprivation on sleep stages and EEG power spectra: evidence for non-REM and REM sleep homeostasis. Electroencephalogr Clin Neurophysiol 75(6):492–499. https://doi.org/10.1016/0013-4694(90)90136-8 [abstrakt, zkrácený na 250 slov]
- [S40] NINDS (NIH). Brain Basics: Understanding Sleep (poslední revize 25. 2. 2025). https://www.ninds.nih.gov/health-information/public-education/brain-basics/brain-basics-understanding-sleep [plný text]
- [S41] Patel AK, Reddy V, Shumway KR, Araujo JF. 2024. Physiology, Sleep Stages. StatPearls. https://www.ncbi.nlm.nih.gov/books/NBK526132/ (PMID 30252388) [abstrakt přes Europe PMC; plný text blokován]
- [S42] Ohayon MM, Carskadon MA, Guilleminault C, Vitiello MV. 2004. Meta-analysis of quantitative sleep parameters from childhood to old age in healthy individuals: developing normative sleep values across the human lifespan. Sleep 27(7):1255–1273. https://doi.org/10.1093/sleep/27.7.1255 [abstrakt]
- [S43] Boulos MI, Jairam T, Kendzerska T, Im J, Mekhael A, Murray BJ. 2019. Normal polysomnography parameters in healthy adults: a systematic review and meta-analysis. Lancet Respir Med 7(6):533–543. https://doi.org/10.1016/S2213-2600(19)30057-8 [abstrakt]
- [S44] Giannaki CD, Vlahoyiannis A, Mortatti AL, Nakamura FY, Bogdanis GC. 2026. Sleep tight, play right: practical insights into sleep for soccer players. Front Sports Act Living 8:1740420. https://doi.org/10.3389/fspor.2026.1740420 [plný text; narativní přehled]
- [S45] Diekelmann S, Born J. 2010. The memory function of sleep. Nat Rev Neurosci 11(2):114–126. https://doi.org/10.1038/nrn2762 [abstrakt]
- [S46] Walker MP, van der Helm E. 2009. Overnight therapy? The role of sleep in emotional brain processing. Psychol Bull 135(5):731–748. https://doi.org/10.1037/a0016570 [abstrakt]
- [S47] Walker MP, Brakefield T, Morgan A, Hobson JA, Stickgold R. 2002. Practice with sleep makes perfect: sleep-dependent motor skill learning. Neuron 35(1):205–211. https://doi.org/10.1016/s0896-6273(02)00746-8 [abstrakt]
- [S48] Pan SC, Rickard TC. 2015. Sleep and motor learning: is there room for consolidation? Psychol Bull 141(4):812–834. https://doi.org/10.1037/bul0000009 [abstrakt]
- [S49] Boutin A, Doyon J. 2020. A sleep spindle framework for motor memory consolidation. Philos Trans R Soc Lond B Biol Sci 375(1799):20190232. https://doi.org/10.1098/rstb.2019.0232 [abstrakt]

**Sportovci**
- [S50] Walsh NP, Halson SL, Sargent C, et al. 2021 (online 2020). Sleep and the athlete: narrative review and 2021 expert consensus recommendations. Br J Sports Med. https://doi.org/10.1136/bjsports-2020-102025 = [R54] [abstrakt]
- [S51] Vitale KC, Owens R, Hopkins SR, Malhotra A. 2019. Sleep hygiene for optimizing recovery in athletes: review and recommendations. Int J Sports Med 40(8):535–543. https://doi.org/10.1055/a-0905-3103 [abstrakt]
- [S52] Fullagar HH, Skorski S, Duffield R, Hammes D, Coutts AJ, Meyer T. 2015. Sleep and athletic performance: the effects of sleep loss on exercise performance, and physiological and cognitive responses to exercise. Sports Med 45(2):161–186. https://doi.org/10.1007/s40279-014-0260-0 [abstrakt]
- [S53] Uchiyama K, Peeling P, Halson SL, et al. 2025. Heavy hitters, light sleepers: collision frequency and locomotor load on sleep architecture in professional rugby union players. Eur J Sport Sci 25(9):e70052. https://doi.org/10.1002/ejsc.70052 [abstrakt]
- [S54] Nédélec M, Dawson B, Dupont G. 2019. Influence of night soccer matches on sleep in elite players. J Strength Cond Res 33(1):174–179. https://doi.org/10.1519/JSC.0000000000002906 [abstrakt]
- [S55] Fullagar H, Skorski S, Duffield R, Meyer T. 2016. The effect of an acute sleep hygiene strategy following a late-night soccer match on recovery of players. Chronobiol Int 33(5):490–505. https://doi.org/10.3109/07420528.2016.1149190 [abstrakt]
- [S56] Nédélec M, Halson S, Delecroix B, Abaidia AE, Ahmaidi S, Dupont G. 2015. Sleep hygiene and recovery strategies in elite soccer players. Sports Med 45(11):1547–1559. https://doi.org/10.1007/s40279-015-0377-9 [abstrakt]

**Chování, které mění fáze**
- [S57] Ebrahim IO, Shapiro CM, Williams AJ, Fenwick PB. 2013. Alcohol and sleep I: effects on normal sleep. Alcohol Clin Exp Res 37(4):539–549. https://doi.org/10.1111/acer.12006 = [D2] [abstrakt]
- [S58] Gardiner C, Weakley J, Burke LM, Roach GD, Sargent C, Maniar N, Huynh M, Miller DJ, Townshend A, Halson SL. 2025. The effect of alcohol on subsequent sleep in healthy adults: a systematic review and meta-analysis. Sleep Med Rev 80:102030. https://doi.org/10.1016/j.smrv.2024.102030 [abstrakt]
- [S59] Gardiner C, Weakley J, Burke LM, Roach GD, Sargent C, Maniar N, Townshend A, Halson SL. 2023. The effect of caffeine on subsequent sleep: a systematic review and meta-analysis. Sleep Med Rev 69:101764. https://doi.org/10.1016/j.smrv.2023.101764 [abstrakt]
- [S60] Stutz J, Eiholzer R, Spengler CM. 2019. Effects of evening exercise on sleep in healthy participants: a systematic review and meta-analysis. Sports Med 49(2):269–287. https://doi.org/10.1007/s40279-018-1015-0 [abstrakt]
- [S61] Frimpong E, Mograss M, Zvionow T, Dang-Vu TT. 2021. The effects of evening high-intensity exercise on sleep in healthy adults: a systematic review and meta-analysis. Sleep Med Rev 60:101535. https://doi.org/10.1016/j.smrv.2021.101535 [abstrakt]
- [S62] Kredlow MA, Capozzoli MC, Hearon BA, Calkins AW, Otto MW. 2015. The effects of physical activity on sleep: a meta-analytic review. J Behav Med 38(3):427–449. https://doi.org/10.1007/s10865-015-9617-6 [abstrakt]
- [S63] Chang AM, Aeschbach D, Duffy JF, Czeisler CA. 2015. Evening use of light-emitting eReaders negatively affects sleep, circadian timing, and next-morning alertness. Proc Natl Acad Sci U S A 112(4):1232–1237. https://doi.org/10.1073/pnas.1418490112 [abstrakt a část „Significance“]
- [S64] Höhn C, Hahn MA, Gruber G, Pletzer B, Cajochen C, Hoedlmoser K. 2024. Effects of evening smartphone use on sleep and declarative memory consolidation in male adolescents and young adults. Brain Commun 6(3):fcae173. https://doi.org/10.1093/braincomms/fcae173 [abstrakt]
- [S65] Crispim CA, Zimberg IZ, dos Reis BG, Diniz RM, Tufik S, de Mello MT. 2011. Relationship between food intake and sleep pattern in healthy individuals. J Clin Sleep Med 7(6):659–664. https://doi.org/10.5664/jcsm.1476 [abstrakt]
- [S66] Vlahoyiannis A, Giannaki CD, Sakkas GK, Aphamis G, Andreou E. 2021. A systematic review, meta-analysis and meta-regression on the effects of carbohydrates on sleep. Nutrients 13(4):1283. https://doi.org/10.3390/nu13041283 [abstrakt]
- [S67] Okamoto-Mizuno K, Mizuno K. 2012. Effects of thermal environment on sleep and circadian rhythm. J Physiol Anthropol 31:14. https://doi.org/10.1186/1880-6805-31-14 [plný text]

**Ortosomnie**
- [S68] Baron KG, Abbott S, Jao N, Manalo N, Mullen R. 2017. Orthosomnia: are some patients taking the quantified self too far? J Clin Sleep Med 13(2):351–354. https://doi.org/10.5664/jcsm.6472 [abstrakt]
- [S69] Gottlieb E, Baron K, Goldstein C, Suh S, Robbins R, Halson SL, de Zambotti M, Lucchini M, Raymann RJEM, Watson NF. 2026. Orthosomnia and consumer sleep technologies: a narrative review and industry-academia perspective of risk factors, safeguards, and technology design recommendations. Sleep Med Rev 91:102397. https://doi.org/10.1016/j.smrv.2026.102397 [abstrakt]
