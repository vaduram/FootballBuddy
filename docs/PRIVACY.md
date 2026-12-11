# Soukromí: co opouští zařízení, co kde leží a co smaže „Smazat všechna data“

Stav 2. 12. 2026 (kontrola soukromí, vlna 8), souhlas s počasím a hledáním hřiště 4. 12. 2026 (S1). Pravidlo: data zůstávají v zařízení, pokud Martin nerozhodl jinak;
video zůstává v telefonu; nic nového nesmí zařízení opustit bez jeho rozhodnutí. Otevřené otázky jsou
v ROZHODNUTI.md, kap. 9 (S1–S14). Nejde o právní posouzení.

## 1. Co odchází ze zařízení

| Kam | Co přesně | Kdy | Přepínač, souhlas | Kde je to popsané |
|---|---|---|---|---|
| **Open-Meteo** (`api.open-meteo.com`, `archive-api.open-meteo.com`) | medián polohy tréninku zaokrouhlený na 0,01° (asi 1 km), den (`past_days` nebo datum v UTC), User-Agent aplikace, IP adresa | po každém tréninku s aspoň 10 body GPS; opakování při otevření aplikace nebo příchodu dalšího tréninku (nejvýš 5×, 30 dní; pak už jen tlačítkem Zkusit znovu u tréninku, Z22) | souhlas „Počasí a hledání hřiště“ (krok úvodního průvodce, u starší instalace jednou po aktualizaci; S1), pak přepínač „Fill in weather automatically“. Do odpovědi nic neodchází a dotazy čekají ve frontě; „Nepovolit“ frontu vyprázdní | krok průvodce a text u přepínače, manifest (Coarse Location), S1; `WeatherFill.swift`, `OpenMeteo.url`, `LookupConsent.swift`. Open-Meteo maže logy serveru po 90 dnech (podmínky, https://open-meteo.com/en/terms, čteno 4. 12. 2026) |
| **Overpass API** (`overpass-api.de`, OpenStreetMap) | výřez ±300 m kolem středu trasy (6 desetinných míst, střed jde dopočítat), User-Agent, IP; POST | po tréninku, jehož hřiště aplikace nezná; fronta opakování (při otevření aplikace nebo příchodu dalšího tréninku); tlačítko „Find automatically“ v editoru jen se zapnutým přepínačem; když uložená odpověď nemá shodu, zeptá se serveru znovu (Z23) | souhlas „Počasí a hledání hřiště“ (S1), pak „Find pitches automatically“; do odpovědi fronta čeká, „Nepovolit“ ji vyprázdní | patička Pitches v Nastavení, manifest (Precise Location), S1, AUTOMATION.md bod 8; `PitchLookup.swift`, `OverpassPitchQuery`, krok průvodce; délku logů Overpass jsem nenašel |
| **Geokodér Applu** (`CLGeocoder`) | střed nového hřiště | nové hřiště bez jména z OSM (i rohy z hodinek); bez souhlasu si nové hřiště nechá číslo nebo název z hodinek | souhlas S1 a „Find pitches automatically“ | patička Pitches, S1; `PitchPlaces`, `AppModel.nameFromAddress` |
| **Apple Maps** (MapKit, satelitní mapa) | oblast zobrazená v editoru hřiště (dlaždice mapy) | jen když hráč otevře editor | akce hráče | AUTOMATION.md („editor nad Apple Maps“); `PitchMapEditor.swift` |
| **Server s kalendářem klubu** (odkaz https/webcal, který hráč vložil) | GET na ten odkaz, IP, systémový User-Agent; nic o hráči | při otevření aplikace (nejvýš 1× za 30 min), stažením dolů, po změně odkazu | zdroj rozpisu „odkaz na kalendář“ | zde; `FixtureSync.download`, `AppModel.refreshFixtures` |
| **Hodinky ↔ iPhone** (WatchConnectivity, přenos přes Apple) | tréninky (GPS, tep, pohyb), nahrávky opakování; hodinkám nastavení (max. tep, zápasy na 14 dní, uložená hřiště) a snímek připravenosti | průběžně | — | CLAUDE.md (tok dat) |
| **Apple Zdraví** | iPhone čte spánek, klidový tep, datum narození, tréninky (jen aby k nim přiřadil hodnocení úsilí) a při zapnutém měření těla hmotnost, tuk a beztukovou hmotu; tep a HRV ze Zdraví nežádá ani nečte (od 10. 12. 2026), ranní HRV bere jen z pásu; hodinky ukládají tréninky a vedené tréninky s trasou GPS, iPhone k nim hodnocení úsilí; hodinky čtou jen tep (aktivní energii od S14, 4. 12. 2026, už nežádají; kalorie k tréninku ve Zdraví zapisuje systémový záznam tréninku, ověřit na hodinkách) | po tréninku, po hodnocení | systémové povolení; přepínač „Save effort to Health“ (česky „Ukládat náročnost do Zdraví“) řídí jen hodnocení z iPhonu; hodinky trénink ukládají vždy a Nastavení to pod přepínačem říká (S11, 4. 12. 2026) | texty povolení (opravené 2. 12.); synchronizace Zdraví do iCloudu je systémové nastavení hráče |
| **Sdílení** (share sheet) | záloha `.footballbuddy` (bez hesla, s deníkem bolesti), CSV tréninků, CSV deníku bolesti, nahrávky JSON (celý záznam: GPS, tep, zadaný název, soupeř, skóre, poznámky, obrys hřiště, přiřazený zápas, deník zápasu, počasí, vypité litry a výsledek testu; souhlas to od 10. 12. 2026 vyjmenovává), GPX, obrázek karty | jen na pokyn hráče | u nahrávek souhlas | ICLOUD.md, PAIN_LOG.md, S2 |
| **Fotky** | video testu | jen po „Save video to Photos“; se zapnutými Fotkami na iCloudu ho systém nahraje | povolení jen pro přidání | VIDEO_TESTS.md |
| *Spící:* **komunita** (veřejná databáze CloudKit) | profil (přezdívka, země, soutěž, klub, pozice), týdenní součty (minuty, vzdálenost, rychlý běh, sprinty, top rychlost, zrychlení, počet tréninků a zápasů, zvlášť součty ze zápasů; souhlas to vyjmenovává), žádosti o sledování; žádný tep, poloha ani bolest | vypnuto (`CloudKitCommunityService.isEnabled = false`) | souhlas v záložce Komunita | COMMUNITY.md (i úprava manifestu, bod 9) |
| *Spící:* **automatická kopie v iCloud Drive** a SwiftData + CloudKit | celá záloha bez deníku bolesti | vypnuto bez entitlementu | P3 | ICLOUD.md |
| *Spící:* **WeatherKit** | jako Open-Meteo | nepřeloženo (`FOOTBALLBUDDY_WEATHERKIT`) | — | `WeatherFill.swift` |

- **Souhlas S1 (4. 12. 2026):** krok „Počasí a hledání hřiště“ v úvodním průvodci (a jednou po aktualizaci u instalací
  z doby před ním, také po obnově starší zálohy) vysvětlí, co dostane Open-Meteo, Overpass a geokodér Applu. Povolit zapne
  oba přepínače, Nepovolit oba vypne a vyprázdní fronty; dokud hráč neodpoví, nic z toho neodchází (`LookupGate`,
  `AppSettings.lookupConsentAnswered`). Obnova zálohy s nastavením ze zálohy odpověď z telefonu nepřepíše. Podklad: App
  Review 5.1.2(i) a 5.1.1(i); jistota střední, nejde o právní posouzení. Mapové dlaždice Applu v editoru hřiště souhlas
  nepotřebují (editor otevírá hráč).
- Žádné SDK pro analytiku ani hlášení pádů: jediný balíček je AppCore (`project.yml`). Hlášení pádů „Sdílet
  s vývojáři“ je systémové nastavení.
- Kalendář iPhonu (EventKit) nic neposílá. Po povolení přístupu čte názvy a časy událostí všech kalendářů
  (4 měsíce zpět, 6 dopředu), aby našel ten se zápasy; u vybraného kalendáře čte i místo (hřiště zápasu).
- Privacy manifest iPhonu uvádí přesnou i přibližnou polohu (bez vazby na hráče, funkce aplikace). Ostatní
  manifesty nic nesbírají; důvody API (UserDefaults, čas od spuštění na hodinkách) sedí s kódem.

## 2. Data v klidu

Apple (Platform Security, „Data Protection classes“, 12/2024,
https://support.apple.com/guide/security/data-protection-classes-secb010e978a/web): třída C (Protected Until First
User Authentication) „is the default class for all third-party app data not otherwise assigned“; klíč zůstane
v paměti i po zamčení. Třída A (Complete) je po zamčení nečitelná. Třída B (Complete Unless Open) dovolí dopsat
soubor otevřený při zamčení; po zavření se klíč smaže.

| Úložiště | Obsah | Třída |
|---|---|---|
| SwiftData `Application Support/FootballBuddy.store` (+ `-wal`, `-shm`, externí soubory záznamů) | tréninky (GPS, tep), dotazníky, HRV, nastavení, rozpis, posilovna, testy | C (výchozí); píše se i na pozadí při přenosu z hodinek |
| `FootballBuddyPainLog.store` | deník bolesti | C (S13) |
| `Body/restored.json`, `PlayerCard/photo.bin` | měření z obnovené zálohy, fotka na kartě | A (spuštění na pozadí v zamčeném telefonu je do dalšího spuštění neuvidí; odvozeno, neověřeno) |
| `RepRecordings/` | pohyb zápěstí u počítaných setů | C |
| `pitch-lookup-cache.json` | odpovědi Overpass: hřiště v okolí tréninků, 180 dní, nejvýš 60 oblastí | C; patří k hřištím, „Smazat vše“ ji nechá |
| `Sessions/` + klíče v UserDefaults | kopie z doby před SwiftData | C; smaže ji „Smazat vše“ |
| `SessionsFallback/` + suite `com.martin.footballbuddy.fallback` | zápisy ze spuštění, kdy SwiftData nešla otevřít | C; sloučí se při dalším spuštění, smaže ji „Smazat vše“ |
| UserDefaults aplikace | nastavení (rok narození, max. tep, hřiště, smazaná hřiště (obrys a OSM ID, nejvýš 50, Z20), odpověď na souhlas S1, volitelně přibližná hmotnost), fronty s ID tréninků (vzdané počasí do 30 dní kvůli Zkusit znovu, Z22) | C |
| App Group `group.com.martin.footballbuddy` | snímek pro widgety: úroveň a skóre připravenosti, stav 4 signálů, typ doporučení, nemoc, zátěž 7 dní, další dva zápasy | C; widgety nic jiného nečtou, z deníku bolesti jen typ dne |
| `tmp` | kopie pro sdílení (souhrn tréninku je zapisuje při každém otevření), záloha, CSV deníku bolesti, video testu | C; mažou se při spuštění aplikace a se „Smazat vše“ (`TemporaryExports`) |
| Hodinky: `Journal/`, `Outbox/`, fronta nahrávek opakování | běžící a neodeslané tréninky | C výslovně: žurnál se musí otevřít i na zamčených hodinkách po pádu (research/STORAGE_TRANSFER_BATTERY.md); žurnál se smaže po předání do fronty, fronta po potvrzení z iPhonu |
| Hodinky: UserDefaults, App Group | nastavení z iPhonu, snímek pro komplikace | C |

Běžná záloha iPhonu (iCloud, Finder) obsahuje Application Support, UserDefaults i App Group, `tmp` ne. Deník bolesti v ní zůstává; souhlas i patička v Nastavení to od 4. 12. 2026 říkají
(„a v záloze tvého iPhonu“, S10).

## 3. Co smaže „Smazat všechna data“

**Smaže v iPhonu:** tréninky, dotazníky, ranní HRV a tep, rozcvičky, záznam doplňků, odmítnuté návrhy poločasu,
testy z kamery, posilovnu, deník bolesti (s CSV, zálohami v `tmp` a kopiemi v Inboxu), nahrávky opakování, měření
z obnovené zálohy a nastavení měření těla, přibližnou hmotnost, odznaky, fotku na kartě, kopie v `tmp`, staré
úložiště a nesloučené záložní úložiště (`Persistence.removeInactiveCopies`, od 2. 12. 2026), čekající připomínky
hodnocení, kopie hodnot, které tato verze nepřečetla (`<klíč>-unreadable`), a tréninky s nečitelným souhrnem. Widgety a hodinky dostanou nový snímek a nastavení.

**Nesmaže:**
- ostatní nastavení, hřiště (i mezipaměť Overpass) a rozpis (nastavení měření těla a přibližná hmotnost se smažou, viz výše); text potvrzení od 10. 12. 2026 vyjmenovává všechno, co se smaže, i co zůstane, a hlídá ho s tímto seznamem člověk (jeden společný seznam v kódu není);
- zálohy uložené mimo aplikaci;
- Apple Zdraví: tréninky z hodinek s trasou a hodnocení úsilí. Aplikace smí mazat jen objekty, které sama uložila
  („Your app can delete only those objects that it has previously saved“, dokumentace `HKHealthStore.delete`,
  citováno z druhé ruky); tréninky ukládají hodinky. Text potvrzení teď říká, že zůstanou ve Zdraví;
- hodinky: trénink, který ještě nepřenesly, po smazání dorazí;
- spící komunitu (mazání je v záložce Komunita) a spící kopii v iCloud Drive (ICLOUD.md, K rozhodnutí 1);
- SQLite může smazané řádky fyzicky přepsat až později (odhad, neověřeno).

## 4. Logy

`os.Logger` jen v iPhonu (kategorie sync, backup, persistence, pitch, weather); hodinky ani widgety nelogují,
`print` v aplikacích není. Veřejné (`privacy: .public`) jsou chybové kódy, ID přenosu a počty. Počasí dřív logovalo
celý popis chyby; `URLError` v něm nese URL dotazu, tedy zaokrouhlenou polohu tréninku a den. Teď loguje jen druh
a kód chyby (`ErrorLogText`). Overpass posílá polohu v těle POST, URL v chybě ji nenese.

## 5. Zamčená obrazovka

- Upozornění neobsahují zdravotní hodnoty ani nic z deníku bolesti: ranní dotazník, FIFA 11+, „Jak náročné to
  bylo?“, týdenní přehled, večerka (čas a potřeba spánku v hodinách), na hodinkách výzva k tréninku (čas, soupeř).
- Widgety na zamčené obrazovce, ciferníku a ve Smart Stacku mají skóre a úroveň připravenosti, ukazatele
  (stav, body, počet mimo normál) a den „Není mi dobře“ označené jako citlivé (`privacySensitive`, S12, 4. 12. 2026). Systém
  je skryje, když to hráč v Nastavení iPhonu (Allow Access When Locked → Lock Screen Widgets) nebo hodinek zvolí; typ
  doporučení, zápas a výzva k dotazníku zůstávají vidět. Skrytí je ověřené jen na zařízení; do té doby počítat s tím, že
  se může ukazovat.
- Siri a Zkratky s daty (plán dne, poslední trénink) vyžadují odemčení.

## 6. Texty, které po zapnutí iCloudu (P3, K2) přestanou platit

Automatická kopie v iCloud Drive i synchronizace CloudKit by poslaly do iCloudu data, o kterých texty dnes říkají,
že iPhone neopustí:
- otázky na návyky: „The answers stay on your iPhone and in your own backups and are never sent anywhere.“ (Nastavení)
  a `habitNote` v `DayPlanStrings` („never sent anywhere“);
- fotka na kartě: `photoPrivacy` („It is never uploaded“);
- úroveň týmu: `whyWeAsk` („Neither leaves your iPhone.“);
- měření z váhy a hmotnost se zapnutou volbou „Zahrnout do záloh“ (ICLOUD.md, K rozhodnutí 2).

Deník bolesti automatická kopie vynechává a má vlastní úložiště bez synchronizace.
