# Football Buddy Plus

Příprava na placenou verzi. **Teď se nic neprodává a všem je otevřené všechno.**

## Jak to zapnout

`PlusAccess.isSelling` v `Packages/AppCore/Sources/AppCore/Plus.swift` přepnout na `true` a test `nothingIsSoldYetAndEverythingIsOpen` upravit. Nic dalšího v kódu není potřeba.

Kdo měl appku před přepnutím (má za sebou úvodní nastavení), má Plus napořád. Pozná se to při prvním spuštění prodávané verze, uloží se to v nastavení (`plusEarly`) a cestuje to i ve vlastní záloze hráče.

## Co je v Plus

| Část | Bez Plus |
| --- | --- |
| Tréninkové plány | Rozjetý plán doběhne. Návrat po zranění nebo nemoci je zdarma. |
| Sezona a dlouhé trendy | Zátěž za 4 týdny, rekordy, odznaky, karta hráče, cíl sezony. |
| Připravenost podrobně | Číslo, věty, varování a první příčina. |
| Přehrání zápasu | Heatmapa a seznam sprintů. |
| Pokrok v posilovně | Cviky, zapisování, minulé tréninky. Váha se sama nezvýší, ale po pauze nebo nezvládnuté sérii se sníží. |
| Vlastní běhy | Rychlé cíle a už uložené běhy. |
| Testy v čase | První měření každého kamerového testu, výsledky a historie. Testy z hodinek jdou opakovat, chybí jen srovnání. |
| Dlouhé sestavy mobility | Krátké sestavy. |
| Jídlo podle výdeje | Pití, sůl, bílkoviny, obecné rady. |
| Vlastní obrazovka hodinek | Výchozí nebo dříve nastavená obrazovka. |
| Widgety Můj týden a Poslední výkon | Připravenost a Zápas. |

Nikdy se nezamyká: nahrávání, varování, deník bolesti, suplementy, vlastní data, záloha, export, mazání, připomínky.

## Kde je to v kódu

- `Plus.swift`, `PlusStrings.swift` (AppCore): seznam částí, pravidlo, texty.
- `iOSApp/Plus/`: App Store (`PlusStore`), obrazovka s nabídkou a zamčené karty (`PlusViews`).
- Obrazovky se ptají `model.allows(.season)`. Hodinky dostávají seznam zamčených částí v `WatchSettings.plusLocked`, widgety `PlayerWidgetData.locked`.
- Ukázkové obrazovky: `-demo -screen plus` je nabídka, `-screen plus-season` je obrazovka `season` bez Plus.

## Než se to zapne

1. Apple Developer Program a smlouva o placených aplikacích v App Store Connect.
2. Předplatné v App Store Connect: `com.martin.footballbuddy.plus.year` a `com.martin.footballbuddy.plus.month` v jedné skupině, u obou první měsíc zdarma. Ceny si appka bere odtud, v kódu nejsou.
3. Nákup, zrušení a obnovení vyzkoušet přes TestFlight. Zatím neběželo proti skutečnému App Storu.
4. Počasí: bezplatné Open-Meteo je jen pro nekomerční použití. Placený tarif, nebo WeatherKit.
5. Hřiště: veřejný Overpass nahradit vlastním nebo placeným serverem.
6. Zásady soukromí na veřejné adrese a odkaz na podmínky v popisu v App Storu.
7. Status obchodníka v EU: Apple zveřejní adresu, telefon a e-mail.
8. Daně a DPH s účetním.
