# CLAUDE.md – Football Buddy (iOS + watchOS z Windows, zatím bez Macu)

## Aplikace

**Football Buddy** je osobní tracker tréninků a zápasů pro fotbalisty. Zapne se na Apple Watch, hodinky nahrávají samy (telefon zůstává v šatně) a po návratu se data synchronizují do iPhonu, kde se vyhodnotí. Je pro Martina a výhledově pro další fotbalisty, takže musí běžet na co nejvíce modelech hodinek.

- **Bundle ID:** `app.footballbuddy.player`, hodinky `app.footballbuddy.player.watchkitapp`
- **Podporovaná zařízení:** iOS 17+, watchOS 10+ (Apple Watch Series 4 a novější, SE, Ultra). Series 3 končí na watchOS 8, a aktuální Xcode ji už neumí, proto ji nepodporujeme.
- **Funkce podle hardwaru:** každé hodinky dostanou maximum, které zvládnou. Hodinkové aplikace zjistí schopnosti za běhu (`HardwareProbe`) a `DeviceCapabilities` v AppCore z nich odvodí dostupné funkce.
- **watchOS:** start, pauza, poločas a konec; živě tep, čas a vzdálenost; záznam přes `HKWorkoutSession` (typ soccer, venku) s GPS trasou. Na Series 8+ a Ultra navíc experimentální záznam pohybu pro detekci kopů: kód bere jen akcelerometr (`accelerometerUpdates` z `CMBatchedSensorManager`, 800 Hz), device motion ani gyroskop se zatím neukládají. Rešerše (prosinec 2026, téma 17) pro zápěstí doporučuje 100–200 Hz device motion s gyroskopem; v kódu to zatím není.
- **iOS:** souhrn, tepové a rychlostní zóny, sprinty, heatmapa, poločasy, srovnání tréninku a zápasu, trendy.
- **Data:** HealthKit (workout se do telefonu dostane sám) a WatchConnectivity pro vlastní data (poločasy, značky, pohybová data). Backend zatím žádný.
- **Co nejde:** teplota těla během hry (Series 8+ měří jen v noci), měření SpO₂, HRV nebo dechu na vyžádání (jen čteme, co změřil systém). Okolní teplotu bereme z počasí podle GPS.
- **Jazyk UI:** základ angličtina, čeština přibude jako lokalizace.
- **Repo:** veřejné na GitHubu, dokud není Mac (macOS minuty v CI jsou pro veřejné repo zdarma). Po příchodu Macu (cca 17.–18. 12. 2026) se přepne na soukromé. Proto: žádná tajemství v repu (klíče, certifikáty, tokeny patří do GitHub Secrets) a žádný soubor LICENSE.
- **Použití:** tréninky a přátelské zápasy. V mistrovských zápasech hodinky nejspíš neprojdou: IFAB Law 4 zakazuje hráčům elektronická zařízení mimo EPTS povolený soutěží, FAČR (Soutěžní řád §47) nechává přípustnost výstroje na rozhodčím, DFB (Regel 4) elektroniku výslovně zakazuje. Chytré hodinky jsou elektronika, výklad je ale střední jistoty (rešerše, témata 18, 22, 30).

## Prostředí a omezení

- Vývoj probíhá na Windows. Mac zatím není, Xcode ani simulátor lokálně neexistují.
- Lokálně je Swift 6.4.2 pro Windows (`swift build`, `swift test`), ale bez iOS SDK: žádné SwiftUI, UIKit, WatchKit, Combine, HealthKit, CoreMotion ani os.log.
- Náhradní Mac je GitHub Actions runner `macos-26` s Xcode 26.6 (watchOS SDK 26.5). Xcode 27 na runnerech zatím není.
- `gh` není k dispozici. CI se ovládá přes `scripts/ci.sh` (GitHub REST API s tokenem z git credentials).
- Později přibude Mac (viz „Přechod na Mac“). Struktura repa musí fungovat beze změn i tam.

## Struktura repa

```
project.yml                     # XcodeGen definice; .xcodeproj, Info.plist a .entitlements se generují a NEcommitují
Packages/AppCore/               # sdílená logika – platformně nezávislá
  Package.swift
  Sources/AppCore/
  Tests/AppCoreTests/           # Swift Testing
iOSApp/                         # SwiftUI iOS aplikace (tenká vrstva nad AppCore)
WatchApp/                       # SwiftUI watchOS aplikace (single-target, vložená do iOS aplikace)
Shared/                         # SwiftUI kód pro obě aplikace (barvy z designu)
docs/research/                  # rešerše sportovní vědy pro budoucí funkce (únava, připravenost, spánek)
scripts/sim-screenshot.sh       # spuštění v simulátoru + screenshot
scripts/ci.sh                   # spuštění CI, čekání, logy a screenshoty bez gh
scripts/testflight.sh           # na Macu: podepsat a nahrát do TestFlightu (docs/TESTFLIGHT.md)
scripts/set-bundle-id.sh        # jiný identifikátor aplikace, jen před prvním nahráním
tools/ValidationReport/          # samostatný nástroj pro Windows: čte zálohu a píše CSV a report ověřovacího dne (docs/VALIDATION_DAY.md); mimo aplikaci a CI
.github/workflows/ci-core.yml   # Linux: swift test na AppCore (levné)
.github/workflows/ci-apple.yml  # macOS: build + simulátor + screenshoty (drahé)
```

## Pravidla architektury

- Veškerá logika patří do AppCore: modely, parsování, síť, stav, výpočty a view modely bez závislosti na UI. AppCore nesmí importovat SwiftUI, UIKit, WatchKit, Combine ani nic Apple-only.
- Kód v AppCore musí jít přeložit na Windows i na Linuxu:
  - místo Combine používej async/await a AsyncStream,
  - síť: `#if canImport(FoundationNetworking) import FoundationNetworking #endif`,
  - logování přes protokol `Logger` z AppCore, ne os.log.
- iOS a watchOS targety obsahují jen views a napojení na Apple API (HealthKit, CoreMotion, WatchConnectivity). Čím tenčí, tím méně drahých iterací v CI.
- Komunikaci iPhone ↔ hodinky (WatchConnectivity) obal protokolem definovaným v AppCore, aby šla logika testovat s fake implementací.
- Pohybová a GPS data se ukládají tak, aby šla přenést do AppCore testů (nahrávky ze hřiště jako testovací data).
- Tok dat: hodinky `SessionRecorder` → `SessionRecord` → `SessionCodec` (JSON) → `WCSession.transferFile` → iPhone `SessionLibrary` (soubor na záznam + `index.json` se `SessionSummary`). Analýza (`SessionAnalysis`) se počítá z `SessionRecord` + `AppSettings` a dá se kdykoli přepočítat (`reindex`).
- Přenos z hodinek je binární `CompactSessionCodec` (delta + varint, ~7 B na GPS fix, 90 min ≈ 38 KB); telefon ukládá JSON. `SessionCodec.decode` čte obojí.
- Záloha na hodinkách: `SessionJournal` (append-only log událostí, zápis každých 10 s a hned při přechodu nebo značce). Po pádu se recorder obnoví přehráním logu a `recoverActiveWorkoutSession`. Log se maže, až když je hotový trénink předaný WatchConnectivity.
- Připravenost a doporučení dne (`Readiness.swift`, `DayPlanner.swift`) vycházejí z `docs/research/SPORTS_SCIENCE.md`. Prahy, které výzkum nedává, jsou v kódu označené jako výchozí hodnoty aplikace. Aplikace nikdy netvrdí nic o riziku zranění.
- Učení osobních hodnot: `PlayerProfile` z robustních hodnot (tep držený 5 vzorků, rychlost držená 2 segmenty), experimentální `FitnessAnalyzer` (tep při 8 km/h).
- Hrudní pásy: `HeartRateMeasurement` (BLE 0x2A37) a `HeartRateVariability` (RMSSD z RR) jsou v AppCore; napojení na CoreBluetooth zatím chybí.
- Aplikační targety jsou ve Swift 5 módu (delegáti HealthKit, CoreLocation a WatchConnectivity); AppCore je ve Swift 6.
- Ukázkový režim: argumenty `-demo -screen <název>` naplní aplikace ukázkovými daty a otevřou danou obrazovku. Používá ho CI pro screenshoty (seznam obrazovek je v `ci-apple.yml`) a hodí se v simulátoru.
- Design (všechny obrazovky, proklikávací): https://claude.ai/code/artifact/bc9b25c4-5a70-43ce-aadf-4287da671c24

## Pracovní smyčka

### A) Logika (lokálně, zdarma, rychle)

```
swift build --package-path Packages/AppCore
swift test --package-path Packages/AppCore
```

Každou změnu logiky nejdřív ověř tady. Pro novou logiku nejdřív napiš test.

Swift 6.4.2 pro Windows padá na porovnání `Optional` s literálem uvnitř `#expect` (chyba kompilátoru); porovnávej s pojmenovanou proměnnou. Mutující volání nedávej dovnitř `#expect`/`#require`.

### B) UI (v CI, drahé, pomalé)

1. Dávkuj změny UI. Nespouštěj macOS CI kvůli každé drobnosti.
2. Než CI spustíš, řekni Martinovi, co se v tom běhu ověřuje.
3. Pushni a spusť: `scripts/ci.sh run <branch>` vypíše id běhu, `scripts/ci.sh wait <id>` počká na výsledek (pusť na pozadí). Výchozí běh dělá 8 klíčových screenshotů; `scripts/ci.sh run <branch> ios` nebo `watch` udělá všechny obrazovky jedné aplikace, `all` obě. Testy AppCore pouští jen ci-core (Linux, při každé změně v `Packages/`); na macOS runneru trvaly 4,5–7,5 min a sady screenshotů se pak nevešly do 20 min. Runnery se rychlostí liší až 1,5×; studený start simulátoru a první spuštění aplikace zaberou několik minut. `all` je blízko limitu, spolehlivější je `ios` a `watch` zvlášť.
4. Při chybě: `scripts/ci.sh logs <id>`, oprav a vrať se ke kroku 1.
5. Při úspěchu: `scripts/ci.sh shots <id>` stáhne PNG do `ci-screenshots/`. Prohlédni je a porovnej se zadáním.

## Rozpočet CI

- Veřejné repo: standardní runnery jsou zdarma bez limitu.
- Soukromé repo (GitHub Free): zhruba 190 macOS minut měsíčně (stav ověřený v listopadu 2026, ceny se mohou změnit).

Pravidla:

- `ci-apple.yml` se spouští jen přes workflow_dispatch, nikdy ne automaticky při každém pushi.
- Pojistka: na soukromém repu se macOS job spustí jen se vstupem `paid_run=true` (`PAID_RUN=true scripts/ci.sh run …`), a to jen s Martinovým výslovným souhlasem pro daný běh. Martin má v GitHubu nastavit rozpočet 0 USD pro Actions se „Stop usage when budget limit is reached“.
- Listopad 2026 (veřejné repo, desítky paralelních agentů): ~600 macOS minut, hodnota 37,68 USD plně odečtená. Na soukromém repu by to bylo 3× nad zahrnutým kreditem: agenti smí spouštět macOS CI jen když ověřují něco, co jinak ověřit nejde, a nejvýš 1–2 běhy na úkol.
- `ci-core.yml` běží na Linuxu automaticky při změnách v `Packages/**`.
- U každého macOS jobu je `timeout-minutes: 20` a `concurrency` s `cancel-in-progress: true`.
- Až přibude první externí SPM závislost, přidej cache (`build/SourcePackages`, klíč z `Package.resolved`).
- Verze nástrojů jsou připnuté (Xcode 26.6, XcodeGen 2.46.0, Swift 6.4.2 v Linux kontejneru). Nové verze ber nejdřív dva týdny po vydání.
- Když běh selže na triviální chybě (překlep, import), oprav i další zjevné problémy, než spustíš další běh.
- Na konci session shrň, kolik macOS běhů proběhlo.

## Instalace na zařízení

- Watch aplikaci bez Macu na hodinky nedostaneš. S Macem a bezplatným Apple ID to jde (HealthKit je podle Applu dostupný i pro bezplatný účet), build ale platí 7 dní.
- Distribuce dalším fotbalistům (TestFlight, App Store) vyžaduje placený Apple Developer Program. Postup je v `docs/TESTFLIGHT.md`. Od zapnutí WeatherKitu appku bezplatným účtem nejspíš nepodepíšeš (neověřeno).

## Přechod na Mac (později)

Postup krok za krokem je v `docs/MAC_SETUP.md`, TestFlight v `docs/TESTFLIGHT.md`. Ve zkratce:

1. Na Macu zapnout Vzdálené přihlášení (SSH) a Sdílení obrazovky a vypnout uspávání.
2. Nainstalovat Xcode, Node.js, XcodeGen a Claude Code a pak: `claude mcp add MobileBuildMCP -- npx -y mobilebuildmcp@latest mcp` (dřív XcodeBuildMCP)
3. Claude Code poběží na Macu. Martin ho ovládá z Windows přes VS Code Remote-SSH nebo ssh + tmux.
4. Podepisování pro fyzická zařízení je potřeba jednou ručně nastavit v Xcode. Při buildu přes SSH může být potřeba spustit `security unlock-keychain`.
5. Smyčka B se přesune z CI na lokální simulátor. `ci-apple.yml` zůstává jako kontrola.
6. Repo přepnout na soukromé.

## Jak komunikovat s Martinem

- Odpovídej česky, stručně a konkrétně: soubory, kód, příkazy.
- Pracuj iterativně, po malých ověřitelných krocích.
- Když si něčím nejsi jistý (API, syntaxe XcodeGen, chování simulátoru v CI), řekni to a ověř. Nehádej.
- Když je Martinův návrh technicky špatně, řekni to přímo.
