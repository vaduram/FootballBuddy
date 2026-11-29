# Karta hráče: celkové hodnocení a šest čísel

Stav 29. 11. 2026. Kód: `Packages/AppCore/Sources/AppCore/PlayerRating.swift` (výpočet), `PlayerCardStrings.swift`
(texty v 6 jazycích), `iOSApp/PlayerCardViews.swift` (karta, editor, fotka). Testy: `PlayerRatingTests`.

Martin chtěl kartu „jak mají fotbalisti“, s vlastní fotkou. Karta je vlastní návrh (pruhy posekaného
trávníku, oblouk středového kruhu, barvy aplikace). Tvar, rámečky, barevné úrovně ani zkratky atributů
z EA Sports FC / FIFA Ultimate Team nepřebírá: to je jejich obchodní vzhled.

## Co karta ukazuje

| Číslo | Z čeho | Poznámka |
|---|---|---|
| Rychlost | nejvyšší rychlost v sezóně držená 2 s (km/h) | z GPS 1 Hz, krátké špičky vycházejí níž; jeden skok GPS ji nenastaví |
| Sprinty | sprinty na 90 minut (běh nad sprintovou zónou, výchozí 25,2 km/h, aspoň 2 s = dva po sobě jdoucí úseky) | |
| Rychlý běh | metry nad 19,8 km/h na 90 minut | stejné pásmo jako „fast m / 90“ |
| Starty | zrychlení ≥ 2 m/s² na 90 minut | práh aplikace, viz ACCELERATIONS.md |
| Výdrž | kilometry na 90 minut | |
| Pravidelnost | tréninky a zápasy za týden v posledních 6 týdnech | jediné číslo, které nezávisí na rychlosti |

Na 90 minut se počítá stejně jako na obrazovce Sezóna: ze zápasů, když mají dohromady aspoň 90 minut,
jinak ze všech záznamů. Vzdálenost, rychlý běh i sprinty se berou jen z odehraných úseků (bez poločasové
přestávky a pauz) a dělí se zaznamenanými odehranými minutami, ne minutami z deníku.

## Stupnice 1–99

Každé číslo se mapuje lineárně mezi pevnými body a mimo ně se ořízne na 1–99. Bod 72 je „běžný
amatérský zápas“, vysoké devadesátky jsou profesionální úroveň.

| Číslo | Body (hodnota → skóre) | Opora | Jistota |
|---|---|---|---|
| Rychlost | 18 → 20, 24 → 50, 28,5 → 72, 31 → 86, 33 → 94, 35 → 99 | amatéři ve špičce zápasu 29,1 ± 2,1 km/h [1], amatéři 28 vs. profesionálové 31 km/h [2], prvoligová sezónní špička 32,9 ± 1,4 km/h [3] | střední (studie měřily 10–20 Hz, hodinky 1 Hz) |
| Výdrž | 6 → 25, 8 → 50, 10,3 → 72, 11,5 → 85, 13 → 97 | amatéři 10 265 ± 963 m za zápas [4], profesionálové 9–14 km [5] | střední |
| Rychlý běh | 100 → 25, 350 → 50, 650 → 72, 900 → 85, 1300 → 97 | amatéři 503 ± 198 m (19,8–25,2 km/h) + 148 ± 111 m (> 25,2) ≈ 650 m [4]; profesionálové HSR 618–1 001 m + sprint 153–295 m [5] | nízká až střední (1 Hz podhodnocuje) |
| Sprinty | 1 → 25, 4 → 50, 9 → 72, 14 → 85, 22 → 97 | odvozeno: amatérský sprint 148 ± 111 m [4] při ~15 m na sprint ≈ 9–10 sprintů | nízká (počty sprintů studie neuvádějí) |
| Starty | 8 → 25, 18 → 50, 28 → 72, 38 → 85, 55 → 97 | vlastní data aplikace (ukázková data 17–20 za hodinu); publikované amatérské počty pro práh 2 m/s² při 1 Hz neexistují | nízká |
| Pravidelnost | 0 → 1, 0,5 → 25, 1 → 45, 2 → 70, 3 → 87, 4 → 97 | odvozeno z běžného amatérského týdne (2 tréninky + zápas, WEEK_PLANNING.md) | nízká (naše volba) |

Body na horním konci (85, 97) jsou odvozené: leží mezi amatérským průměrem + 1 SD a profesionálními
rozpětími. Žádná studie nedává stupnici 1–99, je to převod pro čitelnost.

## Celkové hodnocení

Vážený průměr známých čísel podle pozice (váhy dávají součet 1, chybějící čísla se vynechají a váhy se
přepočtou). Potřebuje aspoň 4 známá čísla.

| Pozice | Rychlost | Sprinty | Rychlý běh | Starty | Výdrž | Pravidelnost |
|---|---|---|---|---|---|---|
| Útočník | 0,25 | 0,20 | 0,15 | 0,15 | 0,05 | 0,20 |
| Záložník | 0,10 | 0,10 | 0,15 | 0,20 | 0,25 | 0,20 |
| Obránce | 0,20 | 0,15 | 0,15 | 0,15 | 0,15 | 0,20 |
| Bez pozice | stejně (1/6) | | | | | |
| Brankář | bez celkového hodnocení | | | | | |

Váhy jsou naše volba, opřená jen o to, jak se pozice liší v zápase: útočníci mají nejvíc sprintové
vzdálenosti, záložníci nejvíc celkové vzdálenosti, stopeři nejméně [4]. Pravidelnost má u všech pětinu,
aby karta odměňovala i docházku, ne jen rychlé nohy (stejná myšlenka jako u odznaků). Brankáři dostanou
šest čísel, ale ne celkové: hodinky měří běh, ne zákroky (stejné pravidlo jako ve srovnání v soutěži).

**Malý vzorek:** pod 90 minutami nejsou čísla na 90 minut vůbec (zobrazí se „—“), pod 270 minutami
(3 zápasy) je karta označená „Předběžné“. Rychlost potřebuje aspoň jeden záznam, pravidelnost aspoň jeden
záznam kdykoli (nový hráč nezačíná s jedničkou).

## Fotka

- PhotosPicker, fotka je volitelná, dá se změnit i odebrat.
- Pozadí se odstraní přes Vision `VNGenerateForegroundInstanceMaskRequest` (iOS 17.0+) a
  `VNInstanceMaskObservation.generateMaskedImage(ofInstances:from:croppedToInstancesExtent:)`, které vrací
  obrázek, kde je „vše průhledně černé kromě zadaných instancí“ [6, 7]. Když se nic nenajde (nebo model
  neběží, typicky v simulátoru), použije se celá fotka v rámečku s přechodem.
- Fotka se zmenší na 1 200 bodů delší strany a uloží do Application Support (`PlayerCard/photo.bin`,
  ochrana souboru `complete`). Je v záloze (sekce 10). Nikam se neposílá, není součástí sdílení s
  komunitou; na obrázku se objeví jen ve sdílecí kartě, kterou hráč pošle sám.
- Demo nemá fotku skutečného člověka: místo fotky je silueta `figure.soccer`.

## Zdroje

1. Absolute and relative sprint demands of high-level amateur soccer matches. J Aust Strength Cond 30(5). https://strengthandconditioning.org/jasc-30-5/3632-original-scientific-research-study-absolute-and-relative-sprint-demands-of-high-level-amateur-soccer-matches-what-are-we-preparing-for [souhrn]
2. Izzo R, et al. 2018. Data Comparison between Elite and Amateur Soccer Players by 20 Hz GPS Data Collection. https://www.researchgate.net/publication/324443025 [souhrn z vyhledávání, plný text nečten]
3. Silva H, et al. 2024. Analyzing soccer match sprint distances: A comparison of GPS-based absolute and relative thresholds. Biol Sport 41(3). https://www.ncbi.nlm.nih.gov/pmc/articles/PMC11167479/
4. Miguel M, et al. 2022. External Match Load in Amateur Soccer. Healthcare 10(4):594. https://doi.org/10.3390/healthcare10040594 (viz SPORTS_SCIENCE.md R68)
5. Gualtieri A, et al. 2023. High-speed running and sprinting in professional adult soccer. Front Sports Act Living 5:1116293. https://doi.org/10.3389/fspor.2023.1116293 (viz SPORTS_SCIENCE.md R67)
6. Apple: VNGenerateForegroundInstanceMaskRequest. https://developer.apple.com/documentation/vision/vngenerateforegroundinstancemaskrequest
7. Apple: generateMaskedImage(ofInstances:from:croppedToInstancesExtent:). https://developer.apple.com/documentation/vision/vninstancemaskobservation/generatemaskedimage(ofinstances:from:croppedtoinstancesextent:)

## Co není ověřené

- Kalibrace na skutečných hodinkách: 1 Hz GPS čísla rychlého běhu a sprintů snižuje, takže reální hráči
  mohou mít systematicky nižší skóre než by odpovídalo studiím. Po prvních reálných datech posunout body.
- Vyříznutí pozadí na reálném zařízení (v simulátoru model nemusí běžet).
