# Backend pro komunitu a zálohy: Apple teď, AWS nebo jiný poskytovatel později?

Rešerše 29. 11. 2026. Všechny zdroje jsem četl 29. 11. 2026. Nic se neprogramovalo a žádný účet
(Apple, AWS ani jiný) se nezakládal ani neměnil. Ceny a limity se často mění, před rozhodnutím je
znovu ověř.

**Značky:**

- **[ofic.]** oficiální stránka poskytovatele,
- **[3. str.]** třetí strana: blog, fórum nebo kalkulačka, která přebírá ceník,
- **[odvozeno]** můj výpočet nebo úvaha,
- **jistota** vysoká / střední / nízká.

Ceny nechávám v měně zdroje: USD, u Hetzneru EUR bez DPH. Číslo, které jsem nenašel, je
označené „nenalezeno“ a nedopočítávám ho.

## Shrnutí

1. **Apple Developer Program za 99 USD ročně zaplatíš v každém případě.** Bez něj aplikace nejde
   do App Store ani do TestFlightu. Poplatek nezávisí na počtu uživatelů. Za bezplatnou aplikaci bez
   prodeje digitálního obsahu Apple žádnou provizi nebere. [ofic., vysoká]
2. **CloudKit je v těch 99 USD.** Soukromá data hráče (tréninky, záloha, synchronizace mezi jeho
   zařízeními) se počítají do jeho vlastní iCloud kvóty. Tebe nestojí nic, ani při milionu
   uživatelů. [ofic., vysoká]
3. **Veřejnou databázi CloudKitu (komunitu) Apple nezveřejňuje.** Ceník ani limity dnes nejsou
   veřejné, řekl to inženýr Apple v lednu 2025.
   - Poslední oficiální čísla jsou z roku 2015: 40 požadavků za sekundu, k tomu +10/s na každých
     100 000 aktivních uživatelů, nejvýš 400/s.
   - Podle nich by špičky naší komunity při 1 milionu aktivních limit překročily.
   - Kolik by to stálo dnes, nevím. [ofic. 2015 + odvozeno; pro dnešek jistota nízká]
4. **Úzké hrdlo je dnes náš návrh, ne CloudKit.** Kód stahuje kvůli mediánům soutěží všechny
   sdílející hráče a na každého posílá zvláštní dotaz.
   - Při 100 000 uživatelů by to bylo ~35 000 požadavků za sekundu, a to nezvládne žádný backend.
   - Řešení jsou souhrnné záznamy (žebříček, mediány), které počítá malý serverový job. CloudKit
     sám počítat na serveru neumí. [odvozeno, vysoká]
5. **Alternativy při 1 milionu aktivních za měsíc** (základní scénář z kap. 4, bez poplatku za
   přihlašování, měsíčně):

   | Řešení | Cena za měsíc | Co v ní je |
   |---|---|---|
   | Cloudflare | ~190 USD | |
   | AWS serverless | ~350–530 USD | z toho ~170 USD zálohy |
   | Firebase | ~350–530 USD | bez úložiště souborů, jeho cenu jsem neověřoval |
   | Hetzner VPS | ≥ 150 EUR | plus úložiště a hodně vlastní práce |

   - **Největší položka je placená správa uživatelů:** Cognito, Firebase Identity Platform nebo
     Supabase přidají 2,9–15 tisíc USD měsíčně.
   - Obejít se dá tak, že server přímo ověří token ze Sign in with Apple. Cognito identity pool
     to umí a je zdarma. [ofic. ceníky + odvozeno, střední]
6. **Cesta „Apple teď, jinde později“ existuje.**
   - Pomáhá, že hráč má vlastní náhodné UUID, ne iCloud ID. Veřejná data jdou celá vyexportovat
     serverovým klíčem.
   - Komplikuje to, že vlastnictví záznamů v CloudKitu je vázané na kontejner a že soukromá data
     vidí jen aplikace v telefonu.
   - **Soukromá data ale přesouvat nemusíš nikdy.** V iCloudu tě nic nestojí.
7. **Doporučení po fázích:**
   - **Teď:** nic na serveru.
   - **Kamarádi (10–100):** veřejná databáze CloudKitu, ale po opravě 7 problémů nalezených
     v dosud vypnutém kódu.
   - **Růst:** komunitu přesunout na vlastní backend v EU (AWS Frankfurt, případně Supabase), až to
     ukážou data z CloudKit Console. Soukromá data nechat v iCloudu.
8. **Rozhodnout teď:**
   - Bude do 1–2 let Android nebo web? Pokud ano, komunitu rovnou mimo Apple.
   - Levná příprava bez serveru: rozhraní komunity do AppCore, souhrny místo stahování všech hráčů,
     trvalé UUID hráče.

## 1. Co je dnes v kódu (stav `main` 5191f20)

### 1.1 Hotové

- **Datový model v AppCore** (`Packages/AppCore/Sources/AppCore/Community.swift`):
  - `PlayerShareProfile`: náhodné stabilní UUID, `#přezdívka`, krátké ID `FB-XXXXXX`, země,
    soutěž, klub, pozice, volby sdílení a čas souhlasu.
  - `SharedWeekStats`: týdenní součty bez tepu a zvlášť součty zápasů.
  - Dál `FollowGraph`, `LeagueComparison` a `LeagueLevels` (mediány soutěží od 5 hráčů,
    `docs/research/LEAGUE_LEVELS.md`).
- **Rozhraní `CommunityService`** leží v `iOSApp/Community/CommunityService.swift`, tedy
  **v aplikaci, ne v AppCore**. Operace:
  - `publish(profile)`, `publish(weeks)`,
  - `group(groupKey, since)`, `competitions(since)`,
  - `search`, `profiles`, `weeks(of:)`,
  - `graph(for:)`, `save(graph)`, `deleteAll`.
- **Dvě implementace:**
  - `InMemoryCommunityService` pro demo a testy,
  - `CloudKitCommunityService`: veřejná databáze kontejneru `iCloud.com.martin.footballbuddy`,
    vypnutá přepínačem `isEnabled = false`.
- **Načtení komunity** (`CommunityModel.refresh()` v `iOSApp/Community/CommunityModel.swift`)
  postupně stáhne:
  1. vlastní soutěž,
  2. **všechny soutěže kvůli mediánům**,
  3. graf sledování,
  4. profily,
  5. týdny kamarádů.
- **Vlastní data hráče** (`docs/ICLOUD.md`):
  - SwiftData jsou připravená na soukromou databázi CloudKitu, zatím vypnutou
    (`cloudKitDatabase = .none`).
  - Automatická záloha do iCloud Drive je připravená, ale bez placeného účtu nic nedělá.
  - Záloha do souboru `.footballbuddy` funguje už teď.
- **Týdenní výzvy zatím nejsou naprogramované.** Jsou jen návrhem v backlogu
  (`docs/research/COMPETITORS.md`, bod 10). Tento dokument s nimi počítá.

### 1.2 Co by po zapnutí CloudKitu nefungovalo nebo vadilo

Zjištěno čtením kódu, nic jsem neměnil. Problémy 3, 6 a 7 nejsou vázané na CloudKit: řešit se
musí na jakémkoli backendu.

**Stav 30. 11. 2026 (#256, větev `fix/community-dormant`):** body 1, 2, 3 a 7 opravené. Body 4 a 6
částečně: klient smaže vše, co sám vytvořil, druhá strana po sobě uklidí a čtenář zahodí záznamy od cizího
účtu i nemožné hodnoty; úplný okamžitý výmaz a kontrolu možných hodnot dá jen serverový job. Bod 5 čeká
na rozhodnutí. Z kroku 0 v kap. 7.2 je hotové rozhraní v AppCore (bez výzev, které zatím nejsou),
souhrny v rozhraní, trvalé UUID a `schemaVersion`. Podrobnosti v `docs/COMMUNITY.md`.

| # | Problém | Proč vadí | Jistota |
|---|---|---|---|
| 1 | `graph(for:)` hledá `from == %@ OR to == %@` | CloudKit z logických spojek podporuje jen `AND` a `NOT`, `OR` není v seznamu podporovaných operátorů [A13]. Dotaz po zapnutí skončí chybou. Oprava: dva dotazy. | vysoká (oficiální tabulka operátorů) |
| 2 | `save(_ graph:)` ukládá všechny žádosti, i ty, které vytvořil někdo jiný | Veřejný záznam smí měnit jen jeho autor [A12]. Skončí chybou oprávnění. `docs/COMMUNITY.md` už navrhuje `FollowAnswer`. | vysoká |
| 3 | `group()` a `competitions(since:)` posílají jeden dotaz na každého hráče | Při růstu neprůchodné, výpočet v kap. 6.3 | vysoká [odvozeno] |
| 4 | `deleteAll` maže jen žádosti „od“ hráče | Žádosti a odpovědi, které o hráči vytvořili jiní, zůstanou a klient je smazat nesmí. Výmaz podle GDPR tak není úplný; potřeba je serverový job. | vysoká [odvozeno z modelu oprávnění] |
| 5 | `FollowRequest` má plánované čtení pro všechny přihlášené (Authenticated read) | Oprávnění platí pro celý typ záznamu, ne pro jednotlivý záznam (`docs/COMMUNITY.md`). Kdokoli přihlášený tak může dotazem zjistit, kdo koho sleduje, a graf sledování je osobní údaj. | střední–vysoká [odvozeno] |
| 6 | Server nic nekontroluje | Kterýkoli klient může zapsat smyšlené týdny („15 km za 90 minut“) a posunout mediány. Odfiltrovat to umí jen serverový job. | vysoká [odvozeno] |
| 7 | UUID hráče je jen v `UserDefaults` (`community.profile.v1`), v zálohách `.footballbuddy` není | Po přeinstalaci bez zálohy iPhonu dostane hráč nové UUID. Staré záznamy zůstanou bez vlastníka v aplikaci: v CloudKitu patří dál jeho iCloud účtu, ale aplikace je nenajde. | střední |

## 2. Co je fixní a co roste s uživateli: Apple

| Položka | Cena | Roste s uživateli? | Zdroj | Jistota |
|---|---|---|---|---|
| Apple Developer Program | „99 USD per membership year, or in local currency where available“ | ne | [A1] ofic. | vysoká |
| Distribuce (App Store, TestFlight) | Bez členství nejde. Bezplatný Personal Team: profily platí 7 dní, nejvýš 3 zařízení. | – | [A2] ofic. | vysoká |
| Provize App Store u bezplatné aplikace bez prodeje digitálního obsahu | 0 („85 % aplikací je zdarma a jejich vývojáři Apple neplatí nic“) | ne | [A3] ofic. | vysoká |
| EU: Core Technology Commission 5 % | Od 1. 10. 2026 jen z prodejů digitálního obsahu v aplikacích distribuovaných **mimo** App Store. Bezplatné aplikace v App Store se netýká. Potvrzeno na stránce Applu (https://developer.apple.com/support/dma-and-apps-in-the-eu/). Dále v EU od 1. 10. 2026: nákup přes Apple 26 % (15 % v Small Business Program), Core Technology Fee nahrazen, Initial Acquisition Fee a Store Services Fee zrušeny. | – | [A4] ofic. | střední až vysoká |
| Co je v členství navíc | 25 hodin Xcode Cloud měsíčně a 500 000 volání WeatherKit měsíčně (https://developer.apple.com/programs/whats-included/) | ne, do limitu | ofic. (výzkum 12/2026) | vysoká |
| Push (APNs) | Bez poplatku za zprávu | ne | [A26] fórum s citací starší dokumentace Apple | střední |
| CloudKit, **soukromá** databáze | Pro vývojáře 0. Data se počítají do iCloud kvóty uživatele; když dojde, CloudKit vrátí `quotaExceeded`. | pro tebe ne | [A5][A10][A11] ofic. | vysoká |
| CloudKit, **veřejná** databáze | „up to 1PB of free storage for each app“. Ceník nad bezplatný rámec Apple nezveřejňuje. | bezplatný rámec roste s aktivními uživateli (podle čísel z 2015) | [A1][A5][A6] | vysoká, že ceník není veřejný; nízká, že čísla z 2015 platí dnes |

**Poslední oficiální čísla k veřejné databázi** (WWDC 2015, přednáška 704 [A6]):

| Zdroj | Na začátku | Přírůstek | Strop zdarma | Cena nad rámec (2015) |
|---|---|---|---|---|
| Úložiště souborů (assets) | 10 GB | +250 MB na uživatele | 1 PB | 0,03 USD/GB měsíčně |
| Databáze | 100 MB | +2,5 MB na uživatele | 10 TB | 3 USD/GB měsíčně |
| Přenos dat | 2 GB měsíčně | +50 MB na uživatele měsíčně | 200 TB | 0,10 USD/GB |
| Požadavky | 40 za sekundu | +10/s na každých 100 000 uživatelů | 400/s | 100 USD za každých dalších 10/s |

Co k tomu Apple tehdy řekl:

- Limit požadavků je „actually a throttle limit“: při překročení CloudKit požadavky přibrzdí.
- „push is free“.
- „if your application on average uses less per user that we give you, it still costs you nothing“.

**Od roku 2015 se to změnilo:**

- Kalkulačka zmizela z webu Apple nejpozději v roce 2021 [A7, 3. str.].
- Inženýr Apple v lednu 2025 odpověděl: „Regarding CloudKit public database, we currently don't
  have the pricing information available to public“ [A5, ofic.].
- Kdo je „aktivní uživatel“, Apple v přepisu z 2015 nedefinuje. Odpovědi na fóru se rozcházejí:
  16 nebo 18 měsíců od posledního přístupu [A27, 3. str., nízká].
- Skutečné limity svého kontejneru má vývojář vidět v CloudKit Console v sekci Telemetry / Usage
  [3. str., fórum]. Bez účtu jsem to ověřit nemohl.

**Co se stane nad limity** (oficiální dokumentace chyb):

- **Úložiště veřejné databáze:** chyba `quotaExceeded`: „Your app's container doesn't have enough
  storage. Individual users can't do anything about this, but you can go to the CloudKit
  Dashboard…“ [A10].
- **Příliš mnoho požadavků:** chyba `requestRateLimited`, `zoneBusy` nebo `serviceUnavailable`
  s klíčem `CKErrorRetryAfterKey`, tedy počtem sekund, po kterých to jde zkusit znovu [A9].
- **Velká dávka:** chyba `limitExceeded`. Apple pro dávky uvádí: „The server can change its limits
  at any time, but the following are general guidelines: 400 items (records or shares) per
  operation, 2 MB per request (not counting asset sizes)“. Aplikace má dávku rozpůlit [A8].
- **Jestli a kolik Apple za překročení účtuje, nevím.** Jeden vývojář v roce 2021 psal, že
  o účtování nadlimitu neví [A7, 3. str., nízká].

## 3. CloudKit: co umí a co ne pro naše funkce

| Funkce | Jak v CloudKitu | Limit nebo háček | Zdroj |
|---|---|---|---|
| Profil a `#přezdívka` | Veřejný záznam `Player`: kdokoli čte, přihlášený vytváří, mění jen autor | Unikátnost přezdívky vynutit nejde. Oprávnění se nastavují jen pro celý typ záznamu. | [A12], `docs/COMMUNITY.md` |
| Hledání hráče | `handleKey BEGINSWITH`, `shortID ==` | `BEGINSWITH` rozlišuje velikost písmen (kód ukládá malá, takže v pořádku). `OR` nejde, fulltext jen tokenizovaný (`self CONTAINS`). | [A13] |
| Žebříček soutěže | Dotaz na hráče skupiny a jejich týdny | **Server nic nesčítá:** dotaz vrací záznamy, ne součty ani mediány. Buď klient stáhne všechny, nebo čte souhrnný záznam připravený serverem. | [A13][A17] |
| Mediány soutěží (od 5 hráčů) | Dnes klient stáhne všechny hráče | Při růstu je potřeba **serverový job se server-to-server klíčem**: přečte veřejnou databázi a zapíše záznamy `CompetitionMedians`. Klíč jedná „as the developer who created the key“, takže záznamy patří vývojáři a klient je nepřepíše. | [A19][A20] + odvozeno |
| Kamarádi (žádost → schválení) | `FollowRequest` + `FollowAnswer` ve veřejné databázi, upozornění přes `CKQuerySubscription` na `to == já` | Odpověď nesmí přepsat cizí záznam. Čtení pro všechny přihlášené odhalí celý graf (kap. 1.2, bod 5). | [A16] |
| Data jen pro kamarády | Sdílená zóna (`CKShare`) ze soukromé databáze hráče | Nejvýš 100 účastníků na sdílení a každý musí mít iCloud. Přijetí sdílení odkazem je jiný postup než „žádost → schválení“. | [A22] |
| Týdenní výzvy | Definice výzvy ve veřejné databázi (zapisuje vývojář), pokrok hráče jako jeho vlastní záznam. Žebříček kamarádů jedním dotazem `playerID IN {…}`. | Žebříček všech účastníků výzvy je zase souhrn od serveru. | [A13] + odvozeno |
| Push | Odběry změn (subscriptions) jsou zdarma. Notifikace se slučují, takže se nedá spoléhat na jejich obsah. | Riziko „thundering herd“: po jednom pushi všichni stahují naráz a CloudKit je přibrzdí. | [A16][A27] |
| Záloha a synchronizace vlastních dat | SwiftData + soukromá databáze, k tomu soubor v iCloud Drive | Jde z kvóty hráče a vývojář data nevidí. Hráč s plným iCloudem dostane chybu synchronizace. | [A11][A12] |
| Web | CloudKit JS: veřejná i soukromá databáze z webové stránky | – | [A20] |
| Android | Žádné SDK, jen REST rozhraní CloudKit Web Services | Přihlášení Apple ID na Androidu přes web jsem neověřoval, nedoporučuji to | [A19] + odvozeno, nízká |
| Export dat | **Veřejná databáze:** server-to-server klíč (REST, podpis ECDSA, každý podpis platí 10 minut). **Soukromá:** jen z aplikace v telefonu. | Podmínky EU Data Act (výpověď 2 měsíce, přechod do 30 dnů) platí jen pro **organizace se sídlem v EU** a jen pro veřejná data [A21]. Jednotlivec může exportovat sám. | [A19][A21] |

**Další oficiální limity:**

- Záznam smí mít nejvýš **1 MB** bez assetů [A14].
- Veřejná databáze má **jen výchozí zónu**, vlastní zóny v ní vytvořit nejde [A15].
- **Odběr změn celé databáze** (database subscription) ve veřejné databázi nejde [A16].
  `CKSyncEngine` se pro veřejnou databázi nepoužívá [A18]. Rozdílová synchronizace veřejných dat
  tedy chybí: jen dotazy a odběry změn podle dotazu.
- Dotaz prohledává vždy jen jednu zónu. Kolik záznamů vrátí najednou, určuje CloudKit podle
  podmínek [A17].
- Veřejnou databázi jde číst i bez iCloud účtu, zápis účet vyžaduje [A11].

**Kde data leží:**

- Infrastruktura CloudKitu podléhá právu zemí EU a USA. Data jsou šifrovaná a klíče jsou
  v datových centrech Apple v USA [A21, ofic.].
- Samostatnou smlouvu o zpracování (DPA) pro CloudKit jsem nenašel. Důležitější je, co říká
  licenční smlouva (DPLA, aktualizovaná 29. 10. 2026), oddíl 3.3.3(D): bez písemného svolení
  Applu se přes iCloud ani CloudKit nesmí vytvářet, přijímat, uchovávat ani přenášet citlivé
  zdravotní informace s vazbou na osobu. Znění je širší než HIPAA. Apple veřejně neřekl,
  jestli to platí i pro soukromou databázi CloudKitu. Totéž říká pravidlo App Review
  5.1.3(ii) („may not store personal health information in iCloud“) [DPLA, ofic.:
  https://developer.apple.com/support/terms/apple-developer-program-license-agreement/].
  *Jistota: střední.*

**Rozhodnutí Martina (19. 12. 2026, V1):** zdravotní data (ranní HRV, dotazníky, tréninky s tepem)
zůstávají jen v zařízení; do CloudKitu a iCloudu jdou jen nezdravotní data. Záloha je ruční
(soubor `.footballbuddy`). K tomu písemný dotaz Applu, zda je soukromá databáze CloudKitu pro
zdravotní data povolená. Komunita na veřejné databázi nesmí obsahovat nic zdravotního (ani
průměrný tep), jinak je potřeba vlastní backend.

**Externí služby (rozhodnutí V4, V5):**

- Open-Meteo je zdarma jen pro nekomerční použití. Předplatné nebo reklama znamená placený
  plán (dobrovolné dary jsou povolené). Zůstává, dokud je aplikace zdarma a nekomerční,
  s viditelnou atribucí „Weather data by Open-Meteo.com“ (licence CC BY 4.0). U placené verze
  přejít na WeatherKit (500 000 volání měsíčně je v členství).
- Veřejná instance Overpass není backend pro aplikace: je pro komunitu OSM (zásada zhruba
  10 000 dotazů a 1 GB denně na uživatele). Pro TestFlight stačí, před veřejným vydáním ji
  nahradit (mezipaměť a jiný poskytovatel, vlastní instance nebo jen ruční hřiště).
  Atribuce „© OpenStreetMap contributors“ je povinná.

## 4. Modelový provoz: předpoklady

Všechny náklady v kap. 5 vycházejí z této tabulky. **Všechna čísla jsou moje předpoklady
[odvozeno]**, ne naměřená data. Jsou dva scénáře:

- **Z – základní:** běžný hráč,
- **V – vysoký:** aktivní hráč, víc otevření aplikace, plus IMU okna kolem kopů.

**Na jednoho aktivního uživatele za měsíc:**

| Položka | Z | V | Odkud |
|---|---|---|---|
| Načtení komunity | 30 (1× denně) | 90 (3× denně) | předpoklad |
| Volání API na jedno načtení | 4: žebříček soutěže, mediány země, graf + týdny kamarádů, výzva | 4 | návrh se souhrnnými záznamy, kap. 6.3 |
| Čtení položek databáze na jedno načtení | ~25 | ~25 | 1 žebříček, 1–3 mediány, ~10 hran grafu, ~10 souhrnů kamarádů, 2 výzva |
| Zaznamenané tréninky a zápasy | 12 | 20 | ~3 týdně |
| Zápisy | ~30: na záznam týden + pokrok výzvy, k tomu ~3 profil/žádosti | ~45 | |
| Volání API pro zápis | 15 | 25 | týden a výzva v jednom volání |
| Záloha vlastních dat (jen mimo Apple) | 12 × 30 KB = 0,36 MB | 20 × 0,3 MB = 6 MB | GPS + tep po kompresi ~25–33 KB na zápas, IMU okna ~1 MB na zápas (`docs/research/STORAGE_TRANSFER_BATTERY.md`) |
| Stažená data | 30 × 15 KB ≈ 0,5 MB | ≈ 1,5 MB | souhrnné dokumenty ~15 KB |
| **Volání API celkem** | **~150** | **~400** | 120 + 15 + 12 / 360 + 25 + 20 |

**Celkem podle počtu aktivních uživatelů za měsíc (MAU):**

| | 1 000 MAU | 100 000 MAU | 1 000 000 MAU |
|---|---|---|---|
| Volání API za měsíc Z / V | 150 tis. / 400 tis. | 15 mil. / 40 mil. | 150 mil. / 400 mil. |
| Průměr za sekundu Z / V (měsíc = 2 592 000 s) | 0,06 / 0,15 | 5,8 / 15 | 58 / 154 |
| **Špička za sekundu** Z / V (5× průměr: večery a víkendy po zápasech) [odvozeno] | 0,3 / 0,8 | 29 / 77 | 290 / 770 |
| Čtení položek za měsíc Z / V | 0,75 mil. / 2,25 mil. | 75 mil. / 225 mil. | 750 mil. / 2,25 mld. |
| Zápisy za měsíc Z / V | 30 tis. / 45 tis. | 3 mil. / 4,5 mil. | 30 mil. / 45 mil. |
| Úložiště záloh po 12 měsících Z / V | 4,3 GB / 72 GB | 430 GB / 7,2 TB | 4,3 TB / 72 TB |
| Stažená data za měsíc Z / V | 0,5 GB / 1,5 GB | 50 GB / 150 GB | 500 GB / 1,5 TB |

**Přepočet mediánů a žebříčků:**

- Předpoklad: sdílí 30 % aktivních uživatelů a v soutěži je v průměru 15 sdílejících. To dává
  20 / 2 000 / 20 000 soutěží [odvozeno].
- **Denně:** přečte souhrny všech sdílejících a zapíše jeden dokument na soutěž. Při 1 milionu
  uživatelů to je 9 mil. čtení + 0,6 mil. zápisů měsíčně.
- **Každou hodinu** (zadání), v nejhorším případě, kdy se každou hodinu změní všechny soutěže:
  216 mil. čtení + 14,4 mil. zápisů měsíčně při 1 milionu.
- Mediány se počítají z 6 týdnů, takže **denní přepočet stačí** a dál počítám s ním. Hodinový je
  uvedený u cen jako rozdíl.

## 5. Náklady podle poskytovatele

### 5.1 Vstupní ceny

| Položka | Cena | Zdroj | Jistota |
|---|---|---|---|
| **AWS Cognito (user pool)** | Lite: 10 000 MAU zdarma, pak 0,0055 USD do 100 tis., 0,0046 do 1 mil., 0,00325 do 10 mil. Essentials (**výchozí pro nový pool**): 0,015 USD/MAU nad 10 000. | [W1][W4] ofic., horní pásma Lite [3. str.] | vysoká / střední |
| Cognito a Sign in with Apple | Platí se přímá sazba: sociální přihlášení je „direct“. Zvlášť se platí jen SAML/OIDC. Lite sociální přihlášení umí. | [W1][W4] ofic. | vysoká |
| **Cognito identity pool** | „provided at no charge“. Sign in with Apple podporuje přímo (`appleid.apple.com`). | [W1][W3] ofic. | vysoká |
| AWS Lambda | 0,20 USD za 1 mil. volání, x86 0,0000166667 USD/GB-s. Zdarma měsíčně 1 mil. volání a 400 000 GB-s. Function URL bez příplatku. | [W6][W7] ofic.; Frankfurt [3. str.] | vysoká / střední–vysoká |
| API Gateway HTTP API | Frankfurt 1,20 USD za 1 mil. (US East 1,00) | [W9] ofic. US, Frankfurt [3. str.] | střední–vysoká |
| DynamoDB on-demand (Frankfurt) | 0,1525 USD za 1 mil. čtecích jednotek (1 jednotka = 4 KB silně konzistentně, eventuálně konzistentní čtení za polovinu), 0,7625 USD za 1 mil. zápisových jednotek (1 KB), 0,306 USD/GB měsíčně | [W11] ofic. (zlevnění 11/2024), Frankfurt [3. str.] | střední–vysoká |
| S3 Standard (Frankfurt) | 0,0245 USD/GB měsíčně, PUT 0,0054 USD / 1 000, GET 0,00043 USD / 1 000 | [W13] [3. str.] | střední–vysoká |
| Odchozí data z AWS | 100 GB měsíčně zdarma (za všechny služby), pak 0,09 USD/GB (Frankfurt). CloudFront má navíc 1 TB měsíčně zdarma. | [W15] ofic.; ceny [3. str.] | vysoká / střední–vysoká |
| Nový účet AWS (od 7/2025) | Kredit 100–200 USD, Free plan na 6 měsíců | [W16] ofic. | vysoká |
| **Firebase Auth s Identity Platform** | 50 000 MAU zdarma, pak 0,0055 USD (do 100 tis.), 0,0046 (do 1 mil.), 0,0032 (do 10 mil.) | [F1][F4] ofic. (stránka se nenačetla, přes výňatky) | vysoká pro pásma, střední pro zařazení Apple jako běžného poskytovatele |
| Firebase Auth bez Identity Platform | „Unlimited“ pro e-mail a sociální přihlášení. **Jestli ho nový projekt v 2026 ještě může používat, nenalezeno.** | [F2] ofic. | – |
| Firestore | Zdarma denně 50 tis. čtení a 20 tis. zápisů. europe-west3: 0,039 USD za 100 tis. čtení, 0,117 USD za 100 tis. zápisů. eur3: 0,06 / 0,18 USD. Každý dotaz stojí aspoň 1 čtení. Úložiště a odchozí data: **nenalezeno**. | [F5] ofic.; regionální ceny [3. str.] | střední |
| Cloud Functions (2. generace) | 2 mil. volání měsíčně zdarma, pak 0,40 USD za 1 mil., 0,000024 USD/vCPU-s. Vyžaduje tarif Blaze. | [F1] ofic.; CPU [3. str.] | vysoká / střední–vysoká |
| **Supabase** | Pro 25 USD měsíčně, 100 000 MAU v ceně, pak 0,00325 USD/MAU. Databáze 8 GB, pak 0,125 USD/GB. Odchozí data 250 GB, pak 0,09 USD/GB. Soubory 100 GB, pak 0,0213 USD/GB. Výkon: Small 15, Medium 60, Large 110, XL 210 USD (kredit 10 USD v ceně). | [S1] ofic. | vysoká |
| **Cloudflare Workers** | 5 USD měsíčně: 10 mil. požadavků + 30 mil. CPU-ms, pak 0,30 USD za 1 mil. požadavků a 0,02 USD za 1 mil. CPU-ms. Free: 100 000 požadavků denně. Odchozí data zdarma. | [C1] ofic. | vysoká |
| Cloudflare D1 | V placeném tarifu 25 mld. přečtených řádků a 50 mil. zapsaných řádků měsíčně, pak 0,001 / 1,00 USD za 1 mil. Úložiště 5 GB, pak 0,75 USD/GB. **Nejvýš 10 GB na databázi**, každá databáze zpracovává dotazy po jednom. | [C1][C2] ofic. | vysoká |
| Cloudflare R2 | 0,015 USD/GB měsíčně, zápisy (třída A) 4,50 USD za 1 mil., čtení (třída B) 0,36 USD za 1 mil. Zdarma 10 GB, 1 mil. A, 10 mil. B. Odchozí data zdarma. | [C3] ofic. | vysoká |
| **Hetzner Cloud** (Německo, bez DPH) | CPX02 (1 vCPU, 1 GB) 6,49 EUR; CPX12 11,99; CPX22 (2 vCPU, 4 GB) 19,99; CPX32 (4 vCPU, 8 GB) 35,99 EUR měsíčně. V EU 20 TB přenosu v ceně. V roce 2026 několikrát zdražil. | [H1][H2] ofic.; zdražení [3. str.] | vysoká / vysoká |

### 5.2 Výpočet

Všechno je **měsíčně, scénář Z**; V jen tam, kde mění pořadí. Ke každému řádku se přičítá
fixních **~8,25 USD měsíčně za Apple** (99 USD ročně), protože ten platíš u každé varianty.

#### CloudKit (veřejná databáze + soukromá databáze hráče)

**Úložiště a přenos** jsou podle čísel z 2015 hluboko pod bezplatným rámcem:

- Databáze komunity při 1 milionu uživatelů: 300 tis. sdílejících × ~27 KB ročně ≈ 8–10 GB.
  Rámec 100 MB + 2,5 MB × 1 mil. ≈ 2,5 TB.
- Přenos 0,5–1,5 TB měsíčně. Rámec 2 GB + 50 MB × 1 mil. ≈ 50 TB.

**Požadavky jsou to jediné, co může překročit rámec:**

| | 1 000 MAU | 100 000 MAU | 1 000 000 MAU |
|---|---|---|---|
| Rámec podle 2015 (40 + 10 na 100 tis.) | 40/s | 50/s | 140/s |
| Potřeba ve špičce Z / V | 0,3 / 0,8 | 29 / **77** | **290 / 770** |
| Nad rámec podle cen 2015 (100 USD za 10/s) | 0 | V: (77 − 50) / 10 × 100 ≈ 270 USD | Z: (290 − 140) / 10 × 100 = **1 500 USD**; V: (770 − 140) / 10 × 100 = **6 300 USD** |

- **Jestli si dnes jde kapacitu dokoupit a za kolik, nevím.** Bez dokoupení by CloudKit ve
  špičkách požadavky brzdil (chyba s `retryAfter`).
- Serverový job pro mediány (server-to-server klíč) běží jednou denně a stačí mu Lambda nebo
  Cloudflare Worker v bezplatném rámci [odvozeno].
- **Celkem:** ~8–10 USD měsíčně + neznámá cena za kapacitu ve špičkách při 1 milionu.

#### AWS serverless (Frankfurt): Lambda + DynamoDB + S3, přihlášení přes Sign in with Apple

Předpoklad pro Lambdu: 256 MB, 50 ms na volání [odvozeno].

Při **1 000 000 MAU, Z:**

| Položka | Výpočet | USD měsíčně |
|---|---|---|
| Lambda, volání | (150 mil. − 1 mil. zdarma) × 0,20 / 1 mil. | 30 |
| Lambda, výpočet | 150 mil. × 0,05 s × 0,25 GB = 1,875 mil. GB-s; minus 0,4 mil. zdarma; × 0,0000166667 | 25 |
| API Gateway HTTP (volitelné; s Function URL 0) | 150 mil. × 1,20 / 1 mil. | 0–180 |
| DynamoDB, čtení | (750 mil. + 9 mil. job) × 0,5 jednotky × 0,1525 / 1 mil. | 58 |
| DynamoDB, zápisy | 30,6 mil. × 0,7625 / 1 mil. | 23 |
| DynamoDB, úložiště | ~10 GB × 0,306 | 3 |
| S3, zálohy | 4 300 GB × 0,0245 (po roce provozu, roste lineárně) | 105 |
| S3, PUT | 12 mil. × 0,0054 / 1 000 | 65 |
| Odchozí data | (500 − 100) GB × 0,09 (přes CloudFront 0) | 0–36 |
| **Bez placené správy uživatelů** | identity pool nebo vlastní ověření tokenu Apple | **~345–525** |
| + Cognito Lite | 90 000 × 0,0055 + 900 000 × 0,0046 | +4 635 → **~4 980–5 160** |
| + Cognito Essentials (výchozí plán) | 990 000 × 0,015 | +14 850 → **~15 200–15 380** |
| Hodinový přepočet mediánů místo denního | +207 mil. čtení × 0,5 × 0,1525 / 1 mil. + 13,8 mil. zápisů × 3 jednotky × 0,7625 / 1 mil. | +16 + 32 ≈ **+48** |

**Ostatní velikosti:**

- **1 000 000 MAU, V:** bez správy uživatelů ~2 370–2 850 USD. Z toho **zálohy v S3 ~1 870 USD**
  (72 TB), tedy dvě třetiny až čtyři pětiny.
- **100 000 MAU, Z:**
  - bez správy uživatelů ~28–46 USD:
    - Lambda 3,
    - DynamoDB ~8,5,
    - S3 17,
    - API 0–18,
    - odchozí data 0,
  - s Cognito Lite ~525–540 USD,
  - s Essentials ~1 380–1 400 USD.
- **100 000 MAU, V:** ~220–270 USD bez správy uživatelů, z toho S3 ~190.
- **1 000 MAU:** méně než 1 USD (Z) a ~2 USD (V). Cognito je do 10 000 MAU zdarma.

Nezapočteno: **CloudWatch Logs** (cenu jsem neověřoval). Při 150 mil. volání a ~0,3 KB logu na
volání vznikne ~45 GB logů měsíčně [odvozeno].

#### Firebase (Auth + Firestore + Functions)

Klient čte Firestore přímo, přístup hlídají pravidla zabezpečení (security rules). Functions jen
na zápisy a job.

| | 1 000 MAU | 100 000 MAU | 1 000 000 MAU |
|---|---|---|---|
| Čtení Firestore (europe-west3 / eur3) | 0 (~25 tis. denně, pod 50 tis. zdarma) | 74 mil. × 0,039 / 100 tis. = 29 / 45 | 759 mil. → 296 / 455 |
| Zápisy | 0 | 2,5 mil. × 0,117 / 100 tis. = 3 / 4 | 30,6 mil. → 36 / 55 |
| Functions | 0 | 0 (1,5 mil. < 2 mil. zdarma) | 13 mil. × 0,40 / 1 mil. + ~0,57 mil. vCPU-s × 0,000024 ≈ 19 |
| **Bez poplatku za Auth** | **0** | **~32–50** | **~350–530** |
| Identity Platform | 0 | 50 000 × 0,0055 = 275 | 50 000 × 0,0055 + 900 000 × 0,0046 = 4 415 |
| **S Identity Platform** | **0** | **~310–325** | **~4 770–4 950** |

- **Nezapočteno: Cloud Storage pro zálohy**, cenu jsem neověřoval. Kdyby byla podobná S3, šlo by
  při 1 milionu o ~100–170 USD; to je **předpoklad, ne zjištěná cena**.
- Úložiště Firestore: cena nenalezena, objem ~10 GB.
- Scénář V při 1 milionu: čtení 2,26 mld. → 880–1 355 USD.

#### Supabase (Postgres + Auth + Storage)

| | 1 000 MAU | 100 000 MAU | 1 000 000 MAU |
|---|---|---|---|
| Tarif | Free 0 (pauza po týdnu bez aktivity, bez záloh) nebo Pro 25 | Pro 25 | Pro 25 |
| MAU nad 100 tis. | 0 | 0 | 900 000 × 0,00325 = **2 925** |
| Výkon databáze (velikost je můj odhad) | v ceně | Small–Medium 15–60 minus kredit 10 = 5–50 | Large–XL 110–210 minus kredit 10 = 100–200 |
| Odchozí data | 0 | 0 (50 GB < 250 GB) | (500 − 250) × 0,09 = 22,5 |
| Soubory (zálohy) | 0 | (430 − 100) × 0,0213 = 7 | (4 300 − 100) × 0,0213 = 89,5 |
| **Celkem** | **0–25** | **~37–82** | **~3 160–3 260** |

- Mediány spočítá jediný SQL dotaz s `percentile_cont` přímo v databázi, takže není potřeba
  zvláštní job.
- Scénář V při 1 milionu: ~4 800–5 000 USD, z toho zálohy ~1 530.

#### Cloudflare (Workers + D1 + R2, vlastní ověření tokenu Apple)

Předpoklad: 5 ms CPU na požadavek [odvozeno].

| | 1 000 MAU | 100 000 MAU | 1 000 000 MAU |
|---|---|---|---|
| Workers | Free 0 (potřeba ~5 tis. požadavků denně, limit 100 tis.) | 5 + (15 − 10) mil. × 0,30 + 45 mil. CPU-ms × 0,02 / 1 mil. ≈ 7,4 | 5 + 140 × 0,30 + 720 × 0,02 ≈ 61 |
| D1 | 0 | 0 | čtení ~1,5–3,8 mld. řádků (v ceně); zápisy 31–61 mil. → 0–11; úložiště (15 − 5) × 0,75 = 7,5 |
| R2 (zálohy) | 0 (4,3 GB < 10 GB) | 420 × 0,015 + 0,2 mil. × 4,50 ≈ 7,2 | 4 290 × 0,015 + 11 mil. × 4,50 / 1 mil. ≈ 114 |
| **Celkem** | **0** | **~15** | **~180–195** |

- Háček D1: **nejvýš 10 GB na databázi** a dotazy jedné databáze běží po jednom, Cloudflare uvádí
  až ~1 000 dotazů za sekundu při 1 ms na dotaz [C2]. Při 1 milionu uživatelů je proto potřeba data
  rozdělit do více databází, například po zemích.
- Přihlášení Cloudflare nedodává: Access je pro firemní týmy [C4].
- Scénář V při 1 milionu: ~1 330–1 380 USD, z toho R2 1 080.

#### Hetzner VPS + Postgres (vše vlastní)

| | 1 000 MAU | 100 000 MAU | 1 000 000 MAU |
|---|---|---|---|
| Servery | CPX02–CPX12: 6,49–11,99 EUR | CPX22–CPX32: 20–36 EUR | např. 2 aplikační + databáze + replika ≈ 4 × CPX32 ≈ 144 EUR [odvozeno] |
| Přenos | v ceně | v ceně | v ceně (0,5–1,5 TB < 20 TB) |
| Úložiště záloh mimo server | cena neověřena | 430 GB, cena neověřena | 4,3 TB, cena neověřena |
| **Celkem** | **~7–12 EUR** | **~20–36 EUR + úložiště** | **≥ 150 EUR + úložiště + hodně tvého času** |

Pozor: jeden zdroj uvádí, že Hetzner od 6/2026 omezuje zakládání serverů novým zákazníkům
[3. str., střední]. Ověřit.

### 5.3 Souhrn (USD měsíčně, scénář Z, bez fixních 8,25 USD za Apple)

| Řešení | 1 000 MAU | 100 000 MAU | 1 000 000 MAU | Co dominuje |
|---|---|---|---|---|
| CloudKit + malý job | 0 | 0 (V: špičky nad rámcem) | 0 + **neznámá cena špiček** (podle 2015: 1 500 Z / 6 300 V) | požadavky za sekundu |
| AWS, identity pool nebo vlastní ověření | < 1 | 28–46 | 345–525 | zálohy v S3, čtení DynamoDB |
| AWS + Cognito Lite | < 1 | 525–540 | 4 980–5 160 | Cognito (~90 %) |
| AWS + Cognito Essentials (výchozí) | < 1 | 1 380–1 400 | 15 200–15 380 | Cognito (~97 %) |
| Firebase bez Identity Platform | 0 | 32–50 + úložiště? | 350–530 + úložiště? | čtení Firestore |
| Firebase + Identity Platform | 0 | 310–325 | 4 770–4 950 | Auth |
| Supabase | 0–25 | 37–82 | 3 160–3 260 | MAU (~90 %) |
| Cloudflare | 0 | ~15 | 180–195 | zálohy v R2, požadavky |
| Hetzner | 7–12 EUR | 20–36 EUR + úložiště | ≥ 150 EUR + úložiště | tvůj čas |

**Co z toho plyne** [odvozeno]:

1. Při 1 milionu uživatelů rozhoduje **přihlašování** (2,9–15 tis. USD) a hned potom **zálohy**
   vlastních dat (ve scénáři V 1–1,9 tis. USD). Výpočet, databáze ani požadavky nejsou podstatné.
2. **Zálohy můžeš nechat v iCloudu hráče** i po přesunu komunity jinam. Řádek záloh pak zmizí:
   AWS při 1 milionu ~175–355 USD místo ~345–525.
3. Placené správě uživatelů se dá vyhnout, protože aplikace je jen pro Apple:
   - **Sign in with Apple** dává stabilní identifikátor (`sub`), který server ověří podpisem od
     Apple [A23][A29].
   - Cognito identity pool s Apple je zdarma [W1][W3].
   - Cena za to: méně hotových funkcí (správa uživatelů, skupiny) a víc vlastní odpovědnosti za
     zabezpečení.

### 5.4 Provoz, GDPR, závislost na poskytovateli

| | Práce s provozem | GDPR | Závislost |
|---|---|---|---|
| CloudKit | Žádné servery; job pro mediány je jen pár desítek řádků | Infrastruktura EU + USA, klíče v USA [A21]. DPA pro CloudKit jsem nenašel; zdravotní informace v CloudKitu zakazuje DPLA 3.3.3(D) bez písemného svolení Applu (kap. 3). Soukromá data vývojář nevidí [A12]. Výmaz: cizí záznamy smaže jen server. | **Vysoká**: klienti jen Apple a web (CloudKit JS), Android ne. Veřejná data jdou ven klíčem, soukromá jen přes aplikaci. |
| AWS | Střední: infrastruktura jako kód, IAM, monitoring, rozpočtové alarmy | Region Frankfurt. Standardní smluvní doložky (SCC) jsou v Service Terms a „apply automatically“ [W17]. European Sovereign Cloud běží od 15. 1. 2026 [W18]. | Střední: DynamoDB a Lambda mají vlastní API, data jdou snadno exportovat |
| Firebase | Nízká–střední | **„Firebase Authentication processes data exclusively in the United States“** [F8]. Firestore má region v EU. Smluvní podmínky zpracování jsou v podmínkách služby. | Středně vysoká: datový model Firestore a pravidla zabezpečení |
| Supabase | Nízká–střední | Regiony v EU (Frankfurt běží na AWS). DPA se SCC je součástí podmínek [S2]. Řídicí vrstva je v USA [3. str.]. | **Nízká**: standardní Postgres |
| Cloudflare | Nízká–střední | Umístění dat D1/R2 a smlouvu o zpracování jsem neověřoval | Střední: běhové prostředí Workers; D1 je SQLite, takže export do SQL jde |
| Hetzner | **Vysoká**: aktualizace systému, zálohy Postgresu, zabezpečení, výpadky, vše sám | Firma v EU, DPA se uzavírá zaškrtnutím v účtu [H3] | Nízká |

## 6. Výkon při 1 milionu aktivních

### 6.1 CloudKit

- **Platforma sama škáluje.** Podle článku autorů z Apple (VLDB 2018) na CloudKitu běží přes 50
  aplikací Apple (Fotky, iCloud Drive, Poznámky…) a „CloudKit manages petabytes of data and
  handles hundreds of millions of users around the world on a daily basis“ [A22, autoři z Apple,
  vysoká pro rok 2018].
- **Pro aplikaci třetí strany je limitem brzda požadavků na kontejner.**
  - Podle 2015 je to 40 → 400 za sekundu [A6] a dnešní čísla nejsou veřejná [A5].
  - Ve výpočtu z kap. 5.2 špička při 1 milionu (290–770/s) převyšuje rámec (140/s). Ve scénáři V
    i průměr (154/s).
- **Latenci ani SLA Apple pro CloudKit nezveřejňuje.** Nic takového jsem nenašel, takže latenci
  kvantifikovat neumím.
- Případ velké aplikace třetí strany na veřejné databázi CloudKitu jsem **nenašel**. Jen útržky
  z fóra:
  - odpovědi 503 THROTTLED na endpointu `users/discover` už při ~0,3 požadavku za sekundu (2021),
  - rada nestahovat po pushi všem naráz [A27, 3. str., nízká pro obecnost].
- **Co chybí na straně serveru:**
  - souhrny a mediány (dotaz vrací jen záznamy) [A13],
  - spojka `OR`, jen jedna zóna a žádná rozdílová synchronizace veřejných dat [A15][A16][A18],
  - nejvýš 400 položek a 2 MB na požadavek [A8],
  - serverová logika (spouštěče, validace): v dokumentaci jsem ji nenašel [odvozeno, střední].
  Všechno to musí dělat klient nebo vlastní job.

### 6.2 Ostatní (výchozí kvóty)

- **AWS**, všechny kvóty jdou zvýšit [W5][W8][W10][W12]:
  - Lambda 1 000 souběžných běhů na region. Naše špička 290/s × 0,05 s ≈ 15 souběžných.
  - API Gateway 10 000 požadavků za sekundu.
  - DynamoDB 40 000 čtecích i zápisových jednotek za sekundu na tabulku.
  - **Cognito user pool:**
    - 120 přihlášení za sekundu (včetně obnovy tokenu), sociální přihlášení 25/s.
    - Příklad od AWS: ~1 milion MAU potřebuje ~80 přihlášení za sekundu, tedy blízko limitu.
    - Kapacitu jde dokoupit za 20–45 USD za 1 požadavek/s měsíčně [W1].
    - S identity poolem nebo vlastním ověřením se tato kvóta netýká user poolu. Kvóty identity
      poolu jsem neověřoval.
- **Firestore:**
  - Pravidlo „500/50/5“: do nové kolekce nejvýš 500 operací za sekundu, pak +50 % každých 5 minut
    [F7].
  - Jeden dokument, do kterého zapisuje mnoho klientů najednou, se stane úzkým hrdlem. Proto
    souhrny přepočítávat jobem, ne čítači v dokumentu [odvozeno].
- **Supabase:** jeden Postgres. Při ~300 jednoduchých indexovaných dotazech za sekundu stačí
  Large–XL a pool spojení [odvozeno, střední]. Pro realtime platí v Pro 500 spojení [S1].
- **Cloudflare D1:** 10 GB a dotazy po jednom na databázi [C2], takže data rozdělit.
- **Hetzner:** výkon určuje jen to, co si postavíš sám.

### 6.3 Kde jsou úzká hrdla pro naše funkce (na každém backendu)

1. **Mediány a žebříček.**
   - **Dnešní kód** pošle na každého sdílejícího hráče zvláštní dotaz.
   - Při 100 000 uživatelů a 30 % sdílejících je to 30 000 dotazů na jedno načtení. Při 100 000
     načtení denně: 3 × 10⁹ dotazů denně ≈ **35 000 požadavků za sekundu** [odvozeno].
   - Neprojde nikde. Se souhrnnými záznamy stačí 1–2 čtení na načtení.
2. **Kamarádi:**
   - Graf sledování: 2 dotazy (od mě, ke mně).
   - Týdny kamarádů: 1 dotaz `IN` na ~10–50 hráčů.
   - V pořádku na všech backendech.
3. **Výzvy:** žebříček kamarádů je 1 dotaz. Žebříček všech účastníků výzvy je zase souhrn od
   jobu.
4. **Bouře po pushi:** pondělní „nová výzva“ všem by poslala miliony stažení během minut.
   - Obsah výzvy dát přímo do pushe, nebo stahování náhodně rozložit v čase.
   - Na AWS nebo Cloudflare cachovat souhrny na CDN [odvozeno].
5. **Oblíbená soutěž:** jeden dokument čte mnoho lidí. Cache na CDN, na CloudKitu to nejde
   [odvozeno].
6. **Podvody:** smyšlené hodnoty. Job při výpočtu mediánů vynechá nemožné hodnoty, například
   rychlost nad 45 km/h nebo vzdálenost nad 16 km za 90 minut [odvozeno].

## 7. Přechod „Apple teď, jinde později“

### 7.1 Co přechod usnadňuje a co ztěžuje

**Usnadňuje (ověřeno v kódu nebo dokumentaci):**

- **Hráč má vlastní náhodné UUID** (`PlayerShareProfile.id`), ne iCloud ID. Na UUID odkazují
  `WeekStats.playerID` i `FollowRequest.from/to`, takže všechny vazby se přenesou beze změny.
- Datové typy jsou v AppCore, `Codable` a nezávislé na platformě.
- **Veřejnou databázi jde celou přečíst server-to-server klíčem** [A19][A20]. Objem je malý:
  týdenní součty, ~27 KB na sdílejícího hráče za rok [odvozeno].
- **Soukromá data jsou celá i v telefonu** (SwiftData), takže je aplikace může nahrát odtamtud.
- **Sign in with Apple** dává identifikátor, který je „unique and stable… the same identifier
  across all the apps in your developer team“, v tokenu jako Subject (`sub`) [A23].
  - Cognito (user pool i identity pool), Firebase i Supabase ho přijímají jako poskytovatele
    přihlášení [W2][W3][F2][S3].
  - V nativní aplikaci se přes Sign in with Apple smí přihlásit jen uživatel přihlášený do iCloudu
    v zařízení [A29], tedy **stejný účet**, kterému patří záznamy v CloudKitu.

**Ztěžuje:**

- **CloudKit ID uživatele platí jen v jednom kontejneru.** Autora záznamu (`creatorUserRecordID`)
  jinde nepoužiješ [3. str.: rambo.codes, poznámky z WWDC14; střední–vysoká]. Vlastnictví se musí
  při přechodu znovu prokázat (kap. 7.2, krok 4).
- **Soukromou databázi vývojář nevidí** [A12]. Přesun soukromých dat jde jen z aplikace a jen
  u hráčů, kteří novou verzi otevřou.
- **Staré verze aplikace** budou ještě měsíce zapisovat do CloudKitu.
- Push upozornění chodí dnes přes `CKQuerySubscription`. Na novém backendu je potřeba vlastní
  odesílání přes APNs (klíč `.p8` na serveru, APNs je zdarma).
- Identifikátor Sign in with Apple patří **týmu vývojáře**. Kdyby aplikace přešla na jiný účet
  (např. firmu), identifikátory se mění a Apple pro to má zvláštní převodní postup [A24,
  3. str., střední].

### 7.2 Postup krok za krokem

| Krok | Co | Kdy | Riziko |
|---|---|---|---|
| 0 | **Levná příprava bez serveru:**<br>– `CommunityService` přesunout do AppCore jako rozhraní nezávislé na backendu, s operacemi po záměrech: `publishWeek`, `competitionTable(groupKey)`, `competitionMedians(country)`, `sendRequest`, `answer`, `unfollow`, `block`, `challenge`, `deleteMyData`. Obecné chyby: `unavailable`, `rateLimited(retryAfter)`, `notSignedIn`.<br>– Souhrny (`CompetitionTable`, `CompetitionMedians`) jako typy v rozhraní, i když je zatím počítá klient.<br>– UUID hráče uložit trvale (soukromá databáze nebo úložiště klíčů iCloudu, a do zálohy `.footballbuddy`).<br>– Pole `schemaVersion` ve všech záznamech. | teď | žádné; testovatelné na Linuxu |
| 1 | **CloudKit pro kamarády:**<br>– opravit body 1–7 z kap. 1.2,<br>– přidat `groupKey` a `country` do `WeekStats` (jeden stránkovaný dotaz místo dotazu na hráče),<br>– přepínač backendu jako veřejný záznam `Config`, který zapisuje vývojář. | kamarádi | limity nejsou známé, v této velikosti je to jedno |
| 2 | **Nový backend:** stejné rozhraní v aplikaci (`HTTPCommunityService`), přihlášení přes Sign in with Apple jedním klepnutím (Face ID) | před růstem | další přihlašovací obrazovka; přihlášení vyžaduje i mazání účtu v aplikaci (5.1.1(v)) [A25] |
| 3 | **Export veřejných dat:** server-to-server klíčem přečíst `Player`, `WeekStats`, `FollowRequest`/`FollowAnswer` a nahrát je pod stejnými ID; opakovatelně, aby šel spustit znovu. Kontrola: stejný kód z AppCore spočítá mediány z obou zdrojů a výsledky se porovnají. | před přepnutím | export může CloudKit přibrzdit, takže pouštět pomalu |
| 4 | **Propojení vlastnictví** [odvozeno, návrh]:<br>1. Server pošle aplikaci jednorázový kód.<br>2. Aplikace ho zapíše do svého záznamu `Player` v CloudKitu (měnit ho smí jen autor).<br>3. Server ho přečte server-to-server klíčem.<br>4. Server spáruje UUID hráče s `sub` ze Sign in with Apple. | s krokem 2 | hráč bez přístupu k původnímu iCloud účtu vlastnictví neprokáže, záznamy pak zůstanou jen ke čtení |
| 5 | **Zápis do obou:** verze N+1 zapisuje do CloudKitu i na nový backend, čte z CloudKitu. Job kopíruje změny ze starých verzí (dotaz na `modificationDate` > poslední běh). | několik týdnů | nesoulad; řešit pravidlem „vyhrává novější `updatedAt`“ |
| 6 | **Přepnutí čtení** přepínačem na nový backend. Návrat zpět stejným přepínačem. | po kontrole shody | – |
| 7 | **Konec zápisů do CloudKitu**, až má novou verzi naprostá většina aktivních. Kopírovací job běží dál pro opozdilce, pak výzva „aktualizuj aplikaci“. | měsíce | staré verze; podle GDPR aktualizovat informace o zpracování a o novém zpracovateli |
| 8 | **Soukromá data (volitelné, jen kvůli Androidu nebo webu):** aplikace nahraje svá data ze SwiftData. Kdo novou verzi neotevře, nic neztratí, data má dál v iCloudu. | jen když je potřeba | úložiště je pak tvoje největší položka (kap. 5.3) |

## 8. Doporučení po fázích

| Fáze | Doporučení | Co optimalizuje | Co obětuje |
|---|---|---|---|
| **Teď (1 uživatel)** | Žádný server. Komunita zůstává jen v demo režimu. Až přijde Mac a koupíš Apple Developer Program, zapnout soukromou synchronizaci (SwiftData + CloudKit) a zálohu do iCloud Drive (zdarma). Udělat krok 0 z kap. 7.2. | Nulové náklady i provoz, čas na samotnou aplikaci | Komunitu nejde vyzkoušet naostro |
| **Kamarádi (10–100)** | Veřejná databáze CloudKitu po opravách (krok 1). Mediány a žebříček počítá klient: při ≤ 100 hráčích stačí 1–2 stránkované dotazy. Žádné přihlášení. | 0 USD navíc, žádný server, žádná přihlašovací obrazovka | Jen Apple. Server nic nekontroluje (mezi kamarády nevadí). Limity nejsou veřejné (v této velikosti nevadí). |
| **Růst (100 tis. – 1 mil.)** | Rozhodnout podle dat z CloudKit Console (chyby `requestRateLimited`, objem). Dvě cesty:<br>**A)** zůstat na CloudKitu + malý job pro souhrny, moderaci a výmaz;<br>**B) (doporučuji)** komunitu přesunout na vlastní backend v EU a soukromá data nechat v iCloudu. Primárně **AWS Frankfurt** (Lambda + DynamoDB, Sign in with Apple přes identity pool nebo vlastní ověření): ~30–50 USD při 100 tis., ~175–525 USD při 1 mil. (dolní hranice se zálohami v iCloudu a bez API Gateway). **Supabase**, pokud je přednější rychlost vývoje a SQL (medián jedním dotazem): ~40–80 USD při 100 tis., ale ~3,2 tis. USD při 1 mil. kvůli MAU. | **A:** nejnižší cena, žádný provoz. **B:** předvídatelná kapacita, kontrola dat na serveru, možnost Androidu a webu, standardní smlouvy GDPR v EU | **A:** riziko brzdění ve špičkách s neznámou cenou, jen Apple, žádná serverová logika. **B:** provoz a účty, krok přihlášení, práce na přechodu |

**Proč ne ostatní jako hlavní cíl** [odvozeno]:

- **Firebase:** Auth zpracovává data jen v USA [F8] a nad 50 tisíc MAU se platí.
- **Cloudflare:** nejlevnější při 1 milionu, ale chybí přihlašování a D1 má limit 10 GB a dotazy
  po jednom. Hodí se na job pro mediány a na cache.
- **Hetzner:** nejlevnější hardware, ale veškerý provoz na jednom člověku.

## 9. Co rozhodnout teď

1. **Android nebo web do 1–2 let?** Pokud ano, komunitu rovnou mimo CloudKit (krok 2 místo kroku
   1). Pokud ne, CloudKit pro fázi kamarádů.
2. **Apple Developer Program koupit, až přijde Mac.** Je potřeba pro TestFlight, iCloud
   i upozornění, nezávisle na backendu.
3. **Soukromá data natrvalo v iCloudu** (doporučuji ano), i po případném přesunu komunity.
4. **Schválit krok 0** (rozhraní do AppCore, souhrny, trvalé UUID) a **opravy z kap. 1.2**: bez
   serveru a bez nákladů.
5. **Mediány od stovek sdílejících hráčů počítá malý serverový job.** To znamená „Apple + malý
   server“ dřív než celý přechod, za cenu ~0 USD v bezplatných rámcích.
6. **Sign in with Apple až při přechodu**, ne teď (doporučuji). Identifikátor jde získat kdykoli
   později.
7. **Spouštěče přechodu**, například:
   - podíl chyb `requestRateLimited` nad 1 %,
   - víc než 10 000 sdílejících hráčů,
   - podvody v mediánech,
   - Android.
8. **Rozpočtový alarm** (např. AWS Budgets) nastavit **před** prvním nasazením čehokoli placeného.

## 10. Co jsem neověřil nebo nevím

- Dnešní limity a ceny veřejné databáze CloudKitu. Apple je nezveřejňuje, jsou vidět jen
  v CloudKit Console vlastního kontejneru.
- Definici „aktivního uživatele“ v CloudKitu.
- Latenci a SLA CloudKitu.
- DPA pro CloudKit (nenalezena). Zda Apple svolí podle DPLA 3.3.3(D) k zdravotním datům v soukromé databázi CloudKitu: čeká na písemnou odpověď Applu.
- Frankfurtské ceny Lambda, DynamoDB, S3 a API Gateway z oficiální stránky. Tabulky se
  nenačetly, čísla jsou z kalkulaček třetích stran, které přebírají ceník AWS.
- Cenu CloudWatch Logs.
- Ceny Firestore za úložiště a odchozí data a regionální ceny z oficiální stránky.
- Cenu Cloud Storage pro Firebase.
- Jestli nový projekt Firebase může zůstat na Auth bez Identity Platform.
- Umístění dat a DPA u Cloudflare D1 a R2.
- Ceny úložiště u Hetzneru a aktuální omezení pro nové zákazníky.
- Kvóty Cognito identity poolu.
- Velikost výkonu Supabase potřebnou pro 1 milion uživatelů (můj odhad).
- Všechny předpoklady provozu v kap. 4. Až poběží, nahradit je naměřenými daty.

## Zdroje

Vše čteno 29. 11. 2026.

**Apple**

- [A1] Apple Developer Program – What's included: https://developer.apple.com/programs/whats-included/ (ofic.)
- [A2] Choosing a Membership: https://developer.apple.com/support/compare-memberships/ (ofic.)
- [A3] Business Models: https://developer.apple.com/app-store/business-models/ ; Developing for the App Store: https://www.apple.com/ie/app-store/developing-for-the-app-store/ (ofic.)
- [A4] Apps in the EU: https://developer.apple.com/support/apps-in-the-eu/ ; Updates for apps in the EU: https://developer.apple.com/news/?id=awedznci (ofic., čteno přes výsledky vyhledávání)
- [A5] Apple Developer Forums, odpověď DTS Apple (leden 2025): https://developer.apple.com/forums/thread/773582 (ofic. zaměstnanec Apple)
- [A6] WWDC 2015, přednáška 704 „What's New in CloudKit“, přepis: https://nonstrict.eu/wwdcindex/wwdc2015/704/ ; slajdy: https://devstreaming-cdn.apple.com/videos/wwdc/2015/704ci202euy/704/704_whats_new_in_cloudkit.pdf (ofic. obsah, přepis třetí strany)
- [A7] G. Rambo, Using CloudKit for content hosting (12/2021): https://www.rambo.codes/posts/2021-12-06-using-cloudkit-for-content-hosting-and-feature-flags (3. str.)
- [A8] CKError.Code.limitExceeded: https://developer.apple.com/documentation/cloudkit/ckerror/code/limitexceeded (ofic.)
- [A9] CKError.Code.requestRateLimited: https://developer.apple.com/documentation/cloudkit/ckerror/code/requestratelimited ; zoneBusy: https://developer.apple.com/documentation/cloudkit/ckerror/code/zonebusy ; CKErrorRetryAfterKey: https://developer.apple.com/documentation/cloudkit/ckerrorretryafterkey (ofic.)
- [A10] CKError.Code.quotaExceeded: https://developer.apple.com/documentation/cloudkit/ckerror/code/quotaexceeded (ofic.)
- [A11] CKContainer: https://developer.apple.com/documentation/cloudkit/ckcontainer (ofic.)
- [A12] CKDatabase.Scope.public / .private: https://developer.apple.com/documentation/cloudkit/ckdatabase/scope/public , https://developer.apple.com/documentation/cloudkit/ckdatabase/scope/private (ofic.)
- [A13] CKQuery (podporované operátory): https://developer.apple.com/documentation/cloudkit/ckquery (ofic.)
- [A14] CKRecord (1 MB na záznam, indexy): https://developer.apple.com/documentation/cloudkit/ckrecord (ofic.)
- [A15] CKRecordZone: https://developer.apple.com/documentation/cloudkit/ckrecordzone (ofic.)
- [A16] CKDatabaseSubscription, CKQuerySubscription: https://developer.apple.com/documentation/cloudkit/ckdatabasesubscription , https://developer.apple.com/documentation/cloudkit/ckquerysubscription (ofic.)
- [A17] CKQueryOperation, resultsLimit: https://developer.apple.com/documentation/cloudkit/ckqueryoperation (ofic.)
- [A18] CKSyncEngine: https://developer.apple.com/documentation/cloudkit/cksyncengine-5sie5 (ofic.)
- [A19] CloudKit Web Services Reference – Composing Web Service Requests (archiv 2016): https://developer.apple.com/library/archive/documentation/DataManagement/Conceptual/CloudKitWebServicesReference/SettingUpWebServices.html (ofic., starší)
- [A20] CloudKit JS: https://developer.apple.com/documentation/cloudkitjs (ofic.)
- [A21] Additional Terms relating to Regulation (EU) 2023/2854 (CloudKit): https://developer.apple.com/download/files/EU-Data-Act-Terms-CloudKit.pdf (ofic.)
- [A22] Shraer et al., CloudKit: Structured Storage for Mobile Applications, PVLDB 11(5) 2018: https://www.vldb.org/pvldb/vol11/p540-shraer.pdf (autoři z Apple)
- [A23] WWDC 2022, „Enhance your Sign in with Apple experience“: https://developer.apple.com/videos/play/wwdc2022/10122/ (ofic.)
- [A24] Apple Developer Forums o identifikátorech mezi týmy: https://developer.apple.com/forums/thread/734836 (fórum, střední)
- [A25] App Review Guidelines 4.8 a 5.1.1(v): https://developer.apple.com/app-store/review/guidelines/ (ofic.)
- [A26] Apple Developer Forums, APNs zdarma: https://developer.apple.com/forums/thread/63900 (fórum s citací dokumentace)
- [A27] Apple Developer Forums o limitu požadavků: https://developer.apple.com/forums/thread/30018 , https://developer.apple.com/forums/thread/683677 (fórum)
- [A28] CloudKit 101 (ID uživatele pro každý kontejner jiné): https://www.rambo.codes/posts/2020-02-25-cloudkit-101 ; poznámky WWDC14 208: https://wwdcnotes.com/documentation/wwdc14-208-introducing-cloudkit/ (3. str.)
- [A29] Sign in with Apple – Verifying a user: https://developer.apple.com/documentation/signinwithapple/verifying-a-user ; Authenticating users: https://developer.apple.com/documentation/signinwithapple/authenticating-users-with-sign-in-with-apple (ofic.)

**AWS**

- [W1] Amazon Cognito pricing: https://aws.amazon.com/cognito/pricing/ (ofic.); horní pásma Lite: https://idppricing.com/idp/aws-cognito/ (3. str.)
- [W2] Sign in with Apple v user poolu: https://docs.aws.amazon.com/cognito/latest/developerguide/cognito-user-pools-social-idp-apple.html (ofic.)
- [W3] Sign in with Apple v identity poolu: https://docs.aws.amazon.com/cognito/latest/developerguide/apple.html (ofic.)
- [W4] User pool feature plans: https://docs.aws.amazon.com/cognito/latest/developerguide/cognito-sign-in-feature-plans.html (ofic.)
- [W5] Cognito quotas: https://docs.aws.amazon.com/cognito/latest/developerguide/quotas.html (ofic.)
- [W6] Lambda pricing: https://aws.amazon.com/lambda/pricing/ (ofic.); Frankfurt: https://wring.co/blog/aws-lambda-pricing-guide (3. str.)
- [W7] Lambda function URLs: https://docs.aws.amazon.com/lambda/latest/dg/apig-http-invoke-decision.html (ofic.)
- [W8] Lambda quotas: https://docs.aws.amazon.com/lambda/latest/dg/gettingstarted-limits.html (ofic.)
- [W9] API Gateway pricing: https://aws.amazon.com/api-gateway/pricing/ (ofic.); Frankfurt: https://costgoat.com/pricing/amazon-api-gateway (3. str.)
- [W10] API Gateway quotas: https://docs.aws.amazon.com/apigateway/latest/developerguide/limits.html (ofic.)
- [W11] DynamoDB on-demand pricing: https://aws.amazon.com/dynamodb/pricing/on-demand/ ; zlevnění 11/2024: https://aws.amazon.com/blogs/database/new-amazon-dynamodb-lowers-pricing-for-on-demand-throughput-and-global-tables/ (ofic.); Frankfurt: https://dynobase.dev/dynamodb-pricing-calculator/ (3. str.)
- [W12] DynamoDB quotas: https://docs.aws.amazon.com/amazondynamodb/latest/developerguide/ServiceQuotas.html (ofic.)
- [W13] S3 Frankfurt: https://costgoat.com/pricing/amazon-s3 , https://upstash.com/blog/aws-s3-pricing-explained-2026 (3. str.)
- [W14] CloudFront pricing: https://aws.amazon.com/cloudfront/pricing/ (ofic.)
- [W15] Data transfer (100 GB zdarma): https://aws.amazon.com/s3/pricing/ (ofic.); Frankfurt: https://costfluent.com/handbook/aws/data-transfer-pricing (3. str.)
- [W16] Free Tier od 7/2025: https://aws.amazon.com/about-aws/whats-new/2025/07/aws-free-tier-credits-month-free-plan/ (ofic.)
- [W17] AWS GDPR Center: https://aws.amazon.com/compliance/gdpr-center/ (ofic.)
- [W18] AWS European Sovereign Cloud: https://aws.amazon.com/blogs/aws/opening-the-aws-european-sovereign-cloud (ofic.)

**Firebase / Google**

- [F1] Firebase pricing: https://firebase.google.com/pricing (ofic.)
- [F2] Firebase Authentication: https://firebase.google.com/docs/auth ; Sign in with Apple: https://firebase.google.com/docs/auth/ios/apple (ofic.)
- [F3] Auth limits: https://firebase.google.com/docs/auth/limits (ofic.)
- [F4] Identity Platform pricing: https://cloud.google.com/identity-platform/pricing (ofic., čteno přes výňatky)
- [F5] Firestore pricing: https://firebase.google.com/docs/firestore/pricing (ofic.); regionální ceny: https://ployz.dev/blog/firebase-pricing , https://firebase.google.cn/docs/firestore/pricing?hl=en-gb (3. str. / starší zrcadlo)
- [F6] Firestore quotas: https://firebase.google.com/docs/firestore/quotas (ofic.)
- [F7] Firestore best practices: https://cloud.google.com/firestore/docs/best-practices (ofic.)
- [F8] Firebase privacy: https://firebase.google.com/support/privacy (ofic., upraveno 16. 11. 2026)

**Supabase**

- [S1] Pricing: https://supabase.com/pricing (ofic.)
- [S2] DPA: https://supabase.com/legal/dpa (ofic.)
- [S3] Sign in with Apple: https://supabase.com/docs/guides/auth/social-login/auth-apple (ofic.)

**Cloudflare**

- [C1] Workers pricing: https://developers.cloudflare.com/workers/platform/pricing/ (ofic.)
- [C2] D1 limits: https://developers.cloudflare.com/d1/platform/limits/ (ofic.)
- [C3] R2 pricing: https://developers.cloudflare.com/r2/pricing/ (ofic.)
- [C4] Zero Trust plans: https://www.cloudflare.com/plans/sase-zero-trust/ (ofic.)

**Hetzner**

- [H1] Cloud regular performance: https://www.hetzner.com/cloud/regular-performance/ (ofic.)
- [H2] Hetzner Cloud: https://www.hetzner.com/cloud (ofic.); zdražení 2026: https://northflank.com/blog/hetzner-cloud-server-price-increases (3. str.)
- [H3] Data protection at Hetzner: https://docs.hetzner.com/general/company-and-policy/data-protection-at-hetzner/ (ofic.)
