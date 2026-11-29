# Kondiční testy a srovnání s literaturou

Podklad pro story #123 (kondiční test v aplikaci) a #124 (srovnání s literaturou podle pozice). Navazuje na [SPORTS_SCIENCE.md](SPORTS_SCIENCE.md), oddíl 4; čísla zdrojů [R…] odpovídají tamnímu seznamu. U každého tvrzení je uvedeno, zda je ze zdroje, nebo odvozené.

## 1. Submaximální běh (HRex)

| | |
|---|---|
| Protokol | 3 × 3 min při 10, 11 a 12 km/h, mezi úseky 1 min stání; potom 1 min stání na zotavení TF |
| Zdroj protokolu | Shushan a kol. 2022, přehled 87 studií z týmových sportů, uvádí přesně tento protokol jako příklad [R28]. *Jistota: vysoká.* |
| Co se měří | Průměrná TF v poslední minutě každého úseku (HRex); Buchheit doporučuje posledních 30–60 s po aspoň 3–4 min zátěže [R9]. HRR60 = pokles TF za 60 s po posledním úseku. |
| Spolehlivost | HRex CV 1,0–3,5 %, HRR 2,8–13,8 % [R28]. *Jistota: vysoká pro HRex jako ukazatel chronické aerobní kondice.* |
| Rušivé vlivy | Teplota, spánek, strava, denní doba, stres [R28]; HRR navíc věk a předchozí zátěž [R27]. |

**Co dělá aplikace (odvozeno, nevalidováno):**

- Hodinky vedou tempo z GPS: rychlost za posledních 10 s, pásmo ±0,5 km/h, první 15 s úseku bez upozornění (rozběh), mimo tempo ťuknutí „rychleji/pomaleji“ znovu každých 8 s.
- Úsek se do výsledku počítá, jen když průměrná rychlost GPS v měřené minutě byla do ±0,7 km/h od cíle a jsou aspoň 3 vzorky TF. Šířka pásma je náš odhad pro 1Hz GPS na hodinkách.
- Trend: porovnává TF při nejvyšší rychlosti, kterou oba testy uběhly v tempu. Za změnu považuje až rozdíl nad 3,5 % (horní mez CV z [R28]) a zároveň aspoň 3 tepy/min. Pokud se liší teplota o 8 °C a víc nebo denní doba o 4 h a víc, upozorní na to. Prahy 8 °C a 4 h jsou naše volba, ne hodnota ze studie.
- Teplotu hráč zadá v telefonu (hodinky ji neznají; WeatherKit by vyžadoval placený Apple Developer Program).

## 2. 30-15 Intermittent Fitness Test (VIFT)

| | |
|---|---|
| Protokol | 30 s člunkového běhu na 40 m (čáry 0, 20, 40 m, tolerance 3 m) a 15 s chůze; start 8 km/h, každý 45s stupeň +0,5 km/h. Konec: dobrovolně, nebo když hráč třikrát po sobě nedoběhne do 3m zóny. Na každou obrátku se počítá 0,7 s. |
| Výsledek | VIFT = rychlost posledního dokončeného stupně; slouží k nastavení rychlostí intervalového tréninku [R52]. S Yo-Yo IR1 koreluje r = 0,75, citlivost na trénink podobná [R53]. |
| Zdroj protokolu | Popis podle footballscience.net (sekundární zdroj, odkazuje na Buchheit 2008 [R52]); originální PDF protokolu se nepodařilo strojově přečíst. *Jistota: střední.* |
| Spolehlivost | footballscience.net uvádí ICC 0,96, ale nepřiřazuje ji jednoznačně ke konkrétní studii. *Jistota: nízká, neověřeno v originále.* |

**Co dělá aplikace:** pípání (zvuk + haptika hodinek) na start, na každou 20m čáru a na konec 30 s; 3 s před startem dalšího stupně upozornění. Časy čar počítáme z geometrie: čára k je v čase k·20/v + ⌊(k−1)/2⌋·0,7 s. **Je to naše rekonstrukce, ne oficiální zvuková stopa**; pro srovnání s jinými hráči nebo trenérskými tabulkami je referencí oficiální audio. Test je maximální, aplikace na to upozorní.

### 2.1 Trať, automatický konec a co zůstává ručně (story „chytřejší 30-15 IFT“)

Hráč se ptal, jestli jde test udělat celý z GPS: kužely rozmístit podle GPS a stupně vyhodnocovat automaticky.

| Otázka | Odpověď | Zdroj / jistota |
|---|---|---|
| Konec testu podle protokolu | Dobrovolné vyčerpání, **nebo** tři nestihnuté 3m zóny po sobě v okamžiku pípnutí. | Buchheit, *The 30-15 Intermittent Fitness Test: two decades of learnings*, SPSR #148 (2021), https://martin-buchheit.net/wp-content/uploads/2021/11/SPSR148_Buchheit.pdf; oficiální protokol https://www.30-15ift.com/pdf/protocolENG.pdf. *Vysoká.* |
| Vyměřit 40 m GPS hodinek | **Ne.** Sportovní hodinky měly jen 44–81 % vzdáleností do ±5 % (JMIR mHealth 2020, https://mhealth.jmir.org/2020/6/e17118/); 40 m ± 5 % = ± 2 m, poloha jednoho bodu se navíc plete o jednotky metrů. Rychlost stupně se počítá z délky trati, takže chyba trati = chyba VIFT. | *Vysoká* pro závěr; konkrétní chyba Apple Watch na krátké vzdálenosti neměřena. |
| Hlídat 3m zóny z GPS | **Ne.** GPS člunkový běh podhodnocuje: 5Hz jednotka −3,2 % vzdálenosti při člunku (PLOS ONE 2014, https://journals.plos.org/plosone/article?id=10.1371%2Fjournal.pone.0093693), 10Hz jednotka 3–9 % chyby rychlosti na 5–20m člunku (https://pubmed.ncbi.nlm.nih.gov/28031753/). Hodinky mají ~1 Hz a chybu polohy srovnatelnou se zónou samotnou. Studii Apple Watch na člunkovém běhu jsem nenašel. | *Střední* (odvozeno z jiných přístrojů). |
| Co jde automaticky | Poznat, že hráč **přestal běžet**. | Naše volba prahů, viz níže; *nevalidováno na reálném testu.* |

**Trať:** dlouhá čára pokutového území měří 7,32 + 2 × 16,5 = **40,32 m** (IFAB, Pravidla fotbalu, pravidlo 1: čáry 16,5 m od vnitřní strany tyčí, branka 7,32 m, https://downloads.theifab.com/downloads/laws-of-the-game-2025-26-double-pages?l=en; součet je náš výpočet). O 0,8 % víc než 40 m, VIFT se tím prakticky nemění. Prostřední kužel na úrovni penaltové značky (střed čáry). Bez hřiště plné velikosti: odměřit pásmem. Hodinky i telefon to ukazují s nákresem tří čar a 3m zón.

**Kontrola kuželů GPS (volitelná, jen varuje):** hráč stojí pár sekund u prvního kuželu a ťukne, dojde ke vzdálenému, chvíli počká a ťukne. Bere se medián fixů z posledních 5 s před ťuknutím (jen fixy s přesností ≤ 25 m). Nejistota = √(a² + b²) z hlášených přesností obou bodů. Verdikt: nejistota > 12 m → „GPS je tu příliš nepřesná“; < 30 m → „o dost kratší“; > 50 m → „o dost delší“; jinak „vypadá to dobře, rozhoduje čára nebo pásmo“. Trať GPS nikdy neurčuje. Prahy jsou naše volba (`IFTCourse`).

**Automatický konec (`IFTAutoEnd`):**

- Každou sekundu běžné fáze vzorek: kadence kroků ze zápěstí (`CMPedometer.currentCadence`, kroky/s), když je čerstvá (≤ 5 s), jinak rychlost z GPS za posledních 4 s.
- „Běží“ = kadence ≥ 2,3 kroku/s, bez kadence rychlost GPS ≥ 50 % rychlosti stupně. Běh při 8 km/h je zhruba 2,5–2,8 kroku/s, svižná chůze kolem 2,2 a níž (*odvozeno z běžných hodnot kadence, neověřeno na hodinkách*). Polovina rychlosti je velkorysá, protože GPS kolem každé obrátky ukazuje méně.
- Prvních 5 s každého běhu se nehodnotí (rozběh po chůzi), 15s chůze se nehodnotí vůbec.
- Konec, když hráč v aktuální běžné fázi neběží aspoň 8 s (obrátka trvá asi 1 s) a poslední vzorek není starší než 4 s; výpadek dat test nikdy neukončí.
- Okamžik zastavení = první „neběží“ po posledním „běží“, i když začal už v předchozím běhu (zastavení těsně před koncem stupně se potvrdí až v dalším běhu, ale počítá se k tomu prvnímu).
- Poslední dokončený stupeň: zastavil-li se hráč až po poslední čáře stupně (s tolerancí 3m zóny), stupeň se počítá; jinak ten předchozí. Hodinky se jedním ťuknutím zeptají „Test skončil na stupni N (v km/h)?“ s volbou Uložit / Změnit (kolečko Digital Crown). Bez odpovědi se po 5 min uloží předvyplněný stupeň.
- **Ručně zůstává:** tři nestihnuté 3m zóny po sobě (rozhodne hráč nebo spoluhráč) a tlačítko Ukončit test.

**Hrudní pás:** je-li připojený zapamatovaný pás (stejné spojení, jaké používá zápas; hodinky se ho při startu testu pokusí připojit), tep se bere z pásu a optický snímač se ignoruje, dokud pás dodává (do 3 s). Zdroj se uloží k testu (`heartRateSource`: pás, když z něj přišla většina vzorků). Trend v telefonu upozorní, když porovnávané testy měřil každý jiný snímač; starší testy bez uloženého zdroje se berou jako snímač hodinek, protože jiný tehdy nebyl.

**Double Tap (dvojité klepnutí ukazováčkem a palcem):** na potvrzovacích obrazovkách (konec testu, zadání stupně, otázka na poločas/konec zápasu, náročnost, obrazovka „Uloženo“) je hlavní tlačítko označené jako primární akce (`handGestureShortcut(.primaryAction)`, watchOS 11 a novější, jedna primární akce na scénu, tlačítko musí být na obrazovce): https://developer.apple.com/documentation/watchos-apps/enabling-double-tap/. Funguje na Apple Watch Series 9 a Ultra 2 a novějších (tamtéž). Nefunguje v režimu nízké spotřeby, se Sleep Focus, při spuštěné ruce / neaktivním displeji, se zamčenými hodinkami a se zapnutými funkcemi zpřístupnění ovládanými gesty ruky (AssistiveTouch aj.): https://support.apple.com/en-us/108413 a https://support.apple.com/en-am/guide/watch/apdabb7b275c/watchos. Proto jen na obrazovkách, na které se hráč dívá, nikdy jako vstup během běhu. Simulátor gesto nevyvolá, v CI ho nejde ověřit.

## 3. Srovnání s literaturou podle pozice

Zdroj: Miguel M, Oliveira R, Brito JP, Loureiro N, García-Rubio J, Ibáñez SJ. *External Match Load in Amateur Soccer: The Influence of Match Location and Championship Phase.* Healthcare 2022;10(4):594. https://doi.org/10.3390/healthcare10040594 (plný text PMC9030506).
Vzorek: 20 hráčů jednoho týmu portugalské regionální soutěže, 23 zápasů, 173 pozorování, GPS 10 Hz (PlayerTek); brankáři vyloučeni. Autoři sami uvádějí jako hlavní omezení jediný tým.

Tabulka 1 (celé zápasy, průměr ± SD):

| Pozice | Vzdálenost (m) | m/min |
|---|---|---|
| Střední obránce | 9443 ± 547 | 96,5 ± 5,2 |
| Krajní obránce | 10129 ± 704 | 103,8 ± 7,2 |
| Střední záložník | 11020 ± 720 | 112,7 ± 7,5 |
| Krajní záložník | 10003 ± 1004 | 101,9 ± 9,8 |
| Útočník | 10906 ± 844 | 110,9 ± 9,3 |

V aplikaci (sjednocení průměr ± 1 SD pro pozice z nastavení):

| Pozice v aplikaci | Vzdálenost (km) | m/min |
|---|---|---|
| Obránce (SO + KO) | 8,9–10,8 | 91–111 |
| Záložník (SZ + KZ) | 9,0–11,7 | 92–120 |
| Útočník | 10,1–11,8 | 102–120 |
| Brankář / neznámá pozice | nic se nezobrazí | nic se nezobrazí |

- Zobrazuje se jen m/min (zápas od 30 min, sezóna z průměru zápasů) jako věta „pro představu, ne hodnocení“ s citací; žádné pořadí ani skóre.
- **Vysokorychlostní běh a sprinty se záměrně nezobrazují:** studie měřila 10Hz vestou, hodinky 1Hz GPS, která krátké rychlé úseky podhodnocuje, takže by srovnání bylo zavádějící (odvozeno ze známé závislosti přesnosti GPS na vzorkovací frekvenci; přesná velikost chyby pro Apple Watch neověřena).
- Jiné úrovně soutěže (profesionálové, mládež, ženy) zatím chybí: datová struktura je na ně připravená, ale vhodnou otevřeně dostupnou studii jsem nedohledal. Normy VIFT a Yo-Yo pro amatéry také ne, proto se k výsledkům testů srovnání neukazuje.

## 4. Otevřené otázky

- Jak přesně amatér udrží 10–12 km/h podle 1Hz GPS bez vyznačené dráhy (neověřeno na reálném běhu).
- Pás test využívá, pokud je připojený zapamatovaný pás (oddíl 2.1); páruje se pořád v záznamu zápasu.
- Ověřit prahy automatického konce 30-15 IFT (kadence 2,3 kroku/s, 8 s) na reálném testu a jak rychle `CMPedometer` během běhu posílá kadenci.
- Ověřit časování pípání 30-15 IFT proti oficiální zvukové stopě.
