# Od schváleného účtu po první build v TestFlightu

Větev `feature/paid-account` jde na iPhone a do TestFlightu nahrát i bez sloučení. Slučuje se až s aktivním členstvím a po Martinově souhlasu: s WeatherKitem appku bezplatným účtem nejspíš nepodepíšeš (neověřeno).

## Co udělá Martin

1. **Členství.** [developer.apple.com/programs/enroll](https://developer.apple.com/programs/enroll/), jednotlivec, 99 USD ročně. Team ID (10 znaků, není tajné) je pak na [developer.apple.com/account](https://developer.apple.com/account) v Membership details.
2. **Identifikátor.** V repu je `app.footballbuddy.player`, bez jména. Po prvním nahraném buildu nejde změnit ([Apple](https://developer.apple.com/documentation/xcode/changing-the-bundle-identifier)). Jiný nastaví `bash scripts/set-bundle-id.sh app.neco.jineho`; stejně se postupuje, když Apple ohlásí, že je obsazený.
3. **App ID.** developer.apple.com/account → Identifiers → + → App IDs → App, identifikátor z kroku 2 (Explicit). Zapnout HealthKit, App Groups, WeatherKit (v záložce Capabilities i App Services) a iCloud s CloudKit; u iCloudu založit a vybrat kontejner `iCloud.app.footballbuddy.player`. Ostatní App ID (hodinky, widgety) by měl založit Xcode sám.
4. **Aplikace.** [appstoreconnect.apple.com](https://appstoreconnect.apple.com) → Apps → + → New App: iOS, název, jazyk, identifikátor z kroku 2, SKU `footballbuddy`. Texty jsou v `docs/store/APP_STORE.md`.
5. **Účet v Xcode.** Na Macu Xcode → Settings → Accounts → Apple ID s členstvím.
6. **Záloha.** Kvůli novému identifikátoru se appka nainstaluje vedle té dnešní a začne prázdná. V dnešní: Já → Zdraví a data → Zálohovat všechna data. V nové na úvodní obrazovce obnovit ze souboru. Starou smazat, až bude všechno vidět v nové. Trénink, který hodinky ještě nepřenesly, nejdřív přenést do staré.
7. **Zařízení.** Nový tým nemá žádné a archiv by skončil chybou „Your team has no devices from which to generate a provisioning profile“ ([fórum Applu](https://developer.apple.com/forums/thread/797981)). Připojit iPhone k Macu a jednou na něm appku spustit z Xcode:

   ```sh
   cd ~/FootballBuddy && git fetch && git switch feature/paid-account
   TEAM=ABCDE12345 bash scripts/mac-update.sh
   open FootballBuddy.xcodeproj
   ```

## Nahrání (Mac)

```sh
bash scripts/testflight.sh --team ABCDE12345
```

Příště už bez `--team`. Skript stáhne novou verzi, postaví, podepíše a nahraje build. Číslo buildu je datum a čas v UTC, takže se neopakuje. Potřebuje Xcode 26 nebo novější ([požadavky](https://developer.apple.com/news/upcoming-requirements/)).

- Build jde jen interním testerům. Pro externí testery a App Store je `--app-store`.
- `--app-store` nastaví `FOOTBALLBUDDY_APP_STORE=YES` (klíč `FootballBuddyStore` v Info.plist): appka se neptá serveru Overpass, nenabízí hledání hřiště ani složku pro data o kopech. Bez `--community` v ní není ani komunita.
- Před prvním nahráním s `--app-store` vybere Martin adresu podpory, zapíše ji do `AppLinks.support` v `iOSApp/AppLinks.swift` (`URL(string: "https://…")` nebo `"mailto:…"`, na jednom řádku) a commitne a pushne. Dokud tam je `nil`, skript nahrání odmítne (s `--check` ne).
- Když podpis přes SSH selže na zamčené klíčence: `security unlock-keychain ~/Library/Keychains/login.keychain-db`.
- `--community` zapne komunitu. Nejdřív kroky v `docs/COMMUNITY.md`, „Zapnutí krok za krokem“.
- `--check` udělá jen nepodepsaný archiv. V CI ho pustí `tests: archive`, a to jako verzi pro App Store s komunitou; `tests: store` tuhle verzi vyfotí.

## Interní test

1. App Store Connect → aplikace → TestFlight → Internal Testing → nová skupina → přidat sebe. Interních testerů může být 100 a musí být uživateli týmu ([Apple](https://developer.apple.com/help/app-store-connect/test-a-beta-version/add-internal-testers)). Kontrola Applu není potřeba, build platí 90 dní ([Apple](https://developer.apple.com/help/app-store-connect/test-a-beta-version/testflight-overview)).
2. Na iPhonu aplikace TestFlight → nainstalovat. Hodinky přes aplikaci Watch, když se nenainstalují samy.
3. Projít `docs/DEVICE_CHECKLIST.md` a navíc:
   - počasí se po tréninku s GPS doplní a pod ním je „ Weather“ s odkazem,
   - widgety na iPhonu i hodinkách ukazují data (nová App Group),
   - otevření souboru zálohy z aplikace Soubory,
   - Plus podle `docs/PLUS.md`, „Jak Plus vyzkoušet“.

Počasí se nedoplní, dokud není WeatherKit u App ID zapnutý. Trénink pak nabídne Zkusit znovu.

Kamarádi: buď jako uživatelé týmu, nebo externí skupina (až 10 000 lidí, první build projde kontrolou Applu). U externích platí GDPR úvaha v `docs/PRIVACY.md`.

## Co zůstává vypnuté

- **Záloha do iCloudu:** pravidla Applu nedovolují ukládat zdravotní data do iCloudu (`docs/ICLOUD.md`). Oprávnění iCloud v appce je jen pro databázi komunity.
- **Komunita:** posílá údaje hráčů, kteří souhlasí, ze zařízení. Zapíná ji Martin přes `--community` (`docs/COMMUNITY.md`).
- **Prodej Plus:** `docs/PLUS.md`.
