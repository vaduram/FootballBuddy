# iCloud: synchronizace dat iPhonu přes SwiftData a CloudKit

Stav: data iPhonu leží ve SwiftData (`iOSApp/Persistence`), zatím jen lokálně (`Persistence.cloudKitDatabase = .none`). Modely jsou připravené na CloudKit, synchronizace se zapne jedním přepínačem a nastavením účtu.

## Proč to zatím nejde zapnout

iCloud (CloudKit) je schopnost jen pro placený Apple Developer Program (99 USD/rok). S bezplatným osobním týmem v Xcode ji nelze zapnout. Apple to uvádí v tabulce [Supported capabilities (iOS)](https://developer.apple.com/help/account/reference/supported-capabilities-ios/) (sloupce podle typu členství; zaškrtnutí jsem na stránce sám neviděl, potvrzují to [Flavio Copes](https://flaviocopes.com/apple-developer-free-vs-paid/) a [návod k podepisování s bezplatným týmem](https://zudo-tauri-wisdom.takazudomodular.com/docs/mobile/ios-signing-free-team/)). Kdyby se entitlement přidal dřív, build na vlastní telefon s bezplatným účtem by se nepodepsal.

## Pravidla CloudKitu, která modely dodržují

- Žádné `@Attribute(.unique)`: CloudKit unikátnost vynutit neumí. Jeden řádek na sezení, den nebo zápas hlídají úložiště (`SwiftDataStores.swift`) a duplicity, které synchronizace může doručit, slučují (nechají nejnovější podle `updatedAt`).
- Každý atribut má výchozí hodnotu nebo je volitelný.
- Žádné vztahy (relationships), takže pravidla pro volitelné vztahy, inverzní vztahy a zákaz `.deny` se nás netýkají.
- Velký záznam tréninku je `@Attribute(.externalStorage)`; CloudKit ho přenáší jako asset.

Zdroje: [Apple – Syncing model data across a person's devices](https://developer.apple.com/documentation/swiftdata/syncing-model-data-across-a-persons-devices) (stránka se mi nenačetla, pravidla cituji z [Hacking with Swift](https://www.hackingwithswift.com/quick-start/swiftdata/how-to-sync-swiftdata-with-icloud): „You cannot use `@Attribute(.unique)` on any property you want to sync to CloudKit.“, „All properties must either have default values or be marked as optional“, „All relationships must be marked optional.“) a [Fatbobman – Rules for Adapting Data Models to CloudKit](https://fatbobman.medium.com/rules-for-adapting-data-models-to-cloudkit-c5216000561e).

## Co se nesynchronizuje (záměrně)

V UserDefaults zůstává stav spojení s konkrétními hodinkami: potvrzené přenosy (`ackedSessions`) a nečitelné přenosy (`failedTransfers`). Patří k páru telefon–hodinky, ne k hráči.

## Jak synchronizaci zapnout (po pořízení Apple Developer Programu)

1. V developer účtu vytvořit CloudKit kontejner `iCloud.com.martin.footballbuddy`.
2. V `project.yml` u cíle `iOSApp`:

   ```yaml
   info:
     properties:
       UIBackgroundModes: [remote-notification]   # tichý push, kterým CloudKit hlásí změny
   entitlements:
     properties:
       com.apple.developer.icloud-container-identifiers: [iCloud.com.martin.footballbuddy]
       com.apple.developer.icloud-services: [CloudKit]
       aps-environment: development               # pro vydání: production
   ```

3. V `iOSApp/Persistence/Persistence.swift`: `static let cloudKitDatabase: ModelConfiguration.CloudKitDatabase = .private("iCloud.com.martin.footballbuddy")` (nebo `.automatic`, který vezme první kontejner z entitlementů).
4. Na dvou zařízeních se stejným Apple ID ověřit, že se tréninky, dotazník, HRV, rozpis a nastavení objeví na obou; v CloudKit Dashboard zkontrolovat záznamy `CD_SessionEntity` atd.
5. Před vydáním v CloudKit Dashboard nasadit schéma do produkce („Deploy Schema Changes“). Další změny schématu pak smějí jen přidávat (nový volitelný atribut nebo entitu), nic nemazat ani nepřejmenovávat.

## Migrace ze starého úložiště

Při prvním spuštění nové verze `LegacyMigration` zkopíruje tréninky z `Application Support/Sessions` a nastavení, dotazníky, HRV, rozpis a rozcvičky z UserDefaults. Ukládá jednou na konci; při chybě vrátí vše zpět a aplikace pro to spuštění použije staré úložiště. Hotovo si zapíše do UserDefaults (`persistence.swiftData.migrated.v1`) až po úspěšném uložení. Opakovaný běh nic nezduplikuje. Stará data nemaže; odstranit je má až některá další verze.
