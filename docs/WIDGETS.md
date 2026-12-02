# Widgety připravenosti

Widget „Připravenost“ ukazuje dnešní semafor s číslem připravenosti 0–100, doporučený trénink a další zápas (nebo výzvu k rannímu dotazníku). Číslo je stejné jako na kartě Dnes (`ReadinessScoring`, docs/research/algorithms/IMPLEMENTED_READINESS.md 3a); v den „Není mi dobře“ a dokud nemá výsledek aspoň 2 ukazatele, widget ukazuje jen semafor jako dřív.

## Kde je

| Zařízení | Velikosti | Obsah |
|---|---|---|
| iPhone, plocha | malý | semafor s číslem („82 · Připraven“), „Dnes“ + typ tréninku, počet ukazatelů mimo normál nebo výzva k dotazníku |
| iPhone, plocha | střední | totéž + čtyři ukazatele se stavem a body v čísle, zátěž týdne v % obvyklé, další zápas |
| iPhone, zamčená obrazovka | kruh, obdélník, řádek | kruh: číslo v ukazateli 0–100 (bez čísla semafor); obdélník: „82 · Připraven“, trénink, zápas/dotazník; řádek: „54 · Ubrat · Lehký trénink“ |
| Apple Watch | obdélník (i Smart Stack), kruh, roh, řádek | totéž jako zamčená obrazovka; roh: číslo a popisek „Připraven · Lehký trénink“ |

Klepnutí otevře záložku Dnes; když dnes chybí dotazník, rovnou ho otevře (`footballbuddy://checkin`).

Rozšíření widgetů na hodinkách (`WatchComplication`) nese ještě komplikaci Start a od watchOS 26 ovládací prvky Spustit zápas a Spustit trénink (Ovládací centrum, Smart Stack, Akční tlačítko na Ultra), viz `docs/AUTOMATION.md` §5.

Rozšíření widgetů na iPhonu (`iOSWidgets`) nese od iOS 18 ovládací prvky Ranní dotazník a Přidat trénink (Ovládací centrum, zamčená obrazovka, Akční tlačítko). Když systém spustí jejich akci v rozšíření (aplikace neběží), rozšíření nechá obrazovku v App Group (`ControlRequest`, platí 2 minuty) a aplikace ji otevře, jakmile se zobrazí. Podrobnosti v `docs/AUTOMATION.md` §5.

## Jak se data dostanou do widgetu

1. Aplikace na iPhonu spočítá `ReadinessSnapshot` (AppCore) ze stejných výpočtů jako obrazovka Dnes (včetně příznaku „nemocný“: widget pak píše „Dnes odpočinek“ místo počtu ukazatelů mimo normál; číslo `score` a body ukazatelů `points` jsou volitelné, takže starší snapshot se dál přečte): po dotazníku, ranním HRV, načtení Zdraví, synchronizaci tréninku, změně nastavení nebo rozpisu, při každém otevření aplikace a při odchodu z ní (tím se do widgetu dostanou i změny, které snapshot samy neposílají, třeba důležitý zápas nebo otázky na úroveň). Snapshot nese další zápas a zápas po něm (`followingMatch`, volitelný).
2. iPhone: snapshot uloží do sdíleného úložiště App Group `group.com.martin.footballbuddy` a zavolá `WidgetCenter.shared.reloadAllTimelines()` jen když se obsah změnil nebo se změnil den (šetří rozpočet obnov widgetů).
3. Hodinky: snapshot jde v application contextu WatchConnectivity spolu s nastavením; aplikace na hodinkách ho uloží do App Group na hodinkách a obnoví widgety.
4. Widget má záznamy na teď, o půlnoci, v 5:00 a 11:00 a na konci dnešního zápasu (výkop + 2 h, jako `Fixture.assumedEnd`), takže sám přejde do stavu „Otevři Football Buddy pro aktualizaci“, když je snapshot ze včerejška, po zápase ukáže zápas po něm místo „dnes“ a mění relevanci ve Smart Stacku (vysoká v den zápasu do jeho konce a ráno, dokud chybí dotazník).

## Co potřebuje účet vývojáře

- Widgety potřebují **App Group** (sdílené úložiště mezi aplikací a rozšířením widgetu, na iPhonu i na hodinkách). Bez něj widget jen ukazuje výzvu otevřít aplikaci.
- Zda App Group funguje i s **bezplatným** účtem (Personal Team), se zdroje rozcházejí: blog Expo a hlášení z října 2026 podle tabulky Apple „Supported capabilities“ uvádějí, že ano; jiné (starší) návody tvrdí, že ne. Tabulku Apple se nepodařilo strojově přečíst. Proto je App Group v `project.yml` zapnutá a kód se bez něj chová bezpečně (`containerURL` vrátí `nil`).
- **Když Xcode při podpisu s bezplatným účtem App Group odmítne:** odeber řádky `com.apple.security.application-groups` u cílů `iOSApp`, `iOSWidgets`, `WatchApp` a `WatchComplication` v `project.yml` (bloky označené `feature/widgets`) a spusť `xcodegen generate`. Aplikace pak funguje dál, jen widgety ukazují výzvu otevřít aplikaci a ovládací prvky na iPhonu možná při studeném startu otevřou aplikaci tam, kde byla, místo dotazníku. Po zaplacení Apple Developer Programu řádky vrať.
- iCloud (zálohy, synchronizace) placený účet potřebuje vždy, viz `docs/ICLOUD.md`.

## Ověřit na zařízení

- Widget se objeví v galerii widgetů (plocha, zamčená obrazovka, hodinky) v jazyce telefonu.
- Po vyplnění dotazníku se widget do pár sekund změní (výzva zmizí).
- Na hodinkách se snapshot objeví po spárování a otevření aplikace na iPhonu; ve Smart Stacku je widget ráno nahoře.
- Druhý den ráno bez otevření aplikace widget ukáže „Otevři Football Buddy pro aktualizaci“.
- Podpis s bezplatným účtem: projde App Group? (viz výše)
- iOS 18+: Ranní dotazník a Přidat trénink jsou v galerii ovládacích prvků (Ovládací centrum, zamčená obrazovka, Nastavení > Akční tlačítko > Ovládací prvky) v jazyce telefonu. Klepnutí otevře dotazník (nebo Přidat trénink), i když aplikace předtím neběžela (vynutit ukončení a zkusit znovu).
- iOS 17: widget připravenosti funguje dál a ovládací prvky se nenabízejí.

## Otevřené rozhodnutí

- **W1. Ráno bez otevřené aplikace dát widget ve Smart Stacku nahoru?** Snapshot ze včerejška má relevanci 5, takže pravidlo „ráno, dokud chybí dotazník, 80“ platí jen tehdy, když hráč aplikaci ráno už otevřel. Snapshot ze včerejška přitom znamená, že dnes dotazník ještě není. **Doporučení:** na iPhonu ráno (5–11 h) se snapshotem ze včerejška relevance 80 a klepnutí rovnou na dotazník; na hodinkách nechat 5, protože otevření aplikace na hodinkách snapshot neobnoví. **Dnes:** 5 (`ReadinessSnapshot.relevance`).
