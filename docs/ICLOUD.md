# Zálohy a iCloud

**Stav 19. 12. 2026 (rozhodnutí V1, rešerše 12/2026, témata 16 a 18; jistota výkladu střední, nejde o právní posouzení):** zdravotní data zůstávají jen v zařízení, záloha je ruční export `.footballbuddy`. Plán níže (SwiftData + CloudKit, automatická kopie v iCloud Drive) pro zdravotní data zastavují pravidla App Review 5.1.3(ii) („may not store personal health information in iCloud“, [App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/), znění z 16. 10. 2026) a licenční smlouva Applu 3.3.3(D), která jmenuje iCloud i CloudKit a bez písemného svolení Applu zakazuje přes ně „create, receive, maintain or transmit“ citlivé zdravotní informace ([DPLA](https://developer.apple.com/support/terms/apple-developer-program-license-agreement/), aktualizovaná 29. 10. 2026). Apple veřejně nerozhodl, zda to platí i pro soukromou databázi CloudKitu. Písemný dotaz Applu je úkol Martina; do odpovědi se nic nestaví. Případná synchronizace se omezí na nezdravotní data (rozpis, hřiště, rozcvičky, nastavení). Za zdravotní se v rešerši počítá tep, HRV, klidový tep, spánek, dotazníky, deník bolesti a váha; vzdálenost a sprinty spíš ne.

## Co funguje hned (bez placeného účtu)

- **Záloha do souboru:** Nastavení → Backup → „Back up all data“ uloží jeden soubor `.footballbuddy`
  (tréninky a zápasy, nastavení, ranní dotazníky, ranní HRV, rozpis zápasů, rozcvičky, záznam splněných
  a vynechaných doplňkových aktivit – z něj se počítá i postup tréninkového plánu – a odmítnuté návrhy
  rozdělení poločasu) a otevře nabídku
  sdílení: iCloud Drive, Soubory, AirDrop, e-mail. Spánek a klidový tep zůstávají v Apple Zdraví, které má
  vlastní zálohu.
- **ID v komunitě:** nastavení nese i ID hráče v komunitě (`communityPlayerID`) a seznam blokovaných
  hráčů. Po obnově na stejném Apple ID tak sdílené záznamy zůstanou hráčovy; pravidla obnovy jsou
  v `docs/COMMUNITY.md`.
- **Obnova:** Nastavení → Backup → „Restore from backup“, na úvodní obrazovce „Restore from a backup file“,
  nebo klepnutím na soubor v aplikaci Soubory. Obnova jen doplní, co v iPhonu chybí; co už v iPhonu je,
  vyhrává (může mít novější údaje). Nastavení: ponechat stávající, nebo převzít ze zálohy (na nenastaveném
  iPhonu je výchozí převzít). I při převzetí zůstane přibližná hmotnost z iPhonu, když ji záloha nenese
  (do zálohy jde jen se zapnutou volbou), a dny rozcvičky FIFA 11+ vedené týmem a po tréninku se sloučí
  z obou stran jako rozcvičky samy. Deník bolesti se vrátí jen se souhlasem: iPhone bez souhlasu (nikdy nedaný nebo
  odvolaný) se po „Restore“ nejdřív zeptá; „Teď ne“ obnoví zbytek bez deníku. Datum souhlasu ze zálohy se nevrací nikdy,
  ani s nastavením ze zálohy (S7, 4. 12. 2026).
  Sezení se ukládají po jednom na pozadí po obnově ostatních dat (`SessionRestore`, `docs/PERFORMANCE.md`). Zbylá
  sezení má aplikace v souboru na zařízení; když se zabije uprostřed, další spuštění obnovu z něj dokončí a ukáže
  obvyklou hlášku. Záloha do iCloudu se během obnovy neplánuje. Za „už na telefonu“ se
  počítá každé uložené sezení, i s nečitelným souhrnem (#439), takže ho obnova nepřepíše.
- **Soubor otevřený z aplikace Soubory, Mailu nebo AirDropu** dostane aplikace jako vlastní kopii
  (`LSSupportsOpeningDocumentsInPlace` je vypnuté; kopie leží v `Documents/Inbox`, na novějších iOS v
  `tmp/<bundle id>-Inbox`) a iOS ji sám nesmaže. Aplikace ji po přečtení smaže; smazání deníku bolesti
  i „Smazat všechna data“ uklidí i starší kopie, protože nesou celý deník.
- **Přechod na jiné Apple ID:** soubor je jediná cesta, jak data přenést mezi účty. Data v iCloudu
  (CloudKit, iCloud Drive aplikace) patří vždy jednomu Apple ID.
- **Stejné Apple ID, nový iPhone:** běžná záloha iPhonu (iCloud / Finder) už teď obsahuje data aplikace
  (Application Support a UserDefaults).

Formát: `Packages/AppCore/Sources/AppCore/Backup.swift` – „FBBK“, verze formátu, pak sekce (tag, délka,
obsah); neznámé sekce se přeskočí, vyšší verze formátu se odmítne s hláškou „aktualizuj aplikaci“,
poškozený trénink se přeskočí a započítá. Položku seznamu nebo celou sekci, kterou tato verze nepřečte
(typicky ji zapsala novější aplikace, třeba nový druh aktivity), čtení přeskočí a započítá
(`BackupArchive.read`, `skippedEntries`) a hráč dostane zprávu, ať aplikaci aktualizuje a zálohu obnoví
znovu; obnova jen doplňuje, takže druhá obnova přidá zbytek. Dřív jedna taková položka shodila celou obnovu
a deník posilovny, kamerové testy nebo měření z váhy se při chybě tiše vynechaly.
Na iPhonu je soubor navíc zabalený v LZFSE (`FBZ1`).
Sekce 8 (záznam aktivit), 9 (odmítnuté návrhy poločasu) a 10 (fotka na kartě hráče: bajt příznaku
„vyříznutá“ + PNG/JPEG) přibyly ve verzi formátu 1: starší aplikace je přeskočí, starší záloha bez nich se
obnoví jako dřív. Při obnově vyhrává fotka, která už je v telefonu.

## Automatická záloha do iCloud Drive (připravená, zatím vypnutá)

`iOSApp/BackupViews.swift` → `CloudBackup`: 30 s po každé změně tréninků zapíše `Latest.footballbuddy`
do iCloud Drive složky aplikace a na úvodní obrazovce i v Nastavení nabídne „Restore from iCloud backup“.
Bez iCloud entitlementu vrací `FileManager.url(forUbiquityContainerIdentifier:)` `nil`, takže dnes nedělá nic;
zálohu ani nesestaví (dřív při tom 30 s po každém spuštění a každé změně přečetla všechny tréninky). Když složka existuje, hlavní vlákno načte bajty vždy jen jednoho tréninku; dekódování, kódování zálohy a zápis běží mimo něj (PERFORMANCE.md V5). Zálohu nad limitem čtení (64 MiB) nezapíše, aby nepřepsala poslední použitelnou.

Až přejdou data iPhonu na SwiftData + CloudKit (samostatná větev `feature/swiftdata`), budou se zařízení
na stejném Apple ID synchronizovat sama. **Pro zdravotní data to po V1 neplatí** (viz Stav nahoře). Záloha do iCloud Drive pak zůstane jen jako pojistka pro čistou
instalaci a jako soubor, který jde zkopírovat na jiný účet.

### Proč je vypnutá

Bezplatný „Personal Team“ v Xcode iCloud nepodporuje; Xcode hlásí „Personal development teams do not
support the iCloud and Push Notifications capabilities“. Potřeba je placený Apple Developer Program.
Zdroje: [Apple Developer Forums (Quinn, DTS)](https://developer.apple.com/forums/thread/675512) – osobní tým
nepodporuje všechny capability, přehled je na stránce Advanced App Capabilities;
[blog G. Beeming, 10/2025](https://gordonbeeming.com/blog/2025-10-15/solving-xcode-provisioning-profile-and-capability-errors);
[issue s přesným textem chyby](https://github.com/Jabulile1704/Zaka/issues/17).
Oficiální tabulku [Supported capabilities](https://developer.apple.com/support/app-capabilities/) se mi
nepodařilo strojově přečíst (zaškrtnutí ve sloupcích); ověř v prohlížeči řádky „iCloud: iCloud documents“
a „iCloud: CloudKit“.

Kdyby se entitlement přidal už teď, build na vlastní iPhone s bezplatným účtem by se nepodepsal.

### Jak zapnout (po zakoupení Apple Developer Programu)

1. developer.apple.com → Identifiers → App ID `app.footballbuddy.player` → zapnout iCloud a vytvořit
   kontejner `iCloud.app.footballbuddy.player`.
2. Do `project.yml`, cíl `iOSApp`:

```yaml
    entitlements:
      path: iOSApp/iOSApp.entitlements
      properties:
        com.apple.developer.healthkit: true
        com.apple.developer.healthkit.access: []
        # iCloud: zálohy v iCloud Drive (CloudDocuments) a SwiftData sync (CloudKit)
        com.apple.developer.icloud-services: [CloudDocuments, CloudKit]
        com.apple.developer.icloud-container-identifiers: [iCloud.app.footballbuddy.player]
        com.apple.developer.ubiquity-container-identifiers: [iCloud.app.footballbuddy.player]
    info:
      properties:
        # volitelné: složka „Football Buddy“ viditelná v aplikaci Soubory
        NSUbiquitousContainers:
          iCloud.app.footballbuddy.player:
            NSUbiquitousContainerIsDocumentScopePublic: true
            NSUbiquitousContainerName: Football Buddy
            NSUbiquitousContainerSupportedFolderLevels: None
```

Názvy klíčů entitlementů odpovídají dokumentaci Apple (iCloud Services Entitlement,
iCloud Container Identifiers, Ubiquity Container Identifiers); obsah stránek se mi nepodařilo
strojově načíst, před zapnutím je ověř v Xcode (Signing & Capabilities → iCloud vygeneruje stejné klíče).

3. Pozor: automatická kopie dnes obsahuje i HRV, tep, spánek a dotazníky. Před zapnutím z ní zdravotní data vynechat, jinak narazí na 5.1.3(ii) a 3.3.3(D) (Stav nahoře). Na zařízení ověřit: po novém tréninku vznikne v iCloud Drive `Football Buddy/Latest.footballbuddy`;
   na druhém iPhonu se stejným Apple ID nabídne úvodní obrazovka „Restore from iCloud backup“.
4. Upravit texty, které dnes slibují, že data iPhone neopustí (seznam v docs/PRIVACY.md, kap. 6), a doplnit
   privacy manifest a štítky soukromí v App Store Connect.

## SwiftData a CloudKit (synchronizace mezi zařízeními)

**Po V1 platí jen pro nezdravotní data.** Zdravotní modely (ranní dotazník, HRV, klidový tep, spánek, deník bolesti, váha a měření, série tepu a zóny z tréninků) by musely ležet v lokální konfiguraci (`cloudKitDatabase: .none`), ostatní by se synchronizovaly; kompromis: na druhém zařízení by chyběl tep a připravenost a po přeinstalaci by je vrátila jen ruční záloha nebo znovu načtení z Apple Zdraví (rešerše 12/2026, téma 18, kap. 3.12). Dnes se nic nesynchronizuje.

Data iPhonu leží ve SwiftData (`iOSApp/Persistence`), zatím jen lokálně:
`Persistence.cloudKitDatabase = .none`. Modely jsou připravené na CloudKit, synchronizace se zapne
jedním přepínačem po kroku 2 výše.

### Pravidla CloudKitu, která modely dodržují

- Žádné `@Attribute(.unique)`: CloudKit unikátnost vynutit neumí. Jeden řádek na trénink, den nebo zápas
  hlídají úložiště (`SwiftDataStores.swift`). Duplicity, které synchronizace může doručit, při čtení
  i zápisu slučují: nechají nejnovější podle `updatedAt`.
- Každý atribut má výchozí hodnotu nebo je volitelný.
- Žádné vztahy (relationships), takže pravidla pro volitelné a inverzní vztahy a zákaz `.deny` se nás netýkají.
- Záznam tréninku je `@Attribute(.externalStorage)`; CloudKit ho přenáší jako asset.

Zdroje: [Apple – Syncing model data across a person's devices](https://developer.apple.com/documentation/swiftdata/syncing-model-data-across-a-persons-devices)
(stránka se mi strojově nenačetla); pravidla cituji z [Hacking with Swift](https://www.hackingwithswift.com/quick-start/swiftdata/how-to-sync-swiftdata-with-icloud):
„You cannot use `@Attribute(.unique)` on any property you want to sync to CloudKit.“, „All properties must
either have default values or be marked as optional“, „All relationships must be marked optional.“;
dále [Fatbobman – Rules for Adapting Data Models to CloudKit](https://fatbobman.medium.com/rules-for-adapting-data-models-to-cloudkit-c5216000561e).

### Co se nesynchronizuje (záměrně)

V UserDefaults zůstává stav spojení s konkrétními hodinkami: potvrzené přenosy (`ackedSessions`) a nečitelné
přenosy (`failedTransfers`). Patří k páru telefon–hodinky, ne k hráči. Stejně tak hodnocení náročnosti, která
ještě čekají na zápis do Apple Zdraví v tomto telefonu (`pendingHealthEfforts`).

### Zapnutí synchronizace (po kroku 1–2 výše)

1. Do `project.yml`, cíl `iOSApp`, navíc: `info.properties.UIBackgroundModes: [remote-notification]`
   (tichý push, kterým CloudKit hlásí změny) a entitlement `aps-environment: development`
   (pro vydání `production`).
2. `iOSApp/Persistence/Persistence.swift`:
   `static let cloudKitDatabase: ModelConfiguration.CloudKitDatabase = .private("iCloud.app.footballbuddy.player")`
   (nebo `.automatic`, který vezme první kontejner z entitlementů).
3. Na dvou zařízeních se stejným Apple ID ověřit, že se tréninky, dotazník, HRV, rozpis, rozcvičky
   a nastavení objeví na obou (po V1 jen ty, které nejsou zdravotní data: dotazník a HRV ne, tréninky bez tepu ano); v CloudKit Dashboard zkontrolovat záznamy `CD_SessionEntity` atd.
4. Před vydáním v CloudKit Dashboard nasadit schéma do produkce („Deploy Schema Changes“). Další změny
   schématu pak smějí jen přidávat (nový volitelný atribut nebo entitu), nic nemazat ani nepřejmenovávat.

### Migrace ze starého úložiště

Při prvním spuštění nové verze `LegacyMigration` zkopíruje tréninky z `Application Support/Sessions`
a nastavení, dotazníky, HRV, rozpis a rozcvičky z UserDefaults. Ukládá jednou na konci; při chybě vrátí
vše zpět a aplikace pro to spuštění použije staré úložiště. Hotovo si zapíše do UserDefaults
(`persistence.swiftData.migrated.v1`) až po úspěšném uložení. Opakovaný běh nic nezduplikuje. Stará data
nemaže; odstranit je má až některá další verze. „Smazat všechna data“ je ale smaže (soubory i klíče
v UserDefaults), stejně jako záložní úložiště níže, které se ještě nesloučilo (`Persistence.removeInactiveCopies`,
kontrola soukromí 2. 12. 2026). Jinak by smazané tréninky a dotazníky v telefonu zůstaly, nebo se při dalším
spuštění vrátily.

Když se SwiftData nepodaří otevřít **po** migraci (nepovedená migrace schématu, plný disk), staré úložiště
už je jen kopie z okamžiku migrace a co by do něj spuštění zapsalo, do SwiftData by se nikdy nedostalo –
včetně tréninku z hodinek, který telefon potvrdil a hodinky smazaly. Takové spuštění proto píše do
`FallbackStorage` (`Application Support/SessionsFallback` + UserDefaults `app.footballbuddy.player.fallback`,
příznak `persistence.fallback.pending`). Další spuštění, které SwiftData otevře, je přidá jako obnovu zálohy
(co už ve SwiftData je, vyhrává; nastavení zůstanou ze SwiftData), sloučeným tréninkům smaže verzi analýzy,
aby je aplikace přepočítala se vší historií, a záložní úložiště vyprázdní; když některý trénink nejde přečíst, jeho
soubor tam zůstane na další pokus. Hráč v takovém spuštění uvidí prázdnou aplikaci, nic ale neztratí. Deník bolesti
má vlastní úložiště a tohle se ho netýká.

Kdykoli aplikace neběží na SwiftData, drží nahoře hlášku, že data nešla otevřít a jsou dál v telefonu, a místo
úvodního nastavení ukáže rovnou záložky. „Smazat všechna data“ v ní říká, že smaže i neotevřená data, a smaže i
SwiftData store. Trénink z hodinek telefon nepotvrdí, pokud by ho neměl kde udržet (jen paměť, nebo staré
úložiště po migraci, které už nikdo neslučuje).

Když se uložení nepovede (plný disk), aplikace ukazuje „Neuloženo. Uvolni místo v iPhonu.“, dokud se další uložení
nepodaří (`SaveStatus`). Řádky dotazníků a rozpisu, které tato verze nepřečte, žádné uložení nemění ani nemaže,
a nečitelný deník bolesti se odloží pod `painLog-unreadable`.

Záznam doplňkových aktivit a odmítnuté návrhy poločasu byly do 11/2026 jen v UserDefaults. Druhý krok
(`LegacyMigration.moveListsIfNeeded`, příznak `persistence.swiftData.migrated.lists.v2`) je jednou přesune
do SwiftData jako řádky `SettingsEntity` s klíči `activityLog` a `dismissedHalfTimeSplits` (bez změny schématu);
co už ve SwiftData je, vyhrává.

Tyto bloky (deník aktivit, posilovna, video testy, nastavení) se čtou po položkách: položku, kterou tato verze nepřečte
(zapsala ji novější), vynechá a zbytek zůstane. Blok, který se nepřečte vůbec, i blok s vynechanou položkou se před
prvním přepsáním zkopíruje pod klíč `<klíč>-unreadable` (první kopie zůstává).

## K rozhodnutí

1. **Automatická kopie v iCloud Drive se přepíše dřív, než ji hráč obnoví (k rozhodnutí):** Na novém iPhonu
   stačí jeden trénink (třeba ten, který hodinky ještě neposlaly) a za 30 s nahradí `Latest.footballbuddy`
   malá záloha nového telefonu; úplná záloha ze starého iPhonu tím zmizí. Naopak „Smazat všechna data“
   kopii nezmění (bez tréninků se nezapisuje), takže smazaná data v iCloudu zůstanou. Doporučení: soubor pro
   každé zařízení zvlášť (`Latest-<zařízení>.footballbuddy`), obnovu nabízet z nejnovějšího souboru jiného
   zařízení a po „Smazat všechna data“ kopii tohoto zařízení smazat. Dnes je kopie vypnutá (P3), nic se neděje.
2. **Zdravotní data v automatické kopii (k rozhodnutí):** Deník bolesti automatická kopie vynechává, ale
   měření z váhy (se zapnutou volbou „Zahrnout do záloh“), HRV, tep, spánek a dotazníky by šly samy do
   iCloud Drive, i když text volby mluví o záložních souborech; to naráží na 5.1.3(ii) a 3.3.3(D) (Stav nahoře).
   Doporučení rešerše: z automatické kopie vynechat všechna zdravotní data, nebo ji nechat vypnutou. Po V1
   (19. 12. 2026) zůstává kopie vypnutá a záloha je ruční soubor, v něm zdravotní data zůstávají.
