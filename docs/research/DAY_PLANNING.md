# Plán dne: cílová zátěž, potřeba spánku, stav tréninku, deník návyků

Podklad pro story #110, #111, #113 a #112. Stav k 28. 11. 2026. Navazuje na [SPORTS_SCIENCE.md](SPORTS_SCIENCE.md), značky [Rn] odkazují do jeho seznamu literatury, nové zdroje mají značky [D1]–[D3] na konci tohoto dokumentu.

Konvence jsou stejné jako v SPORTS_SCIENCE.md:

- **Jistota** je *vysoká*, *střední* nebo *nízká*.
- **Ověřeno** znamená, že to stojí ve zdroji, který jsem otevřel. Četl jsem jen abstrakty.
- **Odvozeno** je náš návrh. Všechny prahy a koeficienty níže jsou odvozené, pokud není uvedeno jinak. Pro amatéry validované hodnoty neexistují.

---

## 1. Cílová zátěž na dnešek (#110)

### Co říká evidence

- **sRPE:** zátěž jednotky = námaha (CR-10) × minuty [R1]. Ve fotbale koreluje s tepovými metodami [R3]. *Jistota: vysoká.*
- **Tvar týdne u profesionálů:** zátěž klesá k zápasu. Vůči zápasu je to přibližně 71–72 % zrychlení a zpomalení na MD-4, 62–69 % na MD-3 a 56–61 % na MD-2 [R61]. MD-1 je den s nejnižší zátěží [R62]. *Jistota: střední (profesionálové).*
- Pevná čísla pro cílovou zátěž amatéra jsem nenašel. *Jistota: střední (absence důkazu).*

### Metoda (odvozeno, jistota nízká až střední)

Typ dne určuje DayPlanner (SPORTS_SCIENCE.md 6.2). Připravenost se do typu promítá už tam: oranžová ho sníží o stupeň, červená omezí na lehký trénink. Cíl je pak rozsah vztažený k **hráčově obvyklé jednotce**, tedy mediánu zátěže ohodnocených tréninků za 6 týdnů (aspoň 3):

| Typ dne | Podíl obvyklé jednotky | Námaha (RPE) |
|---|---|---|
| Hlavní trénink | 1,0–1,25 | 7–8 |
| Střední | 0,75–1,0 | 5–6 |
| Lehký | 0,45–0,7 | 3–4 |
| Aktivace (MD-1) | 0,3–0,5 | 4–5 |
| Regenerace | 0–0,15, nejvýš 30 min | 1–2 |
| Zápas | bez cíle | – |

- **Personalizace podle typu dne:** předchozí jednotky roztřídíme stejnými pravidly rozpisu (MD+1, MD-1, MD+2, MD-2, ostatní). Pokud jich má hráč v daném typu dne aspoň 3, použije se jeho medián ± 15 %, ale jen uvnitř pásma z tabulky. Když by průnik byl užší než 10 % obvyklé jednotky, zůstane pásmo. Tím se respektuje, jak hráč obvykle trénuje, a zároveň se drží tvar týdne.
- **Červená připravenost** navíc ponechá jen spodní polovinu rozsahu.
- **Úder do hlavy, doporučení z rešerše 12/2026 (rozhodnutí C19; od 19. 12. 2026 je v kódu jen text, plánovač se nemění):** „žádný trénink“ jen ten den nestačí. Britská pravidla pro amatérský sport (UK 2024) chtějí aspoň 24 h bez sportu, trénink s rizikem nárazu hlavy až po 14 dnech bez příznaků a zápas nejdřív 21. den, nad 28 dní lékař [D9]. Aplikace má ukázat časovou osu a varovné příznaky, nikdy „můžeš hrát“; texty patří před zveřejněním k právní kontrole.
- **Den bez tréninku nemá cíl** (oprava 2. 12. 2026): když se hráč v check-inu označí za nemocného („dnes odpočívej“)
  nebo deník bolesti hlásí naléhavou odpověď či úder do hlavy („žádný trénink“), řádek „Odpočinek, nebo zátěž do …,
  nebo až 30 min velmi lehce“ se neukáže. Knihovna doplňků v ty dny také nic nenabízí.
- **Během pauzy** (běží plán přestávky) se do týdenního rozpočtu nepočítají týmové tréninky z rozvrhu.
- **Dokud nejsou 3 ohodnocené jednotky,** obvyklá jednotka je 450 (námaha 6 × 75 min, běžný amatérský trénink). *Odvozeno.*
- **Nápověda k délce:** minuty = střed rozsahu / střed RPE, zaokrouhleno na 5 min. Například „asi 70 min při námaze 7–8“. Hráč může délku vyměnit za intenzitu, cílem je rozsah zátěže.
- **Po tréninku:** součet dnešních ohodnocených tréninků se porovná s rozsahem: „v cíli“, „nad cílem“ nebo „pod cílem“. Zápas se do porovnání nepočítá. Když jednotka nemá hodnocení námahy, aplikace o něj požádá.

---

## 2. Potřeba spánku a čas do postele (#111)

### Co říká evidence

- **Konsenzus (Walsh et al. 2021):** nedostatečný spánek je obvykle méně než 7 h za noc. Jednotný cíl „7–9 h“ autoři nedoporučují a spánek doporučují individualizovat [R54]. *Jistota: vysoká.*
- **Akutní nedostatek spánku** (≤ 6 h) zhoršuje výkon v průměru o 7,56 %. Nejvíc škodí dřívější probuzení, méně pozdní usnutí [R55]. *Jistota: vysoká.* Pro nás z toho plyne, že vstávání před ranním výkopem je potřeba plánovat od večera.
- **Prodloužení spánku (Mah et al. 2011):** 11 basketbalistů se 5–7 týdnů snažilo trávit v posteli aspoň 10 h. Sprint se zrychlil z 16,2 na 15,5 s, úspěšnost trestných hodů i trojek vzrostla o 9 %, zlepšila se nálada i ospalost během dne [D1]. *Jistota: nízká až střední (malá studie bez kontrolní skupiny), ale směr je konzistentní s konsenzem.*

### Metoda (odvozeno)

- **Osobní potřeba:** medián délky spánku za 60 dní z nocí, po kterých měl hráč v ranním dotazníku kvalitu spánku 4 nebo 5 (aspoň 5 takových nocí).
  - Jinak se použije medián všech nocí (aspoň 7).
  - Jinak 8 h.
  - Hodnota nikdy neklesne pod **7 h** (hranice z [R54]) a nepřekročí 10 h. Pro 13–18 let doporučuje AASM 8–10 h [D8], takže u nezletilých je dolní mez 7 h příliš nízká (rešerše 12/2026; kód zatím 7 h má, úprava čeká na režim pro mládež, rozhodnutí V10 a R4).
  - Noci kratší než 3 h jsou chybný záznam a nepočítají se.
  - **Odpověď hráče (B10b, C10):** otázka „kolik hodin spánku potřebuješ“ (5 až 10 h po půlhodinách) je výchozí odhad, dokud není dost dobrých nocí; potom se ukáže vedle spočtené hodnoty jako kontrola, když se liší o 1 h a víc (**naše volba**). Podklad: Walsh 2021 [R54], Sargent 2021 (potřeba jednou otázkou, 8,3 h proti 6,7 h). Noci označené jako noční směna / neobvyklé se do potřeby nepočítají (P22).
- **Vstávání:** medián konců spánku za 28 dní, zvlášť pro pracovní dny a víkendy (aspoň 3 rána daného druhu, jinak všechna). Bez dat se počítá s 7:00.
  - Pokud je zítra zápas se známým výkopem, vstávání je nejpozději 3 h před výkopem. *Odvozeno.*
  - **Zápas venku s časem odjezdu (B10b, P23):** vstávání je nejpozději hodinu před odjezdem, když je to dřív než 3 h před výkopem; hodina na přípravu je naše volba a text ji označuje jako odhad (rešerše říká jen „odvodit vstávání od odjezdu“, jistota nízká až střední). Bez nové notifikace a bez připomínky nabíjení; připomínky jen přes stávající výpočet.
- **Čas do postele** = vstávání − potřeba − 15 min na usnutí, zaokrouhleno dolů na 5 min.
  - Před zápasem navíc **o 30 min dřív**, ve dvou nocích před ním (`SleepPlan`; původně jen v jedné, viz [READINESS.md](algorithms/READINESS.md) §3.7 a [IMPLEMENTED_READINESS.md](algorithms/IMPLEMENTED_READINESS.md) §5). Opírá se o [D1] a o studie prodloužení spánku před jeho ztrátou [D4], [D5]; [R55] (Craven 2022) to nepodporuje, ten je o akutní ztrátě spánku, ne o „banking“. Konkrétní hodnota 30 min a dvě noci jsou naše volba.
- **Spánkový dluh:** pokud poslední 3 noci chyběla do potřeby v součtu aspoň 1,5 h, karta to popíše a doporučí dřívější večer. Bez hodnocení a bez varování.
- **Připomínka:** volitelná, ve výchozím stavu vypnutá. Přijde 30 min před časem do postele, plánuje se na 7 večerů dopředu (`SleepPlanner.reminderNights`) a přepočítá se při každém obnovení dat. Klepnutí otevře Dnes večer. Noc změny času viz docs/AUTOMATION.md §6 (NT4).

---

## 3. Stav tréninku: trend 4 týdnů (#113)

### Co říká evidence

- **ACWR nepoužívat** jako predikci ani jako „zóny rizika“: má statistické artefakty a neprokázanou prediktivní hodnotu [R32, R33]. Obhajitelné je jen popisné srovnání [SPORTS_SCIENCE.md, shrnutí bod 2]. *Jistota: vysoká.*
- **Tep při submaximální rychlosti** je nejspolehlivější tepový ukazatel aerobní kondice (CV 1–3,5 %) a lépe zachytí dlouhodobé zlepšení než krátkodobou únavu [R28]. Náš odhad tepu při rychlosti z rovnoměrných běhů v běžných jednotkách šumí víc. *Jistota: nízká (odvozeno).*

### Metoda (odvozeno)

- **Zátěž:** průměrná týdenní zátěž za posledních 28 dní proti 28 dnům předtím.
  - Poměr nad 1,2 znamená „roste“, pod 0,8 „klesá“, jinak „drží“.
  - Srovnání se ukáže, až historie sahá k začátku předchozího okna, prakticky po 8 týdnech.
  - Jde o dvě po sobě jdoucí okna stejné délky, ne o akutní a chronický průměr, a nemá žádné „zóny“.
- **Kondice:** průměr tepu z rovnoměrných běhů (aspoň 3 min při 7–13 km/h, poslední minuta), přepočtený na hráčovu referenční rychlost, v obou oknech (aspoň 3 běhy v každém); změna se počítá až nad 2 × hráčův vlastní šum rozdílu a nad 3 % (algorithms/FITNESS.md 2.2 a 7).
  - Změnu bereme vážně až od 3 tepů/min, což jsou zhruba 2 % tepu při běhu [R28].
- **Počet jednotek** za týden v posledních 4 týdnech.
- **Výstup:** jedna věta, například „Poslední 4 týdny: zátěž drží, tep při 9,5 km/h nižší, 2,5 jednotky týdně.“
  - Pod ní dva řádky s čísly a poznámka „popis, ne varování ani předpověď“.
  - Texty neobsahují slova o riziku. Hlídá to test ve všech jazycích.

---

## 4. Deník návyků: alkohol, kofein, stres (#112)

### Co říká evidence

- **Alkohol (Gardiner et al. 2025, metaanalýza 27 studií u zdravých dospělých):** REM spánek začíná později a je kratší už po nízké dávce (≤ 0,5 g/kg, asi 2 nápoje) a s dávkou se zhoršuje. Rychlejší usnutí a dřívější hluboký spánek jen po vysoké dávce (≥ 0,85 g/kg, asi 5 nápojů). Vliv na celkovou délku spánku nešlo určit (velká nejistota) [D6]. Starší přehled Ebrahim et al. 2013 [D2] („v každé dávce zkracuje usínání“) je tím překonaný a odporoval by `SLEEP_STAGES.md`. *Jistota: střední až vysoká (jen abstrakt, laboratorní studie).*
- **Kofein (Drake et al. 2013):** 400 mg kofeinu 0, 3 i 6 h před spaním narušilo spánek. I 6 h před spaním zkrátilo celkový spánek o víc než hodinu (objektivně měřeno doma). Subjektivně to účastníci často nepoznali [D3]. *Jistota: střední (12 lidí, vysoká dávka).*
  - **Rozhoduje dávka** (Gardiner et al. 2025, dvojitě slepý zkřížený RCT, 23 mužů s obvyklým příjmem pod 300 mg denně, domácí částečná polysomnografie): 100 mg ani 4 h před spaním spánek v průměru nezměnilo; 400 mg 4 h před spaním zkrátilo celkový spánek o 50,6 min; 400 mg do 12 h před spaním pozdější usnutí [D7]. Hranice níže tedy není špatná, ale neplatí, že každá káva po ní vadí. *Jistota: střední (jen muži, střední konzumenti).*
  - Hranice „po 14:00“ byla původní praktická volba (8 h před spaním při usínání kolem 22–23 h). Dnes aplikace bere osobní čas: obvyklé usínání − 9 h, zaokrouhleno dolů na půlhodinu; 14:00 platí jen bez dat o usínání (READINESS.md §3.9, IMPLEMENTED_READINESS.md §5). *Odvozeno.*
- **Stres mimo fotbal:** subjektivní stres patří mezi rušivé vlivy tepových ukazatelů [R28] a je položkou wellness dotazníků [R20]. Pro vztah ke spánku amatérských hráčů jsem studii nehledal. Proto jen popis v datech hráče.

### Metoda (odvozeno)

- **Otázky:** tři volitelné otázky k rannímu dotazníku, ve výchozím stavu vypnuté:
  - alkohol včera: žádný / 1–2 / 3 a víc,
  - kofein (káva, energetický nápoj, kola) včera po osobním čase (obvyklé usínání − 9 h; bez dat 14:00): ano / ne,
  - stres mimo fotbal 1–5, kde 5 = klid, stejně jako ostatní položky.
- **Ukládání:** odpovědi se ukládají jen do záznamu ranního dotazníku. Jsou tedy v telefonu a ve hráčových zálohách. Nikam se neposílají, nejdou do Zdraví, do hodinek ani do widgetu.
- **Vzorce:** pro každý návyk se porovná spánek noci, která skončila ráno dotazníku, ve dvou skupinách:
  - po alkoholu proti bez alkoholu,
  - po pozdním kofeinu proti bez něj,
  - stres 1–2 proti 4–5; trojky se nepočítají.
- **Metrika:** u kofeinu a stresu medián délky spánku z hodinek, bez hodinek průměr hodnocení kvality spánku. U alkoholu je hlavní číslo tep následujícího rána proti hráčovu obvyklému (pás, jinak denní klidový tep z Apple), srovnání po alkoholu a bez něj; je to jediný test vzorce. HRV následujícího rána a rozdělení 1–2 / 3 a víc jsou čísla bez verdiktu. Délka spánku zůstává jen jako záloha, když některá skupina nemá aspoň 8 rán s tepem; karta pak říká, že délka spánku alkohol ukazuje špatně, protože podle metaanalýzy 27 studií u zdravých dospělých je jeho vliv na délku spánku nejistý [D6]. Po velkém množství alkoholu byl standardizovaný efekt u tepu větší než u HRV (d 0,97 proti 0,55; Altini & Plews 2021, 28 175 uživatelů aplikace, ráno vleže; ne fotbalisté). Rozhodnuto 19. 12. 2026, C18; podrobně READINESS.md 3.9. Aplikace zatím nemá tep z noci, použije ranní hodnotu.
- **Rána po zápase:** zůstávají mimo srovnání. Když ale víc večerů s alkoholem připadá na rána po zápase než na ostatní rána a je aspoň 8 takových rán s alkoholem a 8 bez něj, srovnává se ráno po zápase s alkoholem a ráno po zápase bez něj. Dokud obě skupiny nejsou plné, zůstává srovnání ostatních rán a řádek pod ním řekne, kolik rán po zápase chybí. Je to pořád jedno srovnání, takže počet testů se nemění. Známé omezení: okno je 90 dní a při jednom zápase týdně se do něj 8 a 8 rán po zápase nevejde (asi 13 zápasů); podrobně READINESS.md 3.9.
- **Podmínky zobrazení:** aspoň **8 nocí v každé skupině** (`PatternTest.minimumPerGroup`), za posledních 90 dní. Vždy se uvádějí počty nocí. „Jasný“ je vzor jen při 90% intervalu bez nuly na všech datech i v obou polovinách. Výhrada: ochrana před náhodou je jen částečná, viz [algorithms/READINESS.md](algorithms/READINESS.md) 3.8 a IMPLEMENTED_READINESS.md §6 (čísla jsou vlastní simulace, ne publikovaný výsledek).
- **Formulace:** rozdíl pod nejmenším smysluplným rozdílem signálu (u spánku 20 min; `PatternTest`, IMPLEMENTED_READINESS.md §6) se označí „zatím žádný jasný rozdíl“. Texty jsou neutrální: žádné „měl bys“, „špatné“, „vyhni se“. Hlídá to test ve všech jazycích. Pod kartou je poznámka, že jde o vzorce, ne o důkaz příčiny.

---

## 5. Nemoc ve dvou úrovních a zkušební trénink (C19)

„Cítím se nemocný“ má dvě úrovně (jen rýma, příznaky v celém těle). Obě zůstávají dnem odpočinku; u příznaků v celém těle text radí k lékaři při horečce, příznacích na hrudi nebo prudkém tepu. Po vypnutí přepínače aplikace ukáže kartu o prvním tréninku: po rýmě popíše vlastní zkušební trénink podle konsenzu (60–70 % obvyklé intenzity, kontrola po 10–20 minutách a po 24 hodinách, až v klidu nezbývají příznaky); po příznacích v celém těle a po nemoci bez zapsané úrovně řekne, že návrat má podle konsenzu vést lékař, protože konsenzus vlastní test popisuje jen pro lehké infekce. Hráč kartu může odmítnout. Do dokončení nebo odmítnutí plán nenabízí zátěž zápasu ani těžký trénink (nejvýš lehký den; `IllnessReturn`, `DayPlanner.advise`, `PhoneDay.restCeiling`). Nabídka bez odpovědi vyprší 14 dní po posledním nemocném dni (vlastní volba). Zdroj a omezení: [research/SAFETY_CARDS.md](SAFETY_CARDS.md) §1 (konsenzus expertů, obsah vysoká jistota, validace nízká).

---

## 6. Karta zápasového dne a „Moje rutina“ (D3a, rozhodnutí C20 a C25)

Jedna karta na obrazovce Dnes v den zápasu z rozpisu a večer před ním. **Ve výchozím stavu vypnutá**: jeden přepínač v Nastavení a jedna řádka na Dnes první zápasový den, která ji nabídne (jde odmítnout navždy). Karta nikdy neukáže číslo o připravenosti, nic o zranění a žádný verdikt o noci. Kroky vybírá čistá funkce v AppCore (`MatchDayCard.steps`: čas, čas výkopu, nastavení a to, co hráč vyplnil). Má nejvýš 5 kroků, kroky, které skončily, zmizí. Texty: `MatchDayStrings` (6 jazyků). Nadpis karty je „Kroky na zápasový den“, aby se nepletl s nadpisem doporučení „Zápasový den“ hned pod ní. Kroky stojí na časové ose, která končí výkopem (`MatchDayTimeline`): jídlo 4 hodiny před ním, rutina 90 minut a konec rozcvičky 15 minut. Na ose je krátký název, celou větu čte VoiceOver. Pruh se soupeřem a odpočtem nahoře na Dnes a celá karta spánku nad osou jsou v den zápasu vždy, i s vypnutou kartou.

| Krok | Kdy se ukáže | Zdroj a co bylo čteno |
|---|---|---|
| Večer před: větší porce přílohy k večeři (příklady rýže, těstoviny, brambory) | zítra je zápas, od 17:00 (naše volba) | Report 4.5 (ř. 989) a poznámka 12 (ř. 391, UEFA [1]); NUTRITION.md 1.2: den před zápasem 6–8 g/kg, Collins 2021 [N2], čteno v autorském rukopisu. V textu žádné gramy. Příklady jídel: NUTRITION.md 4.5, rozhodnutí 9 (obecné potraviny). Jistota střední (poznámka 12, ř. 349). |
| Ráno: nejdřív ranní dotazník | v den zápasu, dokud není vyplněný a do výkopu zbývá víc než 90 minut | Report 5.2 (ř. 1287): „ráno krátký dotazník před číslem a žádný negativní verdikt o spánku jako první věta“ (poznámky 04 a 05). |
| Jídlo 3–4 hodiny před výkopem | do 3 hodin před výkopem (okno 3–4 h) | NUTRITION.md 1.2 (UEFA 2021 [N2], rukopis): „jídlo s 1–3 g/kg 3–4 h před výkopem“. V textu jen „3–4 hodiny“, bez gramů. |
| Pít k jídlu a v hodinách před výkopem | do 2 hodin před výkopem (naše volba) | Poznámka 12 (ř. 85, 349) a report 5.2 uvádějí 5–7 ml/kg 2–4 h před výkopem (UEFA). `NUTRITION.md` toto číslo nemá, proto je text **bez čísla**. |
| „Jez a pij to, co máš vyzkoušené z tréninku“ | vždy spolu s jídlem nebo pitím | Report 4.5 (ř. 989), poznámka 12 (ř. 391 a 453): „co máš vyzkoušené“, „vyzkoušej v tréninku“. |
| Kofein | **vynecháno** | Žádná věta v aplikaci k tomu nesedí: `caffeineNote` je o spánku večer po tréninku a `whyCaffeine` obsahuje dávky. Rozhodnutí P24 (kofein jen jako text) zůstává; věta se přidá, až bude schválená. |
| Moje rutina | od 90 minut před výkopem (naše volba), jen když ji hráč napsal | Poznámka 20 (ř. 147, 268, 301): rutina před výkonem, střední až vysoká jistota. Čísla z Rupprecht 2021/24 (g 0,6–0,7) jsou jen z druhé ruky a průchod 29 je neověřil (report 4.6, ř. 1102), proto **žádné číslo** v aplikaci ani zde. Text je hráčův, zobrazí se tak, jak je napsaný, bez rozboru. |
| Jeden cíl pro to, jak hraješ, a klíčové slovo | od 4 hodin před výkopem (naše volba); dvě krátká nepovinná pole | Poznámka 20 (ř. 141, 270): procesní cíle, střední jistota; čísla Williamson 2022/24 jsou jen z druhé ruky a neověřená (report ř. 1102), **bez čísel**. Klíčové slovo (v rešerši „slovo-pokyn“): instruktážní sebemluva proti motivační, Xiao 2026, plný text (report ř. 1102). Příklady jsou jen text v poli. |
| Dvě minuty pomalého dýchání | od 90 minut před výkopem | Poznámka 20 (ř. 41, 149, 294): zklidnění před výkonem Wells 2012, plný text (46 hudebníků); na výkon jsou data slabá (Zhang 2025, plný text), proto věta nic neslibuje. Odkaz vede na stávající cvičení „Dlouhý výdech“ (4 s nádech, 8 s výdech, 10 dechů = 2 minuty; `Mobility.swift`). |
| Rozcvička tak, aby pauza do výkopu nebyla delší než asi 10–15 minut | od 90 do 10 minut před výkopem (naše volba) | Silva 2018 (přehled 30 studií): jen abstrakt (report ř. 903, poznámka 08 ř. 24 a 283). Odkaz otevře stávající rozcvičku FIFA 11+ (před zápasem části 1 a 3). Bez rozcvičky na den nemoci nebo po nouzovém záznamu deníku bolesti, jako karta „Navrhováno dnes“. |
| Mistrovský zápas: „Zjisti, co o nošení hodinek říkají pravidla tvé soutěže“ | do 2 hodin před výkopem | Report 4.7 (ř. 1200): IFAB Law 4, plný text; aplikace žádnou asociaci nejmenuje. Odkaz vede na stávající text „Hodinky v ligovém zápase“. Mistrák se pozná podle typu posledního zápasu (`MatchDefaults`, výchozí liga); typ zítřejšího zápasu aplikace nezná. Brankáři (pozice v profilu) mají pod větou šedou poznámku o nošení hodinek v zápase (`WatchPlayStrings.goalkeeperNote`, D8; zdroje a čísla v SENSORS_AND_SAMPLING.md 3.6); stejnou poznámku mají ve druhém odstavci na stránce „Hodinky v ligovém zápase“. Nic neblokuje, nemá přepínač a nic nového se neukládá. |
| Po zápase: ohodnotit úsilí, odpovědět na otázky deníku | po konci zápasu (výkop + 2 hodiny) do půlnoci | Nic nového se neptá, předává se tomu, co aplikace má (hodnocení úsilí, deník zápasu, otázky z PR #597). |
| Večer po pozdním výkopu | po konci zápasu s výkopem od 18:00 (`ReadinessContext.eveningKickoffHour`) | Stávající neutrální věta o večerním zápase a noci, `ReadinessStrings.eveningMatchExpected` (PR #600). Nic o tom, kolik pít. |

Bez času výkopu (celodenní záznam v kalendáři) karta ukáže jen kroky, které hodiny nepotřebují: dotazník, „co máš vyzkoušené“, cíl a slovo, dech a mistrák. Při dvou zápasech v jeden den se karta řídí prvním, po jeho konci (výkop + 2 hodiny) druhým. Během zápasu je karta prázdná, tedy skrytá.

**Moje rutina, cíl a klíčové slovo** jsou vlastní slova hráče. Délky (naše volba): rutina 300 znaků (pár řádků), cíl 80, slovo 24. Leží v `AppSettings.matchDay`, tedy v nastavení a v hráčově vlastní záloze; nikam jinam: ne na hodinky (`WatchSettings` je nebere), ne do komunity (`PlayerShareProfile`), ne do sdílené nahrávky, CSV, GPX ani do analýzy (testy `theWordsGoOnlyIntoThePlayersOwnBackup` a `theWatchTheCommunityAndTheSharedRecordingCarryNothingOfIt`). Starší nastavení a záloha bez nich se načtou s kartou vypnutou. Neukládá se žádná analyzovaná hodnota, verze analýzy zůstává. „Smazat všechna data“ ta slova smaže, přepínač karty nechá.

### Ticho před výkopem

Hodinu před výkopem z rozpisu (od jeho první minuty do výkopu) aplikace v iPhonu nedoručí žádnou vlastní připomínku. Pravidlo je z reportu 5.2 (ř. 1287); poznámka 20 (ř. 306, 331) ho opírá o nález jedné výzkumné skupiny o telefonu před výkonem, jistota nízká až střední. 60 minut je naše volba. Počítají se jen zápasy s časem výkopu. Ranní dotazník a rozcvička se posunou na minutu před hodinou ticha, ostatní připomínky (večerní spaní, týdenní přehled, plán, hodnocení úsilí) se zahodí. Co se přesně mění: [algorithms/REMINDERS.md](algorithms/REMINDERS.md). Hodinky mají vlastní výzvu k zahájení zápasu 20 minut před výkopem (`TrainingPrompts.matchLead`); ta zůstala, protože je to výzva k zahájení záznamu, a hodinky jsou mimo tento balíček.

---

## Zdroje (nové)

- [D1] Mah CD, Mah KE, Kezirian EJ, Dement WC. 2011. The effects of sleep extension on the athletic performance of collegiate basketball players. Sleep 34(7):943–950. https://doi.org/10.5665/SLEEP.1132 [abstrakt]
- [D2] Ebrahim IO, Shapiro CM, Williams AJ, Fenwick PB. 2013. Alcohol and sleep I: effects on normal sleep. Alcohol Clin Exp Res 37(4):539–549. https://doi.org/10.1111/acer.12006 [abstrakt]
- [D3] Drake C, Roehrs T, Shambroom J, Roth T. 2013. Caffeine effects on sleep taken 0, 3, or 6 hours before going to bed. J Clin Sleep Med 9(11):1195–1200. https://doi.org/10.5664/jcsm.3170 [abstrakt]
- [D2] výše je v části o alkoholu nahrazen [D6]; zůstává jen kvůli odkazům z jiných dokumentů.
- [D4] Rupp TL, Wesensten NJ, Bliese PD, Balkin TJ. 2009. Banking sleep: realization of benefits during subsequent sleep restriction and recovery. Sleep 32(3):311–321. https://doi.org/10.1093/sleep/32.3.311 [abstrakt]
- [D5] Arnal PJ, Lapole T, Erblang M, Guillard M, Bourrilhon C, Léger D, Chennaoui M, Millet GY. 2016. Sleep extension before sleep loss: effects on performance and neuromuscular function. Med Sci Sports Exerc 48(8). https://doi.org/10.1249/MSS.0000000000000925 [abstrakt]
- [D6] Gardiner C, Weakley J, Burke LM, Roach GD, Sargent C, Maniar N, Huynh M, Miller DJ, Townshend A, Halson SL. 2025. The effect of alcohol on subsequent sleep in healthy adults: a systematic review and meta-analysis. Sleep Med Rev 80:102030. https://doi.org/10.1016/j.smrv.2024.102030 [abstrakt]
- [D7] Gardiner CL, Weakley J, Burke LM, Fernandez F, Johnston RD, Leota J, Russell S, Munteanu G, Townshend A, Halson SL. 2025. Dose and timing effects of caffeine on subsequent sleep: a randomized clinical crossover trial. Sleep 48(4):zsae230. https://doi.org/10.1093/sleep/zsae230 [plný text]
- [D8] Paruthi S, Brooks LJ, D'Ambrosio C, et al. 2016. Recommended Amount of Sleep for Pediatric Populations: A Consensus Statement of the American Academy of Sleep Medicine. J Clin Sleep Med 12(6):785–786. https://doi.org/10.5664/jcsm.5866 [plný text]
- [D9] Sport and Recreation Alliance / UK Government. 2024. UK Concussion Guidelines for Non-Elite (Grassroots) Sport, November 2024 update. https://sportandrecreation.org.uk/files/uk-concussion-guidelines-for-non-elite-grassroots-sport---november-2024-update-accessible-version-061124084259.pdf [plný text]
