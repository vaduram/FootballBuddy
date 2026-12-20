# Karta hráče: celkové hodnocení a šest čísel

Stav 29. 11. 2026 (T-skóre místo pevných kotev), revize 2. 12. 2026 (texty, důvod předběžné karty, otevřená
rozhodnutí na konci), revize 20. 12. 2026 (balíček B7b: karta bez falešné přesnosti, viz „Revize B7b“ níže). Kód: `Packages/AppCore/Sources/AppCore/PlayerRating.swift`
(výpočet), `CardReferences.swift` (reference ze studií), `PlayerCardStrings.swift` a `CardHonestStrings.swift` (texty v 6 jazycích),
`iOSApp/PlayerCardViews.swift` (karta, editor, fotka). Testy: `PlayerRatingTests`, `PlayerCardScenarioTests`, `CardReviewTests`, `HonestCardTests`. Rešerše:
`docs/research/algorithms/FITNESS.md` §2.11.

Martin chtěl kartu „jak mají fotbalisti“, s vlastní fotkou. Karta je vlastní návrh (pruhy posekaného
trávníku, oblouk středového kruhu, barvy aplikace). Tvar, rámečky, barevné úrovně ani zkratky atributů
z EA Sports FC / FIFA Ultimate Team nepřebírá: to je jejich obchodní vzhled.

## Co karta ukazuje

Vše ze zápasů sezóny, které trvaly aspoň 30 odehraných minut (kratší starty nafukují čísla na minutu)
a mají stopu GPS (zápas bez vzdálenosti se vynechá). **Od 20. 12. 2026 se karta s referencí srovnává jen se zápasy od 60 odehraných
minut, 11 na 11, které nejsou veteránské** (`PlayerRatingCalculator.comparisonMatches`, rozhodnutí C16); vlastní sezónní součty
a obrazovka Sezóna zůstávají od 30 minut. Od 4. 12. 2026 navíc vynechá zápasy, kde GPS pokrylo méně než 75 % odehraného času (`SessionSummary.gpsShare`,
rozhodnutí O8), a zápasy importované z jiných hodinek (GPX, TCX, FIT; O9). V součtech sezóny zůstávají a obrazovka
Sezóna je vyjmenuje. Texty u karty tohle pravidlo říkají: „Předběžné do 3 zápasů
od 30 minut s GPS“ a bez čísel „Tvoje čísla se objeví po zápase od 30 minut nahraném s GPS v hodinkách; čísla na
90 minut potřebují 90 minut takových zápasů“ (dřív „Odehraj s hodinkami 90 minut zápasů“, což neplatilo pro
střídání pod 30 minut ani zápas bez GPS). Patička karty („Zápasy 5 · 400 min“) dál ukazuje všechny zápasy sezóny
a minuty z deníku, stejně jako dlaždice na obrazovce Sezóna.
Na 90 minut = Σ hodnota / Σ odehrané minuty × 90, stejně jako na obrazovce Sezóna. Rychlý běh a sprinty
ve standardních pásmech (19,8 a 25,2 km/h), aby šly porovnat se studiemi.

| Číslo | Z čeho | Hodnotí se? |
|---|---|---|
| Rychlost | průměr nejlepších 2s rychlostí ze zápasů (km/h) | ano |
| Sprinty | metry nad 25,2 km/h na 90 minut | pásmo (od 20. 12. 2026), ne T-skóre |
| Rychlý běh | metry v 19,8–25,2 km/h na 90 minut | pásmo (od 20. 12. 2026), ne T-skóre |
| Starty | zrychlení na 90 minut | ne: ukazuje se jen hodnota „/90“ |
| Výdrž | kilometry na 90 minut | ano |
| Pravidelnost | tréninky a zápasy za týden v posledních 6 týdnech; u minulé sezóny v posledních 6 týdnech té sezóny | ne: ukazuje se jen hodnota „/týd.“ |

Vzdálenost, rychlý běh i sprinty se berou jen z odehraných úseků (bez poločasové přestávky a pauz)
a dělí se zaznamenanými odehranými minutami, ne minutami z deníku.

Sprinty a rychlý běh se nepřekrývají (dřív „rychlý běh“ zahrnoval i sprinty), takže sprintová vzdálenost
se v celkovém hodnocení nepočítá dvakrát. Sprinty jsou metry, ne počet: studie uvádějí hlavně vzdálenost a počty
sprintů se liší podle definice. Počty amatérů existují (2–16 sprintů nad 25,2 km/h za zápas podle pozice, Michailidis 2024 [8]; rekreační hráči 12,1 ± 8,0, Everard 2026 [9]), ale s hodinkami srovnatelné nejsou, proto karta zůstává u metrů.

## Stupnice: T-skóre a číslo na kartě

Pro každé hodnocené číslo, od 20. 12. 2026 jen rychlost a výdrž (rychlý běh a sprinty viz „Revize B7b“); Turner 2019, „Total Score of Athleticism“; Efron & Morris 1975:

1. z = (hodnota hráče − průměr reference) / SD reference.
2. Smrštění pro málo zápasů (empirický Bayes): z_shrunk = (1 − B) · z, kde
   B = (σw² / n) / (σw² / n + σb²); n = počet zápasů, σb = SD reference, σw = rozptyl jednoho hráče
   mezi zápasy. Výchozí σw jako podíl průměru reference: výdrž 4 % [odvozeno, FITNESS.md], rychlý běh
   20 % (uvnitř rozsahu 16–30 %, Gregson 2010), rychlost 6 % (z rozptylu
   5,8 % zápasových špiček kolem maxima, Gordon; odvozeno). Sprinty od 20. 12. 2026 40 % (Lord 2020 [15]: variabilita
   sprintové vzdálenosti mezi zápasy 36,3–43,6 %, sub-elita, jen abstrakt; zaokrouhleno nahoru námi), dřív 30 %. Od 6 zápasů se použije hráčův vlastní rozptyl.
3. T = 50 + 10 · z_shrunk (50 = průměr reference, 10 bodů = 1 SD), oříznuté na 1–99 jako v FITNESS.md §2.11 B
   (útočník s 5 km na 90 minut by jinak v editoru četl záporné T-skóre, z ≈ −6).
4. **Číslo na kartě = 72 + 12 · z_shrunk**, oříznuté na 1–99. Je to čisté přeškálování T-skóre
   (72 + 1,2 · (T − 50)), které nenese žádnou informaci navíc: drží zvyk „kolem 72 = běžný amatér“,
   84 = +1 SD (jasně nad průměrem), 96 = +2 SD (zhruba horní 2 %, ale jen pro normální rozložení; rychlý běh a sprinty jsou šikmé, SD je asi 0,75× průměru a víc), 60 = −1 SD. Editor karty ukazuje
   u každého čísla i T-skóre.

**Proč 72 + 12 z a ne přímo T:** produktové rozhodnutí bylo zachovat vzhled karty a intuici „72-ish =
běžný amatér“. T-skóre (50 ± 10) by bylo statisticky obvyklejší, ale na kartě by hráč s průměrnými
čísly viděl 50 a četl by to jako „podprůměr“.

Příklad smrštění (záložník, odvozeno z tabulky níže): B pro rychlý běh je 0,32 po 1 zápasu a 0,14
po 3 zápasech; pro výdrž 0,16 a 0,06; pro rychlost 0,41 a 0,19. Smrštění a pásmo sprintů se počítá dál, ale na kartě se neukazuje:
jen řídí, dokud je karta „Předběžná“.

## Reference

| Číslo | Reference (průměr ± SD) | Zdroj | Jistota |
|---|---|---|---|
| Rychlost | 29,1 ± 2,1 km/h, průměrná zápasová špička amatérů (89,4 ± 5,8 % jejich maxima) | Gordon et al. [1]; abstrakt uvádí GPS 10 Hz, 17 hráčů ve 12 zápasech | nízká (hodinky měří 2s hodnotu z 1 Hz GPS) |
| Výdrž | obránce 9,03 ± 0,66, záložník 9,77 ± 0,90, útočník 9,98 ± 0,84, bez pozice 9,41 ± 0,88 km/90 | Miguel 2022 [2], tabulka 1, m/min × 0,09 | střední (1 tým, 10 Hz; vzdálenost z 1 Hz je studii blíž než rychlé úseky) |
| Rychlý běh | obránce 424 ± 216, záložník 496 ± 144, útočník 610 ± 145, bez pozice 461 ± 182 m/90 | Miguel 2022, 19,8–25,2 km/h (VHSRD) přepočtené na 90 min | nízká (1 Hz podhodnocuje) |
| Sprinty | obránce 141 ± 116, záložník 123 ± 76, útočník 274 ± 88, bez pozice 136 ± 102 m/90 | Miguel 2022, nad 25,2 km/h (SpD) přepočtené na 90 min | nízká |
| Starty | žádná | publikovaná čísla (10 Hz + akcelerometr, prahy 2–4 a > 4 m/s²) s hodinkami nesedí | – |
| Pravidelnost | žádná | chování, ne běh | – |

**Druhá amatérská reference (12/2026):** Tojo 2023 [10] (12 týmů, 179 hráčů, 4.–5. úroveň, 10 Hz, přáteláky) dává podobnou celkovou vzdálenost (asi 100 proti 105 m/min), ale sprinty asi poloviční (41,8 ± 42,1 m na 45 min, tedy asi 84 m na zápas proti 148 m u Miguel 2022). Sprintová reference z Miguel 2022 je tedy možná asi 2× nadsazená; jedna reference je jeden tým. Od 20. 12. 2026 karta ukazuje rozsah ze dvou zdrojů (viz „Revize B7b“); odlišení přáteláku od mistráku v referenci zatím není.

Pozice aplikace sdružují pozice studie podle počtu pozorování: obránce = 35 stoperů + 38 krajních obránců,
záložník = 44 středních + 28 krajních záložníků, útočník = 10 útočníků, bez pozice a brankář = sloupec
„tým“ (155 pozorování, bez brankářů). Sdružený průměr = vážený průměr; sdružený rozptyl = vážený
rozptyl uvnitř pozic + rozptyl průměrů. Na 90 minut: hodnota × 90 / (vzdálenost / m/min) dané pozice
(studie měřila celé zápasy, cca 98 min).

## Celkové hodnocení

- Do 19. 12. 2026: prostý průměr z_shrunk hodnocených běžeckých čísel (rychlost, výdrž, rychlý běh, sprinty), převedený
  stejně: 72 + 12 · průměr. Tři ze čtyř čísel tak měřila rychlost. Od 20. 12. 2026 viz „Revize B7b“, část 6.
- Žádné váhy podle pozice: pozici už řeší reference podle pozice.
- Pravidelnost se do celkového hodnocení nepočítá nikdy (zůstává na kartě jako hodnota za týden).
- Brankáři: do 19. 12. 2026 čísla proti všem hráčům v poli, celkové hodnocení ne. Výhrada (12/2026): brankář běhá asi polovinu vzdálenosti hráče v poli, takže čísla vycházela kolem 12–22 a nic neříkala o jeho kvalitě. **Od 20. 12. 2026 čísla bez T-skóre, bez pásma a bez celkového hodnocení** (`PlayerRatingCalculator.score` pro brankáře reference nepoužije), jak to už dělalo `LiteratureBenchmarks`; karta ukáže hodnoty (km, km/h, m). Editor říká proč (`goalkeeperNote`). Profil brankáře s ručními počítadly (rozhodnutí R2) kód zatím neumí.

**Malý vzorek:** bez 90 minut zápasů (od 30 minut) nejsou čísla na 90 minut vůbec. Karta je
„Předběžná“, dokud nemá aspoň 3 zápasy nebo dokud je pásmo 68 % kteréhokoli T-skóre (10 · σw/√n / σb)
širší než ±5 bodů. Smrštění navíc táhne čísla z málo zápasů k 72.

Poznámka pod kartou říká důvod (`PlayerRating.provisionalNote`). Do 6 zápasů stojí pásmo na výchozím σw, takže
neříká nic o hráčových zápasech: poznámka je „Předběžné do N zápasů“, kde N je nejmenší počet zápasů, po kterém
všechna pásma klesnou na ±5 (pásmo klesá s √n; aspoň 3, nejvýš 6). „Tvoje zápasy se zatím hodně liší“ zazní jen
tehdy, když je široké pásmo z hráčova vlastního rozptylu (od 6 zápasů). Příklad: útočník má u sprintů výchozí
σw = 30 % z 274 m proti σb = 88 m, pásmo po 3 zápasech 5,4, po 4 zápasech 4,6; karta je tedy „Předběžné do
4 zápasů“. Dřív mu po 3 stejných zápasech tvrdila, že se jeho zápasy hodně liší.

**Začátek sezóny (rozhodnuto 4. 12. 2026, O10):** dokud běžící sezóna nemá čísla na 90 minut (její kvalifikované zápasy
dají dohromady méně než 90 minut), ukazuje karta minulou sezónu s jejím označením, pokud ta má aspoň jeden kvalifikovaný
zápas (`PlayerRatingCalculator.cardSeason`). Platí to pro kartu na obrazovce Sezóna, v Trendech, v Komunitě, v editoru
i na obrázku ke sdílení. Obrazovka Sezóna pod kartou napíše „Dokud tahle sezóna nemá čísla na 90 minut, karta ukazuje
sezónu 2026/27.“; dlaždice pod kartou patří vybrané sezóně.

## Soutěž na kartě

Pod klubem je soutěž z Nastavení → Klub a zápasy (`AppSettings.competition`), menším a slabším
písmem; bez soutěže řádek chybí. Je i na obrázku sezóny ke sdílení (`SeasonShareCard` kreslí tutéž
kartu). Odkaz „Srovnat úrovně“ pod kartou a v editoru vede na srovnání soutěží
(`docs/research/LEAGUE_LEVELS.md`). Karta je kvůli tomu 300 × 460 bodů (dřív 420, kdy se už spodní
řádek popisků a patička s počtem zápasů ořezávaly).

## Fotka

- PhotosPicker, fotka je volitelná, dá se změnit i odebrat v editoru karty i pod kartou na obrazovce
  Sezóna (tatáž fotka, `PlayerPhotoStore`).
- Pozadí se odstraní přes Vision `VNGenerateForegroundInstanceMaskRequest` (iOS 17.0+) a
  `VNInstanceMaskObservation.generateMaskedImage(ofInstances:from:croppedToInstancesExtent:)`, které vrací
  obrázek, kde je „vše průhledně černé kromě zadaných instancí“ [6, 7]. Když se nic nenajde (nebo model
  neběží, typicky v simulátoru), použije se celá fotka v rámečku s přechodem.
- Fotka se zmenší na 1 200 bodů delší strany a uloží do Application Support (`PlayerCard/photo.bin`,
  ochrana souboru `complete`). Je v záloze (sekce 10). Nikam se neposílá, není součástí sdílení s
  komunitou; na obrázku se objeví jen ve sdílecí kartě, kterou hráč pošle sám. „Smazat všechna data“
  ji smaže taky.
- Zmenšuje se už při dekódování (ImageIO, náhled s otočením podle EXIF), takže fotka 48 Mpx ani
  panoráma nepotřebuje v paměti celou bitmapu (u 48 Mpx asi 190 MB).
- Na kartě je fotka v rámu širokém 184 bodů (silueta 210), aby široký výřez nepřekryl celkové číslo.
- Demo nemá fotku skutečného člověka: bez fotky je silueta `figure.soccer`; obrazovky `share`,
  `sharesquare`, `shareseason` a `season` mají místo výřezu kreslenou postavu (`DemoPlayerPhoto`).

## Fotka na obrázku ke sdílení

- List „Karta ke sdílení“ (trénink i sezóna) má přepínač „Zahrnout moji fotku“. Je zapnutý, když je
  fotka na kartě; bez ní je tam „Přidat moji fotku“.
- „Použít jinou fotku“ vybere fotku jen pro tento obrázek. Projde stejným vyřezáním
  (`PlayerPhotoProcessor`), ale drží se jen v paměti listu: neukládá se, nejde do zálohy a po zavření
  listu zmizí. Rozhodnutí: druhý uložený soubor by znamenal další data v telefonu i v záloze a
  mazání, které by hráč musel hlídat; cena je, že jinou fotku musí příště vybrat znovu.
- Rozvržení (návrhové rozhodnutí): na příběhu (1080 × 1920) stojí hráč vpravo vedle heatmapy, hřiště
  se zmenší z 290 na 254 bodů výšky a čísla zůstanou pod ním přes celou šířku. Na čtverci
  (1080 × 1080) není místo na hřiště, čísla i postavu, takže fotka nahradí heatmapu: čísla jsou vlevo,
  postava vpravo zabere výšku pod nadpisem až k dolnímu okraji.
  Bez fotky jsou oba formáty beze změny. Sezóna kreslí kartu hráče, takže fotka je tam jako na kartě.

## Jak číslo působí na hráče

Karta je normativní srovnání (číslo 72 = běžný amatér). Zpětná vazba v průměru pomáhá (d = 0,41), ale přes třetinu intervencí výkon zhoršila, hlavně když přesunula pozornost od úkolu k „já“ (Kluger & DeNisi 1996 [11]). Pozitivní srovnání s průměrem zlepšilo učení pohybu, negativní ne (Lewthwaite & Wulf 2010 [12]). „Pod průměrem“ může u části hráčů odradit (Edenne 2026 [14] o žebříčcích aktivity) a klima zaměřené na ego mírně snižuje sebedůvěru (r = −0,08; Quick & Lochbaum 2026 [13]). Studii o psychologii herních hodnocení (FIFA, EA FC) u dospělých amatérů jsem nenašel. *Jistota: nízká až střední.*

Z toho plyne: kartu ponechat, ale stavět nahoru vývoj „ty proti sobě“ (rozhodnutí P37; od 20. 12. 2026 obrazovka Sezóna začíná blokem „Tvůj vývoj“ a editor karty také) a u karty říct, že hodinky s 1 Hz GPS mohou dát jiné hodnoty rychlého běhu a sprintů než 10 Hz vesty (poznámka 11 říká, že směr chyby není jistý). Doporučení „hodinky podhodnocují“ z 12/2026 jsme proto do textu nevzali.

## Revize B7b (20. 12. 2026): karta bez falešné přesnosti

Rozhodnutí: C16 (karta srovnává od 60 minut, druhá amatérská reference), P37 (vývoj nahoře), P38 (normy testů), Q3 (celkové
hodnocení ze tří rozměrů). Podklad: poznámky 11, 23, 30 k rešerši 12/2026.

1. **Brankáři.** Čísla bez T-skóre a bez celkového hodnocení. Důvod: brankář uběhne asi polovinu vzdálenosti hráče v poli
   (White 2018 [16]: 4–6 km, 98 % času v nízké intenzitě; profesionálové, jen abstrakt), takže „Výdrž“ vycházela kolem −5 SD
   a na kartě 12–22 (výpočet poznámky 23 ze vzorce výše).
2. **Které zápasy se srovnávají.** Jen od 60 odehraných minut (`PlayerRatingCalculator.minimumComparisonMinutes`), 11 na 11,
   ne veteráni. Prahem 60 minut je odhad rešerše, ne naměřená hranice: střídající mají o 15–25 % víc rychlého běhu na minutu
   (poznámka 11, bod „Per-90 jen ze zápasů od 30 min“) a všechny reference jsou z celých zápasů. Kdo v sezóně nemá žádný
   srovnatelný zápas (jen 7 na 7, jen veteráni, jen střídání pod 60 minut), kartu neztrácí: ukáže se z kvalifikovaných zápasů
   (od 30 minut) jako jeho vlastní čísla bez T-skóre, pásem, celkového hodnocení a „Předběžné“ (`PlayerRating.comparison` =
   `noComparableMatches`), a editor řekne proč. Začátek sezóny (`cardSeason`) se rozhoduje podle kvalifikovaných zápasů jako dřív. Komentář „comparable for partial matches too“ v
   `LiteratureBenchmarks` byl příliš optimistický a je opravený. Stejné pravidlo (60 minut) platí pro větu o zápase a o sezóně
   (`LiteratureBenchmarks.minComparisonMinutes`).
3. **Rozptyl sprintů.** `CardReferences.withinShare(.sprints)` 0,30 → 0,40 (Lord 2020 [15]: 36,3–43,6 %, sub-elitní hráči National
   Premier League, jen abstrakt). Je to hodnota počítaná při zobrazení karty, v souhrnu relace se neukládá: verze analýzy
   se nemění (zůstává 16).
4. **Rychlý běh a sprinty jako pásmo.** Rozložení těchto metrů je silně šikmé (SD zhruba 0,75× průměru a víc, poznámka 11
   bod 13), takže T-skóre na koncích nefunguje (hráč s nulou sprintu dostal 56). Karta ukáže metry na 90 minut a slovo
   „Pod průměry“ / „Mezi průměry“ / „Nad průměry“ (v editoru „… průměry obou amatérských studií“). Hranice pásem jsou dva
   průměry studií, ne rozsah, kde hráči obvykle jsou: asi polovina hráčů vyšší studie je nad horním průměrem. Poznámka 11 nechává volbu mezi logaritmem,
   percentily a pásmy; pásma jsou její možnost (c) a nejlépe sedí k rozsahu ze dvou zdrojů. Tři slova a hranice jsou naše volba.
   Nikde se nepíše „lepší než X %“.
5. **Rozsah ze dvou amatérských referencí.** Od průměru Miguel 2022 (pozice aplikace, na 90 min, viz tabulka referencí) k
   průměru Tojo 2023 [10] (vzdálenost 4 481 m, 19,8–25,2 km/h 170 m, nad 25,2 km/h 41,8 m na 45minutový poločas, hodnoty
   zdvojnásobené námi, tedy 8,96 km, 340 m, 83,6 m). Z Tojo se bere jen průměr: SD poločasu o SD zápasu nic bezpečně neříká.
   Tojo (6 přáteláků, poločas 45 minut hrubého času, podmínka T45 v práci) nemá průměry podle pozice, proto se porovnává s průměrem všech hráčů v poli; rozsah obránce a útočníka je tak širší.
   Dva průměry se ukazují u výdrže (jen informačně, T-skóre dál proti Miguel), rychlého běhu a sprintů. Rychlost zůstává u jediné
   reference (Gordon): druhou amatérskou zápasovou špičku poznámky nemají. „Proč?“ pojmenovává obě studie a uvádí, že průměry týmů sprintu jsou asi 148 a 84 m na 90 minut (poznámka 30), u některých
   pozic dál od sebe, protože Tojo pozice nerozlišuje.
6. **Celkové hodnocení (Q3).** Průměr tří rozměrů se stejnou vahou: výdrž (z), rychlost (z), rychlý běh se sprinty. Pásma
   nemají číslo, proto se v celkovém hodnocení počítají jako −1, 0, +1 SD (naše volba), dvě pásma se zprůměrují. Pásmo tak
   nikdy nepřispěje víc než jednou SD, takže šikmé konce nic nenafouknou. Bez všech tří rozměrů, u brankáře a při
   „Hraju pro radost“ celkové hodnocení chybí. Validované složené hodnocení z dat GPS neexistuje (Maestroni 2023: TSA je pro
   srovnání uvnitř skupiny; Oliva-Lozano 2024: index La Ligy souvisí s odehraným časem r = 0,76; poznámka 11): říká to „Proč?“.
   Poznámka 11 navrhla dvě až tři rozměry (jak našla PCA u profesionálů); my jsme vzali tři podle rozhodnutí Q3.
7. **Vývoj nahoře (P37).** Obrazovka Sezóna začíná blokem „Tvůj vývoj“ (trendy rychlého běhu a sprintů z vlastních zápasů,
   `RunningTrendsContent`), pod ním je „Srovnání s amatérskými zápasy“ a karta. Editor karty ukazuje nejdřív kartu a „Tvůj vývoj“ pod ní.
8. **Normy testů (P38).** Aplikace dnes u testů kondice žádnou normu neukazuje (VIFT a tep se čtou jen proti vlastní historii a
   typické chybě testu), takže nebylo co měnit.
9. **„Hraju pro radost“.** Karta dřív s přepínačem nic nedělala. Teď bez srovnání: hodnoty bez T-skóre, pásem a celkového
   hodnocení, bez „Předběžné“ (`PlayerCardData.comparing`). Platí i pro obrázek ke sdílení.

Na sdíleném obrázku karty jsou stejná pole jako dřív (jméno, klub, soutěž, pozice, sezóna, fotka, celkové hodnocení, šest
čísel, počet zápasů a minut, „Předběžné“). Mění se obsah dvou polí: rychlý běh a sprinty ukazují metry a slovo pásma místo
čísla 1–99; celkové hodnocení se počítá podle bodu 6 a chybí u brankáře.

## Co se změnilo proti první verzi (kotvy 72 = amatér)

- Pevné po částech lineární kotvy nahradila T-skóre proti uvedeným referencím. Kotvy míchaly 10–20 Hz
  literaturu s 1 Hz daty a horní body (85, 97) byly odvozené bez opory.
- Váhy podle pozice (útočník: rychlost 0,25 …) zmizely; celkové = prostý průměr.
- Pravidelnost (dřív 20 % celkového) je mimo celkové hodnocení.
- Starty se nehodnotí: kotvy byly z ukázkových dat aplikace.
- Rychlost byla jediný nejlepší 1s úsek sezóny (náchylný na skok GPS); teď průměr 2s špiček ze zápasů,
  což odpovídá definici reference (průměrná zápasová špička).
- Na 90 minut jen ze zápasů od 30 minut (dřív při málo zápasech ze všech záznamů).

## Zdroje

1. Gordon D, Ali A, Simpkin AJ, Foskett A. Absolute and relative sprint demands of high-level amateur soccer matches: what are we preparing for? J Aust Strength Cond 30(5). https://strengthandconditioning.org/jasc-30-5/3632-original-scientific-research-study-absolute-and-relative-sprint-demands-of-high-level-amateur-soccer-matches-what-are-we-preparing-for [abstrakt, ověřeno 29. 11. 2026: „average peak sprint speed achieved was 29.1 ± 2.1 km·h-1 (89.4 ± 5.8% of MSS)“, 12 zápasů; 17 hráčů a GPS 10 Hz doplněno 12/2026]
2. Miguel M, Oliveira R, Brito JP, Loureiro N, García-Rubio J, Ibáñez SJ. 2022. External Match Load in Amateur Soccer: The Influence of Match Location and Championship Phase. Healthcare 10(4):594. https://doi.org/10.3390/healthcare10040594 [plný text, tabulka 1 čtena 29. 11. 2026: 20 hráčů jednoho portugalského regionálního týmu, 23 celých zápasů, 173 pozorování, PlayerTek 10 Hz]
3. Turner AN, et al. 2019. Total score of athleticism: holistic athlete profiling to enhance decision-making. Strength Cond J 41(6):91–101. https://doi.org/10.1519/SSC.0000000000000506
4. Efron B, Morris C. 1975. Data analysis using Stein's estimator and its generalizations. J Am Stat Assoc 70(350):311–319. https://doi.org/10.1080/01621459.1975.10479864
5. Gregson W, Drust B, Atkinson G, Di Salvo V. 2010. Match-to-match variability of high-speed activities in premier league soccer. Int J Sports Med 31(4):237–242.
6. Apple: VNGenerateForegroundInstanceMaskRequest. https://developer.apple.com/documentation/vision/vngenerateforegroundinstancemaskrequest
7. Apple: generateMaskedImage(ofInstances:from:croppedToInstancesExtent:). https://developer.apple.com/documentation/vision/vninstancemaskobservation/generatemaskedimage(ofinstances:from:croppedtoinstancesextent:)
8. Michailidis Y, Bagkos T, Kaldaras V, Gissis I, Metaxas TI. 2024. The Profile of the Internal Load of Amateur Soccer Players during Official Matches with Formation 1-4-3-3 and Relationships with Indexes of External Load. Appl Sci 14(1):258. https://doi.org/10.3390/app14010258 [plný text]
9. Everard E, Carroll P, Doherty S, Harrison M, Krustrup P. 2026. Normative Data for Physical Activity and Heart Rate Metrics of Recreational Football Among the General Male Population – The Football Cooperative Initiative. J Strength Cond Res 40(4):e366–e372. https://pmc.ncbi.nlm.nih.gov/articles/PMC13007903/ [plný text]
10. Tojo Ó, Spyrou K, Teixeira J, Pereira P, Brito J. 2023. Effective playing time affects technical-tactical and physical parameters in football. Front Sports Act Living 5:1229595. https://doi.org/10.3389/fspor.2023.1229595 [plný text]
11. Kluger AN, DeNisi A. 1996. The effects of feedback interventions on performance: a historical review, a meta-analysis, and a preliminary feedback intervention theory. Psychol Bull 119(2):254–284. https://doi.org/10.1037/0033-2909.119.2.254 [sekundárně, abstrakt]
12. Lewthwaite R, Wulf G. 2010. Social-comparative feedback affects motor skill learning. Q J Exp Psychol 63(4):738–749. https://doi.org/10.1080/17470210903111839 [abstrakt]
13. Quick H, Lochbaum M. 2026. Situational and dispositional achievement goals' relationships with measures of state and trait sport confidence: a systematic review and meta-analysis. Eur J Investig Health Psychol Educ 16(2):18. https://doi.org/10.3390/ejihpe16020018 [abstrakt]
14. Edenne N, Harsora R, Rivera AR, Nuss K, König LM, Arigo D. 2026. Perceptions of physical activity leaderboards: a mixed methods analysis across two studies. Digit Health 12. https://doi.org/10.1177/20552076261490728 [plný text]

15. Lord C, Blazevich AJ, Abbiss CR, Ma'ayah F. 2020. A Reduction in Match-to-match Variability Using Maximal Mean Analyses in Sub-elite Soccer. Int J Sports Med 41(5):300–305. https://doi.org/10.1055/a-1073-7851 [abstrakt: National Premier League (podle působiště autorů australská), 20 hráčů, 26 zápasů nahráno, 10 v analýze; CV sprintové vzdálenosti 36–44 %, maximální průměrné rychlosti 4,9–7,0 %]
16. White A, Hills SP, Cooke CB, et al. 2018. Match-play and performance test responses of soccer goalkeepers: a review of current literature. Sports Med 48:2497–2516. https://doi.org/10.1007/s40279-018-0977-2 [abstrakt, přehled 26 záznamů, profesionální brankáři; brankáři uběhnou asi 4–6 km, asi 50 % vzdálenosti hráčů v poli; přes poznámku 23]

## Co není ověřené

- Žádné validované celkové hodnocení z dat ze zápasů neexistuje: karta je transparentní shrnutí, ne
  skautská známka. Od 2. 12. 2026 to hráč čte i v editoru na konci popisu stupnice (`scaleNote`, FITNESS.md
  §2.11 „Keep the 'not a scouting grade' text“); dřív to stálo jen v kódu.
- Tým reference trénoval třikrát týdně se zápasem v neděli (Miguel 2022, metody: „a match (Sunday) and three training
  sessions“, ověřeno 1. 12. 2026). Karta to od 1. 12. 2026 píše v popisku (LEVEL_AND_OFFSEASON.md 1.4): hráč týmu,
  který trénuje jednou týdně, bude pod ním častěji, i když na svou soutěž stačí.
- Od 20. 12. 2026 má rychlý běh, sprinty i výdrž dvě reference (Miguel, Tojo), rychlost stále jen jednu: abstrakt jedné studie (Gordon). Dřív: reference je jeden amatérský tým (Miguel) a abstrakt jedné studie (Gordon). Hodinky (1 Hz) rychlý běh
  a sprinty podhodnocují, takže reální hráči mohou mít tato čísla systematicky nižší. Až bude v komunitě
  aspoň 50 hráčů na pozici, nahradit reference rozložením hráčů s hodinkami (a verzovat je).
- Výchozí rozptyl jednoho hráče (σw) pro výdrž a rychlost je odvozený, ne změřený.
- Vyříznutí pozadí na reálném zařízení (v simulátoru model nemusí běžet).

## Rozhodnuto 4. 12. 2026 (dřív otevřená rozhodnutí z revize karty 2. 12. 2026)

- **Pravidelnost na kartě minulé sezóny (O7):** varianta (a), 6 týdnů před koncem té sezóny
  (`PlayerRatingCalculator.regularityEnd`: poslední sekunda sezóny). Cena: konec sezóny bývá pauza, takže číslo vyjde
  nízko. Návrhové rozhodnutí, studie k tomu nejsou.
- **Zápas s GPS jen část času (O8):** varianta (a). Každý souhrn ukládá podíl odehraného času s použitelnými body GPS
  (`SessionSummary.gpsShare` = `trackedSeconds` / aktivní čas; body horší než 20 m a mezery nad 10 s se nepočítají).
  Zápasy pod 75 % se vynechají z karty, čísel na 90 minut a trendů, v součtech sezóny zůstanou. 75 % je výchozí hodnota
  aplikace z FITNESS.md §2.7 („hide the value if > 25 % excluded“ [Inferred]). Dřív by záložník s jediným zápasem
  a GPS 45 z 90 minut měl výdrž kolem 17 místo 72. Verze analýzy 10: souhrny se jednou přepočítají na pozadí; souhrn
  ještě bez podílu se počítá jako dřív.
- **Importované zápasy (O9):** varianta (b). Zápasy z GPX, TCX nebo FIT (`SessionRecord.importedFrom`) se vynechají
  z karty, čísel na 90 minut a trendů a zůstanou v součtech sezóny. Varianta (c), kontrola hustoty bodů, zůstává
  možností, až budou data z cizích hodinek k ověření.
- **Začátek sezóny (O10):** varianta (b), viz odstavec „Začátek sezóny“ výše.
