# UI testy

Testy, které aplikaci v simulátoru samy proklikají: ťukají, píší, zavřou ji, znovu otevřou a kontrolují, co je na obrazovce.

## Spuštění na Macu

```
cd ~/FootballBuddy
bash scripts/mac-update.sh
bash scripts/ui-tests.sh
```

- `bash scripts/ui-tests.sh iphone` nebo `watch` pustí jen jednu aplikaci, `bash scripts/ui-tests.sh iphone CheckInTests` jen jednu třídu.
- Okno simulátoru se otevře samo a je v něm vidět, jak testy klikají. Neklikej do něj, test by spadl. Než se objeví první test, aplikace se překládá, napoprvé i několik minut.
- Běží jen v simulátoru. Aplikace a data ve skutečném iPhonu a hodinkách se nedotknou.
- Výsledek je `ui-test-results/report/report.md` se snímky; `ui-test-results/FootballBuddy-ui-tests.zip` je totéž k předání.
- V Xcode jdou testy pustit i přes schémata `iOSAppUITests` a `WatchAppUITests` (Cmd+U).

## Spuštění na GitHubu

```
TESTS=ui-iphone bash scripts/ci.sh run <větev> none
TESTS=ui-watch UI_ONLY="WatchScreensTests" bash scripts/ci.sh run <větev> none
bash scripts/ci.sh shots <run> <složka> ui-tests
```

## Jak jsou postavené

- `UITests/iPhone`, `UITests/Watch`, společný základ `UITests/Support/AppTestCase.swift`. Cíle jsou v `project.yml`.
- `launchDemo("today")` otevře ukázková data (`-demo -screen today`). Nic se neukládá na disk.
- `launchEmpty()` otevře prázdnou aplikaci na vlastním úložišti testů (`UITestRun` v aplikaci), `relaunch()` ji zavře a otevře znovu. Tím se ověřuje, že zadané údaje zůstanou.
- V obou režimech aplikace nesahá na Zdraví, oznámení, síť ani na spojení s hodinkami.
- Prvky se hledají podle anglického textu. Kde text nestačí (stejný dvakrát, jen obrázek), dostane prvek `accessibilityIdentifier`.
- Seznam ukázkových obrazovek je v `UITests/DemoScreens-iPhone.txt` a `DemoScreens-Watch.txt`; čte ho i `ci-apple.yml`. Nová obrazovka patří tam.

## Co simulátor neověří

Přenos mezi hodinkami a iPhonem, GPS, tep, pohyb a kopy, kameru, Zdraví, Bluetooth pás, sdílenou složku iCloud, probuzení aplikace na pozadí, vibrace a výdrž baterie. To zůstává v `docs/DEVICE_CHECKLIST.md`.
