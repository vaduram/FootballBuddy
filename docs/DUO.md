# iPhone Duo

Skládací iPhone (představen 9. 9. 2026, v prodeji od 23. 10. 2026). Vnější displej 5,4" se chová jako běžný iPhone (compact šířka), vnitřní 7,6" má regular šířku i výšku. Aplikace je pořád aplikace pro iPhone, ne pro iPad.

## Co Apple požaduje

Zdroje: [Three steps to make your app shine on iPhone Duo](https://developer.apple.com/iphone-duo/prepare/), [HIG: Designing for iPhone Duo](https://developer.apple.com/design/human-interface-guidelines/designing-for-iphone-duo), Tech Talky [Prepare your app for iPhone Duo](https://developer.apple.com/videos/play/tech-talks/111461/) a [Strike a pose with adaptive layouts](https://developer.apple.com/videos/play/tech-talks/111463/), [souhrn Group Labu](https://developer.apple.com/forums/thread/847644).

- **SDK rozhoduje o chování.** Build s iOS 26 SDK běží na rozloženém Duu uprostřed displeje s prázdným okolím. S iOS 27 SDK se roztáhne na většinu displeje. S iOS 27.1 SDK (Xcode 27.1) je aplikace „optimized for iPhone Duo“: využije celý displej a lišty (tab bar, toolbar) jsou svisle u okraje pod status barem. „Before shipping an app build with the iOS 27.1 SDK, make sure your app's content adapts to the bars becoming vertical.“
- **Rozložení podle size classes, ne podle zařízení.** Compact šířka na vnějším displeji, regular na vnitřním. Žádné `UIScreen.main`, žádné rozhodování podle orientace zařízení nebo `userInterfaceIdiom`, žádné pevné šířky. Složení může změnit velikost uprostřed práce.
- **Stejný stav na obou displejích.** Na vnitřním displeji smí přibýt úroveň hierarchie (Mail: seznam i e-mail vedle sebe), funkce a stav zůstávají.
- **Lišty nechat systému.** „In general, don't override the default bar placement.“ Proto zůstává TabView; postranní panel místo tab baru by šel proti HIG.
- **Ohyb (reserved regions).** Standardní komponenty (NavigationSplitView, sheety, alerty) se ohybu přizpůsobí samy. Vlastní komponenty mohou použít `ReservedRegion` (SwiftUI) / `UIView.ReservedRegion` (UIKit) z iOS 27.1. V mřížce volit sudý počet sloupců.

Neověřeno: přesné rozměry displejů v bodech (Apple uvádí jen pixely v design resources), jak se chová zámek na výšku (`UISupportedInterfaceOrientations` = jen portrait) na vnějším displeji. Třetí strany píší, že vnitřní displej podporované orientace nerespektuje.

## Co aplikace dělá

- `iOSApp/AdaptiveLayout.swift`: `AdaptiveColumns` (na regular šířce dva sloupce karet, na compact jeden ve stejném pořadí jako dřív; přepíná přes `AnyLayout`, takže karty si při složení drží stav) a `readableWidth()` (formuláře a dlouhé texty max. ~720 bodů).
- Dnes, Trendy, Regenerace a souhrn tréninku: dva sloupce. Souhrn má čtyři dlaždice v řadě.
- Tréninky: na regular šířce `NavigationSplitView` – seznam vlevo, souhrn vpravo (jako Mail). Obě rozložení sdílí `sessionsPath`, takže otevřený trénink při složení i rozložení zůstane. Import, dialog a alert jsou mimo přepínač, složení je nezavře.
- Nastavení, Zápasy, Klub, vysvětlivky, rozcvička, obnova zálohy a úvod: čitelná šířka.
- Kompaktní rozložení (každý iPhone, zavřené Duo) zůstává stejné jako dřív.

## CI

`DEVICE=<device> scripts/ci.sh run <větev> <sada>` (na soukromém repu navíc `PAID_RUN=true`, běh je placený), kde `device`:

- `iphone` (výchozí): Xcode 26.6 na `macos-26`.
- `duo`: Xcode 27.1 na obrazu `xcode-27` (macOS 27, jediný GitHub obraz se simulátorem iPhone Duo, viz [runner-images](https://github.com/actions/runner-images/blob/main/images/macos/xcode-27-arm64-Readme.md)). Screenshot každé obrazovky z displeje 1 (vnější) a 3 (vnitřní). Simulátor po startu stojí složený, takže vnitřní displej vyjde černý: `simctl` nemá příkaz pro ohyb ([ObjectGraph](https://objectgraph.com/blog/fold-the-iphone-duo-simulator-from-a-script/)). Nástroje třetích stran (`hinge`, `devicehubctl`) ho otevřou přes neveřejné rozhraní; do CI jsem je nepřidal.
- `ipad`: náhrada pro široké rozložení. Tento běh sestaví aplikaci i pro iPad (`TARGETED_DEVICE_FAMILY=1,2` jen na příkazové řádce) a fotí na iPad simulátoru, který má regular šířku jako rozložené Duo. Distribuovaná aplikace zůstává jen pro iPhone.

## Co dodělat

1. **Build s Xcode 27.1 jako výchozí**, až bude Mac. Teprve s iOS 27.1 SDK aplikace na Duu využije celý displej a dostane svislé lišty. Zkontrolovat obsah u svislých lišt (karty, grafy, heatmapa) v simulátoru v Device Hubu ve všech pozicích (zavřeno, napůl, otevřeno).
2. **Reserved regions pro vlastní prvky**, jen pokud se ukáže potřeba: dva sloupce na obrazovce Dnes/Trendy/Regenerace jsou souměrné kolem středu, takže ohyb padne do mezery mezi nimi. Kdyby nepadl (např. svislá lišta posune obsah), použít v `AdaptiveColumns` za `if #available(iOS 27.1, *)` dotaz `reservedRegions(kind: .division, …)` a mezeru mezi sloupci zarovnat na ohyb. Pozor: kód s iOS 27.1 API se nepřeloží s Xcode 26.6, proto až po přechodu CI na Xcode 27.1.
3. **Zámek orientace** zvážit: s adaptivním rozložením může aplikace na iPhonu povolit i na šířku.
4. Volitelně otevřít simulátor Duo v CI nástrojem třetí strany (pevná verze), aby šel fotit vnitřní displej.
