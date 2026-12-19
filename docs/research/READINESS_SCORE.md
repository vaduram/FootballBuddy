# Připravenost jako jedno číslo 0–100 (story #284)

Rešerše a návrh pro Martina. Stav k 30. 11. 2026. Není to kód, jen podklad pro rozhodnutí.

**Implementováno** (větev `feature/readiness-score`, 30. 11. 2026): vzorec A s doporučenými výchozími hodnotami všech rozhodnutí z kapitoly 5; každé je jedna konstanta v `ReadinessScoring` a dá se změnit. Co přesně platí v kódu: [IMPLEMENTED_READINESS.md](algorithms/IMPLEMENTED_READINESS.md) 3a. Ověření na datech (kap. 4.2) zatím chybí.

**Otázka (#284):** dá se celá připravenost ukázat jako jedno číslo, kde má každá část svůj podíl? Například „dnes 80, protože ses dobře vyspal a máš dobrý dotazník; klidový tep je vyšší, ale HRV je dobrá“.

Navazuje na [READINESS.md](algorithms/READINESS.md) (rešerše čtyř ukazatelů), [IMPLEMENTED_READINESS.md](algorithms/IMPLEMENTED_READINESS.md) (co dnes platí v kódu) a [SPORTS_SCIENCE.md](SPORTS_SCIENCE.md) (kap. 2.5 a 9.1). Kód semaforu: `Packages/AppCore/Sources/AppCore/Readiness.swift` a `ReadinessEvaluation.swift`.

**Jak číst tento dokument**

- **Jistota** je *vysoká*, *střední* nebo *nízká*.
- **Ověřeno** znamená, že to stojí ve zdroji, který jsem otevřel. U každého zdroje je uvedeno, co jsem četl: [abstrakt], [plný text], [stránka] (stránka výrobce) nebo [úryvek] (jen úryvek z vyhledávání, stránku se nepodařilo otevřít).
- **Odvozeno** je náš návrh nebo závěr, který ve zdrojích není. Všechna čísla vzorce v kapitole 2 (85, 15, 30, váhy, minima) jsou odvozená, žádné nepochází ze studie.
- Značky [K1]–[K33] odkazují na seznam na konci. U zdrojů, které už má READINESS.md, je uvedeno i jeho číslo.
- Nic z toho není predikce zranění, diagnóza ani lékařská rada.

---

## Shrnutí pro rychlé čtení

1. **Jde to, ale poctivě jen jako semafor plus jemné doladění.** Žádná studie neověřila složené skóre připravenosti ani váhy jeho částí. Výrobci (Oura, WHOOP, Garmin, Polar, Google, Apple) své vzorce nezveřejňují [K25–K31]. *Jistota: vysoká.*
2. **Nejlépe podložená část je ranní dotazník.** Subjektivní ukazatele reagují na zátěž citlivěji než tep a HRV [K1]. Ve fotbale to platí i ve dnech po zápase [K2, K3]. *Jistota: vysoká.*
3. **Pokusy s HRV rozhodovaly pravidlem „a zároveň“, ne průměrem.** Těžký trénink jen tehdy, když jsou HRV (a pocit) v normálu [K14–K17]. Polar dává červenou, když je nervová soustava hodně pod normálem, „bez ohledu na spánek“ [K29]. Dobrý spánek tedy nemá vyrovnat špatnou HRV. Obyčejný vážený průměr přesně tohle dělá. *Jistota: střední.*
4. **Doporučený vzorec:** `skóre = 85 + 15 × Ā − 30 × (počet ukazatelů mimo normál, nejvýš 2)`. Ā je vážený průměr toho, kde je každý ukazatel ve svém pásmu (−1 hranice, 0 tvůj normál, +1 horní okraj). 85 = tvůj běžný den. *Odvozeno.*
5. **Sedí na semafor bez výjimky:** zelená 70–100, oranžová 40–65, červená 10–30. Zelený den nikdy není pod oranžovým. Prahy jsou přesně ty dnešní. *Odvozeno, ověřeno simulací.*
6. **Podíly se dají vypsat a přesně se sečtou:** „Dnes 94: dotazník +5, spánek +4, HRV +2, klidový tep −2.“ Ukazatel mimo normál ubere navíc 30 bodů. *Odvozeno.*
7. **Denní šum čísla je odhadem asi ±5 bodů.** Proto celá čísla, ale žádné věty o změně pod 10 bodů. *Jistota: nízká, ověřit na datech (kap. 4).*
8. **Číslo nesmí tvrdit**, že je validované, že jde o procenta zotavení, ani nic o zranění nebo nemoci. Nesmí se sdílet ani srovnávat s jinými hráči.
9. **Rozhodnutí pro Martina** jsou v kapitole 5. Hlavní: zrušit dřívější rozhodnutí „žádné složené skóre“, váhy, jak počítat den po zápase a jak se odlišit od Apple Readiness (0–10).

---

## 1. Co říká literatura

### 1.1 Pocit hráče vs. tep a HRV

- Přehled 56 studií: subjektivní ukazatele reagovaly na akutní i chronickou zátěž citlivěji a konzistentněji než objektivní. Subjektivní a objektivní ukazatele spolu většinou nekorelovaly [K1]. **Ověřeno.** *Jistota: vysoká.*
- Premier League: únava, kvalita spánku a bolest svalů byly den po zápase o 35–40 % horší než den před ním. Tepové ukazatele se během týdne neměnily [K2]. **Ověřeno.**
- Profesionální fotbal, 9 hráčů, 4 dny po zápase: Hooperův index (dotazník) měl menší šum vůči nejmenší smysluplné změně než HRV (TE/SWC 3,1 vs. 4,4) a silnější signál vůči šumu (5,5 vs. 1,5). Změny indexu a HRV spolu korelovaly jen středně (r = −0,41) [K3]. **Ověřeno.** *Jistota: střední (malý vzorek, profesionálové).*
- Wellness z-skóre −1 znamenalo v elitním fotbale o 3,5–8,9 % menší výkon v tréninku [K6], v australském fotbale o 4,9–8,6 % menší zátěž [K7]. **Ověřeno.**
- *Odvozeno:* dotazník si zaslouží v čísle aspoň stejnou váhu jako tep a HRV dohromady. Části spolu málo korelují, takže každá nese vlastní informaci.

### 1.2 Hooperův index: dotazník už sám je součet

- Hooper a spol. (plavci, 1995): denní hodnocení pohody vysvětlilo 76 % rozptylu skóre „staleness“ (přetrénování) [K4]. **Ověřeno.**
- Hooperův index = součet 4 položek (kvalita spánku, stres, únava, bolest svalů) na škále 1–7, kde 7 je nejhorší. Položky mají stejnou váhu [K3, K5]. **Ověřeno** (popis metody v [K3]).
- Australský fotbal: součet 9 položek pohody reagoval na plán týdne i na týdny bez zápasu [K32]. **Ověřeno.**
- Náš dotazník (5 položek 1–5, součet 5–25) stojí na stejném principu: jednotkové váhy. *Odvozeno:* jedno číslo z více částí je ve sportovní praxi běžné. Nové je jen spojení pocitu, spánku a srdce do jednoho čísla.

### 1.3 Osobní normál, z-skóre a nejmenší smysluplná změna

- Změnu jednoho sportovce má smysl hodnotit jen vůči šumu (typická chyba) a nejmenší smysluplné změně (SWC). U většiny testů je šum větší než SWC [K8]. **Ověřeno.**
- Monitorovací systémy v týmových sportech mají stát na individuálních referenčních hodnotách, standardizovaných skóre a jednoduchém zobrazení [K10, K12]. Semafory se v praxi používají bez jednotného postupu [K11]. **Ověřeno** (abstrakty; podrobnosti metod jsem nečetl).
- **Součet z-skóre není z-skóre.** Rozptyl součtu M standardizovaných veličin je M + M(M − 1)·r̄, kde r̄ je jejich průměrná korelace [K13, pozn. 6]. Čtyři nekorelované ukazatele dají součet se SD 2, ne 1. **Ověřeno.** *Odvozeno:* surový součet z-skóre nemá pevná pásma a jeden extrémní den jednoho ukazatele táhne celé číslo. Proto níže každý ukazatel nejdřív ořežu na jeho pásmo.
- **Percentily z vlastních dat:** při 14–28 hodnotách skáčou po 4–7 bodech, v krajích jsou nestabilní a zahazují velikost odchylky. Ze stejného důvodu jsme je nepoužili v komunitním skóre ([COMMUNITY.md](../COMMUNITY.md)). Hlavně by nesouhlasily s dnešními prahy, které jsou v SD nebo MAD s pevnou podlahou. *Odvozeno.*

### 1.4 Trénink řízený HRV

- **Pravidla v pokusech** (READINESS.md [3][4][27][34]):
  - Kiviniemi 2007: těžký trénink, když HRV stoupla nebo se nezměnila. Lehký, když klesla pod průměr − SD nebo klesala 2 dny [K14].
  - Vesterinen 2016: střední a vysoká intenzita jen s HRV uvnitř osobního pásma SWC, jinak nízká [K15]. Pásmo je oboustranné.
  - Javaloyes 2019: osobní pásmo ze 4 týdnů [K16].
  - Alfonso 2025: vysoká intenzita jen „when both vmHRV and WB scores were within or higher than their baseline“ [K17].
  - **Ověřeno.**
- **Přínos je malý.** Výkon g = 0,079, VO2peak g = 0,171, obojí nesignifikantní, ale méně lidí bez odezvy na trénink [K19]. Podobně [K18]. *Jistota: vysoká, že přínos je nanejvýš malý.*
- **Vysoká HRV není jednoznačně dobrá.** U funkčně přetížených vytrvalců parasympatická HRV stoupala [K20]. Polar v Recovery Pro bere HRV nad i pod normálem jako neúplné zotavení [K29]. **Ověřeno** ([K20] jen úryvek).
- *Odvozeno pro vzorec:* (a) ukazatel mimo normál nesmí vyrovnat jiný dobrý ukazatel; (b) HRV nad pásmem nemá přidávat další body.

### 1.5 Klidový tep a spánek

- Denní klidový tep jednoho člověka kolísá se SD asi 3 tepy/min [K21]. Trénink ho posune asi o 1 %, alkohol a nemoc asi o 6 % [K22]. **Ověřeno.** *Odvozeno:* tep spíš ukáže „děje se něco mimo trénink“ než únavu z tréninku.
- Spánek ≤ 6 h za 24 h snižuje výkon v průměru o 7,6 % [K23]. Hranice 7 h platí pro dlouhodobý spánek, ne pro jednu noc [K24]. **Ověřeno.**

### 1.6 Jak to dělají výrobci (jen co sami zveřejnili)

| Skóre | Škála a pásma | Vstupy | Váhy zveřejněné? | Části pro uživatele |
|---|---|---|---|---|
| Oura Readiness [K26] | 0–100. 85–100 optimal, 70–84 good, 60–69 fair, 0–59 pay attention (Oura podpora, 12/2026). „100s are designed to be rare.“ | Podle Oura podpory 12/2026 tři skupiny: Recovery (HRV balance, klidový tep, čas ve stavu zotavení), Sleep (regenerace, délka, souvislost), Body balance (teplota, dech, noční dýchání). Předchozí den aktivity, bilance aktivity a bilance spánku už přispěvateli nejsou (dřívější popis výše v [K26] je zastaralý). | Ne. Jen „the sum of these daily Readiness Contributors make up your Readiness Score“. | Přispěvatelé zvlášť |
| WHOOP Recovery [K27] | 0–100 %. Zelená 67–99, žlutá 34–66, červená 1–33 ([úryvek]). | HRV, klidový tep, dech, spánek; u WHOOP 4.0 i SpO2 a teplota kůže | Ne | Nečetl jsem |
| Garmin Training Readiness [K28] | 1–100. Prime 95–100, High 75–94, Moderate 50–74, Low 25–49, Poor 1–24 | Spánkové skóre, doba zotavení, stav HRV, akutní zátěž, spánek 3 nocí, stres 3 dnů | Ne | Manuál to neuvádí |
| Polar Nightly Recharge [K29] | 6 stavů. ANS charge −10 až +10, normál −2 až +2 (průměr a násobky SD za 28 dní). Sleep charge = spánkové skóre vs. průměr 28 dní ± asi 3. | Tep, HRV (RMSSD) a dech v prvních 4 h spánku; spánkové skóre | Jen pořadí: nejvíc tep, nejméně dech; nervová soustava víc než spánek | Obě části zvlášť. Nervová soustava hodně pod normálem = červená bez ohledu na spánek. |
| Google / Fitbit [K30] | 1–100. High ≥ 65, moderate 30–64, low ≤ 29 | Spánek, HRV, klidový tep (aktivitu odstranili) | Ne | Po klepnutí „co skóre ovlivnilo“ |
| Apple Readiness [K31] | 0–10. Go for it 8–10, Ready 5–7, Pace Yourself 2–4, Recover 0–1. Jen Apple Watch Series 12 a Ultra 4. | Aktivita a Training Load, denní a noční vitální funkce, spánkové skóre | Ne | Aplikace Připravenost má části Aktivita, Vitální funkce a Spánek se stavy Typical, Favorable, Slightly off a Notably off; vyšší HRV může skóre zvednout (Apple Support 128112 a Apple Watch User Guide watchOS 27, 12/2026) |

- Přehled 14 skóre od 10 výrobců: nejčastější vstupy HRV (86 %), klidový tep (79 %), aktivita (71 %) a délka spánku (71 %). Velké rozdíly v časových oknech a vážení. „None of the manufacturers disclosed their exact algorithmic formulas, and few provided empirical validation“ [K25]. **Ověřeno.** *Jistota: vysoká.*
- Polar sám píše, že pro zotavení neexistuje zlatý standard, a proto je těžké Nightly Recharge vědecky validovat. Kdo začne měřit ve stresovém období, má „normál“, který je ve skutečnosti nenormální [K29]. **Ověřeno.**
- *Odvozeno:* žádné z těchto skóre nemá denní dotazník (Polar jen v Recovery Pro s ortostatickým testem [K29]). Náš dotazník je výhoda.
- *Odvozeno:* hráč se Series 12 nebo Ultra 4 uvidí Apple Readiness (0–10) vedle našeho čísla. Musíme se odlišit názvem i škálou (rozhodnutí 10).

### 1.7 Známé slabiny jednoho čísla

1. **Falešná přesnost.** Číslo 83 vypadá přesněji, než jsou data. Šum bývá větší než nejmenší smysluplná změna [K8]. HRV kolísá ze dne na den o 10–20 % [K9].
2. **Schová, která část je mimo.** Průměr 75 může znamenat „všechno trochu pod normálem“ i „jedna věc hodně špatně“. Proto výrobci ukazují přispěvatele [K26, K30].
3. **Vyrovnávání.** Vážený průměr nechá dobrý spánek vyrovnat špatnou HRV. Pokusy s HRV i Polar rozhodují opačně [K17, K29].
4. **Váhy bez výsledku.** Bez měřeného výsledku (výkon, zranění) se váhy nedají naučit. Rovné váhy na standardizovaných proměnných jsou robustní. Regresní váhy je v nových datech porazí až při 15–20 pozorováních na jeden prediktor [K13]. Rovné vážení nestandardizovaných veličin podle Dawese nedává smysl [K13]. **Ověřeno.**
5. **Korelované části se počítají dvakrát.** Tep a HRV z téhož ranního měření pásem reagují na alkohol a nemoc společně [K22]. Kvalitu spánku má dotazník a délku spánku hodinky.
6. **Normál se posouvá.** Dlouhodobý stres se stane „normálem“ a číslo ho přestane vidět [K29].
7. **Nesrovnatelnost.** Číslo vůči vlastnímu normálu nejde srovnat s jiným hráčem ani s Oura, WHOOP nebo Apple.

---

## 2. Návrh vzorce

### 2.1 Zásady

- Stejné prahy jako semafor. Číslo nesmí říct nic jiného než semafor.
- Každý ukazatel se měří vůči pásmu, které hráč už vidí v grafu Regenerace. Žádný nový „normál“.
- Ukazatel mimo normál nejde vyrovnat ostatními.
- Váhy jsou rovné, ne naučené.
- Zobrazené podíly se sečtou přesně na zobrazené číslo.
- Číslo nic nerozhoduje. Rada na den, plán týdne a úprava tréninku dál čtou jen semafor.

### 2.2 Krok 1: kde je ukazatel ve svém pásmu (poloha t)

Pro každý ukazatel spočítáme polohu **t**: 0 = tvůj normál, −1 = hranice, pod kterou je ukazatel mimo normál, +1 = horní okraj pásma. Vyšší je vždy lepší. Pásmo je přesně to z grafu Regenerace (IMPLEMENTED_READINESS.md 4).

| Ukazatel | Hodnota | Normál (t = 0) | Jedna jednotka t | Hranice (t = −1) | Pravidla, která t nevidí |
|---|---|---|---|---|---|
| Dotazník | dnešní součet (5–25) | průměr 28 dní bez MD+1, MD+2 a nemoci | max(SD, 2 body) | průměr − max(SD, 2) | jedna položka ≤ 2 a o 2 pod svým mediánem |
| Spánek | dnešní noc | medián 28 nocí; do 14 nocí 7 h | pod normálem vzdálenost normálu od hranice (nejméně 20 min); nad normálem 1 h | max(6 h, min(7 h, medián − 1 h)); do 14 nocí 6 h | spánkový dluh 3 nocí ≥ 3 h |
| Klidový tep | průměr 7 dní | medián dnů −37 až −8 | max(1,4826 × MAD, 3 tepy/min) | medián + jednotka (vyšší tep je horší, znaménko se otočí) | akutní vzestup 2 ze 3 dnů |
| HRV | průměr lnRMSSD 7 dní | průměr dnů −60 až −8 | max(0,5 SD, 0,03) | průměr − jednotka | dnes i včera pod průměr − max(SD, 0,06) |

Z polohy t se spočítá **a**:

- **a = t oříznuté na rozsah −1 až +1.** Nad horním okrajem pásma se nic nepřidává: vysoká HRV ani nízký tep nejsou prokazatelně lepší (kap. 1.4). Pod hranicí se už nic dalšího neubírá, to dělá krok 3.
- **Ukazatel mimo normál** (jakýmkoli pravidlem) má vždy a = −1. Tak sedí i pravidla, která t nevidí: jedna položka dotazníku, spánkový dluh, akutní tep, prudký pokles HRV.
- Ukazatel v normálu má podle t vždy a ≥ −1. Ořez to jen pojistí.

*Odvozeno.* Jistota, že to věrně kopíruje semafor: vysoká (stejné funkce a stejná pásma). Jistota, že lineární poloha v pásmu je „správná“ míra: nízká. Je to nejjednodušší volba, která se dá vysvětlit.

### 2.3 Krok 2: váhy

**Doporučení: tři oblasti se stejnou váhou. Dotazník 1/3, spánek 1/3, srdce 1/3.** Srdce si dělí klidový tep a HRV (1/6 a 1/6). Kdo neměří HRV pásem, má klidový tep 1/3.

Proč:

- Bez výsledku, na kterém by se váhy učily, jsou rovné váhy nejrobustnější volba [K13].
- Tep a HRV z ranního měření pásem reagují na stejné věci [K22]. Dvě plné váhy by srdci daly polovinu čísla.
- Dotazník je nejcitlivější ukazatel [K1–K3]. Takhle má dvojnásobek váhy HRV, ale ne víc než celé srdce.

Alternativy (rozhodnutí 3): rovná váha na ukazatel (1/4 každý, jako počítá semafor), nebo dotazník 0,4 a ostatní po 0,2 (víc podle [K1, K3]). Rozdíl v čísle je malý, protože jemná část má rozsah jen ±15 bodů.

Ukazatel bez výsledku se vynechá a váhy se přepočtou na ukazatele, které výsledek mají. Nic se nedopočítává.

### 2.4 Krok 3: skóre

- Ā = Σ wᵢ·aᵢ / Σ wᵢ (jen ukazatele s výsledkem).
- n = počet ukazatelů mimo normál.
- **skóre = 85 + 15 × Ā − 30 × min(n, 2)**, zaokrouhlené na celé číslo.

| Semafor | Kdy | Rozsah čísla |
|---|---|---|
| zelená | n = 0 | 70–100 |
| oranžová | n = 1 | 40–65 |
| červená | n ≥ 2 | 10–30 |

Proč právě tato čísla (vše *odvozeno*):

- **85** = všechny ukazatele přesně v normálu. **100** jen když je všechno na horním okraji pásma, tedy výjimečně (Oura to má stejně [K26]).
- **Pásma se nepřekrývají ani při nejhorší kombinaci vah.** Zelená nejníž: všechno těsně nad hranicí = 70. Oranžová nejvýš: lehký ukazatel (váha 1/6) mimo normál, vše ostatní na horním okraji = 65. Červená nejvýš: dva lehké ukazatele mimo normál = 30. Oranžová nejníž = 40. S rozsahem 0–100 a třemi pásmy je ±15 skoro nejširší jemná část, která jde. Simulace 200 000 náhodných dnů (všechny kombinace stavů a chybějících ukazatelů; skript mimo repozitář) nenašla žádné překrytí. S alternativními vahami z 2.3 jsou oranžová a červená pásma o pár bodů užší, ale také se nepřekrývají.
- Hodnoty 66–69 a 31–39 nikdy nenastanou. Zaokrouhlení proto nemůže změnit barvu.
- 70 a 40 jsou podobné hranicím Oura (pod 70 „pay attention“) a WHOOP (67 a 34). Je to jen pomůcka k zapamatování, ne důkaz.

**Cena:** když ukazatel přejde hranici, číslo skočí o 30 dolů (příklad G: 83 → 53). Je to stejný okamžik, kdy semafor zežloutne. Skok je nevyhnutelný: zelená musí být nad oranžovou a semafor se mění skokem. Menší skok jde jen jinou konstrukcí (varianta B v 2.11) a za cenu horšího vysvětlení podílů.

### 2.5 Chybějící data a předběžné číslo

- Ukazatel bez výsledku (učí se, chybí noc, málo měření HRV) se vynechá. Věta „podle 3 ze 4 ukazatelů“ zůstává.
- **Číslo jen s aspoň 2 ukazateli s výsledkem.** S jedním by číslo jen přepisovalo jeden ukazatel. Semafor se dál ukáže i s jedním, jako dnes. *Odvozeno.*
- **Bez dnešního dotazníku je číslo předběžné**, stejně jako semafor. Dotazník ho ještě může výrazně posunout, při dotazníku mimo normál o desítky bodů. Říct to větou, ne rozpětím.
- Nový hráč: první dny má výsledek jen spánek, takže bez čísla. Číslo naskočí s dotazníkem (10 vyplnění za aspoň 14 dní). *Odvozeno z dnešních minim.*

### 2.6 Nemoc

**Doporučení: v den, kdy hráč zaškrtne „Není mi dobře“, číslo neukazovat.** Jen „Odpočívej“ a ikona postele, jak to dnes dělá widget. Semafor je v ten den přebitý pravidlem, ne ukazateli, a číslo by vypadalo jako měření. Alternativa: strop 25 (uvnitř červeného pásma). Rozhodnutí 6.

### 2.7 Den po zápase („podle očekávání“)

Semafor bere dotazník den po zápase jako v normálu, pokud je v hráčově obvyklém poklesu po zápase. **Doporučení: bez trestu 30 bodů, ale jemná část počítá s normálním dnem.** Dotazník pak má a = −1, tedy −5 bodů při váze 1/3. Číslo ukáže, že hráč je méně svěží (příklad D: 79), a semafor zůstane zelený. Stejně se počítá spánek po večerním zápase. Alternativa: počítat vůči pásmu po zápase, pak by vyšlo 85. Rozhodnutí 4. *Odvozeno.*

### 2.8 Zaokrouhlení a podíly

- Skóre je celé číslo (zaokrouhlení od poloviny nahoru).
- Podíl ukazatele = 15 × w × a. Ukazatel mimo normál má navíc −30 × min(n, 2) / n.
- Podíly se zaokrouhlí na celá čísla metodou největšího zbytku, aby jejich součet byl přesně skóre − 85. Věta nikdy neukáže čísla, která se nesečtou (stejná zásada jako „Numbers in sentences“ v IMPLEMENTED_READINESS.md 6a).

### 2.9 Nejistota

- **Odhad denního šumu: SD asi 5 bodů** u zelených dnů. Předpoklady: ukazatele jsou nezávislé [K1]; SD polohy t je u dotazníku 1, u spánku 0,8, u HRV 0,75 (7denní průměr) a u tepu 0,4 (7denní průměr). Spočítáno simulací. *Odvozeno, jistota nízká.* Dva dny po sobě se tak mohou lišit o 7 bodů bez skutečného důvodu. Věta o změně od 10 bodů může náhodou vyjít zhruba v 1 z 6 dnů (horní mez, protože 7denní průměry jsou autokorelované; můj odhad, ověřit měřením v 4.2). *Jistota: nízká.*
- Proto celá čísla, ale věty o změně („o 15 víc než včera“) až od 10 bodů nebo při změně barvy. *Odvozeno.*
- Vždy ukázat, z kolika ukazatelů číslo je, a „předběžné“ bez dotazníku.
- Poznámka „HRV tento týden jen 3 měření“ zůstává u HRV.

### 2.10 Příklady

Spočítané skriptem podle 2.2–2.8. Váhy 1/3, 1/3, 1/6, 1/6.

| Den | Dotazník | Spánek | Klidový tep | HRV | Skóre | Podíly |
|---|---|---|---|---|---|---|
| A. Martinův příklad | 21, normál 18, jednotka 2,2 → t +1,36 | 8 h 20, normál 7 h 30 → +0,83 | 54,5, normál 52, jednotka 3 → −0,83 | +0,6 | **94** zelená | dotazník +5, spánek +4, HRV +2, tep −2 |
| B. Běžný den | 18 → 0 | 7 h 15 → −0,25 | 53 → −0,33 | −0,2 | **82** zelená | dotazník 0, spánek −1, tep −1, HRV −1 |
| C. HRV mimo normál | 19 → +0,45 | 7 h 20 → −0,17 | 52 → 0 | −1,4 (mimo) | **54** oranžová | HRV −32, dotazník +2, spánek −1, tep 0 |
| D. Den po zápase | 14, po zápase obvykle 13–17: podle očekávání | 7 h 40 → +0,17 | 53 → −0,33 | −0,5 | **79** zelená | dotazník −5, spánek +1, tep −1, HRV −1 |
| E. Dva mimo normál | 17, ale bolest svalů 2/5 (mimo) | 5 h 50, krátká noc (mimo) | −0,5 | −0,6 | **12** červená | dotazník −35, spánek −35, HRV −2, tep −1 |
| F. Bez dotazníku a bez pásu | — | 8 h 0 → +0,5 | 51,4 → +0,2 | — | **90** předběžně | spánek +4, tep +1 (váhy 1/2) |
| G. Skok na hranici | normál | normál | normál | −0,99 v normálu / −1,01 mimo | **83 → 53** | HRV −2 → −32 |

Martinův příklad z #284 („dobře ses vyspal, dobrý dotazník, tep vyšší, HRV dobrá“) tedy vychází 94, ne 80. Slova sedí, číslo je vyšší, protože běžný den je 85. Kolem 80 by vyšel den, kdy jsou ukazatele v normálu, jen trochu pod jeho středem (příklad B).

### 2.11 Zavržené varianty

- **C. Vážený průměr dílčích skóre 0–100** (jak to nejspíš dělá většina výrobců). Protipříklad: HRV hluboko pod hranicí (0 bodů) a vše ostatní na maximu (100) dá 83, ale semafor je oranžový. Den, kdy jsou všechny čtyři ukazatele těsně nad hranicí (52), dá 52 a semafor je zelený. Zelený den by byl pod oranžovým. Navíc to vyrovnává (1.7 bod 3).
- **Součet z-skóre nebo percentily bez ořezu.** Pásma závisí na korelaci ukazatelů (1.3), extrémní den jednoho ukazatele táhne celé číslo a nesedí to na dnešní prahy.
- **B. Číslo vede nejslabší ukazatel** (např. zelená = 70 + 30 × poloha nejslabšího). Skok na hranici je malý, ale ostatní ukazatele číslo skoro nemění. Podíly typu „spánek +4“ by nešly poctivě ukázat. Pro #284 nevhodné.
- **Třetiny jako WHOOP bez vazby na semafor.** Číslo by mělo vlastní prahy a se semaforem by se rozcházelo. Dvě různé pravdy na jedné obrazovce.

### 2.12 Slabiny doporučeného návrhu

- Číslo je ze dvou třetin semafor. Jemná část (±15) je jen o málo větší než šum (±5).
- Skok o 30 na hranici. Ukazatel kolísající kolem hranice rozhoupe číslo (stejně jako dnes rozhoupe semafor).
- V zelené se ukazatele vyrovnávají: dobrý spánek schová HRV těsně nad hranicí. Přes hranici to nejde.
- Kvalita spánku je v dotazníku i ve spánku (malé dvojí započtení).
- Pomalý posun normálu (dlouhodobý stres) číslo nevidí [K29].
- 85 jako „běžný den“ je dohoda, ne měření.

---

## 3. Jak to vysvětlit

### 3.1 Podíly

- Výchozí bod je vždy „tvůj běžný den = 85“. Podíl říká, kolik bodů ukazatel dnes přidal nebo ubral.
- Pořadí: nejdřív ukazatele mimo normál, pak podle velikosti podílu.
- U ukazatele mimo normál podíl i důvod: „HRV −32: průměr za 7 dní pod tvým normálem“. Důvod je dnešní text ukazatele (`detail`).
- Ukazatel bez výsledku: „—“ a důvod (učí se, chybí). Bez bodů.
- Věta jmenuje jen ukazatele s podílem aspoň 2 body. Menší podíly jsou „v normálu“. *Odvozeno* (pod šumem).

### 3.2 Věty (česky; implementace potřebuje všech 6 jazyků)

- Zelená nad normálem: „Dnes 94, nad tvým běžným dnem (85). Nejvíc pomáhá dotazník (+5) a spánek (+4). Klidový tep je trochu výš (−2).“
- Zelená běžná: „Dnes 82, blízko tvého běžného dne. Všechny ukazatele jsou v normálu.“
- Den po zápase: „Dnes 79. Dotazník je nižší, ale den po zápase je to u tebe obvyklé (−5).“
- Oranžová: „Dnes 54. HRV je pod tvým normálem (−32), proto pod 70. Ostatní je v normálu.“
- Červená se společnou příčinou: „Dnes 12. Dotazník a spánek jsou mimo normál, nejspíš ze stejného důvodu: krátká noc.“ (dnešní `sharedCause`)
- Předběžné: „Zatím 90, předběžně. Chybí ranní dotazník a ten číslo ještě může výrazně změnit.“
- Učení: „Číslo ukážu, až budou mít výsledek aspoň 2 ukazatele (teď 1 ze 4).“
- Nemoc: „Není ti dobře: dnes bez čísla. Odpočívej.“
- Změna (jen od 10 bodů): „O 15 víc než včera, hlavně díky spánku.“

### 3.3 Co číslo nesmí tvrdit

- Že je validované nebo „vědecky ověřené“ [K25; SPORTS_SCIENCE.md 9.1].
- Že jde o procenta zotavení nebo připravenosti. Žádné „%“. 85 neznamená „připraven z 85 %“.
- Nic o riziku zranění, nemoci, přetrénování ani o diagnóze.
- Že předpovídá výkon v zápase.
- Že jde srovnat s jinými hráči nebo s Oura, WHOOP, Garmin či Apple. Nesdílet do Komunity ani na kartu hráče. Data zůstávají v zařízení.
- Že 100 je cíl. 100 je výjimečný den, 85 běžný.
- Že rozhoduje za hráče. Zůstává „Návrh, ne pravidlo: své tělo znáš nejlíp.“

### 3.4 Obrazovky

- **Dnes, karta Připravenost:** velké číslo v kruhu barvy semaforu místo dnešního odznaku, pod ním „běžný den 85“. Řádek podílů jako vodorovné pruhy doleva a doprava od nuly, s čísly. Věta z 3.2. Pod tím dnešní řádky ukazatelů beze změny. Info tlačítko: vzorec slovy, šum, co číslo netvrdí.
- **Widget iPhone:** malý ukáže číslo, symbol semaforu (barva nesmí nést informaci sama) a radu na den. Střední navíc dva největší podíly. Zamykací obrazovka: kulatý `Gauge` 0–100 s číslem, obdélník a řádek „82 · Lehký trénink“.
- **Hodinky:** kulatá a rohová komplikace s číslem a barvou, Smart Stack jako obdélník. Nemoc: postel místo čísla. Předběžné číslo odlišit (např. tečkovaný kruh a k tomu slovo nebo symbol „předběžné“: tečkovaný kruh je jen grafický styl a nestačí).
- **`ReadinessSnapshot`:** přidat jen surové hodnoty (skóre, předběžné ano/ne, podíly jako id a body). Texty si widget skládá sám ve svém jazyce, jako dnes.
- **VoiceOver:** „Připravenost 82 ze 100, zelená, podle 4 ze 4 ukazatelů.“
- **Apple Readiness:** hráč se Series 12 nebo Ultra 4 má i Apple Readiness 0–10 [K31]. Návrh: vždy „ze 100“ nebo „/100“ a v názvu ne holé „Readiness“ (rozhodnutí 10).

Kde by se při implementaci měnil kód (jen orientačně): verdikty v `Readiness.swift` vrátí i polohu t; skóre a podíly v `ReadinessEvaluation.swift`; `ReadinessSnapshot`; `TodayViews.swift`; `ReadinessWidget.swift`; `MetricGuide`; texty v 6 jazycích; IMPLEMENTED_READINESS.md ve stejném commitu.

---

## 4. Plán ověření

### 4.1 Hned, testy bez dat

- **Pásma:** pro náhodné vstupy platí zelená ≥ 70 > 65 ≥ oranžová ≥ 40 > 30 ≥ červená.
- **Monotónnost:** lepší hodnota jednoho ukazatele číslo nikdy nesníží.
- **Podíly** se sečtou na zobrazené číslo a věty citují stejná čísla.
- **Jeden výpočet normálu:** číslo, semafor i graf volají stejné funkce.
- **Scénáře** A–G z 2.10.

### 4.2 S daty z aplikace (n-of-1, v zařízení)

Data neopustí zařízení. Vyhodnocení běží v aplikaci, pro začátek na Martinově telefonu. Spojit data víc hráčů jde jen po Martinově rozhodnutí.

1. **Šum (typická chyba).** Klidné dny: zelená, ne MD+1 ani MD+2, ne nemoc, ne 3+ drinky. TE = SD rozdílů dvou po sobě jdoucích dnů / √2 [K8]. Čekám asi 5 bodů. Nad 8 bodů je jemná část šum: zvážit kroky po 5 nebo jen barvu a podíly slovy. Potřeba asi 30 klidných dnů.
2. **Známé skupiny.** Číslo má být nižší ráno po zápase než den před ním [K2] a po 3+ drincích než bez alkoholu [K22]. Pozor, je to zčásti kruhové: dotazník se na únavu přímo ptá. Test přes `PatternTest` (n ≥ 8 na skupinu, SWC, 90% interval, potvrzení v obou polovinách dat).
3. **Souvislost s dnešním tréninkem.** Ranní číslo proti RPE téže session (očištěnému o typ a délku), hodnocení session a u zápasů rychlému běhu za minutu proti hráčovu normálu. Čekám slabou souvislost: u profesionálů znamenalo z = −1 o 3,5–8,9 % méně výkonu [K6]. Potřeba 30–40 sessionů. Co se testuje, určit předem a dál nehledat (READINESS.md 3.8, mnohonásobné srovnání).
4. **Přidá číslo něco k semaforu?** Totéž jako bod 3, ale jen uvnitř zelených dnů. Když jemná část nic nevysvětluje, stačí barva a podíly slovy.
5. **Váhy, jen orientačně.** 1/3-1/3-1/3 proti 1/4 a proti dotazníku 0,4 na výsledku z bodu 3. Čekám skoro stejné výsledky („plochý vrchol“ [K13]). Neladit váhy podle jednoho hráče.

### 4.3 Co se ověřit nedá

- Predikce zranění nebo nemoci. Ani ji nesmíme tvrdit.
- Že 85 znamená u dvou hráčů totéž.
- Optimální váhy: chybí výsledek i vzorek. Regrese potřebuje 15–20 pozorování na prediktor [K13] a výsledky jednoho hráče jsou zašuměné.
- Že dny nad 85 vedou k lepšímu výkonu.
- Dlouhodobý přínos řízení tréninku číslem. Na to je potřeba randomizovaná studie. I u HRV vyšel přínos malý [K18, K19].
- Přesnost čidel nad publikované hodnoty (např. klidový tep z Apple Watch MAE 3,7 tepu/min [K33]).

---

## 5. Otevřená rozhodnutí pro Martina

1. **Zavést číslo?** Dosud platí „no composite hidden score“ (IMPLEMENTED_READINESS.md, úvod) a SPORTS_SCIENCE.md 2.5 doporučuje ukazovat složky. Návrh je složené, ale ne skryté skóre. **Doporučuji ano, jen v této podobě:** podíly vždy vidět, prahy semaforu beze změny.
2. **Vzorec:** A (semafor + jemná část ±15, doporučeno), B (vede nejslabší ukazatel), C (vážený průměr, nedoporučuji, porušuje požadavek zelená > oranžová).
3. **Váhy:** dotazník 1/3, spánek 1/3, srdce 1/3 (doporučeno) / 1/4 každý ukazatel / dotazník 0,4 a ostatní 0,2.
4. **Den po zápase:** jemná část vůči normálnímu dni, tedy −5 (doporučeno) / vůči pásmu po zápase, tedy 0.
5. **HRV a tep lepší než normál:** přidávají až po horní okraj pásma (doporučeno; 100 je dosažitelné) / nepřidávají nic (hráč s pásem pak má strop 95).
6. **Nemoc:** bez čísla (doporučeno) / strop 25.
7. **Přesnost:** celá čísla (doporučeno, podíly se sečtou) / kroky po 5 / škála 0–10 jako Apple.
8. **Minimum:** 2 ukazatele s výsledkem (doporučeno) / 1.
9. **Kde:** karta Dnes, widgety i hodinky najednou, střední widget s podíly (doporučeno) / nejdřív jen karta Dnes na 4 týdny a pak zbytek podle šumu z 4.2.
10. **Název a odlišení od Apple Readiness 0–10:** např. „Připravenost na fotbal“ a vždy „ze 100“.
11. **Graf čísla za 28 dní** na obrazovce Regenerace (s čarami 70 a 40)? Nepovinné.
12. **Ověření z 4.2:** jen v zařízení (doporučeno) / dobrovolný export.

---

## 6. Jistota v kostce

| Tvrzení | Jistota |
|---|---|
| Žádné složené skóre připravenosti není validované; výrobci vzorce nezveřejňují | vysoká [K25–K31] |
| Dotazník je nejcitlivější část | vysoká [K1], ve fotbale střední [K2, K3] |
| Rozhodovat „a zároveň“, ne průměrem | střední (pokusy s HRV, Polar) [K14–K17, K29] |
| Rovné váhy jsou bez výsledku rozumná volba | střední až vysoká jako obecný princip [K13]; pro tuto úlohu neověřeno |
| Vzorec věrně kopíruje semafor (pásma, prahy) | vysoká (konstrukce + simulace), po implementaci ověřit testy 4.1 |
| Jemná část (±15) nese užitečnou informaci | nízká, ověřit 4.2 bod 1 a 4 |
| Šum asi ±5 bodů | nízká (odhad z předpokladů) |
| 85, 15, 30, váhy, minima | naše volba, ne výsledek studie |

---

## 7. Zdroje

Přístup: [abstrakt] = četl jsem abstrakt (Europe PMC, Semantic Scholar nebo vydavatel); [plný text]; [stránka] = stránka nebo dokument výrobce; [úryvek] = jen úryvek z vyhledávání; „READINESS.md [n]“ = ověřeno a popsáno tam.

- [K1] Saw AE, Main LC, Gastin PB. Monitoring the athlete training response: subjective self-reported measures trump commonly used objective measures: a systematic review. *Br J Sports Med* 2016;50(5):281–291. https://doi.org/10.1136/bjsports-2015-094758 [abstrakt; READINESS.md [20]]
- [K2] Thorpe RT, Strudwick AJ, Buchheit M, Atkinson G, Drust B, Gregson W. Tracking morning fatigue status across in-season training weeks in elite soccer players. *Int J Sports Physiol Perform* 2016;11(7):947–952. https://doi.org/10.1123/ijspp.2015-0490 [plný text; READINESS.md [11]]
- [K3] Rabbani A, Clemente FM, Kargarfard M, Chamari K. Match fatigue time-course assessment over four days: usefulness of the Hooper index and heart rate variability in professional soccer players. *Front Physiol* 2019;10:109. https://doi.org/10.3389/fphys.2019.00109 [plný text, Europe PMC PMC6390199]
- [K4] Hooper SL, Mackinnon LT, Howard A, Gordon RD, Bachmann AW. Markers for monitoring overtraining and recovery. *Med Sci Sports Exerc* 1995;27(1):106–112. PMID 7898325 [abstrakt]
- [K5] Hooper SL, Mackinnon LT. Monitoring overtraining in athletes. Recommendations. *Sports Med* 1995;20(5):321–327. https://doi.org/10.2165/00007256-199520050-00003 [jen citace; obsah podle K3]
- [K6] Malone S, Owen A, Newton M, et al. Wellbeing perception and the impact on external training output among elite soccer players. *J Sci Med Sport* 2018. https://doi.org/10.1016/j.jsams.2017.03.019 [abstrakt; READINESS.md [24]]
- [K7] Gallo TF, Cormack SJ, Gabbett TJ, Lorenzen CH. Pre-training perceived wellness impacts training output in Australian football players. *J Sports Sci* 2016;34(15). https://doi.org/10.1080/02640414.2015.1119295 [abstrakt; READINESS.md [25]]
- [K8] Hopkins WG. How to interpret changes in an athletic performance test. *Sportscience* 2004;8:1–7. https://www.sportsci.org/jour/04/wghtests.htm [plný text]
- [K9] Buchheit M. Monitoring training status with HR measures: do all roads lead to Rome? *Front Physiol* 2014;5:73. https://doi.org/10.3389/fphys.2014.00073 [plný text, první polovina; READINESS.md [1]]
- [K10] Thornton HR, Delaney JA, Duthie GM, Dascombe BJ. Developing athlete monitoring systems in team sports: data analysis and visualization. *Int J Sports Physiol Perform* 2019;14(6):698–705. https://doi.org/10.1123/ijspp.2018-0169 [abstrakt]
- [K11] Robertson S, Bartlett JD, Gastin PB. Red, amber, or green? Athlete monitoring in team sport: the need for decision-support systems. *Int J Sports Physiol Perform* 2017;12(Suppl 2):S273–S279. https://doi.org/10.1123/ijspp.2016-0541 [abstrakt]
- [K12] Heidari J, Beckmann J, Bertollo M, et al. Multidimensional monitoring of recovery status and implications for performance. *Int J Sports Physiol Perform* 2019;14(1):2–8. https://doi.org/10.1123/ijspp.2017-0669 [abstrakt]
- [K13] Dawes RM. The robust beauty of improper linear models in decision making. *Am Psychol* 1979;34(7):571–582. https://doi.org/10.1037/0003-066X.34.7.571 [plný text, https://web.stanford.edu/~knutson/nfc/dawes79.pdf]
- [K14] Kiviniemi AM, Hautala AJ, Kinnunen H, Tulppo MP. Endurance training guided individually by daily heart rate variability measurements. *Eur J Appl Physiol* 2007;101(6):743–751. https://doi.org/10.1007/s00421-007-0552-2 [abstrakt; READINESS.md [4]]
- [K15] Vesterinen V, Nummela A, Heikura I, et al. Individual endurance training prescription with heart rate variability. *Med Sci Sports Exerc* 2016;48(7):1347–1354. https://doi.org/10.1249/MSS.0000000000000910 [abstrakt; READINESS.md [3]]
- [K16] Javaloyes A, Sarabia JM, Lamberts RP, Moya-Ramon M. Training prescription guided by heart-rate variability in cycling. *Int J Sports Physiol Perform* 2019;14(1):23–32. https://doi.org/10.1123/ijspp.2018-0122 [abstrakt; READINESS.md [34]]
- [K17] Alfonso C, Clarke DC, Capdevila L. Individual training prescribed by heart rate variability, heart rate and well-being scores in experienced cyclists. *Sci Rep* 2025;15:34023. https://doi.org/10.1038/s41598-025-13540-z [plný text bez přílohy; READINESS.md [27]]
- [K18] Manresa-Rocamora A, Sarabia JM, Javaloyes A, Flatt AA, Moya-Ramón M. Heart rate variability-guided training for enhancing cardiac-vagal modulation, aerobic fitness, and endurance performance: a methodological systematic review with meta-analysis. *Int J Environ Res Public Health* 2021;18(19):10299. https://doi.org/10.3390/ijerph181910299 [abstrakt; READINESS.md [5]]
- [K19] Düking P, Zinner C, Trabelsi K, et al. Monitoring and adapting endurance training on the basis of heart rate variability monitored by wearable technologies: a systematic review with meta-analysis. *J Sci Med Sport* 2021;24(11):1180–1192. https://doi.org/10.1016/j.jsams.2021.04.012 [abstrakt; READINESS.md [6]]
- [K20] Le Meur Y, Pichon A, Schaal K, et al. Evidence of parasympathetic hyperactivity in functionally overreached athletes. *Med Sci Sports Exerc* 2013;45:2061–2071. https://doi.org/10.1249/MSS.0b013e3182980125 [úryvek; READINESS.md [13]]
- [K21] Quer G, Gouda P, Galarnyk M, Topol EJ, Steinhubl SR. Inter- and intraindividual variability in daily resting heart rate and its associations with age, sex, sleep, BMI, and time of year. *PLoS One* 2020;15(2):e0227709. https://doi.org/10.1371/journal.pone.0227709 [plný text; READINESS.md [16]]
- [K22] Altini M, Plews D. What is behind changes in resting heart rate and heart rate variability? A large-scale analysis of longitudinal measurements acquired in free-living. *Sensors* 2021;21(23):7932. https://doi.org/10.3390/s21237932 [plný text; READINESS.md [26]]
- [K23] Craven J, McCartney D, Desbrow B, et al. Effects of acute sleep loss on physical performance: a systematic and meta-analytical review. *Sports Med* 2022;52(11):2669–2690. https://doi.org/10.1007/s40279-022-01706-y [abstrakt; READINESS.md [19]]
- [K24] Walsh NP, Halson SL, Sargent C, et al. Sleep and the athlete: narrative review and 2021 expert consensus recommendations. *Br J Sports Med* 2021;55(7):356–368. https://doi.org/10.1136/bjsports-2020-102025 [abstrakt; READINESS.md [21]]
- [K25] Doherty C, Baldwin M, Lambe R, Burke D, Altini M. Readiness, recovery, and strain: an evaluation of composite health scores in consumer wearables. *Transl Exerc Biomed* 2025;2(2):128–144. https://doi.org/10.1515/teb-2025-0001 [abstrakt přes Semantic Scholar; plný text vydavatel zablokoval]. Poznámka: spoluautor Altini vyvíjí aplikaci HRV4Training.
- [K26] Oura. Your Oura Readiness Score & How To Measure It (blog, 7. 5. 2026, aktualizováno 1. 10. 2026). https://ouraring.com/blog/readiness-score/ ; Oura podpora, Readiness Score. https://support.ouraring.com/hc/en-us/articles/360025589793-Readiness-Score [stránka]
- [K27] WHOOP. Developer docs, Recovery. https://developer.whoop.com/docs/developing/user-data/recovery/ [stránka]. Barevná pásma: WHOOP The Locker, How Does WHOOP Recovery Work? https://www.whoop.com/us/en/thelocker/how-does-whoop-recovery-work-101/ a podpora WHOOP Recovery https://support.whoop.com/hc/en-us/articles/360019453454-WHOOP-Recovery [úryvek; obě stránky odmítly přístup]
- [K28] Garmin. fēnix 8 Series Owner's Manual, Training Readiness. https://www8.garmin.com/manuals/webhelp/GUID-EECCAC99-90D6-4AB1-9A3A-EC433D3365E2/EN-US/GUID-C21BE0C8-A08E-4DA1-B6C6-2E0E2DDDB372.html [stránka]
- [K29] Polar Research and Technology. Polar Nightly Recharge (white paper, 30. 9. 2019). https://www.polar.com/img/static/whitepapers/pdf/polar-nightly-recharge-white-paper.pdf [plný text]
- [K30] Google Health Help. Understanding your readiness score in the Google Health app. https://support.google.com/fitbit/answer/14236710 [stránka]
- [K31] Apple Support. Understand your readiness score on Apple Watch (128112, 6. 10. 2026). https://support.apple.com/en-us/128112 [stránka]
- [K32] Gastin PB, Meyer D, Robinson D. Perceptions of wellness to monitor adaptive responses to training and competition in elite Australian football. *J Strength Cond Res* 2013;27(9):2518–2526. https://doi.org/10.1519/JSC.0b013e31827fd600 [abstrakt]
- [K33] O'Grady B, Lambe R, Baldwin M, Acheson T, Doherty C. The validity of Apple Watch Series 9 and Ultra 2 for serial measurements of heart rate variability and resting heart rate. *Sensors* 2024;24(19):6220. https://doi.org/10.3390/s24196220 [abstrakt; READINESS.md [17]]

**Nepodařilo se ověřit:** plné texty K10–K12 a K25 (jen abstrakty), barevná pásma WHOOP na stránce WHOOP (jen úryvek), zda Garmin a Apple ukazují podíly jednotlivých částí, zda je Apple Readiness čitelné přes HealthKit.
