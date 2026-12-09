# Rozhodnutí pro Martina

Stav 9. 12. 2026, main `c768546`. Martin prošel 4. 12. 2026 všech 189 otázek. Nahoře je, co zůstává otevřené,
dole stručně, jak rozhodl a kde je to v kódu. Plné znění otázek, možností a doporučení je ve
[verzi před tímto souhrnem](https://github.com/vaduram/FootballBuddy/blob/c7685467ef918324f597ce3ceade551e396aae65/docs/ROZHODNUTI.md).

**Jak odpovědět:** napiš ID a volbu, třeba „V3 nechat“ nebo „S4 #192 zavřít“.

**Počet:** 189 otázek v 11 oblastech. 180 rozhodnuto 4. 12. 2026: 74 potvrzením výchozí volby, se kterou kód už
běžel, 81 postaveno ve WP1–WP11 (#389–#399), zbytek čeká na placený účet (P1) nebo nic nemění. Otevřené nebo
vědomě odložené: 9 (K10, O4, V1, V2, V3, S2 varianta B, S3, S4, S9) a nový identifikátor aplikace.

---

## Otevřené

### Identifikátor aplikace
- **Co:** nový identifikátor aplikace (bundle ID) bez osobního jména. Dnešní se nepoužije.
- **Kdy:** před P1. Pak jedna změna v `project.yml`, App Group, kontejneru iCloud, `docs/ICLOUD.md` a `docs/COMMUNITY.md`.
- **Rozhodnutí 4. 12.:** název ještě vymyslíme.

### K10. Týmový režim pro trenéra: chceš ho vůbec? Kdo bude provozovat server?
- **Co:** trenér vidí připravenost a zátěž týmu a plánuje. Potřebuje server, účty, GDPR (zdravotní údaje hráčů) a placený účet.
- **Doporučení:** zdroj nedoporučuje.
- **Dnes:** nic.
- **Kde:** #128, #130 bod 15. Z 15 bodů #130 čekají na tebe jen body 10 (K9) a 15 (K10).
- **Rozhodnutí 4. 12.:** později, po úspěchu na Applu.

### O4. Reference karty hráče později z dat komunity?
- **Návrh:** až bude v komunitě aspoň 50 hráčů na pozici, nahradit reference rozložením hráčů s hodinkami (a verzovat je).
- **Proč:** dnes je reference jeden portugalský amatérský tým a abstrakt jedné studie. Hodinky (1 Hz) rychlý běh
  podhodnocují, takže hráči mohou vycházet systematicky níž.
- **Doporučení:** dokument to navrhuje. Rozhodnout až s K2.
- **Dnes:** reference ze studií. Karta ani fotka se nesdílí.
- **Kde:** PLAYER_CARD.md „Co není ověřené“.
- **Rozhodnutí 4. 12.:** rozhodnout spolu s K2.

### V1. Klipy z Veo videa podle časové osy hodinek?
- **Co:** naimportuješ MP4 zápasu a jednou označíš výkop. Aplikace pak ukáže tvé sprinty, top rychlost a zrychlení
  s přeskokem v čase a exportem klipu. Bez počítačového vidění, vše v telefonu.
- **Doporučení:** udělat brzy, je to malé (S). Riziko: kamera, která sleduje míč, tě v tu chvíli nemusí mít v záběru.
- **Potřeba od tebe:** jedno MP4 celého zápasu z Veo + odpovídající záznam z hodinek, souhlas klubu, jakou kameru
  a plán Veo klub má, jestli má Analytics 2.
- **Dnes:** nic.
- **Kde:** #229, docs/research/VIDEO_ANALYSIS.md A4 a C (fáze 4a).
- **Blokuje:** V2 a odložené highlighty (#304).
- **Rozhodnutí 4. 12.:** odloženo, teď do Veo nic neinvestovat (ruší „udělat“ z prvního kola).

### V2. Vlastní sledování hráčů ve Veo videu?
- **Doporučení:** až naposled. Je to výzkum (L), nejdražší, nejméně přesné a právně nejsložitější. Jen v telefonu,
  jen vlastní stopa, souhlas klubu, právní posouzení. Nikdy nestahovat soukromé API Veo.
- **Potřeba:** několik zápasů s daty z hodinek, ověřit, jestli jde stáhnout panorama; upozornit klub a spoluhráče; pravidla pro mládež.
- **Dnes:** nic.
- **Kde:** #230, docs/research/VIDEO_ANALYSIS.md A4, C (fáze 5).
- **Rozhodnutí 4. 12.:** odloženo spolu s V1.

### V3. Měřit chodidlo (úhel, dopad na patu nebo špičku)?
- **Problém:** Apple Vision končí u kotníku, nemá patu ani špičku.
- **Možnosti:** přidat MediaPipe Pose Landmarker (33 bodů včetně paty a špičky, v telefonu), 240 fps, zóna cíle,
  kontrola na 20–30 klipech proti ručnímu odečtu; práce M–L a nová závislost · nechat.
- **Doporučení:** zdroj nedoporučuje. Důkazy pro úhel chodidla jsou slabší a smíšené. Studii, která by testovala
  pokyn „špička nahoru“ pro rychlost, rešerše nenašla (jistota střední).
- **Dnes:** aplikace měří, kde chodidlo dopadá (kotník před kolenem, vzdálenost před kyčlemi). To má nejvíc důkazů.
- **Kde:** docs/VIDEO_TESTS.md „The ankle and the foot“ bod 4.
- **Rozhodnutí 4. 12.:** nezodpovězeno. Beze změny, dokud Martin neřekne jinak.

### S2. Sběr nahrávek od kamarádů: i automatický upload (varianta B)?
- **Možnosti:** stačí varianta A (ruční export se souhlasem) · přidat B.
- **Co B potřebuje:** tvůj osobní AWS účet, rozhodnutí, kdo data uvidí, a výslovný souhlas (tep je zdravotní údaj, čl. 9 GDPR).
- **Doporučení:** zdroj nedoporučuje.
- **Dnes:** varianta A hotová.
- **Kde:** #60 (komentář 28. 11.), ROADMAP.md bod 5.
- **Rozhodnutí 4. 12.:** teď jen varianta A. B později, rozhodne se spolu s backendem.

### S3. Kdy a kdo udělá odbornou kontrolu deníku bolesti před vydáním?
- **Co je potřeba** (PAIN_LOG.md „Needs review before release“):
  1. MDR: konzultant nebo předběžné posouzení notifikovanou osobou. Jde o varovné otázky a o „bolavá partie → lehčí den“.
  2. Sportovní fyzioterapeut: texty R1–R10 v 6 jazycích, Ottawa otázky pro vlastní použití, prahy 3/10 a 4/10, text „Volej 112“.
  3. GDPR: text souhlasu, volná poznámka (140 znaků), záloha není šifrovaná (šifrování je otevřená práce).
     DPIA je potřeba před jakoukoli synchronizací nebo serverem.
  4. Texty pro App Store podle stejných pravidel.
  5. Uvolnění zámku na slovo hráče („lékař nebo fyzio to zkontroloval“).
- **Doporučení:** zdroj říká jen „před vydáním“. Kdo a kdy, je na tobě.
- **Dnes:** nic z toho neproběhlo.
- **Kde:** docs/PAIN_LOG.md (mimo seznam zdrojů úkolu, přidáno kvůli vydání).
- **Blokuje:** vydání; DPIA i P3 a K1.
- **Rozhodnutí 4. 12.:** zatím nic, deník bolesti zůstává, jak je. Blokuje veřejné vydání do App Store, ne interní TestFlight.

### S4. Cviky navazující na bolest: zůstat u varianty A?
- **Možnosti:** A: varovné signály, ubrání zátěže, knihovna k vlastnímu výběru · automatické cvičení podle bolesti
  (nejspíš zdravotnický prostředek, MDR třída IIa).
- **Doporučení:** A.
- **Dnes:** A je postavená (#214). Aplikace nikdy nenabízí cvik „na bolest“. Tím je vyřízený i bod 2 z WORKOUTS.md §7
  (deník bolesti podle partie).
- **Kde:** #192, ROADMAP.md bod 6 („doporučuji ne kvůli MDR“).
- **Zbývá:** potvrdit, že tím #192 končí.
- **Rozhodnutí 4. 12.:** #192 nechat otevřené.

### S9. Knihovna radí upravit cvik podle bolavé partie
- **Co:** hráči s bolestí kolena radí kratší páku u Copenhagen, s bolestí třísel vynechat kop prsa. To je úprava cviku
  podle bolavé partie.
- **Doporučení:** cvik úplně vynechat, nebo dát ke kontrole na shodu s předpisy (MDR).
- **Dnes:** radí úpravu.
- **Kde:** docs/PAIN_LOG.md „Needs review before release“ body 6–10 (kontrola #337). Patří k odborné kontrole S3.
- **Rozhodnutí 4. 12.:** rady nechat a dát ke kontrole spolu s S3. Teď beze změny.

---

## Rozhodnuto dřív (28. 11.–3. 12.)

| Co | Tvoje rozhodnutí | Stav | ID |
|---|---|---|---|
| Opravy vypnutého kódu komunity (BACKEND_ARCHITECTURE.md kap. 1.2 a §9 bod 4, #263) | schválil | hotovo (#264, #274, #276); rozhraní v AppCore a trvalé ID hráče jsou v kódu | K7, K8 |
| Francouzština „tu“ všude, i v komunitě (#263) | schválil | hotovo (#266, #267) | — |
| Připravenost jako jedno číslo 0–100 (#284, READINESS_SCORE.md kap. 5 bod 1) | chtěl | hotovo (#315) | R2–R12 |
| Posilovna: sety, váhy, výměna cviku, animace (#290–#296) | chtěl | hotovo (#318 počítání opakování, #319 animace, #322 posilovna) | G1–G14, H5–H7 |
| Sety mobility a jógy (#298) | chtěl | hotovo (#320) | M1–M12 |
| Karta výživy a pití po tréninku (#300) | chtěl | hotovo (#323) | N1–N12 |
| Všechno podle soutěže a plán na pauzu (#286, #288) | chtěl | hotovo (#327) | L1–L11, L19, L20 |
| Odznaky bez konce a měsíční výzvy (#302) | chtěl | hotovo (#316) | O1, O2 |
| Vlastní fotka na kartách ke sdílení a na kartě sezóny (#301) | chtěl | hotovo (#313) | O3 |
| Hlídání tempa a pauza podle tepu (#303) | chtěl | hotovo (#311) | H1–H3 |
| Sběr nahrávek od kamarádů, varianta A: ruční export se souhlasem (#60) | „Ano“ (28. 11.) | export hotový | S2 (varianta B) |
| Highlighty v deníku zápasu (#304) | „hudba budoucnosti, jen pokud napojíme Veo“ (30. 11.) | odloženo | V1, V2 |
| Žebříček jako jedno číslo s rozpadem (#77), kamarádi přes žádost a schválení (#79) | rozhodl | v kódu, vypnuté (COMMUNITY.md „Co Martin rozhodl“). Žádost a schválení 4. 12. nahrazuje pozvánka a přijetí (K7, K8) | K2, K7, K8 |

Bez tvého rozhodnutí a jde to vrátit: země v textu souhlasu komunity (#277, transparentnost podle GDPR).

---

## Rozhodnuto 4. 12. 2026

**Sloupec „Stav“:** *WPn #PR* = postaveno a sloučeno 7.–9. 12. *výchozí* = kód tak běžel už dřív, Martin volbu
potvrdil. *po P1* = čeká na placený účet a Mac. *beze změny* = rozhodnutí nic nemění.
Na skutečných hodinkách a iPhonu zbývá ověřit hlavně H2, H14, H15, S12, S14, T1, U1, U2, L22 a G10.

### 1. Platforma a vydání

| ID | Otázka | Rozhodnutí | Stav |
|---|---|---|---|
| P1 | Zaplatit Apple Developer Program? | Ano, až bude Mac (kolem 17. 12.) | čeká na Mac |
| P2 | TestFlight pro kamarády? | Nejdřív jen Martin (interní test bez kontroly Applu), kamarádi později | po P1 |
| P3 | Synchronizace a záloha přes iCloud? | Zapnout po zaplacení účtu, předtím záloha mimo hlavní vlákno. Deník bolesti do synchronizace nezahrnovat, dokud neproběhne S3 | po P1; záloha mimo hlavní vlákno WP1 #389 |
| P4 | Soukromá data natrvalo v iCloudu? | Ano | po P1 |
| P5 | Android nebo web do 1–2 let? | Zatím jen Apple, o dalším rozhodne úspěch. Zadní vrátka: komunita jen přes `CommunityService`, přenositelná data (trvalé UUID, nic vázaného na CloudKit mimo jeho implementaci) | pravidlo pro další kód |
| P6 | Kopie na iCloudu po zařízeních? | Jeden soubor na zařízení, obnova z nejnovějšího, „Smazat vše“ smaže i kopii zařízení | po P1 |
| P7 | Váha a hmotnost v automatické kopii? | Ne | po P1 |
| P8 | Čas podle jazyka aplikace, nebo nastavení iPhonu? | Formát podle iPhonu (region a 24 h), slova podle jazyka aplikace. Platí i pro spánkový plán | WP9 #397 |
| P9 | Uložené dny po přeletu | Číst v poledne | WP9 #397 |
| P10 | Celodenní zápasy po přeletu | Číst v poledne | WP9 #397 |
| P11 | Co je „dnes“ po přeletu? | Pásmo telefonu | výchozí |
| P12 | Měsíce výzev s rokem éry | Bez převodu | výchozí |
| U1 | Siri „Dnešní plán“ s číslem připravenosti? | Ano, když ho ukazuje widget | WP10 #398 |
| U2 | Upozornění vypnutá v Nastavení iOS | Řádek „Upozornění jsou v Nastavení iOS vypnutá“ a tlačítko | WP10 #398 |
| U3 | Klepnutí na widget s otevřenou podstránkou | Dnes se vrátí na začátek, kromě rozběhnuté posilovny | WP10 #398 |
| U4 | Čas do postele v noci změny času | Skutečné hodiny | výchozí |

### 2. Komunita a backend

| ID | Otázka | Rozhodnutí | Stav |
|---|---|---|---|
| K1 | Na čem poběží komunita? | Teď žádný server, kamarádi přes CloudKit | beze změny |
| K2 | Zapnout sdílení přes CloudKit? | Po P1, s kontrolním seznamem (schéma, test se 2 Apple ID, štítky soukromí) a s K7 a K8 | po P1 |
| K3 | Souhrny po soutěžích a serverový job? | Mediány v telefonu do ~100 hráčů, job až před větším spuštěním | po P1 |
| K4 | Sign in with Apple? | Až při přechodu na vlastní backend | později |
| K5 | Spouštěče přechodu na vlastní backend | Schváleny | beze změny |
| K6 | Rozpočtový alarm | Před prvním placeným nasazením | později |
| K7, K8 | Kdo koho sleduje; týdny hráčů ve veřejné databázi | Kamarádi přes CKShare (soukromá databáze, sdílená zóna), místo žádosti a schválení pozvánka a přijetí. Ve veřejné databázi jen anonymní souhrny soutěží | po P1 |
| K9 | Výzvy s kamarády? | Ano, týdenní výzvy mezi kamarády hned po K2. Mění O1: soutěž jen mezi kamarády ve výzvách | po K2 |
| K11 | Sdílená databáze hřišť | Veřejný CloudKit: nahrávat až po několika použitích, se zpožděním, v týdenní dávce, jen tvar a název | po P1 |

### 3. Připravenost, zátěž a metriky

| ID | Otázka | Rozhodnutí | Stav |
|---|---|---|---|
| Z1 | Skok prahu sprintu bez testu 30-15 | Plynulý práh: pravidlo 80 % MSS zůstává, pojistka pod 26 km/h se vyhladí | WP2 #390 |
| Z2 | Večerní zápas a spánkový dluh | Dluh ze 3 nocí se počítá i po večerním zápase, omluvena je jen poslední noc | WP2 #390 |
| Z3 | Těžký den podle tepu | Hodnocený trénink s 15+ min ve vysokém tepu = těžký den | WP2 #390 |
| Z4 | Drift GPS ve stoje | Nic, počkat na skutečnou nahrávku z hodinek | beze změny |
| Z5 | Práh únavy proti hranici připravenosti | 1 SD a zároveň 2 body, jako připravenost | WP2 #390 |
| Z6 | Karta zátěže a odhady | I s odhady, se značkou | WP2 #390 |
| Z7 | Pauza po dovolené | Ukončí ji jakýkoli záznam | WP2 #390 |
| Z8 | Zbloudilé GPS body v odhadu hřiště | Ořez 1 % bodů ze stopy | WP6 #394 |
| Z9 | Oura API v2 | Ne (potvrzení z 28. 11., #58) | beze změny |
| Z10 | Spánkové fáze z hodinek i prstenu | Fáze ze zařízení, které je měří | WP2 #390 |
| Z11 | Dvě chytré váhy | Trendy z váhy s nejvíc dny | WP2 #390 |
| Z12 | 30-15 IFT: kam po úseku? | K nejbližší čáře | výchozí |
| Z13 | Zdroj tepu u testu | Podle hodnocených minut | WP2 #390 |
| Z14 | Falešný automatický konec IFT | Tlačítko „Ještě běžím“ | WP5 #392 |
| Z15 | Poločas uvnitř jednoho úseku GPX | Mezera delší než 2 min = pauza (i v TCX) | WP8 #396 |
| Z16 | Změnit druh záznamu | Přepínač Zápas / Trénink v Detailech | WP8 #396 |
| Z17 | Přepínač 4 / 12 týdnů / Sezóna | Do karty Týdenní zátěž | WP8 #396 |
| Z18 | Import, pak stejný zápas z hodinek | Hodinky import nahradí, hráč dostane hlášku | výchozí |
| Z19 | Krátký záznam z hodinek uvnitř importu | Zápas neodmítne | WP8 #396 |
| Z20 | Smazané hřiště se vrací z mapy | Pamatovat si smazané hřiště | WP6 #394 |
| Z21 | Volba hřiště z hodinek a pobyt mimo hřiště | Volba platí od ~30 % trasy | WP6 #394 |
| Z22 | Počasí po 5 neúspěšných pokusech | Hláška a „Zkusit znovu“ | WP6 #394 |
| Z23 | „Najít automaticky“ a nově zmapovaná hřiště | Bez shody se zeptá serveru znovu | WP6 #394 |
| R2–R11 | Připravenost 0–100 | R2 A (semafor + jemná část); R3 třetiny, klidový tep a HRV po šestině; R4 den po zápase −5; R5 lepší HRV a tep body přidávají; R6 při nemoci bez čísla; R7 celá čísla; R8 aspoň 2 ukazatele; R9 karta Dnes, widgety, komplikace, Smart Stack; R10 „Připravenost na fotbal“ a „/100“; R11 graf za 28 dní s čarami 70 a 40 | výchozí |
| R12 | Ověření připravenosti na datech | Jen v zařízení | nepostavené |
| R13 | Spánek ze Zdraví za 88 dní | Ano | WP2 #390 |

### 4. Plánování a úroveň soutěže

| ID | Otázka | Rozhodnutí | Stav |
|---|---|---|---|
| L1–L11 | Úroveň soutěže a pauza | L1 třídy + česká mapa (úrovně 1–10); L2 rozhoduje počet tréninků T; L3 krajský přebor a I. A třída T = 2; L4 „držet krok“; L5 minimální plán pauzy (2 intenzivní + 1 síla); L6 příprava až 10 týdnů; L7 jeden cíl + slabší noha; L8 tělo jen se zapnutým měřením, 0,7 % týdně, bez rad k jídlu; L9 testy se nabízejí nejvýš jednou za 2 týdny; L10 futsal, hokej, squash = těžký den; L11 nesdílí se | výchozí |
| L12 | MD+2 bez týmového tréninku | Sjednotit podle Dnes | WP3 #391 |
| L13 | Připomínka rozcvičky u ranního tréninku | Trénink do 9:00 včetně: připomínka večer předem ve 20:00 | WP3 #391 |
| L14 | Kratší den | Ubere 1 sérii nebo úsek | WP4 #393 |
| L15 | R1 má v katalogu 39–59 min | Nechat | beze změny |
| L16 | Speed primer na MD-2 | Zapnuto (schváleno už 29. 11.) | výchozí |
| L17 | Těžké intervaly po týmovém tréninku | Povoleno, ne blíž než 3 dny od zápasu (schváleno už 29. 11.) | výchozí |
| L18 | Rozpis ze svazových dat | Ne, zůstat u ICS, kalendáře a ručního zadání | beze změny |
| L19 | Stávající hráči bez rozvrhu týmu | Nechat „zlepšit se“, T = 2 | WP3 #391 |
| L20 | Rada dne během pauzy | Podle plánu pauzy | WP3 #391 |
| L21 | Další doplněk po „Hotovo“ nebo „Odmítnout“ | Žádný, kromě krátké mobility | WP3 #391 |
| L22 | Klubový kalendář: vybrat tým | Ano, výchozí „Všechny týmy“ | WP10 #398 |

### 5. Posilovna, mobilita, výživa

| ID | Otázka | Rozhodnutí | Stav |
|---|---|---|---|
| G1, G3–G9, G11–G13 | Posilovna | G1 vlastní postavička (#319); G3 objemová varianta skrytá; G4 tři tlačítka, opakování vždy; G5 olympijské zvedání není v katalogu; G6 rameno do deníku bolesti nepřidané; G7 limity u vlastních setů blokují; G8 výměna cviku bolest nečte; G9 jen kg; G11 Nordic a kodaňský cvik se do limitu počítají; G12 žádné cizí obrázky; G13 kresby podle #319 | výchozí |
| G2 | Izometrie nohou před zápasem | Povolit na MD-2 (dřív MD-3) | WP4 #393 |
| G10 | Nahrávat pohyb sérií pro ladění počítání? | Ano, až budou hodinky Series 4+, přepínač ručně | na zařízení |
| G14 | Rutiny pro partie trvají déle, než slibuje text | Pauzy 30 s | WP4 #393 |
| G15 | Týdenní limit horní poloviny | Počítat dny | WP4 #393 |
| G16 | Knihovna a týden plánu | Blokovat podle týdne plánu (návrat, odpočinek), u „držet krok“ jen věta | WP4 #393 |
| G17 | Test 30-15 starší než 12 týdnů | Ukázat datum testu a výzvu k novému | WP4 #393 |
| G18 | Dva dny po zápase s týmovým tréninkem | M1 a B1/B4 | WP4 #393 |
| G19 | Váha v posilovně pro VoiceOver | Dvě tlačítka Lehčí / Těžší | WP4 #393 |
| M1–M12 | Mobilita a jóga | M1 nová sekce v Přidat trénink; M2 při jakékoli bolesti vypnuto; M3 večer v den zápasu povoleno; M4 sety do 10 min a dýchání se do stropu nepočítají; M5 připomínky až ve fázi 3; M6 do Zdraví nezapisovat; M7 jen text; M8 haptika stran nepoužitá; M9 dynamický set jen pro vlastní trénink, MD-1 a doma; M10 zapisovat s námahou 2; M11 text beze změny; M12 5 s jen v setech mobility | výchozí |
| M13 | Sety mobility do odznaku „Vedené tréninky“ | Sety delší než 10 min | WP4 #393 |
| N1–N12 | Výživa a pití | N1 hmotnost z Těla nebo ručně po 5 kg; N2 karta zapnutá; N3 5–7 g/kg při námaze ≥ 5 a ≥ 45 min, jinak 3–5; N4 MD+1 6–8 g/kg jen po aspoň 60 min; N5 alkohol neutrální větou, jen dospělí; N6 kofein jen větou o spánku; N7 do 18 let bez g/kg; N8 denní součet jen u zápasu, MD-1, MD+1 a dvou jednotek; N9 obecné příklady jídel; N10 na hodinkách nic; N11 bez upozornění; N12 litry i bez vážení | výchozí |

### 6. Hodinky a haptika

| ID | Otázka | Rozhodnutí | Stav |
|---|---|---|---|
| H1 | Styl ťukání při hlídání tempa | 1×/2× potvrzeno, pak nahrazeno rytmem z H2 | výchozí, pak WP5 #392 |
| H2 | Význam 1× a 2× | Nový vzor: „zrychli“ = zrychlující rytmus, „zpomal“ = zpomalující rytmus | WP5 #392 |
| H3 | Pauza podle tepu: výchozí cíl | Vypnuto, po zapnutí 65 % max. tepu | výchozí |
| H4 | Zavřít hotovou obrazovku samo? | Ano | WP5 #392 |
| H5–H7 | Počítání opakování | H5 potvrzené počty do iPhonu zatím ne; H6 ručně zapnout nejde; H7 shyby, kliky a bradla se nepočítají | výchozí |
| H8 | Běh bez GPS | Klepat podle tepu | WP5 #392 |
| H9 | Nejnižší nabízené tempo | 6 km/h | WP5 #392 |
| H10 | Dodatečné hodnocení vedeného tréninku | Ano | WP5 #392 |
| H11 | Čekací obrazovka po „Spustit na hodinkách“ | Zavřít po 10 min | WP5 #392 |
| H12 | Gesto pauzy na Ultra | I pro vedený trénink | WP5 #392 |
| H13 | Obnova po pádu | Nový trénink v HealthKitu | WP5 #392 |
| H14 | Strop zachycených pohybů | 500 pohybů a měření velikosti | WP5 #392 |
| H15 | Widget ráno nahoru ve Smart Stacku | Ano, klepnutí otevře dotazník | WP10 #398 |
| H16 | Zóny na hodinkách | Živé zóny jako na iPhonu | WP5 #392 |
| H17 | Plán, který starší aplikace na hodinkách nepřečte | Hláška „Aktualizuj…“ | WP5 #392 |
| H18 | Dnešní plán od Siri na hodinkách | Ano | WP5 #392 |
| H19 | „Spusť zápas“ řečené iPhonu | Ne | beze změny |
| H20 | Siri u „Posledního tréninku“ | Jen zápas nebo trénink | výchozí |
| H21 | VoiceOver na hodinkách | Hlásit každé opakování | výchozí |

### 7. Motivace a karty

| ID | Otázka | Rozhodnutí | Stav |
|---|---|---|---|
| O1 | Soutěžení v odznacích | Bez soutěže. K9 přidá soutěž jen mezi kamarády ve výzvách | výchozí |
| O2 | Ukončení plánu pauzy | Opravit: týdny v pauze zůstanou pozastavené | WP3 #391 |
| O3 | „Použít jinou fotku“ se neukládá | Nechat | výchozí |
| O5 | Poznámka „Upraveno…“ i u pauzy | Text i pro pauzu, v 6 jazycích | WP3 #391 |
| O6 | Výzva „Hodnoť jednotky“ pro méně aktivní | Nenabízet | výchozí |
| O7 | Pravidelnost na kartě minulé sezóny | 6 týdnů před koncem sezóny | WP8 #396 |
| O8 | Zápas s GPS jen část času | Ukládat podíl GPS, zápasy pod 75 % z karty vynechat | WP8 #396 |
| O9 | Importované zápasy | Z karty, per-90 a trendů vynechat | WP8 #396 |
| O10 | Začátek sezóny | Karta minulé sezóny do 90 min nových zápasů | WP8 #396 |

### 8. Video a kamera

| ID | Otázka | Rozhodnutí | Stav |
|---|---|---|---|
| V4 | Skutečné klipy pro nápovědu k technice sprintu | Sbírat klipy Martina a spoluhráčů (se souhlasem, posílají ručně). Hodnocení trenérem nebo fyzioterapeutem zařídí Martin | kód nic |

### 9. Soukromí a GDPR

| ID | Otázka | Rozhodnutí | Stav |
|---|---|---|---|
| S1 | Poloha pro počasí a hledání hřiště | Zeptat se jednou při prvním spuštění (krok v průvodci), změna v Nastavení | WP6 #394 |
| S2 A | Ruční export nahrávek se souhlasem | Teď jen varianta A | hotovo dřív |
| S5 | Plán týdne a bolavá partie | Doplňky dostanou seznam zatěžovaných partií, plán týdne bolavou partii vynechá, dokud bolest neklesne | WP7 #395 |
| S6 | Bezpečnostní otázky po 48 h | Zeptat se znovu po 2 dnech | WP7 #395 |
| S7 | Obnova zálohy po odvolání souhlasu | Ukázat souhlas znovu | WP7 #395 |
| S8 | Mírná bolest v den zápasu | Věta „domluv se s trenérem“ | WP7 #395 |
| S10 | Deník bolesti v záloze iPhonu | Text „a v záloze tvého iPhonu“ | WP7 #395 |
| S11 | Přepínač „Ukládat tréninky do Zdraví“ | Přejmenovat na „Ukládat náročnost do Zdraví“ | WP10 #398 |
| S12 | Widgety na zamčené obrazovce a ciferníku | Skrývat (`privacySensitive`) | WP10 #398 |
| S13 | Ochrana souborů deníku bolesti | Třída C | výchozí |
| S14 | Hodinky žádají aktivní energii | Nečíst, ověřit kalorie | WP5 #392 |

### 10. Výkon

| ID | Otázka | Rozhodnutí | Stav |
|---|---|---|---|
| T1 | Přepočet po nové verzi analýzy blokuje spuštění | Na pozadí, mezitím staré souhrny | WP1 #389 |
| T2 | Nové hřiště přepočítá všechny záznamy | Dál všechny, ale na pozadí | WP1 #389 |

### 11. Překlady

| ID | Otázka | Rozhodnutí | Stav |
|---|---|---|---|
| J1–J10 | Překlady | Vše podle doporučení. J5 polsky malé „ty/twój“ všude, J6 německy „Min.“, J7 německy „Tempoläufe“ | WP11 #399 |
