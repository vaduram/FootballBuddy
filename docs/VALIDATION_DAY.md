# Ověřovací den

Jedna terénní nahrávka, která rozhodne několik otevřených otázek: drift při stání, kterou rychlost věřit (z poloh, nebo od přijímače), práh sprintu, minuty nad 90 % maxima tepu a „nejintenzivnějších 5 minut“. Nikdo neověřil Apple Watch ve fotbale, takže bez tohoto dne zůstávají všechna čísla z GPS a tepu neověřená (rešerše 12/2026, kap. 5.2 a 6.4; poznámky 01, 02, 07, 15, 16, 17, 25, 27, 31).

Je to měření, ne funkce. Aplikace nic neměří navíc a žádná metrika se nemění. Nástroj `tools/ValidationReport` jen přečte zálohu a vypíše čísla. **Rozhodnutí a prahy zůstávají na Martinovi:** kde poznámky práh nedávají, říká to tabulka na konci a nic se nedomýšlí.

Čas: asi 45 minut na hřišti. Rohy hřiště (blok B) se opakují ve 3 různých dnech (poznámka 25).

## 1. Co vzít

- Hodinky s aplikací, nabité. Před startem zapsat procento baterie.
- Druhé hodinky, ideálně jiné generace (jedny na každé ruce, v půlce prohodit; poznámka 01, K2). Dají srovnání přijímačů a tepu.
- Hrudní pás, pokud je k dispozici (blok G a protokol 2 níže).
- Druhý telefon s ověřenou aplikací na sprint. Poznámka 07 jmenuje My Jump Lab a MySprint; u MySprint poznámka 01 říká, že výsledek studie (Stockdale a kol. 2025) si autor nezapsal, takže jeho přesnost vůči radaru zatím nezná nikdo z nás. Použít jako druhý údaj, ne jako pravdu.
- Měřicí pásmo (50 m) a 4 značky (čepice, kužely), stopky. Ideálně pomocník, který drží stopky a telefon.
- Papír a tužka, nebo poznámky v telefonu. Tabulka k vyplnění je v kapitole 3.
- Pro srovnání rohů: ortofoto ČÚZK hřiště v telefonu nebo vytištěné (poznámka 25).

Jak nosit hodinky: pevně, těsně u zápěstí, ne výš na předloktí, vždy stejná ruka (poznámka 01, rada k nošení; důkaz nízký až střední). Obě sady hodinek spustit ve stejnou chvíli a zapsat čas startu na vteřinu z hodin telefonu.

Místo: otevřené hřiště, mimo stromy a budovy (poznámka 01: hráči u tribuny měli horší signál). Zapsat teplotu, vlhkost, povrch a počasí (štítek podmínek jednotky, rešerše kap. 5.2).

## 2. Sled bloků

Jeden záznam v aplikaci, bez pauzy mezi bloky (pauza rozdělí trasu a hodnoty). Čas začátku a konce každého bloku se zapisuje **hodinami telefonu na vteřinu**; nástroj je pak převede na sekundy od startu. Délky a časy v bloku A, C, D jsou z poznámky 01, K2; blok B, E, F, G a H a vše označené „návrh“ je návrh tohoto dokumentu, ne zdroj.

| Min | Blok | Co dělat | Co zapsat rukou |
|---|---|---|---|
| 0 | Start | Spustit záznam na všech hodinkách (druhé, pás). Stát v klidu na středu hřiště. | čas startu, baterie %, model hodinek, počasí, povrch |
| 0–3 | A Stání | 3 min stát na místě (v poznámce jako „brankář“), ruce volně, bez chůze. | čas začátku a konce |
| 3–15 | B Rohy | Obejít 4 rohy hřiště, na každém 30 s stát (návrh). | čas u každého rohu, jaký roh (A–D), jak přesně jsi stál |
| 15–23 | C Kola po čarách | 2 kola chůze a klusu po čarách hřiště. | čas začátku a konce každého kola, **délka kola změřená pásmem nebo z ortofota** |
| 23–35 | D Letmé 40 m | 3× letmý úsek 40 m. Úsek změřit pásmem a označit. Rozběh před značkou a dochod za ní si zvolit tak, aby běh byl na značce už plynulý (poznámky délku rozběhu nedávají). Mezi pokusy plný odpočinek (návrh). Pokusy střídavě tam a zpět (návrh, vyruší sklon a vítr). | čas každého pokusu na vteřinu, **ruční čas stopkami (druhá osoba)**, čas z druhého telefonu, směr |
| 35–45 | E Volná hra | Volná hra nebo střídavý běh, aby se objevila všechna pásma rychlosti (poznámka 01 uvádí 5 min, návrh je 10). | čas začátku a konce, co jsi dělal |
| po konci | F Konec | Ukončit záznam. Zapsat baterii %. Odpovědět na otázku o námaze (sRPE 1–10) v aplikaci. | čas konce, baterie %, sRPE |
| po konci | G Hrudní pás | Viz protokol 2. Jednorázově: zda pás přes nastavení hodinek dává vzorky po 1 s (poznámka 27, otázka 1). | co jsi udělal a co aplikace ukázala |
| po konci | H Všímavost | 1 min relace Všímavost na hodinkách, zapsat datum a čas (poznámka 04, otázka 5). | čas |

Souběžně (poznámka 15, otázka 7): na druhých hodinkách může běžet záznam Apple Cvičení (Fotbal). **Nevím**, zda watchOS dovolí dva souběžné záznamy na jedněch hodinkách; nezkoušet, dokud se to neověří. Po konci opsat z aplikace Fitness vzdálenost, průměrný a nejvyšší tep.

### Co který blok rozhoduje

**A Stání. Otázka:** kolik vzdálenosti aplikace „nachodí“ při stání (drift, rozhodnutí Z4)? **Číslo:** metry „ušlé“ podle aplikace za blok a odchylka od průměrné polohy. Nástroj vypíše i zbytek po pravidlech, která poznámka 01 navrhuje vyzkoušet: vynechat úseky s rychlostí přijímače pod 0,5 m/s, a vynechat úseky kratší než jejich přesnost. Třetí pravidlo z poznámky, příznak `stationary` (watchOS 11+), se neukládá a vyzkoušet ho nejde. **Práh v poznámkách není** (poznámka 01: „velikost driftu u hodinek nikdo nezměřil“). Jediný údaj z literatury: okruh „šumu“ 3,5–3,9 m při stání u jiných jednotek (Hoppe a kol. 2018, poznámka 01 [17]).

**B Rohy. Otázka:** jak přesný a opakovatelný je roh hřiště z hodinek (editor hřiště, zóny)? **Číslo:** průměrná poloha každého rohu (nástroj ji vypíše jako šířku a délku); vložit do mapy a změřit vzdálenost od rohu na ortofotu ČÚZK. Opakovat ve 3 dnech a porovnat rohy mezi dny (poznámka 25, otázka 8). **Práh není.**

**C Kola. Otázka:** jak velká je chyba vzdálenosti na známé trati? **Číslo:** rozdíl naměřené a ručně změřené délky v procentech. **Práh není.** Pro kontext poznámka 01 uvádí chybu vzdálenosti 0,8–11 % podle trati a pro Apple Watch Series 4 na dráze +92 m na 2 104 m (Gilgen-Ammann a kol. 2020); nejde o tolerance.

**D Letmé 40 m. Otázky:** (1) kterou rychlost věřit, (2) kde leží práh sprintu. **Čísla:** nejvyšší rychlost z poloh (dva úseky za sebou, tak jak ji počítá aplikace), nejvyšší rychlost od přijímače, ruční průměr 40 m / čas a jejich rozdíl; nástroj vypíše i 0,80 × nejvyšší rychlost k porovnání s pevným prahem 25,2 km/h. Nejvyšší rychlost nemá být rovná průměru přes 40 m, ale má ležet nad ním; poznámky toleranci nedávají. Ruční stopky mají vlastní chybu, poznámky ji nedávají. **Prahy nejsou:** poznámka 27 říká, že důkaz pro amatéry chybí u absolutního prahu (25,2 km/h) i u relativního (0,80 × MSS, MSS = druhá nejlepší hodnota za 12 měsíců); Silva a kol. 2024 doporučují 80 %, ale mají profesionály. Okamžitá rychlost z hodinek na 1 Hz má chybu kolem 0,5 m/s (≈ 1,7 km/h) i při dobrém signálu (jediná studie, běžky, poznámka 01 [71]); nejvyšší rychlost za 2 s je stabilnější (CV 2,3–5,8 %).

**E Volná hra. Otázky:** (1) srovnání obou rychlostí po pásmech, (2) pokrytí tepu, (3) minuty nad 90 %. **Čísla:** průměrný rozdíl „přijímač minus poloha“ v každém pásmu, pokrytí tepu a odstup vzorků, minuty nad 85 a 90 % maxima (nástroj potřebuje `--max-hr`). **Práh pro výběr rychlosti není:** poznámka 01 navrhuje „`speed`, pokud `speedAccuracy` ≤ X, jinak poloha“ a X nedává. U tepu aplikace dnes počítá zóny jen při pokrytí aspoň 70 % a brána kvality chce mezery pod 20 % aktivního času (poznámka 02, popis kódu); poznámka k nim říká, že důkaz pro konkrétní čísla není. Optická tep ve fotbale může mít výpadky desítek sekund (poznámka 02).

**„Nejintenzivnějších 5 minut.“** Jedna nahrávka na to nestačí. Nástroj ho spočítá z každého bloku nebo záznamu dlouhého aspoň 5 minut (z poloh a z rychlosti přijímače) a uvede, jak velká část okna byla sledována. Aby se dalo říct, zda je metrika stabilní, potřebuješ několik zápasů nebo tréninků; spustit nástroj bez bloků na každém. U profesionálů je spolehlivá (CV 6,8–7,3 %), pro 1Hz hodinky je neověřená (rešerše kap. 6.4, řádek 3). **Práh není.**

**Kvalita GPS (všude).** Medián přesnosti, podíl fixů do 10 m, mezery nad 10 s. Poznámka 01 navrhuje ukazatel „podíl času s přesností ≤ 10 m“; kdy GPS označit jako slabé, nedává (práh „z vlastních dat“).

**F–H. Baterie, námaha, Všímavost.**
- Baterie: zapsat % na začátku a na konci a délku záznamu. Poznámka 17: žádné měření baterie pro tep + GPS proti tep + GPS + pohyb (100 nebo 800 Hz) neexistuje. Plánované A/B měření (4 konfigurace × 3 opakování) je zvláštní úkol; tento den zapíše jen jednu konfiguraci. Práh není.
- sRPE: po záznamu ho aplikace zapíše do Zdraví jako `workoutEffortScore`, když zápis povolíš (`iOSApp/HealthWriter.swift`). Ověřit na iPhonu, že se hodnota u cvičení ukáže. Zda ji Apple započítá do Training Load a Readiness, je neověřené (poznámka 16) a Readiness mají jen Series 12 a Ultra 4.
- Všímavost: tento den jen zajistí, že relace proběhla. Zda série úderů (`HKHeartbeatSeriesSample`) vznikne a jde ji přečíst, musí ověřit kód; poznámka 04 říká, že Apple nepíše, kdy ji hodinky zapisují.

## 3. Tabulka k vyplnění

```text
Datum, místo, povrch, teplota, vlhkost:
Hodinky A (model, ruka), hodinky B (model, ruka), pás:
Čas startu (vteřiny):                         Baterie start / konec:

kind   label        start      end        known_m   hand_s    poznámka
stand  Stani        __:__:__   __:__:__
corner Roh A        __:__:__   __:__:__
corner Roh B        __:__:__   __:__:__
corner Roh C        __:__:__   __:__:__
corner Roh D        __:__:__   __:__:__
lap    Kolo 1       __:__:__   __:__:__   ____
lap    Kolo 2       __:__:__   __:__:__   ____
fly    Letmy 1      __:__:__   __:__:__   40        ____       směr, čas z videa ____
fly    Letmy 2      __:__:__   __:__:__   40        ____
fly    Letmy 3      __:__:__   __:__:__   40        ____
free   Hra          __:__:__   __:__:__
```

Tvar odpovídá souboru pro nástroj (kapitola 5), jen s čárkami místo mezer. Pro letmé úseky zapiš začátek a konec pokusu s rezervou pár sekund; nástroj bere jen fixy uvnitř okna.

## 4. Protokol 2: kontrolní nahrávky s hrudním pásem (3–5 tréninků)

Rešerše kap. 6.4, řádek 2; poznámky 02 (otázky 7 a 9) a 27 (otázky 1 a 2). **Otázka:** jak špatná je optika u tebe, a má se pás doporučovat všem? Bez vlastního srovnání na to odpověď není (žádná validace Apple Watch ve fotbale ani TRIMP z optiky).

1. **Nejdřív krátký test na zařízení (poznámky 27 a 02):** spárovat pás v nastavení hodinek, spustit trénink v aplikaci a podívat se, zda vzorky tepu chodí po 1 s. Pak totéž s pásem připojeným přímo v aplikaci a ověřit, **zda se optický tep stále zapisuje** (poznámka 02, otázka 7). Nástroj uvádí „typický odstup vzorků“: kolem 1 s znamená pás, kolem 5 s znamená optiku. Pokud už systémový pás stačí, odpadá vlastní BLE kód (poznámka 27).
2. **3–5 tréninků nebo zápasů se dvěma zdroji najednou:** hodinky A bez pásu (optika), hodinky B s pásem. Obojí v aplikaci, spuštěné společně, čas startu zapsat. Pokud máš jediné hodinky, na otázku „jak špatná je optika“ to **nestačí**: potřebuješ druhé hodinky (půjčit) nebo jiný zdroj tepu ve stejnou dobu.
3. **Po každém tréninku:** zapsat sRPE a, pokud je znáš, maximum tepu z pásu. Spustit nástroj na záznamu A se záznamem B přes `--compare` (kapitola 5).
4. **Z čísel:** pokrytí tepu a nejdelší mezera u optiky, průměrný rozdíl a průměr absolutního rozdílu, podíl vzorků do 5 tepů od pásu, minuty nad 85 a 90 % maxima ze zdroje A a B. Poznámka 27 odhaduje (její odhad, střední jistota), že zveřejněné hodnoty budou mít přesnost 85–90 % do 5 tepů; 5 tepů je v nástroji jen měřítko, ne hranice „prošlo“. **Práh pro doporučení pásu není**; poznámka 02 (otázka 1) navrhuje doporučit pás jen hráčům, kteří používají zóny, intervaly nebo test; rozhodnutí je tvoje.

## 5. Dostat nahrávku z telefonu a spustit nástroj

1. V iPhonu: Nastavení → Backup → „Back up all data“ a v nabídce sdílení uložit soubor `.footballbuddy` do Souborů nebo do vlastního iCloud Drive (docs/ICLOUD.md). Záloha obsahuje všechna data aplikace (tréninky, dotazníky, deník bolesti, pokud jsi ho povolil). **Neposílat nikam, kde to nepotřebuješ.** Nástroj nic neposílá po síti; soubor zůstává v tvém počítači. Po rozboru ho smaž (návrh).
2. Do Windows ho dostat vlastní cestou (iCloud Drive pro Windows, nebo kabelem). Zkopírovat do složky na D:.
3. Potřebuješ Windows s toolchainem Swift 6.4.2 (stejné prostředí jako `swift test` v AppCore) a tento repozitář. Nic z toho nemění aplikaci ani CI: nástroj je samostatný balíček `tools/ValidationReport`, který používá `Packages/AppCore` podle cesty.
4. Vypsat sezení v záloze (číslo, datum, id, počet fixů a tepů, model hodinek):

```text
swift run --package-path tools/ValidationReport validation-report D:/cesta/zaloha.footballbuddy --list
```

5. Uložit tabulku z kapitoly 3 jako `blocks.csv` (první řádek `kind,label,start,end,known_m,hand_s`, čárky mezi poli; sloupce `known_m` a `hand_s` lze nechat prázdné). Čas je buď `@HH:MM:SS` (hodiny telefonu v časovém pásmu z `--tz`), nebo `m:ss` od startu záznamu, nebo sekundy. Druhy bloků: `stand`, `corner`, `lap`, `fly`, `free`, `other`.
6. Spustit rozbor (číslo sezení z `--list`; bez `--session` se vezme nejnovější):

```text
swift run --package-path tools/ValidationReport validation-report D:/cesta/zaloha.footballbuddy --session 5 --blocks D:/cesta/blocks.csv --max-hr 190 --tz Europe/Prague --out D:/cesta/vystup
```

   Volitelně `--compare druha_zaloha.footballbuddy --compare-session 2` pro srovnání tepu s druhým záznamem (druhé hodinky, pás). `--max-hr` je tvoje maximum tepu (bez něj nástroj nepočítá minuty nad 85 a 90 %).
7. Ve složce výstupu: `report.txt` (číselný report, česky), `locations.csv` (jeden řádek na fix: čas, poloha, přesnost, rychlost z poloh, rychlost přijímače, její přesnost, směr a jeho přesnost) a `heartrate.csv` (jeden řádek na vzorek). CSV: čárka jako oddělovač, tečka jako desetinná; v českém Excelu otevřít přes Data → Z textu/CSV.

Co nástroj **neumí**: nečte export „Full recording for analysis“ (ten rychlost přijímače záměrně neobsahuje, nic podobného neopouští zařízení), neměří baterii, neporovná s Apple Cvičením, nečte série úderů a roh hřiště sám neporovná s ortofotem. To všechno zůstává ruční práce podle kapitoly 2.

Report čísla jen vypíše. Nic v něm není vyhodnocení a nic se podle něj nemění samo; kde rozhodneš, napiš to do `docs/ROZHODNUTI.md` jako dosud.

## 6. Kde poznámky práh nedávají

| Otázka | Co rozhoduje | Práh v poznámkách |
|---|---|---|
| Drift ve stoje: nulovat mikroúseky? | A: metry při stání a zbytek po pravidlech | žádný |
| Kolik driftu je ještě v pořádku | A, C | žádný (drift u hodinek nikdo neměřil) |
| Kterou rychlost věřit | D, E: rozdíl po pásmech, nejvyšší rychlost proti ručnímu času | žádný; chybí X u „`speed`, pokud `speedAccuracy` ≤ X“ |
| Práh přesnosti pro skrytí HSR a sprintů | kvalita GPS ve všech blocích | žádný („práh z vlastních dat“) |
| Práh sprintu (pevný 25,2 km/h, nebo 0,80 × MSS) | D: nejvyšší rychlost | žádný pro amatéry |
| Minuty nad 90 % maxima z optiky | E a protokol 2 | žádný; „jak špatná je optika u tebe“ ukáže jen srovnání s pásem |
| „Nejintenzivnějších 5 minut“ | záznamy aspoň 5 min, víc zápasů | žádný pro 1Hz hodinky |
| Doporučovat pás všem | protokol 2 | žádný |
| Rohy hřiště: jaká odchylka stačí | B | žádný |
| Délka kola: jaká chyba stačí | C | žádný |
| Apple Cvičení souběžně | F: ručně opsané hodnoty | žádný; srovnání nikde nezveřejněno |
| Baterie | F | žádný, pro tuto konfiguraci měření neexistuje |
