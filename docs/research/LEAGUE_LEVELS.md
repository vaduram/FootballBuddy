# Úrovně soutěží: jak náročné jsou a o kolik se liší

Rešerše 29. 11. 2026 pro obrazovku „Úrovně“ (srovnání soutěží v komunitě) a soutěž na kartě hráče.
Kód: `Packages/AppCore/Sources/AppCore/LeagueLevels.swift` (mediány soutěží, pořadí podle náročnosti,
odstup k další úrovni, tabulka ze studií), `LevelStrings.swift` (texty v 6 jazycích),
`iOSApp/Community/LevelsView.swift`. Testy: `LeagueLevelsTests`.

Značky: **[pro]** = data jen z profesionálů, **[odvozeno]** = moje úvaha nebo výpočet, ne údaj ze zdroje.
U každého zdroje je, co jsem skutečně četl (plný text, abstrakt, nebo citace v jiném článku).

## Shrnutí

1. **Celková vzdálenost se mezi sousedními úrovněmi skoro neliší** (0–3 %, někdy je nižší soutěž
   výš). Jistota střední až vysoká: shoduje se 5 studií z Norska, Anglie, Španělska a Německa.
2. **Rychlý běh a hlavně sprinty se liší víc**, ale ne vždy stejným směrem: o úroveň výš 6–30 % víc
   rychlého běhu a 8–61 % víc sprintů (Norsko, Španělsko, Německo, Mohr 2003), v Anglii naopak nižší
   ligy běhaly rychle víc než Premier League. Jistota střední pro „víc se liší vysoká intenzita než
   celková vzdálenost“, nízká pro velikost rozdílu u amatérských soutěží.
3. **Nejvyšší rychlost v zápase úroveň nerozlišuje:** profesionálové francouzské 1. ligy a elitní
   amatéři 4. ligy dosáhli v zápasech stejné maximální rychlosti (Djaoui 2017). Jistota nízká
   (jedna studie, čísla jsem neviděl, jen abstrakt).
4. **Absolutní čísla ze studií se s hodinkami srovnat nedají.** Studie měří 10–25 Hz vestami nebo
   kamerami, s jinými prahy a minimálními délkami úseků. Na stejném zápase dala 1Hz GPS o 12 % méně
   celkové vzdálenosti a o 37 % méně běhu vysokou intenzitou než kamerový systém (Randers 2010).
   Přenositelné jsou spíš **poměry mezi úrovněmi změřené stejným systémem** než hodnoty samotné.

Z toho plyne návrh obrazovky: hlavní srovnání je se soutěžemi v aplikaci (stejné hodinky, stejná
pravidla), studie jsou jen orientační kontext a „krok o úroveň výš“ se ze studií bere jako
procentní rozdíl, ne jako absolutní cíl.

## Referenční úrovně ze studií

Hodnoty na **celý zápas** (průměr ± SD hráčů, pokud studie SD uvádí). „≥ 19,8 km/h“ = rychlý běh
19,8–25,2 km/h + sprint nad 25,2 km/h, tedy stejné pásmo, které aplikace sdílí jako „rychlý běh“;
u součtu SD neuvádím (studie nedávají kovarianci). Sprinty jsou **vzdálenost**, ne počet.

| Úroveň (v aplikaci) | Studie, vzorek | Systém | Celková vzdálenost (m) | ≥ 19,8 km/h (m) | Sprint > 25,2 km/h (m) | Nejvyšší rychlost |
|---|---|---|---|---|---|---|
| **Elitní profesionálové** | Sæterbakken 2019 [1]: Norsko, nejvyšší liga, 1 klub, 107 pozorování **[pro]** | ZXY rádiový tracking 20 Hz | 11 151 ± 812 | 1 060 (842 ± 278 + 218 ± 112) | 218 ± 112 | – |
| – (jen kontext) | Collins 2025 [2]: MLS 2020–22, 800 hráčů, 1 243 zápasů **[pro]** | Second Spectrum optika 25 Hz, úsek ≥ 0,5 s / sprint ≥ 1 s | 9 950 ± 990 (na 90 min 9 360 ± 840) | 686 ± 242 (na 90 min 647 ± 231) | 166 ± 99 (na 90 min 157 ± 94) | – |
| – (jen kontext) | Barnes 2014 [3]: Premier League 2012/13 **[pro]** | multikamerový systém | +2 % proti 2006/07 (absolutní hodnota v abstraktu není) | 1 151 ± 337 (vysoká intenzita; práh v abstraktu neuveden) | 350 ± 139 | – |
| – (rychlost) | Silva 2025 [4]: Brazílie, 1. liga, 20 hráčů, 6 zápasů **[pro]** | GNSS 10 Hz | – | – | – | 29,1–31,6 km/h (rozsah zápasových špiček) |
| **Nižší profesionální** | Sæterbakken 2019 [1]: Norsko, 2. liga, týž klub, 95 pozorování **[pro]** | ZXY 20 Hz | 11 037 ± 788 | 814 (679 ± 247 + 135 ± 76) | 135 ± 76 | – |
| **Poloprofesionální** | Jackson 2025 [5]: Anglie, 6. úroveň (National League North), tým s hráči na plný úvazek v soutěži plno- i částečně profesionálních klubů, 311 celých zápasů | Polar Team Pro GPS 10 Hz | 10 479 ± 421 | 530 (431 ± 62 + 99 ± 26) | 99 ± 26 (práh 25,1 km/h) | – |
| **Regionální amatéři** | Miguel 2022 [6]: Portugalsko, regionální liga, 1 tým, 23 zápasů, 155 pozorování | PlayerTek GPS 10 Hz | 10 265 ± 963 | 651 (503 ± 198 + 148 ± 111) | 148 ± 111 | – |
| – (rychlost) | Gordon et al. [7]: „high-level amateur“, 17 hráčů, 12 zápasů | GPS 10 Hz (podle abstraktu) | – | – | – | 29,1 ± 2,1 km/h (průměrná zápasová špička) |
| – (jen kontext) | Sæterbakken 2019 [1]: Norsko, 4. úroveň, rezerva téhož klubu (amatéři), 76 pozorování | ZXY 20 Hz | 11 057 ± 953 | 846 (702 ± 309 + 144 ± 103) | 144 ± 103 | – |

**Mediány:** žádná z otevřených studií mediány neuvádí, všude jsou průměry ± SD (Collins 2025
navíc hodnoty na 90 min). Aplikace proto u studií ukazuje průměry a píše to.

**Proč v aplikaci právě tyto řádky [odvozeno]:** elitní a nižší profesionální úroveň jsou ze stejné
studie se stejným systémem (Sæterbakken), takže jejich vzájemný poměr je nejdůvěryhodnější
informace celé tabulky. MLS a Premier League ukazují, jak moc jiné metody mění absolutní čísla:
MLS s minimální délkou úseku má o třetinu méně rychlého běhu než norská liga. Regionální amatéři
jsou Miguel 2022, protože z něj už počítá karta hráče. Norská rezerva (4. úroveň) je jen v textu:
mladí hráči profesionálního klubu nejsou typičtí amatéři.

**Na celý zápas, ne na 90 minut:** Sæterbakken a Jackson uvádějí součty za celý zápas (Jackson jen
hráče, kteří odehráli celých 90 minut), Miguel měl zápasy o délce cca 98 min (10 265 m / 104,6 m/min).
Aplikace ukazuje hodnotu hráče na 90 minut; rozdíl několika procent je proti rozdílu přístrojů malý
a obrazovka studie stejně označuje jako přibližné.

## O kolik se liší sousední úrovně

| Srovnání | Systém | Celková vzdálenost | Rychlý běh / vysoká intenzita | Sprinty | Zdroj, co jsem četl |
|---|---|---|---|---|---|
| Norsko 1. vs 2. liga (týž klub) **[pro]** | ZXY 20 Hz | +1 % (n.s.) | 19,8–25,2: +24 % (n.s.); ≥ 19,8: +30 % [odvozeno ze součtu] | vzdálenost +61 % (p < 0,05) | [1] plný text, tab. 2 |
| Norsko 2. liga vs 4. úroveň (týž klub) | ZXY 20 Hz | 0 % | −3 % | −6 % | [1] plný text |
| Mezinárodní top vs „moderate“ profesionálové **[pro]** | video time-motion | – | +28 % (2,43 vs 1,90 km) | +58 % (0,65 vs 0,41 km) | Mohr 2003 [8], záznam abstraktu (Europe PMC) a citace v Bangsbo 2014 [9] |
| Bundesliga vs 2. Bundesliga, týmové hodnoty **[pro]** | VISTRACK optika 25 Hz | +3 % (d = 0,9) | „fast runs“ +15 % (d = 1,4) | „sprints“ +25 % (d = 1,4) | Link & de Lorenzo 2016 [10], plný text; prahy jsou v tabulce, kterou jsem neviděl. Autoři varují, že v menších stadionech 2. ligy může tracking víc ztrácet hráče |
| LaLiga vs LaLiga 2, týmové hodnoty 2019–23 **[pro]** | TRACAB 25 Hz | +0,5 % | > 21 km/h: +5,8 % | > 24 km/h: +7,8 %; počet úsilí +6,8 % | García-Calvo 2025 [11], plný text, tab. 1 (modelové koeficienty, ne průměry) |
| LaLiga vs LaLiga 2 na minutu efektivní hry **[pro]** | TRACAB 25 Hz | 1. liga o něco **méně** (p = 0,009) | stejně | stejně | Lago-Peñas 2024 [12], plný text, tab. 1 |
| Premier League vs Championship **[pro]** | multikamerový systém | Championship +3 % (11,1 ± 0,9 vs 10,8 ± 1,0 km) | Championship víc | Championship víc | Di Salvo 2013 [13], abstrakt přes vyhledávání |
| Premier League vs Championship vs League One **[pro]** | multikamerový systém | – | nižší ligy **víc** (ES 0,4–1,0) | – | Bradley 2013 [14], abstrakt (repozitář SURE); hráči, kteří sestoupili, běhali víc, kteří postoupili, ne. Yo-Yo IE2 stejné ve všech třech ligách |
| Francie 1. liga vs 4. liga (elitní amatéři) | v abstraktu neuveden | – | – | nejvyšší rychlost v zápase **bez rozdílu** | Djaoui 2017 [15], záznam abstraktu (Europe PMC) |

**Co z toho beru pro aplikaci [odvozeno]:**

- Krok o úroveň výš: celková vzdálenost **0–3 %**, rychlý běh (≥ 19,8 km/h) **0–30 %**, počet
  sprintů **0–25 %**, nejvyšší rychlost **0 %**. Horní meze jsou největší rozdíly změřené stejným
  systémem (Norsko pro rychlý běh, Bundesliga pro sprinty, Bundesliga pro vzdálenost); dolní mez 0,
  protože v Anglii a ve Španělsku po přepočtu na efektivní čas rozdíl mizel nebo se otáčel.
  Poznámka k nejvyšší rychlosti (rešerše 12/2026): 0 % platí pro rychlost naměřenou v zápase (Djaoui 2017 [15]). Ve sprintovém testu se úrovně liší o 1–4 % (Haugen TA, Tønnessen E, Seiler S. Int J Sports Physiol Perform 2013;8(2):148–156, https://doi.org/10.1123/ijspp.8.2.148, jen abstrakt), takže „0 %“ je spíš podhodnocení. Kód (`LeagueLevels.swift`) drží 0, změna čeká na kód.
- Co rozlišuje úrovně, je spíš vysoká intenzita než celková vzdálenost (Bangsbo 2014 to píše
  i jako hlavní bod přehledu [9]), ale nižší soutěž nemusí být „méně náročná“: delší míč, víc
  přechodů a míč víc ve hře mohou znamenat víc rychlého běhu (Bradley 2013 to tak vysvětluje [14]).
- Pro amatérské soutěže (I. A třída, okresní přebor) jsem žádné srovnání sousedních úrovní nenašel.
  Rozsahy výše jsou z profesionálního fotbalu a norské rezervy.

## Proč se studie nedají přímo srovnat s hodinkami

- **Vzorkování:** při 1 Hz GPS podhodnocuje celkovou vzdálenost o 5,7 % a krátké rychlé úseky víc
  (Jennings 2010, citováno v `algorithms/FITNESS.md` §0). Na stejných zápasech: kamerový systém
  10,83 ± 0,77 km a 2,65 ± 0,53 km vysoké intenzity, 5Hz GPS 10,72 a 2,03 km, **1Hz GPS 9,52 ± 0,89
  a 1,66 ± 0,44 km** (Randers 2010 [16], záznam abstraktu; skupiny měly různý počet hráčů).
- **Prahy:** rychlý běh od 19,8 / 21 km/h, sprint od 24 / 25,1 / 25,2 km/h; minimální délka úseku
  0–1 s (MLS 0,5 a 1 s, LaLiga 1 s). Hodinky počítají sprint jen při 2 s nad 25,2 km/h (1 Hz).
- **Počty sprintů** v aplikaci nejsou srovnatelné s ničím ze studií: studie uvádějí hlavně vzdálenost;
  MLS uvádí 9,7 ± 5,2 sprintů na 90 min při 25 Hz a ≥ 1 s, Premier League 57 ± 20 „sprint actions“
  s jinou definicí. Aplikace proto u sprintů hodnoty ze studií neukazuje.
- **Týmové vs hráčské hodnoty:** LaLiga a Bundesliga jsou součty týmu, ostatní na hráče.
- **Výběr hráčů:** jeden klub (Sæterbakken, Miguel, Jackson), hráči s celým zápasem, různé sezóny.

## Co aplikace dělá (návrh podle rešerše)

**Mediány soutěží v aplikaci** (stejné hodinky, stejná pravidla jako srovnání v soutěži,
`docs/COMMUNITY.md`): jen zápasy od 30 minut za posledních 6 týdnů, hráči s aspoň 180 minutami
takových zápasů, bez brankářů. Soutěž má medián až od **5 takových hráčů** (soukromí: jinak by šlo
číslo přiřadit konkrétnímu hráči). Medián se ukazuje s počtem hráčů a nejistotou
±1,2533 · σ / √n, σ = 1,4826 · MAD (normální aproximace střední chyby mediánu; pro 5–10 hráčů hrubá
[odvozeno]).

**Náročnost soutěže:** pro každou metriku pořadí mediánů (nejdřív soutěže ze stejné země). Celkový
index = 100 × průměr čtyř poměrů „medián soutěže / medián všech soutěží“; 100 = prostřední soutěž
v aplikaci [odvozeno]. Rychlý běh a sprinty se mezi soutěžemi liší víc než vzdálenost a rychlost, takže
v indexu přirozeně váží víc, v souladu s rešerší.

**Další úroveň:** nejbližší soutěž v aplikaci, jejíž medián je nad hodnotou hráče i nad mediánem jeho
soutěže (nejdřív ze stejné země). Text: „Na medián soutěže X ti chybí +90 m / 90 min (+23 %)“ a nejistota
mediánu. Když je rozdíl menší než nejistota, aplikace řekne „zhruba stejná úroveň“. Když v aplikaci
náročnější soutěž není, použije krok ze studií jako procenta hodnoty hráče („o úroveň výš ve studiích
až o 30 % víc, někdy nic: pro tebe až +120 m“), u rychlosti „úrovně se v nejvyšší rychlosti jasně neliší“.
Absolutní cíl ze studií aplikace nepočítá: hodinky rychlý běh podhodnocují, takže by rozdíl nadsadil.

**Studie** jsou v samostatné části „Ze studií, jiné přístroje, orientačně“, hodnoty na celý zápas.

## Zdroje

1. Sæterbakken A, Haug V, Fransson D, et al. Match Running Performance on Three Different Competitive Standards in Norwegian Soccer. Sports Med Int Open 2019;3(3):E82–E88. https://doi.org/10.1055/a-0943-3682 [plný text PMC6795532, tabulky 2 a 3 čteny 29. 11. 2026; jednotky „m“ bez uvedení „na zápas“, diskuse píše „summed from an entire match“]
2. Collins JJ, Fernandez Navarro J, McRobert AP, et al. The physical demands of Major League Soccer match-play… PLOS One 2025;20(10):e0334460. https://pmc.ncbi.nlm.nih.gov/articles/PMC12551844/ [plný text přes Europe PMC, tab. 1 a 2]
3. Barnes C, Archer DT, Hogg B, Bush M, Bradley PS. The evolution of physical and technical performance parameters in the English Premier League. Int J Sports Med 2014;35(13):1095–1100. https://doi.org/10.1055/s-0034-1375695 [záznam abstraktu, Europe PMC]
4. Silva H, Nakamura FY, Racil G, et al. Peak match sprinting speed during soccer matches: analysing the pre- and post-peak speed dynamics. Biol Sport 2025;42(1):193–200. https://doi.org/10.5114/biolsport.2024.136089 [záznam abstraktu, Europe PMC]
5. Jackson DT, Blagrove RC, Thain PK, Weldon A, Clark CCT, Kelly AL. Competitive Match Running Speed Demands and Impact of Changing the Head Coach in Non-League Professional Football. Sensors 2025;25:2865. https://doi.org/10.3390/s25092865 [plný text, tab. 1]
6. Miguel M, Oliveira R, Brito JP, et al. External Match Load in Amateur Soccer… Healthcare 2022;10(4):594. https://doi.org/10.3390/healthcare10040594 [plný text, tab. 1; viz `PLAYER_CARD.md`]
7. Gordon D, Ali A, Simpkin AJ, Foskett A. Absolute and relative sprint demands of high-level amateur soccer matches. J Aust Strength Cond 30(5). [abstrakt; viz `PLAYER_CARD.md`]
8. Mohr M, Krustrup P, Bangsbo J. Match performance of high-standard soccer players with special reference to development of fatigue. J Sports Sci 2003;21(7):519–528. https://doi.org/10.1080/0264041031000071182 [záznam abstraktu, Europe PMC; zda ± je SD nebo SE, abstrakt neříká; prahy rychlosti v abstraktu nejsou]
9. Bangsbo J. Physiological demands of football. Sports Science Exchange 2014;27(125):1–6. https://www.gssiweb.org/docs/default-source/sse-docs/sse125_bangsbo.pdf [plný text]
10. Link D, de Lorenzo MF. Seasonal Pacing – Match Importance Affects Activity in Professional Soccer. PLOS ONE 2016;11(6):e0157127. https://doi.org/10.1371/journal.pone.0157127 [plný text bez obrázků tabulek]
11. García-Calvo T, Lobo-Triviño D, Raya-González J, et al. The Evolution of Match Running Performance in the Top Two Spanish Soccer Leagues: A Comparative Four-Season Study. J Funct Morphol Kinesiol 2025;10(1):27. https://doi.org/10.3390/jfmk10010027 [plný text přes Europe PMC]
12. Lago-Peñas C, García-Calvo T, López del Campo R, Resta R, Ponce-Bordón JC. Match running performance is similar in lower and higher competitive standards of Spanish professional soccer accounting for effective playing time. Biol Sport 2024;41(3):39–46. https://doi.org/10.5114/biolsport.2024.132993 [plný text přes Europe PMC]
13. Di Salvo V, Pigozzi F, González-Haro C, Laughlin MS, De Witt JK. Match performance comparison in top English soccer leagues. Int J Sports Med 2013;34(6):526–532. https://pubmed.ncbi.nlm.nih.gov/23184481/ [jen abstrakt z výsledků vyhledávání; stránku PubMed se nepodařilo načíst]
14. Bradley PS, Carling C, Gomez Diaz A, et al. Match performance and physical capacity of players in the top three competitive standards of English professional soccer. Hum Mov Sci 2013;32(4):808–821. https://doi.org/10.1016/j.humov.2013.06.002 [abstrakt, repozitář SURE; čísla v metrech jsem z originálu neviděl. Bangsbo 2014 [9] uvádí 803, 881 a 681 m (> 19 km/h) a 308, 360 a 248 m sprintu, ale pořadí lig v jeho větě nesedí se závěrem studie, proto je nepoužívám]
15. Djaoui L, Chamari K, Owen AL, Dellal A. Maximal Sprinting Speed of Elite Soccer Players During Training and Matches. J Strength Cond Res 2017;31(6):1509–1517. https://doi.org/10.1519/JSC.0000000000001642 [záznam abstraktu, Europe PMC; hodnoty v km/h v abstraktu nejsou]
16. Randers MB, Mujika I, Hewitt A, et al. Application of four different football match analysis systems: a comparative study. J Sports Sci 2010;28(2):171–182. https://doi.org/10.1080/02640410903428525 [záznam abstraktu, Europe PMC]

## Co není ověřené

- Žádná studie sousedních **amatérských** soutěží (např. I. A třída vs krajský přebor). Kroky mezi
  úrovněmi jsou z profesionálů a z jedné norské rezervy.
- Velikost podhodnocení rychlého běhu u Apple Watch neznám (validaci jsem nenašel, viz `FITNESS.md`).
- Mediány soutěží z aplikace jsou z hráčů, kteří se sami přihlásili: nemusí být typičtí pro soutěž.
- Nejistota mediánu (±1,2533 · σ / √n) předpokládá zhruba normální rozložení; pro 5 hráčů je hrubá.
