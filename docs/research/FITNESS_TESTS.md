# Kondiční testy a srovnání s literaturou

Podklad pro story #123 (kondiční test v aplikaci) a #124 (srovnání s literaturou podle pozice). Navazuje na [SPORTS_SCIENCE.md](SPORTS_SCIENCE.md), oddíl 4; čísla zdrojů [R…] odpovídají tamnímu seznamu. U každého tvrzení je uvedeno, zda je ze zdroje, nebo odvozené.

## 1. Submaximální běh (HRex)

| | |
|---|---|
| Protokol | 3 × 3 min při 10, 11 a 12 km/h, mezi úseky 1 min stání; potom 1 min stání na zotavení TF |
| Zdroj protokolu | Shushan a kol. 2022, přehled 87 studií z týmových sportů, uvádí přesně tento protokol jako příklad [R28]. *Jistota: vysoká.* |
| Co se měří | Průměrná TF v poslední minutě každého úseku (HRex); Buchheit doporučuje posledních 30–60 s po aspoň 3–4 min zátěže [R9]. HRR60 = pokles TF za 60 s po posledním úseku. |
| Spolehlivost | HRex CV 1,0–3,5 %, HRR 2,8–13,8 % [R28]. *Jistota: vysoká pro HRex jako ukazatel chronické aerobní kondice.* |
| Rušivé vlivy | Teplota, spánek, strava, denní doba, stres [R28]; HRR navíc věk a předchozí zátěž [R27]. |

**Co dělá aplikace (odvozeno, nevalidováno):**

- Hodinky vedou tempo z GPS: rychlost za posledních 10 s, pásmo ±0,5 km/h, první 15 s úseku bez upozornění (rozběh), mimo tempo ťuknutí „rychleji/pomaleji“ znovu každých 8 s.
- Úsek se do výsledku počítá, jen když průměrná rychlost GPS v měřené minutě byla do ±0,7 km/h od cíle, v minutě je aspoň 6 vzorků TF (snímač hodinek jich dává asi 12) a jejich směrodatná odchylka nepřesáhne 8 tepů/min (jinak volný pás nebo „zamčení“ na kadenci). Šířka pásma i oba prahy jsou náš odhad (algorithms/FITNESS.md 2.1), ne hodnoty ze studie.
- **Výsledek testu = TF při 11 km/h přepočtená na skutečné tempo** (`FitnessTestOutcome.score`). Z platných úseků se metodou nejmenších čtverců proloží přímka TF = a + b·v (v = rychlost GPS v měřené minutě) a odečte se při 11 km/h, prostřední rychlosti, kde je extrapolace nejmenší. Sklon b musí být 2–12 tepů/min na km/h; jinak, nebo s jediným platným úsekem, se použije medián sklonu hráčových dřívějších testů (od dvou testů), do té doby 5 tepů/min na km/h, a hodnota je označená „méně přesná“. Důvod: ±0,7 km/h při 12 km/h je ±5,8 % rychlosti, což samo posune TF zhruba o velikost prahu změny. Pásmo sklonu a výchozí sklon jsou naše volba.
- **Trend** (`FitnessTestTrend.trend`) jen mezi testy se stejným snímačem jako poslední test (pás a hodinky se nikdy neporovnávají; testy s druhým snímačem se vynechají a aplikace to napíše). Bere testy z posledních 12 týdnů, pokud jsou od sebe aspoň 14 dní; jinak poslední test proti nejbližšímu testu aspoň 14 dní staršímu. Se 3 a více testy přes aspoň 4 týdny Theil–Senova přímka (medián sklonů všech dvojic, jeden špatný test ji nepřevrátí), jinak prostý rozdíl dvou testů.
- **Verdikt** podle procentní změny: ≤ −4,5 % „jsi v lepší kondici“, −3 až −4,5 % „pravděpodobně lepší“, pod 3 % „žádná jasná změna“, zrcadlově „možná horší“ a „vyšší… nemusí znamenat horší kondici“. 4,5 % je optimální práh pro skutečnou změnu kondice z 225 porovnání testů u profesionálů (Altmann a kol. 2021, IJSPP 16(8):1096–1102, https://doi.org/10.1123/ijspp.2020-0554; počty podle shrnutí autorů, *jistota střední, profesionálové*), 3 % je typická chyba jednoho testu (Buchheit 2014, Front Physiol 5:73). Nárůst je formulovaný mírně, protože vyšší HRex „nemusí znamenat nižší výkonnost“ (Buchheit 2014).
- **Výchozí bod a pozvánka** (`FitnessBaseline.swift`, 23. 12. 2026, přání Martina): kdo ještě nemá test s výsledkem, dostane na Dnes kartu s nabídkou submaximálního běhu; další test se nabídne po 28 dnech (naše volba v rozmezí 3–6 týdnů, algorithms/FITNESS.md). Karta se neukáže den před zápasem, v den zápasu a dva dny po něm, při nemoci a návratu po ní ani se zapsanou bolestí. „Teď ne“ ji schová na 14 dní, po třech zavřeních od posledního testu zmizí. První test se stejným snímačem jako poslední je výchozí bod a poslední test se s ním srovnává stejným pravidlem jako trend, i když je starší než 12 týdnů.
- Pokud se liší teplota o 8 °C a víc, relativní vlhkost o 20 procentních bodů a víc nebo denní doba o 4 h a víc (mezi posledním a kterýmkoli porovnávaným testem), aplikace na to upozorní. Prahy 8 °C, 20 bodů a 4 h jsou naše volba; u vlhkosti nemáme studii s prahem pro HRex, vlhkost zvyšuje tepelnou zátěž hlavně v teple *[odvozeno]*. Teplotní korekci (asi +1 procentní bod HRmax na 10 °C, FITNESS.md 2.1 A5) zatím nepočítáme, důkaz je slabý.
- **HRR60 jen pro informaci:** zobrazí se pokles TF s poznámkou, že mezi dny kolísá příliš (typická chyba asi 25 %, Buchheit 2014), žádný verdikt ani trend.
- **Teplota a vlhkost z počasí** (`Weather.swift`, `iOSApp/WeatherFill.swift`): po synchronizaci tréninku s GPS (aspoň 10 fixů) a po kondičním testu se iPhone na pozadí jednou zeptá Open-Meteo. Posílá jen místo zaokrouhlené na 2 desetinná místa (~1 km, medián GPS fixů) a dny (`past_days` nebo datum UTC, jako `docs/PRIVACY.md`); z odpovědi vezme jednu celou hodinu UTC: u testu nejbližší začátku testu, jinak nejbližší prostředku tréninku. Hodiny do 7 dnů stáří bere z forecast API s `past_days` ([docs](https://open-meteo.com/en/docs)), starší z historického API `archive-api.open-meteo.com/v1/archive` se `start_date` = `end_date` ([docs](https://open-meteo.com/en/docs/historical-weather-api); ERA5 tam má zpoždění asi 5 dní). Proměnné `temperature_2m`, `relative_humidity_2m`, `apparent_temperature`, `timeformat=unixtime`. Bez připojení se dotaz zopakuje při dalším otevření aplikace, chyby s rostoucí pauzou nejvýš 5×. Po páté chybě řádek Počasí napíše „Počasí se nepodařilo zjistit.“ s tlačítkem Zkusit znovu (Z22, 4. 12. 2026). Nic z toho neodejde před souhlasem „Počasí a hledání hřiště“ (S1). Trénink, který dorazí během dotazu na jiný (hodinky pošlou dva naráz), se zeptá ve stejném kole; dřív čekal do dalšího otevření aplikace s textem „až bude iPhone online“, i když online byl (kontrola 2. 12. 2026). Je to hodnota meteorologického modelu pro okolí, ne měření na hřišti.
- **Ruční hodnota vždy vyhrává** (`SessionDetails.temperatureC` před `weather`); položka „Auto · 10 °C“ ve výběru teploty se k počasí vrátí. Starší záznamy bez počasí se čtou beze změny. Vypnutí: Nastavení → Data → „Fill in weather automatically“ (zapne ho Povolit v kroku „Počasí a hledání hřiště“, S1). Počasí se nesdílí do komunity.
- **Podmínky Open-Meteo:** zdarma jen pro nekomerční použití a pod 10 000 volání denně; data CC BY 4.0 s odkazem všude, kde se zobrazují ([terms](https://open-meteo.com/en/terms), [licence](https://open-meteo.com/en/licence)). Aplikace proto u hodnot píše „from Open-Meteo (weather data CC BY 4.0)“ s odkazy. Při placené distribuci (předplatné, reklamy) je potřeba placený plán Open-Meteo, nebo **WeatherKit**: placený Apple Developer Program, 500 000 volání měsíčně v ceně, povinná značka Apple Weather a právní odkaz ([get started](https://developer.apple.com/weatherkit/get-started/)). Přepnutí: capability WeatherKit u App ID, `SWIFT_ACTIVE_COMPILATION_CONDITIONS: FOOTBALLBUDDY_WEATHERKIT` v `project.yml` (zapne `WeatherKitProvider`, dnes nepřekládaný stub) a ověřit atribuci v `WeatherViews.swift`.

## 2. 30-15 Intermittent Fitness Test (VIFT)

| | |
|---|---|
| Protokol | 30 s člunkového běhu na 40 m (čáry 0, 20, 40 m, tolerance 3 m) a 15 s chůze; start 8 km/h, každý 45s stupeň +0,5 km/h. Konec: dobrovolně, nebo když hráč třikrát po sobě nedoběhne do 3m zóny. Na každou obrátku se počítá 0,7 s. |
| Výsledek | VIFT = rychlost posledního dokončeného stupně; slouží k nastavení rychlostí intervalového tréninku [R52]. S Yo-Yo IR1 koreluje r = 0,75, citlivost na trénink podobná [R53]. |
| Zdroj protokolu | Ověřeno v originále: Buchheit M. *The 30-15 Intermittent Fitness Test – two decades of learnings.* Sport Perform Sci Rep 2021;148(v1), https://martin-buchheit.net/wp-content/uploads/2021/11/SPSR148_Buchheit.pdf (plný text); dřívější popis podle footballscience.net odkazoval na Buchheit 2008 [R52]. *Jistota: vysoká.* |
| Spolehlivost | Systematický přehled 7 studií: ICC 0,80–0,99, CV 1,5–6,0 %, průměrná typická chyba (TE) 0,5 km/h, tedy 1 stupeň (Grgic J, Lazinica B, Pedisic Z. J Sport Health Sci 2021;10(4):413–418, https://doi.org/10.1016/j.jshs.2020.04.010). ICC 0,96 je z Buchheit 2011 (tab. 4 v Buchheit 2021). *Jistota: vysoká.* |

**Co dělá aplikace:** pípání (zvuk + haptika hodinek, každé v čase své čáry: časovač před pípnutím zkrátí svůj krok, `IFT3015.secondsToNextCue`) na start, na každou 20m čáru a na konec 30 s; 3 s před startem dalšího stupně upozornění. Časy čar počítáme z geometrie: od krajní čáry je čára k v čase k·20/v + ⌊(k−1)/2⌋·0,7 s, od prostřední čáry k·20/v + ⌊k/2⌋·0,7 s (první obrátka už po 20 m). Kde stupeň začíná, plyne z tempa: po 30 s jde hráč k čáře nejbližší místu, kam ho dovedla pípnutí, a odtud začíná další běh (Buchheit 2008; krok v aplikaci „jdi k nejbližší čáře“). Od prostřední čáry tak začínají stupně 2, 9, 11, 13, 20, 22 a 24 (`IFT3015.startsAtMiddle`). Do 2. 12. 2026 aplikace počítala každý stupeň od krajní čáry, takže v těchto stupních pípala každou druhou čáru o 0,7 s dřív (při 12 km/h asi o 2,3 m) a automatický konec bral špatný čas poslední čáry. **Je to naše rekonstrukce, ne oficiální zvuková stopa**; pro srovnání s jinými hráči nebo trenérskými tabulkami je referencí oficiální audio. Test je maximální, aplikace na to upozorní.

**VIFT jako hlavní ukazatel kapacity:** obrazovka kondičního testu začíná kartou „Běžecká kapacita (30-15 IFT)“ s posledním VIFT a jeho změnou proti předchozímu testu v celých stupních (`IFTTrend`), např. „O 1 stupeň výš než v předchozím testu o 6 týdnů dřív: o 0,5 km/h rychleji.“ Změnu čte po stupních (od 20. 12. 2026, rozhodnutí řádek 8 rešerše): 1 stupeň (0,5 km/h) je typická chyba testu, 2 stupně (1 km/h) pravděpodobná změna, 3 a více stupňů (1,5 km/h) jasná změna (`IFTGrade`; poznámka 06: Buchheit 2021, Thomas 2016 u poloprofesionálů). Názvy stupňů jsou naše, typickou chybu VIFT u amatérů jsem nenašel (algorithms/FITNESS.md 2.1 E). První test je seznamovací: změna proti němu se nehodnotí a karta to říká (hodnotí se od třetího testu). U poloprofesionálů je CV 2,5 %, nejmenší smysluplná změna 0,7 km/h a skutečná změna 1 km/h (Thomas C, Dos'Santos T, Jones PA, Comfort P. Int J Sports Physiol Perform 2016;11(2):172–175, https://doi.org/10.1123/ijspp.2015-0056, jen abstrakt); obecně se za skutečnou změnu na individuální úrovni považuje 1–1,5 km/h (Buchheit 2021). U amatérů dál chybí. Graf VIFT od dvou testů.

### 2.1 Trať, automatický konec a co zůstává ručně (story „chytřejší 30-15 IFT“)

Hráč se ptal, jestli jde test udělat celý z GPS: kužely rozmístit podle GPS a stupně vyhodnocovat automaticky.

| Otázka | Odpověď | Zdroj / jistota |
|---|---|---|
| Konec testu podle protokolu | Dobrovolné vyčerpání, **nebo** tři nestihnuté 3m zóny po sobě v okamžiku pípnutí. | Buchheit, *The 30-15 Intermittent Fitness Test: two decades of learnings*, SPSR #148 (2021), https://martin-buchheit.net/wp-content/uploads/2021/11/SPSR148_Buchheit.pdf; oficiální protokol https://www.30-15ift.com/pdf/protocolENG.pdf. *Vysoká.* |
| Vyměřit 40 m GPS hodinek | **Ne.** Sportovní hodinky měly jen 44–81 % vzdáleností do ±5 % (JMIR mHealth 2020, https://mhealth.jmir.org/2020/6/e17118/); 40 m ± 5 % = ± 2 m, poloha jednoho bodu se navíc plete o jednotky metrů. Rychlost stupně se počítá z délky trati, takže chyba trati = chyba VIFT. | *Vysoká* pro závěr; konkrétní chyba Apple Watch na krátké vzdálenosti neměřena. |
| Hlídat 3m zóny z GPS | **Ne.** GPS člunkový běh podhodnocuje: 5Hz jednotka −3,2 % vzdálenosti při člunku (PLOS ONE 2014, https://journals.plos.org/plosone/article?id=10.1371%2Fjournal.pone.0093693), 10Hz jednotka 3–9 % chyby rychlosti na 5–20m člunku (https://pubmed.ncbi.nlm.nih.gov/28031753/). Hodinky mají ~1 Hz a chybu polohy srovnatelnou se zónou samotnou. Studii Apple Watch na člunkovém běhu jsem nenašel. | *Střední* (odvozeno z jiných přístrojů). |
| Co jde automaticky | Poznat, že hráč **přestal běžet**. | Naše volba prahů, viz níže; *nevalidováno na reálném testu.* |

**Trať:** dlouhá čára pokutového území měří 7,32 + 2 × 16,5 = **40,32 m** (IFAB, Pravidla fotbalu, pravidlo 1: čáry 16,5 m od vnitřní strany tyčí, branka 7,32 m, https://downloads.theifab.com/downloads/laws-of-the-game-2025-26-double-pages?l=en; součet je náš výpočet). O 0,8 % víc než 40 m, VIFT se tím prakticky nemění. Prostřední kužel na úrovni penaltové značky (střed čáry). Bez hřiště plné velikosti: odměřit pásmem. Hodinky i telefon to ukazují s nákresem tří čar a 3m zón.

**Kontrola kuželů GPS (volitelná, jen varuje):** hráč stojí pár sekund u prvního kuželu a ťukne, dojde ke vzdálenému, chvíli počká a ťukne. Bere se medián fixů z posledních 5 s před ťuknutím (jen fixy s přesností ≤ 25 m). Nejistota = √(a² + b²) z hlášených přesností obou bodů. Verdikt: nejistota > 12 m → „GPS je tu příliš nepřesná“; < 30 m → „o dost kratší“; > 50 m → „o dost delší“; jinak „vypadá to dobře, rozhoduje čára nebo pásmo“. Trať GPS nikdy neurčuje. Prahy jsou naše volba (`IFTCourse`).

**Automatický konec (`IFTAutoEnd`):**

- Každou sekundu běžné fáze vzorek: kadence kroků ze zápěstí (`CMPedometer.currentCadence`, kroky/s), když je čerstvá (≤ 5 s), jinak rychlost z GPS za posledních 4 s.
- „Běží“ = kadence ≥ 2,3 kroku/s, bez kadence rychlost GPS ≥ 50 % rychlosti stupně. Běh při 8 km/h je zhruba 2,5–2,8 kroku/s, svižná chůze kolem 2,2 a níž (*odvozeno z běžných hodnot kadence, neověřeno na hodinkách*). Polovina rychlosti je velkorysá, protože GPS kolem každé obrátky ukazuje méně.
- Prvních 5 s každého běhu se nehodnotí (rozběh po chůzi), 15s chůze se nehodnotí vůbec.
- Konec, když hráč v aktuální běžné fázi neběží aspoň 8 s (obrátka trvá asi 1 s) a poslední vzorek není starší než 4 s; výpadek dat test nikdy neukončí.
- Okamžik zastavení = první „neběží“ po posledním „běží“, i když začal už v předchozím běhu (zastavení těsně před koncem stupně se potvrdí až v dalším běhu, ale počítá se k tomu prvnímu).
- Poslední dokončený stupeň: zastavil-li se hráč až po poslední čáře stupně (s tolerancí 3m zóny), stupeň se počítá; jinak ten předchozí. Hodinky se jedním ťuknutím zeptají „Test skončil na stupni N (v km/h)?“ s volbou Uložit / Změnit (kolečko Digital Crown) a do konce stupně i Ještě běžím (Z14). Bez odpovědi se po 5 min uloží předvyplněný stupeň.
- **Ručně zůstává:** tři nestihnuté 3m zóny po sobě (rozhodne hráč nebo spoluhráč) a tlačítko Ukončit test. Ukončit se ptá „Ukončit a uložit“ / „Zahodit“ (zahozený test nejde do Zdraví ani do telefonu; v odpočtu před startem se zahodí bez otázky). Workout ve Zdraví a délka tréninku končí v okamžiku zastavení, ne při zadání stupně IFT.

**Hrudní pás:** je-li připojený zapamatovaný pás (stejné spojení, jaké používá zápas; hodinky se ho při startu testu pokusí připojit), tep se bere z pásu a optický snímač se ignoruje, dokud pás dodává (do 3 s). Zdroj se uloží k testu (`heartRateSource`: pás, když z něj přišla většina vzorků). Trend v telefonu upozorní, když porovnávané testy měřil každý jiný snímač; starší testy bez uloženého zdroje se berou jako snímač hodinek, protože jiný tehdy nebyl.

**Double Tap (dvojité klepnutí ukazováčkem a palcem):** na potvrzovacích obrazovkách (konec testu, zadání stupně, otázka na poločas/konec zápasu, náročnost, obrazovka „Uloženo“) je hlavní tlačítko označené jako primární akce (`handGestureShortcut(.primaryAction)`, watchOS 11 a novější, jedna primární akce na scénu, tlačítko musí být na obrazovce): https://developer.apple.com/documentation/watchos-apps/enabling-double-tap/. Funguje na Apple Watch Series 9 a Ultra 2 a novějších (tamtéž). Nefunguje v režimu nízké spotřeby, se Sleep Focus, při spuštěné ruce / neaktivním displeji, se zamčenými hodinkami a se zapnutými funkcemi zpřístupnění ovládanými gesty ruky (AssistiveTouch aj.): https://support.apple.com/en-us/108413 a https://support.apple.com/en-am/guide/watch/apdabb7b275c/watchos. Proto jen na obrazovkách, na které se hráč dívá, nikdy jako vstup během běhu. Simulátor gesto nevyvolá, v CI ho nejde ověřit.

## 3. Srovnání s literaturou podle pozice

Zdroj: Miguel M, Oliveira R, Brito JP, Loureiro N, García-Rubio J, Ibáñez SJ. *External Match Load in Amateur Soccer: The Influence of Match Location and Championship Phase.* Healthcare 2022;10(4):594. https://doi.org/10.3390/healthcare10040594 (plný text PMC9030506).
Vzorek: 20 hráčů jednoho týmu portugalské regionální soutěže, 23 zápasů, 173 pozorování, GPS 10 Hz (PlayerTek); brankáři vyloučeni. Autoři sami uvádějí jako hlavní omezení jediný tým.

Tabulka 1 (celé zápasy, průměr ± SD):

| Pozice | Vzdálenost (m) | m/min |
|---|---|---|
| Střední obránce | 9443 ± 547 | 96,5 ± 5,2 |
| Krajní obránce | 10129 ± 704 | 103,8 ± 7,2 |
| Střední záložník | 11020 ± 720 | 112,7 ± 7,5 |
| Krajní záložník | 10003 ± 1004 | 101,9 ± 9,8 |
| Útočník | 10906 ± 844 | 110,9 ± 9,3 |

V aplikaci (sjednocení průměr ± 1 SD pro pozice z nastavení):

| Pozice v aplikaci | Vzdálenost (km) | m/min |
|---|---|---|
| Obránce (SO + KO) | 8,9–10,8 | 91–111 |
| Záložník (SZ + KZ) | 9,0–11,7 | 92–120 |
| Útočník | 10,1–11,8 | 102–120 |
| Brankář / neznámá pozice | nic se nezobrazí | nic se nezobrazí |

- Zobrazuje se jen m/min (zápas od 30 min, sezóna z průměru zápasů) jako věta „pro představu, ne hodnocení“ s citací; žádné pořadí ani skóre.
- **Vysokorychlostní běh a sprinty se záměrně nezobrazují:** studie měřila 10Hz vestou, hodinky 1Hz GPS, která krátké rychlé úseky podhodnocuje, takže by srovnání bylo zavádějící (odvozeno ze známé závislosti přesnosti GPS na vzorkovací frekvenci; přesná velikost chyby pro Apple Watch neověřena).
- Jiné úrovně soutěže (profesionálové, mládež, ženy) zatím chybí: datová struktura je na ně připravená, ale vhodnou otevřeně dostupnou studii jsem nedohledal. Normy VIFT pro amatéry v recenzované literatuře také nejsou, proto se k výsledkům testů srovnání neukazuje. Pro Yo-Yo hodnoty existují: sub-elitní hráči 1891 m (Schmitz B, Pfeifer C, Kreitz K, et al. Front Physiol 2018;9:870, https://www.frontiersin.org/articles/10.3389/fphys.2018.00870/full) a netrénovaní muži kolem 40 let IR1 674 m, IE1 1600 m, IE2 471 m (Póvoas S, Krustrup P, Castagna C. PLoS One 2023;18(3):e0282058, https://pmc.ncbi.nlm.nih.gov/articles/PMC9977042/). Hodnota pro amatéry z Rampinini a kol. 2010 se ověřit nepodařilo a nepoužívá se.

## 4. Otevřené otázky

- Jak přesně amatér udrží 10–12 km/h podle 1Hz GPS bez vyznačené dráhy (neověřeno na reálném běhu).
- Pás test využívá, pokud je připojený zapamatovaný pás (oddíl 2.1); páruje se pořád v záznamu zápasu.
- Ověřit prahy automatického konce 30-15 IFT (kadence 2,3 kroku/s, 8 s) na reálném testu a jak rychle `CMPedometer` během běhu posílá kadenci.
- Ověřit časování pípání 30-15 IFT proti oficiální zvukové stopě.
- Práh 4,5 % pochází z profesionálů a 10Hz/laboratorního prostředí; u amatérů s 1Hz GPS a optickým snímačem může být šum větší. Po pár měsících reálných dat ověřit, jak často padá „pravděpodobně“ a jestli se verdikty mezi testy nepřelévají sem a tam.
- Individuální rychlosti testu (např. 9/10/11 km/h pro méně trénované, FITNESS.md 2.1 C) zatím nejsou; trend počítá s pevnými 10/11/12 km/h.
- **Ke které čáře jde hráč po 30 s (30-15 IFT)?** Aplikace říká „k nejbližší“ a podle toho počítá pípání. Buchheit píše „chůzí vpřed k nejbližší čáře“; příklad v Human Kinetics posílá hráče vpřed ke krajní čáře, i když je prostřední blíž ([zdroj](https://humankinetics.me/2018/04/26/sport-specific-high-intensity-fitness-tests/)), a pak by se pípání lišilo v jiných stupních. **Vyřešeno (12/2026):** originál říká „The subjects walk in the forward direction to join the closest line (at the middle or at one end…)“ (Buchheit 2021, SPSR 148), takže „nejbližší“ je správně (rozhodnutí Z12). V pauze ukázat na hodinkách, ke které čáře jít, zůstává jako zlepšení.
- **Zdroj tepu testu (rozhodnuto 4. 12. 2026, Z13):** rozhoduje snímač, který pokryl víc času hodnocených úseků (submax: měřená minuta každého úseku a dva body zotavení; 30-15 IFT: od prvního stupně do konce posledního dokončeného běhu). Vzorek platí do dalšího, nejvýš 5 s. Bez vzorků v těchto úsecích rozhodne celý záznam, při shodě hodinky. Počítají to hodinky (`FitnessHeartRateSourceRule`); starší testy si nechávají uložený zdroj.
- **Automatický konec IFT nejde vrátit.** Když hodinky omylem usoudí, že hráč přestal běžet, pípání skončí a zbývá jen Uložit nebo Změnit. Doporučení: přidat tlačítko „Běžím dál“, které test vrátí, dokud trvá stupeň, ve kterém se zastavil. **Rozhodnuto 4. 12. 2026 (Z14), hotovo:** tlačítko „Ještě běžím“ na otázce po automatickém konci, dokud trvá stupeň, ve kterém hodinky test ukončily (běh i chůze po něm, `IFTAutoEnd.canResume`). Test pokračuje od aktuálního času, zmeškaná pípnutí se nepřehrají a kontrola zastavení začne znovu.
