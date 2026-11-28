# Zrychlení a zpomalení (accelerations / decelerations)

Rešerše 28. 11. 2026 pro metriku v souhrnu tréninku. Stav: implementováno v `AppCore/Accelerations.swift`.

## Co dělají fotbalové GPS systémy

- **Práh:** nejčastěji se počítají úsilí s absolutním zrychlením **> 3 m/s²** (a zpomalení < −3 m/s²). Shoda ale není: používají se i 2,78 m/s², pásma 2–3 / > 3 m/s², 2–4 / > 4 m/s², > 4 m/s² pro téměř maximální úsilí, nebo individuální prahy (75–100 % osobního maxima). [Narrative review, Sports 2025](https://www.mdpi.com/2075-4663/13/1/18) · [QMU, open access](https://eresearch.qmu.ac.uk/server/api/core/bitstreams/00644679-ddb9-4f48-bd9a-eae2d5aa1307/content) · [Sports 14(9):391, 2026](https://doi.org/10.3390/sports14090391) · [NCT07451041](https://clinicaltrials.gov/study/NCT07451041) · [Sci Rep 2021 (pásma 0–1, 1–2, 2–3, > 3 m/s²)](https://www.nature.com/articles/s41598-021-97903-2)
- **Minimální trvání (dwell):** nejednotné. 1 s (Catapult, 10 Hz, QMU), 0,4 s (metodická práce o high-intensity efforts), 0,1 s = jeden vzorek (WIMU PRO, Sci Rep 2021), u některých metrik žádné. Na trvání počty silně závisí, takže čísla mezi studiemi ani mezi systémy nejdou srovnávat. [Methodological considerations (ResearchGate)](https://www.researchgate.net/publication/312085256)
- **Vyhlazení:** pro GNSS zrychlení vyšel nejlépe Butterworth 4. řádu s nulovou fází a mezní frekvencí 2 Hz; silnější vyhlazení (1 Hz) zrychlení podhodnocuje. [Applied Sciences 2024](https://doi.org/10.3390/app142210573)
- **Počty:** elitní hráči mají v mediánech zhruba 11–18 zrychlení ≥ 3 m/s² na zápas podle pozice (tabulka ve zdroji je zčásti nečitelná, nízká jistota). V pásmu 2–3 m/s² jich je výrazně víc. Pro amatéry jsem čistá čísla nenašel. Akademie (Česko, U17–B tým): v pásmech 2–3 a 3–4 m/s² převažují zrychlení, nad 4 m/s² zpomalení. [Springer 2025](https://link.springer.com/article/10.1007/s11332-025-01426-6)

## Spolehlivost z 1 Hz GPS (hodinky, telefon)

- 1Hz GPS je použitelná pro celkovou vzdálenost, ale **nepřesná pro vysokou intenzitu a rychlé změny rychlosti**, hlavně na nepřímé dráze. [Coutts & Duffield 2010](https://www.sciencedirect.com/science/article/abs/pii/S1440244008001953)
- I u 10–15Hz GPS klesá validita rychlosti s rostoucím zrychlením a změny směru jsou zvlášť slabé. [LPM a 15Hz GPS proti laseru](https://www.ncbi.nlm.nih.gov/pmc/articles/PMC8064559/) Disertace z La Trobe University („Measuring Acceleration in Team Sports with Wearable Sensors“, odkaz jen dočasný) uvádí, že validita 1 a 5Hz zařízení trpí při rychlých změnách rychlosti a zpomalení se měří hůř než zrychlení.
- Studie hodinek (Polar M400) a aplikace v iPhonu měřily jen vzdálenost a rychlost, ne zrychlení. **Validaci zrychlení z chytrých hodinek v týmových sportech jsem nenašel.** [Polar M400](https://www.ncbi.nlm.nih.gov/pmc/articles/PMC10616346/) · [iPhone app, J Sports Sci 2015](https://doi.org/10.1080/02640414.2014.994659)

## Co jsme zvolili (a proč)

| Volba | Hodnota | Důvod |
|---|---|---|
| Práh | **2 m/s²** (zrychlení i zpomalení) | 1Hz poloha dává průměrnou rychlost za každou sekundu; krátké špičky nad 3 m/s² se tím zprůměrují a 3 m/s² by u hodinek skoro nikdy nepadlo. 2 m/s² je spodní hranice pásem 2–3 / 2–4 m/s², která studie běžně uvádějí. |
| Vyhlazení | klouzavý medián přes 5 s | Jedna uskočená poloha pokazí dva sousední úseky (tam a zpátky); medián z pěti je odstraní, hranu skutečné změny rychlosti zachová. Butterworth 2 Hz z literatury při 1 Hz vzorkování nejde (Nyquist 0,5 Hz). |
| Trvání | aspoň jedna sekunda změny ≥ 2 m/s² a nová rychlost vydrží další sekundu (nespadne o víc než polovinu zisku) | Odpovídá 1s dwell z Catapultu; kontrola „vydrží“ odfiltruje šum, který jde nahoru a hned dolů. |
| Okraje | prvních a posledních 5 s každého souvislého úseku GPS se nepočítá; mezera > 10 s úsek přeruší | Na okrajích nemá medián celé okno. Změna rychlosti během výpadku GPS se nezapočítá. |
| Rozsah úsilí | od začátku do konce celého nárůstu (poklesu) rychlosti | `fromSpeed`/`toSpeed` pak dávají smysl (např. 2 → 7 m/s). |

Ukázková data dávají 19–31 zrychlení na trénink či zápas (zhruba 17–20 za hodinu).

## Co aplikace nesmí tvrdit

- Že čísla odpovídají GPS vestám (Catapult, STATSports apod.) nebo profesionálním statistikám. Jiný práh, frekvence i vyhlazení.
- Že jde o validovanou metriku: pro 1Hz hodinky validace chybí.
- Že víc zrychlení = lepší výkon nebo vyšší riziko zranění.
- Text v aplikaci: „Counted from watch GPS once a second. Compare your own sessions; football GPS vests count differently.“

## Jistota

- Vysoká: práh 3 m/s² je nejčastější u 10Hz systémů; 1Hz GPS je slabá pro rychlé změny rychlosti.
- Střední: náš práh 2 m/s² a pravidla jsou rozumná adaptace, ne převzatý standard.
- Nízká: počty u amatérů a srovnatelnost s jakýmkoli publikovaným číslem.
