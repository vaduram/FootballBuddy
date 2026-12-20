# Football Buddy: posilovna pro fotbalistu (rešerše a návrh)

Datum: 30. 11. 2026. GitHub: #290 (rešerše), #291 (sety podle partie), #292 (výměna cviku), #293 (váhy), #294 (animace), #295 (počítání opakování), #296 (kamera, až později).

Rozsah: celé sety do posilovny podle partie a varianty (silová, dynamická, izometrická), katalog cviků s výměnou, doporučená váha a její úprava podle pocitu, počítání opakování na hodinkách, animace provedení. Není to kód. Je to podklad a návrh.

Co jsem v repu četl: `docs/research/algorithms/WORKOUTS.md` (pravidla, karty S1–S8, C1–C2, §5), `PLANNING.md` (MD pravidla, R5), `SPORTS_SCIENCE.md`, `SENSORS_AND_SAMPLING.md`, `docs/PAIN_LOG.md`, kód `Workouts.swift`, `WorkoutRules.swift`, `WorkoutProgression.swift`, `GuidedPlan.swift`, `GuidedRun.swift`, `WatchApp/MotionCollector.swift`, `SprintTechnique.swift`.

## Jak číst tento dokument

- **Úroveň důkazu** jako ve WORKOUTS.md: **A** metaanalýza nebo RCT, **B** kontrolovaná nebo observační studie, **C** přehled, konsenzus, praxe, **D** odvozeno mnou, výchozí hodnota aplikace.
- **Populace:** **[pro]** profesionálové, **[youth]** do 19 let, **[non-football]** jiný sport nebo běžná populace. Přenos na dospělé amatéry je pak odvozený.
- **Ověřeno** = otevřel jsem abstrakt nebo plný text v této relaci (co přesně, je u zdroje v §8). **Převzato** = číslo pochází z WORKOUTS.md nebo PLANNING.md a znovu jsem ho nekontroloval.
- **Jistota** u netriviálních tvrzení: *vysoká*, *střední*, *nízká*.
- Čísla bez zdroje jsou vždy označená jako **D**.

---

## 0. Shrnutí pro Martina

1. **Co má fotbalista v posilovně dělat.** Nejvíc dokladů má těžká síla dolních končetin s malým počtem opakování, skoky, Nordic (zadní stehno) a kodaňský cvik (třísla) [G1, G7, G8, G9, G20]. Horní polovina a střed těla jsou pro zdraví a pocit v soubojích. Přímý vliv na fotbalový výkon nemají doložený [G15, G16]. *Jistota: střední až vysoká.*
2. **Dávka.** V sezóně stačí jeden silový trénink nohou týdně, pokud zůstane vysoká zátěž (váha) [G2, G3]. Mimo sezónu a v pauze dva až tři. Amatérská RCT: 2 × 30 min týdně po 7 týdnů v sezóně zvedlo 1RM a výskok o 11–18 %, sprint ne [G20].
3. **Kdy vůči zápasu.** Těžké nohy a skoky nejdřív MD-3 a MD+3, po týmovém tréninku nebo s odstupem ≥ 3 h, lépe 6 h (rozhodnutí C14, prosinec 2026; text bez kontroly hodin). Horní polovina, paže a střed i MD-2. Na MD-1 nic. Nízký objem izometrie nohou na MD-2 je otevřená otázka pro tebe (§1.3).
4. **Katalog.** Navrhuji 97 cviků (§2.5). Každý má partii, pohybový vzor, vícekloubový/izolovaný, vybavení, varianty, obtížnost, zatěžované oblasti a to, zda ho hodinky spočítají. **Náhrada** se hledá nejdřív ve stejném vzoru (výpad → bulharský dřep, výstup na stupínek, dřep ve výpadu), pak na stejnou partii jiným vzorem.
5. **Váhy.** Bez testu maxima. První trénink začne lehce a po každé sérii řekneš *lehké / akorát / těžké*. Aplikace z toho odhadne maximum (Epley) a navrhne další sérii. Když váhu změníš (50 → 70 kg), aplikace ji vezme jako nový základ. Další trénink z toho vychází. Kroky zvyšování podle ACSM: o 2–10 %, když dvakrát po sobě zvládneš o 1–2 opakování víc [G22].
6. **Hodnocení „lehké/akorát/těžké“ je hrubé, ale funguje.** Odhad zbývajících opakování (RIR) se v průměru plete asi o 1 opakování, lidé spíš podceňují, kolik ještě zvládnou [G27]. Autoregulace podle RIR dává stejnou nebo o něco lepší sílu než pevná procenta [G26, G28, G29].
7. **Počítání opakování.** Literatura: ±1 opakování v 91–93 % sérií v laboratoři, u Soro se dvěma senzory (zápěstí i kotník), počítání jen ze zápěstí nebylo uvedeno [G40, G41]. S Apple Watch v reálné posilovně chyba (RMSE) asi 1,4–2,6 opakování na sérii u benche, dřepu a mrtvého tahu [G42]; pro samotné zápěstí tedy laťka ±1 v ≥ 90 % je optimistická. Spolehlivé budou tlaky, přítahy, bicepsy, švihy a skoky. Stroje na nohy a výdrže ne. Oprava počtu po sérii korunkou musí být samozřejmost.
8. **Animace.** Doporučuji **vlastní 2D postavičku z několika klíčových póz** kreslenou v SwiftUI Canvas (aplikace už kreslí kostru u techniky sprintu). Žádné licenční riziko, malá velikost, jde řídit tempem. Otevřené datasety mají problém: obrázky free-exercise-db nemají známý původ, wger a Everkinetic jsou CC BY-SA (sdílet stejně a zákaz DRM), ExerciseDB zdarma jen nekomerčně [G50–G55]. Placená alternativa: knihovna Lottie animací asi za 1 299 USD [G56].
9. **Bolest.** Seznam náhrad nikdy nefiltruje podle bolesti a nenabízí „cvik pro koleno“. Bolestivá oblast jen zablokuje set, jak to dělá dnešní `WorkoutRules` (§6.3). Jinak hrozí, že aplikace bude zdravotnický prostředek (PAIN_LOG.md).
10. **Pořadí práce:** (1) katalog 40 cviků, sestavení setu, výměna, zápis vah a hodnocení, návrh váhy; (2) totéž na hodinkách bez počítání; (3) animace; (4) počítání opakování; (5) rozšíření katalogu. Kamera (#296) až potom.

**Celková jistota:** vysoká u dávek síly a progrese (ACSM, metaanalýzy), střední u přenosu na amatéry a u počítání opakování na zápěstí, nízká u konkrétních čísel pro izometrii a pro kalibraci prvního tréninku (D).

---

## 1. Silový trénink pro fotbalisty

### 1.1 Co má smysl

| Oblast | Co říká evidence | Zdroj | Úroveň |
|---|---|---|---|
| Síla nohou, těžce a málo opakování | Polodřep 4 × 4RM 2× týdně 8 týdnů: 1RM +52 %, sprint na 10 m −0,06 s, výskok +3 cm. | Helgerud 2011 [G1] [pro] (převzato) | B |
| | Maximální dřep silně koreluje se sprintem a výskokem. | Wisløff 2004 [G5] [pro] (převzato) | B |
| | Vysoká intenzita je účinnější než střední „objemová“ (hypertrofická). Výbušná síla se nejlépe kombinuje s intenzivní vytrvalostí. | Silva 2015 [G4] (převzato) | C |
| Síla a výbušnost u amatérů v sezóně | 16 hráčů vyšší amatérské úrovně, 2 × 30 min týdně 7 týdnů (cviky na nohy + plyometrie nebo sprinty). 1RM polodřepu, výskok a reaktivita +11 až 18 % proti kontrole. Sprint, změna směru a vytrvalost bez rozdílu. | Faude 2013 [G20] | A (malá RCT) |
| Krátký sprint | Samotné sprintování na 0–20 m nepomohlo. Síla, plyometrie a jejich kombinace ano (SMD asi 0,4–0,9). | Nicholson 2021 [G6] (převzato) | A |
| Jednonohé cviky | Bulharský dřep a zadní dřep daly stejný zisk síly, sprintu i změny směru. | Speirs 2016 [G10] [youth, rugby] (převzato) | A (malá) |
| Plyometrie | U dospělých mužů zlepšila výskok, sprint na 20 m a vytrvalost. Asi 80 odrazů na trénink, 1–2× týdně. | van de Hoef 2020; Ramirez-Campillo 2022 [G9] (převzato) | A (nízká kvalita) + C |
| Zadní stehno (Nordic) | Amatérská RCT: 0,25 vs 0,8 zranění hamstringů na 1000 h. Přehodnocení jen čistých RCT: efekt nejistý (RR 0,59, CI 0,27–1,29). Nízký objem stačí na sílu. | van der Horst 2015; Impellizzeri 2021; Cuthbert 2020 [G7] (převzato) | A |
| Třísla (kodaňský cvik) | Poloprofesionálové: problémy s třísly za sezónu 13,5 % vs 21,3 %. | Harøy 2019 [G8] (převzato) | A |
| Síla obecně a zranění | Silový trénink RR 0,315; strečink bez efektu. | Lauersen 2014, 2018 [G11] (převzato) | A |
| Střed těla | Jen okrajový přínos pro výkon. | Reed 2012 [G15] (převzato) | A |
| Horní polovina | WHO doporučuje posilování pro všechny dospělé. Fotbalový přínos samotné horní poloviny doložený není. | Bull 2020 [G16] (převzato); WORKOUTS.md S8 | C / D |
| Izometrie | Unaví méně než dynamický trénink, dává sílu hlavně v trénovaném úhlu a pomohla běhu, skokům i kolu. Doporučená dávka viz §3.1. | Lum & Barbosa 2019 [G23] | C |
| | Delší sval (hlubší úhel) dává víc svalu a lepší přenos do pohybu. Balistický záměr (zatlačit co nejrychleji) zlepší rychlost náběhu síly. Šlachy potřebují ≥ 70 % maxima. | Oranchuk 2019 [G24] | A (syst. přehled, 26 studií) |

**Co z toho plyne (D, jistota střední):** jádro fotbalové posilovny jsou nohy: jeden těžký vícekloubový cvik (dřep nebo tah), jeden jednonohý, Nordic, kodaňský cvik, lýtka a skoky. Horní polovina, paže a střed jsou doplněk pro zdraví a pro to, co hráč chce. Martinův požadavek „nohy, střed, prsa…“ to splní: aplikace nabídne všechno, ale u nohou drží fotbalovou logiku.

### 1.2 Dávka v sezóně a mimo sezónu

| Období | Nohy (síla nebo dynamika) | Horní polovina | Střed | Zdroj |
|---|---|---|---|---|
| V sezóně, 2–3 týmové tréninky | 1× týdně, váha zůstává vysoká, stačí i 1–2 série na cvik | 1× | 1–2× jako doplněk | Rønnestad 2011 [G2] [pro]; Spiering 2021 [G3] (převzato); WORKOUTS.md §3.2 D |
| V sezóně, ≤ 1 týmový trénink nebo cíl „síla“ | 2× | 1–2× | 1–2× | stávající limity aplikace |
| Příprava (pre-season) | 2× | 1–2× | 1–2× | Helgerud 2011 [G1] [pro] (převzato) |
| Pauza, mimo sezónu | 2–3× (celé tělo) | 2× | 2× | ACSM: začátečník 2–3 dny týdně [G22] |

- Platí pro udržení. Amatér bez silového základu z přípravy nemá co udržovat: zlepšení v sezóně ukázaly programy 2× týdně [G48], proto pro něj blok budování 2× týdně, pak údržba 1× (odhad, *jistota střední*; limit 1× v aplikaci to zatím neumí).
- Údržba v sezóně: držet **váhu**, ubrat **série** [G3]. Jednou za dva týdny už síla a sprint klesly [G2] [pro].
- Začátečník podle ACSM: 1–3 série na cvik, 8–12 opakování [G22]. Pokročilý: 1–12 opakování, důraz na těžké 1–6 [G22].

### 1.3 Umístění vůči zápasu a týmovému tréninku

Dnešní pravidla (`WorkoutRules`, WORKOUTS.md §4.1) platí dál. Pro nové typy setů navrhuji:

| Typ setu | Třída v aplikaci | Nejdřív před zápasem | Nejdřív po zápasu | V den týmového tréninku | Podklad |
|---|---|---|---|---|---|
| Nohy silově (dřep, tah, jednonohé, Nordic build-up) | `hardNeuromuscular`, `lowerStrength` | MD-3 | MD+3 | po tréninku nebo ≥ 3 h odstup (lépe 6 h) | stávající pravidlo; Silva 2018 [G12]; Robineau 2016 [G14] (převzato) |
| Nohy dynamicky (skoky, švihy, výskoky se zátěží) | `hardNeuromuscular`, `plyometrics` | MD-3 | MD+3 | po tréninku, před silou | stávající S3 |
| Nohy izometricky, nízký objem (≤ 4 cviky, výdrže) | **rozhodnuto 4. 12. 2026 (G2):** `lowLeg` jako lehké nohy (B2) | MD-2 | MD+2 | ano | Lum & Barbosa: méně únavy [G23]; konkrétní hranice D |
| Horní polovina (prsa, záda, ramena) | `lowLeg`, `upperBody` | MD-2 | MD+1 (lehce) | ano | stávající S8 |
| Paže, izolované cviky | `lowLeg`, `upperBody` | MD-2 | MD+1 | ano | D |
| Střed těla | `lowLeg`, `core` | MD-2 (MD-1 jen v rámci mobility) | MD+1 | ano | stávající C1/C2 |
| Celé tělo s nohama | podle nohou: `hardNeuromuscular` | MD-3 | MD+3 | po tréninku nebo ≥ 3 h (lépe 6 h) | D |

### 1.4 Interference s během

- Silový a aerobní trénink spolu nebrzdí sval ani maximální sílu. **Výbušná síla** ale může růst méně, hlavně když jsou ve stejném tréninku [G21] (metaanalýza 43 studií). *Jistota: střední.*
- Běh brzdí silové zisky víc než kolo [G13] (převzato). Odstup ≥ 6 h stačí [G14] (převzato). Novější metaanalýza: odstup ≥ 3 h výbušnost neoslabil, ale nevýznamnost v podskupině není důkaz nulového efektu [G47]; ≥ 6 h zůstává opatrné pravidlo aplikace.
- Pro aplikaci: dynamický set nohou nedávat hned po intervalech. Do 24 h po nohách nabízet kolo místo běžeckých intervalů (už existuje jako poznámka `considerBike`). Důvod je šetření nohou, ne menší interference: metaanalýza 43 studií nenašla rozdíl mezi kolem a během [G47].

---

## 2. Katalog cviků

### 2.1 Struktura jednoho cviku

| Pole | Hodnoty | K čemu |
|---|---|---|
| `id` | anglický identifikátor (`rfeSplitSquat`) | kód, překlady v 6 jazycích |
| `family` | rodina variací (`squat`, `lunge`, `pushUp`…) | „variace“ téhož cviku |
| `pattern` | pohybový vzor (tabulka 2.2) | výměna, skládání setu |
| `parts` | partie: nohy, střed, prsa, záda, ramena, paže, celé tělo | volba „co dnes cvičím“ |
| `mechanics` | vícekloubový (K) / izolovaný (I) | volba K/I, pořadí v setu |
| `variants` | S silová, D dynamická, I izometrická | volba varianty |
| `equipment` | velká činka, trap bar, jednoručky, kettlebell, stroj, kladka, vlastní váha, guma, medicinbal, lavička, bedna, hrazda, bradla, saně | filtr podle místa |
| `difficulty` | 1 začátečník, 2 střední, 3 pokročilý | bezpečnost, pořadí návrhů |
| `regions` | `BodyRegion` (kotník, koleno, třísla, zadní stehno, lýtko, kyčel, kříž, jiné) | stávající brána bolesti |
| `unilateral` | ano/ne | počítání po stranách, hodinky |
| `load` | vnější zátěž / vlastní váha / čas | návrh váhy, nebo opakování, nebo času |
| `watch` | ano / možná / ne / čas | počítání opakování |
| `clip` | id animace | §5 |

**Variace** (Martinovo „variace“) řeším dvěma způsoby (D):
- jiný cvik ze stejné rodiny (dřep: zadní, přední, goblet; klik: o lavičku, z podlahy, nohy výš, švihový);
- modifikátor provedení u stejného cviku: pomalé spouštění 3 s, pauza dole, jednoruč, jiný úchop. Modifikátor nemění katalog, jen předpis.

### 2.2 Partie a pohybové vzory

| Vzor (`pattern`) | Česky | Partie | Příklady |
|---|---|---|---|
| `squat` | dřep (dominance kolene) | nohy | dřep, goblet, legpress |
| `kneeExtension` | propnutí kolene | nohy | předkopávání |
| `hinge` | předklon v kyčli (dominance kyčle) | nohy, záda | mrtvý tah, rumunský tah, hip thrust, švih |
| `singleLeg` | jedna noha, výpady | nohy | bulharský dřep, výpady, výstup |
| `kneeFlexion` | ohnutí kolene | nohy (zadní stehno) | Nordic, zakopávání |
| `adduction` / `abduction` | přitažení / odtažení nohy | nohy (třísla, boky) | kodaňský cvik, guma |
| `calf` | výpon | nohy (lýtka) | výpony |
| `jump` | odraz a dopad | nohy | výskoky, odrazy, poskoky |
| `horizontalPush` | tlak vpřed | prsa | bench, kliky |
| `verticalPush` | tlak nahoru (a bradla dolů) | ramena, prsa | tlak nad hlavu, bradla |
| `horizontalPull` | přítah k tělu | záda | přítahy |
| `verticalPull` | přítah shora | záda | shyby, stahování kladky |
| `shoulderIsolation` | rameno izolovaně | ramena, záda | upažování, face pull |
| `elbow` | loket | paže | biceps, triceps |
| `antiExtension` | nedovolit prohnutí | střed | plank, rollout |
| `antiRotation` | nedovolit rotaci | střed | Pallof |
| `antiLateralFlexion` | nedovolit úklon | střed | boční plank, nošení v jedné ruce |
| `rotation` | rotace trupu | střed | dřevorubec |
| `throw` | hod | střed, prsa, celé tělo | medicinbal |
| `carry` | nošení | střed, celé tělo | farmářská chůze |
| `hipFlexion` | přednožení | střed | přitahování kolen ve visu |
| `fullBody` | celé tělo | celé tělo | přemístění, saně |

Rozdělení podle vzorů je běžná praxe trenérů. Konkrétní seznam je můj návrh (D).

### 2.3 Varianty

| Varianta | Co to je | Typické cviky |
|---|---|---|
| **S silová** | Těžká zátěž, málo opakování, rychle nahoru, kontrolovaně dolů. | dřep, tah, bench, přítahy |
| **D dynamická** | Maximální rychlost a výbušnost, malá nebo žádná zátěž, nikdy do vyčerpání. | výskoky, odrazy, švihy, hody, švihové kliky |
| **I izometrická** | Bez pohybu: buď krátké maximální zatlačení proti pevnému odporu (3–5 s), nebo výdrž v poloze (15–45 s). | sed u zdi, výdrž ve výpadu, kodaňská výdrž, plank |
| **O objemová** (volitelně) | Střední zátěž, 6–12 opakování, kratší pauzy. Pro fotbalistu spíš mimo sezónu a pro horní polovinu. | každý silový cvik |

Objemovou variantu navrhuji ve výchozím stavu skrýt (rozhodnutí pro Martina, §6.6). Fotbalová literatura preferuje vysokou intenzitu před objemem [G4].

### 2.4 Jak se hledá náhrada

Hráč klepne na „Vyměnit“ u cviku, který nechce (např. výpady). Postup (D):

1. **Skupina 1: stejný pohyb, jiné provedení.** Stejný `pattern`, jiný `id`. Pro výpad vpřed: výpad vzad, dřep ve výpadu, bulharský dřep, výstup na stupínek, výpady v chůzi, dřep na jedné noze na bednu.
2. **Skupina 2: stejná partie, jiný pohyb.** Sdílí hlavní partii. Pro výpad: goblet dřep, legpress, rumunský tah na jedné noze.
3. **Filtry:** vybavení na zvoleném místě (posilovna / doma s jednoručkami / bez vybavení), varianta setu (S/D/I), obtížnost ≤ úroveň hráče + 1, není mezi „nechci“, není už v dnešním setu.
4. **Pořadí:** skóre podobnosti: vzor +3, hlavní partie +2, stejná varianta +2, stejné K/I +1, stejný typ vybavení +1, každý stupeň obtížnosti navíc −1. Shoda skóre: oblíbené dřív, pak méně často cvičené.
5. **„Nenabízet znovu“:** cvik dostane značku `disliked`. Generátor ho do setů nedává, ve výměně je až úplně dole a šedý.
6. **Bolest se nikdy nepoužije** jako filtr ani jako důvod pořadí. Viz §6.3.

Výměna drží vzor. Set proto zůstane vyvážený (pořád má jeden jednonohý cvik) a jeho třída pro pravidla se nemění, pokud hráč nevymění nohy za horní polovinu.

### 2.5 Tabulka cviků (návrh, 97 cviků)

Zkratky:
- **K/I:** K vícekloubový, I izolovaný. **Var.:** S silová, D dynamická, I izometrická (každý S cvik jde i jako O objemový).
- **Vybavení:** VČ velká činka, TB trap bar, JČ jednoručky, KB kettlebell, ST stroj, KL kladka, VV vlastní váha, GU guma, MB medicinbal, LA lavička, BE bedna, HR hrazda, BR bradla, SA saně.
- **Obt.:** 1–3. **Zatěžuje** (`BodyRegion`): Ko kotník, Kn koleno, T třísla, ZS zadní stehno, L lýtko, Ky kyčel, Kř kříž, J jiné (ramena, horní polovina).
- **Hodinky:** *ano* = zápěstí se s každým opakováním jasně pohne; *možná* = pohyb slabý nebo nejednoznačný; *ne* = ruka drží rukojeť nebo leží; *čas* = výdrž, hodinky měří čas. Hodnocení je moje odvození (D) kromě benche, dřepu a mrtvého tahu, které testovala studie [G42].
- Názvy existujících cviků drží češtinu z `WorkoutStrings+cs.swift`.

| # | id | EN | CS | Vzor | Partie | K/I | Var. | Vybavení | Obt. | Hodinky | Zatěžuje |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | backSquat | Back squat | Dřep s činkou na zádech | squat | nohy | K | S | VČ | 3 | možná | Kn, Ky, Kř |
| 2 | frontSquat | Front squat | Přední dřep | squat | nohy | K | S | VČ | 3 | možná | Kn, Ky, Kř |
| 3 | gobletSquat | Goblet squat | Goblet dřep (jednoručka u hrudi) | squat | nohy | K | S | JČ, KB | 1 | ano | Kn, Ky |
| 4 | bodyweightSquat | Bodyweight squat | Dřep s vlastní vahou | squat | nohy | K | S | VV | 1 | možná | Kn, Ky |
| 5 | legPress | Leg press | Legpress | squat | nohy | K | S | ST | 1 | ne | Kn, Ky |
| 6 | wallSit | Wall sit | Sed u zdi | squat | nohy | K | I | VV | 1 | čas | Kn |
| 7 | isoSquatPins | Isometric squat against pins | Izometrický dřep proti zarážkám | squat | nohy | K | I | VČ | 3 | čas | Kn, Ky, Kř |
| 8 | legExtension | Leg extension | Předkopávání na stroji | kneeExtension | nohy | I | S | ST | 1 | ne | Kn |
| 9 | squatJump | Squat jump | Výskok z dřepu | jump | nohy | K | D | VV | 1 | ano | Kn, Ko, L |
| 10 | countermovementJump | Countermovement jump | Výskok s protipohybem | jump | nohy | K | D | VV | 1 | ano | Kn, Ko, L |
| 11 | boxJump | Box jump | Výskok na bednu | jump | nohy | K | D | BE | 2 | ano | Kn, Ko, L |
| 12 | trapBarJump | Trap-bar jump | Výskok s trap bar činkou | jump | nohy | K | D | TB | 2 | ano | Kn, Ko, Kř |
| 13 | trapBarDeadlift | Trap-bar deadlift | Mrtvý tah s trap bar činkou | hinge | nohy | K | S | TB | 2 | možná | Kř, ZS, Kn, Ky |
| 14 | deadlift | Deadlift | Mrtvý tah | hinge | nohy, záda | K | S | VČ | 3 | možná | Kř, ZS |
| 15 | romanianDeadlift | Romanian deadlift | Rumunský mrtvý tah | hinge | nohy | K | S | VČ, JČ | 2 | ano | ZS, Kř |
| 16 | singleLegDeadlift | Single-leg Romanian deadlift | Rumunský mrtvý tah na jedné noze | hinge | nohy | K | S | JČ, KB | 2 | možná | ZS, Ko |
| 17 | hipThrust | Hip thrust | Hip thrust (zvedání pánve, záda na lavičce) | hinge | nohy | K | S | VČ, LA | 2 | možná | Ky, Kř |
| 18 | gluteBridge | Glute bridge | Most (zvedání pánve) | hinge | nohy | K | S | VV | 1 | ne | Ky |
| 19 | singleLegBridge | Single-leg glute bridge | Most na jedné noze | hinge | nohy | K | S | VV | 1 | ne | Ky, ZS |
| 20 | backExtension | Back extension | Záklony na lavici (hyperextenze) | hinge | záda, nohy | K | S | LA, ST | 1 | možná | Kř, ZS |
| 21 | kettlebellSwing | Kettlebell swing | Švih s kettlebellem | hinge | nohy | K | D | KB | 2 | ano | Kř, ZS |
| 22 | isoMidThighPull | Isometric mid-thigh pull | Izometrický tah ve výši stehen | hinge | nohy | K | I | VČ | 3 | čas | Kř, ZS, Kn |
| 23 | broadJump | Broad jump | Skok z místa do dálky | jump | nohy | K | D | VV | 1 | ano | Kn, Ko, ZS |
| 24 | rfeSplitSquat | Rear-foot-elevated split squat | Bulharský dřep (zadní noha na lavičce) | singleLeg | nohy | K | S | JČ, VV, LA | 2 | ano | Kn, Ky |
| 25 | splitSquat | Split squat | Dřep ve výpadu | singleLeg | nohy | K | S | JČ, VV | 1 | ano | Kn, Ky |
| 26 | reverseLunge | Reverse lunge | Výpad vzad | singleLeg | nohy | K | S | JČ, VV | 1 | ano | Kn, Ky |
| 27 | forwardLunge | Forward lunge | Výpad vpřed | singleLeg | nohy | K | S | JČ, VV | 2 | ano | Kn, Ky |
| 28 | walkingLunge | Walking lunge | Výpady v chůzi | singleLeg | nohy | K | S | JČ, VV | 2 | ano | Kn, Ky |
| 29 | lateralLunge | Lateral lunge | Výpad do strany | singleLeg | nohy | K | S | JČ, VV | 2 | možná | T, Kn, Ky |
| 30 | stepUp | Step-up | Výstup na stupínek | singleLeg | nohy | K | S | JČ, BE | 1 | ano | Kn |
| 31 | stepDown | Step-down | Sestup z nízkého schodu | singleLeg | nohy | K | S | VV | 1 | možná | Kn |
| 32 | singleLegBoxSquat | Single-leg squat to box | Dřep na jedné noze na bednu | singleLeg | nohy | K | S | VV, BE | 3 | možná | Kn, Ky |
| 33 | splitSquatHold | Split-squat hold | Výdrž ve výpadu | singleLeg | nohy | K | I | VV, JČ | 1 | čas | Kn |
| 34 | splitSquatJump | Split-squat jump | Přeskoky ve výpadu | jump | nohy | K | D | VV | 2 | ano | Kn, Ko |
| 35 | lateralBound | Lateral bound | Odraz do strany | jump | nohy | K | D | VV | 2 | ano | T, Kn, Ko |
| 36 | singleLegHop | Single-leg forward hop | Skok vpřed na jedné noze | jump | nohy | K | D | VV | 2 | ano | Kn, Ko, L |
| 37 | nordic | Nordic hamstring exercise | Severské zakopávání (Nordic) | kneeFlexion | nohy | I | S | partner nebo ukotvení | 2 | možná | ZS, Kn |
| 38 | lyingLegCurl | Lying leg curl | Zakopávání vleže na stroji | kneeFlexion | nohy | I | S | ST | 1 | ne | ZS |
| 39 | ballLegCurl | Stability-ball leg curl | Zakopávání na míči vleže na zádech | kneeFlexion | nohy | I | S | míč | 2 | ne | ZS |
| 40 | longLeverBridgeHold | Long-lever bridge hold | Výdrž v mostu s patami daleko | kneeFlexion | nohy | I | I | VV | 1 | čas | ZS |
| 41 | copenhagen | Copenhagen adduction | Kodaňský boční plank (koleno nebo kotník na lavičce) | adduction | nohy | I | S | LA | 2 | možná | T, Ky |
| 42 | copenhagenHold | Copenhagen hold | Kodaňská výdrž | adduction | nohy | I | I | LA | 2 | čas | T, Ky |
| 43 | sideLyingAdduction | Side-lying adduction | Přitahování nohy vleže na boku | adduction | nohy | I | S | VV | 1 | ne | T |
| 44 | adductorSqueeze | Adductor squeeze | Stlačování míče mezi koleny | adduction | nohy | I | I | míč | 1 | čas | T |
| 45 | cableAdduction | Cable hip adduction | Přitahování nohy na kladce | adduction | nohy | I | S | KL | 1 | ne | T |
| 46 | bandAbduction | Banded side walk | Chůze do strany s gumou | abduction | nohy | I | S | GU | 1 | ne | Ky |
| 47 | standingCalfRaise | Standing calf raise | Výpony ve stoje | calf | nohy | I | S | ST, JČ | 1 | možná | L, Ko |
| 48 | singleLegCalfRaise | Single-leg calf raise | Výpony na jedné noze | calf | nohy | I | S | VV, JČ | 1 | možná | L, Ko |
| 49 | seatedCalfRaise | Seated calf raise | Výpony vsedě | calf | nohy | I | S | ST | 1 | ne | L |
| 50 | calfRaiseHold | Calf raise hold | Výdrž ve výponu | calf | nohy | I | I | VV, JČ | 1 | čas | L, Ko |
| 51 | pogoHops | Pogo hops | Pérovací poskoky | jump | nohy | I | D | VV | 1 | ano | L, Ko |
| 52 | benchPress | Bench press | Bench press (tlak na lavici s velkou činkou) | horizontalPush | prsa | K | S | VČ, LA | 2 | ano | J |
| 53 | dumbbellBenchPress | Dumbbell bench press | Tlak s jednoručkami na lavici | horizontalPush | prsa | K | S | JČ, LA | 1 | ano | J |
| 54 | inclineDumbbellPress | Incline dumbbell press | Tlak s jednoručkami na šikmé lavici | horizontalPush | prsa, ramena | K | S | JČ, LA | 1 | ano | J |
| 55 | machineChestPress | Machine chest press | Tlak na prsa na stroji | horizontalPush | prsa | K | S | ST | 1 | ano | J |
| 56 | pushUp | Push-up | Klik | horizontalPush | prsa | K | S | VV | 1 | ano | J |
| 57 | plyoPushUp | Plyometric push-up | Švihový klik | horizontalPush | prsa | K | D | VV | 2 | ano | J |
| 58 | medBallChestPass | Med-ball chest pass | Hod medicinbalem od prsou | throw | prsa | K | D | MB | 1 | ano | J |
| 59 | pushUpHold | Push-up hold | Výdrž v kliku | horizontalPush | prsa | K | I | VV | 1 | čas | J |
| 60 | chestFly | Dumbbell or cable fly | Rozpažování (jednoručky nebo kladka) | horizontalPush | prsa | I | S | JČ, KL | 1 | ano | J |
| 61 | dips | Dips | Kliky na bradlech | verticalPush | prsa, paže | K | S | BR | 2 | možná | J |
| 62 | overheadPress | Overhead press | Tlak velké činky nad hlavu | verticalPush | ramena | K | S | VČ | 2 | ano | J, Kř |
| 63 | dumbbellShoulderPress | Dumbbell shoulder press | Tlak jednoruček nad hlavu | verticalPush | ramena | K | S | JČ | 1 | ano | J |
| 64 | landminePress | Landmine press | Tlak s landmine (konec činky v rohu) | verticalPush | ramena | K | S | VČ | 2 | ano | J |
| 65 | pushPress | Push press | Tlak nad hlavu s dopomocí nohou | verticalPush | ramena, celé tělo | K | D | VČ | 3 | ano | J, Kn, Kř |
| 66 | lateralRaise | Lateral raise | Upažování s jednoručkami | shoulderIsolation | ramena | I | S | JČ, KL | 1 | ano | J |
| 67 | facePull | Face pull | Přitahování lana k obličeji | shoulderIsolation | ramena, záda | I | S | KL, GU | 1 | ano | J |
| 68 | bandPullApart | Band pull-apart | Roztahování gumy před hrudníkem | shoulderIsolation | záda, ramena | I | S | GU | 1 | ano | J |
| 69 | barbellRow | Barbell row | Přítah velké činky v předklonu | horizontalPull | záda | K | S | VČ | 2 | ano | Kř, J |
| 70 | dumbbellRow | One-arm dumbbell row | Přítah jednoručky v předklonu | horizontalPull | záda | K | S | JČ, LA | 1 | ano (ruka s hodinkami) | J |
| 71 | seatedCableRow | Seated cable row | Přítah kladky vsedě | horizontalPull | záda | K | S | KL | 1 | ano | J |
| 72 | invertedRow | Inverted row | Přítahy pod hrazdou (vis ležmo) | horizontalPull | záda | K | S | HR | 1 | ano | J |
| 73 | pullUp | Pull-up or chin-up | Shyb nadhmatem nebo podhmatem | verticalPull | záda, paže | K | S | HR | 3 | ano | J |
| 74 | latPulldown | Lat pulldown | Stahování kladky k hrudi | verticalPull | záda | K | S | KL, ST | 1 | ano | J |
| 75 | chinUpHold | Chin-up hold | Výdrž ve shybu | verticalPull | záda, paže | K | I | HR | 2 | čas | J |
| 76 | bicepsCurl | Biceps curl | Bicepsový zdvih | elbow | paže | I | S | JČ, VČ, KL | 1 | ano | J |
| 77 | hammerCurl | Hammer curl | Kladivový zdvih | elbow | paže | I | S | JČ | 1 | ano | J |
| 78 | tricepsPushdown | Triceps pushdown | Stahování kladky na triceps | elbow | paže | I | S | KL | 1 | ano | J |
| 79 | overheadTricepsExtension | Overhead triceps extension | Tricepsový tlak za hlavou | elbow | paže | I | S | JČ, KL | 1 | ano | J |
| 80 | frontPlank | Front plank | Plank na předloktích | antiExtension | střed | K | I | VV | 1 | čas | Kř |
| 81 | sidePlank | Side plank | Boční plank | antiLateralFlexion | střed | K | I | VV | 1 | čas | Kř |
| 82 | deadBug | Dead bug | Dead bug (vleže na zádech, opačná ruka a noha) | antiExtension | střed | K | S | VV | 1 | možná | — |
| 83 | birdDog | Bird-dog | Bird-dog (opačná ruka a noha v kleku) | antiExtension | střed | K | S | VV | 1 | možná | Kř |
| 84 | hollowHold | Hollow hold | Výdrž v lodičce | antiExtension | střed | K | I | VV | 2 | čas | Kř |
| 85 | rollout | Ab-wheel rollout | Rollout s kolečkem nebo míčem | antiExtension | střed | K | S | kolečko, míč | 2 | ano | Kř |
| 86 | pallofPress | Pallof press | Pallof press | antiRotation | střed | K | S | KL, GU | 1 | ano | — |
| 87 | pallofHold | Pallof hold | Pallofova výdrž | antiRotation | střed | K | I | KL, GU | 1 | čas | — |
| 88 | suitcaseCarry | Suitcase carry | Nošení zátěže v jedné ruce | carry | střed | K | S | JČ, KB | 1 | ne (metry) | Kř |
| 89 | farmersCarry | Farmer's carry | Farmářská chůze (zátěž v obou rukou) | carry | střed, celé tělo | K | S | JČ, KB | 1 | ne (metry) | Kř |
| 90 | cableWoodchop | Cable woodchop | Dřevorubec na kladce | rotation | střed | K | S, D | KL, GU | 1 | ano | Kř |
| 91 | rotationalThrow | Med-ball rotational throw | Rotační hod medicinbalem | throw | střed | K | D | MB | 1 | ano | Kř, Ky |
| 92 | medBallSlam | Med-ball slam | Slam medicinbalem o zem | throw | střed, celé tělo | K | D | MB | 1 | ano | Kř |
| 93 | hangingKneeRaise | Hanging knee raise | Přitahování kolen ve visu | hipFlexion | střed | K | S | HR | 2 | ne | Ky |
| 94 | hangPowerClean | Hang power clean | Přemístění z visu | fullBody | celé tělo | K | D | VČ | 3 | ano | Kř, Kn, J |
| 95 | sledPush | Sled push | Tlačení saní | fullBody | celé tělo | K | S, D | SA | 1 | ne (metry) | Kn, L, Ko |
| 96 | burpee | Burpee | Angličák (burpee) | fullBody | celé tělo | K | D | VV | 1 | ano | Kn, Ko, J |
| 97 | seatedCalfHold | Seated calf hold | Výdrž ve výponu vsedě se zátěží | calf | nohy | I | I | ST, JČ | 1 | čas | L |

Poznámky k tabulce:
- Dnešní kroky v knihovně spojují několik cviků do jednoho (`squat` = „polodřep nebo dřep, nebo mrtvý tah s trap bar“, `benchPress` = „bench nebo kliky“, `chinUp` = „shyby nebo stahování kladky“). V novém katalogu se z nich stane **slot podle vzoru** s výchozím cvikem. Šablony S1–S8 a C2 tak zůstanou a půjdou upravovat výměnou.
- Přemístění z visu (#94) potřebuje trenéra. Navrhuji ho ve výchozím stavu skrýt.
- `BodyRegion` nemá rameno. Horní polovina proto zatěžuje „jiné“ (J). Otevřené rozhodnutí (§6.6).

### 2.6 Jak aplikace sestaví set

Hráč vybere partii, variantu a K/I. Generátor (D) vezme sloty podle tabulky. Vícekloubové jdou první, izolované potom. Velké svaly před malými, těžší před lehčími (ACSM [G22]).

| Partie × varianta | Sloty (pořadí) |
|---|---|
| Nohy, silově | 1 `squat` nebo `hinge` (K, těžce) · 2 `singleLeg` · 3 `kneeFlexion` (Nordic) · 4 `adduction` (kodaňský) · 5 `calf` |
| Nohy, dynamicky | 1 `jump` svisle · 2 `jump` vodorovně nebo do strany · 3 `hinge` D (švih, výskok s trap bar) · 4 `jump` na jedné noze · 5 Nordic nízký objem (volitelně) |
| Nohy, izometricky | 1 `squat` I (proti zarážkám nebo sed u zdi) · 2 `hinge` I (tah ve výši stehen) · 3 `singleLeg` I · 4 `adduction` I · 5 `calf` I |
| Střed | `antiExtension` · `antiRotation` · `antiLateralFlexion` · `rotation` nebo `throw` nebo `carry` |
| Prsa | `horizontalPush` K těžce · `horizontalPush` K šikmo nebo jednoručky · `verticalPush` (bradla) · `horizontalPush` I (rozpažování) |
| Záda | `verticalPull` · `horizontalPull` · `horizontalPull` jiným vybavením · `shoulderIsolation` (face pull) |
| Ramena | `verticalPush` · `shoulderIsolation` × 2 · `horizontalPull` |
| Paže | `elbow` flexe × 2 · `elbow` extenze × 2 (a před tím jeden K cvik, pokud hráč chce) |
| Celé tělo | `squat` nebo `hinge` · `singleLeg` · `horizontalPush` · `horizontalPull` · `verticalPush` nebo `verticalPull` · střed |

- „Vícekloubové“ bere jen K, „izolované“ jen I, „mix“ (výchozí) K první, I potom. Pro nohy silově u „izolovaných“ zůstane Nordic a kodaňský cvik, protože jsou izolované a fotbalově nejlépe podložené.
- Pro dynamiku platí strop odrazů ze S3: 60–80 kontaktů na trénink [G9].
- Prsa, záda, ramena a paže lze zaškrtnout víc najednou (horní polovina). Pak sloty spojit a omezit na 5–6 cviků (D).

---

## 3. Předpis zátěže

### 3.1 Série, opakování, pauza a tempo

| Varianta | Série × opakování | Úsilí | Pauza | Tempo | Zdroj |
|---|---|---|---|---|---|
| **S silová**, hlavní cviky | 3–5 × 3–6 | RIR 1–3 (první 2 týdny RIR 3) | 2–3 min (zkušení až 3–5 min) | dolů kontrolovaně ~2 s, nahoru co nejrychleji | ACSM: těžké 1–6RM s pauzou 3–5 min, u hlavních cviků vždy aspoň 2–3 min, tempo 1–2 s [G22]; S1: 4 × 4 RIR 1–2, 3 min (převzato); Hoff & Helgerud: „maximální mobilizace síly“ nahoru (převzato) |
| **S silová**, doplňkové a izolované | 2–3 × 6–12 | RIR 1–3 | 60–90 s | ~2 s dolů, plynule nahoru | ACSM: 1–2 min pro objem [G22]; čísla D |
| **S začátečník** | 1–3 × 8–12 | RIR 3 | 1–2 min | 1–2 s / 1–2 s | ACSM [G22] |
| **D dynamická**, skoky | 3–5 × 3–6 (max 60–80 kontaktů) | maximální záměr, stop při poklesu výšky | 1–2 min | co nejrychleji, tichý dopad | Ramirez-Campillo: ≥ 30 s mezi sériemi (převzato) [G9]; pauza D |
| **D dynamická**, se zátěží (švih, výskok s trap bar, hody) | 1–3 × 3–6 vedle silových cviků, 3–5 × 3–6 v čistě dynamickém setu; nikdy do vyčerpání | maximální rychlost | 2–3 min | co nejrychleji | ACSM: 0–60 % 1RM nohy, 30–60 % 1RM horní polovina, 3–6 opakování ne do selhání; 1–3 série vedle silového tréninku, 3–5 sérií s pauzou 3–5 min při tréninku výbušnosti [G22]; kratší pauza D |
| **I izometrická**, krátké maximální zatlačení | 3–5 × 3–5 s (celkem 30–90 s na cvik) | 80–100 % maxima, „zatlač co nejrychleji“ | 60–120 s | — | Lum & Barbosa: pro sílu 80–100 % MVC, 1–5 s, 30–90 s celkem na trénink [G23]; Oranchuk: balistický záměr [G24]; pauza D |
| **I izometrická**, výdrž | 2–4 × 15–45 s | těžké, ale v dobré poloze (RPE 7–8) | 60–90 s | — | Lum & Barbosa: pro sval 70–75 % MVC, 3–30 s, > 80–150 s celkem [G23]; ≥ 70 % pro šlachy [G24]; časy D |
| **O objemová** (volitelně) | 2–4 × 6–12 | RIR 1–3 | 1–2 min | ~2 s dolů | ACSM: 6–12RM, 1–2 min [G22] |
| Nordic, kodaňský | podle karet S4, S5 | spouštět 3 s | 60–90 s | dolů co nejpomaleji | WORKOUTS.md S4, S5 (převzato) |

Izometrie bez měřiče síly: aplikace nemůže změřit „% maxima“. Krátké zatlačení proto popisuje slovy („zatlač naplno, jako bys chtěl zarážky ohnout“). Výdrž řídí časem a hodnocením (D). *Jistota u izometrických čísel: střední pro principy, nízká pro přesné časy.*

### 3.2 RIR, RPE a „lehké / akorát / těžké“

- **RIR** = kolik opakování by ještě šlo. Škála RPE podle RIR: RPE 10 = 0 RIR, RPE 9 = 1 RIR. Rychlost činky s vyšším RPE klesala (r = −0,88 u zkušených, −0,77 u začátečníků), škála tedy dává smysl [G25].
- **Jak přesně lidé RIR odhadnou:** metaanalýza 414 lidí: v průměru podcení o 0,95 opakování (CI 0,17–1,73), tedy zvládnou víc, než řeknou. Přesnost je lepší blízko selhání a u sérií do 12 opakování [G27]. *Jistota: střední* (velká heterogenita).
- **Autoregulace vs pevná procenta:** metaanalýza 6 studií: síla stejná (rozdíl 2,07 kg, CI −0,32 až 4,46) [G29]. Jednotlivé studie: RIR o něco lepší u dřepu [G28], RPE stejné nebo o málo lepší [G26]. Úprava váhy podle počtu zvládnutých opakování (APRE) dala za 6 týdnů víc síly než pevný lineární plán u 23 hráčů amerického fotbalu [G30]. Helms doporučuje hybrid: první série konzervativně, další podle RPE [G26].

**Návrh pro aplikaci (D):** tři velká tlačítka po sérii. Každé znamená předpokládané RIR:

| Tlačítko | Význam pro hráče | Předpokládané RIR | Doplňující otázka (volitelná) |
|---|---|---|---|
| **Lehké** | „Ještě dost by šlo.“ | 4 | „Kolik by ještě šlo?“ 3–5 → 4, 6+ → 7 |
| **Akorát** | „Pár by ještě šlo, poctivá série.“ | 2 | — |
| **Těžké** | „Na hraně, nebo jsem to nedal.“ | 0,5 (0, když chybí opakování) | — |

Počet opakování se zapisuje vždy (předvyplní ho hodinky nebo cíl). Bez hodnocení: plný počet = akorát, méně = těžké (D).

### 3.3 Odhad maxima (1RM) a jeho chyba

- **Epley:** 1RM = w × (1 + r / 30). **Brzycki:** 1RM = w × 36 / (37 − r). Pro r = 10 dávají stejně (× 1,333). Pro málo opakování dává Brzycki méně (r = 3: × 1,06 vs × 1,10) [G33].
- S RIR: místo r dosadit r + RIR („opakování do selhání“) (D, běžná praxe).
- **Chyba:** u 67 netrénovaných studentů korelace s naměřeným maximem r > 0,95, ale většina rovnic se u benche a dřepu systematicky lišila a **všechny podcenily mrtvý tah** [G31]. U legpresu je chyba odhadu ±16 kg, u benche ±3 kg; nejlepší je 5RM a do lineární rovnice nemá jít víc než 10 opakování [G32]. Velký soubor z aplikace (303 494 sérií) ukázal, že klasické rovnice se rozcházejí nejvíc u lehčích a izolovaných cviků; jde o preprint bez naměřených maxim [G37].

**Pro aplikaci (D):** odhad 1RM (dál e1RM) je jen vnitřní měřítko. Hráči ho ukazovat jako „odhad“ s rozsahem, nikdy jako „tvoje maximum“. Do odhadu brát jen série s r + RIR ≤ 12. Epley zvolit kvůli jednoduchosti a stabilitě u malých počtů.

### 3.4 První trénink bez testu maxima (kalibrace)

Postup (D, vychází z ACSM pro začátečníky a z hybridu Helms [G22, G26]):

1. **Volitelná otázka:** „Víš váhu, kterou dáš N-krát?“ Když ano: e1RM z Epley a hned pracovní váha.
2. **Jinak start lehce** (výchozí, hráč změní): velká činka prázdná 20 kg; trap bar jen tyč; jednoručky 6–10 kg na nohy, 4–8 kg na horní polovinu; stroj nejnižší stupeň + 1; kettlebell 12–16 kg. Čísla jsou D.
3. **Náběhové série:** 6–8 opakování, po každé hodnocení. Lehké → další série podle odhadu (§3.5), akorát → tohle je pracovní váha, těžké → −10 %.
4. Nejvýš 4 náběhové série, pak pracovní série. Kalibrace nesmí přerůst v test maxima.
5. Velké skoky jen v kalibraci (první 1–2 tréninky cviku). Potom platí běžné kroky (§3.6).

### 3.5 Úprava během tréninku

Po každé sérii (D):

1. Ze série spočítat odhad: e1RM = w × (1 + (r + RIR) / 30), RIR podle tlačítka.
2. Další sérii navrhnout pro cílová opakování a cílové RIR: w = e1RM / (1 + (r_cíl + RIR_cíl) / 30).
3. Zaokrouhlit **dolů** na krok vybavení (§3.6).
4. Mez: nejvýš +20 % a nejméně −15 % proti poslední sérii.

**Ruční změna váhy kdykoli:** aplikace ji vždy přijme a nehádá se. Nová váha a hodnocení série s ní mají přednost před vším předtím. Když je skok > 30 % nad dosavadní nejlepší sérií, ukáže jednu větu („Velký skok. Pokud je to dřep nebo mrtvý tah, máš nastavené zarážky?“). Nic nezakáže (D).

**Martinův příklad (dřep, cíl 5 opakování, RIR 2):**
- Návrh 50 kg. Martin dá ručně 70 kg, 5 opakování, „akorát“: e1RM = 70 × (1 + 7/30) = 86,3 kg.
- Další série: 86,3 / (1 + 7/30) = 70 kg. Zůstává.
- Kdyby řekl „těžké“ a dal jen 3: e1RM = 70 × 1,1 = 77 kg, další série 62,4 → 60 kg.
- Kdyby řekl „lehké“ (RIR 4): e1RM = 70 × 1,3 = 91 kg, další série 73,8 → 72,5 kg.
- **Příští trénink** 4 × 4 s RIR 1–2 (střed 1,5): 86,3 / (1 + 5,5/30) = 72,9 → **72,5 kg**. Navazuje na 70 kg, ne na původních 50.

Mezi tréninky (D):
- e1RM cviku = nejlepší odhad z posledního tréninku ze sérií s r + RIR ≤ 12 (únava v pozdějších sériích odhad snižuje).
- Po ≥ 14 dnech bez cviku × 0,9 (stejná hranice jako `WorkoutProgression.restartGapDays`).

### 3.6 Progrese mezi tréninky

**Dvojitá progrese** (nejdřív opakování, pak váha), krok podle ACSM: zvýšit o 2–10 % (méně u malých svalů, víc u velkých), když hráč dvakrát po sobě zvládne o 1–2 opakování víc než cíl [G22]. *Jistota: vysoká (ACSM, kategorie B).*

Návrh pravidel (D, v rámci ACSM):
- Každá varianta má rozsah opakování (silově 4–6, doplňkové 6–10, objemově 8–12).
- Všechny pracovní série na horní hranici a žádná „těžká“ → příště krok výš.
- Uvnitř rozsahu → stejná váha, o opakování víc.
- Pod rozsahem nebo dvakrát po sobě „těžké“ → −5 až 10 %.
- Krok nahoru nejvýš +10 % u velkých svalů a +5 % u malých proti minulé pracovní váze, i když odhad dovolí víc.
- **V sezóně** u údržby (S2): váhu držet, série neubírat ani nepřidávat [G3].

**Výchozí kroky podle vybavení** (D, hráč je přepíše podle své posilovny):

| Vybavení | Krok | Poznámka |
|---|---|---|
| Velká činka, nohy a tahy | 5 kg, po 4 týdnech 2,5 kg | nejmenší kotouče 1,25 kg |
| Velká činka, horní polovina | 2,5 kg | |
| Jednoručky | další dostupná (typicky +2 kg) | seznam jednoruček v posilovně |
| Kettlebell | +4 kg | |
| Stroj, kladka | další plát (typicky 2,5–5 kg) | |
| Vlastní váha | opakování → pomalejší spouštění 3 s → těžší variace z rodiny → zátěž (batoh, vesta) | |
| Izometrie | +5 s výdrže, pak těžší poloha nebo zátěž | strop podle §3.1 |
| Skoky | +10 % kontaktů týdně, z obou nohou na jednu | S3 (převzato) |

### 3.7 Odlehčení (deload) a pauzy

- Aplikace už má: každý 4. týden bloku asi o třetinu méně objemu, stejná intenzita (`WorkoutProgression.deloadShare = 0,65`).
- Konsenzus trenérů definuje deload jako období sníženého tréninkového stresu pro únavu a připravenost [G35]. Je to expertní názor.
- RCT: úplná týdenní pauza uprostřed 9 týdnů vedla k **menšímu** nárůstu síly nohou, sval a výbušnost stejné [G34]. Pozor: tam se 1 týden necvičilo vůbec, ne lehčeji.
- Pro fotbalistu (D): odlehčovat podle kalendáře, ne naslepo. Týden se dvěma zápasy, nemoc nebo červená připravenost už objem stáhnou samy (stávající pravidla). Pevný deload jen při 2× týdně nohou mimo sezónu.

### 3.8 Bezpečnost pro začátečníky

- První 2 týdny RIR 3, učit techniku (stávající S1) [G22].
- Obtížnost 1 dřív než 3: goblet dřep a trap bar dřív než zadní dřep a mrtvý tah (D).
- Žádný test maxima. U dřepu, tahu, benche a tlaku nad hlavu nikdy do selhání (RIR ≥ 1). Do selhání jen u izolovaných cviků na stroji (D).
- Bench a dřep jen se zarážkami nebo s jistícím (D, praxe).
- Rozcvička: obecná (W ze WORKOUTS.md) a 1–3 lehčí série hlavního cviku (S1 má 2).
- Bolest: stávající pravidlo `PainGuard`: vedená rutina končí nad 3/10. Platí i pro posilovnu.
- Riziko: ve sportech se zvedáním činek (vzpírání, powerlifting, kulturistika, strongman) kulturistika 0,24–1, strongman 4,5–6,1 a Highland Games 7,5 zranění na 1000 h [G36]; rozsah pro vzpírání a powerlifting jsem v abstraktu nenašel. Rekreační posilování s RIR 1–3 bude spíš níž (odvozeno, *jistota nízká*).

---

## 4. Počítání opakování na hodinkách

### 4.1 Co říká literatura

| Studie | Senzor | Výsledek | Poznámka |
|---|---|---|---|
| RecoFit, Morris 2014 [G40] | inerciální senzor na paži, 114 lidí, 146 sezení | najde cvičení (přesnost i záchyt > 95 %), pozná cvik 99 / 98 / 96 % ze 4 / 7 / 13 cviků, **počet ±1 v 93 % případů** | 13 cviků zahrnovalo dřep, bicepsy, tlak nad hlavu, přítah, klik a švih s kettlebellem (podle sekundárního shrnutí) |
| Soro 2019 [G41] | dvoje hodinky (zápěstí, kotník), 10 cviků CrossFitu | rozpoznání 99,96 %, **počet ±1 v 91 % sérií** | laboratoř se dvěma senzory; jen zápěstí: rozpoznání asi 96 % (sekundární tabulka), počet jen ze zápěstí neuveden |
| Oberhofer 2021 [G42] | Apple Watch + aplikace StrengthControl, 30 lidí, bench, dřep, mrtvý tah | rozpoznání bench 96,5 %, dřep 76,5 %, tah 92,2 %; **chyba počtu (RMSE) 1,4 / 2,5 / 2,6 opakování** | reálný test s komerční aplikací; bench +0,6 je rozdíl spočítaný z průměrů v tabulce, článek bias neuvádí; u dřepu r = 0,24 (počty s pravdou skoro nesouvisí); v tabulkách jsou drobné nesrovnalosti |
| Brennan 2025 [G43] | syst. přehled 44 studií | inerciální senzor na zápěstí „vynikající přesnost, i u cviků na nohy“ (rozpoznání); přesnost záleží na tom, jak podobné cviky se rozlišují | týká se hlavně rozpoznání, ne počtu |
| LEAN, Coates & Wahlström 2023 [G44] | Apple Watch | aplikace s počítáním v reálném čase na hodinkách | malé srovnání; podle sekundárního úryvku 2 chyby o 1 opakování v 9 sériích |

**Co z toho plyne (odvozeno, jistota střední):**
- Laboratorní čísla (±1 v ~91–93 %) jsou s rozpoznáváním cviku. My ho nepotřebujeme: plán ví, který cvik je na řadě, a hráč sérii odstartuje. Zbude jen počítání. To je jednodušší.
- Reálná posilovna bude horší než laboratoř: chyba ~1,5–2,5 opakování u velkých činek [G42]. Bez opravy hráčem to stačit nebude.

### 4.2 Co hodinky umí

Podrobně v `SENSORS_AND_SAMPLING.md` (tabulka „Pohyb“). Shrnutí:

- `CMMotionManager`: do 100 Hz, všechny podporované hodinky.
- `CMBatchedSensorManager`: akcelerometr 800 Hz a device motion 200 Hz, dávka „a batch of data per second“, jen Series 8 a Ultra a novější, jen s běžícím workoutem: „you need to have an active HealthKit workout session to get data“ [G45]. Aplikace ho už používá na kopy (`MotionCollector`).
- Pro opakování (asi 0,3–3 opakování za sekundu, nejrychlejší jsou poskoky) stačí `CMMotionManager` na 50 Hz (odvozeno: víc než desetinásobek nejrychlejšího pohybu). Funguje i na starších hodinkách s watchOS 10.
- Vedený trénink už běží jako `HKWorkoutSession`, takže aplikace žije na pozadí i se zhasnutým displejem. Posilovna nepotřebuje GPS (`GuidedPlan.usesGPS` je jen pro běh).
- Hodinky vědí, na které ruce jsou (`WKInterfaceDevice.wristLocation`). Nutné pro jednoruční cviky. *Ověřit na zařízení.*

### 4.3 Které cviky jdou

Sloupec „Hodinky“ v §2.5. Pravidla (D):
- **Ano:** tlaky, přítahy, shyby, bicepsy a tricepsy, upažování, švihy, hody, kliky, skoky, výpady a dřepy s jednoručkami v rukou. Ruka jede s činkou.
- **Možná:** dřep a tah s velkou činkou (testováno: chyba 2,5 opakování [G42]), výpony (malý pohyb), Nordic (jedno pomalé opakování, ruce chytají pád), dřepy bez zátěže (ruce dělají cokoli).
- **Ne:** stroje na nohy (ruka drží rukojeť), mosty a zakopávání vleže, nošení (počítá se metry nebo čas), přitahování kolen ve visu.
- **Čas:** všechny výdrže. Hodinky měří čas a odpočítají ho.
- **Jednoruční cviky:** počítat jen stranu s hodinkami. Druhá strana převezme stejný počet, hráč opraví.

U „možná“ nechat počítání vypnuté, dokud test na Martinových sériích nedá ±1 v ≥ 90 % sérií (D, cíl podle RecoFit a Soro).

### 4.4 Návrh algoritmu (D)

1. Hráč klepne „Start série“ (nebo se série spustí první výraznou změnou po odpočtu).
2. Signál: zrychlení bez gravitace promítnuté do směru gravitace (svislý pohyb), u rotačních cviků rychlost otáčení. Výběr signálu v profilu cviku.
3. Dolní propust ~3 Hz, hledání vrcholů. Minimální odstup podle cviku (silově ~0,8 s, poskoky ~0,3 s). Minimální výška vrcholu = 40 % mediánu prvních dvou opakování (přizpůsobí se váze a rychlosti).
4. Skoky: počítat dopady (výrazné špičky zrychlení).
5. Konec série: klepnutí, nebo 3 s klidu po aspoň jednom opakování.
6. Jemné klepnutí do zápěstí až při dosažení cíle, ne při každém opakování (méně rušení).
7. Výpočet běží na hodinkách nad posledními sekundami. Žádné surové proudy na iPhone.

Profil cviku = signál, odstup, práh. Kód v AppCore (testovatelný na Windows na nahraných datech), sběr dat v `WatchApp`.

### 4.5 Chyby a oprava

- Po sérii hodinky ukážou počet velkým číslem. **Korunka ± opraví.** Potvrzení spolu s hodnocením (lehké / akorát / těžké).
- Uložit obojí: napočítáno a opraveno. Z rozdílu je přesnost každého cviku u každého hráče.
- Když je u cviku oprava o ≥ 2 ve 3 z posledních 5 sérií, aplikace počítání u toho cviku vypne a řekne proč („U legpresu počítám špatně, zadávej ručně“) (D).
- Opravený počet jde do návrhu váhy (§3.5). Hodinky nikdy nepřepíší, co hráč zadal.

### 4.6 Baterie a soukromí

- Apple neuvádí spotřebu `CMMotionManager`. Nenašel jsem ani měření. Odvozeno: 50 Hz pohyb je malý proti GPS, která v posilovně neběží. *Jistota: nízká, změřit na zařízení* (přidat do kontrolního seznamu v ROADMAP).
- Data pohybu zůstanou na hodinkách. Na iPhone jdou jen počty a opravy.
- Na ladění prahů je potřeba nahrát Martinovy série. Navrhuji vývojářský režim „nahrávat série“ s uložením na hodinkách nebo iPhonu a s exportem jen ručně. Nic neodchází bez Martinova rozhodnutí.

### 4.7 Implementace: základ počítání (#295, beta)

Stav 30. 11. 2026, větev `feature/rep-counting`. Kód: `RepCounter.swift`, `RepCounting.swift`, `RepRecording.swift`, `RepStrings.swift` (AppCore), `WatchApp/RepCountingController.swift`, `WatchApp/RepCountingViews.swift`. Testy: `RepCounterTests`, `RepCounterBenchmarkTests`, syntetické série v `RepSynth.swift`. **Na skutečných hodinkách nic z toho neběželo.** Všechna čísla níže jsou D (výchozí hodnoty aplikace), naladěná jen na syntetických sériích.

**Senzor.** `CMMotionManager`, device motion 50 Hz: `userAcceleration`, `gravity`, `rotationRate`. Apple: `CMMotionManager` dává vzorky jednotlivě a v reálném čase, „The maximum supported frequency is 100 Hz“; `CMBatchedSensorManager` má 800 Hz akcelerometr a 200 Hz device motion, ale jen Series 8 a Ultra, po dávkách „a batch of data per second“ a jen s běžícím HealthKit workoutem [G45]. Pro živý počet je lepší nízká latence a podpora všech hodinek, proto `CMMotionManager`. Na pozadí data tečou, dokud běží `HKWorkoutSession` (vedený trénink ji má): WWDC16 713 ukazuje počítání švihů z 50 Hz device motion na pozadí během workoutu a varuje, že aplikace s vysokou zátěží CPU se pozastaví [G46]. Výpočet je pár filtrů na vzorek. *Jistota: vysoká u rychlostí (Apple), střední, že to platí beze změny na watchOS 10–26 (zdroj je z roku 2016).*

**Algoritmus (`RepCounter`).** Plán ví, který cvik je na řadě, takže se jen počítá. Inspirace: RecoFit počítá vrcholy a kontroluje je periodou opakování („autocorrelation-based period estimation combined with peak counting“) a upozorňuje na dvojitý vrchol u dřepu [G40, úryvek z PDF]. Tady je místo autokorelace minimální perioda a kontrola rozkmitu.

1. **Svislé zrychlení** = `userAcceleration · gravity / |gravity|`. Core Motion má `gravity` mířící dolů (hodinky na stole displejem nahoru: z = −1). Že `userAcceleration` má stejnou konvenci (zrychlení nahoru je pak kladné), je odvozené z převodní tabulky cizí knihovny, ne z textu Applu. Při opačném znaménku se počítá druhý konec každého opakování, počet zůstane. *Ověřit na hodinkách.*
2. **Posun zápěstí:** dvě dolní propusti (2–3 Hz podle cviku), horní propust 0,08 Hz proti posunu senzoru, pak dvakrát „děravá“ integrace se stejnou rohovou frekvencí. Výsledek je posun v metrech, zkreslený pásmovou propustí, ale s jedním hrbem na opakování a s velikostí podle rozsahu pohybu, ne podle tempa. Prvních 0,4 s série jen změří posun senzoru a filtry z něj začnou; jinak by se posun při dvojí integraci tvářil jako velký první pohyb.
3. **Body obratu** s hysterezí: obrat se uzná, až se posun vrátí aspoň o max(0,5 × minSwing; min(0,35 × typický rozkmit; 1,2 × minSwing)). Strop chrání před tím, aby velký první pohyb (zvednutí činek) schoval opakování po něm.
4. **Počítá se vzdálený konec** opakování: u dřepu a výpadu dno, u tlaku, přítahu, výstupu a skoku vrchol. Rozkmit = vzdálenost k obratu před a po něm, menší z obou (pásmová propust po každém opakování přestřelí). První opakování začíná z klidu, bere větší.
5. **Dva konce blíž než minPeriod** jsou jedno opakování (dvojitý vrchol u pauzy dole).
6. **Kontrola rozkmitu:** opakování se počítá, jen když je jeho rozkmit 0,5–1,45× typického rozkmitu série (dolní medián; u skoků 0,35–2,5×). Pod tím vypadne nedotažený pokus, nad tím zvednutí činek ze země a jejich odložení.
7. **Konec série:** vrchol v posledních 2 s před „Hotovo“ je ruka, která se zvedá k displeji, a nepočítá se. U profilů, které počítají dno: když hráč po posledním opakování chvíli stojí a pak zvedne ruku, filtry se usazují a zvednutí ruky z toho udělá mělké „dno“ (synteticky asi 0,6 × opakování). Poslední dno, které se pozná až v posledních 2 s a je menší než 0,8 × typický rozkmit, se proto nepočítá (D; profil `lowerBodyDown` má verzi 2, takže opravy staré verze se do pravidla důvěry nepočítají). Skutečné poslední opakování je zhruba stejně hluboké jako ostatní a zůstane. Živý počet může obojí na chvíli ukázat, konečný ne.
8. **Pauza** (držení činky mezi opakováními, výdech, změna strany) jen zastaví posun; nový obrat bez pohybu nevznikne.
9. **Pozastavený trénink:** dokud je vedený trénink pozastavený, vzorky se nepočítají.

**Profily** (`RepProfileID`, raw value je klíč pro katalog `GymExerciseInfo.countProfile`):

| Profil | Osa | Počítá | minSwing | minPeriod | Dolní propust | Rozkmit | Stav |
|---|---|---|---|---|---|---|---|
| `lowerBodyDown` | svislá | dno | 0,10 m | 1,2 s | 2 Hz | 0,5–1,45 | zapnuto (beta) |
| `lowerBodyUp` | svislá | vrchol | 0,10 m | 1,2 s | 2 Hz | 0,5–1,45 | zapnuto (beta) |
| `armsUp` | svislá | vrchol | 0,08 m | 0,9 s | 2,5 Hz | 0,5–1,45 | zapnuto (beta) |
| `jump` | svislá | vrchol | 0,20 m | 1,0 s | 3 Hz | 0,35–2,5 | zapnuto (beta) |
| `hops` | svislá | vrchol | 0,012 m | 0,25 s | 6 Hz (horní 0,5 Hz) | 0,5–1,45 | vypnuto: synteticky 82 % ±1 |
| `push` | hlavní osa pohybu (PCA v rámci hodinek) | první pohyb | 0,10 m | 1,0 s | 2,5 Hz | 0,5–1,45 | vypnuto: synteticky 42 % ±1 |
| `armsDown` | svislá | dno | 0,08 m | 0,9 s | 2,5 Hz | 0,5–1,45 | bez syntetiky, vypnuto |
| `calfRaise` | svislá | vrchol | 0,03 m | 0,8 s | 2,5 Hz | 0,5–1,45 | bez syntetiky, vypnuto |

**Které cviky se počítají** (`RepCountingCatalog`, dnešní výčet `Exercise`): dřep ve výpadu a bulharský dřep (`lowerBodyDown`), výstup na stupínek (`lowerBodyUp`), tlak nad hlavu (`armsUp`), výskok s protipohybem, výskok z dřepu, skok z místa, odraz do strany a skok na jedné noze (`jump`). Jen ve vedeném silovém tréninku (aktivita posilovna nebo střed), jen hlavní série s opakováními (ne rozcvička, výdrže, běhy) a vždy se štítkem „Beta“. Vše ostatní má ruční „Hotovo“ jako dřív.

Záměrně ne, i když §2.5 říká „ano“ nebo „možná“:
- `squat` v knihovně znamená dřep **nebo** mrtvý tah s trap bar činkou. Jeden začíná nahoře, druhý dole, a velká činka je „možná“ ([G42]: chyba 2,5 opakování).
- `benchPress` znamená bench **nebo** kliky. U kliku zůstává ruka na zemi a zápěstí se jen naklání. Totéž platí pro shyby (`chinUp`) a bradla: v §2.5 bych je z „ano“ přeřadil na „možná“ (D).
- `row` znamená přítah s jednoručkou, kladky **nebo** přítah pod hrazdou. U kladky jde ruka vodorovně, pod hrazdou se nehýbe; synteticky přítah kladky (2 cm svisle) napočítal 0–1 z 10. Počítat až v katalogu posilovny, kde je přítah s jednoručkou zvlášť.
- Pogo poskoky, Pallof press a rollout: jejich profily neprošly syntetickou laťkou (níže).
- Výpony, Nordic, kodaňský cvik: „možná“ v §2.5.

**Doporučené mapování pro katalog (§2.5, D):** `lowerBodyDown` pro dřepy s jednoručkami, výpady, bulharský dřep, rumunský tah; `lowerBodyUp` pro výstup; `armsUp` pro tlaky nad hlavu, přítahy, bicepsy, upažování, švih s kettlebellem; `armsDown` pro bench z horní polohy, stahování kladky, triceps na kladce; `jump` pro všechny jednotlivé skoky; `hops` pro poskoky; `push` pro Pallof, rollout, hod od prsou. Zapnout jen ty, jejichž profil je v `RepCountingCatalog.validated`.

**Syntetické série** (`RepSynth`, vlastní model, ne nahrávky). Zápěstí jede po trajektoriích s minimálním trhnutím. Hodinky jsou v náhodném natočení a při pohybu se otáčejí. Odhad gravity v Core Motion se plete o náhodně bloudící úhel (σ 1,5°, ve „hlučném“ scénáři 3°) a víc při rychlém otáčení; ta chyba prosakuje do `userAcceleration`. Šum 0,012 g (0,036 g), 50 Hz s rozptylem 1 ms a 1 % vypadlých vzorků. Před sérií přešlapování, na konci zvednutí ruky k displeji. Scénáře: rovnoměrná série; tempo ±35 % a poslední dvě opakování 2–2,8× pomalejší (únava); pauza 5–10 s mezi opakováními; výdrž 1,5–2,5 s v krajní poloze; nedotažený pokus na 30 % (nepočítá se) a mělké opakování na 70 % (počítá se); zvednutí činek ze země a odložení; hluk; spouštění 3 s; 2–3,5 s klidu po poslední sérii, než ruka jde k displeji. U jednostranných cviků polovina sérií obě strany s přechodem.

Výsledek (25 sérií na scénář):

| Profil | Sérií | Přesně | ±1 | Průměrná chyba | Navíc / chybí | Nejslabší scénář |
|---|---|---|---|---|---|---|
| `lowerBodyDown` (výpady, bulharský dřep) | 225 | 88 % | 100 % | 0,12 | 8 / 18 | zvedání činek: 72 % přesně |
| `lowerBodyUp` (výstup) | 225 | 96 % | 100 % | 0,04 | 6 / 3 | zvedání činek: 68 % přesně |
| `armsUp` (tlak, přítah) | 225 | 92 % | 98,7 % | 0,10 | 16 / 3 | zvedání činek a nadhoz na ramena: 88 % ±1, 32 % přesně |
| `jump` (skoky) | 125 | 94 % | 99,2 % | 0,06 | 7 / 0 | hluk: 96 % ±1 |
| `hops` (poskoky) | 100 | 31 % | 82 % | 0,89 | 60 / 9 | tempo: 64 % ±1 → **vypnuto** |
| `push` (Pallof, rollout) | 175 | 13 % | 42 % | 2,74 | 10 / 142 | výdrž na konci: 20 % ±1 → **vypnuto** |

Chyby zapnutých profilů jsou hlavně +1 u zvedání a odkládání činek a u skoků v hluku. Poskoky (rychlé a malé) přičítají přešlapování. Tlak po hlavní ose ztrácí osu při změně strany a v pauzách.

Laťka z §4.3 (±1 v ≥ 90 % sérií) je pro zapnuté profily test (`RepCounterBenchmarkTests`), takže změna, která ji na syntetice shodí, neprojde.

**Co z toho plyne.** Syntetika ukazuje, že algoritmus zvládá jevy, které jsem namodeloval. Neukazuje, že zvládne skutečné zápěstí. Skutečná posilovna bude horší: Oberhofer 2021 naměřil s komerční aplikací chybu 1,4–2,6 opakování na sérii [G42]. *Jistota, že na hodinkách projde laťkou: nízká až střední, dokud nejsou nahrávky.*

**Na hodinkách.**
- Během silové série počítaného cviku je místo předepsaných opakování velké živé číslo, „z 12“ a štítek „Beta“. Jednostranná série se počítá za obě strany dohromady („obě strany“). VoiceOver každé nové opakování ohlásí („5 z 12“).
- Po „Hotovo“ hned naskočí obrazovka „Opakování“: číslo, korunkou opravit (i VoiceOver přejetím), „Uložit“ (i dvojím klepnutím prstů). Pauza mezi sériemi mezitím běží a obrazovka ukazuje, kolik zbývá. Po poslední sérii přijde před otázkou na úsilí.
- Když hráč nepotvrdí a jde dál, platí napočítané číslo. Do pravidla důvěry se nezapočítá a nahrávka ho označí jako nepotvrzené.
- **Pravidlo důvěry** (§4.5): oprava o 2 a víc ve 3 z posledních 5 sérií cviku počítání u cviku vypne. Hodinky pak u série napíšou proč. Klíč je cvik + verze profilu, takže přeladěný profil začne znovu. Znovuzapnutí ručně zatím nejde.
- Počty a opravy zatím nejdou do iPhonu. Patří do `LoggedSet` z fáze 2 (§6.4), kterou staví jiná větev.

**Nahrávky pro ladění.** V Nastavení iPhonu sekce „Beta: počítání opakování“, přepínač „Pomoct vylepšit počítání opakování“, **výchozí vypnuto**, protože tvoje rozhodnutí 10 (§6.6) zatím nepadlo. Když ho zapneš, hodinky u každé spočítané série uloží pohyb (50 Hz `userAcceleration`, `gravity`, `rotationRate`), napočítané a potvrzené číslo, cvik, profil a ruku. Odhad: binárně do 20 B na vzorek, v JSON (base64) asi 40 kB na 40s sérii. Po tréninku jde jeden soubor do iPhonu (WatchConnectivity), ten ho uloží do Application Support. Ven se dostane jen ručně přes „Připravit všechny nahrávky ke sdílení“ (existující export se souhlasem) a smaže ho „Smazat všechna data“. Bez přepínače z hodinek nic neodchází.

**Co ověří jen skutečné hodinky** (patří do kontrolního seznamu v ROADMAP):
1. Znaménko `userAcceleration`: počítá se dno dřepu a vrchol tlaku, ne naopak? Počet by se lišit neměl, čas přičtení ano.
2. Že `CMMotionManager` dává 50 Hz i se zhasnutým displejem během vedeného tréninku a jak nepravidelně.
3. Skutečný šum a chyba gravity při otáčení zápěstí (model: 1,5°, resp. 3°).
4. Přesnost na tvých sériích po cvicích: laťka ±1 v ≥ 90 % sérií. Do té doby „Beta“.
5. Skutečné tvary okolo série: zvedání a odkládání činek, chůze ke stojanu, ruka k displeji před „Hotovo“.
6. Skoky: jak moc přehluší švih paží dopad.
7. Spotřeba baterie (Apple ji neuvádí, §4.6).
8. Ovládání korunkou a dvojím klepnutím na malých hodinkách.

**Rozhodnutí pro tebe:**
1. Rozhodnutí 10: smí se přepínač nahrávek zapnout (zatím vypnuto)?
2. Mají potvrzené počty jít do iPhonu už teď, nebo až s fází 2 (`LoggedSet`)?
3. Má jít vypnuté počítání u cviku znovu zapnout ručně (např. v nastavení cviku)?
4. Shyby, kliky a bradla přeřadit v §2.5 z „ano“ na „možná“ (ruka se nehýbe)?

---

## 5. Animace cviků

### 5.1 Možnosti

| Možnost | Co to je | Licence (ověřeno 30. 11. 2026) | Cena | Plusy | Minusy |
|---|---|---|---|---|---|
| **A. Vlastní 2D postavička** | 2–4 klíčové pózy na cvik, plynulý přechod v SwiftUI `Canvas` + `TimelineView` | naše | čas na tvorbu | žádné riziko; pár set bajtů na cvik; tempo z předpisu (3 s dolů); tmavý režim; zvýraznění svalů; stejná kostra se hodí pro kameru (#296) | jednodušší vzhled; cviky zepředu (výpad do strany, Pallof) potřebují druhý pohled; ruce a úchop jen naznačené |
| B. free-exercise-db | 800+ cviků v JSON, 2 fotky na cvik | data: Unlicense („This is free and unencumbered software released into the public domain.“); **fotky neznámého původu** | zdarma | dobrá metadata (svaly, vybavení, mechanika, úroveň) | autor: „I actually have no idea where the images are from or if they are royalty free so usage would be at your own risk“; původní dataset: obrázky „scrapped off the internet“ a „would advise against using them in comercial projects“ [G50, G51] |
| C. wger | otevřená databáze cviků | kód AGPL 3+; data cviků „CC-BY-SA 3.0“; obrázky podle obrázku (CC-BY-SA 3, CC-BY-SA 4, CC-BY 4, CC0); celkem 395 obrázků, mnohé od Everkinetic [G52] | zdarma | čistá licence u dat | jen statické obrázky; sdílení stejnou licencí; povinné uvedení autorů u každého obrázku; u CC BY-SA stejná otázka DRM jako u D |
| D. Everkinetic data | čárové kresby, začátek a konec pohybu | „Attribution-ShareAlike 4.0 International“ [G53] | zdarma | pěkný jednotný styl | jen 2 pózy; CC BY-SA 4.0 zakazuje technická opatření, která omezují práva příjemce [G54]; jak to sedí na DRM App Store, musí posoudit právník (LI) |
| E. ExerciseDB / AscendAPI | GIFy, 1 500+ cviků (V1), 11 000+ (V2) | V1 zdarma: „Non-commercial use only • Attribution required“; zakázáno „Commercial products, SaaS platforms, or any monetised use without a paid plan via RapidAPI“ [G55] | placené plány jen přes RapidAPI, ceny jsem neviděl | hodně cviků | API přes síť; nekomerční licence; nízké rozlišení (180p); nejistá cena |
| F. VectorFit Exercises | Lottie animace | „Unlimited own products and brands. No audience or revenue limits.“; soubory lze „bundled in an app“ [G56] | 1,60 USD/animace; celá knihovna 1 631 animací 1 299 USD jednorázově | realistické, profesionální | cena; cizí styl; potřeba přehrávač Lottie (lottie-ios, licence Apache 2.0, znovu neověřeno); nejde řídit tempo podle předpisu |
| G. GymVisual | GIFy a videa | podle úryvku z jejich webu „royalty-free“; plné podmínky jsem nečetl (stránka mi vrátila 403) [G57] | GIF 3,60 USD (1–9 ks), 0,90 USD (10+); video 10 / 6 USD | levné po kusech | velikost souborů; nejisté podmínky; cizí styl |
| H. RepDB | 728 cviků, 571 animovaných | podle stránky prodejce komerční licence za 499 USD jednorázově, vzorek 30 cviků CC BY-NC 4.0 [G58] | 499 USD | | jen přes vyhledávání, stránku jsem neotevřel |

### 5.2 Doporučení

**Možnost A, vlastní postavička.** Optimalizuji na: nulové licenční riziko, soulad se stylem aplikace, malou velikost, offline, a znovupoužití pro kontrolu kamerou (#296). Obětuji: realistický vzhled a čas na tvorbu.

Jak (D):
- **Kostra:** klouby jako `PoseJoint` ze `SprintTechnique.swift` plus lokty a zápěstí (Vision je zná). Pohled z boku jako výchozí, zepředu pro cviky do strany a rotace.
- **Klíčové pózy:** úhly kloubů nebo poloha normalizovaná na výšku těla. 2–4 pózy na cvik a časy přechodů z tempa (dřep: stoj → dole za 2 s → stoj za 1 s → pauza 0,5 s).
- **Vybavení:** jednoduché tvary připnuté ke kloubu: činka na ramenou nebo v zápěstích, jednoručky, lavička, bedna, hrazda.
- **Vykreslení:** `TimelineView(.animation)` + `Canvas`, jako už kreslí `TechniqueViews.swift`. Zvýrazněné hlavní svaly barvou segmentu.
- **Tvorba:** vývojářský nástroj, kde se pózy nastaví tažením kloubů. Nebo Martin natočí cvik, existující `VideoPoseReader` (Vision) vytáhne klouby a vyberou se 2–4 snímky. Video zůstane v telefonu, do aplikace jde jen pár čísel.
- **Přístupnost:** se „Snížit pohyb“ ukázat začátek a konec vedle sebe. VoiceOver čte 3–4 krátké pokyny.
- **Velikost:** JSON v balíčku aplikace, žádné stahování.

Pojistka: když postavička u složitých cviků (přemístění, švih) nebude srozumitelná, dokoupit jen tyto cviky z F (po 1,60 USD). Rozhodnutí pro Martina.

Open data (B, C) lze použít jako **inspiraci pro texty a metadata**. Obrázky z B nepoužívat vůbec. Obrázky z C a D jen po právním posouzení CC BY-SA.

---

## 6. Návrh pro aplikaci

### 6.1 Datový model (náčrt, AppCore)

```swift
enum MovementPattern: String, Codable { case squat, kneeExtension, hinge, singleLeg, kneeFlexion, adduction, abduction,
    calf, jump, horizontalPush, verticalPush, horizontalPull, verticalPull, shoulderIsolation, elbow,
    antiExtension, antiRotation, antiLateralFlexion, rotation, `throw`, carry, hipFlexion, fullBody }
enum GymPart: String, Codable { case legs, core, chest, back, shoulders, arms, fullBody }
enum GymVariant: String, Codable { case strength, power, isometric, hypertrophy }
enum Mechanics: String, Codable { case compound, isolation }
enum GymEquipment: String, Codable { case barbell, trapBar, dumbbell, kettlebell, machine, cable, bodyweight, band,
    medicineBall, bench, box, pullUpBar, dipBars, sled, ball, wheel, anchor }
enum RepCounting: String, Codable { case yes, maybe, no, timer }
enum LoadKind: String, Codable { case external, bodyweight, time, distance }

struct GymExerciseInfo {               // one row of §2.5; names via L10n in 6 languages
    var id: Exercise                    // extend the existing enum, no second enum
    var family: String
    var pattern: MovementPattern
    var parts: [GymPart]                // first = primary
    var mechanics: Mechanics
    var variants: Set<GymVariant>
    var equipment: Set<GymEquipment>
    var difficulty: Int                 // 1...3
    var regions: Set<BodyRegion>        // for the existing sore-region gate only
    var unilateral: Bool
    var load: LoadKind
    var counting: RepCounting
    var countProfile: RepProfileID?
    var clip: PoseClipID?
}

struct PlannedSet { var reps: ClosedRange<Int>?; var seconds: Int?; var loadKg: Double?; var rir: ClosedRange<Int>?; var rest: Int }
struct PlannedExercise { var exercise: Exercise; var modifiers: [ExecutionModifier]; var sets: [PlannedSet] }
struct GymSessionPlan { var part: [GymPart]; var variant: GymVariant; var mechanics: Mechanics?; var exercises: [PlannedExercise]
                        var template: WorkoutID? }   // S1, S2, S6, S7, S8, C2 when started from the library

enum SetRating: String, Codable { case easy, right, hard }
struct LoggedSet: Codable { var exercise: Exercise; var index: Int; var loadKg: Double?; var reps: Int?; var seconds: Int?
                            var rating: SetRating?; var counted: Int?; var source: Source; var at: Date }   // source: watch, corrected, manual
struct ExerciseState: Codable { var e1RM: Double?; var lastWorkingLoad: [String: Double]  // per rep range
                                var topOfRangeStreak: Int; var disliked: Bool; var favourite: Bool; var lastDone: Date? }
struct GymPlace: Codable { var name: String; var equipment: Set<GymEquipment>; var dumbbells: [Double]; var plateStepKg: Double; var machineStepKg: Double }
```

- Úložiště jako ostatní deníky na iPhonu, sekce v záloze. Nic na server.
- Jeden výčet `Exercise` (už existuje, má překlady). Nový katalog k němu jen přidá informace. Druhý výčet cviků by se rozjel.
- Engine návrhu váhy (§3.5–3.6) v AppCore. Běží stejně na iPhonu i na hodinkách.

### 6.2 Obrazovky

1. **Posilovna (domov).** Dnešní stav z `WorkoutPlanner`: „Nohy dnes ano“ nebo „Nohy až ve čtvrtek (3 dny do zápasu), horní polovina ano“. Rychlý start šablon S1, S2, S6, S7, S8, C2. Tlačítko „Sestavit trénink“.
2. **Sestavení setu.** Partie (čipy: Nohy, Střed, Prsa, Záda, Ramena, Paže, Celé tělo) → varianta (Silově / Dynamicky / Izometricky, volitelně Objem) → Vícekloubové / Izolované / Mix → místo (Posilovna / Doma s jednoručkami / Bez vybavení, pamatuje si). Pod tím hotový seznam 4–6 cviků: náhled animace, série × opakování × váha, tlačítko „Vyměnit“, odebrat, přesunout, „Přidat cvik“. Nahoře třída setu a co z ní plyne („Těžké nohy: nejdřív MD-3“).
3. **Vyměnit.** „Místo: Výpad vpřed“. Skupina „Stejný pohyb, jiné provedení“, skupina „Stejná partie, jiný pohyb“. Ikony: obtížnost, vybavení, hodinky počítají. Akce „Tenhle cvik už nenabízet“.
4. **Detail cviku.** Animace (přehrát, zpomalit, otočit pohled, když je), 3–4 pokyny, časté chyby, hlavní svaly. Žádná zdravotní tvrzení.
5. **Během tréninku (iPhone).** Cvik, série n z N, **navržená váha velkým číslem** s krokovačem po krocích vybavení, cílová opakování, odpočet pauzy. Po sérii: opakování (předvyplněná) a tři tlačítka Lehké / Akorát / Těžké. Další série se hned přepočítá a ukáže proč („+2,5 kg, minulá série byla lehká“). Změna váhy a oprava minulých sérií kdykoli.
6. **Na konci.** Celkové úsilí (RPE 1–10, jako dnes), délka, souhrn. Jde do deníku jako dnes (`ActivityLogEntry`), takže zátěž a únava fungují beze změny.
7. **Historie.** Seznam tréninků. U cviku graf pracovní váhy (a odhadu e1RM jako pásma), poslední série, osobní rekordy na počet opakování.

### 6.3 Napojení na pravidla a plánování

- **Třída setu se počítá z obsahu** (D):
  - jakýkoli cvik se vzorem nohou (`squat`, `hinge`, `singleLeg`, `kneeFlexion`, `jump`, `fullBody`) ve variantě S nebo D → `hardNeuromuscular`; převaha skoků → kategorie `plyometrics`, jinak `lowerStrength`;
  - jen izometrie nohou s nízkým objemem → podle Martinova rozhodnutí `lowLeg` nebo `hardNeuromuscular`;
  - jen horní polovina a paže → `lowLeg`, `upperBody`;
  - jen střed → `lowLeg`, `core`;
  - `regions` = sjednocení oblastí cviků; okno a pravidlo týmového dne podle §1.3.
- **Vyhodnocení:** z toho poskládat hodnotu `Workout` (je to struct) a pustit ji přes stávající `WorkoutRules.evaluate`. Celá rozhodovací tabulka (zápas, připravenost, únava, série těžkých dnů, týdenní limity, nové excentrické cviky) tak platí beze změny.
- **Deník:** dnes `WorkoutHistory.category` a `isHard` hledají třídu podle `WorkoutID` v katalogu. Vlastní set potřebuje třídu a kategorii uloženou přímo v záznamu (nové pole v `ActivityLogEntry`). Nordic a kodaňský cvik uvnitř vlastního setu by měly počítat do jejich progrese a fáze (build-up / údržba).
- **Týdenní limity:** nohy do `lowerStrength` (1 týdně v sezóně, 2 při T ≤ 1 nebo cíli), skoky do `plyometrics`, horní polovina do `upperBody`, střed podle `weeklyMax`. Celé tělo s nohama = týdenní silový trénink nohou.
- **Bolest (důležité):** set, jehož cvik zatěžuje bolestivou oblast, se zablokuje celý, jako dnes (`WorkoutBlock.sore`). Obrazovka nabídne stávající `alternatives` (jiné aktivity), ne „cvik šetrný ke koleni“. Seznam výměny nikdy nebere bolest jako filtr. Hráč může cvik sám vyměnit nebo odebrat ze svého důvodu. Důvod: výběr cviků podle toho, co bolí, by aplikaci velmi pravděpodobně udělal zdravotnickým prostředkem (PAIN_LOG.md, MDCG 2019-11). *Právní výklad (LI), potvrdit.*
- **Únava a plán týdne:** těžký set nohou je těžký den pro `hardDayStreak` jako dnes. Navržené umístění („po týmovém tréninku ve středu“) přebírá `ActivitySuggester` a PLANNING R5.
- **Formulace:** podle WORKOUTS.md §6. Žádné „předchází zraněním“. U Nordic a kodaňského cviku jen schválené věty.

### 6.4 Co jde na hodinky

- `GuidedPlan` už posílá posilovnu (`GuidedPlan.supports` vylučuje jen plavání). Rozšířit `GuidedStep` o: id cviku z katalogu, váhu v kg, cílové RIR, profil počítání. Krátké klíče jako dnes (`"kg"`, `"ri"`, `"cp"`). Starší hodinky neznámé klíče ignorují.
- Hodinky ukazují: cvik, série, **váhu**, cíl, živý počet (když jde), pauzu s odpočtem a klepnutím.
- Po sérii: počet s opravou korunkou, tři tlačítka hodnocení, korunkou změna váhy pro další sérii. Další váhu spočítá stejný engine z AppCore přímo na hodinkách, bez telefonu.
- `GuidedResult` dostane `sets: [LoggedSet]`. Zbytek (minuty, úsilí, splněno / přeskočeno) zůstane, takže deník funguje jako dnes.
- `GuidedCheckpoint` ukládá i hotové série, aby se po pádu nebo vybité baterii nic neztratilo.

### 6.5 Fáze

| Fáze | Obsah | Issues | Velikost (odhad, D) |
|---|---|---|---|
| 1 | Katalog v1 (asi 40 cviků: nohy, střed, horní polovina, vše z dnešních šablon), sestavení setu, výměna, zápis váhy, opakování a hodnocení na iPhonu, engine návrhu váhy (kalibrace, další série, další trénink), třída setu pro `WorkoutRules`, jednoduchá historie. Názvy v 6 jazycích, testy v AppCore. | #291, #292, #293 | velká |
| 2 | Hodinky bez počítání: váhy v plánu, hodnocení a změna váhy na hodinkách, výsledek se sériemi zpět. | #293 | střední |
| 3 | Animace: kreslení kostry, formát pózy, nástroj na tvorbu, 40 klipů. Může běžet souběžně s fází 1. | #294 | střední až velká |
| 4 | Počítání: režim nahrávání sérií, detektor v AppCore s testy na nahrávkách, profily pro cviky „ano“, oprava, automatické vypnutí. Zapnout jen cviky, které projdou testem (±1 v ≥ 90 % sérií). | #295 | velká |
| 5 | Katalog na 97, dynamika a izometrie doladit, grafy, profily posiloven (jednoručky, kotouče). | #291, #292 | střední |
| později | Kontrola provedení kamerou se stejnou kostrou. | #296 | — |

### 6.6 Rozhodnutí pro Martina

1. **Animace:** vlastní postavička (doporučuji), nebo knihovna Lottie za ~1 299 USD, nebo mix (postavička + dokoupené složité cviky)?
2. **Izometrie nohou blízko zápasu:** smí nízký objem (výdrže) na MD-2 jako `lowLeg`, nebo držet MD-3 jako ostatní nohy? **Rozhodnuto 4. 12. 2026 (G2):** ano, izometrie nohou na MD-2 (i MD+2) jako lehké nohy; ostatní práce nohou dál MD-3 a MD+3. Kodaňská výdrž v setu se dál řídí svým programem.
3. **Objemová varianta (svaly):** ukazovat vždy, jen mimo sezónu, nebo vůbec?
4. **Hodnocení:** jen tři tlačítka, nebo i volitelná otázka „kolik by ještě šlo?“ u „lehké“? Zapisovat opakování vždy?
5. **Olympijské zvedání** (přemístění z visu): skrýt, nebo nabízet s varováním?
6. **Rameno v `BodyRegion`:** přidat oblast „rameno“ do deníku bolesti a do brány? (Mění deník bolesti, šest jazyků, testy zakázaných slov.)
7. **Limity u vlastních setů:** blokovat přesně jako knihovnu, nebo jen varovat („Tento týden už nohy byly“)?
8. **Bolest a výměna:** potvrdit, že výměna nikdy nebere ohled na bolest (doporučuji kvůli MDR).
9. **Jednotky:** jen kg, nebo i lb?
10. **Nahrávky pohybu na ladění počítání:** smím připravit režim nahrávání tvých sérií (data jen v zařízení, export jen ručně)?
11. **Plný set nohou s Nordic a kodaňským cvikem:** má se počítat i do jejich vlastního týdenního limitu a progrese?
12. **Open data:** souhlas, že obrázky z free-exercise-db nepoužijeme vůbec a CC BY-SA obrázky jen po právní kontrole?
13. **Týdenní limit horní poloviny:** set je zatím jedna partie, takže prsa, záda a ramena jsou tři sety. Prsa a záda ve stejný den už aplikace pustí, ale týdenní limit horní poloviny (2 tréninky jako S8) platí pro všechny partie dohromady: po prsou a zádech v týdnu už ramena nejdou. Doporučuji (D, návrh aplikace) počítat do limitu den, ne set (dvě partie v jeden den = jeden trénink horní poloviny), dokud aplikace neumí spojit partie do jednoho setu (§2.6). **Rozhodnuto 4. 12. 2026 (G15):** limit počítá dny, ne sety.
14. **Váha během tréninku pro VoiceOver (#384):** krokovač váhy je teď jeden nastavitelný prvek (přejetí nahoru/dolů, čte se v kg). Pro VoiceOver je to rychlejší, ale Ovládání hlasem (Voice Control) už nevidí tlačítka − a + zvlášť. Alternativa: nechat dvě tlačítka s popisky „Lehčí“ / „Těžší“ (nové texty v 6 jazycích). Zdroj nedoporučuje. Můj návrh: nechat dvě tlačítka s popisky, protože jeden prvek bere Voice Control možnost, kterou dřív měl. **Rozhodnuto 4. 12. 2026 (G19):** dvě tlačítka „Lehčí“ / „Těžší“, každé s aktuální váhou; váha sama se čte jako „Pracovní váha“.
15. **Hlášení opakování na hodinkách (#384):** s VoiceOverem hodinky ohlásí každé nové opakování („5 z 12“). U rychlých sérií to může být upovídané. Možnosti: každé opakování · jen každé páté a poslední · jen konec série. Zdroj nedoporučuje. Můj návrh: nechat každé opakování (hráč s VoiceOverem jinak počet nezjistí), změnit až podle zkušenosti.

---

## 7. Co jsem neověřil a nejistoty

- **Fotbalová evidence pro amatéry** je slabá. Jediná amatérská RCT silového tréninku v sezóně je malá (n = 16) [G20]. Ostatní dávky jsou převzaté z profesionálů, mládeže nebo jiných sportů.
- **Izometrie:** čísla z Lum & Barbosa jsou v „% maxima“. Bez měřiče síly je převádím na slova a čas (D).
- **Kalibrace prvního tréninku** (startovní váhy, +20 / −15 %, 4 náběhové série) je můj návrh. Žádná studie ji netestovala.
- **Mapování tlačítek na RIR** (4 / 2 / 0,5) je D. Přesnost odhadu RIR je velmi rozdílná mezi studiemi (I² 97,9 %) [G27].
- **Brzycki a Epley:** původní zdroje vzorců jsem neotevřel. Vzorce jsou běžně citované. LeSuer 1997 znám jen z abstraktu; čísla „9–14 %“ podcenění tahu jsou sekundární, proto je v textu nepoužívám.
- **Počítání opakování:** hodnocení „ano / možná / ne“ u většiny cviků je odvozené. Reálně testované jsou jen bench, dřep a tah na Apple Watch [G42]. Spotřebu baterie neznám.
- **Seznam 13 cviků RecoFit** mám ze sekundárního shrnutí. Úryvek o chybách LEAN je sekundární.
- **Licence:** stránku ExerciseDB V1 (vykreslovaná JavaScriptem) jsem četl jen přes výtah vyhledávače. GymVisual mi vrátil 403, ceny jsou z výtahu. RepDB a Exercise Animatic jsem neotevřel. Licenci lottie-ios jsem znovu neověřoval. Vztah CC BY-SA a DRM v App Store je otázka pro právníka.
- **Deload:** studie Coleman 2024 testovala úplnou pauzu, ne lehčí týden. Na náš „lehčí 4. týden“ ji nelze přímo použít.
- **`wristLocation`** a chování `CMMotionManager` během `HKWorkoutSession` u posilovny ověřit na zařízení.

---

## 8. Zdroje

Značka v hranatých závorkách říká, co jsem četl. „Převzato“ = z WORKOUTS.md nebo PLANNING.md, v této relaci neotevřeno.

**Fotbal a síla**
- [G1] Helgerud J, Rodas G, Kemi OJ, Hoff J. 2011. Strength and endurance in elite football players. Int J Sports Med 32(9):677–682. https://doi.org/10.1055/s-0031-1275742 [převzato]
- [G2] Rønnestad BR, Nymark BS, Raastad T. 2011. Effects of in-season strength maintenance training frequency in professional soccer players. J Strength Cond Res 25(10):2653–2660. https://doi.org/10.1519/JSC.0b013e31822dcd96 [převzato]
- [G3] Spiering BA, Mujika I, Sharp MA, Foulis SA. 2021. Maintaining physical performance: the minimal dose of exercise needed to preserve endurance and strength over time. J Strength Cond Res 35(5):1449–1458. https://doi.org/10.1519/JSC.0000000000003964 [převzato]
- [G4] Silva JR, Nassis GP, Rebelo A. 2015. Strength training in soccer with a specific focus on highly trained players. Sports Med Open 1:17. https://doi.org/10.1186/s40798-015-0006-z [převzato]
- [G5] Wisløff U, Castagna C, Helgerud J, Jones R, Hoff J. 2004. Strong correlation of maximal squat strength with sprint performance and vertical jump height in elite soccer players. Br J Sports Med 38(3):285–288. https://doi.org/10.1136/bjsm.2002.002071 [převzato]
- [G6] Nicholson B, Dinsdale A, Jones B, Till K. 2021. The training of short distance sprint performance in football code athletes: a systematic review and meta-analysis. Sports Med 51(6):1179–1207. https://doi.org/10.1007/s40279-020-01372-y [převzato]
- [G7] van der Horst N, et al. 2015. Am J Sports Med 43(6):1316–1323. https://doi.org/10.1177/0363546515574057 ; Impellizzeri FM, McCall A, van Smeden M. 2021. J Clin Epidemiol 140:111–124. https://doi.org/10.1016/j.jclinepi.2021.09.007 ; Cuthbert M, et al. 2020. Sports Med 50(1):83–99. https://doi.org/10.1007/s40279-019-01178-7 [převzato]
- [G8] Harøy J, et al. 2019. The Adductor Strengthening Programme prevents groin problems among male football players: a cluster-randomised controlled trial. Br J Sports Med 53(3):150–157. https://doi.org/10.1136/bjsports-2017-098937 [převzato]
- [G9] van de Hoef PA, et al. 2020. Int J Sports Physiol Perform 15(1):3–17. https://doi.org/10.1123/ijspp.2019-0565 ; Ramirez-Campillo R, et al. 2022. Programming plyometric-jump training in soccer: a review. Sports 10(6):94. https://doi.org/10.3390/sports10060094 [převzato]
- [G10] Speirs DE, Bennett MA, Finn CV, Turner AP. 2016. Unilateral vs. bilateral squat training for strength, sprints, and agility in academy rugby players. J Strength Cond Res 30(2):386–392. https://doi.org/10.1519/JSC.0000000000001096 [převzato]
- [G11] Lauersen JB, et al. 2014. Br J Sports Med 48(11):871–877. https://doi.org/10.1136/bjsports-2013-092538 ; Lauersen JB, Andersen TE, Andersen LB. 2018. Br J Sports Med 52(24):1557–1563. https://doi.org/10.1136/bjsports-2018-099078 [převzato]
- [G12] Silva JR, et al. 2018. Acute and residual soccer match-related fatigue: a systematic review and meta-analysis. Sports Med 48(3):539–583. https://doi.org/10.1007/s40279-017-0798-8 [převzato]
- [G13] Wilson JM, et al. 2012. Concurrent training: a meta-analysis examining interference of aerobic and resistance exercises. J Strength Cond Res 26(8):2293–2307. https://doi.org/10.1519/JSC.0b013e31823a3e2d [převzato]
- [G14] Robineau J, et al. 2016. Specific training effects of concurrent aerobic and strength exercises depend on recovery duration. J Strength Cond Res 30(3):672–683. https://doi.org/10.1519/JSC.0000000000000798 [převzato]
- [G15] Reed CA, Ford KR, Myer GD, Hewett TE. 2012. The effects of isolated and integrated 'core stability' training on athletic performance measures. Sports Med 42(8):697–706. https://doi.org/10.2165/11633450-000000000-00000 [převzato]
- [G16] Bull FC, et al. 2020. World Health Organization 2020 guidelines on physical activity and sedentary behaviour. Br J Sports Med 54(24):1451–1462. https://doi.org/10.1136/bjsports-2020-102955 [převzato]
- [G20] Faude O, Roth R, Di Giovine D, Zahner L, Donath L. 2013. Combined strength and power training in high-level amateur football during the competitive season: a randomised-controlled trial. J Sports Sci 31(13):1460–1467. https://doi.org/10.1080/02640414.2013.796065 [abstrakt, Europe PMC]
- [G21] Schumann M, Feuerbacher JF, Sünkeler M, Freitag N, et al. 2022. Compatibility of concurrent aerobic and strength training for skeletal muscle size and function: an updated systematic review and meta-analysis. Sports Med 52(3):601–612. https://doi.org/10.1007/s40279-021-01587-7 [abstrakt přes vyhledávání, metadata Crossref]

**Předpis a progrese**
- [G22] Ratamess NA, Alvar BA, Evetoch TK, Housh TJ, Kibler WB, Kraemer WJ, Triplett NT (ACSM). 2009. American College of Sports Medicine position stand. Progression models in resistance training for healthy adults. Med Sci Sports Exerc 41(3):687–708. https://doi.org/10.1249/MSS.0b013e3181915670 [plný text PDF, souhrn a doporučení]
- [G23] Lum D, Barbosa TM. 2019. Brief review: effects of isometric strength training on strength and dynamic performance. Int J Sports Med 40(6):363–375. https://doi.org/10.1055/a-0863-4539 [abstrakt, Europe PMC]
- [G24] Oranchuk DJ, Storey AG, Nelson AR, Cronin JB. 2019. Isometric training and long-term adaptations: effects of muscle length, intensity, and intent: a systematic review. Scand J Med Sci Sports 29(4):484–503. https://doi.org/10.1111/sms.13375 [abstrakt, Europe PMC]
- [G25] Zourdos MC, Klemp A, Dolan C, et al. 2016. Novel resistance training-specific rating of perceived exertion scale measuring repetitions in reserve. J Strength Cond Res 30(1):267–275. https://doi.org/10.1519/JSC.0000000000001049 [abstrakt přes vyhledávání]
- [G26] Helms ER, Byrnes RK, Cooke DM, et al. 2018. RPE vs. percentage 1RM loading in periodized programs matched for sets and repetitions. Front Physiol 9:247. https://doi.org/10.3389/fphys.2018.00247 [abstrakt a úryvky přes vyhledávání]
- [G27] Halperin I, Malleron T, Har-Nir I, et al. 2022. Accuracy in predicting repetitions to task failure in resistance exercise: a scoping review and exploratory meta-analysis. Sports Med 52:377–390. https://doi.org/10.1007/s40279-021-01559-x [abstrakt přes vyhledávání, metadata Crossref]
- [G28] Graham T, Cleather DJ. 2021. Autoregulation by "repetitions in reserve" leads to greater improvements in strength over a 12-week training program than fixed loading. J Strength Cond Res 35(9):2451–2456. https://doi.org/10.1519/JSC.0000000000003164 [abstrakt přes vyhledávání, metadata Crossref]
- [G29] Hickmott LM, Chilibeck PD, Shaw KA, Butcher SJ. 2022. The effect of load and volume autoregulation on muscular strength and hypertrophy: a systematic review and meta-analysis. Sports Med Open 8:9. https://doi.org/10.1186/s40798-021-00404-9 [abstrakt, Crossref]
- [G30] Mann JB, Thyfault JP, Ivey PA, Sayers SP. 2010. The effect of autoregulatory progressive resistance exercise vs. linear periodization on strength improvement in college athletes. J Strength Cond Res 24(7):1718–1723. https://doi.org/10.1519/JSC.0b013e3181def4a6 [abstrakt, Europe PMC; tabulku úprav jsem neviděl, proto ji nepoužívám]
- [G31] LeSuer DA, McCormick JH, Mayhew JL, Wasserstein RL, Arnold MD. 1997. The accuracy of prediction equations for estimating 1-RM performance in the bench press, squat, and deadlift. J Strength Cond Res 11(4):211–213. [abstrakt přes vyhledávání]
- [G32] Reynolds JM, Gordon TJ, Robergs RA. 2006. Prediction of one repetition maximum strength from multiple repetition maximum testing and anthropometry. J Strength Cond Res 20(3):584–592. https://doi.org/10.1519/R-15304.1 [abstrakt, Europe PMC]
- [G33] Epley B. 1985. Poundage chart. Boyd Epley Workout, Lincoln, NE; Brzycki M. 1993. Strength testing: predicting a one-rep max from reps-to-fatigue. J Phys Educ Recreat Dance 64(1):88–90. [neotevřeno, vzorce běžně citované]
- [G34] Coleman M, Burke R, Augustin F, et al. 2024. Gaining more from doing less? The effects of a one-week deload period during supervised resistance training on muscular adaptations. PeerJ 12:e16777. https://doi.org/10.7717/peerj.16777 [abstrakt, Crossref]
- [G35] Bell L, Strafford BW, Coleman M, Androulakis Korakakis P, Nolan D. 2023. Integrating deloading into strength and physique sports training programmes: an international Delphi consensus approach. Sports Med Open 9:87. https://doi.org/10.1186/s40798-023-00633-0 [metadata a shrnutí přes vyhledávání]
- [G36] Keogh JWL, Winwood PW. 2017. The epidemiology of injuries across the weight-training sports. Sports Med 47(3):479–501. https://doi.org/10.1007/s40279-016-0575-0 [abstrakt přes vyhledávání]
- [G47] Schumann M, Feuerbacher JF, Sünkeler M, Freitag N, Rønnestad BR, Doma K, et al. 2022. Compatibility of concurrent aerobic and strength training for skeletal muscle size and function: an updated systematic review and meta-analysis. Sports Med. https://doi.org/10.1007/s40279-021-01587-7 [abstrakt]
- [G48] Faude O, Roth R, Di Giovine D, Zahner L, Donath L. 2013. Combined strength and power training in high-level amateur football during the competitive season: a randomised-controlled trial. J Sports Sci. https://doi.org/10.1080/02640414.2013.796065 [abstrakt]
- [G37] Marzagao T. 2026. A weight-dependent 1RM prediction equation optimized on 303,494 near-failure sets across 388 exercises. arXiv:2603.17495 (preprint). https://arxiv.org/abs/2603.17495 [abstrakt]

**Počítání opakování a senzory**
- [G40] Morris D, Saponas TS, Guillory A, Kelner I. 2014. RecoFit: using a wearable sensor to find, recognize, and count repetitive exercises. CHI 2014, 3225–3234. https://doi.org/10.1145/2556288.2557116 [abstrakt, Microsoft Research]
- [G41] Soro A, Brunner G, Tanner S, Wattenhofer R. 2019. Recognition and repetition counting for complex physical exercises with deep learning. Sensors 19(3):714. https://doi.org/10.3390/s19030714 [abstrakt, Crossref]
- [G42] Oberhofer K, Erni R, Sayers M, Huber D, Lüthy F, Lorenzetti S. 2021. Validation of a smartwatch-based workout analysis application in exercise recognition, repetition count and prediction of 1RM in the strength training-specific setting. Sports 9(9):118. https://doi.org/10.3390/sports9090118 [plný text, PMC8471343]
- [G43] Brennan L, Weakley J, Johnston R, Creaby M. 2025. Exercise classification in resistance training: a systematic review of technological approaches. Sports Med 55:2529–2565. https://doi.org/10.1007/s40279-025-02281-8 [abstrakt, Crossref]
- [G44] Coates S, Wahlström J. 2023. LEAN: real-time analysis of resistance training using wearable computing. Sensors 23(10):4602. https://doi.org/10.3390/s23104602 [abstrakt, Crossref; čísla chyb jen sekundárně]
- [G45] Apple. 2023. What's new in Core Motion (WWDC23, session 10179). https://developer.apple.com/videos/play/wwdc2023/10179/ [přepis] ; dále `docs/research/SENSORS_AND_SAMPLING.md`, tabulka „Pohyb“ a zdroje D24–D26.
- [G46] Apple. 2016. Health and Fitness with Core Motion (WWDC16, session 713). https://developer.apple.com/videos/play/wwdc2016/713/ [přepis přes asciiwwdc.com: 50 Hz device motion, práce na pozadí jen během workoutu, nízké CPU, počítání švihů z rotace kolem gravitace] ; RecoFit [G40]: v PDF jsem přečetl jen nadpisy oddílů o počítání (minPeriod, maxPeriod) a úryvky přes vyhledávač, tělo textu se z PDF vytáhnout nepodařilo.

**Animace a licence** (vše otevřeno 30. 11. 2026, pokud není uvedeno jinak)
- [G50] yuhonas/free-exercise-db: README a LICENSE.md (Unlicense). https://github.com/yuhonas/free-exercise-db ; issue #2, odpověď správce 27. 6. 2023. https://github.com/yuhonas/free-exercise-db/issues/2
- [G51] wrkout/exercises.json: CONTRIBUTING.md, oddíl „Exercise Images“. https://github.com/wrkout/exercises.json
- [G52] wger: dokumentace (licence). https://wger.readthedocs.io/en/latest/ ; API licencí https://wger.de/api/v2/license/ a obrázků https://wger.de/api/v2/exerciseimage/ (count 395)
- [G53] everkinetic/data: LICENSE.md (Attribution-ShareAlike 4.0 International). https://github.com/everkinetic/data
- [G54] Creative Commons Attribution-ShareAlike 4.0 International, legal code, § 2(a)(5)(C) a § 3(b). https://creativecommons.org/licenses/by-sa/4.0/legalcode.en
- [G55] AscendAPI (dříve ExerciseDB): dokumentace V1. https://oss.exercisedb.dev/docs [jen výtah vyhledávače; stránka je vykreslovaná JavaScriptem]
- [G56] VectorFit Exercises: ceny a licence. https://vectorfitexercises.com/
- [G57] GymVisual: ceník. https://gymvisual.com/content/6-price-rules [403; ceny z výtahu vyhledávače]
- [G58] RepDB: Exercise animations for fitness apps. https://repdb.co/exercise-animations/ [jen výtah vyhledávače]

**Z repa**
- `docs/research/algorithms/WORKOUTS.md` (pravidla, karty, §5, §6 formulace), `PLANNING.md` (R5, MD), `SPORTS_SCIENCE.md`, `SENSORS_AND_SAMPLING.md`, `docs/PAIN_LOG.md`.

## Dodatek, prosinec 2026 (balíček B6)

- Blok síly: 2 lekce týdně 6 týdnů pro hráče bez silového základu, pak údržba 1× týdně (naše volba: 6 týdnů, základ = lekce za posledních 8 týdnů). Skok jde v sadě na nohy první. Viz algorithms/WORKOUTS.md a GYM_IMPLEMENTED.md.
- Odstup od kondičního tréninku: tvrdé minimum 3 h, 6 h doporučení (text).
