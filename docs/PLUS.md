# Football Buddy Plus

Příprava na placenou verzi. **Teď se nic neprodává a všem je otevřené všechno.**

## Jak to zapnout

`PlusAccess.isSelling` v `Packages/AppCore/Sources/AppCore/Plus.swift` přepnout na `true` a test `nothingIsSoldYetAndEverythingIsOpen` upravit. Nic dalšího v kódu není potřeba.

Kdo měl appku před přepnutím (má za sebou úvodní nastavení), má Plus napořád. Pozná se to při prvním spuštění prodávané verze, uloží se to v nastavení (`plusEarly`) a cestuje to i ve vlastní záloze hráče.

## Co je v Plus

| Část | Bez Plus |
| --- | --- |
| Tréninkové plány | Rozjetý plán doběhne. Návrat po zranění nebo nemoci je zdarma. |
| Sezóna a dlouhé trendy | Zátěž za 4 týdny, rekordy, odznaky, karta hráče, cíl sezóny. |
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

## Jak Plus vyzkoušet, než se prodává

Build z `scripts/testflight.sh --plus-test` má v záložce Já řádek Football Buddy Plus s přepínačem „Test build: app without Plus“. Zapnutý zamkne části Plus a otevře obchod, i když máš Plus napořád. Vypnutý vrátí všechno. Ostatní testeři nic nepoznají, dokud ho sami nezapnou. Build s `--app-store` přepínač nemá.

Nákup v TestFlightu běží v testovacím prostředí Applu a předplatné se obnovuje každý den, nejvýš 6× za týden ([Apple](https://developer.apple.com/help/app-store-connect/test-a-beta-version/testing-subscriptions-and-in-app-purchases-in-testflight/)). Aby obchod ukázal ceny, musí v App Store Connect existovat obě předplatná (bod 2 níže).

## Slevové kódy

Odkaz „Zadat kód“ na obrazovce Plus otevře okno Applu. Kód, slevu i počet použití hlídá Apple. Vlastní kódy, které by odemykaly části appky, pravidla nedovolují ([3.1.1](https://developer.apple.com/app-store/review/guidelines/#in-app-purchase)). Kdo má Plus napořád, odkaz nevidí.

Kódy se spravují v App Store Connect ([návod Applu](https://developer.apple.com/help/app-store-connect/manage-subscriptions/set-up-subscription-offer-codes)): aplikace → Subscriptions → předplatné → View all Subscription Pricing → Offer Codes.

- **Nabídka** říká slevu, délku a kdo ji smí použít (noví, současní, bývalí předplatitelé). Hotová nabídka nejde upravit, jen vypnout a založit znovu.
- **Vlastní kód** (třeba `KAMARADI`) má volitelný konec platnosti a nejvyšší počet použití. Jeden člověk uplatní nabídku jednou.
- **Jednorázové kódy** se dělají po dávkách od 500 kusů a platí nejvýš půl roku.
- **Vypnutí** kódu platí hned. Kdo ho už uplatnil, o slevu nepřijde.

Každé předplatné (rok, měsíc) má vlastní nabídky.

## Než se to zapne

1. Apple Developer Program a smlouva o placených aplikacích v App Store Connect.
2. Předplatné v App Store Connect: `app.footballbuddy.player.plus.year` a `app.footballbuddy.player.plus.month` v jedné skupině, u obou první měsíc zdarma. Ceny si appka bere odtud, v kódu nejsou. Texty jsou v `docs/store/APP_STORE.md`.
3. Nákup, zrušení a obnovení vyzkoušet přes TestFlight (níže). Zatím neběželo proti skutečnému App Storu.
4. Hřiště: veřejný Overpass není pro komerční aplikace. Nahradit vlastním nebo placeným serverem (`OverpassPitchQuery.endpoint`), nebo hledání vypnout a nechat ruční hřiště.
5. Zásady soukromí: `docs/store/PRIVACY_POLICY.md` je veřejná jen dokud je veřejné repo. Před přepnutím na soukromé ji dát jinam a změnit odkaz v `PlusViews.swift`.
6. Odkaz na podmínky v popisu v App Storu (je v `docs/store/APP_STORE.md`).
7. Status obchodníka v EU: Apple zveřejní adresu, telefon a e-mail.
8. Daně a DPH s účetním.
