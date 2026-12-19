# Football Buddy – vědecký základ pro zátěž, únavu, připravenost, riziko zranění, kondici a spánek

Rešerše pro budoucí funkce aplikace. Stav k 28. 11. 2026. Nejde o návrh kódu, ale o podklad: co věda opravdu podporuje, jak by se to dalo spočítat z dat Apple Watch a co aplikace nesmí tvrdit.

**Jak číst tento dokument**

- **Jistota** u každého netriviálního tvrzení: *vysoká* (systematické přehledy, konsenzus, opakované nálezy, nebo přímo dokumentace Apple), *střední* (několik menších studií, jeden přehled, nebo sekundární zdroj), *nízká* (jedna malá studie, případová studie, preprint, nebo jen praxe bez validace).
- **Ověřeno** = stojí to ve zdroji, který jsem otevřel (odkaz v seznamu literatury, značka [Rn]). U většiny článků jsem četl abstrakt; kde jsem četl plný text, je to v seznamu literatury uvedeno.
- **Odvozeno** = můj návrh nebo závěr, který ve zdrojích přímo není. Takové věci jsou vždy výslovně označené.
- Čísla, prahy a vzorce uvádím jen tam, kde je zdroj obsahuje. Kde důkazy číslo nepodporují, píšu to.

---

## Shrnutí pro rychlé čtení

1. **Nejlépe podložená a nejsnáze implementovatelná metrika zátěže je sRPE (RPE × minuty).** Je validovaná v desítkách studií včetně fotbalu, funguje i bez senzorů (tedy i když hodinky chybí) a hráč ji zadává po tréninku. Tepové TRIMP a GPS metriky jsou doplněk, ne náhrada. *Jistota: vysoká* [R1, R3, R4, R8].
2. **ACWR (poměr akutní a chronické zátěže) nepoužívat jako „predikci zranění“.** Původní „sweet spot 0,8–1,3 / nebezpečí nad 1,5“ [R29, R30] má vážné statistické a koncepční vady: matematická provázanost čitatele a jmenovatele, studie s náhodným jmenovatelem dávají stejné výsledky, chybí kauzální důkaz a prediktivní hodnota [R31–R35]. Obhajitelné je jen popisné sdělení typu „tento týden máš výrazně víc zátěže než obvykle“. *Jistota: vysoká, že ACWR není validní prediktor; střední, že rychlé nárůsty zátěže mohou být rizikové.* Upřesnění (rešerše 12/2026): u běžců byl rizikový skok jedné jednotky, ne týdenní nárůst; metaanalýza 2026 ukazuje jen malou asociaci s obrovskou heterogenitou (I² 95,8 %).
3. **U týmových sportů jsou subjektivní dotazníky (únava, spánek, bolest svalů, stres, nálada) citlivější na zátěž než objektivní tepové ukazatele.** Ve fotbale ranní pocit únavy sledoval objem rychlého běhu lépe než HRV [R16–R19]. Krátký denní dotazník je proto pro „připravenost“ hodnotnější než jakékoli skóre z hodinek. *Jistota: vysoká (přehled 56 studií + studie z Premier League).*
4. **HRV z Apple Watch je slabé místo.** HealthKit dlouhodobě nabízí jen SDNN měřené nahodile na pozadí; nezávislá validace (Series 9 / Ultra 2) ukázala MAPE 28,9 % a podhodnocení o 8,3 ms proti hrudnímu pásu, tedy neekvivalentní [R47]. Klidová tepová frekvence je výrazně spolehlivější (MAPE 5,9 %) [R47]. Nově existuje `heartRateVariabilityRMSSD` (iOS/watchOS 27) a „Recovery HRV“, ale podle Apple jen na Series 12 a Ultra 4 [R74, A2]. HRV tedy jen jako opatrný trendový ukazatel s klouzavým průměrem, ne jako denní verdikt. *Jistota: střední až vysoká.*
5. **VO2max od Apple u fotbalu prakticky nevznikne.** Apple jej počítá jen z venkovní chůze, běhu a turistiky (a z chůze venku mimo trénink) [A5, R42, R43]. Nezávislé studie ukazují systematické podhodnocení o ~6 ml/kg/min a široké meze shody [R44, R45]. Pro sledování kondice fotbalisty je lepší vlastní standardizovaný submaximální běh (tep při dané rychlosti) nebo terénní test (Yo-Yo IR1, 30-15 IFT) [R28, R51–R53]. *Jistota: vysoká.*
6. **Spánek: celková délka spánku z Apple Watch je použitelná, minuty hlubokého/REM spánku ne.** Apple uvádí citlivost na spánek ~97 % a kappa 0,63→0,68 pro čtyři stadia [R59]; nezávislá studie (Series 8) zjistila podhodnocení hlubokého spánku o 43 min a nadhodnocení lehkého o 45 min [R60]. Akutní nedostatek spánku zhoršuje výkon v průměru o 7,6 % [R55]. Souvislost spánku se zraněním je u dospělých nedostatečně doložená [R58], u adolescentů mírná [R57]. *Jistota: vysoká pro výkon, nízká až střední pro zranění.*
7. **Nejsilnější důkaz o prevenci zranění v amatérském fotbale není monitoring, ale cvičení:** program FIFA 11+ snížil počet zranění o 39 % (IRR 0,61) v rekreačním a nižším soutěžním fotbale [R40], nordické hamstringy u amatérů snížily zranění hamstringů (OR 0,28) [R41]. Aplikace může tyto programy doporučovat. *Jistota: střední pro dospělé amatéry, nízká pro 35+ (studie 11+ jsou převážně z mládeže a NCAA).*
8. **Pro „co dnes trénovat“ neexistuje validovaný rozhodovací model pro amatéry.** Lze ale složit transparentní pravidla z dobře podložených dílů: struktura týdne podle zápasu (MD+1 regenerace, nejvyšší zátěž ~MD-4/MD-3, MD-1 nejnižší) [R61, R62], doba návratu po zápase 48–72+ h [R18, R20], semafor z dotazníku, spánku a trendu HRV/klidového tepu. Kompozitní skóre „readiness“ komerčních výrobců nejsou veřejně popsaná ani validovaná [R26], takže je lepší ukazovat jednotlivé složky. *Jistota pravidel: nízká až střední (odvozeno).*
9. **Regulace:** „fitness/wellness“ aplikace v EU nejsou zdravotnický prostředek [R72], v USA FDA od ledna 2026 výslovně povoluje u wellness produktů zobrazovat HRV, trendy, baseline a vztahovat je k zátěži, spánku a regeneraci [R71]. Hranice leží u tvrzení o diagnóze, monitoringu, predikci či léčbě nemoci a v EU i u diagnózy, monitoringu a léčby zranění [R72]. „Riziko zranění X %“ ani „předcházíme zraněním“ aplikace tvrdit nesmí. *Jistota: střední (právní výklad, ne právní rada).*

---

## 0. Co Apple Watch a HealthKit skutečně poskytují

Ověřeno na developer.apple.com (stránky dokumentace jsem četl přes jejich JSON verzi) a na support.apple.com. Jednotky uvádím tak, jak je dokumentace popisuje; kde dokumentace konkrétní jednotku nejmenuje, je to označeno.

| Údaj | Identifikátor | Jednotka podle dokumentace | Min. iOS / watchOS | Kdy a jak vzniká | Zdroj |
|---|---|---|---|---|---|
| HRV (SDNN) | `HKQuantityTypeIdentifier.heartRateVariabilitySDNN` | časová jednotka, „typicky v milisekundách“ | 11.0 / 4.0 | „The system automatically records samples on Apple Watch.“ Frekvence a podmínky měření nejsou v dokumentaci popsané. | [A1] |
| HRV (RMSSD) | `heartRateVariabilityRMSSD` | neuvedeno | 27.0 / 27.0 | Stránka nemá popis. Apple Support: „Recovery HRV“ vidí jen uživatelé Apple Watch Series 12 a Ultra 4. | [A2, R74] |
| Klidová TF | `restingHeartRate` | count/time | 11.0 / 4.0 | Odhad nejnižší TF v klidu; během dne se může nahradit přesnějším odhadem (u vzorků z hodinek pro aktuální a předchozí den). | [A3] |
| Zotavení TF za 1 min | `heartRateRecoveryOneMinute` | count | 16.0 / 9.0 | „Reduction in heart rate from the peak exercise rate to the rate one minute after exercising ended.“ Pro které tréninky ho systém zapisuje, Apple na otevřených stránkách neuvádí. | [A4] |
| VO2max | `vo2Max` | volume/mass/time (ml/kg/min) | 11.0 / 4.0 | Series 3+; po venkovní chůzi, běhu nebo turistice, rovný terén (sklon < 5 %), dobrý GPS a tepový signál, TF ≳ 130 % klidové; rozsah 14–60 ml/kg/min (vývojářská dokumentace), resp. 14–65 (Apple Support). | [A5, R43] |
| Spánek | `HKCategoryTypeIdentifier.sleepAnalysis` | kategorie | 8.0 / 2.0 | Hodnoty `HKCategoryValueSleepAnalysis`. | [A6, A7] |
| Fáze spánku | `.asleepCore`, `.asleepDeep`, `.asleepREM`, `.awake`, `.inBed`, `.asleepUnspecified` | – | 16.0 / 9.0 (ověřeno u `asleepCore`) | Vzorky z hodinek obsahují `awake` jen mezi dvěma spánkovými vzorky. | [A7, A8] |
| Teplota zápěstí ve spánku | `appleSleepingWristTemperature` | teplotní jednotka | 16.0 / 9.0 | Series 8 a Ultra; měření každých 5 s během spánku, jedna hodnota za noc korigovaná na prostředí; vyžaduje režim Spánek; jen čtení; absolutní hodnota (aplikace Zdraví ukazuje odchylku od baseline až po ~5 nocích). | [A9] |
| Dechová frekvence | `respiratoryRate` | count/time | 8.0 / 2.0 | „The system automatically records samples on Apple Watch.“ Načasování dokumentace neuvádí; aplikace Vitals (watchOS 11) ji ukazuje jako noční hodnotu. | [A10, R76] |
| Hodnocení náročnosti tréninku (uživatel) | `workoutEffortScore` | `HKUnit.appleEffortScore()` | 18.0 / 11.0 | Stránka bez popisu. Vzorek se váže k workoutu přes `HKHealthStore.relateWorkoutEffortSample(_:with:activity:)`, čte se přes `HKQuery.predicateForWorkoutEffortSamplesRelated(workout:activity:)`. | [A11–A15] |
| Odhad náročnosti (Apple) | `estimatedWorkoutEffortScore` | – | 18.0 / 11.0 | Apple: automatický odhad u „popular cardio-based workout types“; fotbal v seznamech třetích stran není. | [A12, R76] |
| Fyzická náročnost | `physicalEffort` | METs | 17.0 / 10.0 | Odhad z Apple Watch, bez vlivu teploty, nadmořské výšky a TF. | [A16] |
| Tepová řada úder po úderu | `HKHeartbeatSeriesSample`, `HKSeriesType.heartbeat()`, `HKHeartbeatSeriesQuery` | časy úderů | 13.0 / 6.0 | Na otevřených stránkách není popsáno, zda a kdy Apple Watch tyto řady zapisuje spolu s HRV vzorky. **Neověřeno.** | [A17–A19] |
| Typ tréninku fotbal | `HKWorkoutActivityType.soccer` | – | 8.0 / 2.0 | – | [A20] |

**Training Load v Apple Watch (watchOS 11).** Apple porovnává zátěž posledních 7 dní s 28denním váženým průměrem „effort ratings and duration“ a zařazuje ji do pěti úrovní (well below … well above) [R75, R76]. Effort rating je stupnice 1–10 [R76]. Přesný vzorec Apple nezveřejňuje. *Odvozeno:* koncept je prakticky totožný se sRPE a „akutní vs. chronickou“ zátěží. Pokud aplikace zapíše hráčovo RPE do `workoutEffortScore`, promítne se i do Training Load v systému. Vyžaduje to iOS 18 / watchOS 11; projekt cílí na iOS 17+ a watchOS 10+, takže jen s kontrolou dostupnosti za běhu.

**Omezení podle hardwaru (důležité pro Series 4+, watchOS 10+):**
- Teplota zápěstí: jen Series 8 a novější a Ultra [A9].
- Fáze spánku: watchOS 9+ (Series 4 jej podporuje) [A8].
- Effort score API: iOS 18+ / watchOS 11+. Podle zdrojů třetích stran watchOS 11 vyžaduje Series 6 a novější, takže na hodinkách Series 4 a 5 API nebude. *Neověřeno na stránkách Apple, jistota střední.* *Odvozeno:* zápis effort vzorku z iPhonu s iOS 18 by měl jít i u workoutu ze starších hodinek, protože `relateWorkoutEffortSample` je dostupné i na iOS 18; neověřeno.
- RMSSD a Recovery HRV: iOS/watchOS 27 a podle Apple Support zobrazení jen na Series 12 a Ultra 4 [A2, R74]. Pro CI projektu (Xcode 26.6, SDK 26.5) identifikátor zatím není k dispozici – *odvozeno z dokumentace (zavedeno ve verzi 27.0)*.

**Přesnost měření Apple Watch – přehled (living systematic review, 82 studií, Lambe et al. 2026 [R46]):**
- Tepová frekvence (22 studií v metaanalýze): průměrná odchylka −0,27 bpm, meze shody −7,19 až 6,64 bpm; při zátěži −0,63 bpm (meze −6,86 až 5,60); v klidu 0,21 bpm (meze −8,14 až 8,56). *Jistota: vysoká.*
- Energetický výdej: chyba nekonzistentní a často velká; MAPE od 9,7 % (běh) do 151,7 % (chůze). *Aktivní energii proto nepoužívat jako měřítko zátěže.* *Jistota: vysoká.*
- HRV a VO2max: v době přehledu po jedné studii [R46], viz kapitoly 2 a 4.

---

## 1. Monitoring tréninkové zátěže

### 1.1 Co říká evidence

**sRPE (session RPE, Foster).** Zátěž tréninku = RPE celé jednotky (stupnice CR-10) × délka v minutách, výsledek v arbitrárních jednotkách (AU). Foster et al. 2001 ukázali konzistentní vztah k tepové metodě v cyklistice i basketbalu a označili metodu za validní pro široké spektrum aktivit [R1]. Ve fotbale (19 mladých hráčů, 479 jednotek) korelovala sRPE se třemi tepovými TRIMP metodami r = 0,50–0,85 [R3]. Přehled 36 validačních studií potvrdil validitu, reliabilitu a vnitřní konzistenci napříč sporty, pohlavími, věkem i úrovní [R4]. Konsenzus o monitoringu zátěže (Bourdon et al. 2017) je rámcem, do kterého sRPE patří jako měřítko vnitřní zátěže [R8]. *Jistota: vysoká.*

- Kdy se RPE ptát: ve validačních studiích typicky 30 min po tréninku (např. [R5]). Rešerše 12/2026 (téma 3): ve fotbale je hodnocení hned po konci stejné jako za 30 min, sRPE je robustní od 1 min do 14 dní a vybavení do 24 h je validní, takže 30 min není nutných. V abstraktu Foster 2001 načasování uvedené není a plný text jsem nepřečetl (PDF je sken). *Jistota načasování: střední.*

**TRIMP – tepové varianty** (vzorce ověřené v [R5], srovnání se sRPE v [R3, R4]):

- **Banister:** TRIMP = délka (min) × x × 0,64 · e^(1,92·x) pro muže; 0,86 · e^(1,67·x) pro ženy; x = (TF_průměr − TF_klid) / (TF_max − TF_klid). (V [R5] je e chybně vypsáno jako 2,712; jde o Eulerovo číslo ≈ 2,718.)
- **Edwards:** součet minut v pásmech × váha: 50–60 % TFmax × 1, 60–70 % × 2, 70–80 % × 3, 80–90 % × 4, 90–100 % × 5.
- **Lucia:** tři pásma ohraničená ventilačními prahy (VT1, VT2) s váhami 1, 2, 3 [R3, R4]. Vyžaduje laboratorně určené prahy, pro aplikaci prakticky nepoužitelné.
- *Jistota vzorců: vysoká.* Průměrná TF celé jednotky u přerušovaného sportu (fotbal) intenzitu zkresluje (*odvozeno*). *Odvozeno:* počítat Banisterův TRIMP po krátkých úsecích (např. po vzorcích TF) a sčítat, ne z průměru celé jednotky. Toto není validované.

**Monotonie a strain (Foster 1998).** 25 sportovců, nemoci a drobná zranění nastávaly hlavně při překročení individuálních prahů, především u strainu [R2]. Definice [R4]: monotonie = průměrná denní zátěž v týdnu / směrodatná odchylka denní zátěže v týdnu; strain = týdenní zátěž × monotonie. Prahy byly **individuální**, abstrakt neuvádí univerzální číslo. *Často citovaný práh „monotonie > 2“ jsem v otevřených zdrojích neověřil, proto ho neuvádím.* *Jistota: střední (jedna studie, malý vzorek).*

**ACWR – klouzavý průměr vs. EWMA.**
- Klasika: akutní zátěž = poslední týden, chronická = průměr posledních 4 týdnů [R30]. Andrade et al. našli v 95 % studií „coupled“ výpočet (aktuální týden je i ve jmenovateli) a 14 různých způsobů kategorizace výsledků [R35].
- EWMA (Williams et al. 2017) [R6]: EWMA_dnes = λ · zátěž_dnes + (1 − λ) · EWMA_včera, λ = 2 / (N + 1), N = 7 dní pro akutní a 28 dní pro chronickou zátěž, inicializace zátěží prvního dne. (Symboly vzorce se z PDF nepodařilo extrahovat, struktura a parametry ano.) *Jistota: vysoká.*
- Murray et al. 2017 (59 hráčů australského fotbalu): obě metody spojily velmi vysoký poměr (> 2,0) s vyšším rizikem, EWMA byla citlivější [R7]. Cousins et al. 2019 (89 hráčů ragby, 2 sezóny): **absolutní sRPE zátěž vysvětlila výskyt absencí lépe než ACWR i EWMA**, EWMA lépe než ACWR [R37]. *Jistota: střední.*
- REDI (Moussa et al. 2019): exponenciálně klesající váha s nastavitelným parametrem, robustní vůči chybějícím datům [R38]. *Jistota: nízká až střední (simulace).*

### 1.2 Co z toho plyne pro amatéry se 2–4 jednotkami týdně (odvozeno)

- Denní řada zátěže je řídká (hodně nul), jeden zápas tvoří velkou část týdne. Monotonie bude u amatérů většinou nízká a málo informativní; ACWR bude kolísat skoky podle toho, zda zápas padne do akutního okna. *Jistota: střední (logický důsledek definic, ne studie).*
- Stabilnější a srozumitelnější je **týdenní součet sRPE a jeho srovnání s průměrem posledních 4 týdnů**, zobrazené jako trend, ne jako zóna rizika.
- sRPE funguje i bez hodinek: když hráč trénoval bez nich, stačí zadat minuty a RPE. To je velká výhoda pro úplnost dat.

### 1.3 Implementovatelná metoda (návrh)

1. **Zátěž jednotky:** `TL = RPE (1–10) × minuty` (čas bez poločasové přestávky). Ptát se hned po konci (stejné jako za 30 min); dovolit zadání později (do 24 h platné), ale uložit čas zadání (*odvozeno*).
2. **Doplňková vnitřní zátěž:** Edwards TRIMP z existujících tepových zón aplikace (pásma vztažená k TFmax) a Banister TRIMP, pokud známe klidovou TF (HealthKit `restingHeartRate`) a TFmax (nejvyšší naměřená ve hře nebo testu; jinak Tanaka 208 − 0,7 × věk [R50]).
3. **Vnější zátěž:** celková vzdálenost, vysokorychlostní běh, sprinty. Pozor: 1 Hz GPS má omezenou přesnost u vysokých rychlostí a krátkých úseků [R70] – zobrazovat jako vlastní trend, ne jako absolutní srovnání s profesionály.
4. **Denní řada:** součet zátěže jednotek za den. Rozlišit **0 = potvrzený den volna** a **neznámo = nic nezaznamenáno**. Aplikace by se měla zeptat („Trénoval jsi bez hodinek?“), než den uloží jako nulu (*odvozeno*).
5. **Týden:** součet; změna proti předchozímu týdnu v %; srovnání s průměrem 4 předchozích týdnů.
6. **Akutní a chronická EWMA** (λ_a = 0,25, λ_c ≈ 0,069) jen jako vnitřní ukazatel pro větu typu „tento týden je zátěž výrazně nad tvým obvyklým stavem“. Nezobrazovat jako číslo s barevnými zónami rizika (viz kapitola 3).
7. **Minimum dat:** chronická složka dává smysl až po ~4 týdnech záznamů (*odvozeno z délky okna*). Do té doby ukazovat jen týdenní součty.

### 1.4 Otevřené otázky

- Kolik amatérů bude RPE skutečně zadávat? Bez toho padá nejlépe podložená metrika.
- Nakolik Apple odhad `estimatedWorkoutEffortScore` odpovídá RPE u fotbalu (pokud ho vůbec počítá) – neověřeno.
- Žádná z otevřených studií nezkoumala vztah zátěže a zranění u amatérských fotbalistů se 2–4 jednotkami týdně.

---

## 2. Připravenost a únava

### 2.1 HRV: co říká evidence

- **Index:** v terénu dávat přednost časové doméně, konkrétně lnRMSSD (logaritmus RMSSD); spektrální indexy autor v terénu nedoporučuje [R9]. SDNN v terénním monitoringu v tomto přehledu hodnocen nebyl. *Jistota: vysoká.*
- **Šum:** denní variabilita lnRMSSD CV ≈ 10–20 %; typická chyba klidové TF ~10 %, klidové lnRMSSD ~12 %; SWC (nejmenší smysluplná změna) pro pozitivní adaptace přibližně −2 % klidové TF a +3 % klidové vagové HRV; autor zároveň upozorňuje, že pro prahy typu „násobek CV“ chybí důkaz [R9]. *Jistota: střední (čísla z tabulky jednoho přehledu).*
- **Měření:** ráno po probuzení 5–10 min vleže (nebo vsedě); noční záznam je teoreticky nejlepší, ale „noisy“ [R9]. Průměrovat aspoň 3–4 dny [R9]. Plews et al. 2014: stačí **alespoň 3 náhodně vybrané platné dny v týdnu** [R11] (platí pro vysoce trénované triatlonisty; pro rekreační sportovce aspoň 5 dní); Flatt & Esco 2015 (fotbalistky): pro odraz týdenní hodnoty **aspoň 5 dní** [R13]. *Jistota: střední.*
- **Klouzavý průměr a jeho variabilita:** u elitních triatlonistů klesal 7denní klouzavý průměr lnRMSSD i jeho CV směrem k nefunkčnímu přetížení [R12] (případová studie, 2 sportovci – *jistota nízká*). U fotbalistek pokles CV lnRMSSD během přípravy koreloval se zlepšením Yo-Yo (r = −0,74, n = 12) [R14]; vyšší CV souvisel s větší únavou a nižší kondicí [R15]. *Jistota: nízká až střední (malé vzorky).*
- **Noc vs. ráno:** u 24 rekreačních běžců korelovaly noční a ranní hodnoty v klidovém období r = 0,42–0,91, ale **změny při zvýšené zátěži si odpovídaly špatně** (r −0,11 až 0,79); noční segmenty byly citlivé na zátěž [R23]. *Jistota: střední.*
- **Řízení tréninku podle HRV:** metaanalýza: lepší udržení vagové HRV (SMD 0,50), ale u VO2max (SMD 0,20) a výkonu (SMD 0,20) jen malý, nesignifikantní rozdíl proti předem plánovanému tréninku [R24]. Studie u cyklistů ukázala zlepšení jen ve skupině řízené HRV, bez signifikantního rozdílu mezi skupinami [R25]. *Jistota: vysoká, že přínos je nanejvýš malý.*
- **Elita vs. realita:** u elitních vytrvalců se HRV mění v obou směrech při negativní adaptaci („saturace“) [R10]. *Odvozeno:* u amatérů je tento jev méně pravděpodobný, ale interpretace jednoho dne zůstává nejistá.

### 2.2 HRV z Apple Watch

- Apple ukládá **SDNN**, nikoli RMSSD (do verze 27) [A1]. Validace Series 9 / Ultra 2 proti Polar H10 + Kubios (39 dospělých, 316 měření za 14 dní; podle popisů studie měřeno na vyžádání přes aplikaci Dýchání, v abstraktu to uvedeno není): podhodnocení o 8,31 ms, MAPE 28,88 %, MAE 20,46 ms, test ekvivalence nesplněn [R47]. Starší studie (n = 20, RR intervaly z hodinek v klidu a při mentálním stresu): dobrá shoda časových indexů, výpadky ~5 za záznam po ~6,5 s [R48]. *Jistota: střední až vysoká, že HRV z hodinek je šumivé a systematicky odlišné.*
- Frekvence měření na pozadí není v dokumentaci Apple popsaná [A1]; weby třetích stran uvádějí „každé 2–4 h“, **neověřeno**.
- *Odvozeno:* SDNN závisí na délce záznamu a podmínkách; mísit vzorky ze dne (po kávě, v práci) a z noci zvyšuje šum. Doporučuji brát jen vzorky, jejichž čas spadá do intervalu spánku podle `sleepAnalysis`, a z nich denní medián.

### 2.3 Klidová tepová frekvence a zotavení TF

- Klidová TF z Apple Watch: MAPE 5,91 %, MAE 3,73 bpm, průměrná odchylka −0,08 bpm [R47]. *Jistota: vysoká, že je spolehlivější než HRV.*
- Ve studii z Premier League tepové ukazatele (submaximální TF, HRR, HRV) během herního týdne podstatně nekolísaly, zatímco subjektivní ukazatele ano [R18]. *Jistota: střední.*
- Zotavení TF (HRR): souvisí s trénovaností, ale ovlivňuje ho věk, teplota a intenzita a délka předchozí zátěže [R27]; v týmových sportech změny HRR ne vždy odpovídaly změnám výkonu [R9]; CV HRR 2,8–13,8 % (submaximální testy) [R28], resp. ~25 % pro HRR60s [R9]. *Jistota: střední; jako denní ukazatel únavy slabý.*

### 2.4 Subjektivní wellness

- Systematický přehled (56 studií): subjektivní ukazatele reagovaly na akutní i chronickou zátěž citlivěji a konzistentněji než objektivní; s objektivními většinou nekorelovaly; zhoršovaly se po náhlém zvýšení zátěže a zlepšovaly po snížení [R16]. IOC konsenzus subjektivní míry doporučuje [R30]. *Jistota: vysoká.*
- Fotbal (Premier League): ranní únava, kvalita spánku a bolest svalů byly den po zápase o 35–40 % horší než před zápasem, do MD+3 se zlepšily o 17–26 % a do dalšího zápasu o dalších 7–14 %; tepové indexy se podstatně neměnily; závěr autorů: subjektivní ranní hodnocení jsou „clearly more sensitive than HR-derived indices“ [R18]. Pocit únavy koreloval s objemem vysokointenzivního běhu r = −0,51, lnRMSSD jen r = −0,24 [R17]. Citlivost se nezlepšila sčítáním zátěže přes víc dní (nejlépe sedí zátěž předchozího dne) [R19]. *Jistota: střední až vysoká (jeden tým, ale konzistentní série).*
- **Dotazníky:**
  - McLean et al. 2010 (ragby) [R20]: v navazující literatuře se jejich dotazník popisuje jako pět položek – únava, kvalita spánku, bolest svalů, stres, nálada – na škále 1–5, kde 5 je nejlepší stav. Stejných pět položek měří i studie z profesionálního fotbalu [R22]. Původní znění položek a škály jsem v McLean et al. neověřil (četl jsem jen abstrakt). Po zápase deficity nejméně 48 h, návrat k baseline zhruba do 4 dnů [R20].
  - Hooper et al. 1995 (plavci): hodnocení pohody předpovídala „staleness“ [R21]. Konkrétní položky a škála (běžně uváděné 4 položky na stupnici 1–7) v abstraktu nejsou, **v originále neověřeno**.
  - *Jistota: střední* (validace dotazníků je hlavně praktická, ne psychometrická).
  - **Výhrada (rešerše 12/2026):** jednopoložkové sportovní wellness otázky nejsou validované (podle kritérií COSMIN) a hodnoty jsou mezi hráči nesrovnatelné; mají smysl jen proti vlastnímu normálu hráče.

### 2.5 Kompozitní skóre „readiness“

Rozbor 14 kompozitních skóre od 10 výrobců (Garmin, Oura, WHOOP, Polar, Fitbit aj.): nejčastější vstupy HRV, klidová TF, aktivita a délka spánku; velké rozdíly ve vážení a časových oknech; **„None of the manufacturers disclosed their exact algorithmic formulas“** a jen málo z nich má empirickou validaci [R26]. *Jistota: vysoká.* *Odvozeno:* Football Buddy by měl ukazovat jednotlivé složky a jednoduchá, popsaná pravidla, ne jedno tajemné číslo. Od listopadu 2026 aplikace ukazuje i číslo 0–100, ale ne tajemné: přepisuje semafor, podíly všech složek jsou vidět a nic se podle něj nerozhoduje ([READINESS_SCORE.md](READINESS_SCORE.md)).

### 2.6 Implementovatelná metoda (návrh, odvozeno)

1. **Denní dotazník** (ráno, 5 položek McLean, 1–5; položky nejsou validované, viz 2.4, srovnávat jen s vlastním normálem). Uložit součet (5–25) i položky. Osobní baseline = průměr a SD za posledních 28 dní s aspoň 10 odpověďmi. Odchylka = z-skóre. Bez odpovědi nic nedopočítávat.
2. **Spánek** (kapitola 5): celková doba spánku vs. osobní baseline.
3. **Klidová TF:** denní `restingHeartRate`; 7denní průměr vs. 30denní baseline. Neobvyklý nárůst = nad průměr + 1 SD baseline (práh *odvozený*, nevalidovaný).
4. **HRV (SDNN, později RMSSD):** ln(SDNN) ze vzorků ve spánkovém okně, denní medián (návrh je překonaný: aplikace bere HRV jen z pásu, a pro Apple Watch v noci vyšla ICC jen 0,67); 7denní klouzavý průměr, jen pokud má ≥ 3 platné noci (lépe ≥ 5) [R11, R13]; „normální pásmo“ = průměr ± 0,5 SD z posledních 60 dní. *Poznámka:* ±0,5 SD je konvence z praxe, Buchheit výslovně píše, že pro tyto prahy chybí důkaz [R9]; pro SDNN z Apple Watch neexistuje žádná validace.
5. **Výstup:** semafor podle počtu odchylek (např. 0 = zelená, 1 = oranžová, ≥ 2 = červená). Precedentem je Apple Vitals, který upozorní, když jsou mimo běžné pásmo **dvě a více** veličin [R76]; nejde o vědeckou validaci.
6. **Chybějící data:** každá složka má vlastní stav „nedostatek dat“; semafor se počítá jen z dostupných složek a aplikace řekne, z čeho vychází.

### 2.7 Otevřené otázky

- Jak dobře koreluje SDNN z nočních vzorků Apple Watch s lnRMSSD z pásu u stejného člověka v čase (ne v jednom dni)? Nevím o studii.
- Zapisuje Apple Watch tepové řady (`HKHeartbeatSeriesSample`) k HRV vzorkům na pozadí? Pokud ano, šlo by RMSSD počítat samostatně. Částečně ověřeno (rešerše 12/2026): v roce 2018 šly RR intervaly z aplikace Dýchání číst ze zdravotních dat; dokumentace 2026 mlčí. Pořád ověřit na zařízení.
- Dechová frekvence a teplota zápěstí jako signál nemoci/únavy u sportovců: v této rešerši jsem neotevřel žádnou studii, která by to u sportovců validovala.

---

## 3. Riziko zranění: co důkazy opravdu podporují

### 3.1 Příběh ACWR

- **Gabbett 2016** („training–injury prevention paradox“): vysoká zátěž sama nezpůsobuje zranění, problémem jsou rychlé nárůsty; sportovci s > 18 týdny tréninku před prvním zraněním měli nižší riziko dalšího [R29]. V plném textu: ACWR 0,8–1,3 „sweet spot“, ≥ 1,5 „danger zone“; u kriketových nadhazovačů při ACWR ≥ 1,5 riziko 2–4× vyšší v dalších 7 dnech; doporučení „omezit týdenní nárůst na < 10 %“ se opírá o **nepublikovaná pozorování** u profesionálního ragby (při nárůstu ≥ 15 % riziko 21–49 %) [R29].
- **IOC konsenzus 2016**: převzal 0,8–1,3 a „> 1,5 více než zdvojnásobuje pravděpodobnost zranění“ a doporučil týdenní nárůst < 10 % – na základě dat z australského fotbalu, kriketu a ragby [R30]. Pro fotbal: dva zápasy týdně (≤ 4 dny mezi zápasy) zvyšují riziko zranění oproti jednomu; v šesti fotbalových studiích byl vyšší výskyt zranění při ≤ 3–4 dnech mezi zápasy oproti ≥ 6 dnům [R30]. *Jistota u kongesce zápasů: střední.*

### 3.2 Kritika

- **Matematická provázanost:** pokud je aktuální týden v čitateli i ve jmenovateli, vzniká falešná korelace [R31] (plný text nedostupný, číselné detaily neuvádím).
- **Impellizzeri et al. 2020:** neexistuje studie, která by kauzální efekt správně odhadla; ACWR jako poměr nenormalizuje správně, „adds noise and creates statistical artifacts“; závěr: „no evidence supporting the use of ACWR in training-load-management systems“ [R32].
- **Impellizzeri et al. 2021:** reanalýza publikovaných dat – nahrazení chronické zátěže pevnými nebo náhodnými hodnotami dalo podobné asociace (původní OR 2,45); ACWR jen přeškáluje akutní zátěž a žádný model nepředčil model bez prediktorů; doporučení „ACWR be dismissed“ [R33].
- **Carbone et al. 2022** (35 hráčů argentinské 1. ligy): ACWR nebyl lepší než syntetický ACWR s náhodným jmenovatelem [R34].
- **Andrade et al. 2020** (20 studií, 2 375 zranění, 1 234 mužů): většina studií sice ukazuje vyšší riziko při vysokém ACWR, ale metodická heterogenita (14 způsobů binování) silná doporučení neumožňuje [R35].
- **Qin et al. 2025** (metaanalýza 22 kohort): ukázka slabé metodiky – sdružuje jen podíly zraněných bez srovnávací skupiny; pro pásmo 0,8–1,3 interval spolehlivosti 0,14–0,94; I² 92,9 %; sami autoři: „we cannot definitely state that this interval is necessarily safe“ [R36].
- **Pravidlo 10 %:** u 874 začínajících běžců se celkový výskyt zranění mezi skupinami < 10 %, 10–30 % a > 30 % nárůstu nelišil; u „distance-related“ zranění HR 1,59 (0,96–2,66; p = 0,07) pro > 30 % [R39]. *Jistota: střední, že 10 % není ověřená hranice.*

**Závěr pro aplikaci:** *Jistota vysoká*, že ACWR ani jiný ukazatel zátěže dnes neumožňuje predikovat zranění jednotlivce. *Jistota střední*, že prudké nárůsty zátěže a nahuštění zápasů jsou spojené s vyšším výskytem zranění na úrovni skupin. *Odvozeno:* aplikace může upozornit na neobvykle prudký nárůst zátěže jako na **informaci o tréninku**, ne jako na riziko.

### 3.3 Co prokazatelně pomáhá (intervence, ne predikce)

- **FIFA 11+:** metaanalýza 6 klastrových RCT (rekreační a nižší soutěžní fotbal): 2 studie FIFA 11 a 4 studie FIFA 11+ (souhrnně RR 0,75); FIFA 11+ IRR 0,61 (0,48–0,77), tj. o 39 % méně zranění; starší FIFA 11 bez efektu [R40]. Studie 11+ jsou převážně z mládeže a NCAA. *Jistota: střední pro dospělé amatéry, nízká pro 35+.*
- **Nordické hamstringy u amatérů:** RCT, 579 hráčů ze 40 týmů, 25 jednotek za 13 týdnů: 0,25 vs. 0,8 zranění hamstringů na 1 000 h, OR 0,282 (0,110–0,721), compliance 91 % [R41]. *Jistota: střední (jedna velká RCT).*
- **Spánek a zranění:** adolescenti – chronicky špatný spánek OR 1,58 (1,05–2,37; 7 studií) [R57], v jedné škole < 8 h spánku 1,7× vyšší pravděpodobnost zranění [R56] (CI 1,0–3,0, retrospektivní záznamy, jedna škola, adolescenti); dospělí – „current evidence does not support poor sleep as an independent risk factor“ [R58]. *Jistota: nízká až střední.*

### 3.4 Co může aplikace obhajitelně říkat (odvozeno)

| Lze | Nelze |
|---|---|
| „Tento týden máš o 60 % víc zátěže než je tvůj průměr za poslední 4 týdny.“ | „Tvoje riziko zranění je 23 %.“ / „Jsi v červené zóně zranění.“ |
| „Za posledních 7 dní jsi odehrál dva zápasy. Po zápase se pocit únavy u profesionálů vrací k normálu 3–4 dny.“ | „Hrozí ti natažený sval.“ |
| „Program FIFA 11+ snížil v randomizovaných studiích počet zranění amatérských hráčů, hlavně mladých hráčů a hráček.“ | „S Football Buddy se nezraníš.“ / „Předcházíme zraněním.“ |
| „Tvůj spánek byl 3 noci po sobě kratší než obvykle.“ | „Kvůli spánku máš vyšší riziko zranění.“ |

---

## 4. Kondice z dat hodinek

### 4.1 VO2max od Apple

- **Kdy vzniká:** Series 3+, po venkovní chůzi, běhu nebo turistice na rovném terénu s dobrým GPS a tepem, TF ≳ 130 % klidové; ne při prvním tréninku a ne dřív než po dni nošení [A5]. Podle bílé knihy (2021) se odhad počítá i mimo tréninky při chůzi venku [R42]. Vnitřní tréninky se nepočítají [R43]. *Jistota: vysoká.* *Odvozeno:* workout typu `soccer` VO2max nevytvoří, odhad hráč získá jen z běhu/chůze.
- **Rozsah:** vývojářská dokumentace a bílá kniha 14–60 ml/kg/min [A5, R42], Apple Support 14–65 ml/kg/min [R43] – nesoulad ve zdrojích Apple.
- **Validace Apple:** proti **submaximální projekci** z CPET (ne proti přímo naměřenému maximu): chyba 1,2 ± 4,4 (design), 1,4 ± 4,7 ml/kg/min (validace, n = 221, průměrný věk 55 let); ICC 0,86–0,89 [R42].
- **Nezávislé validace proti přímé spiroergometrii:** Series 9/Ultra 2 (n = 28, většinou zdatní): podhodnocení 6,07 ml/kg/min, meze shody −6,11 až 18,26, MAPE 13,31 % [R44]. Series 10 (n = 40): rozdíl −6,25, meze −18,23 až 5,73, MAPE 13,2 %; do správného percentilového pásma zařadily hodinky jen 14 % lidí; autoři: „poor individual-level agreement“ [R45]. *Jistota: vysoká, že individuální hodnota je nepřesná a u zdatných podhodnocená.*

### 4.2 Vztah tep–rychlost a submaximální testy

- Přehled 87 studií z týmových sportů: tepová odezva při submaximálním testu (HRex) je nejčastější a nejpřesnější ukazatel (CV 1,0–3,5 %), HRR šumí víc (2,8–13,8 %), vagová HRV nejvíc (6,6–19,0 %); tepové indexy lépe zachytí **chronické zlepšení aerobní kondice** než krátkodobou únavu [R28]. Příklady protokolů: 4 min běhu konstantní rychlostí 12 km/h; 3 × 3 min při 10, 11 a 12 km/h s 1min pauzou [R28]. Měřit průměr TF v posledních 30–60 s po aspoň 3–4 min zátěže [R9]. *Jistota: vysoká pro HRex jako ukazatel kondice.*
- Rušivé vlivy: teplota, spánek, strava, denní doba, stres [R28]; HRR navíc věk a předchozí zátěž [R27].
- *Odvozeno, nevalidováno:* odhad „TF při dané rychlosti“ z ustálených úseků běžných tréninků (regrese TF na rychlosti). Fotbalové tréninky nejsou ustálený běh, takže výsledek bude šumět; jistota nízká.

### 4.3 Terénní testy

- **Yo-Yo IR1:** odráží kapacitu pro přerušovanou zátěž s vysokým zapojením aerobního systému, je citlivější na změny výkonu než VO2max a lépe hodnotí vyšší soutěžní úroveň [R51]. *Jistota: vysoká.*
- **30-15 IFT:** maximální rychlost testu (VIFT) je vhodná referenční rychlost pro individualizaci intervalového tréninku [R52]; s Yo-Yo IR1 koreluje r = 0,75 a má podobnou citlivost na trénink (ES +1,2 vs. +1,1) [R53]. Spolehlivost: systematický přehled, ICC 0,80–0,99, CV 1,5–6,0 % (Grgic J, Lazinica B, Pedisic Z. 2021. J Sport Health Sci 10(4):413–418). *Jistota: vysoká.*
- **Odhad VO2max z poměru TF:** VO2max ≈ 15,3 × TFmax / TFklid (ml/kg/min); SEE 2,7 ml/kg/min s naměřenou TFmax, 4,7 ml/kg/min s odhadnutou; ověřeno jen u 46 dobře trénovaných mužů [R49]. *Jistota: nízká pro amatéry.*
- **TFmax:** 208 − 0,7 × věk (metaanalýza 351 studií + laboratorní ověření na 514 lidech), lepší než 220 − věk [R50]. *Odvozeno:* pro zóny použít nejvyšší TF naměřenou v zápase nebo testu, pokud je vyšší; při rekreačním malém fotbale tráví hráči nad 90 % TFmax 11–48 % času [R69], takže maximum se v praxi objeví.

### 4.4 Implementovatelná metoda (návrh, odvozeno)

1. **„Kondiční běh“ jednou za 2–4 týdny:** 4 min při 12 km/h (nebo 3 × 3 min při 10/11/12 km/h). Hodinky hlídají tempo z GPS (s chybou 1 Hz GPS je třeba počítat), zaznamenají průměr TF v poslední minutě každého úseku a TF 60 s po skončení.
2. **Ukazatel:** trend HRex při stejné rychlosti. Pokles = lepší aerobní kondice. Za smysluplnou změnu považovat až změnu větší než typický šum (CV 1–3,5 %) [R28]; vyhodnocovat jen měření za podobných podmínek (teplota z počasí, denní doba).
3. **Volitelně Yo-Yo IR1 nebo 30-15 IFT** s pípáním z hodinek/telefonu a ručně potvrzenou poslední úrovní. Výsledek 30-15 IFT lze použít k nastavení rychlostí intervalového tréninku [R52].
4. **VO2max od Apple** zobrazovat jen jako údaj „podle Apple“, s poznámkou o nepřesnosti, a nekombinovat s vlastními odhady.

### 4.5 Otevřené otázky

- Přesnost tepu z optického senzoru během fotbalu (prudké změny tempa, pohyby rukou) – metaanalýza uvádí průměr pro „exercise“, fotbal zvlášť nevyhodnocuje [R46].
- Jak přesně udrží amatér 12 km/h na hřišti podle hodinek bez vyznačené dráhy – neověřeno.

---

## 5. Spánek

### 5.1 Spánek a výkon, regenerace, zranění

- **Konsenzus (Walsh et al. 2021):** nedostatečný spánek = obvykle < 7 h za noc nebo špatná kvalita (fragmentace); jednotný cíl „7–9 h“ autoři nedoporučují, spánek individualizovat; dopady částečné restrikce 1–3 nocí jsou nejasné [R54]. *Jistota: vysoká (konsenzus), ale s přiznanými mezerami.*
- **Metaanalýza akutního nedostatku spánku (Craven et al. 2022):** nedostatek spánku definován jako ≤ 6 h za 24 h (normální spánek > 6 h); 69 publikací, 959 účastníků; výkon horší průměrně o 7,56 % (95% CI −11,9 až −3,13); konzistentně u úplné deprivace a „pozdní restrikce“ (dřívější probuzení), ne u pozdějšího usínání; ~0,4 % na každou hodinu bdělosti před výkonem; postižený hlavně odpolední/večerní výkon; vysoká heterogenita (I² 98,1 %) [R55]. *Jistota: vysoká.*
- **Zranění:** viz 3.3 – u dospělých nedostatečné důkazy [R58], u adolescentů mírná asociace [R56, R57].

### 5.2 Přesnost spánku z Apple Watch

- **Apple (bílá kniha, aktualizace 10/2025):** vývoj na 1 171 nocích (858 lidí), validace 299 nocí (166 lidí) s PSG. Spánek vs. bdění: citlivost 97,9 %, specificita 75,0 %; kappa pro 4 stadia 0,63; aktualizovaný algoritmus 96,8 % / 78,9 %, kappa 0,68, správně rozpoznané bdění 70 → 79 %. Klinická kohorta (236 lidí): kappa 0,55, s novým algoritmem 0,66. „Apple Watch sleep stages aren't intended for clinical use.“ [R59] *Jistota: vysoká (ale od výrobce).*
- **Nezávisle (Series 8, 35 zdravých, 1 noc v laboratoři):** citlivost na spánek ≥ 95 %; hluboký spánek podhodnocen o 43 min, lehký nadhodnocen o 45 min, bdění podhodnoceno o 7 min; délka spánku podobná PSG [R60]. Metaanalýza: rozlišení podobných stadií „moderate-to-poor“ [R46]. *Jistota: střední až vysoká.*

### 5.3 Implementovatelná metoda (návrh, odvozeno)

1. **Celková doba spánku (TST)** za noc = součet intervalů `asleepCore + asleepDeep + asleepREM + asleepUnspecified` ze zdroje Apple Watch, bez překryvů (při více zdrojích vzít jeden, např. hodinky). Noc přiřadit ke dni probuzení.
2. **Baseline:** medián TST za posledních 28 nocí (minimálně 14). Upozornit na „krátkou noc“ podle pravidla v `algorithms/READINESS.md` 3.3 (≤ 6 h za 24 h, a „pod obvyklým“ při < 7 h a zároveň o víc než hodinu pod osobním mediánem; 7 h je hranice z konsensu [R54] pro obvyklý spánek); prahy pro osobní odchylku nejsou ve studiích dané.
3. **Neukazovat jako hodnocení** podíl hlubokého a REM spánku (přesnost stadií je nízká [R60]). Lze je zobrazit informativně „podle Apple“.
4. **Pravidelnost:** čas usnutí a probuzení (rozptyl) jako doplňkový údaj – *odvozeno*, v otevřených zdrojích jsem nevalidoval vztah pravidelnosti k výkonu.
5. **Kontext pro doporučení:** po krátké noci posunout náročný trénink na později není pro amatéra praktické; spíš „dnes kratší/nižší intenzita“. Craven ukazuje horší odpolední výkon po zkrácení spánku [R55].

### 5.4 Otevřené otázky

- Spánek na watchOS 10 bez režimu Spánek se nezaznamená; kolik hráčů hodinky v noci nosí (nabíjení)?
- Sleep Score z watchOS 26 není v seznamu typů HealthKitu a číst ho nejde (ověřeno, Apple DTS 9/2025).

---

## 6. Doporučení „co dnes trénovat“

### 6.1 Co říká evidence

- **Struktura týdne v profesionálním fotbale:** zátěž klesá směrem k zápasu; zrychlení/zpomalení v tréninku vůči zápasu přibližně MD-4 ~71–72 %, MD-3 ~62–69 %, MD-2 ~56–61 % [R61]; MD-1 je den s nejnižší zátěží [R62]. *Jistota: střední (profesionálové, abstrakty).*
- **Návrat po zápase:** subjektivní únava, spánek a bolest svalů jsou nejhorší MD+1 a lepší od MD+3 [R18]; neuromuskulární a subjektivní deficity trvají nejméně 48 h a zhruba do 4 dnů se vracejí k baseline [R20]; zotavení ovlivňuje i soupeř, místo zápasu a trénovanost [R63]. *Jistota: střední až vysoká.*
- **Hustota zápasů:** ≤ 4 dny mezi zápasy zvyšují riziko zranění [R30].
- **HRV-řízený trénink:** typické pravidlo je „když je 7denní lnRMSSD v osobním normálním pásmu, intenzivní trénink podle plánu; když pod ním, nízká intenzita nebo volno“. Přínos oproti plánu je malý [R24]; přesné rozhodovací pravidlo ze [R25] jsem v abstraktu neověřil.
- **Rámce:** konsenzus o monitoringu [R8] a nověji rámec tří otázek pro fotbal – jaký výkon hráč odvedl, jaká byla fyziologická odezva a co jejich vztah říká o kapacitě [R64]. „Athlete monitoring cycle“ (Gabbett et al. 2017) jsem otevřel jen v metadatech, plný text byl nedostupný [R65].
- **Sprinty a rychlý běh:** pro expozici HSR a sprintu u profesionálů hry s plochou > 225 m², resp. > 300 m² na hráče a kombinace herních cvičení a běhů [R67]. *Odvozeno:* amatér se do maximální rychlosti v tréninku často nedostane; pravidelný krátký sprint (s rozcvičením) dává smysl i kvůli nordickým hamstringům a FIFA 11+.
- **Validovaný rozhodovací model pro amatéry neexistuje** (v této rešerši jsem žádný nenašel). *Jistota: střední (absence důkazu).*

### 6.2 Jednoduchá pravidla (návrh, odvozeno, jistota nízká až střední)

Vstupy: dny od posledního zápasu (MD+n), dny do dalšího zápasu (MD−n, zadá hráč), semafor připravenosti (kapitola 2.6), poslední noc (kapitola 5), týdenní zátěž vs. 4týdenní průměr (kapitola 1).

| Situace | Doporučený typ | Opora |
|---|---|---|
| MD+1 (den po zápase) | Regenerace: volno nebo 20–30 min lehký pohyb | [R18, R20] |
| MD+2 | Lehký až střední trénink, technika | [R18, R20] |
| MD-4 až MD-3 a semafor zelený | Hlavní tréninkový den: intervaly (rychlosti podle 30-15 IFT), sprinty, hra na velkém prostoru | [R52, R61, R67] |
| MD-2 | Střední, kratší objem | [R61] |
| MD-1 | Krátká aktivace, krátké rychlé úseky, nízký objem | [R62] |
| Semafor oranžový | O stupeň níž (intenzivní → střední, střední → lehký) | [R16, R24] |
| Semafor červený nebo noc ≤ 6 h | Lehký pohyb nebo volno | [R54, R55] |
| Týdenní zátěž výrazně nad 4týdenním průměrem | Nepřidávat další intenzivní jednotku; hlášení je informace, ne riziko | [R29, R30, R32] |
| Dva zápasy za ≤ 4 dny | Mezi nimi jen regenerace a aktivace | [R30] |
| Vždy | Rozcvičení FIFA 11+; nordické hamstringy podle programu | [R40, R41] |

Pravidla mají být vidět v aplikaci („Doporučuji lehký trénink, protože: den po zápase, únava 2/5“). Hráč musí mít možnost doporučení ignorovat.

### 6.3 Otevřené otázky

- Amatéři mají často zápas v neděli a tréninky ve středu a pátek; rozvrh MD-N z profesionálního fotbalu se na 2 tréninky týdně přenáší jen přibližně.
- Pravidla nebyla nikde testována. Vhodné by bylo nejdřív sbírat data a porovnat doporučení se skutečným pocitem hráče.

---

## 7. Nároky zápasu: amatéři vs. profesionálové

| Úroveň | Celková vzdálenost | Vysokorychlostní běh | Sprint | Poznámka | Zdroj |
|---|---|---|---|---|---|
| Profesionálové, muži | 9–14 km | 618–1 001 m | 153–295 m | Prahy HSR/sprintu nejsou sjednocené | [R67] |
| Profesionálky | – | 911–1 063 m | 223–307 m | totéž | [R67] |
| Premier League 2005/06 (370 pozorování) | – | „high-intensity running“ 1 834 m (stopeři) až 3 138 m (krajní záložníci) | – | v posledních 15 min o ~20 % méně než v prvních 15 min; práh rychlosti v abstraktu neuveden | [R66] |
| Amatéři, regionální soutěž Portugalsko (20 hráčů, 21,5 roku, 10 Hz GPS) | 10 265 ± 963 m (104,6 m/min) | 14,4–19,8 km/h: 1 505 m; 19,8–25,2 km/h: 503 ± 198 m | > 25,2 km/h: 148 ± 111 m | stopeři 9,4 km a 60 m sprintu, útočníci 10,9 km a 299 m sprintu | [R68] |
| Rekreační malý fotbal (netrénovaní, 1v1 až 7v7) | – | 4,1–5,1 % času | – | průměrná TF 147–162 bpm; nad 90 % TFmax 11–48 % času | [R69] |

*Jistota:* vysoká pro řády hodnot, nízká pro přímé srovnání. Důvody:
- Prahy rychlosti se liší (např. 19 vs. 19,8 km/h, 25 vs. 25,2 km/h) [R67].
- Výzkumné systémy jsou 10 Hz GPS nebo optické sledování; **1 Hz a 5 Hz GPS mají omezení u vysokých rychlostí a krátkých běhů** [R70]. *Odvozeno:* sprinty a HSR z Apple Watch budou nepřesné; směr chyby u hodinek je neznámý (nikdo ho nezměřil). V aplikaci srovnávat hlavně s vlastní historií a srovnání s literaturou ukazovat jen jako orientační rozpětí s upozorněním.
- Amatérská data jsou z jediného mladého regionálního týmu; pro starší rekreační hráče jsem 11v11 data nenašel.

---

## 8. Regulace a tvrzení

### 8.1 EU (MDR 2017/745)

- **Definice zdravotnického prostředku** (článek 2 odst. 1, citováno v MDCG 2019-11): mimo jiné „diagnosis, prevention, monitoring, prediction, prognosis, treatment or alleviation of disease“ a „diagnosis, monitoring, treatment, alleviation of, or compensation for, an injury or disability“ [R72].
- **MDCG 2019-11 rev. 1 (červen 2025):** software jen pro nemedicínské účely, mezi příklady „wellness or fitness apps“, se za zdravotnický software (MDSW) nepovažuje; rozhoduje zamýšlený účel daný výrobcem [R72]. Dokument je doporučení MDCG, ne předpis Komise [R72].
- **Recitál 19 MDR:** „software intended for life-style and well-being purposes is not considered a medical device“ – citát jsem ověřil jen sekundárně [R73], EUR-Lex se nepodařilo stáhnout.
- *Odvozeno, jistota střední:* aplikace pro sledování tréninku, kondice a spánku spadá do wellness/fitness. Do MDSW by ji mohla posunout tvrzení o **diagnóze nebo monitoringu zranění** (např. sledování rehabilitace konkrétního zranění, „detekce zranění“) nebo o predikci a prevenci nemoci. Výslovná „predikce zranění“ je v definici formulačně nejasná (predikce je uvedena u nemoci, ne u zranění), proto ji nedoporučuji vůbec používat. Před zavedením jakékoli funkce kolem zranění konzultovat regulačního odborníka.

### 8.2 USA (FDA, General Wellness, vydáno 6. 1. 2026)

Ověřeno v plném textu [R71]:
- Wellness tvrzení zahrnují „physical fitness, including products intended for recreational use“, „sleep management“, „relaxation or stress management“; příklady: „log, track, or trend exercise activity, measure aerobic fitness, improve physical fitness“.
- Produkty s neinvazivním snímáním (např. optickým) mohou odhadovat fyziologické parametry včetně **HRV**, pokud jsou výstupy „intended solely for wellness uses“, nejsou určené k diagnóze, léčbě či prevenci nemoci, nenahrazují schválený prostředek, **„do not include claims, functionality, or outputs that prompt or guide specific clinical action or medical management“** a neukazují hodnoty napodobující klinické bez validace.
- Takové produkty mohou zobrazovat „values, ranges, trends, baselines, or longitudinal summaries“ a vztahovat je ke spánku, aktivitě, stresu, **regeneraci** a podobným oblastem.
- Wellness produktem nejsou, pokud slouží ke „screening, diagnosis, monitoring, alerting, or management of a disease or condition“.
- Software pro „maintaining or encouraging a healthy lifestyle“ nesouvisející s nemocí je vyňat z definice prostředku (sekce 520(o)(1)(B) FD&C Act) [R71].
- *Odvozeno:* readiness semafor, trendy HRV a spánku a doporučení typu tréninku jsou v souladu s tímto rámcem. Sportovní zranění v dokumentu výslovně řešené nejsou; „predikce zranění“ by se blížila tvrzení o stavu (condition), proto se jí vyhnout.

### 8.3 Ostatní

- Zdravotní data (HealthKit) jsou citlivé osobní údaje; povinnosti podle GDPR a pravidla App Store pro HealthKit jsem v této rešerši neověřoval – je potřeba samostatná kontrola.

---

## 9. Návrh roadmapy (podle síly důkazů a náročnosti)

| Pořadí | Funkce | Síla důkazů | Náročnost | Potřebná data | Poznámka |
|---|---|---|---|---|---|
| 1 | **sRPE po tréninku** + týdenní zátěž a trend vs. 4 týdny | vysoká [R1–R4] | nízká | RPE, minuty | Základ všeho dalšího; funguje i bez hodinek. Volitelně zápis do `workoutEffortScore` (iOS 18+). |
| 2 | **Ranní wellness dotazník** (5 položek) s osobní baseline | vysoká pro citlivost [R16–R18] | nízká | odpovědi hráče | Nejlepší ukazatel únavy v týmových sportech. |
| 3 | **Spánek: délka, pravidelnost, „krátká noc“** | vysoká pro výkon [R54, R55]; přesnost TST dobrá [R59, R60] | nízká | `sleepAnalysis` | Fáze spánku jen informativně. |
| 4 | **Klidová TF – trend** | střední [R9, R47] | nízká | `restingHeartRate` | Spolehlivější než HRV. |
| 5 | **Týdenní plán podle zápasu (MD±n) + pravidla dne** | střední pro díly, nízká pro celek [R18, R20, R30, R61] | střední | datum zápasu, kroky 1–4 | Transparentní důvody, možnost ignorovat. |
| 6 | **FIFA 11+ / nordické hamstringy** jako obsah a připomínky | vysoká [R40, R41] | nízká až střední | – | Jediná funkce, která má RCT důkaz o méně zraněních. |
| 7 | **Kondiční běh (HRex při 12 km/h)** a trend | vysoká pro princip [R28]; nízká pro provedení s hodinkami | střední | GPS tempo, TF | Hlídat podmínky (teplota, denní doba). |
| 8 | **Upozornění na prudký nárůst zátěže** (EWMA 7/28 nebo týden vs. průměr) | nízká až střední [R29–R39] | nízká | řada zátěže | Jen jako informace o tréninku, bez zón rizika. |
| 9 | **HRV trend (SDNN ve spánku, později RMSSD)** | nízká pro Apple data [R47] | střední | `heartRateVariabilitySDNN`, spánek | Až po funkcích 1–4; 7denní průměr, min. 3–5 nocí. |
| 10 | **Terénní testy Yo-Yo IR1 / 30-15 IFT** | vysoká pro testy [R51–R53] | střední až vysoká | pípání, ruční potvrzení | Maximální testy, bezpečnostní upozornění. |
| 11 | **Edwards/Banister TRIMP** jako doplněk sRPE | střední [R3, R5] | nízká | TF, TFmax, TFklid | Pro hráče, kteří RPE nevyplňují. |
| – | **Teplota zápěstí, dechová frekvence jako signál „neobvyklé noci“** | nízká (v rešerši bez sportovní validace) | nízká | Series 8+ | Nikdy jako signál nemoci. |

### 9.1 Co aplikace nesmí tvrdit

- Že **předpovídá, diagnostikuje nebo monitoruje zranění** nebo udává pravděpodobnost zranění (procenta, „rizikové zóny“). Důvod: chybí validní prediktor [R32, R33] a v EU i USA by to posouvalo aplikaci k zdravotnickému prostředku [R71, R72].
- Že dodržování ACWR 0,8–1,3 nebo pravidla „+10 % týdně“ **chrání před zraněním** [R32, R33, R39].
- Že „readiness“ skóre je **vědecky validované** – žádné takové kompozitní skóre není [R26].
- Že HRV, teplota nebo dechová frekvence ukazují **nemoc, infekci, přetrénování nebo srdeční problém** [R71].
- Že hodnota VO2max nebo „kondice“ z hodinek je **přesná** pro jednotlivce [R44, R45].
- Že fáze spánku (hluboký, REM) jsou přesné nebo že je aplikace **léčí** [R59, R60].
- Že aplikace nahrazuje trenéra, fyzioterapeuta nebo lékaře.

---

## 10. Co se nepodařilo ověřit

- Frekvence a podmínky měření SDNN na pozadí Apple Watch (třetí strany uvádějí 2–4 h).
- Zda Apple Watch zapisuje `heartRateRecoveryOneMinute` i pro tréninky třetích stran a pro typ `soccer`.
- Zda Apple Watch k HRV vzorkům zapisuje tepové řady (`HKHeartbeatSeriesSample`).
- Zda watchOS 11 skutečně nepodporuje Series 4 a 5 (jen zdroje třetích stran).
- Zda `estimatedWorkoutEffortScore` vzniká pro fotbal (seznamy třetích stran fotbal neuvádějí).
- Načasování RPE v originálu Foster 2001 a přesná položková podoba Hooperova dotazníku.
- Plné texty: IOC konsenzus jsem četl celý; Gabbett 2017 („athlete monitoring cycle“), Lolli 2019, Impellizzeri 2020/2021, Bourdon 2017 jen v abstraktech nebo metadatech.
- Doslovné znění recitálu 19 MDR na EUR-Lex (stránka se nenačetla).
- Často citovaný práh monotonie > 2 a vztah pravidelnosti spánku k výkonu.

---

## 11. Seznam literatury (zdroje, které jsem otevřel)

Formát: autoři, rok, název, časopis, DOI/URL. Poznámka v hranatých závorkách říká, co jsem četl (abstrakt přes Europe PMC / Crossref, plný text, metadata).

**Zátěž**
- [R1] Foster C, et al. 2001. A new approach to monitoring exercise training. J Strength Cond Res 15(1):109–115. https://doi.org/10.1519/1533-4287(2001)015%3C0109:ANATME%3E2.0.CO;2 [abstrakt]
- [R2] Foster C. 1998. Monitoring training in athletes with reference to overtraining syndrome. Med Sci Sports Exerc 30(7):1164–1168. https://doi.org/10.1097/00005768-199807000-00023 [abstrakt]
- [R3] Impellizzeri FM, et al. 2004. Use of RPE-based training load in soccer. Med Sci Sports Exerc 36(6):1042–1047. https://doi.org/10.1249/01.mss.0000128199.23901.2f [abstrakt]
- [R4] Haddad M, et al. 2017. Session-RPE method for training load monitoring: validity, ecological usefulness, and influencing factors. Front Neurosci 11:612. https://doi.org/10.3389/fnins.2017.00612 [plný text]
- [R5] Bok D, Jukić N, Foster C. 2022. Validation of session ratings of perceived exertion for quantifying training load in karate kata sessions. Biol Sport 39(4):849–855. https://doi.org/10.5114/biolsport.2022.109458 [plný text]
- [R6] Williams S, West S, Cross MJ, Stokes KA. 2017. Better way to determine the acute:chronic workload ratio? Br J Sports Med 51(3):209–210. https://doi.org/10.1136/bjsports-2016-096589 ; rukopis: https://purehost.bath.ac.uk/ws/files/147466466/BJSM_correspondence_alternative_to_rolling_averages_r1.pdf [plný text rukopisu]
- [R7] Murray NB, Gabbett TJ, Townshend AD, Blanch P. 2017. Calculating acute:chronic workload ratios using exponentially weighted moving averages provides a more sensitive indicator of injury likelihood than rolling averages. Br J Sports Med 51(9):749–754. https://doi.org/10.1136/bjsports-2016-097152 [abstrakt]
- [R8] Bourdon PC, et al. 2017. Monitoring athlete training loads: consensus statement. Int J Sports Physiol Perform 12(Suppl 2):S2161–S2170. https://doi.org/10.1123/IJSPP.2017-0208 [metadata a shrnutí abstraktu]

**Připravenost, únava, HRV, wellness**
- [R9] Buchheit M. 2014. Monitoring training status with HR measures: do all roads lead to Rome? Front Physiol 5:73. https://doi.org/10.3389/fphys.2014.00073 [plný text, první část]
- [R10] Plews DJ, et al. 2013. Training adaptation and heart rate variability in elite endurance athletes: opening the door to effective monitoring. Sports Med 43(9):773–781. https://doi.org/10.1007/s40279-013-0071-8 [abstrakt]
- [R11] Plews DJ, et al. 2014. Monitoring training with heart-rate variability: how much compliance is needed for valid assessment? Int J Sports Physiol Perform 9(5):783–790. https://doi.org/10.1123/ijspp.2013-0455 [abstrakt]
- [R12] Plews DJ, et al. 2012. Heart rate variability in elite triathletes, is variation in variability the key to effective training? A case comparison. Eur J Appl Physiol 112(11):3729–3741. https://doi.org/10.1007/s00421-012-2354-4 [abstrakt]
- [R13] Flatt AA, Esco MR. 2015. Smartphone-derived heart-rate variability and training load in a women's soccer team. Int J Sports Physiol Perform 10(8):994–1000. https://doi.org/10.1123/ijspp.2014-0556 [abstrakt]
- [R14] Flatt AA, Esco MR. 2016. Evaluating individual training adaptation with smartphone-derived heart rate variability in a collegiate female soccer team. J Strength Cond Res 30(2):378–385. https://doi.org/10.1519/JSC.0000000000001095 [abstrakt]
- [R15] Flatt AA, Esco MR, Nakamura FY, Plews DJ. 2017. Interpreting daily heart rate variability changes in collegiate female soccer players. J Sports Med Phys Fitness 57(6):907–915. https://doi.org/10.23736/S0022-4707.16.06322-2 [abstrakt]
- [R16] Saw AE, Main LC, Gastin PB. 2016. Monitoring the athlete training response: subjective self-reported measures trump commonly used objective measures: a systematic review. Br J Sports Med 50(5):281–291. https://doi.org/10.1136/bjsports-2015-094758 [abstrakt]
- [R17] Thorpe RT, et al. 2015. Monitoring fatigue during the in-season competitive phase in elite soccer players. Int J Sports Physiol Perform 10(8):958–964. https://doi.org/10.1123/ijspp.2015-0004 [abstrakt]
- [R18] Thorpe RT, et al. 2016. Tracking morning fatigue status across in-season training weeks in elite soccer players. Int J Sports Physiol Perform 11(7):947–952. https://doi.org/10.1123/ijspp.2015-0490 [abstrakt]
- [R19] Thorpe RT, et al. 2017. The influence of changes in acute training load on daily sensitivity of morning-measured fatigue variables in elite soccer players. Int J Sports Physiol Perform 12(Suppl 2):S2107–S2113. https://doi.org/10.1123/ijspp.2016-0433 [abstrakt]
- [R20] McLean BD, et al. 2010. Neuromuscular, endocrine, and perceptual fatigue responses during different length between-match microcycles in professional rugby league players. Int J Sports Physiol Perform 5(3):367–383. https://doi.org/10.1123/ijspp.5.3.367 [abstrakt]
- [R21] Hooper SL, et al. 1995. Markers for monitoring overtraining and recovery. Med Sci Sports Exerc 27(1):106–112. https://doi.org/10.1249/00005768-199501000-00019 [abstrakt]
- [R22] Oliveira R, et al. 2023. Are non-starters accumulating enough load compared with starters? Examining load, wellness, and training/match ratios of a European professional soccer team. BMC Sports Sci Med Rehabil 15:129. https://doi.org/10.1186/s13102-023-00743-y [abstrakt]
- [R23] Nuuttila OP, et al. 2024. Morning versus nocturnal heart rate and heart rate variability responses to intensified training in recreational runners. Sports Med Open 10:120. https://doi.org/10.1186/s40798-024-00779-5 [abstrakt]
- [R24] Manresa-Rocamora A, et al. 2021. Heart rate variability-guided training for enhancing cardiac-vagal modulation, aerobic fitness, and endurance performance: a methodological systematic review with meta-analysis. Int J Environ Res Public Health 18(19):10299. https://doi.org/10.3390/ijerph181910299 [abstrakt]
- [R25] Javaloyes A, et al. 2019. Training prescription guided by heart-rate variability in cycling. Int J Sports Physiol Perform 14(1):23–32. https://doi.org/10.1123/ijspp.2018-0122 [abstrakt]
- [R26] Doherty C, Baldwin M, Lambe R, Burke D, Altini M. 2025. Readiness, recovery, and strain: an evaluation of composite health scores in consumer wearables. Transl Exerc Biomed 2(2):128–144. https://doi.org/10.1515/teb-2025-0001 [abstrakt přes Crossref]
- [R27] Daanen HA, et al. 2012. A systematic review on heart-rate recovery to monitor changes in training status in athletes. Int J Sports Physiol Perform 7(3):251–260. https://doi.org/10.1123/ijspp.7.3.251 [abstrakt]
- [R28] Shushan T, et al. 2022. Submaximal fitness tests in team sports: a theoretical framework for evaluating physiological state. Sports Med 52(11):2605–2626. https://doi.org/10.1007/s40279-022-01712-0 [plný text]

**Riziko zranění**
- [R29] Gabbett TJ. 2016. The training–injury prevention paradox: should athletes be training smarter and harder? Br J Sports Med 50(5):273–280. https://doi.org/10.1136/bjsports-2015-095788 [plný text]
- [R30] Soligard T, et al. 2016. How much is too much? (Part 1) International Olympic Committee consensus statement on load in sport and risk of injury. Br J Sports Med 50(17):1030–1041. https://doi.org/10.1136/bjsports-2016-096581 ; PDF: https://www.ostrc.no/globalassets/publications/soligard_2016_bjsm_how-much-is-too-much.-ioc-consensus-statement-on-load-in-sport-and-risk-of-injury.pdf [plný text]
- [R31] Lolli L, et al. 2019. Mathematical coupling causes spurious correlation within the conventional acute-to-chronic workload ratio calculations. Br J Sports Med 53(15):921–922. https://doi.org/10.1136/bjsports-2017-098110 [metadata, bez abstraktu]
- [R32] Impellizzeri FM, Tenan MS, Kempton T, Novak A, Coutts AJ. 2020. Acute:chronic workload ratio: conceptual issues and fundamental pitfalls. Int J Sports Physiol Perform 15(6):907–913. https://doi.org/10.1123/ijspp.2019-0864 [abstrakt]
- [R33] Impellizzeri FM, et al. 2021. What role do chronic workloads play in the acute to chronic workload ratio? Time to dismiss ACWR and its underlying theory. Sports Med 51(3):581–592. https://doi.org/10.1007/s40279-020-01378-6 [abstrakt]
- [R34] Carbone L, et al. 2022. Is the relationship between acute and chronic workload a valid predictive injury tool? A Bayesian analysis. J Clin Med 11(19):5945. https://doi.org/10.3390/jcm11195945 [abstrakt]
- [R35] Andrade R, et al. 2020. Is the acute:chronic workload ratio (ACWR) associated with risk of time-loss injury in professional team sports? A systematic review of methodology, variables and injury risk in practical situations. Sports Med 50(9):1613–1635. https://doi.org/10.1007/s40279-020-01308-6 [abstrakt]
- [R36] Qin W, Li R, Chen L. 2025. Acute to chronic workload ratio (ACWR) for predicting sports injury risk: a systematic review and meta-analysis. BMC Sports Sci Med Rehabil 17:285. https://doi.org/10.1186/s13102-025-01332-x [plný text]
- [R37] Cousins BEW, et al. 2019. Match and training load exposure and time-loss incidence in elite rugby union players. Front Physiol 10:1413. https://doi.org/10.3389/fphys.2019.01413 [abstrakt]
- [R38] Moussa I, et al. 2019. Robust Exponential Decreasing Index (REDI): adaptive and robust method for computing cumulated workload. BMJ Open Sport Exerc Med 5:e000573. https://doi.org/10.1136/bmjsem-2019-000573 [abstrakt]
- [R39] Nielsen RØ, et al. 2014. Excessive progression in weekly running distance and risk of running-related injuries: an association which varies according to type of injury. J Orthop Sports Phys Ther 44(10):739–747. https://doi.org/10.2519/jospt.2014.5164 [abstrakt]
- [R40] Thorborg K, et al. 2017. Effect of specific exercise-based football injury prevention programmes on the overall injury rate in football: a systematic review and meta-analysis of the FIFA 11 and 11+ programmes. Br J Sports Med 51(7):562–571. https://doi.org/10.1136/bjsports-2016-097066 [abstrakt]
- [R41] van der Horst N, et al. 2015. The preventive effect of the Nordic hamstring exercise on hamstring injuries in amateur soccer players: a randomized controlled trial. Am J Sports Med 43(6):1316–1323. https://doi.org/10.1177/0363546515574057 [abstrakt]

**Kondice a validita Apple Watch**
- [R42] Apple. 2021 (květen). Using Apple Watch to Estimate Cardio Fitness with VO2 max. https://www.apple.com/healthcare/docs/site/Using_Apple_Watch_to_Estimate_Cardio_Fitness_with_VO2_max.pdf [plný text]
- [R43] Apple Support. Track your cardio fitness levels. https://support.apple.com/en-us/108790 [stránka]
- [R44] Lambe R, O'Grady B, Baldwin M, Doherty C. 2025. Investigating the accuracy of Apple Watch VO2 max measurements: a validation study. PLoS One 20(5):e0323741. https://doi.org/10.1371/journal.pone.0323741 [plný text]
- [R45] Lambe R, et al. 2026. Accuracy of VO2max estimates from Apple Watch Series 10. Mayo Clin Proc Digit Health 4(2):100357. https://doi.org/10.1016/j.mcpdig.2026.100357 [abstrakt]
- [R46] Lambe R, et al. 2026. The accuracy of Apple Watch measurements: a living systematic review and meta-analysis. NPJ Digit Med 9:63. https://doi.org/10.1038/s41746-025-02238-1 [abstrakt + plný text, první část]
- [R47] O'Grady B, Lambe R, Baldwin M, Acheson T, Doherty C. 2024. The validity of Apple Watch Series 9 and Ultra 2 for serial measurements of heart rate variability and resting heart rate. Sensors 24(19):6220. https://doi.org/10.3390/s24196220 [abstrakt]
- [R48] Hernando D, et al. 2018. Validation of the Apple Watch for heart rate variability measurements during relax and mental stress in healthy subjects. Sensors 18(8):2619. https://doi.org/10.3390/s18082619 [abstrakt]
- [R49] Uth N, et al. 2004. Estimation of VO2max from the ratio between HRmax and HRrest – the Heart Rate Ratio Method. Eur J Appl Physiol 91(1):111–115. https://doi.org/10.1007/s00421-003-0988-y [abstrakt]
- [R50] Tanaka H, Monahan KD, Seals DR. 2001. Age-predicted maximal heart rate revisited. J Am Coll Cardiol 37(1):153–156. https://doi.org/10.1016/S0735-1097(00)01054-8 [abstrakt]
- [R51] Bangsbo J, Iaia FM, Krustrup P. 2008. The Yo-Yo intermittent recovery test: a useful tool for evaluation of physical performance in intermittent sports. Sports Med 38(1):37–51. https://doi.org/10.2165/00007256-200838010-00004 [abstrakt]
- [R52] Buchheit M. 2008. The 30-15 intermittent fitness test: accuracy for individualizing interval training of young intermittent sport players. J Strength Cond Res 22(2):365–374. https://doi.org/10.1519/JSC.0b013e3181635b2e [abstrakt]
- [R53] Buchheit M, Rabbani A. 2014. The 30-15 Intermittent Fitness Test versus the Yo-Yo Intermittent Recovery Test Level 1: relationship and sensitivity to training. Int J Sports Physiol Perform 9(3):522–524. https://doi.org/10.1123/ijspp.2012-0335 [abstrakt]

**Spánek**
- [R54] Walsh NP, et al. 2021 (online 2020). Sleep and the athlete: narrative review and 2021 expert consensus recommendations. Br J Sports Med. https://doi.org/10.1136/bjsports-2020-102025 [abstrakt; ročník a strany neověřeny]
- [R55] Craven J, et al. 2022. Effects of acute sleep loss on physical performance: a systematic and meta-analytical review. Sports Med 52(11):2669–2690. https://doi.org/10.1007/s40279-022-01706-y [abstrakt]
- [R56] Milewski MD, et al. 2014. Chronic lack of sleep is associated with increased sports injuries in adolescent athletes. J Pediatr Orthop 34(2):129–133. https://doi.org/10.1097/BPO.0000000000000151 [abstrakt]
- [R57] Gao B, Dwivedi S, Milewski MD, Cruz AI. 2019. Lack of sleep and sports injuries in adolescents: a systematic review and meta-analysis. J Pediatr Orthop 39(5):e324–e333. https://doi.org/10.1097/BPO.0000000000001306 [abstrakt]
- [R58] Dobrosielski DA, Sweeney L, Lisman PJ. 2021. The association between poor sleep and the incidence of sport and physical training-related injuries in adult athletic populations: a systematic review. Sports Med 51(4):777–793. https://doi.org/10.1007/s40279-020-01416-3 [abstrakt]
- [R59] Apple. 2025 (říjen, aktualizace verze 2023). Estimating Sleep Stages from Apple Watch. https://www.apple.com/health/pdf/Estimating_Sleep_Stages_from_Apple_Watch_Oct_2025.pdf [plný text]
- [R60] Robbins R, et al. 2024. Accuracy of three commercial wearable devices for sleep tracking in healthy adults. Sensors 24(20):6532. https://doi.org/10.3390/s24206532 [abstrakt]

**Periodizace a doporučení**
- [R61] Martín-García A, et al. 2018. Quantification of a professional football team's external load using a microcycle structure. J Strength Cond Res 32(12). https://doi.org/10.1519/JSC.0000000000002816 [abstrakt]
- [R62] Sánchez-Abselam O, et al. 2026. External load of professional female soccer players in the competitive microcycle: influence of playing position and contextual variables. J Strength Cond Res 40(3). https://doi.org/10.1519/JSC.0000000000005387 [abstrakt]
- [R63] Nédélec M, et al. 2012. Recovery in soccer: part I – post-match fatigue and time course of recovery. Sports Med 42(12):997–1015. https://doi.org/10.2165/11635270-000000000-00000 [abstrakt]
- [R64] Pillitteri G, et al. 2026. An updated conceptual framework on physical performance and training in soccer: a narrative review. Sports Med Open 12:158. https://doi.org/10.1186/s40798-026-01127-5 [abstrakt]
- [R65] Gabbett TJ, et al. 2017. The athlete monitoring cycle: a practical guide to interpreting and applying training monitoring data. Br J Sports Med 51(20):1451–1452. https://doi.org/10.1136/bjsports-2016-097298 [jen metadata; plný text nedostupný]

**Nároky zápasu a měření GPS**
- [R66] Bradley PS, et al. 2009. High-intensity running in English FA Premier League soccer matches. J Sports Sci 27(2):159–168. https://doi.org/10.1080/02640410802512775 [abstrakt]
- [R67] Gualtieri A, Rampinini E, Dello Iacono A, Beato M. 2023. High-speed running and sprinting in professional adult soccer: current thresholds definition, match demands and training strategies. A systematic review. Front Sports Act Living 5:1116293. https://doi.org/10.3389/fspor.2023.1116293 [abstrakt]
- [R68] Miguel M, et al. 2022. External match load in amateur soccer: the influence of match location and championship phase. Healthcare 10(4):594. https://doi.org/10.3390/healthcare10040594 [plný text]
- [R69] Randers MB, et al. 2010. Activity profile and physiological response to football training for untrained males and females, elderly and youngsters: influence of the number of players. Scand J Med Sci Sports 20(Suppl 1):14–23. https://doi.org/10.1111/j.1600-0838.2010.01069.x [abstrakt]
- [R70] Scott MT, Scott TJ, Kelly VG. 2016. The validity and reliability of global positioning systems in team sport: a brief review. J Strength Cond Res 30(5):1470–1490. https://doi.org/10.1519/JSC.0000000000001221 [abstrakt]

**Regulace**
- [R71] U.S. FDA. 2026 (6. 1.). General Wellness: Policy for Low Risk Devices. Guidance for Industry and FDA Staff. https://www.fda.gov/media/90652/download [plný text]
- [R72] MDCG. 2019, rev. 1 2025 (červen). MDCG 2019-11: Guidance on Qualification and Classification of Software in Regulation (EU) 2017/745 – MDR and Regulation (EU) 2017/746 – IVDR. https://health.ec.europa.eu/document/download/b45335c5-1679-4c71-a91c-fc7a4d37f12b_en?filename=mdcg_2019_11_en.pdf [plný text]
- [R73] Decomplix. Medical device software (MDSW) under EU MDR and IVDR (citace recitálu 19 MDR). https://decomplix.com/medical-software-mdr/ [sekundární zdroj]

**Apple – podpora a tiskové zprávy**
- [R74] Apple Support. Monitor your heart rate with Apple Watch (Recovery HRV, Series 12 a Ultra 4). https://support.apple.com/en-us/120277 [stránka]
- [R75] Apple Support. Track your training load on Apple Watch. https://support.apple.com/en-om/guide/watch/apde4c07a6cf/watchos [stránka]
- [R76] Apple Newsroom. 2024 (10. 6.). watchOS 11 brings powerful health and fitness insights. https://www.apple.com/newsroom/2024/06/watchos-11-brings-powerful-health-and-fitness-insights/ [stránka]

**Apple – dokumentace HealthKit** (čteno přes JSON verzi stránek `developer.apple.com/tutorials/data/documentation/...`)
- [A1] heartRateVariabilitySDNN – https://developer.apple.com/documentation/healthkit/hkquantitytypeidentifier/heartratevariabilitysdnn
- [A2] heartRateVariabilityRMSSD – https://developer.apple.com/documentation/healthkit/hkquantitytypeidentifier/heartratevariabilityrmssd
- [A3] restingHeartRate – https://developer.apple.com/documentation/healthkit/hkquantitytypeidentifier/restingheartrate
- [A4] heartRateRecoveryOneMinute – https://developer.apple.com/documentation/healthkit/hkquantitytypeidentifier/heartraterecoveryoneminute
- [A5] vo2Max – https://developer.apple.com/documentation/healthkit/hkquantitytypeidentifier/vo2max
- [A6] sleepAnalysis – https://developer.apple.com/documentation/healthkit/hkcategorytypeidentifier/sleepanalysis
- [A7] HKCategoryValueSleepAnalysis – https://developer.apple.com/documentation/healthkit/hkcategoryvaluesleepanalysis
- [A8] HKCategoryValueSleepAnalysis.asleepCore – https://developer.apple.com/documentation/healthkit/hkcategoryvaluesleepanalysis/asleepcore
- [A9] appleSleepingWristTemperature – https://developer.apple.com/documentation/healthkit/hkquantitytypeidentifier/applesleepingwristtemperature
- [A10] respiratoryRate – https://developer.apple.com/documentation/healthkit/hkquantitytypeidentifier/respiratoryrate
- [A11] workoutEffortScore – https://developer.apple.com/documentation/healthkit/hkquantitytypeidentifier/workouteffortscore
- [A12] estimatedWorkoutEffortScore – https://developer.apple.com/documentation/healthkit/hkquantitytypeidentifier/estimatedworkouteffortscore
- [A13] HKUnit.appleEffortScore() – https://developer.apple.com/documentation/healthkit/hkunit/appleeffortscore()
- [A14] HKHealthStore.relateWorkoutEffortSample(_:with:activity:completion:) – https://developer.apple.com/documentation/healthkit/hkhealthstore/relateworkouteffortsample(_:with:activity:completion:)
- [A15] HKQuery.predicateForWorkoutEffortSamplesRelated(workout:activity:) – https://developer.apple.com/documentation/healthkit/hkquery/predicateforworkouteffortsamplesrelated(workout:activity:)
- [A16] physicalEffort – https://developer.apple.com/documentation/healthkit/hkquantitytypeidentifier/physicaleffort
- [A17] HKHeartbeatSeriesSample – https://developer.apple.com/documentation/healthkit/hkheartbeatseriessample
- [A18] HKHeartbeatSeriesQuery – https://developer.apple.com/documentation/healthkit/hkheartbeatseriesquery
- [A19] HKSeriesType.heartbeat() – https://developer.apple.com/documentation/healthkit/hkseriestype/heartbeat()
- [A20] HKWorkoutActivityType.soccer – https://developer.apple.com/documentation/healthkit/hkworkoutactivitytype/soccer
- Přehled identifikátorů (ověření existence `heartRateVariabilityRMSSD`, `walkingHeartRateAverage`, `appleSleepingBreathingDisturbances` aj.) – https://developer.apple.com/documentation/healthkit/hkquantitytypeidentifier
