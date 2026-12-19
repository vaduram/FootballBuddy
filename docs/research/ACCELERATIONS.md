# Zrychlení a zpomalení (accelerations / decelerations)

Rešerše 28. 11. 2026 pro metriku v souhrnu tréninku. Stav: implementováno v `AppCore/Accelerations.swift`; definice změněna 29. 11. 2026 podle [algorithms/FITNESS.md](algorithms/FITNESS.md) 2.8 (oddíl „Definice od verze analýzy 2“). Název v aplikaci zůstává „Zrychlení“ (rozhodnutí produktového vlastníka; „nástupy“ by hráč nepoznal).

## Co dělají fotbalové GPS systémy

- **Práh:** nejčastěji se počítají úsilí s absolutním zrychlením **> 3 m/s²** (a zpomalení < −3 m/s²). Shoda ale není: používají se i 2,78 m/s², pásma 2–3 / > 3 m/s², 2–4 / > 4 m/s², > 4 m/s² pro téměř maximální úsilí, nebo individuální prahy (75–100 % osobního maxima). [Narrative review, Sports 2025](https://www.mdpi.com/2075-4663/13/1/18) · [QMU, open access](https://eresearch.qmu.ac.uk/server/api/core/bitstreams/00644679-ddb9-4f48-bd9a-eae2d5aa1307/content) · [Sports 14(9):391, 2026](https://doi.org/10.3390/sports14090391) · [NCT07451041](https://clinicaltrials.gov/study/NCT07451041) · [Sci Rep 2021 (pásma 0–1, 1–2, 2–3, > 3 m/s²)](https://www.nature.com/articles/s41598-021-97903-2)
- **Minimální trvání (dwell):** nejednotné. 1 s (Catapult, 10 Hz, QMU), 0,4 s (metodická práce o high-intensity efforts; ta ale žádnou hodnotu nedoporučuje: Varley a kol. 2017 testovali 0,1–0,9 s a píšou, že doporučení dát nelze), 0,1 s = jeden vzorek (WIMU PRO, Sci Rep 2021), u některých metrik žádné. Na trvání počty silně závisí, takže čísla mezi studiemi ani mezi systémy nejdou srovnávat. [Methodological considerations (ResearchGate)](https://www.researchgate.net/publication/312085256)
- **Vyhlazení:** pro GNSS zrychlení vyšel nejlépe Butterworth 4. řádu s nulovou fází a mezní frekvencí 2 Hz; silnější vyhlazení (1 Hz) zrychlení podhodnocuje. Výhrada: mezní frekvence 2 Hz platí pro 10Hz Dopplerovu rychlost; u 1Hz GPS z hodinek leží nad Nyquistovou mezí (0,5 Hz), takže ji převzít nejde. [Applied Sciences 2024](https://doi.org/10.3390/app142210573)
- **Počty:** elitní hráči mají v mediánech zhruba 11–18 zrychlení ≥ 3 m/s² na zápas podle pozice (tabulka ve zdroji je zčásti nečitelná, nízká jistota). V pásmu 2–3 m/s² jich je výrazně víc. Pro amatéry jsem čistá čísla nenašel. Akademie (Česko, U17–B tým): v pásmech 2–3 a 3–4 m/s² převažují zrychlení, nad 4 m/s² zpomalení. [Springer 2025](https://link.springer.com/article/10.1007/s11332-025-01426-6)

## Spolehlivost z 1 Hz GPS (hodinky, telefon)

- 1Hz GPS je použitelná pro celkovou vzdálenost, ale **nepřesná pro vysokou intenzitu a rychlé změny rychlosti**, hlavně na nepřímé dráze. [Coutts & Duffield 2010](https://www.sciencedirect.com/science/article/abs/pii/S1440244008001953)
- I u 10–15Hz GPS klesá validita rychlosti s rostoucím zrychlením a změny směru jsou zvlášť slabé. [LPM a 15Hz GPS proti laseru](https://www.ncbi.nlm.nih.gov/pmc/articles/PMC8064559/) Disertace z La Trobe University („Measuring Acceleration in Team Sports with Wearable Sensors“, odkaz jen dočasný) uvádí, že validita 1 a 5Hz zařízení trpí při rychlých změnách rychlosti a zpomalení se měří hůř než zrychlení.
- Studie hodinek (Polar M400) a aplikace v iPhonu měřily jen vzdálenost a rychlost, ne zrychlení. **Validaci zrychlení z chytrých hodinek v týmových sportech jsem nenašel.** [Polar M400](https://www.ncbi.nlm.nih.gov/pmc/articles/PMC10616346/) · [iPhone app, J Sports Sci 2015](https://doi.org/10.1080/02640414.2014.994659)

## Definice od verze analýzy 2 (29. 11. 2026)

1 fix za sekundu má Nyquistovu mez 0,5 Hz: zrychlení v m/s² se z něj změřit nedá, ale **přírůstek rychlosti během pár sekund ano**. Zrychlení je proto definované přírůstkem rychlosti (algorithms/FITNESS.md 2.8; prahy jsou naše volba, *jistota nízká*):

| Volba | Hodnota | Důvod |
|---|---|---|
| Začátek | rychlost pod **50 % osobní maximální rychlosti** (MSS) | Úsilí začíná z pomalého pohybu; osobní práh, aby se pomalý i rychlý hráč měřil vůči sobě. MSS = osobní nejvyšší rychlost (`AnalysisContext.personalTopSpeedKmh`), dokud ji hráč nemá, 27 km/h. |
| Přírůstek | aspoň **2,5 m/s (9 km/h) během ≤ 3 s** | Změna, kterou 1Hz GPS rozliší. Odpovídá průměrně ≥ 0,83 m/s²; rychlost zrychlení se už nehodnotí. |
| Cíl | aspoň **60 % MSS** | Úsilí musí skončit v rychlém běhu, ne jen ve svižném klusu. |
| Vydrží | i další sekundu je rychlost ≥ 60 % MSS | Šum, který jde nahoru a hned dolů, se nepočítá. |
| Vyhlazení | klouzavý medián přes **3 s** (dřív 5 s) | Krátká skutečná úsilí přežijí; fix uskočený dopředu nebo dozadu dá jeden rychlý úsek a ten medián ze tří odstraní. Fix uskočený stranou (tam a zpět) dá dva rychlé úseky, ty by medián nechal: takový fix vyřadí už `MovementAnalyzer.withoutSpikes` (od verze analýzy 7). |
| Přesnost | fixy s hlášenou přesností **> 10 m** se vynechají (řetěz se přeruší) | Nahrazuje silnější vyhlazení. |
| Okraje | první a poslední sekunda každého souvislého řetězu se nehodnotí; mezera v GPS řetěz přeruší | Medián tam nemá celé okno; změna během výpadku se nezapočítá. |
| Rozsah úsilí | od začátku do konce celého nárůstu rychlosti | `fromSpeed`/`toSpeed` dávají smysl. |
| Zpomalení | zrcadlově (z ≥ 60 % MSS o ≥ 2,5 m/s během 3 s pod 50 % MSS), **jen v datech** | 1Hz GPS měří zpomalení ještě hůř než zrychlení; souhrn je neukazuje, `SessionSummary.decelerations` zůstává. |

Ukázková data dávají 9–26 zrychlení na trénink či zápas (dřív 19–31).

**Srovnání jen s vlastní historií:** souhrn ukazuje „Tvůj obvyklý počet v zápasech / na tréninku“ = medián posledních až 10 jednotek stejného druhu spočítaných stejnou definicí, nejdřív od 5 jednotek (`AccelerationHistory`). Souhrny z dřívější verze analýzy se po aktualizaci jednou přepočítají (na pozadí, `SessionReindex`), takže se staré a nové počty nemíchají.

**Dopad jinde:** sezónní statistika na 90 min, karta hráče (atribut „Starty“, kotvy beze změny) a komunitní srovnání počítají stejnou novou definicí. Kotvy karty byly nastavené na starou definici; ukázková data teď dávají zhruba 20–26 zrychlení na zápas, tedy podobný rozsah.

### Původní volba (do verze analýzy 1)

Práh 2 m/s² na jednosekundové změně, 5s medián, nová rychlost nespadne o víc než polovinu zisku. Nahrazeno, protože 1Hz poloha zrychlení v m/s² neměří.

## Co aplikace nesmí tvrdit

- Že čísla odpovídají GPS vestám (Catapult, STATSports apod.) nebo profesionálním statistikám. Jiný práh, frekvence i vyhlazení.
- Že jde o validovanou metriku: pro 1Hz hodinky validace chybí.
- Že víc zrychlení = lepší výkon nebo vyšší riziko zranění.
- Text v aplikaci: generuje se z `SpeedChangeRule` (`MetricStrings.accelerationRule`), čísla se nepíšou ručně; dnes: „Speed-ups of 9 km/h or more within 3 s, to at least 60 % of your top speed. Counted from watch GPS once a second, so compare only with your own sessions: football GPS vests count differently.“

## Jistota

- Vysoká: práh 3 m/s² je nejčastější u 10Hz systémů; 1Hz GPS je slabá pro rychlé změny rychlosti.
- „Stejná definice“ znamená i stejnou MSS: začátek a cíl zrychlení jsou podíly MSS, proto `AccelerationHistory.usual` bere jen souhrny spočítané s MSS do 1 km/h od porovnávaného (bez vlastní MSS se bere 27 km/h); jinak vrátí `nil`, dokud nepřijde přepočet (volba aplikace, nikoli převzatý standard).
- Nízká: naše definice (9 km/h během 3 s, 50 % / 60 % MSS) je poctivější pojmenování toho, co 1Hz GPS zachytí, ne převzatý ani validovaný standard. Počty závisí na vyhlazení a prazích, proto je definice verzovaná (`SessionSummary.analysisVersion`).
- Nízká: počty u amatérů a srovnatelnost s jakýmkoli publikovaným číslem.
