# Karta hráče: celkové hodnocení a šest čísel

Stav 29. 11. 2026 (T-skóre místo pevných kotev), revize 2. 12. 2026 (texty, důvod předběžné karty, otevřená
rozhodnutí na konci). Kód: `Packages/AppCore/Sources/AppCore/PlayerRating.swift`
(výpočet), `CardReferences.swift` (reference ze studií), `PlayerCardStrings.swift` (texty v 6 jazycích),
`iOSApp/PlayerCardViews.swift` (karta, editor, fotka). Testy: `PlayerRatingTests`, `PlayerCardScenarioTests`, `CardReviewTests`. Rešerše:
`docs/research/algorithms/FITNESS.md` §2.11.

Martin chtěl kartu „jak mají fotbalisti“, s vlastní fotkou. Karta je vlastní návrh (pruhy posekaného
trávníku, oblouk středového kruhu, barvy aplikace). Tvar, rámečky, barevné úrovně ani zkratky atributů
z EA Sports FC / FIFA Ultimate Team nepřebírá: to je jejich obchodní vzhled.

## Co karta ukazuje

Vše ze zápasů sezóny, které trvaly aspoň 30 odehraných minut (kratší starty nafukují čísla na minutu)
a mají stopu GPS (zápas bez vzdálenosti se vynechá). Texty u karty tohle pravidlo říkají: „Předběžné do 3 zápasů
od 30 minut s GPS“ a bez čísel „Tvoje čísla se objeví po zápase od 30 minut nahraném s GPS v hodinkách; čísla na
90 minut potřebují 90 minut takových zápasů“ (dřív „Odehraj s hodinkami 90 minut zápasů“, což neplatilo pro
střídání pod 30 minut ani zápas bez GPS). Patička karty („Zápasy 5 · 400 min“) dál ukazuje všechny zápasy sezóny
a minuty z deníku, stejně jako dlaždice na obrazovce Sezóna.
Na 90 minut = Σ hodnota / Σ odehrané minuty × 90, stejně jako na obrazovce Sezóna. Rychlý běh a sprinty
ve standardních pásmech (19,8 a 25,2 km/h), aby šly porovnat se studiemi.

| Číslo | Z čeho | Hodnotí se? |
|---|---|---|
| Rychlost | průměr nejlepších 2s rychlostí ze zápasů (km/h) | ano |
| Sprinty | metry nad 25,2 km/h na 90 minut | ano |
| Rychlý běh | metry v 19,8–25,2 km/h na 90 minut | ano |
| Starty | zrychlení na 90 minut | ne: ukazuje se jen hodnota „/90“ |
| Výdrž | kilometry na 90 minut | ano |
| Pravidelnost | tréninky a zápasy za týden v posledních 6 týdnech | ne: ukazuje se jen hodnota „/týd.“ |

Vzdálenost, rychlý běh i sprinty se berou jen z odehraných úseků (bez poločasové přestávky a pauz)
a dělí se zaznamenanými odehranými minutami, ne minutami z deníku.

Sprinty a rychlý běh se nepřekrývají (dřív „rychlý běh“ zahrnoval i sprinty), takže sprintová vzdálenost
se v celkovém hodnocení nepočítá dvakrát. Sprinty jsou metry, ne počet: studie uvádějí vzdálenost, počty
sprintů amatérů jsme nenašli.

## Stupnice: T-skóre a číslo na kartě

Pro každé hodnocené číslo (Turner 2019, „Total Score of Athleticism“; Efron & Morris 1975):

1. z = (hodnota hráče − průměr reference) / SD reference.
2. Smrštění pro málo zápasů (empirický Bayes): z_shrunk = (1 − B) · z, kde
   B = (σw² / n) / (σw² / n + σb²); n = počet zápasů, σb = SD reference, σw = rozptyl jednoho hráče
   mezi zápasy. Výchozí σw jako podíl průměru reference: výdrž 4 % [odvozeno, FITNESS.md], rychlý běh
   20 % a sprinty 30 % (uvnitř a na horním okraji 16–30 %, Gregson 2010), rychlost 6 % (z rozptylu
   5,8 % zápasových špiček kolem maxima, Gordon; odvozeno). Od 6 zápasů se použije hráčův vlastní rozptyl.
3. T = 50 + 10 · z_shrunk (50 = průměr reference, 10 bodů = 1 SD), oříznuté na 1–99 jako v FITNESS.md §2.11 B
   (útočník s 5 km na 90 minut by jinak v editoru četl záporné T-skóre, z ≈ −6).
4. **Číslo na kartě = 72 + 12 · z_shrunk**, oříznuté na 1–99. Je to čisté přeškálování T-skóre
   (72 + 1,2 · (T − 50)), které nenese žádnou informaci navíc: drží zvyk „kolem 72 = běžný amatér“,
   84 = +1 SD (jasně nad průměrem), 96 = +2 SD (zhruba horní 2 %), 60 = −1 SD. Editor karty ukazuje
   u každého čísla i T-skóre.

**Proč 72 + 12 z a ne přímo T:** produktové rozhodnutí bylo zachovat vzhled karty a intuici „72-ish =
běžný amatér“. T-skóre (50 ± 10) by bylo statisticky obvyklejší, ale na kartě by hráč s průměrnými
čísly viděl 50 a četl by to jako „podprůměr“.

Příklad smrštění (záložník, odvozeno z tabulky níže): B pro rychlý běh je 0,32 po 1 zápasu a 0,14
po 3 zápasech; pro výdrž 0,16 a 0,06; pro rychlost 0,41 a 0,19.

## Reference

| Číslo | Reference (průměr ± SD) | Zdroj | Jistota |
|---|---|---|---|
| Rychlost | 29,1 ± 2,1 km/h, průměrná zápasová špička amatérů (89,4 ± 5,8 % jejich maxima) | Gordon et al. [1], vzorkovací frekvence v abstraktu neuvedena | nízká (hodinky měří 2s hodnotu z 1 Hz GPS) |
| Výdrž | obránce 9,03 ± 0,66, záložník 9,77 ± 0,90, útočník 9,98 ± 0,84, bez pozice 9,41 ± 0,88 km/90 | Miguel 2022 [2], tabulka 1, m/min × 0,09 | střední (1 tým, 10 Hz; vzdálenost z 1 Hz je studii blíž než rychlé úseky) |
| Rychlý běh | obránce 424 ± 216, záložník 496 ± 144, útočník 610 ± 145, bez pozice 461 ± 182 m/90 | Miguel 2022, 19,8–25,2 km/h (VHSRD) přepočtené na 90 min | nízká (1 Hz podhodnocuje) |
| Sprinty | obránce 141 ± 116, záložník 123 ± 76, útočník 274 ± 88, bez pozice 136 ± 102 m/90 | Miguel 2022, nad 25,2 km/h (SpD) přepočtené na 90 min | nízká |
| Starty | žádná | publikovaná čísla (10 Hz + akcelerometr, prahy 2–4 a > 4 m/s²) s hodinkami nesedí | – |
| Pravidelnost | žádná | chování, ne běh | – |

Pozice aplikace sdružují pozice studie podle počtu pozorování: obránce = 35 stoperů + 38 krajních obránců,
záložník = 44 středních + 28 krajních záložníků, útočník = 10 útočníků, bez pozice a brankář = sloupec
„tým“ (155 pozorování, bez brankářů). Sdružený průměr = vážený průměr; sdružený rozptyl = vážený
rozptyl uvnitř pozic + rozptyl průměrů. Na 90 minut: hodnota × 90 / (vzdálenost / m/min) dané pozice
(studie měřila celé zápasy, cca 98 min).

## Celkové hodnocení

- Prostý průměr z_shrunk hodnocených běžeckých čísel (rychlost, výdrž, rychlý běh, sprinty), převedený
  stejně: 72 + 12 · průměr. Žádné váhy podle pozice: pozici už řeší reference podle pozice.
- Potřebuje aspoň 3 hodnocená čísla a mezi nimi rychlost (nejblíž „kapacitě“, viz FITNESS.md §2.11).
- Pravidelnost se do celkového hodnocení nepočítá nikdy (zůstává na kartě jako hodnota za týden).
- Brankáři: čísla ano (proti všem hráčům v poli), celkové hodnocení ne (hodinky měří běh, ne zákroky).
  Editor jim píše „Brankáři se porovnávají se všemi amatérskými hráči v poli … protože karta měří běh“
  (`PlayerCardStrings.reference(for:)`); dřív dostali text pro hráče bez pozice „dokud si v Nastavení nevybereš
  pozici“, i když pozici vybranou mají.

**Malý vzorek:** bez 90 minut zápasů (od 30 minut) nejsou čísla na 90 minut vůbec. Karta je
„Předběžná“, dokud nemá aspoň 3 zápasy nebo dokud je pásmo 68 % kteréhokoli T-skóre (10 · σw/√n / σb)
širší než ±5 bodů. Smrštění navíc táhne čísla z málo zápasů k 72.

Poznámka pod kartou říká důvod (`PlayerRating.provisionalNote`). Do 6 zápasů stojí pásmo na výchozím σw, takže
neříká nic o hráčových zápasech: poznámka je „Předběžné do N zápasů“, kde N je nejmenší počet zápasů, po kterém
všechna pásma klesnou na ±5 (pásmo klesá s √n; aspoň 3, nejvýš 6). „Tvoje zápasy se zatím hodně liší“ zazní jen
tehdy, když je široké pásmo z hráčova vlastního rozptylu (od 6 zápasů). Příklad: útočník má u sprintů výchozí
σw = 30 % z 274 m proti σb = 88 m, pásmo po 3 zápasech 5,4, po 4 zápasech 4,6; karta je tedy „Předběžné do
4 zápasů“. Dřív mu po 3 stejných zápasech tvrdila, že se jeho zápasy hodně liší.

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

1. Gordon D, Ali A, Simpkin AJ, Foskett A. Absolute and relative sprint demands of high-level amateur soccer matches: what are we preparing for? J Aust Strength Cond 30(5). https://strengthandconditioning.org/jasc-30-5/3632-original-scientific-research-study-absolute-and-relative-sprint-demands-of-high-level-amateur-soccer-matches-what-are-we-preparing-for [abstrakt, ověřeno 29. 11. 2026: „average peak sprint speed achieved was 29.1 ± 2.1 km·h-1 (89.4 ± 5.8% of MSS)“, 12 zápasů]
2. Miguel M, Oliveira R, Brito JP, Loureiro N, García-Rubio J, Ibáñez SJ. 2022. External Match Load in Amateur Soccer: The Influence of Match Location and Championship Phase. Healthcare 10(4):594. https://doi.org/10.3390/healthcare10040594 [plný text, tabulka 1 čtena 29. 11. 2026: 20 hráčů jednoho portugalského regionálního týmu, 23 celých zápasů, 173 pozorování, PlayerTek 10 Hz]
3. Turner AN, et al. 2019. Total score of athleticism: holistic athlete profiling to enhance decision-making. Strength Cond J 41(6):91–101. https://doi.org/10.1519/SSC.0000000000000506
4. Efron B, Morris C. 1975. Data analysis using Stein's estimator and its generalizations. J Am Stat Assoc 70(350):311–319. https://doi.org/10.1080/01621459.1975.10479864
5. Gregson W, Drust B, Atkinson G, Di Salvo V. 2010. Match-to-match variability of high-speed activities in premier league soccer. Int J Sports Med 31(4):237–242.
6. Apple: VNGenerateForegroundInstanceMaskRequest. https://developer.apple.com/documentation/vision/vngenerateforegroundinstancemaskrequest
7. Apple: generateMaskedImage(ofInstances:from:croppedToInstancesExtent:). https://developer.apple.com/documentation/vision/vninstancemaskobservation/generatemaskedimage(ofinstances:from:croppedtoinstancesextent:)

## Co není ověřené

- Žádné validované celkové hodnocení z dat ze zápasů neexistuje: karta je transparentní shrnutí, ne
  skautská známka. Od 2. 12. 2026 to hráč čte i v editoru na konci popisu stupnice (`scaleNote`, FITNESS.md
  §2.11 „Keep the 'not a scouting grade' text“); dřív to stálo jen v kódu.
- Tým reference trénoval třikrát týdně se zápasem v neděli (Miguel 2022, metody: „a match (Sunday) and three training
  sessions“, ověřeno 1. 12. 2026). Karta to od 1. 12. 2026 píše v popisku (LEVEL_AND_OFFSEASON.md 1.4): hráč týmu,
  který trénuje jednou týdně, bude pod ním častěji, i když na svou soutěž stačí.
- Reference je jeden amatérský tým (Miguel) a abstrakt jedné studie (Gordon). Hodinky (1 Hz) rychlý běh
  a sprinty podhodnocují, takže reální hráči mohou mít tato čísla systematicky nižší. Až bude v komunitě
  aspoň 50 hráčů na pozici, nahradit reference rozložením hráčů s hodinkami (a verzovat je).
- Výchozí rozptyl jednoho hráče (σw) pro výdrž a rychlost je odvozený, ne změřený.
- Vyříznutí pozadí na reálném zařízení (v simulátoru model nemusí běžet).

## Otevřená rozhodnutí (revize karty 2. 12. 2026)

Specifikace k těmto případům nic neříká, kód je zatím nechává, jak jsou.

- **Pravidelnost na kartě minulé sezóny.** Karta sezóny 2025/26 (výběr sezóny na obrazovce Sezóna, obrázek ke
  sdílení) počítá pravidelnost z posledních 6 týdnů před dneškem, ne z té sezóny (`AppModel.playerCard(for:)`
  předává `now: Date()`). Možnosti: (a) posledních 6 týdnů před koncem té sezóny, (b) průměr tréninků a zápasů za
  týden celé sezóny, (c) u minulé sezóny pravidelnost neukazovat. **Doporučuji (a):** stejná definice, jen
  v sezóně, kterou karta ukazuje; cena je, že konec sezóny bývá pauza, takže číslo vyjde nízko. Zdroj: návrhové
  rozhodnutí, studie k tomu nejsou.
- **Zápas s GPS jen část času.** Zápas bez vzdálenosti se vynechá, ale zápas, kde hodinky chytily GPS pozdě nebo
  ho ztratily, se počítá celý: vzdálenost je jen z části zápasu, dělí se ale všemi odehranými minutami. Záložník
  s průměrnými čísly, který má jediný zápas a v něm GPS jen 45 z 90 minut, uvidí výdrž kolem 4,9 km na 90 minut
  a na kartě kolem 17 místo 72 (odvozeno: z = (4,9 − 9,77) / 0,90 = −5,4, smrštění po 1 zápase 0,16); mezi více
  zápasy se chyba rozředí, ale nezmizí. Totéž platí pro čísla na 90 minut a trendy. Možnosti: (a) ukládat ke každému záznamu podíl času s GPS (nová
  verze analýzy) a zápasy pod 75 % vynechat z karty, čísel na 90 minut a trendů; (b) dělit jen minutami s GPS;
  (c) nechat a jen upozornit. **Doporučuji (a):** 75 % je výchozí hodnota aplikace převzatá z FITNESS.md §2.7
  („hide the value if > 25 % excluded“ [Inferred]); (b) by nadhodnotil hráče, kterému GPS vypadlo v klidné části.
- **Importované zápasy.** Zápas z GPX, TCX nebo FIT z jiných hodinek se do karty, čísel na 90 minut a trendů počítá
  stejně jako záznam z našich hodinek. Jiné zařízení může zaznamenávat řidčeji než 1 Hz a stopa bez pauz zahrnuje
  i poločasovou přestávku, takže čísla nejsou srovnatelná (vzorkování mění rychlé úseky, FITNESS.md §0, Jennings
  2010, Rampinini 2015). Možnosti: (a) nechat, (b) importované zápasy z karty, čísel na 90 minut a trendů vynechat
  (v součtech sezóny zůstanou), (c) počítat je jen při hustotě bodů kolem 1 s. **Doporučuji (b)**, dokud
  neexistuje kontrola hustoty bodů; (c) je lepší, ale potřebuje nové pravidlo a data z cizích hodinek k ověření.
- **Začátek sezóny.** Od 1. 7. ukazuje karta novou sezónu, jakmile je v ní jakýkoli záznam. Do prvního zápasu od
  30 minut s GPS má jen pomlčky a pravidelnost (i na kartě v Trendech). Možnosti: (a) nechat (karta = jen tahle
  sezóna), (b) do 90 minut zápasů nové sezóny ukazovat kartu minulé sezóny s označením sezóny. **Doporučuji (b):**
  přípravné období trvá 4–8 týdnů a prázdná karta v něm nic neříká; sezóna je na kartě vidět, takže to neklame.
