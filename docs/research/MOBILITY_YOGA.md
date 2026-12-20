# Mobilita a jóga: důkazy, katalog cviků, sety, připomínky

Podklad pro story #298 (rodič #297). Stav k 30. 11. 2026. Jen rešerše a návrh, žádný kód.

**Fáze 1 je postavená** (větev `feature/mobility-yoga`): katalog, všech 31 setů, délky vzorcem, brána bolesti, pravidla dne a hodinky. Co aplikace dělá a které výchozí volby za rozhodnutí z §6 použila, je v [../MOBILITY.md](../MOBILITY.md).

Navazuje na: [algorithms/WORKOUTS.md](algorithms/WORKOUTS.md) (karta M1, §5.1 délka plánu na hodinkách), [algorithms/PAIN.md](algorithms/PAIN.md) (§3 rutiny podle partie, §4 hranice MDR), [../PAIN_LOG.md](../PAIN_LOG.md), [WEEK_PLANNING.md](WEEK_PLANNING.md) (MD-1 nejvýš 15 min mobility, mobilita max. 3× týdně), [DAY_PLANNING.md](DAY_PLANNING.md) (připomínka spánku). Kód: `Workouts.swift` (M1, B1–B4), `GuidedPlan.swift`, `GuidedRun.swift`, `WarmUp.swift`, `TrainingPrompts.swift`, `iOSApp/Reminders.swift`, `Shared/GuidedHealthConfiguration.swift`.

Konvence (stejné jako DAY_PLANNING.md):

- **Jistota** je *vysoká*, *střední* nebo *nízká*.
- **Ověřeno** = stojí to ve zdroji, který jsem v této session otevřel (většinou abstrakt, u některých plný text; u každého zdroje v §7 je napsáno co).
- **Sekundárně** = číslo mám z textu, který zdroj cituje, originál jsem nečetl.
- **Odvozeno (D)** = náš návrh nebo výchozí hodnota aplikace. Žádná studie ho netestovala.
- Značky [Y1]–[Y34] odkazují na seznam zdrojů v §7.

---

## 0. Shrnutí pro Martina

1. **Před tréninkem a zápasem: dynamicky.** Statická výdrž ≥ 60 s na sval sníží sílu izolovaného svalu (ES −0,84 při ≥ 60 s), ale skok a sprint ne (skok ES +0,15; Warneke 2024 [Y35]). Kratší výdrže skoro nic nedělají a v plné rozcvičce s dynamickým pohybem potom je vliv zanedbatelný [Y1, Y2, Y3, Y5]. *Jistota: vysoká.*
2. **Po tréninku strečink regeneraci neurychlí.** Na sílu ani na bolest svalů za 24–72 h nepomohl [Y6]. Panel expertů ho jako regeneraci nedoporučuje, ale nechává ho na chuti hráče [Y5]. *Jistota: střední (málo studií, nízká kvalita).*
3. **Rozsah pohybu dlouhodobě roste,** když se protahuje pravidelně aspoň 2 týdny. Statický strečink a PNF víc než dynamický [Y8]. Dávka (pravidlo P5, zmírněno 20. 12. 2026, rozhodnutí C14): aspoň 5 min týdně na sval aspoň ve 3 dnech v týdnu (naše volba v rozmezí zdrojů: ACSM 2011 [Y10] aspoň 2–3 dny, Thomas 2018 [Y9] aspoň 5 dní). Původně „aspoň 5 dní“ jen podle Thomas 2018 [Y9]; větší a novější Konrad 2024 [Y36] vliv frekvence, objemu ani intenzity nenašel, Arntz 2023 [Y37] našel vliv počtu opakování a času pod tahem); panel expertů radí 2–3 série denně po 30–120 s [Y5]. *Jistota: vysoká, že roste; střední pro přesnou dávku.*
4. **Zranění: nic neslibovat.** Nejnovější velká metaanalýza (15 studií v analýze, přes 9 000 lidí) účinek strečinku na zranění nenašla, jistota důkazů velmi nízká [Y12]. Menší metaanalýza našla méně svalových zranění, ale jen ze 3 studií [Y13]. Ve fotbale samotný strečink zadních stehen nepomohl, Nordic ano [Y14]. *Jistota: střední, že spolehlivý účinek není prokázán.*
5. **Jóga:** v malé studii u sportovců zlepšila ohebnost a rovnováhu [Y16]. Mobilitní trénink obecně výkon sportovců nezhoršuje [Y18]. U profi fotbalistů 12 týdnů jógy 2× týdně nezhoršilo sprint ani změny směru (jen konferenční abstrakt) [Y17]. V randomizovaných studiích je stejně bezpečná jako běžné cvičení [Y19]. *Jistota: nízká až střední.*
6. **Dýchání:** pomalé dýchání (kolem 6 dechů za minutu) zvedá HRV během cvičení a krátce po něm [Y20]. 15 min před spaním po 30 dní zlepšilo subjektivní spánek oproti sociálním sítím [Y21]. Po sprintových intervalech ale 10 min dýchání nepřineslo nic [Y22]. *Jistota: nízká až střední.* Nabízet jako zklidnění, ne jako lék na spánek.
7. **Sety:** 9 partií, každá v krátké (3–4 min) a dlouhé (6–10 min) verzi, plus 6 celých setů od 3 do 30 min. Délka se počítá vzorcem z výdrží, stran a přechodů (§3.1) a přesně odpovídá časové ose na hodinkách.
8. **Hodinky:** každý blok je časovaný, hráč v pozici nic neťuká. Výměna strany 5 s, přechod na další cvik 15 s, haptika na začátku a na konci každé výdrže.
9. **Připomínky:** vypnuté, dokud je hráč nezapne. Nejvýš 1 denně, tichý čas, po 3 ignorovaných řidší, žádné série ani výčitky (§4).
10. **Bolest:** deník bolesti sety nikdy nevybírá ani nenabízí. Partii z deníku jen vynechá. To drží hranici MDR z PAIN.md §4.

**Doporučení:** fáze 1 = katalog, sety, délky a hodinky (§5.6). Připomínky až ve fázi 3. Rozhodnutí, která potřebuju od tebe, jsou v §6.

---

## 1. Co říkají důkazy

### 1.1 Před tréninkem a zápasem: statický nebo dynamický strečink

- **Systematický přehled [Y1].** Výkon těsně po strečinku: statický −3,7 %, dynamický +1,3 %, PNF −4,4 %. Statický ≥ 60 s na svalovou skupinu −4,6 %, kratší než 60 s jen −1,1 %. **Ověřeno** (abstrakt). *Jistota: vysoká.*
- **Starší přehled 106 studií [Y2].** Výdrž < 30 s: −1,1 %. Výdrž 30–45 s: −1,9 % a nevýznamně. Od 60 s je pokles pravděpodobný. **Ověřeno** (abstrakt). *Jistota: vysoká.*
- **Strečink uvnitř plné rozcvičky [Y3].** 20 hráčů týmových sportů. Krátký statický (podle zkratek v abstraktu 5 s nebo 30 s) nebo dynamický strečink v plné rozcvičce nezměnil sprint, výskok ani změnu směru. Hráči si ale mysleli, že se strečinkem budou lepší. **Ověřeno** (abstrakt). *Jistota: střední (malá studie).*
- **Dynamický strečink [Y1, Y4]** dává malé zlepšení výkonu, když je hotový pár minut před aktivitou. **Ověřeno** pro [Y1]; [Y4] jen sekundárně. *Jistota: střední.*
- **Panel expertů 2025 [Y5]** (95 % shody): nedoporučuje statický strečink delší než 60 s na sval před maximálním nebo výbušným výkonem. Krátký statický uvnitř dynamické rozcvičky a dynamický strečink výkon nesnižují. **Ověřeno** (plný text).
- **PNF před výkonem** výkon krátkodobě snižuje [Y1, Y11]. *Jistota: střední.*
- **Pro fotbal** už aplikace má rozcvičku FIFA 11+ s důkazem méně zranění u amatérů (IRR 0,61, Thorborg 2017, v PLANNING.md §2.5). Mobilita ji nemá nahrazovat.

### 1.2 Po tréninku, po zápase a zvlášť

- **Strečink po zátěži [Y6]:** metaanalýza 10 RCT (229 lidí). Na obnovu síly nic (ES −0,08). Na bolest svalů za 24, 48 a 72 h nic (ES −0,09 až −0,24, CI −0,70 až 0,28). Jistota důkazů velmi nízká. Autoři radí doporučení nedávat. **Ověřeno** (abstrakt). *Jistota: střední.*
- **Panel expertů [Y5]** (100 % shody): strečink jako regeneraci nedoporučuje, „může být ponechán na individuální preferenci“. **Ověřeno.**
- **Vyklusání obecně** regeneraci neurychluje (Van Hooren & Peake 2018, ve WORKOUTS.md).
- **Pěnový válec [Y26]:** metaanalýza. Před výkonem malé krátkodobé zlepšení ohebnosti a sprintu bez ztráty síly. Po výkonu malé snížení bolesti svalů. **Ověřeno** (plný text): před výkonem ohebnost +4,0 % (g 0,34), sprint +0,7 % (g 0,28); po výkonu bolest −6 % (g 0,47), sprint a síla beze změny. *Jistota: střední.*

**Pro aplikaci:** sety po zápase jsou „pro pocit a pohyb“. Text nesmí slibovat rychlejší regeneraci.

### 1.3 Rozsah pohybu: co funguje a v jaké dávce

- **Jednorázově [Y7]:** jakékoli protažení zvětší rozsah hned po cvičení (SMD 0,56). Statický, dynamický i PNF stejně (p = 0,72). **Ověřeno** (plný text). *Jistota: vysoká.*
- **Dlouhodobě [Y8]:** 77 studií, 186 efektů. Strečink aspoň 2 týdny rozsah zvětší. PNF a statický víc než dynamický nebo švihový. Intenzita, délka a frekvence vyšly jako nevýznamné. **Ověřeno** (abstrakt). Kvadricepsy měly jen 3 měření bez významného zlepšení (sekundárně přes [Y5]). *Jistota: vysoká, že roste.*
- **Dávka za týden [Y9]:** rozhoduje celkový čas za týden, ne čas v jedné jednotce. Doporučení zdroje: aspoň 5 min týdně a aspoň 5 dní v týdnu, statický strečink; aplikace od 20. 12. 2026 žádá aspoň 3 dny (P5, naše volba; ACSM [Y10]: aspoň 2–3 dny). **Ověřeno** (abstrakt). *Jistota: střední.*
- **ACSM 2011 [Y10]:** výdrž 10–30 s (u starších 30–60 s), celkem 60 s na cvik, 2–4 opakování, aspoň 2–3 dny v týdnu, denně je nejlepší. PNF: stah 3–6 s na 20–75 % maxima, pak 10–30 s protažení. **Ověřeno** (plný text; frekvence jen ze sekundárních souhrnů). *Jistota: vysoká (konsenzus).*
- **Panel expertů [Y5]:** pro okamžitý rozsah aspoň 2 výdrže po 5–30 s. Dlouhodobě statický nebo PNF, 2–3 série denně po 30–120 s na sval. **Ověřeno.**
- **PNF [Y11]:** stah 3–10 s, preferuje se 6 s. Studie Feland a Marin (citovaná v [Y11]) našla 20 %, 60 % i 100 % maximální síly stejně účinné. **Ověřeno** (plný text přehledu); původní studii jsem nečetl.
- **Mobilitní trénink u sportovců [Y18]:** ve 20 z 22 studií měl nějaký přínos a výkon dlouhodobě nezhoršil. **Ověřeno** (abstrakt). Co přesně říká o józe, jsem nečetl (plný text nedostupný).

### 1.4 Zranění: co je a co není ukázané

| Zjištění | Zdroj | Jistota |
|---|---|---|
| Strečink vs. cokoli: OR 0,945 (0,83–1,08), 15 studií, 9 002 lidí. Žádný účinek na svalová, šlachová ani kloubní zranění. GRADE velmi nízká. Akutní účinek (strečink těsně před hrou) nikdo netestoval. | Afonso 2026 [Y12], abstrakt | střední |
| Statický strečink: méně svalových zranění, OR 0,37 (0,16–0,85), I² 63 %. Na šlachy ne. Data o svalových zraněních jen ze 3 studií (sekundárně). | Takeuchi 2024 [Y13], abstrakt přes vyhledávání | nízká |
| Elitní fotbal: samotný strečink zadních stehen počet natažení nesnížil. Nordic spolu se strečinkem v rozcvičce ano. | Arnason 2008 [Y14], abstrakt | střední |
| Strečink v RCT: RR 0,963, bez účinku. | Lauersen 2014 (ve WORKOUTS.md) | střední |
| Panel expertů: strečink k prevenci zranění obecně nedoporučuje (85 %), „první důkazy“ naznačují méně svalových zranění. | [Y5] | konsenzus |
| Strečink v rozcvičce s dynamickým pohybem potom je doporučen „pro snížení svalových zranění“ (formulace autorů, ne výsledek nové studie). | Behm 2016 [Y1] | nízká |

**Pro aplikaci:** stávající text karty M1 („Strečink ve studiích zranění nesnížil, aplikace to proto netvrdí“) sedí. Prevence zranění zůstává u Nordic, Copenhagen a FIFA 11+.

### 1.5 Jóga u sportovců a v týmových sportech

- **Vysokoškolští sportovci [Y16]:** 26 mužů, nerandomizovaně. 10 týdnů jógy 2× týdně. Lepší předklon v sedu (p = 0,01), ohebnost ramen (p = 0,03) a stoj na jedné noze (p = 0,05). Kontrola beze změny. **Ověřeno** (abstrakt přes více zdrojů). *Jistota: nízká.*
- **Profesionální fotbalisté [Y17]:** 21 hráčů (U23 a B tým), 12 týdnů, 2 jógové lekce po 60 min týdně navíc (pránájáma, ásany, jóga nidra). Sprint na 5, 10 a 20 m, zigzag ani deficit změny směru se proti kontrole nezhoršily. Jde o konferenční abstrakt ECSS 2023, malý vzorek, nízká síla testu. *Jistota: nízká.*
- **Systematický přehled jógy u profi fotbalistů** ([RBFF 2024](https://www.rbff.com.br/index.php/rbff/en/article/view/1433), 15 článků) hlásí zlepšení ohebnosti, rovnováhy i rychlosti. Časopis je malý a v abstraktu chybí hodnocení zkreslení. Necituji ho jako důkaz.
- **Ragbisté [Y40]:** 8 týdnů jógy u mužů, jen udržení ohebnosti zadní strany stehen, sprint beze změny. Jen abstrakt. *Jistota: nízká.*
- **Bezpečnost [Y19]:** 94 RCT, 8 430 lidí. Jóga měla stejně nežádoucích příhod jako běžná péče nebo cvičení. Jen 31 % studií je vůbec hlásilo. **Ověřeno** (abstrakt). *Jistota: střední.*
- **Spánek [Y24]:** u žen s poruchami spánku jóga zlepšila kvalitu spánku (PSQI, SMD −0,54, 16 RCT). Na nespavost (ISI) účinek nebyl. Jiná populace než fotbalisté. *Jistota: nízká pro přenos.*

**Pro aplikaci:** jóga jako volitelná pohyblivost a zklidnění ve volný den. Ne jako trénink výkonu.

### 1.6 Dýchání a uvolnění: regenerace a spánek

- **Pomalé dýchání a HRV [Y20]:** metaanalýza. Vagová HRV roste během pomalého dýchání, po jedné jednotce i po vícetýdenním programu. **Ověřeno** v abstraktu (223 studií; HRV roste během dýchání, po jednom sezení i po programu). *Jistota: střední.*
- **Spánek [Y21]:** zdraví mladí lidé, 6 dechů za minutu 15 min před spaním, 30 dní. Lepší subjektivní spánek (PSQI) a vyšší noční vagová aktivita než ve skupině se sociálními sítěmi. Kontrola nebyla neutrální (autoři to připouštějí). **Ověřeno** (abstrakt). *Jistota: nízká až střední.*
- **Regenerace po intervalech [Y22]:** RCT, 34 lidí, 4 týdny sprintových intervalů. Pomalé dýchání po každém tréninku a každý večer nezlepšilo výkon ani regeneraci. Noční tep vyšel o 3,1 tepu/min vyšší (neočekávaně). Autoři: 10min jednotky po náročném tréninku mají „omezenou hodnotu“. **Ověřeno** (abstrakt). *Jistota: střední.*
- **Stres [Y23]:** metaanalýza RCT, malý až střední účinek na stres (g ≈ 0,35), úzkost (g −0,32) a depresivní příznaky (g −0,40). Údaj pro stres je z navazující práce stejných autorů. *Jistota: střední.*
- **Spánek sportovců [Y25]:** konsenzus 2021 doporučuje individuální přístup a „toolbox“ pro trenéry. Co přesně říká o relaxaci před spaním, jsem nepřečetl (PDF se nenačetlo). Starší přehled spánkových intervencí u sportovců relaxaci jako samostatnou skupinu nehodnotil (sekundárně).
- **Fotbal-specifické studie** dýchání po zápase jsem nenašel.

**Pro aplikaci:** dýchání 6 za minutu, nejlépe večer. Text: „pomáhá se zklidnit, u někoho i usnout“. Ne „zlepší regeneraci“.

### 1.7 Dávka: shrnutí pro aplikaci

| Cíl | Typ | Výdrž / opakování | Kolikrát | Za týden | Zdroj |
|---|---|---|---|---|---|
| Rozcvička (před tréninkem, MD-1) | dynamický | 6–12 opakování, plynule | 1 kolo | — | [Y1, Y4, Y5] |
| Rozcvička, když hráč chce statický (sety aplikace ho nepoužívají, P1) | statický | ≤ 30 s, celkem < 60 s na sval, potom dynamický pohyb | 1 | — | [Y1, Y2, Y5] |
| Okamžitě víc rozsahu | jakýkoli | 2 × 5–30 s | 2 | — | [Y5, Y7] |
| Udržet nebo pomalu zlepšit rozsah | statický, jóga | 30 s | 1–2 na stranu | 2–3 dny | [Y10] |
| Zřetelně zlepšit rozsah partie | statický nebo PNF | 30–60 s, PNF 6 s stah + 20 s protažení | 2–3 na stranu | ≥ 3 dny, ≥ 5 min/sval týdně, ≥ 2 týdny | [Y5, Y8, Y9, Y10, Y11] |
| Jóga | flow + výdrže | 3–5 dechů na pozici | — | 2× týdně (studie) | [Y16, Y17] |
| Zklidnění, večer | dýchání 6/min | 4 s nádech, 6 s výdech | 3–15 min | dle chuti | [Y21] |
| Válec | válec | 30–60 s na sval (D) | 1 | — | [Y26] |

### 1.8 Pravidla pro aplikaci (P1–P10)

- **P1** Před tréninkem, před zápasem a před aktivací na MD-1 jen dynamické cviky. Žádná statická výdrž, žádné PNF [Y1, Y2, Y5, Y11]. *Ověřeno + D.*
- **P2** Statické výdrže, PNF a delší jóga patří po tréninku, večer nebo do volného dne. Večer na MD-1 smí krátký večerní set, mobilita za celý den nejvýš 15 min (D; přehled [Y11] popisuje pokles výkonu po PNF nejvýš asi 90 min. Že do druhého dne nic nezůstane, je odvozené.)
- **P3** Výchozí výdrž 30 s [Y10]. Dlouhé verze setů 2 × 30 s na stranu, tedy 60 s na cvik [Y10]. Večerní sety 45–60 s (D).
- **P4** PNF: 6 s lehký tlak (asi čtvrtina síly), 3 s povolit, 20 s protahovat, 3 kola [Y10, Y11]. 3 s povolení je D.
- **P5** Cíl „víc rozsahu v partii“: dlouhá verze setu aspoň ve 3 dnech v týdnu, dohromady ≥ 5 min na sval týdně, aspoň 2–4 týdny [Y8, Y9, Y10]; původně „≥ 5 dní“, zmírněno 20. 12. 2026 (C14: frekvence vyšla v největší metaanalýze nevýznamná, Konrad 2024 [Y36]; „3 dny“ je naše volba v rozmezí ACSM 2–3 dny a Thomas 5 dní). Pak stačí udržovat 2–3× týdně (D).
- **P6** Žádné sliby prevence zranění ani rychlejší regenerace [Y6, Y12].
- **P7** V katalogu nejsou polohy se zátěží na hlavu a krk (stoj na hlavě, svíčka, pluh) ani krouživé záklony hlavy (D, bezpečnost krku).
- **P8** Dýchání pohodlně, bez zadržování dechu déle než 4 s. Nabídka „zklidnění“, ne „lepší spánek“ [Y21, Y22].
- **P9** Pocit tahu nejvýš střední. Ostrá bolest, brnění, necitlivost nebo závrať = konec cviku (D).
- **P10** Deník bolesti sety nevybírá ani nespouští. Partie z deníku se ze setu vynechá (§5.3, PAIN.md §4).

---

## 2. Katalog cviků

### 2.0 Jak číst katalog

- **ID:** HP kyčle, GR třísla, HS zadní strana stehen, CA lýtka a kotníky, QD přední strana stehen, LB bedra, TS hrudní páteř, SH ramena, NK krk, YF jóga pro celé tělo, BR dýchání.
- **Typ:** dynamický, statický, PNF, jóga, dýchání, válec.
- **Dávka:** výdrž v sekundách, nebo počet opakování a v závorce tempo. Tempo dynamických cviků (s na opakování) je D. Slouží k výpočtu délky a na hodinkách z něj vznikne časovaný blok.
- **Strany:** „na stranu“ = obě strany po sobě. „Střídavě“ = počet je za obě strany dohromady, jeden blok.
- **Pomůcky:** podložka, guma (nebo ručník), válec, zeď, židle, gauč, rám dveří.
- **Upozornění** nikdy nediagnostikují. Kódy U1–U8 platí v celém katalogu:
  - **U1** Jen do mírného tahu. Ostrá bolest, brnění, necitlivost nebo závrať: přestaň.
  - **U2** Pod kolena podložku. Když tlak na koleno vadí, cvik vynech.
  - **U3** Hluboké pokrčení kolena: když koleno nepříjemně tlačí, použij lehčí verzi.
  - **U4** Hlava je dole: vstávej pomalu, může se zatočit hlava.
  - **U5** Krk jen jemně. Netahej rukou, nekruž hlavou dozadu.
  - **U6** Dech nezadržuj silou. Když se točí hlava, dýchej normálně.
  - **U7** Válec ne přes kosti, klouby a zákolenní jamku. Tlak jen snesitelný.
  - **U8** Když ti lékař nebo fyzioterapeut řekl, ať se nějaké poloze vyhneš, platí jeho slovo.
- U1 a U8 platí u každého cviku a dál se neopakují.

Pokyny („Jak“) a časté chyby jsou návrh textu pro aplikaci (D). Vychází z běžného popisu cviků, ne z konkrétní studie.

### 2.1 Kyčle (HP)

| ID | Název (en / cs) | Typ | Dávka | Strany | Pomůcky |
|---|---|---|---|---|---|
| HP1 | Leg swings, front–back / Švihy nohou vpřed a vzad | dynamický | 10× (1,5 s) | na stranu | zeď nebo židle |
| HP2 | Hip opener ("open the gate") / Otevírání brány | dynamický | 6× (3 s) | na stranu | — |
| HP3 | 90/90 hip switch / Přepínání 90/90 | dynamický | 8× (4 s) | střídavě | podložka |
| HP4 | Half-kneeling hip flexor stretch / Flexory kyčle v kleku | statický | 30 s | na stranu | podložka |
| HP5 | Supine figure-4 / Čtyřka vleže | statický | 30 s | na stranu | podložka |
| HP6 | Pigeon pose (prep) / Holub | jóga | 30 s (večer 45 s) | na stranu | podložka |
| HP7 | World's greatest stretch / Výpad s rotací | dynamický | 4× (8 s) | na stranu | — |
| HP8 | Glute bridge / Most | dynamický | 10× (3 s) | — | podložka |

- **HP1** Jak: Stůj bokem ke zdi, ruka na zdi. Švihej nataženou nohou vpřed a vzad. Rozsah zvětšuj postupně. Chyba: kolébání trupem, prohnutí beder při švihu vzad.
- **HP2** Jak: Zvedni koleno do výšky pasu, vytoč ho do strany a polož nohu. Stůj zpříma. Chyba: náklon trupu na stojnou stranu.
- **HP3** Jak: Sed, obě kolena ohnutá do pravého úhlu, jedno vpředu, druhé do strany. Překlop kolena na druhou stranu. Záda rovně, ruce můžou být za tělem. Chyba: kulatá záda, prudké překlápění. Upozornění: U2, U3.
- **HP4** Jak: Klek na jedno koleno, druhá noha vpředu. Podsaď pánev a zatni hýždi zadní nohy. Tah ucítíš vpředu na kyčli. Chyba: prohnutá bedra a předklon místo podsazení. Upozornění: U2.
- **HP5** Jak: Leh na zádech. Kotník jedné nohy polož na koleno druhé. Přitáhni spodní stehno k hrudníku. Chyba: zvedání hlavy a ramen, tlačení na koleno rukou. Upozornění: když horní koleno tlačí, nech spodní nohu níž.
- **HP6** Jak: Z polohy na čtyřech přesuň jedno koleno k ruce, holeň šikmo. Zadní noha natažená. Opři se o ruce nebo předloktí. Chyba: pánev padá na stranu přední nohy, tlak do kolena. Upozornění: U3. Lehčí verze: HP5.
- **HP7** Jak: Velký výpad. Ruku na straně přední nohy polož na zem a loket přibliž k chodidlu. Pak ruku vytoč ke stropu a podívej se za ní. Zpět a znovu. Chyba: spadlé zadní koleno, kulatá záda.
- **HP8** Jak: Leh na zádech, kolena pokrčená. Zvedni pánev, zatni hýždě, chvíli drž, pomalu dolů. Chyba: prohnutí beder místo zvedání hýžděmi.

### 2.2 Třísla (GR)

| ID | Název (en / cs) | Typ | Dávka | Strany | Pomůcky |
|---|---|---|---|---|---|
| GR1 | Side lunge shift / Přenášení váhy do stran | dynamický | 6× (4 s) | na stranu | — |
| GR2 | Rocking adductor stretch / Houpání v kleku s nohou do strany | dynamický | 8× (3 s) | na stranu | podložka |
| GR3 | Butterfly / Motýlek | statický | 30 s | — | podložka |
| GR4 | Butterfly contract–relax / Motýlek s PNF | PNF | 6 s + 3 s + 20 s | — | podložka |
| GR5 | Seated straddle / Roznožka vsedě | statický | 30 s | — | podložka |
| GR6 | Frog stretch / Žába | statický | 30 s | — | podložka, měkká podložka pod kolena |

- **GR1** Jak: Široký stoj. Přenes váhu na jednu nohu a pokrč ji, druhá zůstane natažená. Obě chodidla na zemi. Hloubku přidávej postupně. Chyba: pata pokrčené nohy se zvedá, koleno padá dovnitř.
- **GR2** Jak: Na čtyřech, jednu nohu natáhni do strany, chodidlo na zemi. Pomalu posouvej pánev dozadu k patě a zpět. Chyba: kulatá záda, houpání do bolesti. Upozornění: U2.
- **GR3** Jak: Sed, chodidla k sobě, kolena do stran. Rovná záda, mírný předklon z kyčlí. Chyba: tlačení kolen k zemi rukama, kulatý hrudník.
- **GR4** Jak: Poloha GR3, ruce na vnitřní straně kolen. 6 s tlač koleny proti rukám lehce, asi čtvrtinou síly. 3 s povol. Pak 20 s protahuj o kousek dál. Tři kola. Chyba: tlak plnou silou, zadržený dech při tlaku.
- **GR5** Jak: Sed, nohy roznožené, špičky nahoru. Předklon z kyčlí s rovnými zády, ruce před sebe. Kolena můžou být lehce pokrčená. Chyba: kulatá záda místo předklonu z kyčlí.
- **GR6** Jak: Na předloktích a kolenou, kolena daleko od sebe, holeně souběžně. Pomalu posouvej pánev dozadu. Chyba: pánev padá do prohnutí. Upozornění: U2. Náročná poloha, nikdy jako první cvik setu.

### 2.3 Zadní strana stehen (HS)

| ID | Název (en / cs) | Typ | Dávka | Strany | Pomůcky |
|---|---|---|---|---|---|
| HS1 | Inchworm / Píďalka | dynamický | 5× (8 s) | — | — |
| HS2 | Straight-leg kicks / Kopy s nataženou nohou | dynamický | 16× (2 s) | střídavě | — |
| HS3 | Supine hamstring stretch / Zadní stehno vleže s gumou | statický | 30 s (večer 45 s) | na stranu | guma nebo ručník, podložka |
| HS4 | Hamstring contract–relax / Zadní stehno s gumou, PNF | PNF | 6 s + 3 s + 20 s | na stranu | guma nebo ručník, podložka |
| HS5 | Downward dog / Pes hlavou dolů | jóga | 30 s (asi 5 dechů) | — | podložka |
| HS6 | Standing forward fold / Předklon ve stoje | jóga | 30 s | — | — |

- **HS1** Jak: Ze stoje předklon, ruce na zem (kolena můžou být pokrčená). Přejdi rukama do vzporu. Pak nohama malými kroky zpět k rukám. Chyba: prohnutá bedra ve vzporu. Upozornění: U4.
- **HS2** Jak: Za chůze zvedni nataženou nohu před sebe a jdi jí naproti opačnou rukou. Výšku zvyšuj postupně. Chyba: kulatá záda, švih silou až na doraz.
- **HS3** Jak: Leh na zádech, guma přes chodidlo. Nataženou nohu zvedej, dokud neucítíš mírný tah. Druhá noha leží. Chyba: zvedá se pánev; koleno hodně pokrčené (mírně je v pořádku). Upozornění: brnění do lýtka nebo chodidla = povol a přestaň (U1).
- **HS4** Jak: Poloha HS3. 6 s tlač patou proti gumě dolů lehce, asi čtvrtinou síly. 3 s povol. 20 s přitáhni nohu o kousek výš. Tři kola na každou nohu. Chyba: tlak plnou silou.
- **HS5** Jak: Z polohy na čtyřech zvedni pánev nahoru a dozadu. Záda dlouhá, paty k zemi jen kam to jde, kolena můžou být pokrčená. Chyba: kulatá záda kvůli propnutým kolenům, ramena u uší. Upozornění: U4.
- **HS6** Jak: Stoj, kolena povolená. Předklon z kyčlí, hlava i ruce volně visí. Chyba: dotahování švihem. Upozornění: U4.

### 2.4 Lýtka a kotníky (CA)

| ID | Název (en / cs) | Typ | Dávka | Strany | Pomůcky |
|---|---|---|---|---|---|
| CA1 | Ankle circles / Kroužení kotníkem | dynamický | 10× (1,5 s) | na stranu | opora |
| CA2 | Knee-to-wall rocks / Koleno ke zdi | dynamický | 10× (2 s) | na stranu | zeď |
| CA3 | Wall calf stretch, straight knee / Lýtko u zdi, propnuté koleno | statický | 30 s | na stranu | zeď |
| CA4 | Wall calf stretch, bent knee / Lýtko u zdi, pokrčené koleno | statický | 30 s | na stranu | zeď |
| CA5 | Down-dog pedal / Pes hlavou dolů, šlapání | jóga | 10× (2 s) | střídavě | podložka |
| CA6 | Calf roll / Válec, lýtka | válec | 45 s | na stranu | válec |

- **CA1** Jak: Stoj na jedné noze, opřít se smíš. Špičkou druhé nohy kresli velké kruhy oběma směry. Chyba: malé rychlé kroužky.
- **CA2** Jak: Výpad čelem ke zdi, přední chodidlo kousek od zdi. Tlač koleno přes špičku ke zdi, pata zůstává na zemi. Chyba: pata se zvedá, koleno uhýbá dovnitř.
- **CA3** Jak: Ruce na zdi, zadní noha natažená, pata na zemi, špička rovně. Posuň pánev ke zdi. Chyba: špička vytočená ven, zvednutá pata.
- **CA4** Jak: Jako CA3, ale zadní koleno pokrč a sedni níž. Tah ucítíš níž v lýtku. Chyba: pata se zvedá.
- **CA5** Jak: V psu hlavou dolů střídavě pokrč jedno koleno a patu druhé nohy tlač k zemi. Chyba: poskakování. Upozornění: U4.
- **CA6** Jak: Sed, lýtko na válci, zvedni pánev. Pomalu jezdi od paty pod koleno. Chyba: rychlé jezdění, přejíždění zákolenní jamky. Upozornění: U7.

### 2.5 Přední strana stehen (QD)

| ID | Název (en / cs) | Typ | Dávka | Strany | Pomůcky |
|---|---|---|---|---|---|
| QD1 | Walking quad pull / Přitažení paty v chůzi | dynamický | 12× (3 s) | střídavě | — |
| QD2 | Standing quad stretch / Přední stehno ve stoje | statický | 30 s | na stranu | opora |
| QD3 | Kneeling quad stretch ("couch") / Přední stehno v kleku u gauče | statický | 30 s | na stranu | podložka, gauč nebo zeď |
| QD4 | Low lunge (Anjaneyasana) / Nízký výpad | jóga | 30 s | na stranu | podložka |
| QD5 | Quad roll / Válec, přední stehno | válec | 45 s | na stranu | válec |

- **QD1** Jak: Za chůze chyť nárt a přitáhni patu k hýždi. Kolena u sebe, stojná noha na špičku. Chyba: předklon, prohnutá bedra.
- **QD2** Jak: Stoj na jedné noze, chyť nárt druhé a přitáhni patu k hýždi. Podsaď pánev, kolena u sebe. Chyba: koleno uhýbá dopředu nebo do strany, prohnutá bedra.
- **QD3** Jak: Klek, zadní noha nártem opřená o gauč nebo zeď, přední noha ve výpadu. Podsaď pánev a postupně narovnávej trup. Chyba: prohnutá bedra. Upozornění: U2, U3. Lehčí verze: QD2.
- **QD4** Jak: Výpad, zadní koleno na zemi. Posuň pánev dopředu a dolů. Ruce na přední koleno nebo nahoru. Chyba: prohnutí v bedrech, přední koleno uhýbá do strany. Upozornění: U2.
- **QD5** Jak: Vzpor na předloktích, stehno na válci. Pomalu jezdi od kyčle nad koleno. Chyba: prohnutá bedra, jezdění přes koleno. Upozornění: U7.

### 2.6 Bedra (LB)

| ID | Název (en / cs) | Typ | Dávka | Strany | Pomůcky |
|---|---|---|---|---|---|
| LB1 | Cat–cow / Kočka–kráva | jóga (dynamicky) | 8× (5 s, s dechem) | — | podložka |
| LB2 | Pelvic tilt / Podsazování pánve vleže | dynamický | 10× (3 s) | — | podložka |
| LB3 | Knees to chest / Kolena k hrudníku | statický | 30 s | — | podložka |
| LB4 | Supine twist / Přetočení vleže | jóga | 30 s (večer 45 s) | na stranu | podložka |
| LB5 | Child's pose (Balasana) / Pozice dítěte | jóga | 30–60 s | — | podložka |
| LB6 | Sphinx / Sfinga | jóga | 30 s | — | podložka |

- **LB1** Jak: Na čtyřech. S výdechem vyhrb záda a sklop hlavu. S nádechem záda pomalu prohni a hlavu zvedni. Pohyb začíná od pánve. Chyba: pohyb jen hlavou, rychlé tempo.
- **LB2** Jak: Leh na zádech, kolena pokrčená. Bedra lehce přitlač k zemi a pak pusť do mírného prohnutí. Chyba: zvedání pánve od země.
- **LB3** Jak: Leh na zádech, obejmi kolena a přitáhni je k hrudníku. Smíš se jemně kolébat. Chyba: zvedání hlavy.
- **LB4** Jak: Leh na zádech, pokrčená kolena polož na jednu stranu, ruce do upažení, hlavu otoč na druhou stranu. Ramena zůstávají na zemi. Chyba: tlačení kolen k zemi silou.
- **LB5** Jak: Klek, sedni si na paty, trup polož na stehna, ruce před sebe nebo podél těla. Dýchej do zad. Lehčí verze: kolena od sebe, polštář mezi hýždě a paty. Upozornění: U2, U3.
- **LB6** Jak: Leh na břiše, opři se o předloktí, lokty pod rameny. Hrudník dopředu, ramena od uší, hýždě volné. Chyba: zatínání hýždí. Upozornění: když prohnutí v bedrech vadí, cvik vynech.

### 2.7 Hrudní páteř (TS)

| ID | Název (en / cs) | Typ | Dávka | Strany | Pomůcky |
|---|---|---|---|---|---|
| TS1 | Open book / Otevřená kniha | dynamický | 6× (5 s) | na stranu | podložka |
| TS2 | Thread the needle / Navlékání nitě | dynamický | 6× (4 s) | na stranu | podložka |
| TS3 | Quadruped T-spine rotation / Rotace na čtyřech s rukou za hlavou | dynamický | 8× (3 s) | na stranu | podložka |
| TS4 | Thoracic extension on roller / Válec, hrudní páteř | válec | 45 s | — | válec |

- **TS1** Jak: Leh na boku, kolena pokrčená před sebou. Horní ruku přetoč obloukem na druhou stranu, oči sledují ruku. Kolena zůstávají u sebe. Chyba: kolena se rozjedou a pánev se otáčí s rukou.
- **TS2** Jak: Na čtyřech. Jednu ruku protáhni pod druhou, až rameno leží na zemi. Pak ji vytoč nahoru ke stropu. Chyba: pánev uhýbá do strany. Upozornění: U2.
- **TS3** Jak: Na čtyřech nebo s hýžděmi na patách, jednu ruku za hlavu. Loket stoč pod sebe k druhé ruce, pak ho otoč nahoru ke stropu. Chyba: otáčení v bedrech místo hrudníku.
- **TS4** Jak: Leh na zádech, válec napříč pod lopatkami, ruce za hlavou. Lehce se zakloň přes válec. Pak válec posuň o kousek výš nebo níž. Chyba: válec pod bedry, záklon hlavy. Upozornění: U5, U7.

### 2.8 Ramena (SH)

| ID | Název (en / cs) | Typ | Dávka | Strany | Pomůcky |
|---|---|---|---|---|---|
| SH1 | Arm circles / Kroužení pažemi | dynamický | 20× (1,5 s; 10 vpřed, 10 vzad) | — | — |
| SH2 | Wall slides / Klouzání po zdi | dynamický | 8× (4 s) | — | zeď |
| SH3 | Band pass-through / Přetahování gumy přes hlavu | dynamický | 10× (3 s) | — | guma nebo ručník |
| SH4 | Cross-body shoulder stretch / Paže přes hrudník | statický | 30 s | na stranu | — |
| SH5 | Doorway pec stretch / Prsní sval ve dveřích | statický | 30 s | na stranu | rám dveří |
| SH6 | Puppy pose / Štěně | jóga | 30 s | — | podložka |

- **SH1** Jak: Stoj, velké kruhy nataženými pažemi, ramena dole. Chyba: krčení ramen k uším.
- **SH2** Jak: Záda u zdi, předloktí na zdi ve tvaru „W“. Pomalu je suň nahoru do „Y“ a zpět, lopatky dolů. Chyba: bedra se odlepují od zdi.
- **SH3** Jak: Gumu drž široko. Natažené paže přenes přes hlavu za záda a zpět. Úchop zuž jen tak, aby to šlo bez bolesti. Chyba: ohýbání loktů, prohýbání beder.
- **SH4** Jak: Nataženou paži přitáhni druhou rukou přes hrudník. Rameno dolů. Chyba: trup se otáčí za paží.
- **SH5** Jak: Předloktí na rám dveří, loket ve výšce ramene. Malý krok vpřed, hrudník otáčej od ruky. Chyba: rameno jde dopředu k uchu. Upozornění: brnění do ruky = přestaň (U1).
- **SH6** Jak: Na čtyřech. Ruce suň dopředu, pánev zůstává nad koleny, hrudník k zemi. Chyba: prohnutá bedra, hlava visí. Upozornění: U2.

### 2.9 Krk (NK)

| ID | Název (en / cs) | Typ | Dávka | Strany | Pomůcky |
|---|---|---|---|---|---|
| NK1 | Chin tuck / Zasunutí brady | dynamický | 8× (4 s, z toho 2 s výdrž) | — | — |
| NK2 | Slow head turns / Pomalé otáčení hlavy | dynamický | 10× (4 s) | střídavě | — |
| NK3 | Neck side bend / Úklon hlavy | statický | 20 s | na stranu | — |
| NK4 | Shoulder rolls / Kroužení rameny dozadu | dynamický | 10× (2 s) | — | — |

- **NK1** Jak: Sed nebo stoj zpříma. Zasuň bradu rovně dozadu („dvojitá brada“), 2 s drž, povol. Chyba: hlava se sklápí dolů místo zasunutí.
- **NK2** Jak: Hlavu pomalu otoč doprava, zpět, doleva. Jen do pohodlného rozsahu. Chyba: rychlé otáčení, kroužení hlavou dozadu. Upozornění: U5.
- **NK3** Jak: Ucho k rameni, druhé rameno táhni dolů. Ruku na hlavu jen polož, netahej. Chyba: tahání rukou, zvednuté rameno. Upozornění: U5; brnění do paže = přestaň (U1).
- **NK4** Jak: Ramena nahoru, dozadu a dolů v plynulém kruhu. Chyba: malé rychlé kroužky.

### 2.10 Jóga pro celé tělo (YF)

| ID | Název (en / cs) | Typ | Dávka | Strany | Pomůcky |
|---|---|---|---|---|---|
| YF1 | Sun salutation, modified / Pozdrav slunci, upravený | jóga (flow) | 1 kolo = 60 s (asi 12 dechů) | — | podložka |
| YF2 | Warrior II / Válečník II | jóga | 30 s | na stranu | — |
| YF3 | Triangle / Trojúhelník | jóga | 30 s | na stranu | — |
| YF4 | Lizard / Ještěrka | jóga | 30 s | na stranu | podložka |
| YF5 | Tree / Strom | jóga (rovnováha) | 30 s | na stranu | — |
| YF6 | Happy baby / Šťastné miminko | jóga | 30 s | — | podložka |
| YF8 | Legs up the wall / Nohy na zdi | jóga (uvolnění) | 120 s | — | zeď, podložka |
| YF9 | Final relaxation (Savasana) / Závěrečné uvolnění | jóga (uvolnění) | 120–180 s | — | podložka |

(YF7 je volné číslo pro budoucí pozici.)

- **YF1** Jak: Stoj. Nádech, ruce nahoru. Výdech, předklon. Nádech, půl předklonu s rovnými zády. Výdech, krok vzad do vzporu a spuštění na kolena a hrudník. Nádech, kobra. Výdech, pes hlavou dolů na 5 dechů. Krok vpřed, předklon, nádech nahoru, výdech ruce dolů. Kolena smí zůstat na zemi. Chyba: spěch, prohnutá bedra ve vzporu. Upozornění: U4.
- **YF2** Jak: Široký stoj, přední špička vpřed, zadní mírně dovnitř. Přední koleno pokrč nad kotník, paže do upažení, pohled přes přední ruku. Chyba: koleno padá dovnitř, trup se naklání dopředu.
- **YF3** Jak: Široký stoj jako YF2, obě nohy natažené. Posuň trup nad přední nohu a ukloň se. Spodní ruka na holeň, horní ke stropu. Chyba: předklon místo úklonu.
- **YF4** Jak: Hluboký výpad, obě ruce uvnitř přední nohy, zadní koleno na zemi. Pánev dolů, případně předloktí na zem. Chyba: kulatá záda. Upozornění: U2.
- **YF5** Jak: Stoj na jedné noze, chodidlo druhé na lýtko nebo stehno, ne na koleno. Ruce k hrudníku nebo nahoru, pohled na jeden bod. Chyba: chodidlo tlačí na koleno, vybočená pánev.
- **YF6** Jak: Leh na zádech, chyť chodidla nebo holeně, kolena k podpaží. Bedra na zemi, jemně se kolébej. Chyba: zvedání hlavy a pánve.
- **YF8** Jak: Lehni si bokem ke zdi a přetoč nohy nahoru na zeď. Hýždě u zdi nebo kousek od ní, ruce volně. Upozornění: U4 při vstávání.
- **YF9** Jak: Leh na zádech, ruce podél těla dlaněmi nahoru. Dýchej volně. Postupně povol obličej, ramena, ruce, břicho, nohy.

Záměrně chybí stoj na hlavě, svíčka, pluh, kolo (záklon do mostu z lehu) a lotos. Zatěžují krk nebo kolena a fotbalista je k ničemu nepotřebuje (P7, D).

### 2.11 Dýchání (BR)

| ID | Název (en / cs) | Typ | Jeden dech | Pomůcky | Důkaz |
|---|---|---|---|---|---|
| BR1 | Slow breathing, 6/min / Pomalé dýchání 6 za minutu | dýchání | 4 s nádech + 6 s výdech = 10 s | — | [Y20, Y21] |
| BR2 | Extended exhale 4–8 / Dlouhý výdech 4–8 | dýchání | 4 s + 8 s = 12 s (5 za min) | — | D (blízké BR1) |
| BR3 | Box breathing / Dýchání do čtverce | dýchání | 4 + 4 + 4 + 4 s = 16 s | — | [Y38] (RCT; dávka a délka D) |
| BR4 | Body scan, short / Skenování těla | uvolnění | 180 s, klepnutí každých 30 s | podložka | [Y39] (RCT progresivní svalové relaxace, podobná technika; body scan sám neověřen; dávka D) |

- **BR1** Jak: Sed nebo leh. Nádech nosem 4 s do břicha, výdech 6 s. Hodinky klepnou na začátku nádechu i výdechu. Chyba: velké nádechy silou, zvedání ramen. Upozornění: U6.
- **BR2** Jak: Jako BR1, výdech delší. Když je 8 s moc, zkrať ho na 6 s. Upozornění: U6.
- **BR3** Jak: Nádech 4 s, zadrž 4 s, výdech 4 s, zadrž 4 s. Zadržet nejvýš 4 s. Upozornění: U6. Do setů nepatří, jen k volbě.
- **BR4** Jak: Leh. Postupně si všimni chodidel, lýtek, stehen, pánve, břicha, rukou, ramen a obličeje a každou partii povol. Do setů nepatří, jen k volbě.

Dýchání se nedělá při řízení, ve vodě ani ve stoje, když se točí hlava (U6, D).

---

## 3. Sety

### 3.1 Jak se počítá délka

Každý set je řada cviků. Každý cvik má kola (n) a strany (k). Jedna výdrž nebo jedna řada opakování na jedné straně je **blok**.

```
T = c + Σ (bᵢ × wᵢ) + Σ (bᵢ − 1) × p + (N − 1) × m

bᵢ = nᵢ × kᵢ            počet bloků cviku i
wᵢ                      čas jednoho bloku v sekundách:
                          výdrž            = výdrž
                          opakování        = počet × tempo
                          PNF kolo         = 6 + 3 + 20 = 29 s
                          dýchání          = počet dechů × délka dechu (celé jako jeden blok)
c = 5 s                 odpočet na začátku (GuidedRun.countdownSeconds)
p = 5 s                 výměna strany nebo další kolo téhož cviku
m = 15 s                přechod na další cvik (GuidedPlan.transitionSeconds)
N                       počet cviků v setu
Zobrazené minuty = T / 60 zaokrouhleno (jako GuidedPlan.plannedMinutes)
```

- c a m jsou hodnoty, které aplikace už používá. p = 5 s je nový návrh (D). Dnes aplikace počítá i výměnu strany jako 15 s přechod.
- Mezi koly téhož cviku není pauza navíc. Druhá strana je odpočinek pro první (D, nízká zátěž).
- Tempo dynamických cviků je v katalogu (§2). Je to D.

**Příklad: Kyčle, krátká verze**

| Cvik | Dávka | k | b | w | b × w | výměny (b − 1) |
|---|---|---|---|---|---|---|
| HP1 švihy | 10 × 1,5 s | 2 | 2 | 15 s | 30 s | 1 |
| HP4 flexory v kleku | 30 s | 2 | 2 | 30 s | 60 s | 1 |
| HP5 čtyřka vleže | 30 s | 2 | 2 | 30 s | 60 s | 1 |
| HP3 přepínání 90/90 | 8 × 4 s | 1 | 1 | 32 s | 32 s | 0 |
| **Součet** | | | | | **182 s** | **3** |

T = 5 + 182 + 3 × 5 + 3 × 15 = 5 + 182 + 15 + 45 = **247 s ≈ 4 min**.

Tabulky níže uvádějí pro každý set tytéž čtyři součty. Čísla spočítal skript z katalogu. Ručně jsem přepočítal příklad výše a součty všech celých setů.

Pro srovnání: dnešní M1 má podle `GuidedPlan.plannedSeconds` asi 640 s ≈ 11 min (spočítáno ručně z kódu, nespuštěno). Katalog u ní uvádí 10–20 min, karta ukazuje délku plánu.

### 3.2 Sety podle partie

Krátká verze = 1 kolo, hlavně udržení a „uvolnit to“. Dlouhá verze = 2 kola hlavních výdrží (60 s na cvik [Y10]) nebo PNF, vhodná pro cíl „víc rozsahu“ (P5). Dlouhé verze nejsou na MD-1 ani před tréninkem (P1).

| Set | Verze | Cviky v pořadí (dávka) | Práce | Výměny × 5 s | Přechody × 15 s | Celkem |
|---|---|---|---|---|---|---|
| **Kyčle** (A-HP) | krátká | HP1 10×/str. → HP4 30 s/str. → HP5 30 s/str. → HP3 8× | 182 s | 3 | 3 | 247 s = **4 min** |
| | dlouhá | HP1 10×/str. → HP2 6×/str. → HP7 4×/str. → HP4 2 × 30 s/str. → HP6 2 × 30 s/str. → HP5 30 s/str. → HP3 8× | 462 s | 10 | 6 | 607 s = **10 min** |
| **Třísla** (A-GR) | krátká | GR1 6×/str. → GR2 8×/str. → GR3 30 s → GR5 30 s | 156 s | 2 | 3 | 216 s = **4 min** |
| | dlouhá | GR1 6×/str. → YF4 30 s/str. → GR2 8×/str. → GR4 3 kola PNF → GR5 2 × 30 s → GR6 30 s | 333 s | 6 | 5 | 443 s = **7 min** |
| **Zadní stehna** (A-HS) | krátká | HS2 16× → HS5 30 s → HS3 30 s/str. | 122 s | 1 | 2 | 162 s = **3 min** |
| | dlouhá | HS2 16× → HS6 30 s → HS1 5× → HS5 30 s → HS4 3 kola PNF/str. | 306 s | 5 | 4 | 396 s = **7 min** |
| **Lýtka a kotníky** (A-CA) | krátká | CA1 10×/str. → CA2 10×/str. → CA3 30 s/str. → CA4 30 s/str. | 190 s | 4 | 3 | 260 s = **4 min** |
| | dlouhá | CA1 10×/str. → CA2 2 × 10×/str. → CA3 2 × 30 s/str. → CA4 2 × 30 s/str. → CA5 10× | 370 s | 10 | 4 | 485 s = **8 min** |
| **Přední stehna** (A-QD) | krátká | QD1 12× → QD2 30 s/str. → QD4 30 s/str. | 156 s | 2 | 2 | 201 s = **3 min** |
| | dlouhá | QD1 12× → QD2 2 × 30 s/str. → QD4 30 s/str. → QD3 2 × 30 s/str. | 336 s | 7 | 3 | 421 s = **7 min** |
| **Bedra** (A-LB) | krátká | LB1 8× → LB2 10× → LB3 30 s → LB4 30 s/str. | 160 s | 1 | 3 | 215 s = **4 min** |
| | dlouhá | LB1 8× → LB5 45 s → LB6 30 s → LB2 10× → HP8 10× → LB3 30 s → LB4 2 × 30 s/str. | 325 s | 3 | 6 | 435 s = **7 min** |
| **Hrudní páteř** (A-TS) | krátká | TS3 8×/str. → TS2 6×/str. → TS1 6×/str. | 156 s | 3 | 2 | 206 s = **3 min** |
| | dlouhá | LB1 8× → TS3 2 × 8×/str. → TS2 6×/str. → SH6 30 s → TS1 2 × 6×/str. | 334 s | 7 | 4 | 434 s = **7 min** |
| **Ramena** (A-SH) | krátká | SH1 20× → SH2 8× → SH4 30 s/str. | 122 s | 1 | 2 | 162 s = **3 min** |
| | dlouhá | SH1 20× → SH3 10× → SH2 2 × 8× → SH4 30 s/str. → SH5 30 s/str. → SH6 30 s | 274 s | 3 | 5 | 369 s = **6 min** |
| **Krk** (A-NK) | krátká | NK4 10× → NK1 8× → NK2 10× → NK3 20 s/str. | 132 s | 1 | 3 | 187 s = **3 min** |
| | dlouhá | NK4 10× → NK1 2 × 8× → NK2 10× → NK3 2 × 20 s/str. → BR1 10 dechů | 304 s | 4 | 4 | 389 s = **6 min** |

Pomůcky: podložka u všech kromě krku. Guma u zadních stehen (HS3, HS4) a ramen (SH3). Zeď u lýtek (CA2–CA4) a ramen (SH2). Gauč nebo zeď u QD3. Rám dveří u SH5.

**Varianta s válcem (volitelná, D):** k dlouhé verzi lýtek, předních stehen nebo hrudní páteře lze přidat CA6, QD5 nebo TS4. Cvik na stranu přidá 2 × 45 + 5 + 15 = 110 s, tedy asi 2 min. TS4 přidá 45 + 15 = 60 s.

### 3.3 Celé sety

| Set | Verze | Cviky v pořadí (dávka) | Práce | Výměny × 5 s | Přechody × 15 s | Celkem |
|---|---|---|---|---|---|---|
| **Před tréninkem, dynamický** (W-PRE) | krátká | HP1 10×/str. → HP2 6×/str. → GR1 6×/str. → HS2 16× → QD1 12× → CA2 10×/str. | 222 s | 4 | 5 | 322 s = **5 min** |
| | dlouhá | SH1 20× → HP1 → HP2 → GR1 → HS2 → QD1 → CA2 (jako krátká) → HP7 4×/str. → HS1 5× | 356 s | 5 | 8 | 506 s = **8 min** |
| **Po zápase / po tréninku, zklidnění** (W-POST) | krátká | QD2 30 s/str. → CA3 30 s/str. → HP4 30 s/str. → HS3 30 s/str. → LB4 30 s/str. → BR1 12 dechů | 420 s | 5 | 5 | 525 s = **9 min** |
| | dlouhá | QD2 → CA3 → SH4 → HP4 (vše 30 s/str.) → LB5 45 s → GR3 30 s → HS3 30 s/str. → HP5 30 s/str. → LB4 30 s/str. → YF8 120 s → BR1 30 dechů | 915 s | 7 | 10 | 1105 s = **18 min** |
| **Ráno** (W-AM) | krátká | LB1 8× → TS2 6×/str. → HS5 30 s → QD4 30 s/str. → YF1 1 kolo | 238 s | 2 | 4 | 313 s = **5 min** |
| | dlouhá | LB1 8× → TS3 8×/str. → HS5 30 s → YF1 3 kola → QD4 30 s/str. → YF2 30 s/str. → YF5 30 s/str. | 478 s | 6 | 6 | 603 s = **10 min** |
| **Večer, zklidnění před spaním** (W-PM) | krátká | LB5 45 s → HP5 30 s/str. → HS3 30 s/str. → LB4 30 s/str. → BR2 10 dechů | 345 s | 3 | 4 | 425 s = **7 min** |
| | dlouhá | LB1 8× → LB5 60 s → SH6 30 s → GR3 45 s → HP5 45 s/str. → HS3 45 s/str. → LB4 45 s/str. → YF8 120 s → BR1 30 dechů | 865 s | 3 | 8 | 1005 s = **17 min** |
| **Jóga ve volný den** (W-YOGA) | krátká | BR1 6 dechů → LB1 8× → YF1 3 kola → YF2 → YF3 → YF5 → QD4 (vše 30 s/str.) → HS5 30 s → HP6 30 s/str. → LB6 30 s → LB5 45 s → GR3 30 s → LB4 30 s/str. → YF6 30 s → YF9 120 s | 925 s | 8 | 14 | 1180 s = **20 min** |
| | dlouhá | BR1 6 dechů → LB1 8× → YF1 5 kol → YF2 → YF3 → YF5 → QD4 → YF4 (vše 30 s/str.) → HS5 30 s → TS2 6×/str. → HP6 45 s/str. → LB6 30 s → LB5 45 s → GR3 30 s → HS3 30 s/str. → LB4 30 s/str. → HP5 30 s/str. → YF6 30 s → YF8 120 s → YF9 150 s | 1453 s | 14 | 19 | 1813 s = **30 min** |
| **Jen dýchání** (W-BR) | krátká | BR1 18 dechů | 180 s | 0 | 0 | 185 s = **3 min** |
| | dlouhá | BR1 60 dechů | 600 s | 0 | 0 | 605 s = **10 min** |
| | 15 min | BR1 90 dechů (dávka ze studie [Y21]) | 900 s | 0 | 0 | 905 s = **15 min** |

Poznámky k celým setům:

- **W-PRE** nemá žádnou statickou výdrž (P1). Hodí se na MD-1, před vlastní běh nebo posilovnu a doma před cestou na trénink. Před týmovým tréninkem bez týmové rozcvičky aplikace dál nabízí FIFA 11+, protože jen ta má důkaz méně zranění. W-PRE ji nenahrazuje (D).
- **W-POST** text: „Pro pocit a pohyb. Rychlejší regeneraci studie neukázaly.“ [Y6].
- **W-PM** je nejvhodnější cíl večerní připomínky (§4). Pozice jsou na zemi, bez stání (D).
- **W-YOGA** je jediný set, který se může počítat jako „doplňková jednotka“ v týdenním plánu (§5.1).
- Krátké a dlouhé verze mají stejné pořadí poloh (ve stoje, pak klek, pak na zemi). Hráč tak nevstává a nelehá zbytečně (D).

### 3.4 Jak se sety hodí k cílům

| Hráč chce | Doporučený set | Kolikrát | Proč |
|---|---|---|---|
| Rozcvičit se před vlastním tréninkem | W-PRE | před tréninkem | P1 |
| Uvolnit se po zápase | W-POST krátká, MD+1 klidně dlouhá | 1× | jen pocit [Y6] |
| Lépe usínat, zklidnit se | W-PM nebo W-BR 10–15 min | večer, dle chuti | [Y21], nízká jistota |
| Víc rozsahu v jedné partii | dlouhá verze partie | ≥ 3 dny týdně, ≥ 5 min/sval, 2–4 týdny | P5 [Y8, Y9] |
| Udržet rozsah | krátká verze partie nebo W-AM | 2–3× týdně | [Y10] |
| Jógu | W-YOGA 20 nebo 30 | 1–2× týdně | [Y16, Y17] |
| Jen krátce, nemám čas | W-BR 3 min nebo krátká partie | kdykoli | D |

---

## 4. Připomínky

### 4.1 Zásady

- **Opt-in.** Ve výchozím stavu vypnuté, stejně jako připomínka spánku (DAY_PLANNING.md). Aplikace se zeptá až po prvním dokončeném setu: „Chceš si to připomínat?“ Oprávnění k notifikacím žádá až tehdy (AUTOMATION.md: ptát se, až funkci hráč použije).
- **Jedna denně nejvýš.** Všechny režimy dohromady.
- **Text neutrální.** Žádné série, žádné „nezklam“, žádné zdravotní sliby. Příklad: „Večerní zklidnění, 7 min. Spustit na hodinkách?“
- Apple: notifikace jen o tom, co člověka zajímá; „Time Sensitive“ jen pro věci, které se dějí teď nebo do hodiny; aplikace má mít nastavení notifikací u sebe [Y29]. **Ověřeno.**
- Návyk vzniká opakováním ve stejné situaci. Ve studii [Y27] trvalo dosažení automatičnosti medián 66 dní (rozsah 18–254). **Ověřeno.** Občas vynechaný den podle souhrnu studie nevadí (sekundárně). Proto pevné „kotvy“ (po tréninku, před spaním) a žádný trest za vynechání.
- Notifikace s obsahem zvedly zapojení v aplikaci do 24 h, nejvíc v poledne o víkendu [Y28]. **Ověřeno** (abstrakt). Jiná aplikace a populace, přenos nejistý. *Jistota: nízká.*

### 4.2 Režimy

| Režim | Kdy | Výchozí set | Úroveň notifikace |
|---|---|---|---|
| **Pevný čas** | hráč vybere dny a čas, např. Po/St/Pá 21:00 | hráčem zvolený, jinak W-PM krátká | `active` (hráč si ji sám nastavil) |
| **Po tréninku / zápase** | 60 min po konci nahraného tréninku nebo zápasu (volba 30/60/90). Bez nahrávky podle konce v rozvrhu | W-POST krátká | `passive` |
| **Volný den** | den bez týmového tréninku a bez zápasu, hráčem zvolený čas (výchozí 10:00 o víkendu, 18:00 ve všední den, D) | W-YOGA 20 nebo zvolená partie | `passive` |
| **Se spánkem** | když je zapnutá připomínka spánku: jedna společná zpráva 30 min před časem do postele („Za půl hodiny spát. 7 min zklidnění?“) | W-PM krátká | jako připomínka spánku |

- Nikdy `timeSensitive` ani `critical` [Y29, Y30].
- Akce v notifikaci: „Spustit na hodinkách“ (otevře set přes `startWatchApp`, WORKOUTS.md §5.3), „Za hodinu“ (jen jednou), „Dnes ne“.
- Večerní zápas: připomínka „po zápase“ se nepošle, když by spadla do tichého času. Místo ní jde jen společná zpráva se spánkem, pokud je zapnutá (D).

### 4.3 Kdy se nepošle nic

1. Tichý čas: výchozí od 30 min před časem do postele do 15 min po obvyklém probuzení (z RoutineLearner a spánku). Bez těchto dat 22:00–7:30 (D). Režimy Focus řeší systém sám [Y29].
2. Hráč už dnes dokončil jakýkoli set mobility, jógy nebo dýchání.
3. Týdenní cíl je splněný (výchozí 3, volba 1–7). Zbytek týdne mlčí, stejně jako připomínky FIFA 11+ (`FIFA11Plus.reminderDates`).
4. Den označený jako nemoc (WORKOUTS.md §3.2 B: dnes nic).
5. Deník bolesti: pravidlo 1 (naléhavé) nebo 3 (úder do hlavy) = dnes žádný návrh tréninku (PAIN_LOG.md). Ostatní řádky připomínku nezastaví, set jen vynechá partii (§5.3).
6. Den zápasu (MD), pokud Martin nerozhodne jinak (§6, rozhodnutí 3).
7. Během týmového tréninku a 3 h od jeho začátku (stejné okno jako `TrainingPrompts.quietAfterStart`), kromě režimu „po tréninku“.

### 4.4 Jak neotravovat

- **Ignorováno** = na notifikaci nikdo neklepl a do 3 h nezačal žádný set (D).
- Po **3 ignorovaných za sebou** chodí připomínky jen v každý druhý plánovaný den (D).
- Po **5 ignorovaných za sebou** se připomínky pozastaví. V aplikaci se jednou objeví otázka: „Připomínky mobility nechodí vhod. Změnit čas, nebo vypnout?“ (D).
- „Dnes ne“ dvakrát za týden ve stejném čase: aplikace nabídne jiný čas (D).
- Každý dokončený set počítadlo nuluje.
- Žádné počítadlo dnů v řadě. Souhrn „Mobilita 2× tento týden“ jen v týdenním přehledu (WEEKLY_REVIEW.md).

### 4.5 Technicky

- Stejně jako FIFA 11+ a spánek v `iOSApp/Reminders.swift`: jednorázové `UNCalendarNotificationTrigger` na 7–14 dní dopředu, prefix `mobility-`, přepočet při změně rozvrhu, zápasů, spánku nebo dokončení setu.
- Režim „po tréninku“ potřebuje konec nahrávky z hodinek. Ten přijde s přenosem tréninku na telefon. Telefon pak naplánuje jednu notifikaci (D).
- Interruption level: `passive` přidá zprávu do seznamu bez rozsvícení displeje, `active` ji ukáže hned [Y30]. **Ověřeno.**

---

## 5. Jak to zapadá do aplikace

### 5.1 Plánování: které dny

| Den | Co nabídnout | Pravidlo |
|---|---|---|
| MD (zápas) | nic (otevřené rozhodnutí 3: večer W-BR nebo W-PM krátká) | WEEK_PLANNING: v den zápasu nic |
| MD+1 | W-POST krátká nebo dlouhá, W-PM, W-BR, krátké partie, W-YOGA 20 | MD+1 nepovinně až 20–25 min (WEEK_PLANNING) |
| MD+2 | vše jemné, včetně W-YOGA | M1 smí od MD+1 (okno `after: 1`) |
| MD+3 až MD-2 | vše, včetně dlouhých partií a W-YOGA 30 | — |
| MD-1 | W-PRE krátká nebo dlouhá. Večer W-PM krátká nebo W-BR. Celkem za den ≤ 15 min | WEEK_PLANNING: MD-1 nejvýš 15 min mobility; P1, P2 |
| Den s týmovým tréninkem | před: FIFA 11+ (týmová rozcvička), doma W-PRE. Po: W-POST krátká nebo W-PM | P1, P2 |
| Připravenost červená | jen jemné sety (W-POST, W-PM, W-BR, krátké partie) | WORKOUTS §3.2 B: red = jen REC |
| Nemoc | nic | WORKOUTS §3.2 B |

**Týdenní strop:** dnes mobilita max. 3× týdně (WEEK_PLANNING). Návrh (D, rozhodnutí 4): sety do 10 min a dýchání se do stropu nepočítají. Strop platí jen pro sety od 15 min (W-POST dlouhá, W-PM dlouhá, W-YOGA).

**Zátěž:** zapisovat jako `ActivityKind.mobility` s výchozí námahou 2 (PLANNING.md), dýchání 1. W-YOGA 30 tak dá 60 AU (D, rozhodnutí 10).

**Cíl „víc rozsahu“ (fáze 4):** hráč vybere partii, aplikace na 4 týdny naplánuje dlouhou verzi aspoň ve 3 dnech týdně, ≥ 5 min na sval (P5), na MD-1 a před tréninkem ji přesune na večer (P1).

### 5.2 Hodinky: řízený časovač s haptikou

Dnes: hodinky umí řízené plány (`GuidedPlan`), mobilita používá `HKWorkoutActivityType.flexibility`, odpočinek mezi sériemi je 30 s a cviky na opakování čekají na „Hotovo“. Mezi dvěma bloky práce hodinky žádný čas navíc nedávají (další blok začne hned, `GuidedRun`); 15 s přechodu je jen v odhadu délky.

Návrh:

1. **Každý blok časovaný.** Opakování se převedou na čas (počet × tempo). Hráč v pozici nic neťuká. „Hotovo“ smí blok ukončit dřív (to už `GuidedRun.complete` umí).
2. **Výměna strany a přechod jsou skutečné bloky.** Výměna = odpočinek 5 s („Druhá strana“). Přechod = odpočinek 15 s s názvem dalšího cviku. Pak `plannedSeconds` přesně rovná vzorci v §3.1 (mezi bloky práce už nejsou žádné přechody navíc).
3. **Haptika, kterou už aplikace má:** začátek výdrže `.start`, začátek odpočinku `.stop`, 3 klepnutí `.click` na konci odpočinku, konec `.success` (`GuidedWorkoutController`). To na v1 stačí.
4. **Haptika navíc (fáze 2, D, nutno vyzkoušet na hodinkách):**
   - výměna strany: `.navigationLeftTurn` nebo `.navigationRightTurn` podle strany, která přijde (Apple: „turn left/right“ [Y33]). Hráč pozná stranu bez pohledu.
   - PNF: začátek stahu `.directionUp`, povolení `.directionDown`, protažení `.start`. Tři bloky (6 s práce, 3 s odpočinek, 20 s práce) dnešní motor zvládne.
   - dýchání: `.directionUp` na začátku nádechu, `.directionDown` na začátku výdechu. 12 klepnutí za minutu může být moc, proto volba „jen první minuta“.
5. **Obrazovka:** název cviku, strana („Levá“ / „Pravá“), velké zbývající sekundy a kruh. Při přechodu název a ikona dalšího cviku. Při dýchání rozšiřující se kruh a „Nádech“ / „Výdech“. Tep jen jako informace, bez zón.
6. **Sezení:** dál `HKWorkoutSession`. Drží aplikaci naživu se zhasnutým displejem a aplikace ho už má. Alternativa `WKExtendedRuntimeSession` typu „physical therapy“ (do 1 h, na pozadí, „stretching, strengthening, or range-of-motion exercises“) by šla, ale aplikace smí mít jen jeden typ extended runtime session [Y34]. **Ověřeno.** Nemá smysl ji přidávat.
7. **Typ cvičení v Apple Zdraví** [Y31] (**ověřeno**: popisy typů):
   - W-PRE → `.preparationAndRecovery` („warm-up and therapeutic activities like foam rolling and stretching“)
   - W-POST → `.cooldown` („low intensity stretching and mobility exercises following a more vigorous workout“)
   - W-YOGA, W-AM → `.yoga`
   - partie, W-PM → `.flexibility` (jako dnes)
   - W-BR → `.mindAndBody` a navíc vzorek `mindfulSession` (Mindful Minutes, watchOS 3+ [Y32]). To chce nové oprávnění k zápisu (rozhodnutí 6).

### 5.3 Bolest a hranice MDR

- Sety vybírá hráč nebo plán. Deník bolesti je **nikdy nespouští, nenabízí ani nevybírá** (PAIN_LOG.md, PAIN.md §4.4). Mobilita „podle partie“ je obecné cvičení pro všechny.
- **Brána podle partie** (D, rozhodnutí 2): když deník hlásí bolest v oblasti, set té partie je dnes nedostupný a celé sety ty cviky vynechají. Řádek pod setem: „Bez cviků na tuto oblast (deník bolesti).“ To je stejná logika jako u doplňků (`AppModel.painLevels`). Délka se přepočítá vzorcem.
- Mapování partií na oblasti deníku (`BodyRegion`):

| Partie | Oblasti deníku, které ji vypnou |
|---|---|
| kyčle | `hip`, `groin` |
| třísla | `groin` |
| zadní stehna | `hamstring` |
| lýtka a kotníky | `calf`, `ankle` |
| přední stehna | `knee` (cviky s hlubokým ohnutím kolena) |
| bedra | `lowerBack` |
| hrudní páteř, ramena, krk | žádná. `BodyRegion` je nemá; `other` nic nevypíná (rozhodnutí 2) |

- Zakázaná slova jako u deníku bolesti (léčba, uleví od bolesti, rehabilitace, terapie, diagnóza a další, PAIN_LOG.md). Platí pro texty mobility ve všech 6 jazycích.
- Bezpečnostní pravidlo během setu je P9 (ostrá bolest, brnění: konec). `PainGuard` (každá řízená rutina končí nad 3/10, PAIN_LOG.md) platí i pro sety mobility.

### 5.4 Obrazovky

1. **Přidat trénink:** nová sekce „Mobilita a jóga“ (vedle „Body areas“) se dvěma řádky: „Podle partie“ a „Celé sestavy“. Každý řádek setu ukáže „4 / 10 min“ (krátká / dlouhá) a dnešní dostupnost (např. „Zítra zápas: jen dynamický“).
2. **Detail setu:** přepínač Krátká / Dlouhá s minutami, seznam cviků s dávkou a stranami, pomůcky, „Proč“ (důkazy podle §1, text bez slibů), tlačítka „Spustit na hodinkách“ a „Zapsat jako hotové“.
3. **Detail cviku:** název, partie, Jak, častá chyba, upozornění. Obrázek je otevřené rozhodnutí 7.
4. **Nastavení → Připomínky → Mobilita:** zapnout, režimy, dny a čas, set, týdenní cíl, tichý čas, náhled „Příští: čt 21:00“.
5. **Dnes:** karta jen když je naplánovaná nebo po tréninku („Chceš 9 min zklidnění?“).
6. **Hodinky:** seznam plánů (dnešní inbox) a obrazovky z §5.2.

### 5.5 Datový model (náčrt)

```swift
public enum MobilityArea: String, Codable, CaseIterable, Sendable {
    case hips, groin, hamstrings, calvesAnkles, quads, lowerBack, thoracic, shoulders, neck
    /// Pain-log regions that keep this area out today (§5.3); empty = never blocked.
    public var painRegions: Set<BodyRegion> { … }
}

public enum MobilityKind: String, Codable, Sendable { case dynamic, staticHold, pnf, yoga, breathing, roller }

public enum MobilityWork: Hashable, Sendable {
    case hold(seconds: Int)
    case reps(Int, secondsEach: Double)
    case pnf(contract: Int, relax: Int, stretch: Int)
    case breaths(Int, inhale: Int, hold: Int, exhale: Int)
    var seconds: Int { … }                       // w in §3.1
}

public enum MobilityCaution: String, Sendable { case u2Knees, u3DeepKnee, u4HeadDown, u5Neck, u6Breath, u7Roller }
public enum MobilityEquipment: String, Sendable { case mat, band, roller, wall, chair, sofa, doorway }

public struct MobilityExercise: Sendable, Identifiable {
    public var id: Exercise                      // the existing enum, extended with the catalogue IDs
    public var areas: [MobilityArea]
    public var kind: MobilityKind
    public var work: MobilityWork
    public var perSide: Bool
    public var equipment: Set<MobilityEquipment>
    public var cautions: [MobilityCaution]
}

public enum MobilitySetID: String, Codable, CaseIterable, Sendable {
    case hips, groin, hamstrings, calvesAnkles, quads, lowerBack, thoracic, shoulders, neck
    case preTraining, recovery, morning, evening, yoga, breathing
}
public enum MobilityLength: String, Codable, Sendable { case short, long, extended }   // extended: breathing 15 min

public struct MobilitySet: Sendable {
    public var id: MobilitySetID
    public var length: MobilityLength
    public var items: [(exercise: Exercise, rounds: Int, work: MobilityWork?)]
    public var dynamicOnly: Bool                 // P1: allowed before training and before the MD-1 session
    public static let countdown = 5, sideSwitch = 5, move = 15
    public var plannedSeconds: Int { … }         // formula §3.1
    public func without(_ regions: Set<BodyRegion>) -> MobilitySet { … }   // pain gate §5.3
}

public struct MobilityReminders: Codable, Sendable {
    public var enabled = false
    public var fixed: [FixedSlot] = []           // weekdays, hour, minute, set
    public var afterSessionDelay: Int? = nil     // minutes: 30, 60, 90
    public var dayOff: DayOffSlot? = nil
    public var withBedtime = false
    public var weeklyTarget = 3
    public var ignoredInRow = 0
}
```

- **Napojení na hodinky:** `GuidedPlan` dnes nese `workout: WorkoutID`. Nejmenší změna: plán mobility má `workout = .mobility` a nové volitelné pole `mobilitySet` a `mobilityLength`. `GuidedPlanner` pro mobilitu vloží bloky výměny a přechodu (§5.2). Neznámá pole starší hodinky přeskočí, ale nové hodnoty `Exercise` neznají a plán nedekódují. Plány mobility tedy potřebují aktualizovanou aplikaci na hodinkách (D: telefon to má poznat a říct).
- **Testy:** `plannedSeconds` každého setu = součet bloků na hodinkách = čísla v §3; brána bolesti; okna kolem zápasu; P1 (na MD-1 jen `dynamicOnly`); plánovač připomínek (1 denně, tichý čas, týdenní cíl, ztišení po ignorování, nic při nemoci a u pravidel 1 a 3); `LocalizationAuditTests` a zakázaná slova v 6 jazycích.

### 5.6 Fáze

| Fáze | Obsah | Proč v tomhle pořadí |
|---|---|---|
| **1** | Katalog, 9 partií × 2 verze, W-PRE, W-POST, W-PM, W-BR. Délky vzorcem. Brána bolesti. Okna kolem zápasu a P1. Hodinky: časované bloky, výměna 5 s, přechod 15 s, dnešní haptika. Zápis jako mobilita. 6 jazyků. | Odpovídá přímo na story: sety, délka předem, detailní návod |
| **2** | Hodinky: haptika stran, PNF fáze, tempo dechu. Typy cvičení ve Zdraví. Mindful Minutes (po rozhodnutí 6) | Potřebuje test na skutečných hodinkách |
| **3** | Připomínky (§4): pevný čas a se spánkem, pak po tréninku a volný den. Ztišení po ignorování | Má smysl, až jsou sety ověřené |
| **4** | W-AM, W-YOGA 20 a 30. Plánování v týdnu. Cíl „víc rozsahu v partii“ na 4 týdny | Navazuje na týdenní plán |
| **5** | Obrázky nebo animace cviků (rozhodnutí 7). Časovač i na iPhonu bez hodinek. Zkratka „Spusť večerní zklidnění“ | Drahé na podklady |

Odhad textů: 63 cviků × (název, jak, chyba, upozornění) + 15 setů, v 6 jazycích. To je největší položka fáze 1 (D).

---

## 6. Rozhodnutí pro Martina

1. **Kde v aplikaci:** nová sekce „Mobilita a jóga“ v Přidat trénink (doporučuji), nebo cíle uvnitř dnešní aktivity „Mobilita“? Pozor na název: „Body areas“ (B1–B4) jsou síla a rovnováha. Návrh: přejmenovat na „Síla a rovnováha podle partie“ a novou sekci „Mobilita podle partie“.
2. **Bolest a mobilita:** vypnout set partie při jakékoli bolesti z deníku (doporučuji, drží hranici MDR a pravidlo doplňků), nebo dovolit jemnou mobilitu při 1–3/10 na přání hráče? A co krk, ramena a hrudník, které deník nemá: přidat je do `BodyRegion`?
3. **Večer v den zápasu:** povolit W-BR a W-PM krátkou jako „ne trénink“? Doporučuji ano (žádná zátěž). Dnes platí „MD: nic“.
4. **Týdenní strop:** nepočítat sety do 10 min a dýchání do stropu 3× týdně? Doporučuji ano.
5. **Připomínky ve v1:** které režimy? Doporučuji pevný čas a „se spánkem“, ostatní později.
6. **Apple Zdraví:** zapisovat dýchání jako Mindful Minutes? Je to nové oprávnění. Doporučuji ano, s vlastním dotazem.
7. **Obrázky cviků:** v1 jen text (doporučuji), nebo kreslené obrázky? Bez nich je návod méně srozumitelný, s nimi je to práce a asi 60 podkladů (dýchání obrázek nepotřebuje).
8. **Haptika stran** (`navigationLeftTurn` / `RightTurn`): vyzkoušet na tvých hodinkách, než se použije.
9. **W-PRE a FIFA 11+:** W-PRE jen pro vlastní trénink, MD-1 a domov, před týmovým tréninkem dál 11+. Souhlasíš?
10. **Zátěž:** zapisovat mobilitu a jógu s námahou 2 (dýchání 1) do týdenní zátěže, nebo je z výpočtu vynechat?
11. **Text karty M1:** nechat („Strečink ve studiích zranění nesnížil“), nebo zpřesnit na „Ve většině studií strečink zranění nesnížil“ kvůli [Y13]? Doporučuji nechat; [Y12] je novější a větší.
12. **Výměna strany 5 s místo 15 s** změní i délky B1–B4 (WORKOUTS.md §5.1, otevřená mezera 10–27 min). Řešit spolu, nebo zvlášť?

---

## 7. Zdroje

Přístup: **plný** = plný text; **abs** = abstrakt; **vyhl.** = abstrakt a údaje přes výsledky vyhledávání z více shodných zdrojů; **oficiální** = dokumentace Apple.

1. [Y1] Behm DG, Blazevich AJ, Kay AD, McHugh M. Acute effects of muscle stretching on physical performance, range of motion, and injury incidence in healthy active individuals: a systematic review. *Appl Physiol Nutr Metab*. 2016;41(1):1–11. https://doi.org/10.1139/apnm-2015-0235 (abs, vyhl.)
2. [Y2] Kay AD, Blazevich AJ. Effect of acute static stretch on maximal muscle performance: a systematic review. *Med Sci Sports Exerc*. 2012;44(1):154–164. https://doi.org/10.1249/MSS.0b013e318225cb27 (abs, vyhl.)
3. [Y3] Blazevich AJ, Gill ND, Kvorning T, et al. No effect of muscle stretching within a full, dynamic warm-up on athletic performance. *Med Sci Sports Exerc*. 2018;50(6):1258–1266. https://doi.org/10.1249/MSS.0000000000001539 (abs, vyhl.)
4. [Y4] Opplert J, Babault N. Acute effects of dynamic stretching on muscle flexibility and performance: an analysis of the current literature. *Sports Med*. 2018;48(2):299–325. https://doi.org/10.1007/s40279-017-0797-9 (citace ověřena; závěry jen sekundárně přes citující práce)
5. [Y5] Warneke K, Thomas E, Blazevich AJ, et al. Practical recommendations on stretching exercise: a Delphi consensus statement of international research experts. *J Sport Health Sci*. 2025;14:101067. https://doi.org/10.1016/j.jshs.2025.101067 , https://pmc.ncbi.nlm.nih.gov/articles/PMC12305623/ (plný, první dvě třetiny textu)
6. [Y6] Afonso J, Clemente FM, Nakamura FY, et al. The effectiveness of post-exercise stretching in short-term and delayed recovery of strength, range of motion and delayed onset muscle soreness: a systematic review and meta-analysis of randomized controlled trials. *Front Physiol*. 2021;12:677581. https://doi.org/10.3389/fphys.2021.677581 (abs přes Europe PMC)
7. [Y7] Behm DG, Alizadeh S, Daneshjoo A, et al. Acute effects of various stretching techniques on range of motion: a systematic review with meta-analysis. *Sports Med Open*. 2023;9:107. https://doi.org/10.1186/s40798-023-00652-x (plný, výňatky přes vyhledávání)
8. [Y8] Konrad A, Alizadeh S, Daneshjoo A, et al. Chronic effects of stretching on range of motion with consideration of potential moderating variables: a systematic review with meta-analysis. *J Sport Health Sci*. 2024;13(2):186–194. https://doi.org/10.1016/j.jshs.2023.06.002 (abs)
9. [Y9] Thomas E, Bianco A, Paoli A, Palma A. The relation between stretching typology and stretching duration: the effects on range of motion. *Int J Sports Med*. 2018;39. https://doi.org/10.1055/s-0044-101146 (abs; strany jsem neověřil)
10. [Y10] Garber CE, Blissmer B, Deschenes MR, et al. American College of Sports Medicine position stand. Quantity and quality of exercise for developing and maintaining cardiorespiratory, musculoskeletal, and neuromotor fitness in apparently healthy adults. *Med Sci Sports Exerc*. 2011;43(7):1334–1359. https://doi.org/10.1249/MSS.0b013e318213fefb (plný text, část o ohebnosti; frekvence přes sekundární souhrny)
11. [Y11] Hindle KB, Whitcomb TJ, Briggs WO, Hong J. Proprioceptive neuromuscular facilitation (PNF): its mechanisms and effects on range of motion and muscular function. *J Hum Kinet*. 2012;31:105–113. https://doi.org/10.2478/v10078-012-0011-y (plný)
12. [Y12] Afonso J, Martins R, Thapa RK, et al. How effective is stretching for injury prevention? A large-scale systematic review with meta-analysis. *Sports Med*. 2026 (online 21. 11. 2026). https://doi.org/10.1007/s40279-026-02559-5 , PMID 43066902 (abs přes Europe PMC)
13. [Y13] Takeuchi K, Nakamura M, Fukaya T, Nakao G, Mizuno T. Stretching intervention can prevent muscle injuries: a systematic review and meta-analysis. *Sport Sci Health*. 2024;20(4):1119–1129. https://doi.org/10.1007/s11332-024-01213-9 (vyhl.; počet studií sekundárně). Komentář: Afonso J, Costa, Warneke K. *Sport Sci Health*. 2025;21:1311–1312. https://doi.org/10.1007/s11332-025-01324-x (nečetl jsem)
14. [Y14] Árnason Á, Andersen TE, Holme I, Engebretsen L, Bahr R. Prevention of hamstring strains in elite soccer: an intervention study. *Scand J Med Sci Sports*. 2008;18(1):40–48. https://doi.org/10.1111/j.1600-0838.2006.00634.x (abs)
15. [Y15] Lauersen JB, Bertelsen DM, Andersen LB. 2014, převzato z WORKOUTS.md, zde znovu neověřeno.
16. [Y16] Polsgrove MJ, Eggleston BM, Lockyer RJ. Impact of 10-weeks of yoga practice on flexibility and balance of college athletes. *Int J Yoga*. 2016;9(1):27–34. https://doi.org/10.4103/0973-6131.171710 (abs, vyhl.)
17. [Y17] Pereira AA a kol. Yoga does not attenuate speed, agility and change of direction deficit in professional soccer players. Abstrakt, 28. kongres ECSS, Paříž 2023. https://www.ecss.mobi/DATA/EDSS/C28/28-3082.pdf (abs přes vyhledávání; plný článek s DOI jsem nenašel)
18. [Y18] Skopal LK, Drinkwater EJ, Behm DG. Application of mobility training methods in sporting populations: a systematic review of performance adaptations. *J Sports Sci*. 2024. https://doi.org/10.1080/02640414.2024.2321006 (abs; plný text nedostupný, ročník a strany neověřeny)
19. [Y19] Cramer H, Ward L, Saper R, Fishbein D, Dobos G, Lauche R. The safety of yoga: a systematic review and meta-analysis of randomized controlled trials. *Am J Epidemiol*. 2015;182(4):281–293. https://doi.org/10.1093/aje/kwv071 (abs)
20. [Y20] Laborde S, Allen MS, Borges U, et al. Effects of voluntary slow breathing on heart rate and heart rate variability: a systematic review and a meta-analysis. *Neurosci Biobehav Rev*. 2022;138:104711. https://doi.org/10.1016/j.neubiorev.2022.104711 (jen zvýraznění vydavatele)
21. [Y21] Laborde S, Hosang T, Mosley E, Dosseville F. Influence of a 30-day slow-paced breathing intervention compared to social media use on subjective sleep quality and cardiac vagal activity. *J Clin Med*. 2019;8(2):193. https://doi.org/10.3390/jcm8020193 (abs)
22. [Y22] Raidl P, Wessner B, Laister S, Csapo R. No evidence for the efficacy of slow-paced breathing as a recovery strategy after sprint interval training. *Int J Sports Physiol Perform*. 2026;21(2):302–311. https://doi.org/10.1123/ijspp.2025-0138 (abs přes Europe PMC)
23. [Y23] Fincham GW, Strauss C, Montero-Marin J, Cavanagh K. Effect of breathwork on stress and mental health: a meta-analysis of randomised-controlled trials. *Sci Rep*. 2023;13:432. https://doi.org/10.1038/s41598-022-27247-y (abs; g pro stres z navazující práce stejných autorů)
24. [Y24] Wang WL, Chen KH, Pan YC, Yang SN, Chan YY. The effect of yoga on sleep quality and insomnia in women with sleep problems: a systematic review and meta-analysis. *BMC Psychiatry*. 2020;20:195. https://doi.org/10.1186/s12888-020-02566-4 (abs přes PEDro)
25. [Y25] Walsh NP, Halson SL, Sargent C, et al. Sleep and the athlete: narrative review and 2021 expert consensus recommendations. *Br J Sports Med*. 2021;55(7):356–368. https://doi.org/10.1136/bjsports-2020-102025 (abs; text o relaxaci nepřečten). Bonnar D, Bartel K, Kakoschke N, Lang C. Sleep interventions designed to improve athletic performance and recovery. *Sports Med*. 2018;48(3):683–703. https://doi.org/10.1007/s40279-017-0832-x (abs)
26. [Y26] Wiewelhove T, Döweling A, Schneider C, et al. A meta-analysis of the effects of foam rolling on performance and recovery. *Front Physiol*. 2019;10:376. https://doi.org/10.3389/fphys.2019.00376 (plný, závěry; procenta jen sekundárně)
27. [Y27] Lally P, van Jaarsveld CHM, Potts HWW, Wardle J. How are habits formed: modelling habit formation in the real world. *Eur J Soc Psychol*. 2010;40(6):998–1009. https://doi.org/10.1002/ejsp.674 (abs, vyhl.)
28. [Y28] Bidargaddi N, Almirall D, Murphy S, et al. To prompt or not to prompt? A microrandomized trial of time-varying push notifications to increase proximal engagement with a mobile health app. *JMIR Mhealth Uhealth*. 2018;6(11):e10123. https://doi.org/10.2196/10123 (abs)
29. [Y29] Apple. Human Interface Guidelines: Managing notifications. https://developer.apple.com/design/human-interface-guidelines/managing-notifications (oficiální)
30. [Y30] Apple. UNNotificationInterruptionLevel. https://developer.apple.com/documentation/usernotifications/unnotificationinterruptionlevel (oficiální; iOS 15+, watchOS 8+)
31. [Y31] Apple. HKWorkoutActivityType. https://developer.apple.com/documentation/healthkit/hkworkoutactivitytype (oficiální; popisy typů yoga, flexibility, mindAndBody, preparationAndRecovery, cooldown)
32. [Y32] Apple. HKCategoryTypeIdentifier.mindfulSession. https://developer.apple.com/documentation/healthkit/hkcategorytypeidentifier/mindfulsession (oficiální; iOS 10+, watchOS 3+)
33. [Y33] Apple. WKHapticType. https://developer.apple.com/documentation/watchkit/wkhaptictype (oficiální)
34. [Y34] Apple. Using extended runtime sessions. https://developer.apple.com/documentation/watchkit/using-extended-runtime-sessions (oficiální)
35. [Y35] Warneke K, Lohmann LH. Revisiting the stretch-induced force deficit: a systematic review with multilevel meta-analysis of acute effects. *J Sport Health Sci*. 2024;13(6):805–819. https://doi.org/10.1016/j.jshs.2024.05.002 (jen abstrakt)
36. [Y36] Konrad A, Alizadeh S, Daneshjoo A, et al. Chronic effects of stretching on range of motion with consideration of potential moderating variables: a systematic review with meta-analysis. *J Sport Health Sci*. 2024;13(2):186–194. https://doi.org/10.1016/j.jshs.2023.06.002 (jen abstrakt)
37. [Y37] Arntz F, Markov A, Behm DG, et al. Chronic effects of static stretching exercises on muscle strength and power in healthy individuals across the lifespan: a systematic review with multi-level meta-analysis. *Sports Med*. 2023;53(3):723–745. https://doi.org/10.1007/s40279-022-01806-9 (jen abstrakt)
38. [Y38] Balban MY, Neri E, Kogon MM, et al. Brief structured respiration practices enhance mood and reduce physiological arousal. *Cell Rep Med*. 2023;4(1):100895. https://doi.org/10.1016/j.xcrm.2022.100895 (jen abstrakt)
39. [Y39] Toussaint L, Nguyen QA, Roettger C, et al. Effectiveness of progressive muscle relaxation, deep breathing, and guided imagery in promoting psychological and physiological states of relaxation. *Evid Based Complement Alternat Med*. 2021;2021:5924040. https://doi.org/10.1155/2021/5924040 (jen abstrakt)
40. [Y40] Raj T, Hamlin MJ, Elliot CA. Association between hamstring flexibility and sprint speed after 8 weeks of yoga in male rugby players. *Int J Yoga*. 2021;14(1):71–74. https://doi.org/10.4103/ijoy.ijoy_79_20 (jen abstrakt)

Převzato z repa a zde znovu neověřeno: Thorborg 2017 (FIFA 11+, PLANNING.md §2.5), Van Hooren & Peake 2018 a Lauersen 2014 (WORKOUTS.md §8), pravidla MD z WEEK_PLANNING.md, hranice MDR z PAIN.md §4.

### Co jsem neověřil nebo nenašel

- Plné texty [Y8], [Y9], [Y12], [Y13], [Y18], [Y20], [Y25]: jen abstrakty nebo výňatky.
- Přesnou délku jógové lekce v [Y16].
- Jakoukoli studii dýchání nebo jógy po zápase u fotbalistů.
- Tempo dynamických cviků, výměnu strany 5 s, přechod 15 s a hodnoty připomínek: vše D.
- Účinek body scanu (BR4) samotného: je jen RCT podobné techniky (progresivní svalová relaxace). Box breathing (BR3) testovalo RCT [Y38].
- Zda jsou haptiky `navigationLeftTurn` a `navigationRightTurn` na zápěstí dost odlišné.
