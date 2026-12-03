# Rozhodnutí pro Martina

Stav 3. 12. 2026, main `ecd1b06`. Všechna otevřená rozhodnutí na jednom místě. Nic tu není nové: otázky,
možnosti i doporučení jsou převzaté z dokumentů a issues. U každého bodu je zdroj. Kde zdroj nic nedoporučuje,
píšu „zdroj nedoporučuje“.

**Jak odpovědět:** napiš ID a „ano“ (beru doporučení), nebo „jinak: …“. Třeba „P1 ano, Z3 jinak: …“.

**Sloupec „Dnes“:** co aplikace dělá teď. *main* = sloučené. *větev …* = postavené na rozpracované větvi, zatím
nesloučené. **výchozí:** = kód už běží s doporučenou (nebo opatrnější) volbou a jde změnit jednou konstantou.
Tam stačí potvrdit.

**Počet:** 189 otevřených otázek v 11 oblastech. U 76 z nich kód už běží s výchozí volbou. Nové z kontrol kódu 1.–2. 12.: R13, G15, M13, H8–H17, U1–U4, O5, O6, Z10–Z19, S5–S14, P6–P8, L20–L22, T1, T2, H18–H20, O7–O10, Z20–Z23, J1–J10, G16–G18, P9–P12, G19, H21.

---

## Nejdůležitější: 8 rozhodnutí, která odblokují nejvíc práce

| # | Rozhodnutí | Co odblokuje |
|---|---|---|
| 1 | **P1** Zaplatit Apple Developer Program (#84) | TestFlight (P2), iCloud (P3), komunitu (K2), výzvy s kamarády (K9), upozornění, vydání do App Store |
| 2 | **P5** Bude do 1–2 let Android nebo web? | Volbu backendu komunity (K1, #252): CloudKit, nebo rovnou AWS. Na tom stojí K2–K11 |
| 3 | **Otázky z ověření metrik (#263):** Z1–Z7, L12–L15, G14, H4 | 13 malých bodů, u každého doporučení. Odpověď „ano / jinak“ uvolní hotové opravy |
| 4 | **S1** Poloha pro počasí a hledání hřiště jde třetím stranám bez dotazu (#282) | Vydání: bez souhlasu hrozí odmítnutí v App Review |
| 5 | **L1–L11, L19, L20** Úroveň soutěže (#286) a zimní pauza (#288) | Postavené s doporučenými volbami (#327), stačí potvrdit. L19 mění doplňky stávajícím hráčům, L20 sladí radu dne s plánem pauzy |
| 6 | **G2 a G10** Posilovna: izometrie nohou před zápasem a nahrávky pohybu | G2 je jediný bod posilovny bez doporučení. G10 odblokuje ladění počítání opakování (H5–H7) |
| 7 | **S3** Odborná kontrola deníku bolesti před vydáním (MDR, fyzioterapeut, GDPR) | Vydání. Má dlouhou dobu dodání, proto teď |
| 8 | **V1** Klipy z Veo videa podle časové osy hodinek (#229) | Malá funkce bez počítačového vidění. Chybí jen ukázkové MP4 a souhlas klubu |

---

## Už rozhodnuto: otevřené jsou jen detaily

| Co | Tvoje rozhodnutí | Stav | Detaily níže |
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
| Žebříček jako jedno číslo s rozpadem (#77), kamarádi přes žádost a schválení (#79) | rozhodl | v kódu, vypnuté (COMMUNITY.md „Co Martin rozhodl“) | K2 |

Bez tvého rozhodnutí a jde to vrátit: země v textu souhlasu komunity (#277, transparentnost podle GDPR).

---

## 1. Platforma a vydání

### P1. Zaplatit Apple Developer Program?
- **Možnosti:** koupit hned · koupit, až přijde Mac (asi 17. 12.) · nekoupit.
- **Doporučení:** koupit, až přijde Mac. Bez něj aplikace nejde do App Store ani TestFlightu a nejde iCloud ani
  upozornění. Cena 99 USD ročně nezávisí na počtu uživatelů (BACKEND_ARCHITECTURE.md Shrnutí bod 1, §9 bod 2;
  cenu potvrzuje [Apple](https://developer.apple.com/programs/enroll/), čteno 1. 12. 2026).
- **Dnes:** bezplatný účet. S Macem jde jen vlastní zařízení a build platí 7 dní (ROADMAP.md).
- **Kde:** #84, ROADMAP.md „Čeká na rozhodnutí“ bod 1.
- **Blokuje:** P2, P3, K2, K9, K11 (varianta CloudKit), upozornění, kontrolu privacy manifestu v App Store Connect (#281).

### P2. Rozdat aplikaci kamarádům přes TestFlight?
- **Možnosti:** ano, po P1 · zatím ne.
- **Doporučení:** zdroj nedoporučuje. Issue jen říká, že navazuje na P1.
- **Dnes:** nic.
- **Kde:** #90, feature #89.
- **Blokuje:** testy u kamarádů a data od testerů (#59).

### P3. Zapnout synchronizaci a zálohu přes iCloud?
- **Možnosti:** zapnout po P1 · nechat jen ruční zálohu do souboru.
- **Doporučení:** zapnout po zaplacení účtu. Soukromá data jdou do iCloud kvóty hráče a tebe nestojí nic
  (BACKEND_ARCHITECTURE.md Shrnutí bod 2, §8 „Teď“).
- **Dnes:** ruční záloha do souboru funguje. Automatická záloha do iCloud Drive a SwiftData s CloudKitem jsou
  připravené a vypnuté (ICLOUD.md).
- **Kde:** #56, docs/ICLOUD.md.
- **Blokuje:** synchronizaci mezi zařízeními. Pozor na S3: před synchronizací je potřeba DPIA.
- **Před zapnutím:** automatická záloha čte všechny záznamy na hlavním vlákně 30 s po každém načtení dat. Přesunout ji
  na pozadí (docs/PERFORMANCE.md bod V5).

### P4. Nechat soukromá data natrvalo v iCloudu, i když se komunita jednou přesune jinam?
- **Možnosti:** ano · přesunout je později na vlastní backend.
- **Doporučení:** ano. V iCloudu nic nestojí a přesouvat je není nutné (BACKEND_ARCHITECTURE.md Shrnutí bod 6, §9 bod 3).
- **Dnes:** data jsou jen v telefonu.
- **Blokuje:** nic hned. Usnadní K1.

### P5. Bude do 1–2 let Android nebo web?
- **Možnosti:** ano: komunitu rovnou mimo CloudKit (krok 2 místo kroku 1) · ne: CloudKit pro fázi kamarádů.
- **Doporučení:** zdroj nedoporučuje. Je to produktová otázka pro tebe.
- **Dnes:** jen iPhone a Apple Watch.
- **Kde:** BACKEND_ARCHITECTURE.md §9 bod 1.
- **Blokuje:** K1, a tím celou komunitu.

### P6. Automatická kopie na iCloudu: jeden soubor na zařízení?
- **Problém:** nový telefon přepíše plnou kopii `Latest.footballbuddy`, jakmile má první záznam, ještě než ji hráč obnoví.
  „Smazat všechna data“ tu kopii nechá.
- **Doporučení:** jeden soubor na zařízení, nabídnout obnovu z nejnovějšího souboru jiného zařízení a při „Smazat všechna data“
  smazat kopii tohoto zařízení.
- **Dnes:** jeden společný soubor; funkce spí, dokud nebude placený účet (P1, P3).
- **Kde:** docs/ICLOUD.md „K rozhodnutí“ bod 1 (kontrola #341).

### P7. Váha a hmotnost v automatické kopii na iCloudu?
- **Problém:** měření z váhy a hmotnost jdou do automatické kopie, deník bolesti ne.
- **Doporučení:** vynechat je stejně jako deník bolesti.
- **Dnes:** jdou do ní (funkce spí).
- **Kde:** docs/ICLOUD.md „K rozhodnutí“ bod 2.

### P8. Čas podle jazyka aplikace, nebo podle nastavení iPhonu?
- **Problém:** časy (připomínka, probuzení, trénink) se formátují podle jazyka aplikace s pevným regionem: angličtina
  vždy 12hodinově („7:00 AM“, i v Británii), ostatní jazyky vždy 24hodinově (i španělština v Latinské Americe).
  Přepínač „24hodinový čas“ v iPhonu aplikace nerespektuje (`ScheduleFormat.time`, kontrola #349).
- **Možnosti:** nechat podle jazyka · brát formát z nastavení iPhonu (region a přepínač 24 h), slova dál podle jazyka.
- **Doporučení:** podle nastavení iPhonu; tak to dělají systémové aplikace. Můj úsudek, ne zdroj. Testy můžou dál
  dostávat pevný region.
- **Dnes:** podle jazyka.
- **Kde:** `AppLanguage.clockLocaleIdentifier` ve WeeklySchedule.swift, kontrola #349. Navíc: krátké názvy rad pro roh hodinek (cs, de, fr, es, pl) přeložil
  agent; rodilý mluvčí by je měl zkontrolovat (`WidgetStrings.shortAdvice`).

### P9–P12: kalendář a cestování
**Kde:** docs/CALENDAR.md „K rozhodnutí“ body 1–4 (kontrola #380).

| ID | Otázka | Doporučení | Dnes |
|---|---|---|---|
| P9 | Uložené dny (check-in, spánek, HRV, důležitý zápas, „Hotovo“) jsou půlnoc v pásmu, kde vznikly. Po přeletu Praha → Londýn je dnešní check-in „včera“ a Dnes ho chce znovu. | Jedno pravidlo pro celé AppCore: uložené dny číst v poledne, jako `Days.stampDay`. | půlnoc, porovnání po dnech |
| P10 | Celodenní zápasy z rozpisu jsou půlnoc v pásmu v době stažení; po přeletu o den vedle, dokud se rozpis neobnoví. | Stejné pravidlo jako P9. | o den vedle po přeletu |
| P11 | Co je „dnes“ po přeletu? | Den v pásmu telefonu, uložené dny podle P9. | **výchozí:** pásmo telefonu |
| P12 | Měsíce výzev uložené před #380 s japonským nebo buddhistickým kalendářem mají rok éry (8, 2569). | Nechat bez převodu (velmi vzácné). | **výchozí:** bez převodu |

### U1–U4: připomínky, widget a Siri
**Kde:** docs/AUTOMATION.md §6, NT1–NT4 (kontrola #359).

| ID | Otázka | Doporučení | Dnes |
|---|---|---|---|
| U1 | Má Siri u „Dnešní plán“ říct i číslo připravenosti? Dnes a widgety ho ukazují. | Přidat úvod jako hlavička widgetu („Připravenost 82, připraven.“), jen když ho widget ukazuje. | bez čísla |
| U2 | Upozornění vypnutá v Nastavení iOS: přepínač připomínky vypadá zapnutý a nic nechodí. | Řádek „Upozornění jsou v Nastavení iOS vypnutá“ s tlačítkem do nastavení aplikace. | nic |
| U3 | Klepnutí na widget, když je na Dnes otevřená podstránka: podstránka zůstane a připravenost není vidět. | Vrátit Dnes na začátek, kromě rozběhnuté posilovny. | podstránka zůstane |
| U4 | Čas do postele v noci změny času: skutečné hodiny spánku (na jaře 21:45 místo 22:45), nebo obvyklý čas podle hodin? | Nechat skutečné hodiny spánku. | **výchozí:** skutečné hodiny |

---

## 2. Komunita a backend

### K1. Na čem poběží komunita?
- **Možnosti** (BACKEND_ARCHITECTURE.md §8): teď nic na serveru · pro kamarády (10–100) veřejná databáze CloudKitu ·
  při růstu A) zůstat na CloudKitu s malým serverovým jobem, nebo B) komunitu na vlastní backend v EU (AWS
  Frankfurt, případně Supabase) a soukromá data nechat v iCloudu. Issue #252 navrhuje AWS (Lambda, DynamoDB,
  Cognito, mediány na serveru).
- **Doporučení:** teď žádný server. Pro kamarády CloudKit. Při růstu B (AWS Frankfurt), až to ukážou data
  z CloudKit Console. Placená správa uživatelů (Cognito, Firebase, Supabase) je největší položka; přihlášení přes
  Sign in with Apple a identity pool je zdarma (Shrnutí bod 5). AWS nenahradí distribuci, push ani Sign in with Apple (#252).
- **Dnes:** rozhraní `CommunityService` v AppCore, CloudKit implementace hotová a vypnutá, demo režim. Na AWS nic
  nenasazeno a bez tvého OK nebude.
- **Kde:** #252, BACKEND_ARCHITECTURE.md §7–9, ROADMAP.md bod 3.
- **Blokuje:** K2–K6, K9–K11. Závisí na P5.

### K2. Zapnout sdílení komunity přes CloudKit?
- **Možnosti:** zapnout po P1 · počkat na K1.
- **Doporučení:** pro fázi kamarádů ano (BACKEND_ARCHITECTURE.md §8). Předtím projít kontrolní seznam v COMMUNITY.md:
  schéma a oprávnění v CloudKit Console, test se dvěma Apple ID, štítky soukromí.
- **Dnes:** `CloudKitCommunityService.isEnabled = false`.
- **Kde:** #136, docs/COMMUNITY.md „Než se CloudKit zapne“.
- **Blokuje:** ostré vyzkoušení komunity, K9. Závisí na P1, K7, K8.

### K3. Souhrnné záznamy po soutěžích a malý serverový job?
- **Co job dělá:** počítá mediány a žebříček soutěže a po smazání účtu uklidí žádosti, které o hráči vytvořili jiní.
- **Možnosti:** mediány počítá telefon · malý serverový job („Apple + malý server“, ~0 USD v bezplatných rámcích) · až s K1.
- **Doporučení:** do ~100 hráčů stačí telefon. Před větším spuštěním job (BACKEND_ARCHITECTURE.md §8, §9 bod 5).
- **Dnes:** dva stránkované dotazy; objem roste s počtem hráčů. Okamžitý výmaz cizích žádostí chybí. Text potvrzení
  mazání se má upravit podle tohoto rozhodnutí (COMMUNITY.md „Smazání sdílených dat“, Apple 5.1.1(v)).
- **Kde:** #237, docs/COMMUNITY.md „Co zbývá a čeká na rozhodnutí“.
- **Blokuje:** větší spuštění komunity, přesný text o mazání.

### K4. Sign in with Apple teď, nebo až při přechodu na vlastní backend?
- **Doporučení:** až při přechodu. Identifikátor jde získat kdykoli později (BACKEND_ARCHITECTURE.md §9 bod 6).
- **Dnes:** žádné přihlášení. Hráč má náhodné UUID.

### K5. Schválit spouštěče přechodu na vlastní backend?
- **Návrh:** chyby `requestRateLimited` nad 1 %, víc než 10 000 sdílejících hráčů, podvody v mediánech, Android.
- **Doporučení:** schválit jako výchozí seznam (BACKEND_ARCHITECTURE.md §9 bod 7).
- **Dnes:** nic neběží.

### K6. Rozpočtový alarm před prvním placeným nasazením?
- **Doporučení:** ano, např. AWS Budgets, nastavit **před** nasazením čehokoli placeného (BACKEND_ARCHITECTURE.md §9 bod 8).
- **Dnes:** nic nenasazeno.

### K7. Kdo koho sleduje, může dotazem zjistit kdokoli přihlášený. Co s tím?
- **Možnosti:** (a) přijmout · (b) šifrovat žadatele klíčem cíle (CryptoKit HPKE, klíč v iCloud Keychain) ·
  (c) kamarádi přes `CKShare` ze soukromé databáze (jiný postup než žádost a schválení) · (d) vlastní backend s řízením přístupu (K1).
- **Doporučení:** zdroj nedoporučuje.
- **Dnes:** odpovědi žadatele neobsahují, žádosti ano.
- **Kde:** docs/COMMUNITY.md „Co zbývá a čeká na rozhodnutí“.
- **Blokuje:** K2.

### K8. Týdny hráčů, kteří sdílejí jen s kamarády, jsou ve veřejné databázi čitelné pro všechny. Co s tím?
- **Možnosti:** sdílená zóna `CKShare` · vlastní backend · přijmout.
- **Doporučení:** správná cesta je `CKShare` nebo vlastní backend (COMMUNITY.md).
- **Dnes:** týdny jdou do veřejné databáze jako dřív; souhlas říká, že je ostatní vidí.
- **Kde:** docs/COMMUNITY.md „Co zbývá“ a kontrolní seznam bod 4.
- **Blokuje:** K2.

### K9. Výzvy s kamarády?
- **Co:** týdenní výzvy (km, tréninky) mezi kamarády.
- **Doporučení:** zdroj nedoporučuje; čeká na P1. Odvozeno mnou: odznaky dnes soutěž záměrně vynechávají (O1),
  výzvy mezi kamarády by to změnily.
- **Dnes:** nic.
- **Kde:** #127, #130 bod 10.
- **Blokuje:** nic dalšího. Závisí na P1 a K2.

### K10. Týmový režim pro trenéra: chceš ho vůbec? Kdo bude provozovat server?
- **Co:** trenér vidí připravenost a zátěž týmu a plánuje. Potřebuje server, účty, GDPR (zdravotní údaje hráčů) a placený účet.
- **Doporučení:** zdroj nedoporučuje.
- **Dnes:** nic.
- **Kde:** #128, #130 bod 15. Z 15 bodů #130 čekají na tebe jen body 10 (K9) a 15 (K10).

### K11. Sdílená databáze hřišť: kde?
- **Co se sdílí:** jen tvar hřiště (4 rohy) a název z OSM. Nikdy kdo, kdy a jak často hrál.
- **Možnosti:** (a) veřejná databáze CloudKit (P1) · (b) vlastní server · (c) doplnit hřiště ručně do OpenStreetMap.
- **Doporučení:** zdroj nevybírá. U CloudKitu varuje, že každý záznam nese autora a čas; radí nahrávat až po
  několika použitích, se zpožděním v týdenní dávce, a raději slučovat na vlastním serveru (jistota střední).
- **Dnes:** hřiště si pamatuje jen telefon.
- **Kde:** #205, docs/AUTOMATION.md 3a.

---

## 3. Připravenost, zátěž a metriky

### Z1–Z7: otázky z ověření metrik
**Kde:** #263 a souhrn ověření metrik v [#251](https://github.com/vaduram/FootballBuddy/issues/251#issuecomment-7265190105)
(„Potřebuju tvoje rozhodnutí“), Z6 a Z7 z komentáře v #263 (30. 11., opravy #262). **Blokuje:** jen příslušnou opravu.

| ID | Otázka | Doporučení (z #263) | Dnes |
|---|---|---|---|
| Z1 | **Skok prahu sprintu bez testu 30-15.** Hráč s top rychlostí 25,99 km/h má sprint od 21,66 km/h, rychlejší s 26,05 km/h od 20,84 km/h. | Plynulý přechod, aby rychlejší hráč nikdy neměl nižší práh. Návrh, ne převzaté pravidlo; jistota střední. | skok trvá |
| Z2 | **Večerní zápas a spánkový dluh.** Věta řekne „podle očekávání“ a dluh ze tří nocí zmizí. | Nechat vysvětlení večerního zápasu, ale dluh ukázat dál. | dluh zmizí |
| Z3 | **Těžký den podle tepu u hodnoceného tréninku** (15+ min ve vysokém tepu). | Počítat jako těžký, tep je objektivní. Jistota střední. | tep se bere jen u nehodnocených |
| Z4 | **Drift GPS ve stoje.** Při šumu 2 m přidá stání asi 420 m za 10 min. | Počkat na skutečnou nahrávku z hodinek, teď neměnit. | beze změny |
| Z5 | **Práh únavy (z) proti hranici připravenosti.** LOAD.md si v tom odporuje (z auditu 3). | Zdroj doporučení nedává. | otevřené |
| Z6 | **Karta zátěže** bere jen hodnocené tréninky, nedotrénování i odhady (LOAD.md 3.2, 3.7). Má karta brát i odhady? | Ano, se značkou „včetně odhadu“. Čísla na kartě a v radách pak budou stejná. | karta bez odhadů (změnu jsem v kódu nenašel; jistota střední) |
| Z7 | **Pauza po dovolené** (≥ 10 dní) skončí jen nahraným tréninkem, ne zalogovaným doplňkem (kolo, posilovna). | Ukončit ji jakýmkoli zaznamenaným tréninkem. | doplněk pauzu neukončí (LOAD.md 3.2) |

### Z8. Odhad hřiště z trasy: co se zbloudilými GPS body?
- **Problém:** pár zbloudilých bodů nebo procházka mimo hřiště nafoukne obdélník a pokřiví heatmapu.
- **Možnosti:** ořezat asi 1 % krajních bodů · nechat pravidlo „obdélník pokryje každý bod“.
- **Doporučení:** audit navrhuje ořez. Je ale v rozporu s dosavadním pravidlem, proto rozhodnutí.
- **Dnes:** obdélník pokryje každý bod. Týká se jen hřiště odhadnutého ze stopy, ne z OSM ani ručně zadaného.
- **Kde:** #148 (nález z PR #146).

### Z9. Oura: číst noční HRV přes Oura API v2?
- **Možnosti:** zůstat u Apple Zdraví · přidat Oura API v2 v toku bez serveru.
- **Doporučení:** jen pokud o Ouru uživatelé stojí. Hlídat podmínky: neúčtovat za funkce z dat Oury, držet data
  jen nezbytně dlouho. Jistota střední (DEVICE_INTEGRATIONS.md kap. 6, bod 4).
- **Potřeba:** registrace aplikace u Oury, token na 30 dní bez obnovy, do schválení nejvýš 10 uživatelů.
- **Dnes:** spánek a tep z Oury jdou přes Apple Zdraví. Noční HRV ne.
- **Kde:** ROADMAP.md bod 7, docs/research/DEVICE_INTEGRATIONS.md.

### Z10. Spánkové fáze z hodinek i prstenu: brát fáze ze zařízení, které je měří?
- **Problém:** noc se bere ze zařízení s delším spánkem, ne z toho, které měří fáze. Noci se střídají, normál se plní pomalu
  a některá rána píšou „včera bez fází“.
- **Doporučení:** fáze brát ze zařízení, které je měří.
- **Dnes:** zařízení s delším spánkem.
- **Kde:** docs/research/SLEEP_STAGES.md §6.7 (kontrola #337).

### Z11. Dvě chytré váhy: trendy jen z jedné?
- **Problém:** v automatickém režimu se trendy a sedmidenní průměry míchají ze dvou vah mezi dny, proti protokolu „stejná váha“.
- **Doporučení:** trendy jen z váhy s nejvíc dny.
- **Dnes:** míchají se mezi dny (v jednom dni ani v páru vážení ne).
- **Kde:** docs/research/BODY_COMPOSITION.md, otevřená rozhodnutí (kontrola #337).

### Z12–Z14: kondiční testy na hodinkách
**Kde:** docs/research/FITNESS_TESTS.md §4 (kontrola #339).

| ID | Otázka | Doporučení | Dnes |
|---|---|---|---|
| Z12 | 30-15 IFT: po úseku jít k nejbližší čáře, nebo vždy dopředu ke koncové? Zdroje se rozcházejí. | Ověřit oficiální protokol nebo nahrávku; do té doby „nejbližší“ a na hodinkách ukázat, ke které čáře jít. | **výchozí:** nejbližší čára, pípání podle toho (#339) |
| Z13 | Zdroj tepu u testu se určuje podle počtu vzorků; když hrudní pás uprostřed vypadne, test je pořád „z pásu“. | Podle senzoru, který naměřil hodnocené minuty. | podle počtu vzorků |
| Z14 | Po falešném automatickém konci IFT není cesta zpět (jen Uložit nebo Změnit). | Přidat tlačítko „Ještě běžím“. | chybí |

### R2–R12: připravenost jako číslo, detaily
**Kde:** READINESS_SCORE.md kap. 5, v kódu IMPLEMENTED_READINESS.md 3a (main, #315). Bod 1 (zavést číslo) je rozhodnutý.
**Blokuje:** nic. Každá volba je jedna konstanta v `ReadinessScoring`.

| ID | Otázka a možnosti | Doporučení | Dnes |
|---|---|---|---|
| R2 | Vzorec: A (semafor + jemná část ±15) · B (vede nejslabší ukazatel) · C (vážený průměr) | A. C by dal některé zelené dny pod oranžové. | **výchozí:** A |
| R3 | Váhy: třetina dotazník, spánek, srdce · čtvrtina každý ukazatel · dotazník 0,4, ostatní 0,2 | Třetiny. Bez výsledků jsou rovné váhy rozumná volba. | **výchozí:** třetiny; klidový tep a HRV po šestině |
| R4 | Den po zápase: proti běžnému dni (−5) · proti pásmu po zápase (0) | −5 | **výchozí:** −5, semafor zůstane zelený |
| R5 | HRV a tep lepší než normál: přidávají body · nepřidávají (strop 95) | Přidávají po horní okraj pásma, 100 je dosažitelné. | **výchozí:** přidávají |
| R6 | Nemoc: bez čísla · strop 25 | Bez čísla. | **výchozí:** bez čísla |
| R7 | Přesnost: celá čísla · po 5 · škála 0–10 jako Apple | Celá čísla, podíly se přesně sečtou. | **výchozí:** celá čísla |
| R8 | Minimum ukazatelů s výsledkem: 2 · 1 | 2 | **výchozí:** 2; semafor se ukáže i s 1 |
| R9 | Kde: všude najednou · 4 týdny jen karta Dnes, pak podle šumu | Všude, střední widget s podíly. | **výchozí:** karta Dnes, widgety, komplikace, Smart Stack |
| R10 | Název a odlišení od Apple Readiness (0–10) | Např. „Připravenost na fotbal“, vždy „ze 100“. | **výchozí:** „Připravenost na fotbal“ + „/100“ v 6 jazycích |
| R11 | Graf čísla za 28 dní na Regeneraci | Nepovinné; zdroj nedoporučuje. | **výchozí:** ano, čáry 70 a 40 |
| R12 | Ověření na datech (kap. 4.2): jen v zařízení · dobrovolný export | Jen v zařízení. | nepostavené |
| R13 | Spánek ze Zdraví číst za 88 dní místo 60? Nejstarší dny čtyřtýdenního grafu se jinak hodnotí z kratší historie a vzácně jinak než ve tříměsíčním pohledu (IMPLEMENTED_READINESS.md §7, kontrola #333). | 88 dní; jeden řádek kódu, návyky pak uvidí všech 90 dní. | 60 dní |

### Z15. Poločas uvnitř jednoho úseku GPX: dělit na pauze?
- **Problém:** když jiné hodinky uloží celý zápas jako jeden úsek a poločas je jen mezera v časech bodů, pauza se
  počítá jako hraný čas: 90 + 15 min, minuty i zátěž asi o 17 % výš. Že to tak Garmin Connect a Strava exportují,
  je odvozené, na skutečném souboru neověřené.
- **Možnosti:** mezera bez bodů delší než 2 min rozdělí úsek · nechat a v importu doporučit FIT (ten pauzy zná).
- **Doporučení:** dělit na mezeře delší než 2 min (volba aplikace). Jistota nízká, ověřit na skutečných exportech.
- **Dnes:** pauza se počítá.
- **Kde:** docs/research/DEVICE_INTEGRATIONS.md I1 (kontrola #352).

### Z18. Import, když potom dorazí stejný zápas z hodinek?
- **Možnosti:** záznam z hodinek import nahradí a převezme, co hráč u importu zadal · zeptat se hráče · nechat import.
- **Doporučení:** nahradit. Hodinky mají poločasy, značky, hřiště a námahu; ztratí se jen trasa a tep z druhých
  hodinek (třeba přesnější tep z hrudního pásu).
- **Dnes:** **výchozí:** hodinky import nahradí a hráč dostane hlášku (#355).
- **Kde:** docs/research/DEVICE_INTEGRATIONS.md I2.

### Z19. Krátký záznam z hodinek uvnitř dlouhého importu: zápas odmítnout?
- **Problém:** rozcvička z Apple Watch (20 min) uvnitř zápasu z druhých hodinek (120 min) se bere jako stejný trénink
  a celý zápas se nenaimportuje.
- **Možnosti:** nechat · měřit polovinu importovaného souboru (zápas projde, rozcvička se započítá dvakrát; zápas
  uvnitř importu se zapomenutým stopem by prošel dvakrát).
- **Doporučení:** měřit polovinu importu; ztráta celého zápasu je horší. Můj úsudek, ne zdroj.
- **Dnes:** zápas se odmítne.
- **Kde:** docs/research/DEVICE_INTEGRATIONS.md I3.

### Z16. Změnit druh záznamu (zápas / trénink) v aplikaci?
- **Problém:** zápas spuštěný na hodinkách jako trénink (a naopak) už nejde přepnout. Počítá se pak špatně do sezóny,
  výkonu na 90 minut, odznaků i srovnání v soutěži.
- **Doporučení:** v Detailech volba Zápas / Trénink; po změně se záznam znovu uloží a čísla se přepočítají.
- **Dnes:** nejde.
- **Kde:** docs/research/algorithms/FITNESS.md §8 (kontrola #351).

### Z17. Přepínač 4 / 12 týdnů / Sezóna na Trendech: kam patří?
- **Problém:** mění jen graf týdenní zátěže; karty pod ním (nejvyšší rychlost, vzdálenost zápasů, tep při rychlosti)
  ho nesledují, i když přepínač stojí nad nimi.
- **Doporučení:** přesunout ho do karty „Týdenní zátěž“, ostatní karty nechat.
- **Dnes:** nad všemi kartami.
- **Kde:** docs/research/algorithms/FITNESS.md §8 (kontrola #351).

### Z20. Smazané hřiště se po dalším tréninku vrátí z mapy. Pamatovat si ho?
- **Možnosti:** nechat a napsat to do dialogu smazání · zapamatovat si smazané hřiště a automaticky ho už nepřidávat
  (ruční hledání ho najde dál).
- **Doporučení:** zapamatovat. Hráč maže hlavně špatně vybrané hřiště. Úsudek agenta, ne zdroj.
- **Kde:** docs/AUTOMATION.md §3a PW1 (kontrola #374).

### Z21. Volba hřiště z hodinek se zahodí, když je hráč dlouho mimo hřiště (rozcvička vedle, lavička)?
- **Dnes:** na hřišti musí ležet aspoň 60 % trasy, jinak aplikace volbu hodinek zahodí a hledá v OSM; když nenajde,
  trénink zůstane bez hřiště.
- **Doporučení:** volbu hodinek nechat, když na hřišti leží aspoň zhruba 30 % trasy a jiné uložené hřiště nemá víc.
  Jistota střední, reálné trasy neměřené.
- **Kde:** docs/AUTOMATION.md §3a PW2.

### Z22. Počasí po 5 neúspěšných pokusech potichu zmizí. Ukázat to?
- **Možnosti:** nechat · delší rozestupy mezi pokusy · po vzdání ukázat „Počasí se nepodařilo zjistit“ s tlačítkem
  Zkusit znovu.
- **Doporučení:** poslední. Další dotaz pak spustí hráč (souvisí s S1).
- **Kde:** docs/AUTOMATION.md §3a PW3.

### Z23. Tlačítko „Najít automaticky“ nenajde nově zmapované hřiště až 180 dní. Ptát se serveru znovu?
- **Doporučení:** ano, když uložená odpověď nemá shodu. Je to akce hráče.
- **Kde:** docs/AUTOMATION.md §3a PW4.

---

## 4. Plánování a úroveň soutěže

### L1–L11, L19 a L20: úroveň soutěže a pauza mezi částmi sezóny
**Kde:** LEVEL_AND_OFFSEASON.md §4.5, stories #286 a #288 (tvoje poznámka: „zimní příprava si zaslouží mnohem víc
propracovat“). **Dnes:** F1 a F2 jsou v main (#327) s doporučenými volbami, přehled je v §5 dokumentu. F3 částečně.
**Blokuje:** jen změnu výchozích voleb; fáze F3–F4 (§4.4).

| ID | Otázka a možnosti | Doporučení | Dnes |
|---|---|---|---|
| L1 | Jak měřit úroveň: třídy + česká mapa · jen číslo úrovně v zemi | Třídy + česká mapa. Číslo úrovně se mezi zeměmi nedá srovnat (§1.2). | **výchozí:** třídy + česká mapa (úrovně 1–10) |
| L2 | Rozpor soutěže a počtu tréninků: vyhrává počet tréninků (T)? | Ano. | **výchozí:** rozhoduje T: rozvrh > tvoje odpověď > výchozí T soutěže > 2 |
| L3 | Výchozí T pro krajský přebor a I. A třídu: 2 (jeden měřený tým) · 3 (názor trenéra) | 2 a zeptat se. | **výchozí:** KP a I. A třída → T = 2, v nastavení klubu jde změnit |
| L4 | Ambice: výchozí „držet krok se soutěží“? | Ano. „Další úroveň“ se pak bez volby ukáže jen sbaleně. | **výchozí:** „držet krok“; „O úroveň výš“ je na Úrovních sbalené |
| L5 | Pauza „udržet“: nový minimální plán (2 intenzivní + 1 síla) · dnešní šablona „udržet formu“ (2 S, 2 K, U, M) | Minimální jako výchozí, dnešní jako „víc“. | **výchozí:** minimální plán (2 intenzivní + 1 síla); „víc“ = 4–5 dní nebo „zapracovat na sobě“ |
| L6 | Délka přípravy až 10 týdnů, když hráč zadá začátek týmové přípravy? | Ano. | **výchozí:** až 10 týdnů, když zadáš první týmový trénink |
| L7 | Jeden hlavní cíl pauzy, nebo dva? | Jeden + slabší noha jako doplněk. | **výchozí:** jeden cíl + slabší noha |
| L8 | Tělo jako cíl: jen se sledováním těla, strop 0,7 % týdně, bez rad k jídlu. Souhlas? | Ano (návrh dokumentu). | **výchozí:** jen se zapnutým měřením těla, 0,7 % týdně, bez rad k jídlu |
| L9 | Testy během pauzy: nabízet · vyžadovat | Nabízet. | **výchozí:** nabízí se, nejvýš jednou za 2 týdny |
| L10 | Halový fotbal a futsal v zimě počítat jako zápas (těžký den)? | Ano. | **výchozí:** futsal, hokej, squash = těžký den |
| L11 | Sdílet úroveň a tréninky týdně do komunity? | Zatím ne, rozhodnout později. Komunita by časem dala lepší data o českých soutěžích. | **výchozí:** nesdílí se |
| L19 | Stávající hráči: bez rozvrhu týmu teď počítáme T = 2 (dřív 0) a všichni dostali „držet krok“, aniž si ho vybrali. Bez rozvrhu tak klesnou doplňky z 2 sil, 1 kondice a 1 horní poloviny na 1 sílu; s rozvrhem 2× týdně ubude lehká kondice a horní polovina (LEVEL_AND_OFFSEASON.md §4.5 bod 12, z revize 1. 12.) | T = 2 nechat; stávajícím hráčům nechat „zlepšit se“, dokud ambici sami nezmění; knihovnu nechat. | zatím nerozhodnuto: všichni na „držet krok“ |
| L20 | Rada dne během pauzy o plánu pauzy neví: ve volný den píše „Střední trénink: bez týmu volitelná jednotka, nebo odpočinek“, i když plán má ten den 4 × 4 nebo je týden odpočinku (LEVEL_AND_OFFSEASON.md §4.5 bod 13, kontrola #345) | Brát typ dne z plánu: den s náročnou jednotkou hlavní, s jinou jednotkou střední, volný den a týden odpočinku lehký. | „střední trénink“ bez ohledu na plán |

### L12–L15: plánování dne, otázky z ověření metrik
**Kde:** #263 a souhrn v #251 (L12, L13); komentář v #263 k vedeným tréninkům 2, PR #265 (L14, L15).

| ID | Otázka | Doporučení (z #263) | Dnes |
|---|---|---|---|
| L12 | **MD+2 bez týmového tréninku:** Dnes říká „lehký trénink“, týdenní plán „volno po zápase“. | Sjednotit podle Dnes, protože bere ranní data. Úsudek; specifikace to nechává otevřené (PLANNING §1.4). | rozpor trvá |
| L13 | **Připomínka rozcvičky u tréninku v 7:00 a dřív:** pravidla „2 h předem“ a „ne před 7:00“ jdou proti sobě. | U tréninku před 9:00 připomenout večer předem. | rozpor trvá |
| L14 | **Kratší den (únava ×0,8)** zkracuje jen souvislé běhy (R1, R2, X2). Silové a intervalové tréninky zůstanou stejně dlouhé. | Ubrat jednu sérii nebo jeden úsek. | zkracuje jen souvislé běhy (WORKOUTS.md §5.1) |
| L15 | **R1 má v katalogu 39–59 min** (dřív 30–50). Kratší den má strop 47 min místo 40. | Nechat. Je to jen přesnější výpočet délky. | 39–59 min |

### L16. Volitelný „speed primer“ na MD-2?
- **Co:** R7-lite, nejvýš 6 × 10–20 m s plnou pauzou, jen při zelené připravenosti a aspoň 3 dny po zápase.
- **Doporučení:** zdroj to nechává na tobě; důkazy jen D (návrh). MD-2 nese u profesionálů ještě 56–61 % zrychlení zápasu.
- **Dnes:** **výchozí:** v kódu zapnuto (`WorkoutRules`, varianta speedLite). Jestli jsi to už schválil, nevím.
- **Kde:** WORKOUTS.md §3.2, §7 („PO decisions“ bod 1).

### L17. Těžké intervaly po týmovém tréninku pro hráče s nejvýš 1 tréninkem týdně?
- **Doporučení:** zdroj to nechává na tobě.
- **Dnes:** **výchozí:** v kódu povoleno po týmovém tréninku, ne blíž než 3 dny od zápasu (`WorkoutRules`). Jestli jsi to schválil, nevím.
- **Kde:** WORKOUTS.md §7 („PO decisions“ bod 3).

### L18. Načítat rozpis zápasů ze svazových dat?
- **Problém:** bez souhlasu provozovatele dat to nejde (podmínky fotbal.cz, Livesport, Fotbal u nás).
- **Možnosti:** požádat provozovatele o souhlas · zůstat u ICS, kalendáře a ručního zadání.
- **Doporučení:** zdroj nedoporučuje.
- **Dnes:** odkaz ICS, kalendář iPhonu, ručně.
- **Kde:** #41.

### L21. Další doplněk po „Hotovo“ nebo „Odmítnout“?
- **Problém:** když hráč dnešní doplněk odškrtne nebo odmítne, plán týdne na dnešek hned navrhne jiný (po posilovně
  třeba intervaly, po odmítnutí běhu mobilitu) a karta „Tento týden“ na Dnes nezmizí.
- **Doporučení:** den s odškrtnutým doplňkem (kromě krátké mobility) ani den s odmítnutým už nic dalšího nedostane.
- **Dnes:** navrhne další.
- **Kde:** docs/research/algorithms/PLANNING.md §6 (kontrola #345).

### L22. Kalendář zápasů za celý klub: vybrat tým?
- **Problém:** ověřený kalendář ÖFB obsahuje kromě A-týmu i rezervu, mládež U10–U15 a tréninky. Aplikace bere za
  zápas hráčova týmu každý, kde jedna strana odpovídá klubu, takže hráč A-týmu dostane i zápasy rezervy a mládeže:
  o víkendu 3–5 „zápasů“ a plán týdne podle nich. Projevilo se po opravě čtení „Domácí : Hosté“ (#352).
- **Možnosti:** po načtení ukázat týmy nalezené v kalendáři a hráč jeden vybere · hráč označení týmu dopíše do názvu klubu.
- **Doporučení:** výběr týmu po načtení.
- **Dnes:** počítají se všechny týmy klubu.
- **Kde:** docs/research/FIXTURES.md F1 (kontrola #352).

---

## 5. Posilovna, mobilita, výživa

### G1–G12: posilovna
**Kde:** GYM.md §6.6. Výchozí volby jsou v algorithms/GYM_IMPLEMENTED.md §8 (main, #322). **Blokuje:** G2 ovlivní pravidla kolem zápasu; G10 ladění počítání opakování (fáze 4).

| ID | Otázka a možnosti | Doporučení | Dnes |
|---|---|---|---|
| G1 | Animace: vlastní postavička · Lottie knihovna za ~1 299 USD · mix (postavička + dokoupit složité cviky) | Vlastní postavička: žádné licenční riziko, malá velikost. | **výchozí:** vlastní postavička, 8 cviků na větvi `feature/exercise-animation` |
| G2 | Izometrie nohou (výdrže, nízký objem) na MD-2 jako lehké nohy, nebo držet MD-3 jako ostatní nohy? | GYM.md nedoporučuje, je to otevřená otázka (§1.3). | **výchozí:** přísnější volba, MD-3 a MD+3 |
| G3 | Objemová varianta (svaly): vždy · jen mimo sezónu · vůbec | Skrýt. Fotbalová literatura dává přednost vysoké intenzitě (§2.3). | **výchozí:** skrytá |
| G4 | Hodnocení: jen tři tlačítka · i otázka „kolik by ještě šlo?“ u „lehké“. Zapisovat opakování vždy? | Zdroj nedoporučuje. | **výchozí:** tři tlačítka, opakování vždy, bez otázky |
| G5 | Olympijské zvedání (přemístění z visu): skrýt · nabízet s varováním | Skrýt, potřebuje trenéra (§2.5). | **výchozí:** není v katalogu |
| G6 | Přidat „rameno“ do deníku bolesti a do brány? Mění deník bolesti, 6 jazyků, testy zakázaných slov. | Zdroj nedoporučuje. | **výchozí:** nepřidané, horní polovina zatěžuje „jiné“ |
| G7 | Limity u vlastních setů: blokovat jako knihovna · jen varovat („Tento týden už nohy byly“) | Zdroj nedoporučuje. | **výchozí:** blokovat; bolest a nemoc blokují vždy |
| G8 | Výměna cviku nikdy nebere ohled na bolest? | Ano, kvůli MDR. | **výchozí:** generátor bolest nečte |
| G9 | Jednotky: jen kg · i lb | Zdroj nedoporučuje. | **výchozí:** jen kg |
| G10 | Smí aplikace nahrávat pohyb tvých sérií pro ladění počítání? Data jen v zařízení, export jen ručně. | Zdroj nedoporučuje; čeká na tebe. | **výchozí:** přepínač vypnutý (větev `feature/rep-counting`) |
| G11 | Nordic a kodaňský cvik uvnitř setu nohou: počítat do jejich týdenního limitu a progrese? | Ano. | **výchozí:** počítají se |
| G12 | Obrázky z free-exercise-db nepoužít vůbec, CC BY-SA jen po právní kontrole. Souhlas? | Ano (návrh dokumentu; původ obrázků neznámý). | **výchozí:** žádné cizí obrázky |

### G13. Které kresby patří ke krokům knihovny?
- **Co:** krok `squat` (knihovna píše „half or back squat, or trap-bar deadlift“) ukazuje dřep s činkou vzadu do
  paralely. Krok `hipStretches` (flexory i adduktory) ukazuje jen protažení flexorů kyčle.
- **Možnosti:** schválit · jiné mapování · nakreslit další cviky.
- **Doporučení:** zdroj nedoporučuje („decision for Martin“).
- **Dnes:** **výchozí:** takto namapováno (main, #319).
- **Kde:** docs/research/EXERCISE_ANIMATIONS.md „Library links“.

### G14. Rutiny pro partie trvají déle, než slibuje text. Co s tím?
- **Problém:** PAIN.md §3 slibuje 6–10 min. S výchozími pauzami trvají 10–15 min (rovnováha v kotníku), 16–27 min
  (síla lýtek), 14–19 min (síla kolen) a 11–13 min (záda a trup).
- **Možnosti:** zkrátit pauzy na 30 s · nechat délky a opravit text.
- **Doporučení:** zkrátit pauzy u těchto rutin na 30 s. Jsou to lehká cvičení, ne silový trénink. Návrh bez opory ve zdroji (#263).
- **Dnes:** karta ukazuje skutečnou délku.
- **Kde:** #263 (komentář 30. 11. k vedeným tréninkům 2), WORKOUTS.md §5.1 „Open gap“. Souvisí s M12.

### G15. Týdenní limit horní poloviny: počítat dny, nebo sety?
- **Problém:** set je zatím jedna partie. Prsa a záda ve stejný den už aplikace pustí (#329), ale týdenní limit 2 tréninků horní
  poloviny platí pro všechny partie dohromady: po prsou a zádech v týdnu už ramena nejdou.
- **Doporučení:** počítat do limitu den, ne set (dvě partie v jeden den = jeden trénink), dokud nepůjde spojit partie do jednoho setu. Návrh aplikace (D).
- **Dnes:** počítá se každý set.
- **Kde:** GYM.md §6.6 bod 13.

### G16. Knihovna tréninků nečte týden běžícího plánu. Blokovat, co plán ten týden nemá?
- **Dnes:** v 1. týdnu návratu po pauze, v odpočinkovém týdnu pauzy i s ambicí „držet krok“ knihovna nabídne
  4×4, sprinty nebo těžkou sílu, které týdenní plán ten týden nemá.
- **Možnosti:** (A) zablokovat s důvodem „Tvůj plán tento týden …“ · (B) jen věta na stránce tréninku · (C) nechat.
- **Doporučení:** A pro návrat po pauze a odpočinkový týden (návrat je největší riziko), B pro „držet krok“
  (ambice je přání hráče, ne bezpečnost).
- **Kde:** docs/research/algorithms/WORKOUTS.md §7 bod 9 (kontrola #377); PLANNING.md R8, R10.

### G17. Intervaly podle testu 30-15 staršího než 12 týdnů?
- **Dnes:** vzdálenosti 15/15 a 30/30 (i na hodinkách) se počítají z posledního testu, i když je starý. Rychlostní
  zóny ho po 84 dnech přestanou brát. Po pauze nebo zranění jsou pak úseky příliš dlouhé.
- **Možnosti:** (A) použít, ale ukázat datum testu a „starší než 12 týdnů: zopakuj test“ · (B) starý test
  nepoužít a běžet podle námahy · (C) nechat.
- **Doporučení:** A. Zdroj: WORKOUTS.md §3.6 (opakovat test po 6–8 týdnech), FITNESS.md (12 týdnů).
- **Kde:** WORKOUTS.md §7 bod 10.

### G18. Dva dny po zápase s týmovým tréninkem: „žádné doplňky“, ale mobilita se nabízí. Sjednotit?
- **Možnosti:** (A) ten den pustit M1 a zotavovací rutiny B1 a B4 · (B) zablokovat i sety mobility kromě dechu ·
  (C) nechat.
- **Doporučení:** A. Zotavení nohy nezatíží a hráč nedostane dvě protichůdné odpovědi.
- **Kde:** WORKOUTS.md §7 bod 11, §3.2 A, §4.1; docs/MOBILITY.md.

### G19. Váha v posilovně pro VoiceOver: jeden nastavitelný prvek, nebo dvě tlačítka?
- **Problém:** od #384 je krokovač váhy pro VoiceOver jeden prvek (přejetí nahoru/dolů, čte se v kg). Ovládání hlasem
  (Voice Control) ale už nevidí tlačítka − a + zvlášť.
- **Možnosti:** (A) nechat jeden prvek · (B) dvě tlačítka s popisky „Lehčí“ / „Těžší“ (nové texty v 6 jazycích).
- **Doporučení:** zdroj nedoporučuje. Můj návrh: B, jeden prvek bere Voice Control možnost, kterou dřív měl.
- **Dnes:** jeden prvek.
- **Kde:** GYM.md §6.6 bod 14.

### M1–M12: mobilita a jóga
**Kde:** MOBILITY_YOGA.md §6. Výchozí volby jsou v docs/MOBILITY.md (main, #320). **Blokuje:** M5 fázi 3 (připomínky), M6 a M8 fázi 2, M7 fázi 5.

| ID | Otázka a možnosti | Doporučení | Dnes |
|---|---|---|---|
| M1 | Kde: nová sekce „Mobilita a jóga“ v Přidat trénink · cíle uvnitř aktivity „Mobilita“ | Nová sekce. „Body areas“ přejmenovat na „Síla a rovnováha podle partie“. | **výchozí:** tak postaveno |
| M2 | Bolest: vypnout set partie při jakékoli bolesti · dovolit jemnou mobilitu při 1–3/10. Přidat krk, ramena a hrudník do deníku bolesti? | Vypnout při jakékoli bolesti (hranice MDR). K novým partiím zdroj nedoporučuje (viz G6). | **výchozí:** vypnuto při jakékoli bolesti, partie nepřidané |
| M3 | Večer v den zápasu povolit dýchání a krátký večerní set jako „ne trénink“? | Ano, žádná zátěž. | **výchozí:** povoleno |
| M4 | Sety do 10 min a dýchání nepočítat do stropu 3× týdně? | Ano. | **výchozí:** nepočítají se |
| M5 | Připomínky ve v1: které režimy? | Pevný čas a „se spánkem“. | **výchozí:** žádné, až fáze 3 |
| M6 | Zapisovat dýchání do Zdraví jako Mindful Minutes? Nové oprávnění. | Ano, s vlastním dotazem. | **výchozí:** nezapisuje se, čeká na tebe |
| M7 | Obrázky cviků: v1 jen text · kreslené (asi 60 podkladů) | Jen text. | **výchozí:** jen text, háček pro animace připravený |
| M8 | Haptika stran (`navigationLeftTurn` / `RightTurn`) | Nejdřív vyzkoušet na tvých hodinkách. | **výchozí:** nepoužitá |
| M9 | Dynamický set jen pro vlastní trénink, MD-1 a doma; před týmovým tréninkem dál FIFA 11+. Souhlas? | Ano (návrh dokumentu). | **výchozí:** tak postaveno |
| M10 | Zátěž: mobilitu a jógu zapisovat s námahou 2 (dýchání 1), nebo je z výpočtu vynechat? | Zapisovat (návrh §5.1). | **výchozí:** zapisují se |
| M11 | Text karty M1: nechat „Strečink ve studiích zranění nesnížil“ · zpřesnit na „ve většině studií“ | Nechat; novější a větší metaanalýza [Y12]. | **výchozí:** beze změny |
| M12 | Výměna strany 5 s místo 15 s i v rutinách B1–B4? Řešit spolu s G14, nebo zvlášť? | Zdroj nedoporučuje. | **výchozí:** 5 s jen v setech mobility |
| M13 | Počítat sety mobility a jógy do odznaku „Vedené tréninky“? | Ano, sety delší než 10 min; krátké sety a dýchání ne. | odznak počítá jen tréninky z knihovny |

### N1–N12: výživa a pití po tréninku
**Kde:** NUTRITION.md §4.5. Výchozí volby jsou v algorithms/IMPLEMENTED_NUTRITION.md §1 (main, #323). Všechny odpovídají doporučení. **Blokuje:** N6 a N10 fázi 3 (karta před zápasem).

| ID | Otázka a možnosti | Doporučení | Dnes |
|---|---|---|---|
| N1 | Zdroj hmotnosti: (a) jen z Těla · (b) z Těla nebo ručně po 5 kg · (c) nikdy | (b) | **výchozí:** (b) |
| N2 | Karta ve výchozím stavu zapnutá, nebo vypnutá? | Zapnutá, hmotnost jen na přání. Bez hmotnosti nečte nic citlivého. | **výchozí:** zapnutá |
| N3 | Běžný tréninkový den: ACSM 5–7 g/kg · UEFA 3–6 g/kg | 5–7 pro hlavní trénink od 45 min, 3–5 pro lehký. Jistota nízká. | **výchozí:** 5–7 při námaze ≥ 5 a ≥ 45 min, jinak 3–5 |
| N4 | MD+1 6–8 g/kg i pro amatéry? | Jen po aspoň 60 odehraných minutách. | **výchozí:** tak |
| N5 | Alkohol: (a) neutrální věta · (b) s čísly · (c) nic | (a), čísla jen v „Proč?“. | **výchozí:** (a), jen dospělí, po zápase, jde vypnout |
| N6 | Kofein jen větou o spánku; dávka před zápasem až ve fázi 3 a jen pro dospělé? | Ano. | **výchozí:** jen věta o spánku |
| N7 | Do 18 let: talíř a příklady, bez g/kg, nic o alkoholu a kofeinu? | Ano. | **výchozí:** tak |
| N8 | Denní součet sacharidů na kartě („450–600 g“), nebo jen další jídlo? | Součet jen u zápasu, MD-1, MD+1 a dvou jednotek. | **výchozí:** tak |
| N9 | Příklady jídel: obecné · místní podle jazyka | Obecné, fungují v 6 jazycích. | **výchozí:** obecné |
| N10 | Hodinky: nic · jeden řádek ve fázi 3 | Nic do fáze 3. | **výchozí:** nic |
| N11 | Upozornění 30 min po tréninku? | Ne, karta na Dnes stačí. | **výchozí:** žádné |
| N12 | Odhadovat litry i pro jednotky bez vážení z dřívějších vážení? | Ano, jako pásmo „podle tvých dřívějších vážení“. | **výchozí:** ano |

---

## 6. Hodinky a haptika

### H1. Který styl ťukání při hlídání tempa je nejsrozumitelnější?
- **Možnosti:** 1×/2× · rytmus (5 cvaknutí, která se zrychlují nebo zpomalují) · jen obrazovka.
- **Doporučení:** výchozí 1×/2×: počet poznáš i bez zvuku. Rytmus stojí asi 2 s tepu ze zápěstí. Který styl je
  nejjasnější, máš vyzkoušet na hodinkách; žádná studie to na běžícím zápěstí netestovala.
- **Dnes:** **výchozí:** 1×/2× (main, #311).
- **Kde:** WORKOUTS.md §5.4, §7.

### H2. Sedí význam 1× a 2×?
- **Dnes:** 1 ťuknutí = jsi pomalý, zrychli. 2 ťuknutí = jsi rychlý, zpomal (`PaceHapticStyle.count`).
- **Proč se ptám:** tvoje zadání v #303 zní „pomaleji 1× zavibrovat, rychleji 2×“. Dá se číst oběma směry.
  Tuhle nejasnost jsem odvodil sám z textu #303 a kódu; dokument ji neuvádí.
- **Možnosti:** nechat · prohodit.

### H3. Pauza podle tepu: jaký výchozí cíl?
- **Možnosti:** 65 % max. tepu · pevně 110 tepů/min (tvůj příklad).
- **Doporučení:** 65 % max. tepu (Laursen 2002). Pevné číslo je pro 20letého a 45letého jiný podíl maxima.
  110 jde nastavit (90–160 po 5). Volba je ve výchozím stavu vypnutá, protože studie používaly pevné pauzy.
- **Dnes:** **výchozí:** vypnuto; po zapnutí 65 % max. tepu (main, #311).
- **Kde:** WORKOUTS.md §5.5.

### H4. Má se hotová obrazovka vedeného tréninku nebo testu zavřít sama?
- **Problém:** hotová obrazovka se počítá jako otevřená. Siri ani Ovládání nespustí nový záznam, dokud hráč neťukne Hotovo.
  U zápasu se hotová obrazovka zavře sama.
- **Doporučení:** udělat to jako u zápasu; výsledek je v tu chvíli už uložený.
- **Dnes:** hotová obrazovka blokuje nový záznam (#272).
- **Kde:** #263 (komentář 30. 11. k PR #272).

### H5–H7: počítání opakování (beta)
**Kde:** GYM.md §4.7 „Rozhodnutí pro tebe“ (main, #318). Bod 1 tamtéž je G10.

| ID | Otázka | Doporučení | Dnes |
|---|---|---|---|
| H5 | Mají potvrzené počty jít do iPhonu už teď, nebo až s fází 2 (`LoggedSet`)? | Zdroj nedoporučuje. | **výchozí:** zatím nejdou |
| H6 | Má jít vypnuté počítání u cviku znovu zapnout ručně (např. v nastavení cviku)? | Zdroj nedoporučuje. | **výchozí:** ručně zapnout nejde |
| H7 | Shyby, kliky a bradla přeřadit v §2.5 z „ano“ na „možná“? Ruka se při nich skoro nehýbe. | Přeřadit (návrh D). | **výchozí:** nepočítají se |

### H8. Běh bez GPS (pás, hala, výpadek signálu): klepat podle tepu?
- **Problém:** běh s cílovým tempem bez GPS nedostane žádná klepnutí, ani podle tempa, ani podle tepu.
- **Doporučení:** když běh 60 s po startu nemá rychlost z GPS, klepat podle tepu.
- **Dnes:** bez GPS se neklepe.
- **Kde:** WORKOUTS.md §7 bod 4 (kontrola #332).

### H9. Nejnižší nabízené tempo 6 km/h místo 5?
- **Problém:** pod 4 km/h aplikace bere běh jako zastavení, takže při cíli 5 km/h „zrychli“ nikdy nepřijde.
- **Doporučení:** nabízet nejníž 6 km/h.
- **Dnes:** výběr začíná na 5 km/h.
- **Kde:** WORKOUTS.md §7 bod 5 (kontrola #332).

### H10–H12: vedené tréninky z kontroly kódu
**Kde:** WORKOUTS.md §7 body 6–8 (kontrola #338).

| ID | Otázka | Doporučení | Dnes |
|---|---|---|---|
| H10 | Nehodnocený vedený trénink se nepočítá do zátěže a na iPhonu ho nejde ohodnotit dodatečně (zápas jde). | Nechat iPhone zeptat se na náročnost dodatečně, jako po zápase. | nejde |
| H11 | Obrazovka čekání po „Spustit na hodinkách“ zůstává otevřená i po 10 min a blokuje Siri, Ovládání a výzvy (souvisí s H4). | Zavřít po 10 min; pozdní plán počká v seznamu. | zůstává otevřená |
| H12 | Gesto pauzy na Ultra (Akční a boční tlačítko) pozastaví zápas i trénink, ale ne vedený trénink. | Pozastavit i vedený trénink. | nepozastaví |

### H13–H14: nahrávání z kontroly kódu
**Kde:** docs/research/STORAGE_TRANSFER_BATTERY.md §3.5 (kontrola #342).

| ID | Otázka | Doporučení | Dnes |
|---|---|---|---|
| H13 | Obnova po pádu, když trénink v HealthKitu nepřežil (méně než 5 min od posledních dat): nahrávání jede bez tepu a bez běhu na pozadí, GPS se při spuštěné ruce zastaví. | Spustit od chvíle obnovy nový trénink v HealthKitu. | jede dál bez tepu |
| H14 | Strop pro zachycené pohyby (sběr dat pro kopy nad 3 g): zápas může dát desítky MB v paměti hodinek i v přenosu (odhad, neověřeno). | 500 oken na záznam (návrh) a změřit na hodinkách. | bez stropu |

### H15. Widget ráno nahoru ve Smart Stacku, i když aplikace ještě neběžela?
- **Problém:** snapshot ze včerejška má relevanci 5, takže pravidlo „ráno, dokud chybí dotazník, 80“ platí jen tehdy,
  když hráč aplikaci ráno už otevřel. Snapshot ze včerejška přitom znamená, že dnešní dotazník ještě není.
- **Doporučení:** na iPhonu ráno (5–11 h) se snapshotem ze včerejška relevance 80 a klepnutí rovnou na dotazník;
  na hodinkách nechat 5, protože otevření aplikace na hodinkách snapshot neobnoví.
- **Dnes:** 5 (`ReadinessSnapshot.relevance`).
- **Kde:** docs/WIDGETS.md W1 (kontrola #344).

### H16. Zóny podle rezervy tepu i na hodinkách?
- **Problém:** s volbou Tepové zóny → Rezerva počítá iPhone zóny z klidového tepu, hodinky živé zóny vždy z maxima.
  Při stejném tepu tak hodinky během zápasu ukážou jinou zónu, než potom ukáže iPhone.
- **Doporučení:** poslat hodinkám režim a klidový tep (dvě volitelná pole) a počítat živé zóny jako iPhone. Druhá
  možnost: nechat a v nastavení napsat, že hodinky ukazují zóny z maxima.
- **Dnes:** hodinky z maxima.
- **Kde:** docs/AUTOMATION.md D2 (kontrola #358).

### H17. Vedený trénink, který starší aplikace na hodinkách nepřečte?
- **Problém:** hodinky ho tiše zahodí, iPhone přitom aplikaci na hodinkách otevře, jako by plán dorazil.
- **Doporučení:** ukázat na hodinkách „Aktualizuj Football Buddy na hodinkách“ (nový text v 6 jazycích).
- **Dnes:** nic se neukáže.
- **Kde:** docs/AUTOMATION.md D3 (kontrola #358).

### H18. Dnešní plán od Siri i na hodinkách?
- **Problém:** zkratky z iPhonu na hodinkách nejdou spustit (Apple, WWDC23 10102: „App Shortcuts from a paired iOS
  device cannot be run on the Watch.“). Hráč na hřišti bez telefonu se Siri na plán nezeptá.
- **Možnosti:** nechat jen iPhone · přidat akci do hodinek, která odpoví ze snímku připravenosti, který hodinky už
  mají pro widgety.
- **Doporučení:** přidat. Data už na hodinkách jsou, nic nového neopouští zařízení.
- **Dnes:** jen iPhone.
- **Kde:** docs/AUTOMATION.md §5 SI1 (kontrola #368).

### H19. „Spusť zápas“ řečené iPhonu?
- **Problém:** záznam spouští jen hodinky (Siri, Action button, Ovládání). Šlo by to i z iPhonu přes
  `HKHealthStore.startWatchApp`.
- **Doporučení:** nechat. Spuštění na dálku bez pohledu na hodinky snadno nahraje špatný druh záznamu a stejnou
  cestu dnes používá vedený trénink.
- **Dnes:** nepostaveno.
- **Kde:** docs/AUTOMATION.md §5 SI2.

### H20. Má Siri u „Posledního tréninku“ zmínit i posilovnu, mobilitu nebo vedený trénink?
- **Doporučení:** nechat. Akce mluví o zápase nebo tréninku, doplňky nemají vzdálenost ani sprinty.
- **Dnes:** **výchozí:** jen zápas nebo trénink.
- **Kde:** docs/AUTOMATION.md §5 SI3.

### H21. S VoiceOverem hlásit na hodinkách každé opakování?
- **Problém:** od #384 hodinky s VoiceOverem ohlásí každé nové opakování („5 z 12“); u rychlých sérií to může být upovídané.
- **Možnosti:** každé opakování · každé páté a poslední · jen konec série.
- **Doporučení:** zdroj nedoporučuje. Můj návrh: nechat každé opakování, jinak hráč počet nezjistí; změnit podle zkušenosti.
- **Dnes:** **výchozí:** každé opakování.
- **Kde:** GYM.md §6.6 bod 15.

---

## 7. Motivace a karty

### O1. Soutěžení v odznacích chybí záměrně. Nechat?
- **Co:** studie STEP UP našla soutěž jako nejúčinnější složku. Aplikace ji v odznacích a výzvách vynechává
  a nic neodměňuje pořadí (pravidlo 7). Je to designová volba, ne výsledek studie.
- **Doporučení:** dokument volbu drží, neklade ji jako otázku. Uvádím ji, protože souvisí s K9.
- **Dnes:** **výchozí:** bez soutěže (main, #316).
- **Kde:** ACHIEVEMENTS.md „Rules the code follows“ bod 7, „Not verified or open“.

### O2. Ukončení plánu pauzy zruší pozastavení minulých týdnů. Přijmout, nebo opravit?
- **Co:** když hráč plán pauzy ukončí, minulé týdny pauzy přestanou být pozastavené. Běžící týdenní série pak může
  spadnout. Získané odznaky zůstanou.
- **Doporučení:** zdroj nedoporučuje.
- **Dnes:** chová se tak (main).
- **Kde:** ACHIEVEMENTS.md „Not verified or open“.

### O3. „Použít jinou fotku“ na obrázku ke sdílení se neukládá. Nechat?
- **Proč tak:** druhý uložený soubor by znamenal další data v telefonu i v záloze. Cena: příště ji musíš vybrat znovu.
- **Doporučení:** nechat (rozhodnutí zapsané v dokumentu).
- **Dnes:** **výchozí:** neukládá se (main, #313).
- **Kde:** PLAYER_CARD.md „Fotka na obrázku ke sdílení“.

### O4. Reference karty hráče později z dat komunity?
- **Návrh:** až bude v komunitě aspoň 50 hráčů na pozici, nahradit reference rozložením hráčů s hodinkami (a verzovat je).
- **Proč:** dnes je reference jeden portugalský amatérský tým a abstrakt jedné studie. Hodinky (1 Hz) rychlý běh
  podhodnocují, takže hráči mohou vycházet systematicky níž.
- **Doporučení:** dokument to navrhuje. Rozhodnout až s K2.
- **Dnes:** reference ze studií. Karta ani fotka se nesdílí.
- **Kde:** PLAYER_CARD.md „Co není ověřené“.

### O5. Poznámka „Upraveno: N dní s nemocí nebo bolestí“ se ukazuje i u pauzy podle plánu. Přepsat?
- **Doporučení:** text rozšířit na nemoc, bolest nebo pauzu, v 6 jazycích.
- **Dnes:** text mluví jen o nemoci a bolesti.
- **Kde:** ACHIEVEMENTS.md, otevřená rozhodnutí (kontrola #335).

### O6. Výzva „Hodnoť jednotky“ pro hráče s méně než asi 4 tréninky měsíčně: nenabízet, nebo menší cíl 1–2?
- **Doporučení:** nenabízet (tak je to teď).
- **Dnes:** **výchozí:** nenabízí se (#335).
- **Kde:** ACHIEVEMENTS.md, otevřená rozhodnutí.

### O7. Pravidelnost na kartě minulé sezóny počítat z té sezóny?
- **Dnes:** karta minulé sezóny (obrazovka Sezóna, obrázek ke sdílení) bere pravidelnost z posledních 6 týdnů
  před dneškem, ne z té sezóny.
- **Možnosti:** (a) 6 týdnů před koncem té sezóny · (b) průměr za týden celé sezóny · (c) u minulé sezóny
  pravidelnost neukazovat.
- **Doporučení:** (a). Konec sezóny bývá pauza, číslo proto vyjde nízko. Návrhové rozhodnutí, studie k tomu nejsou.
- **Kde:** docs/research/PLAYER_CARD.md, otevřená rozhodnutí (kontrola #367).

### O8. Zápas, kde hodinky měly GPS jen část času: vynechat z karty?
- **Dnes:** vzdálenost je jen z části zápasu, ale dělí se všemi minutami. Záložník s jediným zápasem a GPS 45
  z 90 minut by měl výdrž na kartě kolem 17 místo 72. Týká se i čísel na 90 minut a trendů.
- **Možnosti:** (a) ukládat podíl času s GPS a zápasy pod 75 % vynechat · (b) dělit jen minutami s GPS ·
  (c) nechat a upozornit.
- **Doporučení:** (a). Hranice 75 % je výchozí hodnota z FITNESS.md §2.7. (b) by nadhodnotilo hráče, kterému GPS
  vypadlo v klidné části. Potřebuje novou verzi analýzy (přepočet záznamů, viz T1).
- **Kde:** docs/research/PLAYER_CARD.md.

### O9. Zápasy importované z jiných hodinek do karty počítat?
- **Dnes:** zápas z GPX, TCX nebo FIT se do karty, čísel na 90 minut a trendů počítá stejně jako záznam
  z našich hodinek. Jiné zařízení může zaznamenávat řidčeji a stopa může zahrnovat i přestávku.
- **Možnosti:** (a) nechat · (b) vynechat je z karty, čísel na 90 minut a trendů (v součtech sezóny zůstanou) ·
  (c) počítat je jen při hustotě bodů kolem 1 s.
- **Doporučení:** (b), dokud aplikace neumí hustotu bodů zkontrolovat.
- **Kde:** docs/research/PLAYER_CARD.md (FITNESS.md §0, Jennings 2010, Rampinini 2015).

### O10. Začátek sezóny: ukazovat do prvních zápasů kartu minulé sezóny?
- **Dnes:** od 1. 7. má karta nové sezóny jen pomlčky a pravidelnost, dokud hráč neodehraje zápas od 30 minut
  s GPS.
- **Doporučení:** do 90 minut zápasů nové sezóny ukazovat kartu minulé sezóny s jejím označením. Příprava trvá
  4–8 týdnů a prázdná karta v ní nic neříká.
- **Kde:** docs/research/PLAYER_CARD.md.

---

## 8. Video a kamera

### V1. Klipy z Veo videa podle časové osy hodinek?
- **Co:** naimportuješ MP4 zápasu a jednou označíš výkop. Aplikace pak ukáže tvé sprinty, top rychlost a zrychlení
  s přeskokem v čase a exportem klipu. Bez počítačového vidění, vše v telefonu.
- **Doporučení:** udělat brzy, je to malé (S). Riziko: kamera, která sleduje míč, tě v tu chvíli nemusí mít v záběru.
- **Potřeba od tebe:** jedno MP4 celého zápasu z Veo + odpovídající záznam z hodinek, souhlas klubu, jakou kameru
  a plán Veo klub má, jestli má Analytics 2.
- **Dnes:** nic.
- **Kde:** #229, docs/research/VIDEO_ANALYSIS.md A4 a C (fáze 4a).
- **Blokuje:** V2 a odložené highlighty (#304).

### V2. Vlastní sledování hráčů ve Veo videu?
- **Doporučení:** až naposled. Je to výzkum (L), nejdražší, nejméně přesné a právně nejsložitější. Jen v telefonu,
  jen vlastní stopa, souhlas klubu, právní posouzení. Nikdy nestahovat soukromé API Veo.
- **Potřeba:** několik zápasů s daty z hodinek, ověřit, jestli jde stáhnout panorama; upozornit klub a spoluhráče; pravidla pro mládež.
- **Dnes:** nic.
- **Kde:** #230, docs/research/VIDEO_ANALYSIS.md A4, C (fáze 5).

### V3. Měřit chodidlo (úhel, dopad na patu nebo špičku)?
- **Problém:** Apple Vision končí u kotníku, nemá patu ani špičku.
- **Možnosti:** přidat MediaPipe Pose Landmarker (33 bodů včetně paty a špičky, v telefonu), 240 fps, zóna cíle,
  kontrola na 20–30 klipech proti ručnímu odečtu; práce M–L a nová závislost · nechat.
- **Doporučení:** zdroj nedoporučuje. Důkazy pro úhel chodidla jsou slabší a smíšené. Studii, která by testovala
  pokyn „špička nahoru“ pro rychlost, rešerše nenašla (jistota střední).
- **Dnes:** aplikace měří, kde chodidlo dopadá (kotník před kolenem, vzdálenost před kyčlemi). To má nejvíc důkazů.
- **Kde:** docs/VIDEO_TESTS.md „The ankle and the foot“ bod 4.

### V4. Nasbírat skutečné klipy pro nápovědu k technice sprintu?
- **Potřeba:** 20–30 klipů ze zóny cíle (ty a spoluhráči se souhlasem), jednou ohodnocené trenérem nebo
  fyzioterapeutem (S-MAS body 9 a 10). K tomu ručně určený dopad a odraz při 240 fps a pár celých běhů s ručně
  změřeným úhlem trupu.
- **Doporučení:** bez nich nejde nastavit rezervu 5°, úrovně jistoty ani pravidlo dopadu na skutečných datech.
- **Pozor:** video zůstává v telefonu. Klipy spoluhráčů by musely odejít z jejich telefonu, to je tvoje rozhodnutí.
- **Dnes:** prahy naladěné jen na syntetických datech, štítek beta.
- **Kde:** docs/VIDEO_TESTS.md „Limits and open points“ a „Still needed“, VIDEO_ANALYSIS.md C (fáze 3).

---

## 9. Soukromí a GDPR

### S1. Poloha pro počasí a hledání hřiště odchází třetím stranám bez dotazu. Ptát se?
- **Dnes:** po každém tréninku s GPS jde poloha do Open-Meteo (zaokrouhleně asi na 1 km, logy až 90 dní)
  a do Overpass (přesný výřez ±300 m, délku logů rozbor nenašel). Střed hřiště dostane i geokodér Applu (docs/AUTOMATION.md
  a text v Nastavení to uvádějí, kontrola #352). Ve výchozím stavu zapnuto, bez dotazu.
  Privacy manifest polohu uvádí (#281).
- **Možnosti:** (1) při prvním tréninku s GPS se jednou zeptat, volba jde změnit v Nastavení · (2) obojí vypnout
  a zapínat jen v Nastavení · (3) nechat a jen uvést v zásadách (hrozí odmítnutí).
- **Doporučení:** (1). Jistota střední; je to výklad pravidel App Review a GDPR, ne právní posouzení.
- **Kde:** #282 a komentář v něm.
- **Blokuje:** vydání. App Review 5.1.2(i) chce souhlas před posláním osobních údajů třetí straně; zásady ochrany
  soukromí musí obě služby jmenovat (5.1.1(i)).
- **Od #374:** čekající dotaz na počasí nebo hřiště odchází hned po předchozím, ne až při dalším otevření
  aplikace. Posílá se totéž, jen dřív.

### S2. Sběr nahrávek od kamarádů: i automatický upload (varianta B)?
- **Možnosti:** stačí varianta A (ruční export se souhlasem) · přidat B.
- **Co B potřebuje:** tvůj osobní AWS účet, rozhodnutí, kdo data uvidí, a výslovný souhlas (tep je zdravotní údaj, čl. 9 GDPR).
- **Doporučení:** zdroj nedoporučuje.
- **Dnes:** varianta A hotová.
- **Kde:** #60 (komentář 28. 11.), ROADMAP.md bod 5.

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

### S4. Cviky navazující na bolest: zůstat u varianty A?
- **Možnosti:** A: varovné signály, ubrání zátěže, knihovna k vlastnímu výběru · automatické cvičení podle bolesti
  (nejspíš zdravotnický prostředek, MDR třída IIa).
- **Doporučení:** A.
- **Dnes:** A je postavená (#214). Aplikace nikdy nenabízí cvik „na bolest“. Tím je vyřízený i bod 2 z WORKOUTS.md §7
  (deník bolesti podle partie).
- **Kde:** #192, ROADMAP.md bod 6 („doporučuji ne kvůli MDR“).
- **Zbývá:** potvrdit, že tím #192 končí.

### S5–S10: deník bolesti z kontroly kódu
**Kde:** docs/PAIN_LOG.md „Needs review before release“ body 6–10 (kontrola #337). Patří k odborné kontrole S3.

| ID | Otázka | Doporučení | Dnes |
|---|---|---|---|
| S5 | Při 4/10 a víc nebo po doporučení k odborníkovi chrání aplikace jen dnešek a knihovnu; plán týdne na další dny bolavou partii dál zatěžuje, i když text slibuje opak. | Přiřadit každému doplňku partie, které zatěžuje, a plán týdne podle toho filtrovat. | další dny se nefiltrují |
| S6 | Bezpečnostní otázky po 48 h od náhlé bolesti znovu (PAIN.md řádek 4). | Zeptat se znovu při první aktualizaci po 2 dnech. | jen při nové epizodě nebo vyšší bolesti |
| S7 | Obnova zálohy po odvolání souhlasu vrátí deník i staré datum souhlasu bez dotazu. | Znovu ukázat souhlas. | vrátí bez dotazu |
| S8 | Mírná bolest 1–3/10 v den zápasu, den před ním nebo v den regenerace: den se nemění, ale důvod píše „o stupeň lehčí“. | Ukázat existující větu „domluv se s trenérem“. | „o stupeň lehčí“ |
| S9 | Knihovna radí hráči s bolestí kolena kratší páku u Copenhagen a s bolestí třísel vynechat kop prsa. To je úprava cviku podle bolavé partie. | Cvik úplně vynechat, nebo dát ke kontrole na shodu s předpisy (MDR). | radí úpravu |
| S10 | Deník bolesti je v Application Support, takže i v záloze iPhonu (iCloud, Finder), ale souhlas píše „jen v tomto iPhonu“ (docs/PAIN_LOG.md bod 11, kontrola #341). | Nechat v záloze a doplnit do souhlasu „a v záloze tvého iPhonu“. | text to neříká |

### S11. Přepínač „Ukládat tréninky do Zdraví“ tréninky z hodinek neovlivní. Co s tím?
- **Problém:** přepínač v Nastavení → Data řídí jen zápis náročnosti z iPhonu. Hodinky trénink do Zdraví uloží vždy
  (i vedené tréninky). Kdo přepínač vypne, čeká, že ve Zdraví nic nebude.
- **Možnosti:** přejmenovat na „Ukládat náročnost do Zdraví“ s poznámkou, že hodinky trénink ukládají vždy · poslat
  volbu hodinkám a při vypnutí trénink zahodit (pak nejsou kruhy aktivity).
- **Doporučení:** přejmenovat. Bez uloženého tréninku hráč přijde o kruhy aktivity.
- **Dnes:** přepínač tréninky z hodinek neovlivní.
- **Kde:** docs/AUTOMATION.md D1 (kontrola #344).

### S12. Widgety na zamčené obrazovce a ciferníku ukazují skóre připravenosti a nemoc. Skrývat je?
- **Dnes:** zamčená obrazovka iPhonu, ciferník a Smart Stack ukazují skóre a úroveň připravenosti, ikonu nemoci
  a typ doporučení každému, kdo telefon nebo hodinky vidí. Nic není označené jako citlivé; Apple píše, že redakci
  připravuje vývojář, takže systémová volba „Allow Access When Locked → Lock Screen Widgets“ to nejspíš neskryje
  (neověřeno). Deník bolesti se na widget nedostane.
- **Možnosti:** (1) označit skóre, signály a nemoc jako citlivé (`privacySensitive`); skryjí se jen u hráče, který
  si to v Nastavení iPhonu nebo hodinek zvolí · (2) nechat.
- **Doporučení:** (1). Jistota střední: Apple to tak popisuje (Platform Security, „WidgetKit security“), vývojáři ale
  hlásí, že s Face ID redakce nefunguje spolehlivě. Ověřit na zařízení.
- **Kde:** docs/PRIVACY.md kap. 5 (kontrola soukromí 2. 12.).

### S13. Deník bolesti má výchozí ochranu souborů (třída C). Zpřísnit?
- **Dnes:** **výchozí:** třída C, jak doporučení radí na teď. SwiftData i deník bolesti mají třídu C: po prvním odemčení od zapnutí jsou čitelné i v zamčeném
  telefonu. Fotka na kartě a měření z obnovené zálohy mají třídu A.
- **Proč ne hned:** aplikace se spouští i na pozadí v zamčeném telefonu (přenos z hodinek). S třídou A by se deník
  neotevřel a do dalšího spuštění by vypadal prázdný, takže doporučení dne by bolest nehlídalo (odvozeno z kódu,
  neověřeno).
- **Doporučení:** nechat C do příchodu Macu; pak deník otevírat až po odemčení (`isProtectedDataAvailable`), dát mu
  třídu A a ověřit na zařízení. Jistota střední.
- **Kde:** docs/PRIVACY.md kap. 2.

### S14. Hodinky žádají čtení aktivní energie, kterou aplikace nepoužívá
- **Dnes:** hodinky žádají o čtení tepu a aktivní energie (`WorkoutServices.swift`), text povolení zmiňuje jen tep.
  Aktivní energii aplikace nikde nečte.
- **Možnosti:** (1) aktivní energii z žádosti vyjmout · (2) doplnit ji do textu povolení.
- **Doporučení:** (1), méně dat. Ověřit na hodinkách, že trénink ve Zdraví dál ukazuje kalorie (zapisuje je
  systémový záznam tréninku; že k tomu čtení není potřeba, je odhad). Jistota střední.
- **Kde:** docs/PRIVACY.md kap. 1.

## 10. Výkon

### T1. Přepočet záznamů po nové verzi analýzy blokuje spuštění aplikace. Přesunout na pozadí?
- **Dnes:** když nová verze aplikace změní analýzu záznamů, aplikace při spuštění na hlavním vlákně znovu přepočítá
  a uloží každý záznam (`AppModel.init`, `reindexIfOutdated`). Na Windows s 294 záznamy trvá 40–54 s, většinu času
  bere převod záznamu do JSON a zpět. Na iPhonu odhadem jednotky sekund, neměřeno.
- **Riziko:** iOS ukončí aplikaci, která příliš dlouho nevykreslí první obrazovku (watchdog, kód 0x8badf00d). Pevný
  limit Apple neuvádí, ve výpisech pádů bývá kolem 20 s. Když se přepočet nestihne, spadne aplikace při každém
  spuštění znovu, protože přepočet začíná vždy od prvního záznamu (odvozeno z kódu `reindexIfOutdated`). S dalšími
  sezónami čas roste lineárně.
- **Možnosti:** (1) přepočítat na pozadí a mezitím ukazovat staré souhrny · (2) ukládat záznamy binárně
  (`CompactSessionCodec`) místo JSON; mění formát úložiště · (3) nechat.
- **Doporučení:** zdroj nedoporučuje. Můj návrh: (1). Nemění formát dat a odstraní riziko pádu při spuštění.
  Jistota střední: čas na iPhonu je odhad.
- **Kde:** docs/PERFORMANCE.md bod V1 (kontrola výkonu 2. 12.); Apple: [Addressing watchdog terminations](https://developer.apple.com/documentation/xcode/addressing-watchdog-terminations),
  [Identifying the cause of common crashes](https://developer.apple.com/documentation/xcode/identifying-the-cause-of-common-crashes).

### T2. Každé nové hřiště přepočítá všechny záznamy. Nechat?
- **Dnes:** když aplikace zapamatuje nové hřiště, i automaticky z OpenStreetMap po příchodu záznamu, přepočítá
  všechny záznamy (`AppModel.swift`, `remember` → `update` → `reindex`). Na Windows to trvá desítky sekund na
  hlavním vlákně.
- **Možnosti:** (1) přepočítat jen záznamy na tom hřišti. Je to levnější, ale ostatní záznamy by si nechaly staré
  kotvy (maximální rychlost a tep), takže se změní chování · (2) přepočítávat dál všechno.
- **Doporučení:** zdroj nedoporučuje. Můj návrh: (2), ale na pozadí stejně jako T1. Chování se nezmění.
  Jistota střední.
- **Kde:** docs/PERFORMANCE.md bod V2.

## 11. Překlady

Volba slov z kontroly překladů (#372). Kód zatím používá dnešní texty. Podrobnosti a stav v docs/LOCALIZATION.md.

| ID | Otázka | Doporučení |
|---|---|---|
| J1 | Mobilita: celá sestava cviků se jmenuje „set“ a plete se se sérií v posilovně | cs „sestava“, de „Programm“, es „rutina“ |
| J2 | Hodnocení série „Right“: fr „Juste“ a es „Justo“ zní jako „tak tak“ | fr „Bien“, es „En su punto“ |
| J3 | de „Obere/Untere Regionalligen“ klame (Regionalliga = 4. liga v Německu) | „Ober- und Verbandsligen“ / „Landes- und Bezirksligen“ |
| J4 | pl „Wyżsi/Niżsi amatorzy“ zní jako vyšší a menší postavou | „Amatorzy wyższych/niższych lig“ |
| J5 | pl „Twój/Ty“ jednou velkým, jednou malým písmenem | jeden styl v samostatné změně |
| J6 | de „min“ i „Min.“ na jedné obrazovce hodinek | jedna forma |
| J7 | de „Schnelle Läufe“ se nevejde do přepínače | kratší název (zdroj žádný nenavrhuje) |
| J8 | es fáze „Build“ = „Carga“, stejně jako zátěž | „Desarrollo“ |
| J9 | fr „Courses d'élan“ znamená rozběh ke skoku | „Montées en vitesse“ |
| J10 | Drobnosti: Nordic v cs, „jednotka/jednostka“, pl „Korpus“/„Core“, es „goma“/„banda“, es „Trabajar en mí“ | sjednotit; es „Mejorar“ |
