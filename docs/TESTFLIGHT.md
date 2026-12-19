# TestFlight: od registrace po první interní test

Stav 10. 12. 2026: repo je připravené, nic z kroků níže ještě neproběhlo. Kroky 1 a 2 jsou na Martinovi
(platba, rozhodnutí), zbytek se dělá na Macu. Zatím testuje jen Martin (P1/P2 v `decisions/PLAN.md`).

## Co je v repu hotové

- **Verze v aplikaci:** `MARKETING_VERSION` (0.1.0) a `CURRENT_PROJECT_VERSION` (číslo buildu) z `project.yml`
  se propisují do všech čtyř balíčků (iPhone, widgety, hodinky, komplikace). Dřív v nich XcodeGen nechával
  „1.0“ a „1“, takže by druhé nahrání neprošlo (stejné číslo buildu). `ci-apple.yml` po buildu kontroluje,
  že všechny balíčky nesou čísla z `project.yml`. Apple chce u rozšíření a hodinek stejnou verzi jako u iPhonu.
- **Číslo buildu:** `scripts/bump-build.sh` ho před každým nahráním zvýší o jedna (nebo nastaví zadané
  číslo, `scripts/bump-build.sh 12`). Stejné číslo buildu App Store Connect podruhé nepřijme.
- **Prohlášení o šifrování:** `ITSAppUsesNonExemptEncryption = NO` v Info.plist iPhonu i hodinek. Aplikace
  šifruje jen přes systém (HTTPS přes `URLSession`, CloudKit) a nemá vlastní kryptografii (žádný CryptoKit
  ani CommonCrypto). Takové šifrování Apple vyjímá z exportní dokumentace
  ([ITSAppUsesNonExemptEncryption](https://developer.apple.com/documentation/bundleresources/information-property-list/itsappusesnonexemptencryption),
  [Complying with encryption export regulations](https://developer.apple.com/documentation/security/complying-with-encryption-export-regulations)),
  takže se App Store Connect u každého buildu neptá. Kdyby přibylo vlastní šifrování (třeba end-to-end
  v komunitě), musí se to přehodnotit.
- **Team ID:** `DEVELOPMENT_TEAM` v `project.yml` je prázdné. Vyplní se v kroku 3. CI dál staví bez
  podpisu (`CODE_SIGNING_ALLOWED=NO`).

## Předpoklady

- **Mac s Xcode 26 nebo novějším.** Od 28. 4. 2026 musí být každá aplikace nahraná do App Store Connect
  sestavená v Xcode 26+ se SDK iOS 26 a watchOS 26
  ([Upcoming requirements](https://developer.apple.com/news/upcoming-requirements/)). CI už běží na Xcode 26.6.
- **Placené členství Apple Developer Program:** 99 USD ročně, TestFlight je jeho součástí
  ([Apple Developer Program](https://developer.apple.com/programs/)). Cenu v Kč stránka neuvádí.
- **Zařízení:** iPhone s iOS 17+ (XS/XR a novější) a Apple Watch s watchOS 10+, tedy Series 4 a novější.
  Series 4 končí u watchOS 10.6.1 ([kompatibilita Apple Watch a iPhonu](https://support.apple.com/en-us/118490)).

## 1. Registrace (Martin, jednou)

1. [developer.apple.com/programs/enroll](https://developer.apple.com/programs/enroll/): přihlásit se Apple ID
   (s dvoufázovým ověřením), zvolit jednotlivce, zaplatit.
2. Po schválení najdeš na [developer.apple.com/account](https://developer.apple.com/account) v části
   Membership details svoje **Team ID** (10 znaků). Není tajné, je v každé podepsané aplikaci.

## 2. Identifikátor (rozhodnout před prvním nahráním)

Bundle ID po prvním nahraném buildu nejde změnit
([Changing the bundle identifier](https://developer.apple.com/documentation/xcode/changing-the-bundle-identifier)).
iCloud kontejner (`docs/ICLOUD.md`) nejde smazat ani přejmenovat. To uvádějí vývojářská fóra Applu, stránku
Applu s tímto pravidlem jsem nenašel. Neutrální název (bez jména) proto musí být v repu dřív, než se nahraje
první build nebo založí iCloud kontejner.

Dnes je všude `com.martin.footballbuddy`. Seznam míst: `git grep -n "com\.martin"`. Patří k nim `project.yml`
(`bundleIdPrefix`, bundle ID všech targetů, `WKCompanionAppBundleIdentifier`, App Group, typ zálohy, URL),
`IOS_BUNDLE_ID` v `ci-apple.yml`, `Shared/ReadinessSnapshotStore.swift` (App Group),
`iOSApp/BackupViews.swift` (typ zálohy), subsystém logu v `iOSApp/AppModel.swift`, `PrivacyTests.swift`
a dokumentace. Je to jeden commit a jeden běh CI.

## 3. Podepisování (Mac)

1. Do `DEVELOPMENT_TEAM` v `project.yml` zapsat Team ID, `xcodegen generate`.
2. Xcode → Settings → Accounts → přidat Apple ID.
3. Otevřít `FootballBuddy.xcodeproj`, u targetů iOSApp, WatchApp, WatchComplication a iOSWidgets
   v Signing & Capabilities nechat „Automatically manage signing“. Xcode by měl bundle ID, HealthKit
   a App Group v účtu zaregistrovat sám. Když u App Group nahlásí chybu, přidej skupinu
   `group.<identifikátor>` v Signing & Capabilities ručně.
4. Přes SSH může podpis selhat na zamčené klíčence: `security unlock-keychain ~/Library/Keychains/login.keychain-db`.

## 4. Aplikace v App Store Connect

[appstoreconnect.apple.com](https://appstoreconnect.apple.com) → Apps → + → New App: platforma iOS, název,
jazyk, bundle ID z kroku 2, SKU (libovolný vlastní kód, třeba `footballbuddy`). Název v App Storu musí být
volný. Pokud je „Football Buddy“ obsazený, zvol v App Store Connect jiný. Jméno pod ikonou
(`CFBundleDisplayName`) je samostatné nastavení.

## 5. Build a nahrání

1. `scripts/bump-build.sh` a `xcodegen generate`.
2. Xcode: cíl „Any iOS Device (arm64)“, Product → Archive.
3. Organizer → Distribute App → **TestFlight Internal Only**. Takový build jde jen interním testerům a do
   App Storu ho poslat nejde, což teď chceme
   ([Distributing your app for beta testing and releases](https://developer.apple.com/documentation/xcode/distributing-your-app-for-beta-testing-and-releases)).
   Hodinky, widgety a komplikace jsou v archivu iPhonu, nahrávají se s ním.
4. Commitnout `project.yml` se zvýšeným číslem (`Build N`), ať se číslo neopakuje.

První nahrání přes Xcode (Sdílení obrazovky). Nahrávání z příkazové řádky (`xcodebuild -exportArchive`)
připraví Claude na Macu, až bude první nahrání ověřené.

## 6. Interní test

1. App Store Connect → aplikace → TestFlight → Internal Testing → nová skupina → přidat sebe. Interních
   testerů může být až 100 a musí být uživateli tvého týmu v App Store Connect
   ([Add internal testers](https://developer.apple.com/help/app-store-connect/test-a-beta-version/add-internal-testers)).
   Interní build nepotřebuje App Review a je k dispozici 90 dní od nahrání
   ([TestFlight overview](https://developer.apple.com/help/app-store-connect/test-a-beta-version/testflight-overview)).
2. Na iPhonu aplikace TestFlight z App Storu, přijmout pozvánku, nainstalovat. Hodinkovou aplikaci
   nainstaluješ z aplikace Watch v iPhonu, pokud se nenainstaluje sama.
3. Test podle `docs/DEVICE_CHECKLIST.md`.

Externí testování (rešerše 12/2026, téma 24, jistota vysoká; [TestFlight overview](https://developer.apple.com/help/app-store-connect/test-a-beta-version/testflight-overview)): externě může testovat až 10 000 lidí, pozvaných e-mailem nebo přes veřejný odkaz. Review projde jen první build dané verze (podle rešerše; dál neověřeno), build platí 90 dní. Jestli Apple dlouhodobou betu místo vydání toleruje, rešerše neověřila. Pro externí skupinu platí GDPR úvaha v `docs/PRIVACY.md` (data testerů, která dostaneš, zpracováváš jako správce).

Text do pole „What to Test“ u buildu:

> První build. Projdi docs/DEVICE_CHECKLIST.md: oprávnění Zdraví a polohy, trénink s hodinkami bez iPhonu
> a přenos po návratu, zápas s poločasem, ranní dotazník a HRV, widgety. Chyby zapiš s časem a obrazovkou.

## Kontrolní seznam před prvním nahráním

- [ ] Členství aktivní, Team ID v `project.yml`
- [ ] Neutrální identifikátor rozhodnutý a v repu (krok 2, později nejde změnit)
- [ ] Mac s Xcode 26+, `xcodegen` ve stejné verzi jako `XCODEGEN_VERSION` v `ci-apple.yml`
- [ ] Ikona: v repu je dnešní (středový kruh s tepem, 1024 × 1024), výběr nové je odložený. Pro interní
      test stačí.
- [ ] `scripts/bump-build.sh` spuštěný a commitnutý po nahrání
- [ ] Hodinky Series 4+ s watchOS 10+, iPhone s iOS 17+
- [ ] Build vyprší za 90 dní, pak nahrát nový
