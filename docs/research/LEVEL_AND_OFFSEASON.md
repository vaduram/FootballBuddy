# Úroveň soutěže a pauza mezi částmi sezóny

Rešerše a návrh 30. 11. 2026 pro stories **#286** („Všechno podle soutěže, kterou hráč hraje“) a **#288**
(„Plán na pauzu mezi částmi sezóny: udržet kondici, nebo na sobě zapracovat“). F1 a F2 jsou od 1. 12. 2026 v kódu,
stav a odchylky v části 5.

Navazuje na `LEAGUE_LEVELS.md`, `PLAYER_CARD.md`, `WEEK_PLANNING.md`, `FITNESS_TESTS.md`, `BODY_COMPOSITION.md`
a `algorithms/PLANNING.md`, `WORKOUTS.md`, `LOAD.md`. Co je tam už ověřené, tady jen odkazuji.

**Značky:** **[pro]** = data jen z profesionálů. **[odvozeno]** = moje úvaha nebo výpočet, výchozí hodnota aplikace,
ne údaj ze zdroje. **[předpoklad]** = zdroj chybí, aplikace se má hráče zeptat. U každého zdroje je v seznamu, co
jsem skutečně četl (plný text, abstrakt, nebo jen úryvek z vyhledávání). Jistota je u každého závěru.

## Shrnutí

1. **Úroveň hráče jsou dvě čísla: soutěž a počet týmových tréninků týdně.** Rozhoduje počet tréninků.
   Soutěž je jen výchozí odhad, dokud hráč tréninky nezadá. Stejné „číslo ligy“ v různých zemích znamená různý
   trénink: portugalská okresní soutěž trénuje 3× týdně [5], řecká 4. liga 4× [6], česká okresní soutěž
   realisticky 1× [3]. Jistota vysoká, že číslo ligy samo nestačí.
2. **Pro české soutěže skoro nejsou data, jen názory a jednotlivé týmy.** Okresní přebor 1× (max 2×) týdně [3],
   krajský přebor 2× (jeden tým) [4], trenérský názor: I.B třída minimum 2, lepší I.A a KP 3, divize 3–4 [2].
   Pro ČFL/MSFL a 2. ligu jsem počet tréninků nenašel. Jistota nízká až střední, proto se aplikace má ptát.
3. **Cíle už dnes jsou hlavně osobní** (výchozí týden B, vlastní VIFT, vlastní medián tréninku). Problém „hráč
   z I.A třídy dostane cíle 3. ligy“ je hlavně ve výchozích hodnotách bez historie, v referencích karty
   a v tom, že „další úroveň“ se ukazuje vždy. Návrh: úroveň mění výchozí hodnoty, reference a **ambici**
   (držet krok se soutěží / zlepšit se / připravit se výš). Vyšší soutěž je cíl jen, když si ji hráč vybere.
4. **Úrovně se liší hlavně kapacitou v testech a rychlým během v zápase, ne celkovou vzdáleností.** Yo-Yo IR1:
   2420 m top, 2190 m nižší elita, 2030 m sub-elita, 1810 m středně trénovaní [9]. Vzdálenost v zápase
   je napříč úrovněmi skoro stejná (`LEAGUE_LEVELS.md`). V amatérském týmu se 2 tréninky týdně je hlavní
   zátěží týdne zápas: průměrný trénink dal 45–63 % zápasové vzdálenosti a ještě méně sprintu [4].
5. **Česká zimní pauza je dlouhá.** V I.B třídě „takřka pět měsíců“ [10]. Krajské soutěže začínají jaro
   v polovině března [10], okresní tým začíná přípravu v lednu [3]. Pauza má tedy dvě části: volno
   (listopad–prosinec) a týmovou přípravu (leden–březen). Plán pauzy má končit **začátkem týmové přípravy**,
   ne „35 dní před zápasem“ jako dnes.
6. **Detrénink:** vytrvalost a opakované sprinty klesnou měřitelně už po 2 týdnech úplného klidu [13, 14].
   Síla a krátký sprint vydrží zhruba 3–4 týdny [17, 19, 13]. Po 6 týdnech volna klesá VO2max, sprint,
   výskok a přibývá tuk [15, 16]. Jistota vysoká pro směr, střední pro rychlost u amatérů (data jsou hlavně
   z profesionálů).
7. **Na udržení stačí málo:** 2 krátké intenzivní jednotky a 1 silová týdně, když se drží intenzita [20, 21, 13].
   Lehké běhání nestačí [15]. Jistota střední až vysoká.
8. **„Zapracovat na sobě“ za 4–8 týdnů jde v jednom hlavním cíli:** aerobní kapacita +9–11 % za 8 týdnů
   2× týdně [23, 24], síla dřepu +19 až +52 % za 6–8 týdnů [24, 25], krátký sprint méně a nejistě [25, 26],
   slabší noha zlepšila obě nohy za 8 týdnů [28]. Doporučení: jeden hlavní cíl, zbytek udržovat. Jistota střední.
9. **Dotazník má 8 otázek** (cíl, dny, minuty, místa a vybavení, jiné sporty, termíny, dovolená, test).
   Plán z nich sestaví stávající engine: odpočinek → bloky 3 + 1 lehčí týden → 2 týdny „most do přípravy“.
   Vynechaná jednotka se od 22. 12. 2026 hned přesune na nejbližší vhodný den téhož týdne (část „Zameškané dny“), slabý týden se opakuje (brána z PLANNING.md R8).
10. **Postup:** F1 úroveň a tréninky týdně, F2 dotazník a plán „udržet“, F3 cíle „zapracovat na sobě“,
    F4 reference podle úrovně a učení z vynechaných jednotek. Otevřená rozhodnutí jsou v části 4.5.

---

## Část 1: Úroveň soutěže

### 1.1 Co aplikace dnes ví a dělá (kód přečten 30. 11. 2026)

| Místo | Dnes | Závisí na úrovni? |
|---|---|---|
| `AppSettings.competition` | volný text („Competition, e.g. I. A třída“), plus země a klub | ne, jen název |
| `AppSettings.teamSessions` → `schedule.perWeek` | týmové tréninky z rozvrhu, nebo naučené ze záznamů (`LearnedSettingsViews`) | ne |
| `TrainingPlanner.week`, `PlanWeekTarget.unplanned` | počty doplňků podle `teamPerWeek` (prahy ≤ 1, 2, ≥ 3) | jen přes počet tréninků |
| `WorkoutRules.weeklyCap` | stropy knihovny podle T týmových tréninků | jen přes T |
| `PlanProgress.typicalWeek` | 1 620 = 2 × 450 + 720 (2 tréninky + zápas), když chybí historie | předpokládá 2 tréninky |
| `TargetLoad`, plány R8–R11 | vše relativně k hráčovu obvyklému tréninku a výchozímu týdnu B | ne, osobní |
| Karta hráče (`CardReferences`) | reference jeden portugalský amatérský tým (Miguel 2022) | ne |
| `LeagueLevels` | mediány soutěží v aplikaci, „další úroveň“ = nejbližší náročnější soutěž, jinak krok ze studií | ukazuje vždy úroveň výš |
| Návrh plánu z rozpisu | přestávka do 35 dní před zápasem, pak příprava 3–6 týdnů | ne |

**Kde vzniká Martinův problém [odvozeno]:**

- **Výchozí hodnoty bez historie:** nový hráč z okresu s 1 tréninkem týdně dostane typický týden 1 620,
  tedy týden se 2 tréninky.
- **Šablony plánů** dávají v přípravě 2 síly + 2 kondice bez ohledu na to, jestli tým trénuje 1×, nebo 4×
  (jen při T ≥ 3 se kondice ubírá).
- **Reference karty** je tým, který trénuje 3× týdně a měří 10Hz vestou. Hráč z okresu je pod „72“ skoro
  jistě, i když na svou soutěž stačí.
- **„Další úroveň“** na obrazovce Úrovně ukazuje rozdíl k vyšší soutěži vždy, i hráči, který výš nechce.

Plánovací engine sám o sobě cíle 3. ligy nedává: progres plánů, cílová zátěž dne i intervaly jsou počítané
z hráčových vlastních dat. Jistota vysoká (kód).

### 1.2 Kolikrát týdně trénují týmy: co je známo

**Česká soutěžní pyramida** (Wikipedie [1], revize 16. 4. 2026; počty týmů jsou z různých sezón):

| Úroveň | Soutěž | Řídí | Skupiny / týmy |
|---|---|---|---|
| 1 | Chance Liga | LFA | 1 / 16 |
| 2 | Chance národní liga | LFA | 1 / 16 |
| 3 | ČFL (Čechy), MSFL (Morava a Slezsko) | řídicí komise | 2 / 34 a 1 / 18 |
| 4 | Divize A–F | řídicí komise | 6 / 16 |
| 5 | Krajské přebory, Pražský přebor | krajské svazy | 14 / 216 (2022/23) |
| 6 | I. A třída | krajské svazy | 22 / 324 (2020/21) |
| 7 | I. B třída | krajské svazy | 40 / 568 (2022/23) |
| 8 | Okresní přebory (II. třída) | okresní svazy | 79 / 1 049 (2022/23) |
| 9 | III. třída | okresní svazy | 101 / 1 157 |
| 10 | IV. třída | okresní svazy | 53 / 579 (2022/23) |

Od sezóny 2019/20 hrají v ČFL a MSFL i **B-týmy prvoligových klubů** [11b]. Ve 3. lize jsou tedy vedle sebe
profesionální rezervy a kluby, kde hráči chodí do práce.

**Týmové tréninky týdně podle úrovně:**

| Úroveň | Co jsem našel | Jistota |
|---|---|---|
| 1. liga | [pro] Týmy trénují skoro denně. V elitním evropském týmu byly tréninky v 6 dnech týdne s jedním zápasem (MD+1, MD−5 až MD−1) [8]. | vysoká, že 5–6 |
| 2. liga | Počet jsem nenašel. Bakalářská práce Janko (2025), citovaná ve [4], uvádí, že hráči 2. ligy naběhají za týden 1,45–2,44násobek zápasové vzdálenosti. To naznačuje ≥ 4 tréninky [odvozeno]. | nízká |
| ČFL, MSFL | Nenašel jsem nic. Trenérský článek popisuje u týmu ČFL „v neprofesionálních podmínkách“ 8 jednotek v 1. týdnu letní přípravy [2b] (jen úryvek, příprava, ne sezóna). | žádná, [předpoklad] 3–5 |
| Divize | „U divize jsou tři tréninkové jednotky nezbytností, já osobně jsem zastáncem čtyř“ [2] (názor jednoho trenéra, 2011). | nízká |
| Krajský přebor | Jeden tým (FK Čáslav, jaro 2025): 2 tréninky (út, čt) + sobotní zápas [4]. Trenér: u lepší I.A a KP „za standard tři“ [2]. | nízká až střední, 2–3 |
| I. A třída | Jen ten názor: u lepší I.A třídy 3 [2]. | nízká, [předpoklad] 2–3 |
| I. B třída | „Jako minimum vidím dvě tréninkové jednotky na úrovni I. B třídy“ [2]. | nízká, [předpoklad] 2 |
| Okresní přebor | Hrající trenér Holedeče: „Chtěl bych trénovat dvakrát v týdnu, ale reálný je jeden trénink týdně.“ „Společné tréninky jsou jednou, maximálně dvakrát v týdnu.“ [3] | nízká až střední, 1–2 |
| III. a IV. třída | Nic. | žádná, [předpoklad] 0–1 |
| Veteráni 30+/40+ | Švýcarská celostátní studie zmiňuje „nízký počet tréninků některých amatérských týmů“ a u lig 30+/40+ nízkou frekvenci tréninků, ale číslo nedává [7]. Sesterská studie téže skupiny (Gebert 2019, 705 zraněných hráčů, Švýcarsko, sebehodnocení zraněných) uvádí hodiny tréninku týdně: 30+/40+ **2,8 h**, 4.–5. liga **5,0 h**, 1.–3. liga **6,3 h** [31]. | nízká až střední |

**Pro srovnání z ciziny:**

- Portugalsko, 2. okresní divize Santarém: **3 tréninky + zápas** týdně, tréninky 94–100 minut [5].
- Řecko, 4. divize, amatéři: **4 tréninky + zápas** týdně [6]. Regionální amatéři jinde v Řecku: **3–4 tréninky** po ~70 min [32].
- Španělsko, 5. liga: **3 tréninky po 90 min** [33].

**Závěr [odvozeno]:** úroveň soutěže dává jen hrubý odhad. I v rámci jedné soutěže se týmy liší
(„lepší I.A třída“). Mezi zeměmi se stejné číslo ligy nedá přenést. Aplikace se má proto vždy zeptat na
**počet týmových tréninků** a soutěž použít jen jako výchozí hodnotu. To už částečně umí (rozvrh týmu, naučený
rozvrh ze záznamů).

### 1.3 Nároky zápasu podle úrovně

Shrnuto z `LEAGUE_LEVELS.md` (tam jsou zdroje a čísla) a doplněno o nová data.

- **Celková vzdálenost** se mezi sousedními úrovněmi liší o 0–3 %. **Rychlý běh** o 0–30 %, **sprinty**
  o 0–25 %, **nejvyšší rychlost** jasně ne. Data jsou z profesionálů a jedné norské rezervy. Jistota střední.
- **Krajský přebor (Česko), nové:** 3 hráči, 2 zápasy, Catapult GPS: 8,8–11,4 km na zápas [4]. Vzorek je
  malý, je to bakalářská práce, ale je to jediné české amatérské číslo, které jsem našel. Jistota nízká.
- **Trénink proti zápasu u amatérů:**
  - Tým s 2 tréninky (KP): průměrný trénink dal 45–63 % zápasové vzdálenosti, oba dohromady tedy zhruba
    0,9–1,3× zápasu [odvozeno]. Sprintu dal trénink jen asi 7–53 % zápasu (práce uvádí na různých místech
    různé rozsahy) [4]. U profesionálů je to podle téže práce 36–61 % (údaj z Janko 2025, sekundárně).
  - Tým s 3 tréninky (Portugalsko): součet tří tréninků dal 1,46–1,55× zápasové vzdálenosti a 0,95–1,21×
    zápasového běhu 14,4–19,8 km/h [5].
  - **Důsledek [odvozeno]:** čím méně týmových tréninků, tím víc je zápas jedinou intenzivní zátěží týdne.
    Rychlé úseky a sprinty v tréninku chybí. Doplňky s rychlostí mají u týmů s 1–2 tréninky největší smysl.
- **Kapacita se liší víc než běh v zápase.** Yo-Yo IR1 u mužů: top-elita 2 420 m (n = 25), nižší elita
  2 190 m (n = 71), sub-elita 2 030 m (n = 89), středně trénovaní fotbalisté 1 810 m (n = 29) [9]. To je
  zhruba o 10, 16 a 25 % méně než top [odvozeno z průměrů]. Normy VIFT ani HRex podle úrovně jsem
  nenašel (`FITNESS_TESTS.md` §3), takže kondiční test zůstává osobní trend, ne srovnání s úrovní.
- **Úroveň se nedá odhadnout z dat z hodinek [odvozeno]:** celková vzdálenost úrovně nerozlišuje
  a rychlý běh z 1Hz GPS je podhodnocený (`LEAGUE_LEVELS.md`). Aplikace má úroveň zjistit dotazem, ne
  z běhu.

### 1.4 Co se má podle úrovně měnit

**Princip [odvozeno]:** cíle zůstávají osobní. Úroveň určuje tři věci:

1. **výchozí hodnoty**, dokud nejsou data (týmové tréninky T, typický týden),
2. **reference** ke srovnání (s kým se hráč porovnává),
3. **ambici**: kam hráč míří. Výchozí je „držet krok se svou soutěží“. Vyšší soutěž jen na přání.

**Třídy úrovně v aplikaci** (návrh; česká mapa podle 1.2):

| Třída | Česko | Výchozí T | Rozptyl | Základ |
|---|---|---|---|---|
| Profesionál | 1. liga, 2. liga | 5 | 5–6+ | [pro], 2. liga [předpoklad] |
| Poloprofesionál | ČFL, MSFL | 4 | 3–6 | [předpoklad] |
| Vyšší amatér | Divize | 3 | 3–4 | [2] |
| Krajský amatér | Krajský přebor, I. A třída | 2 | 2–3 | [4], [2] |
| Amatér | I. B třída | 2 | 1–2 | [2] |
| Nižší amatér | Okresní přebor, III. a IV. třída | 1 | 0–2 | [3] |
| Rekreační | veteráni, firemní a halové ligy | 1 | 0–1 | [7], [předpoklad] |

Mimo Česko aplikace mapu soutěží nemá: hráč vybere třídu a zadá T (viz 1.2, cizina).

**Co se mění:**

| Co | Dnes | Návrh | Základ |
|---|---|---|---|
| Týmové tréninky T | z rozvrhu nebo naučené | stejně; bez rozvrhu výchozí T ze třídy s textem „odhad, uprav“ | 1.2 |
| Typický týden bez historie | 1 620 | 450 · T + 720 (T = 1 → 1 170, 2 → 1 620, 3 → 2 070, 4 → 2 520) | [odvozeno], stejné konstanty jako dnes (`TargetLoad`, `MatchReference`) |
| Doplňky v sezóně | stropy podle T (síla 1–2, kondice 0–1, horní polovina 1, mobilita 2) | ambice „držet krok“: jen minimální dávka (1 síla; 1 intenzivní kondice jen při T ≤ 1; mobilita). Ambice „zlepšit se“: dnešní stropy (`WorkoutRules.weeklyCap`) | Rønnestad 2011, Spiering 2021 (`PLANNING.md`), `WORKOUTS.md` §3.2 |
| Ambice „připravit se výš“ | – | týdenní objem roste k typickému týdnu vyšší třídy (450 · T_vyšší + 720), nejvýš 1,3× průměru posledních 4 týdnů | [odvozeno], 1,3 jako v R8 |
| Příprava (šablona) | 3–6 týdnů, 2 S + 2 K | počty beze změny; délka podle začátku týmové přípravy (amatéři v Česku často 8–10 týdnů, viz 2.1) | [10], [3], [odvozeno] |
| Karta hráče | reference Miguel 2022 | ponechat, ale napsat „regionální amatéři, tým trénuje 3× týdně“; přidat řádek „ve tvé soutěži“ z mediánu komunity (od 5 hráčů) | [5], `LEAGUE_LEVELS.md` |
| Obrazovka Úrovně | vždy „na medián soutěže X ti chybí …“ | při ambici „držet krok“ nejdřív medián vlastní soutěže; vyšší soutěž jen jako sbalený řádek | [odvozeno] |
| Kondiční testy | osobní trend | beze změny; žádné normy podle úrovně | 1.3, `FITNESS_TESTS.md` |

**Proč ne absolutní cíle podle úrovně:** studie měřily 10–25Hz systémy, hodinky 1 Hz. Absolutní cíl
„jako 3. liga“ by byl nadsazený i u správné úrovně (`LEAGUE_LEVELS.md`). Jistota střední až vysoká.

### 1.5 Když aplikace úroveň nezná

1. **Zeptat se v onboardingu a v Nastavení → Klub a zápasy** (dvě otázky): soutěž (pro Česko seznam úrovní
   1–10 s názvy, jinde třída) a „Kolikrát týdně trénujete s týmem?“ (0–6+). Obě se dají přeskočit.
2. **Bez soutěže i bez rozvrhu:** T = 2, třída „krajský amatér“ (dnešní chování, typický týden 1 620).
   Text: „Nevíme, jakou soutěž hraješ. Počítáme s typickým amatérem: 2 tréninky a zápas. Uprav.“
3. **Učit se ze záznamů:** naučený rozvrh už existuje. Když hráč 4 týdny po sobě nahrává jiný počet tréninků
   než zadal, aplikace nabídne změnu (ne sama) [odvozeno].
4. **Nikdy nepředpokládat profesionála** a nikdy neukazovat cíl odvozený z úrovně bez věty, že je to odhad.
5. **Rozpor třídy a T:** vyhrává T (tým I.A třídy může trénovat 4×). Třída zůstává jen pro reference
   a ambici.

---

## Část 2: Pauza mezi částmi sezóny

### 2.1 Jak dlouhá je pauza v Česku

- Krajský přebor a I. A třída začínaly jaro 2025 o víkendu **15.–16. března**, I. B třída 29.–30. března,
  všechny krajské soutěže končily **21.–22. června**. Zimní přestávka v I. B třídě trvá „takřka pět měsíců“ [10].
- „Soutěže začínají v kraji druhý březnový víkend, okres o týden později.“ Okresní tým začíná přípravu
  **v lednu** [3].
- Konec podzimu jsem pro konkrétní kraj neověřil; obvykle je to listopad [předpoklad].

**Co z toho plyne [odvozeno]:**

- **Zima:** asi 6–10 týdnů volna (listopad–prosinec, Vánoce) a pak 8–10 týdnů týmové přípravy s přátelskými
  zápasy (leden–březen).
- **Léto:** asi 3–5 týdnů volna (konec června–červenec) a kratší příprava.
- Dnešní logika (`TrainingPlanner.suggest`: přestávka do 35 dní před zápasem, pak příprava 3–6 týdnů)
  na českou zimu nesedí. Přestávka má končit **prvním týmovým tréninkem**, který zadá hráč. Od něj běží
  příprava s týmem.

### 2.2 Detrénink: jak rychle co klesá

| Studie | Kdo | Co dělali | Výsledek |
|---|---|---|---|
| Silva 2016 [11], přehled | 12 studií, 252 dospělých hráčů | přechodné období | malé až střední zhoršení složení těla, střední pokles sprintu (i se změnou směru), malý až střední pokles výbušnosti, **velký pokles VO2max**, střední až velmi velký pokles přerušovaného běhu |
| Clemente 2021 [12], metaanalýza | 12 studií, muži | ≥ 2 týdny bez tréninku, nebo off-season program | bez tréninku: tuk ES 0,26, **VO2max ES −1,48**, Yo-Yo −0,46, výskok −0,81, opakované sprinty 0,68. S programem: tuk 0,26, VO2max −0,48, výskok −0,51, sprint 0,86. Program zmírnil hlavně ztrátu VO2max a opakovaných sprintů |
| Joo 2018 [13] | 20 poloprofesionálů (Korea, K3) | 2 týdny klid vs. 3× týdně 3 × 12 min při 80–90 % TFmax | klid: pokles Yo-Yo IR2 a opakovaných sprintů. Trénink: beze změny. Návrat po klidu: Yo-Yo IR2 za 2 týdny, opakované sprinty za 3 týdny tréninku 4× týdně. Síla a sprint bez rozdílu mezi skupinami |
| Rodríguez-Fernández 2018 [14] | 17 profesionálů, 16 mladých elitních (Španělsko) | 2 týdny vánoční pauzy, úplný klid | opakované sprinty horší, víc u rychlejších hráčů. Yo-Yo IR1 2 368 → 2 256 m a 2 054 → 1 986 m (−4,7 % a −3,3 %, [odvozeno]), nevýznamné |
| Koundourakis 2014 [15] | profesionálové 2 týmů řecké ligy (vyhodnoceno 23 + 22; článek uvádí i 55) | 2 týdny nic, 4 týdny lehký běh 3× týdně 20–30 min při 50–60 % VO2max | VO2max −3,6 až −4,4 %, 10 m o 2,9 % pomalejší, CMJ −4,7 až −6,4 %, tuk +1,0 až +1,8 procentního bodu, hmotnost +1,5 až 1,6 kg |
| Requena 2017 [16] | 19 profesionálů (Španělsko) | 2 týdny klid, 4 týdny prázdninový plán se střední zátěží | maximální aerobní rychlost 17,3 → 16,6 km/h, tuk 10,5 → 11,6 %, sprint a výskok beze změny |
| Pereira 2020 [17] | 24 elitních hráčů do 20 let | 26 dní bez tréninku | sprint na 10 m a 1RM leg-press beze změny, výskok lepší |
| Mujika & Padilla 2000 [18], přehled | sportovci obecně | < 4 týdny a > 4 týdny nedostatečného tréninku | < 4 týdny: rychlý pokles VO2max, pokles síly omezený. > 4 týdny: čerstvě získané zisky VO2max úplně pryč, síla klesá pomalu |
| Bosquet 2013 [19], metaanalýza | 103 studií silového tréninku | přerušení | submaximální síla SMD −0,62, maximální síla −0,46, výkon (power) −0,20; čím delší pauza, tím větší pokles |

**Shrnutí podle schopnosti [odvozeno ze studií výše]:**

| Schopnost | Kdy je pokles měřitelný | Jistota |
|---|---|---|
| Opakované sprinty, přerušovaný běh (Yo-Yo) | po 2 týdnech úplného klidu | střední až vysoká [13, 14] |
| VO2max, aerobní kapacita | během off-season velký pokles; i lehký běh ho nezastaví | vysoká [11, 12, 15, 16] |
| Maximální síla | drží zhruba 3–4 týdny, pak klesá pomalu | střední [17, 18, 19] |
| Krátký sprint, výskok | 2–4 týdny často beze změny, po 6 týdnech pokles | střední [13, 15, 16, 17] |
| Složení těla | +1–2 procentní body tuku za 6 týdnů u profesionálů | střední [15, 16] |

Data jsou hlavně z profesionálů a poloprofesionálů. Amatéři začínají níž, takže ztratí v absolutních číslech
možná méně, ale VO2max získaný v sezóně ztrácejí stejně (Mujika: čerstvě získané zisky mizí úplně) [odvozeno].

### 2.3 Minimální dávka na udržení

- **Vytrvalost:** u běžné populace vydrží až 15 týdnů se **2 jednotkami týdně**, nebo s objemem o 33–66 %
  nižším (13–26 min na jednotku), když se drží intenzita (tepová frekvence) [20].
- **Intenzita je klíčová:** s intenzitou nižší o třetinu VO2max neudržel, o dvě třetiny klesl víc [21].
  Lehký běh 50–60 % VO2max u profesionálů pokles nezastavil [15].
- **Síla:** **1 jednotka týdně** a 1 série na cvik udrží sílu až 32 týdnů, když zůstane relativní zátěž [20].
  Třetina i devítina původní dávky udržela u mladých svalovou hmotu [22]. U profesionálů ve fotbale 1× týdně
  udržel sílu i sprint (Rønnestad 2011, `PLANNING.md`).
- **Fotbal:** 3× týdně 3 × 12 min při 80–90 % TFmax udrželo Yo-Yo IR2 i opakované sprinty [13].

**Návrh „Udržet“ [odvozeno ze zdrojů výše]:** 2 krátké intenzivní kondice (4 × 4 min, 15/15, kolo 4 × 4,
nebo malá hra) + 1 silová jednotka (těžká, 1–2 série) týdně, 20–40 minut. To je méně než dnešní šablona
„udržet formu“ (2 síly, 2 kondice, horní polovina, mobilita). Dnešní šablona zůstane jako varianta pro hráče,
který chce víc.

### 2.4 Co jde zlepšit za 4–8 týdnů

| Cíl | Co se ve studiích stalo | Kdo | Jistota pro amatéra |
|---|---|---|---|
| Vytrvalost | 4 × 4 min při 90–95 % TFmax 2× týdně 8 týdnů: VO2max 58,1 → 64,3 (+10,7 %), v zápase o 20 % víc vzdálenosti a 2× víc sprintů [23] | junioři elita | střední |
| Vytrvalost + síla | 8 týdnů 2× týdně 4 × 4 min + 4 × 4 RM polodřep: VO2max +8,6 %, 1RM +51,7 %, 10 m o 0,06 s rychleji, CMJ +3 cm [24] | elitní tým v přípravě, se sílou neznalý | střední |
| Síla, krátký sprint | 6 týdnů 2× týdně dřep 85–90 % 1RM: 1RM 125 → 149 kg (+19 %), 5 m 1,11 → 1,05 s [25] | profesionálové 18 let, v sezóně | střední |
| Sprint | 6 týdnů 2× týdně sprinty (s vestou i bez): 10 m o 9–11 % lepší [26] | amatéři | nízká: bez kontrolní skupiny bez tréninku |
| Starty do 20 m | volné sprinty samy nestačí, pomáhají sprinty s odporem, síla a skoky (Nicholson 2021, `WORKOUTS.md`) | fotbalové kódy | střední |
| Tělo | úbytek 0,7 % hmotnosti týdně zachoval a zvýšil svalovou hmotu (+2,1 %), 1,4 % týdně ne; obě skupiny se 4 silovými jednotkami týdně [27] | elitní sportovci | střední |
| Slabší noha | 8 týdnů tréninku slabší nohou ve všech cvičeních mimo hru: zlepšení slabší i silnější nohy [28] | 15–20 let, soutěžní hráči | střední pro směr, nízká pro velikost |

**Doporučení [odvozeno]:**

- **Jeden hlavní cíl na blok.** Silva 2016 doporučuje jasné cíle, málo jednotek a jednoduché pomůcky,
  aby to hráči dodrželi [11]. Ostatní schopnosti udržovat minimální dávkou (2.3).
- Slabší noha a technika jsou lehká zátěž. Dají se přidat ke každému cíli jako 15–20 min s míčem.
- **Síla jako cíl:** kondici dávat přednostně na kole, protože běh brzdí nárůst síly víc (Wilson 2012,
  `PLANNING.md`).
- **Tělo jako cíl** jen při zapnutém sledování těla (`BODY_COMPOSITION.md`), nanejvýš 0,7 % hmotnosti
  týdně dolů, žádné rady k jídlu. Výchozí cíl je „neztloustnout přes pauzu“, ne hubnutí.
  **Zrušeno rozhodnutím 19. 12. 2026 (C17, zrušit cíl hubnutí), v kódu odstraněno.** Dotazník cíl „Tělo“ už nenabízí; plán uložený dřív s cílem „body“ se načte jako „síla“ (`BreakPlanSetup.init(from:)`), jeho rozložení S + H je nejblíž. Důvody: rozpor s `NUTRITION.md` („neradí hubnout“) a s `BODY_COMPOSITION.md` 4, pravidlo 2; zdrojem 0,7 % týdně je studie elitních sportovců pod dohledem (Garthe 2011 [27]); riziko relativního nedostatku energie ve sportu (IOC RED-S). Tento bod ani rozhodnutí L8 neplatí.

### 2.5 Návrat do týmové přípravy

- **Příprava je období s jiným typem zranění.** V anglickém profesionálním fotbale připadlo na přípravu 17 %
  zranění. Bylo v ní relativně víc přetížení, Achillovy šlachy, natažení přímého stehenního svalu
  a bezkontaktních zranění [29] [pro].
- **Krátký návrat nemusí znamenat víc zranění:** bundesliga po lockdownu 2020 začala po 9 dnech přípravy
  a zranění nepřibylo proti kontrolním obdobím. Autoři to připisují individuálnímu tréninku během pauzy [30]
  [pro]. Je to observační data, ne důkaz příčiny.
- **Kdo 2 týdny nic nedělal, potřeboval 2–3 týdny tréninku, aby se vrátil** [13].
- Silva 2016 tvrdí, že program během pauzy může zlepšit zvládnutí přípravy a „snížit riziko zranění“ [11].
  To je tvrzení autorů přehledu, ne výsledek studie.

**Pro aplikaci:** žádné sliby ani předpovědi zranění (stejné pravidlo jako v `algorithms/PLANNING.md`).
Text mluví o „lepším startu do přípravy“. Poslední 2 týdny pauzy jsou **most do přípravy**: fotbalovější
pohyb (změny směru, sprinty, malá hra), aby první týden s týmem nebyl skok. Objem v mostu roste k 0,6 × B, protože příprava v týdnu 1
počítá s 0,6 × B (R8) [odvozeno]. Prvních 14 dní týmové přípravy platí stávající základní týdny R8
(bez intervalů navíc).

---

## Část 3: Dotazník a sestavení plánu

### 3.1 Otázky

Nabízí se, když aplikace pozná pauzu (žádný zápas 21+ dní, nebo hráč zvolí „Zimní pauza“). Všechno jde
přeskočit; přeskočené otázky mají výchozí hodnotu.

| # | Otázka | Odpovědi | Výchozí | K čemu |
|---|---|---|---|---|
| 1 | Kdy máš poslední zápas a kdy začíná týmová příprava? A kdy první mistrák? | data (z rozpisu, když jsou) | konec pauzy 5 týdnů před zápasem (dnešní pravidlo) | délka plánu, fáze |
| 2 | Co chceš v pauze dělat? | **Odpočinout a udržet se** / **Zapracovat na sobě** | udržet | šablona |
| 3 | Na čem chceš zapracovat? (jen u 2b) | jeden nebo víc cílů (Martin 22. 12. 2026): vytrvalost, rychlost a starty, síla (cíl „tělo“ zrušen, C17); přidat: slabší noha a technika. U dvou a víc: „V každém týdnu“ / „Jeden po druhém“ | – (víc cílů: V každém týdnu) | výběr jednotek |
| 4 | Kolikrát týdně můžeš? Které dny? | 2–5, dny volitelně | 3, dny bez výběru | počet jednotek, rozmístění |
| 5 | Kolik minut na jednu jednotku? | 20 / 30 / 45 / 60+ | 30 | varianty jednotek |
| 6 | Kde můžeš trénovat? | posilovna, hřiště nebo tráva, kopec nebo schody, bazén, kolo nebo rotoped, doma (guma, činky, podložka), míč a zeď, parťák | z `extraActivities` | filtr knihovny |
| 7 | Děláš v pauze jiný sport? | halový fotbal nebo futsal, hokej, lyže, běžky, squash nebo jiný; kolikrát týdně | žádný | počítá se do zátěže a těžkých dnů |
| 8 | Budeš některé týdny pryč? | týdny | žádné | plán je vynechá |
| + | Chceš na začátku krátký test? | HRex (submaximální), 30-15 IFT, kamera: výskok a sprint | HRex | výchozí bod a kontrola |

**Proč se ptát na dny a časy [odvozeno]:** předem zvolené dny se do kalendáře dají naplánovat a aplikace
podle nich rozmístí jednotky tak, aby nevznikly 3 těžké dny po sobě (R3). Silva 2016 doporučuje nízkou
frekvenci a jednoduché pomůcky kvůli dodržování [11].

Na bolest ani na zranění se dotazník neptá. „Návrat po zranění“ není cíl: platí stávající hranice z R11
(„řiď se lékařem nebo fyzioterapeutem“) a brána bolesti z `WORKOUTS.md` §3.3. Aplikace nenavrhuje cviky na
bolest.

### 3.2 Jak se plán sestaví

**Fáze** (týdny od konce sezóny do prvního týmového tréninku, L):

| Fáze | Délka | Obsah | Základ |
|---|---|---|---|
| Odpočinek | 1 týden při L ≤ 3, jinak 2 | jen mobilita a volný pohyb | R10 (`PLANNING.md`), Joo 2018 |
| Blok | 4 týdny: 3 rostou, 4. lehčí (−30 až −40 % objemu, intenzita drží) | podle cíle (tabulka níž) | `WORKOUTS.md` §3.6, Bosquet 2007 |
| Další blok nebo udržování | zbytek | stejný cíl, nebo „udržet“ | [odvozeno] |
| Přechod do přípravy | poslední 2 týdny (1 při L ≤ 4) | změny směru, sprinty, malá hra; objem k 0,6 × B | 2.5, R8 |

Příklad české zimy (L = 9): 2 týdny odpočinek, 4 týdny blok, 1 týden udržování, 2 týdny most.
Léto (L = 4): 1 týden odpočinek, 2 týdny udržování, 1 týden most.

**Týden podle cíle a počtu dnů** (H = intenzivní kondice, E = lehká kondice, S = síla dolní končetiny,
P = rychlost a starty, U = horní polovina a střed, B = míč a slabší noha, lehké):

| Cíl | 2 dny | 3 dny | 4 dny | 5 dnů |
|---|---|---|---|---|
| Udržet | H + S, H | H, H, S | H, H, S, E nebo U | H, H, S, E, U |
| Vytrvalost | H, H + S | H, H, S | H, H, S, E | H, H, S, E, U |
| Rychlost a starty | P + S, H | P, S, H | P, P + S, H, E | P, P + S, H, E, U |
| Síla | S, S + H (kolo) | S, S, H (kolo) | S, S, H, U | S, S, H, U, E |
| Tělo (zrušeno, C17; z kódu pryč) | S + H, S + H | S, H, S + E | S, S, H, E | S, S, H, E, E |
| + slabší noha | B 2–3× týdně, ke kterémukoli dni, 15–20 min | | | |

- Minimální dávka je ve všech řádcích: H ≥ 2 a S ≥ 1 týdně (2.3) [odvozeno].
- „X + Y“ = jeden den: síla nebo rychlost první, kondice po ní (`WEEK_PLANNING.md` §2).
- **Jednotky z knihovny** (`Workouts.swift`): H = R3, R4, R5, R10, X3, X4; E = R1, X1, X2, X6; S = S1, S2,
  S6, S7; P = R6, R7, S3; U = S8, C1, C2. Vybírá se podle cíle (`WorkoutGoal.workouts`), místa a vybavení
  (otázka 6) a minut (otázka 5): pod 30 minut krátké formy (R4 15/15, X4, S2).
- **Jiné sporty** (otázka 7) se počítají jako jednotky. Halový fotbal nebo futsal je těžký den (B2
  v `PLANNING.md`). Plán za ně ubere vlastní H, aby nevznikly 3 těžké dny po sobě.
- **Rozmístění:** stávající pravidla (dvě silové jednotky aspoň 2 dny od sebe, nejvýš 2 těžké dny po sobě;
  `PLANNING.md` R3, R5). Bez týmu a zápasů odpadají pravidla kolem zápasu (MD).

**Progrese:**

- Uvnitř jednotky stávající progrese (`WorkoutProgression`): další úroveň po 2 dokončených a bez červeného
  rána.
- Týden: brána z R8. Další týden roste jen při ≥ 70 % splněných jednotek a ≤ 1 červeném ránu. Jinak se týden
  opakuje a aplikace řekne proč.
- 4. týden bloku je lehčí vždy, i když hráč hodně stihl.

**Kontroly cestou:**

| Kdy | Co | Proč |
|---|---|---|
| Po odpočinku | HRex (submaximální, bezpečný), u cíle rychlost i kamera: výskok a 30 m | výchozí bod |
| Každou neděli | týdenní přehled: splněno x z y, proč se týden posouvá nebo opakuje | existuje (`WEEKLY_REVIEW.md`) |
| Konec bloku | HRex znovu; verdikt podle 4,5 % (`FITNESS_TESTS.md`) | jestli blok fungoval |
| První týden mostu | hlavní test cíle (30-15 IFT, kamera, nebo HRex) | výsledek pauzy |
| Hmotnost | jen při sledování těla, trend, ne cíl | `BODY_COMPOSITION.md` |

Testy nejvýš jednou za 14 dní (stejně jako trend testů) [odvozeno].

**Když hráč vynechává [odvozeno, navazuje na R8, R10, R13]:**

| Situace | Co plán udělá |
|---|---|
| Vynechaná jednotka | hned se přesune na nejbližší den od dneška, který pravidla dovolí; není-li místo, vypadne nejméně důležitá jednotka týdne (22. 12. 2026, část „Zameškané dny“) |
| Týden pod 70 % | týden se opakuje |
| 2 týdny po sobě pod 50 % | nabídka: méně dnů, kratší jednotky, nebo cíl „udržet“ |
| ≥ 10 dní nic | blok začne o stupeň níž; příprava pak začne na 0,5 × B (stávající pravidlo R10) |
| Nemoc (den označený jako nemoc) | plán se zastaví; po 14+ dnech nabídne návrat po pauze (R11) |
| Plánované týdny pryč (otázka 8) | plán je přeskočí, blok se posune; když vyjdou na most, most se zkrátí, ne zruší |

Texty nikdy nevyčítají. Odpočinek na začátku pauzy je součást plánu, ne selhání.

**Na konci pauzy:** od prvního týmového tréninku se nabídne příprava (R8) s týmovými tréninky v zimním
rozvrhu. Zimní rozvrh bývá jiný (hala, umělka, jiné dny) [předpoklad], proto se aplikace na něj zeptá znovu.

### 3.3 Příklad

Hráč I. A třídy. Poslední zápas 9. 11., týmová příprava od 12. 1., první mistrák 14. 3. Cíl rychlost a starty,
3 dny po 45 minutách, posilovna a umělka.

| Týden | Fáze | Jednotky |
|---|---|---|
| 1–2 (10.–23. 11.) | odpočinek | mobilita, volný pohyb |
| 3 | blok 1, týden 1 | P (R7 kopec, nízká úroveň), S (S1 lehčí), H (R4 15/15) + test HRex a kamera |
| 4–5 | blok 1, týdny 2–3 | totéž, úrovně rostou podle progrese |
| 6 | blok 1, lehčí týden | totéž, o třetinu kratší |
| 7 (Vánoce, pryč) | – | přeskočeno |
| 8–9 | most | R8 opakované sprinty, R10 malá hra, S2; objem k 0,6 × B; test v týdnu 8 |
| od 12. 1. | příprava s týmem (R8) | týmové tréninky + doplňky podle šablony přípravy |

---

## Část 4: Změny v aplikaci

### 4.1 Data (AppCore)

| Nové | Kde | Obsah |
|---|---|---|
| `CompetitionLevel` | nový soubor | třídy z 1.4: professional, semiProfessional, upperAmateur, regionalAmateur, amateur, lowerAmateur, recreational |
| Česká mapa soutěží | nový soubor | úroveň 1–10 → název → třída; texty v 6 jazycích jen pro názvy tříd, české názvy soutěží zůstávají česky |
| `AppSettings.competitionTier: Int?`, `competitionLevel: CompetitionLevel?`, `ambition` | `Settings.swift` | volný text `competition` zůstává (komunita, karta) |
| `LevelDefaults` | nový | výchozí T, rozptyl, typický týden 450 · T + 720, zdroj nebo „odhad“ |
| `BreakPlanSetup` | `TrainingPlan` (volitelné pole, starší plány bez něj) | cíl, hlavní cíl, + slabší noha, dny, minuty, místa, jiné sporty, začátek týmové přípravy, první zápas, týdny pryč, testy |
| `ActivityKind.ballWork` | `TrainingPlan.swift` | lehká práce s míčem a slabší nohou, nepočítá se do těžkých dnů |
| Fáze pauzy | `PlanFocus` | stávající `recharge`, `keepFit` + nové `block`, `deload`, `bridge` |

### 4.2 Pravidla

- **L1** T: ruční rozvrh > naučený rozvrh > výchozí T třídy > 2.
- **L2** Typický týden bez historie: 450 · T + 720 (`PlanProgress.typicalWeek`).
- **L3** Ambice mění jen doplňky a obrazovku Úrovně (1.4), ne cíle progrese.
- **L4** Karta: popisek reference a řádek „ve tvé soutěži“.
- **L5** Návrh přestávky končí prvním týmovým tréninkem, když ho hráč zadal; příprava pak trvá do zápasu
  (až 10 týdnů, rozhodnutí 4.5 bod 6).
- **P1–P6** Pauza: fáze (3.2), týden podle cíle, minimální dávka, brána, kontroly, vynechané jednotky.
- Vše zůstává opt-in. Nic nového neodchází z telefonu.

### 4.3 Obrazovky

- **Onboarding a Nastavení → Klub a zápasy:** výběr soutěže (Česko: seznam úrovní; jinde třída), „Kolikrát
  týdně trénujete s týmem?“, ⓘ „Proč se ptáme“. Ambice: „Držet krok se soutěží / Zlepšit se / Připravit se na vyšší úroveň“.
- **Plány → Zimní pauza (Letní pauza):** dotazník jako průvodce (jedna otázka na obrazovku), na konci
  náhled plánu (fáze na časové ose, první týden) a „Začít“.
- **Obrazovka plánu:** časová osa fází, týden s konkrétními jednotkami z knihovny, termíny testů, poznámky
  (proč týden roste nebo se opakuje). Úprava odpovědí kdykoli.
- **Dnes:** dnešní jednotka pauzy (jako dnes `PlanTodayCard`), „Spustit na hodinkách“ (existuje).
- **Úrovně:** při ambici „držet krok“ nejdřív medián vlastní soutěže.
- Všechny nové texty v 6 jazycích (francouzsky „tu“).

### 4.4 Fáze implementace

| Fáze | Obsah | Testy |
|---|---|---|
| **F1** úroveň | `CompetitionLevel`, česká mapa, T a výchozí hodnoty, typický týden z T, Nastavení a onboarding, popisek reference karty | jednotkové testy mapy a výchozích hodnot, scénáře „okres 1×“, „divize 4×“, „nic nezadáno“ |
| **F2** pauza „udržet“ | dotazník (otázky 1, 2, 4, 5, 6, 8), fáze odpočinek / udržování / most, konec pauzy podle týmové přípravy, kontrola HRex | scénáře česká zima, léto, vynechané týdny, drift |
| **F3** „zapracovat na sobě“ | hlavní cíle, bloky s lehčím týdnem, jiné sporty, slabší noha (`ballWork`), testy podle cíle | scénáře pro každý cíl a 2–5 dní, 3 těžké dny po sobě se nesmí objevit |
| **F4** úroveň v referencích a učení | ambice, „ve tvé soutěži“ na kartě a Úrovních, délka přípravy podle týmové přípravy, nabídky po opakovaném vynechávání | scénáře ambice a reference |

Každá fáze aktualizuje `PLANNING.md` (sekce Implemented), `WEEK_PLANNING.md` a tento dokument ve stejném commitu.

### 4.5 Otevřená rozhodnutí pro Martina

1. **Jak měřit úroveň:** třídy + česká mapa (můj návrh), nebo jen číslo úrovně v zemi? Číslo úrovně se mezi
   zeměmi nedá srovnat (1.2).
2. **Rozpor soutěže a tréninků:** vyhrává počet tréninků? Doporučuji ano.
3. **Výchozí T pro KP a I. A třídu:** 2 (jeden měřený tým), nebo 3 (názor trenéra)? Doporučuji 2 a ptát se.
4. **Ambice:** má být výchozí „držet krok se soutěží“? Doporučuji ano. Znamená to, že „další úroveň“ na
   obrazovce Úrovně se bez volby ukáže jen sbaleně.
5. **Pauza „udržet“:** nový minimální plán (2 H + 1 S), nebo dnešní šablona „udržet formu“ (2 S, 2 K, U, M)?
   Doporučuji minimální jako výchozí, dnešní jako „víc“.
6. **Délka přípravy:** povolit až 10 týdnů (česká zima), když hráč zadá začátek týmové přípravy?
   Doporučuji ano; dnes je strop 6.
7. **Jeden hlavní cíl, nebo dva?** Doporučuji jeden + slabší noha jako doplněk.
8. **Tělo jako cíl:** zrušeno rozhodnutím C17 (19. 12. 2026).
9. **Testy během pauzy:** nabízet, ne vyžadovat? Doporučuji nabízet.
10. **Halový fotbal a futsal v zimě:** počítat jako zápas (těžký den)? Doporučuji ano.
11. **Sdílení úrovně a tréninků týdně do komunity:** zatím ne (nic nového nemá odcházet bez rozhodnutí).
    Komunita by ale časem dala lepší data o českých soutěžích než rešerše. Rozhodnout později.
12. **Co se změní stávajícím hráčům (z revize 1. 12. 2026):** hráč bez rozvrhu týmu počítal dosud s T = 0, teď
    s T = 2 (1.5 #2). A všichni stávající hráči dostanou ambici „držet krok“, aniž by si ji vybrali. Doplňky
    v týdenním plánu bez běžícího plánu:
    - bez rozvrhu: dřív 2 síly, 1 kondice (i intervaly), 1 horní polovina, 3 mobility; teď 1 síla, 0 kondice,
      0 horní poloviny, 3 mobility, bez intervalů;
    - rozvrh 2× týdně: dřív 1 síla, 1 lehká kondice, 1 horní polovina; teď jen 1 síla (a mobilita).

    Knihovna doplňků (`WorkoutRules.weeklyCap`) ambici nezná: i při „držet krok“ dovolí týdně 1 sílu, 1 tvrdou
    kondici, 1 sprinty a 1 horní polovinu (při T = 2). Hráči bez rozvrhu v ní ale klesnou stropy z 2 na 1 (síla,
    tvrdá kondice, plyometrie, sprinty, horní polovina), protože T je teď 2 místo 0.
    **Doporučuji:** T = 2 bez rozvrhu nechat (je to výchozí hodnota z 1.5 #2 a typický týden 1 620 se nemění).
    Stávajícím hráčům nechat „zlepšit se“, tedy dnešní doplňky, dokud ambici sami nezmění; noví hráči začnou na
    „držet krok“. Knihovnu nechat beze změny, protože si z ní hráč vybírá sám; ambici drží týdenní plán.
    **Rozhodnuto 4. 12. 2026 (L19):** T = 2 bez rozvrhu zůstává, knihovna beze změny. Nastavení uložené před zavedením ambice (bez klíče `ambition`, s dokončeným úvodním průvodcem) se načte jako „zlepšit se“ (`LevelAmbition.existingPlayer`), takže stávající hráč má doplňky jako dřív, dokud ambici sám nezmění. Nový hráč začíná na „držet krok“. Po prvním uložení je volba v nastavení.
13. **Doporučení dne během pauzy (z revize Dnes 2. 12. 2026):** rada dne o plánu pauzy neví. Ve volný den píše
    „Střední trénink: bez týmu volitelná jednotka, nebo odpočinek“, i když plán má ten den 4 × 4 nebo je týden
    odpočinku. **Doporučuji:** během pauzy brát typ dne z plánu: den s náročnou jednotkou hlavní, s jinou jednotkou
    střední, volný den a týden odpočinku lehký („odpočinek nebo volný pohyb“).
    **Rozhodnuto 4. 12. 2026 (L20):** během běžícího plánu pauzy bere rada dne typ dne z plánu (`PlanSnapshot.breakDay`): den s intervaly, silou nebo rychlostí je hlavní, s jinou jednotkou (lehký běh, horní polovina) střední, volný den (i den jen s prací se slabší nohou) a každý den týdne odpočinku lehký s textem „odpočinek nebo volný pohyb“. Zápas v kalendáři (přátelák, turnaj) rozhoduje o dnech kolem sebe dál jako v sezóně. Prostá šablona přestávky bez dotazníku zná jen týdny odpočinku, v ostatních jejích týdnech platí dosavadní pravidlo.

---

## Část 5: Stav implementace (1. 12. 2026, větev `feature/level-offseason`)

F1 a F2 jsou v kódu, F3 částečně (cíle a jiné sporty, protože tabulka týdne je sdílená). Rozhodnutí 4.5 mají
doporučené výchozí hodnoty, každé jedna konstanta nebo přepínač:

| # | Výchozí hodnota v kódu | Kde |
|---|---|---|
| 1 | třídy + česká mapa (`CompetitionLevel`, `CzechCompetitions`, úrovně 1–10, názvy česky) | `CompetitionLevel.swift` |
| 2 | rozhoduje počet tréninků: rozvrh > odpověď hráče > výchozí T třídy > 2 (`teamSessionsEstimate`) | `CompetitionLevel.swift` |
| 3 | KP a I. A třída → T = 2 (`defaultTeamSessions`) | `CompetitionLevel.swift` |
| 4 | ambice výchozí „držet krok“ (`LevelAmbition.standard`) pro nové hráče; nastavení z doby před ambicí se načte jako „zlepšit se“ (`LevelAmbition.existingPlayer`, L19); „další úroveň“ na Úrovních je sbalená | `CompetitionLevel.swift`, `Settings.swift`, `LevelsView.swift` |
| 5 | pauza „udržet“ = 2 H + 1 S; dnešní šablona přestávky změněna na totéž (S 1, K 2, H 0, M 1); „víc“ = 4–5 dní nebo „zapracovat na sobě“ | `TrainingPlan.swift`, `BreakPlan.swift` |
| 6 | příprava po pauze až 10 týdnů, když hráč zadal první týmový trénink (`preseasonWeeksAfterBreak = 3...10`) | `TrainingPlan.swift` |
| 7 | jeden nebo víc cílů + slabší noha jako doplněk (původně jeden hlavní cíl; víc cílů 22. 12. 2026, viz „Víc cílů“ níže) | `BreakPlan.swift` |
| 8 | zrušeno (C17): cíl „tělo“ a text 0,7 % týdně z dotazníku zmizely; starý uložený cíl se načte jako síla | `BreakFocus`, `BreakPlanSetup.init(from:)` |
| 9 | testy se nabízejí („Bez testu“ jde vybrat), nejvýš jednou za 2 týdny | `BreakPlanner.tests` |
| 10 | futsal, hokej, squash = těžký den, uberou H; lyže, běžky, jiné uberou E (odvozeno) | `BreakSport.isHard` |
| 11 | úroveň, T ani ambice se nesdílí (`PlayerShareProfile` beze změny, test `theLevelIsNeverShared`) | `Community.swift` |

**Co je v kódu (F1):** L1–L3; typický týden bez historie 450 · T + 720 (`PlanAnchor.typicalTeamSessions`, poznámka
plánu říká počet tréninků); `AppSettings.schedule` bez slotů nese odhadnuté T, takže doplňky, plány i týdenní přehled
počítají s ním; ambice „držet krok“ mění doplňky v sezóně a výchozí stropy týdne (1 S, 1 H jen při T ≤ 1, bez horní
poloviny); otázky v onboardingu a Nastavení → Klub (soutěž, „Týmové tréninky týdně“ 0–6, ambice, text proč se ptáme);
popisek reference karty „jeden portugalský regionální tým, který trénuje třikrát týdně“ (ověřeno 1. 12. 2026: Miguel
2022, Healthcare 10(4):594, Rio Maior SC, „a match (Sunday) and three training sessions“,
https://www.mdpi.com/2227-9032/10/4/594).

**Co je v kódu (F2):** dotazník (otázky 1–8 a test) v Plány → Přestávka, náhled fází a prvního týdne; fáze 3.2
(`BreakPlanner.phases`), týden podle tabulky 3.2 s kartami knihovny podle míst a minut, rozmístění bez 3 těžkých dnů po
sobě a se silou ≥ 2 dny od sebe, brána R8 (≥ 70 %, ≤ 1 červené ráno) jen pro týdny bloku a mostu, lehčí týden vždy
lehčí, (stav 1. 12.: nic se nedohání), 2 týdny pod 50 % → nabídka změnit odpovědi, most k 0,4–0,5 a 0,5–0,6 × B, testy po odpočinku,
v lehčím týdnu a v prvním týdnu mostu, od týdne prvního týmového tréninku návrh přípravy. Týdenní plán ukazuje jednotky
pauzy v hráčových dnech (`ActivitySuggester.breakWeek`), „Hotovo“ uloží i kartu knihovny.

**Opravy po revizi (1. 12. 2026):**

- Pauza naplánovaná před posledním zápasem začne až po něm. Do té doby běží týden, doplňky i rada dne jako bez ní;
  plán ukazuje „Začíná 7. prosince“.
- Další zápas z rozpisu je první zápas nové sezóny, jen když je v budoucnu a aspoň 3 týdny po posledním zápase
  (bez posledního zápasu 3 týdny od dneška). Zápas o pár dní později znamená, že sezóna ještě běží. Jinak je pauza
  bez konce. Řádek s koncem v náhledu odpovídá plánu („končí prvním týmovým tréninkem“, „pět týdnů před prvním
  zápasem“, nebo „bez konce“).
- Jeden den nemá nikdy dvě jednotky, které se zapisují stejně (plyometrie se zapisuje jako síla). Celý týden jde
  tedy odškrtnout a brána 70 % i nabídka po dvou slabých týdnech počítají správně.
- Týdny odpočinku a týdny pryč v minulosti nejsou „splněno“ ani „vynecháno“, jen „Týden odpočinku“ a „Pryč“.
- Sedm dní týdenního plánu bere dny příštího týdne z příštího týdne plánu: týden pryč zůstane prázdný, po konci
  pauzy jsou zpět týmové tréninky.
- Data pauzy jsou uložená v poledne, takže cesta o pár časových pásem neposune týden.
- Nový dotazník po skončené pauze začne s novými daty a převezme jen preference (cíl, dny, minuty, místa, test).
  Nový plán dostane nový výchozí týden B.
- F1: „Nevím“ u české soutěže smaže i třídu, takže T = 2 a text „nevíme, jakou soutěž hraješ“. Když hráč zadá
  počet tréninků sám, tlačítko „Použít odhad“ ho vrátí na odhad.

**Opravy po revizi Dnes (2. 12. 2026):**

- Během pauzy neplatí týmový rozvrh ani mimo plán týdne: doporučení dne, knihovna doplňků, cílová zátěž a karta po
  tréninku berou tým jako přerušený (`TrainingPlanner.pausesTeam`, `WeeklySchedule.paused`).
- „Bez týmu a zápasů odpadají pravidla kolem zápasu“ platí jen bez zápasu. Přátelák nebo turnaj v kalendáři během
  pauzy drží dny kolem sebe jako v sezóně (`WEEK_PLANNING.md` část 6).
- Týdenní přehled a hodinky berou tým během pauzy také jako přerušený: „Příští týden“ v přehledu neukazuje týmové
  tréninky, nedělní připomínka na ně nečeká a hodinky v jejich čase nevyzývají ke startu (`WatchSettings.teamPause`;
  `WEEK_PLANNING.md` části 5 a 6).

**Odchylky od textu výše (k rozhodnutí):**

- **Odpočinek:** pravidlo říká 1 týden při L ≤ 3, příklad léta (L = 4) ale 1 týden. Kód drží příklad: 1 týden při
  L ≤ 4, jinak 2.
- **Minimální dávka:** tabulka 3.2 dává cíli síla (2 a 3 dny) a rychlost (2 dny) jen jedno H; tvrzení „H ≥ 2 ve všech
  řádcích“ platí jen pro udržet a vytrvalost. Kód drží tabulku.
- **X6 (plavecké intervaly)** jsou v knihovně těžká jednotka, proto jsou v H, ne v E.
- **Slabší noha** nemá `ActivityKind.ballWork`: je jen na obrazovce plánu, nepočítá se do brány ani týdenního plánu
  (nový druh aktivity by zasáhl watch a widgety).
- **Nepřeneseno:** přesun 1 vynechané jednotky v týdnu (stav 1. 12.; od 22. 12. přesun je, část „Zameškané dny“), „≥ 10 dní nic → blok o stupeň níž“
  (kód jen opakuje týden), zastavení při nemoci (platí stávající pravidla), učení T ze záznamů (1.5 #3), řádek „ve tvé
  soutěži“ na kartě a růst objemu pro „připravit se výš“ (F4).

---

### Víc cílů (22. 12. 2026, Martinův požadavek)

- **Pořadí cílů:** vytrvalost a síla jako základ, rychlost nakonec, nejblíž týmové přípravě (`BreakFocus.sequence`;
  Issurin 2010: akumulace → transmutace → realizace). Bridge přináší rychlost a změny směru vždy.
- **„V každém týdnu“ (výchozí):** každý týden obsahuje všechny cíle (`BreakPlanner.layout(_ focuses:days:)`, řádky
  pro 2–5 dní). Rychlost nikdy není ve stejný den jako běh (H, E), páruje se se silou: výbušnou sílu a rychlost
  souběžný vytrvalostní trénink tlumí nejvíc, hlavně ve stejné jednotce (Schumann 2022, metaanalýza 43 studií;
  maximální síla a hypertrofie tlumené nejsou). Rychlost přibude až ve druhé polovině prostředních týdnů.
- **„Jeden po druhém“:** prostřední týdny (bloky, lehčí týden, udržovací) se rozdělí na stejné úseky v pořadí cílů.
  Každý úsek dostane rozvrh jednoho cíle. Když by úsek měl méně než 2 týdny, plán se chová jako „V každém týdnu“.
- **Proč obě možnosti:** blokové řazení přineslo jen malou výhodu ve VO2max (Mølmen 2019, metaanalýza).
  Při stejném objemu rozdíl nebyl (Almquist 2022, *Front Physiol* 13:837634). Víc rozhoduje pořadí (základ, pak rychlost) než způsob střídání.
- **Text v dotazníku:** „Víc cílů znamená pomalejší pokrok v každém z nich.“
- Testy: test v prvním týdnu bridge podle posledního cíle v pořadí (rychlost/síla → kamera, jen vytrvalost → IFT).
  Těžké kardio na kole jen když síla vede týden bez vytrvalosti.
- Rozvrhy pro víc cílů a hranice „2 týdny na úsek“ jsou návrh aplikace, žádná studie je netestovala (D).

### Zameškané dny (22. 12. 2026, Martinův požadavek)

Martin chtěl, aby aplikace byla přísnější: když hráč den nesplní, plán se hned upraví a notifikace mu řekne, že má dnes jít
trénovat. Nahrazuje větu „nic se nedohání“ z 3.2. Kód: `BreakMissed.swift`, texty `MissedDayStrings.swift`, testy
`BreakMissedTests`. Platí jen pro plán pauzy, který jediný má plánované dny. Příprava a návrat mají počty za týden bez dní,
takže tam nelze nic zameškat. Všechny hodnoty níže jsou návrh aplikace (D), žádná studie je netestovala.

- **Zameškané:** den plánu s jednotkou z knihovny, který skončil, a není zapsáno nic, co ji splnilo (hotový záznam téhož
  dne s toutéž kartou nebo stejným druhem práce, `ActivityLogEntry.counts(as:)` nebo `kind`). Záznam splní jen jednu
  jednotku. Jednotka dodělaná později v témže týdnu (přebývající záznam na pozdější den) se počítá jako splněná. Částečně
  splněný vedený trénink se počítá jako splněný, jako v týdenních počtech plánu; přerušený a neohodnocený pokus z hodinek
  (`ActivityLogEntry.isAbortedAttempt`, pád nebo restart) splněný není (rozhodnutí 22. 12. 2026). Jednotka bez karty (míčová práce slabší
  nohou) se nikdy nepočítá jako zameškaná. Dny před dnem, kdy byl plán vytvořen (`TrainingPlan.created`), a týdny
  odpočinku a pryč se nikdy nepočítají. Uložený plán bez `created` se v prvním týdnu neposuzuje.
- **Přesun:** zameškaná jednotka zůstane na svém dni, označená, a kopie se přesune na nejbližší den od dneška do neděle téhož
  týdne (dnes první), který projde pravidly: zápas v kalendáři drží své dny (`ActivitySuggester.nearMatch`, tedy stejná
  pravidla jako týdenní plán), žádná těžká jednotka (H, S, P nebo karta s těžkou třídou) na dni ani vedle dne s jinou těžkou
  jednotkou (včetně zapsaných), nejvýš 2 jednotky za den. Ostatní jednotky týdne zůstávají na svých dnech. Přes týden se
  nepřesouvá.
- **Bez místa:** vypadne jednotka týdne s nejnižším pořadím, ale jen taková, po jejímž odebrání se zameškané místo najde. Pořadí
  (vyšší zůstává): hlavní cíl pauzy (vytrvalost → H, síla → S, rychlost → P, bez cíle H), ostatní těžké, lehký běh, horní
  tělo a střed těla, mobilita, míčová práce. Při shodě vypadne jednotka později v týdnu. Nepomůže-li nic, vypadne sama
  zameškaná jednotka. Pořadí vychází z toho, že rozvrh (`BreakPlanner.layout`) vypisuje hlavní jednotku cíle první.
- **Plán:** přesun je v rozvržení týdne, které čte týdenní plán, rada dne i obrazovka plánu (`PlanWeekTarget.layout`,
  `BreakSession.missed`, `movedFrom`, `dropped`). Zameškaný den je označen křížkem a barvou, přesunutá jednotka „Původně: út“.
  Zameškaná a vypadlá jednotka nemá na svém dni odkaz na kartu, takže z ní nejde spustit.
- **Notifikace** (jen místní, nic neopouští telefon; přepínač „Zameškané tréninky“ v Nastavení, výchozí zapnuto): ve dni s
  jednotkou ve 18:00, pokud ještě není zapsaná; následující ráno v 8:00, pokud zameškaná, s tím, co dnes plán chce („Včerejší
  trénink chybí“). Ranní text se počítá, jako by dny před ním byly splněné podle plánu a ten den ne (`adapt` na záznam
  s těmito jednotkami), takže nic v něm není odhad o dřívějších dnech. Zameškaná neděle se do dalšího týdne nepřenáší, ranní
  připomínka po ní se neplánuje. Plánuje se dopředu a po každé změně záznamu, plánu, zápasů nebo při otevření aplikace se
  vše přestaví, takže zapsání jednotky zruší její čekající připomínky. Nejvýš 12 čekajících (`PhoneReminder.missedDayLimit`);
  bez povolení chodí tiše (provisional), stejně jako týdenní přehled.
- **Tón:** přísný, trochu drzý, nikdy urážlivý, nic o těle ani vzhledu, žádná lékařská tvrzení ani slova o zranění. Bez
  rodově příznakových tvarů o hráči (česky a polsky „Včerejší trénink chybí“, ne „vynechal jsi“; francouzsky „tu“). Test
  `theTextsNeverUseAGenderedPastTenseAboutThePlayer` hlídá seznam tvarů, není to důkaz.
- **Nepřeneseno:** přesun přes hranici týdne a posun ostatních jednotek, aby se uvolnil den (jen odebrání nejnižší).

## Co není ověřené

- **Počet tréninků v českých soutěžích:** jen názor jednoho trenéra (2011), jeden tým KP (3 hráči) a jeden
  hrající trenér okresu. Pro 2. ligu, ČFL a MSFL nic. Článek trenink.com [2] jsem nepřečetl celý (stránka
  nešla načíst kvůli certifikátu), cituji jen úryvek z vyhledávání.
- **Konec podzimní části** v jednotlivých krajích jsem neověřil.
- **Detrénink u amatérů:** skoro všechna data jsou z profesionálů a poloprofesionálů. Studii amatérů
  v přechodném období (12 hráčů, 2025, ResearchGate) jsem našel, ale nepřečetl, proto ji necituji.
- **Sprint za 6 týdnů u amatérů** [26] nemá kontrolní skupinu bez tréninku.
- **Velikost zlepšení u amatérů** se může lišit od studií (začínají níž, mohou zlepšit víc) [odvozeno].
- **Fáze, počty jednotek, 0,6 × B v mostu, 70 % a 50 % u vynechávání** jsou výchozí hodnoty aplikace,
  žádná studie je netestovala.
- **Bosquet 2013:** v kolika týdnech přesně síla klesá, jsem z plného textu neověřil (jen abstrakt).

## Zdroje

1. Systém fotbalových soutěží v Česku. Wikipedie, revize 16. 4. 2026. https://cs.wikipedia.org/wiki/Syst%C3%A9m_fotbalov%C3%BDch_sout%C4%9B%C5%BE%C3%AD_v_%C4%8Cesku [stránka přečtena 30. 11. 2026]
2. Formánek J. Týdenní mikrocyklus: Modelové příklady tréninkového týdne. trenink.com, 8. 11. 2011. http://trenink.com/index.php/trenink/herni-trenink/2341-tydenni-mikrocyklus-modelove-piklady-treninkoveho-tydne [jen úryvek z výsledků vyhledávání; stránka nešla načíst kvůli certifikátu]
   2b. Letní přípravné období (ČFL) – tréninkový plán. trenink.com. http://www.trenink.com/index.php/trenink/herni-trenink/2028-letni-pripravne-obdobi-cfl-treninkovy-plan [jen úryvek z výsledků vyhledávání]
3. Bílek F. Zimní příprava začíná i amatérům. Nepřepalte start, radí expert Deníku. Žatecký a lounský deník, 14. 1. 2025 (Petr Loos, hrající trenér Holedeče, okresní přebor). https://zatecky.denik.cz/fotbal-okres/expert-deniku-fotbal-v-zime-amateri-zimni-priprava-zraneni/ [článek přečten]
4. Vilím J. Analýza zatížení při tréninku a utkání u hráčů fotbalu. Bakalářská práce, UK FTVS, Praha 2025 (FK Čáslav, krajský přebor). https://dspace.cuni.cz/bitstream/handle/20.500.11956/206381/130448212.pdf [plný text: metody, tabulky 12–13, diskuse; cituje Janko 2025 a Koukola 2025, ty jsem nečetl]
5. Miguel M, Cortez A, Romero F, Loureiro N, García-Rubio J, Ibáñez SJ. Daily and weekly external loads in the microcycle: Characterization and comparison between playing positions on amateur soccer. Front Sports Act Living 2022;4:943367. https://doi.org/10.3389/fspor.2022.943367 [plný text: účastníci, struktura týdne, tabulka 2]
6. Kaldaras V, Michailidis Y, Gissis I, Metaxas TI. The Running Performance of Amateur Football Players in Matches with a 1-4-3-3 Formation in Relation to Their Playing Position and the 15-min Time Periods. Appl Sci 2024;14:7036. https://doi.org/10.3390/app14167036 [plný text: metody]
7. Gebert A, Gerber M, Pühse U, Stamm H, Lamprecht M. Injury Prevention in Amateur Soccer: A Nation-Wide Study on Implementation and Associations with Injury Incidence. Int J Environ Res Public Health 2019;16(9):1593. https://doi.org/10.3390/ijerph16091593 [plný text; počet tréninků podle ligy neuvádí]
8. Oliveira R, Brito JP, Martins A, Mendes B, Marinho DA, Ferraz R, Marques MC. In-season internal and external training load quantification of an elite European soccer team. PLoS One 2019;14(4):e0209393. https://doi.org/10.1371/journal.pone.0209393 [převzato z `algorithms/PLANNING.md` §2.1, znovu nečteno; oprava z roku 2024 neověřena]
9. Bangsbo J, Iaia FM, Krustrup P. The Yo-Yo intermittent recovery test: a useful tool for evaluation of physical performance in intermittent sports. Sports Med 2008;38(1):37–51. https://doi.org/10.2165/00007256-200838010-00004 [plný text, odstavec o úrovních; skupina 1 810 m je v článku „moderately trained soccer players“]
10. Tomeš P. Kdy začne jarní část nižších soutěží? Kdy bude finiš? Rychnovský deník, 15. 1. 2025. https://rychnovsky.denik.cz/fotbal/fotbal-jarni-cast-sezony-2024-2025-start-konec-terminy-kfs-region-pohar-hejtmana/ [článek přečten; Královéhradecký kraj, sezóna 2024/25]
11. Silva JR, Brito J, Akenhead R, Nassis GP. The Transition Period in Soccer: A Window of Opportunity. Sports Med 2016;46(3):305–313. https://doi.org/10.1007/s40279-015-0419-3 [abstrakt přes Europe PMC; navržený program z plného textu jsem neviděl]
    11b. Bohemian Football League. Wikipedia. https://en.wikipedia.org/wiki/Bohemian_Football_League [stránka přečtena: B-týmy v ČFL a MSFL od 2019/20]
12. Clemente FM, Ramirez-Campillo R, Sarmento H. Detrimental Effects of the Off-Season in Soccer Players: A Systematic Review and Meta-analysis. Sports Med 2021;51(4):795–814. https://doi.org/10.1007/s40279-020-01407-4 [abstrakt přes Europe PMC]
13. Joo CH. The effects of short term detraining and retraining on physical fitness in elite soccer players. PLoS One 2018;13(5):e0196212. https://doi.org/10.1371/journal.pone.0196212 [plný text; procenta změn nejsou v textu, jen v grafech]
14. Rodríguez-Fernández A, Sánchez-Sánchez J, Ramirez-Campillo R, Rodríguez-Marroyo JA, Villa Vicente JG, Nakamura FY. Effects of short-term in-season break detraining on repeated-sprint ability and intermittent endurance according to initial performance of soccer player. PLoS One 2018;13(8):e0201111. https://doi.org/10.1371/journal.pone.0201111 [plný text]
15. Koundourakis NE, Androulakis NE, Malliaraki N, Tsatsanis C, Venihaki M, Margioris AN. Discrepancy between exercise performance, body composition, and sex steroid response after a six-week detraining period in professional soccer players. PLoS One 2014;9(2):e87803. https://doi.org/10.1371/journal.pone.0087803 [plný text, tabulky; procenta jsou můj výpočet z průměrů]
16. Requena B, García I, Suárez-Arrones L, Sáez de Villarreal E, Naranjo Orellana J, Santalla A. Off-Season Effects on Functional Performance, Body Composition, and Blood Parameters in Top-Level Professional Soccer Players. J Strength Cond Res 2017;31(4):939–946. https://doi.org/10.1519/JSC.0000000000001568 [abstrakt přes Europe PMC]
17. Pereira LA, Freitas TT, Pivetti B, Alcaraz PE, Jeffreys I, Loturco I. Short-Term Detraining Does Not Impair Strength, Speed, and Power Performance in Elite Young Soccer Players. Sports 2020;8(11):141. https://doi.org/10.3390/sports8110141 [abstrakt přes Europe PMC]
18. Mujika I, Padilla S. Detraining: loss of training-induced physiological and performance adaptations. Part I a Part II. Sports Med 2000;30(2):79–87 a 30(3):145–154. https://doi.org/10.2165/00007256-200030020-00002, https://doi.org/10.2165/00007256-200030030-00001 [abstrakty přes Europe PMC]
19. Bosquet L, Berryman N, Dupuy O, Mekary S, Arvisais D, Bherer L, Mujika I. Effect of training cessation on muscular performance: a meta-analysis. Scand J Med Sci Sports 2013;23(3):e140–e149. https://doi.org/10.1111/sms.12047 [abstrakt přes Europe PMC]
20. Spiering BA, Mujika I, Sharp MA, Foulis SA. Maintaining Physical Performance: The Minimal Dose of Exercise Needed to Preserve Endurance and Strength Over Time. J Strength Cond Res 2021;35(5):1449–1458. https://doi.org/10.1519/JSC.0000000000003964 [abstrakt přes Europe PMC]
21. Hickson RC, Foster C, Pollock ML, Galassi TM, Rich S. Reduced training intensities and loss of aerobic power, endurance, and cardiac growth. J Appl Physiol 1985;58(2):492–499. https://doi.org/10.1152/jappl.1985.58.2.492 [abstrakt přes Europe PMC]
22. Bickel CS, Cross JM, Bamman MM. Exercise dosing to retain resistance training adaptations in young and older adults. Med Sci Sports Exerc 2011;43(7):1177–1187. https://doi.org/10.1249/MSS.0b013e318207c15d [abstrakt přes Europe PMC]
23. Helgerud J, Engen LC, Wisløff U, Hoff J. Aerobic endurance training improves soccer performance. Med Sci Sports Exerc 2001;33(11):1925–1931. https://doi.org/10.1097/00005768-200111000-00019 [abstrakt přes Europe PMC]
24. Helgerud J, Rodas G, Kemi OJ, Hoff J. Strength and endurance in elite football players. Int J Sports Med 2011;32(9):677–682. https://doi.org/10.1055/s-0031-1275742 [abstrakt přes Europe PMC]
25. Styles WJ, Matthews MJ, Comfort P. Effects of Strength Training on Squat and Sprint Performance in Soccer Players. J Strength Cond Res 2016;30(6):1534–1539. https://doi.org/10.1519/JSC.0000000000001243 [abstrakt přes Europe PMC]
26. Rey E, Padrón-Cabo A, Fernández-Penedo D. Effects of Sprint Training With and Without Weighted Vest on Speed and Repeated Sprint Ability in Male Soccer Players. J Strength Cond Res 2017;31(10):2659–2666. https://doi.org/10.1519/JSC.0000000000001726 [abstrakt přes Europe PMC]
27. Garthe I, Raastad T, Refsnes PE, Koivisto A, Sundgot-Borgen J. Effect of two different weight-loss rates on body composition and strength and power-related performance in elite athletes. Int J Sport Nutr Exerc Metab 2011;21(2):97–104. https://doi.org/10.1123/ijsnem.21.2.97 [abstrakt přes Europe PMC]
28. Haaland E, Hoff J. Non-dominant leg training improves the bilateral motor performance of soccer players. Scand J Med Sci Sports 2003;13(3):179–184. https://doi.org/10.1034/j.1600-0838.2003.00296.x [abstrakt přes Europe PMC]
29. Woods C, Hawkins R, Hulse M, Hodson A. The Football Association Medical Research Programme: an audit of injuries in professional football – analysis of preseason injuries. Br J Sports Med 2002;36(6):436–441. https://doi.org/10.1136/bjsm.36.6.436 [abstrakt přes Europe PMC]
30. Krutsch W, Hadji A, Tröß T, Szymski D, Aus der Fünten K, Gärtner B, Alt V, Meyer T. No increased injury incidence in the German Bundesliga after the SARS-CoV-2 virus lockdown. Arch Orthop Trauma Surg 2022;142(7):1571–1578. https://doi.org/10.1007/s00402-021-04060-2 [abstrakt přes Europe PMC]
31. Gebert A, Gerber M, Pühse U, Gassmann P, Stamm H, Lamprecht M. A comparison of injuries in different non-professional soccer settings: incidence rates, causes and characteristics. Open Sports Sci J 2019;12:28. https://doi.org/10.2174/1875399X01912010028 [plný text]
32. Kekelekis A, Kounali Z, Kofotolis N, Clemente FM, Kellis E. Epidemiology of injuries in amateur male soccer players: a prospective one-year study. Healthcare 2023;11(3):352. https://doi.org/10.3390/healthcare11030352 [plný text]
33. Fernandez-Rio J, González-Víllora S, Valero-Valenzuela A, et al. Accelerometry-measured physical activity in amateur footballers. Is it enough to obtain health benefits? Sustainability 2020;12(11):4477. https://doi.org/10.3390/su12114477 [plný text]

Ze zdrojů v repozitáři (nepřečteno znovu): Sæterbakken 2019 a ostatní studie úrovní (`LEAGUE_LEVELS.md`),
Oliveira 2019, Rønnestad 2011, Wilson 2012, Bosquet 2007 (`algorithms/PLANNING.md`), Nicholson 2021, Dupont 2004
(`algorithms/WORKOUTS.md`), Altmann 2021 (`FITNESS_TESTS.md`), ACSM 2016 (`BODY_COMPOSITION.md`).
