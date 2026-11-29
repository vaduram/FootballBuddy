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

**Co dělá aplikace:** pípání (zvuk + haptika hodinek) na start, na každou 20m čáru a na konec 30 s; 3 s před startem dalšího stupně upozornění. Časy čar počítáme z geometrie: čára k je v čase k·20/v + ⌊(k−1)/2⌋·0,7 s. **Je to naše rekonstrukce, ne oficiální zvuková stopa**; pro srovnání s jinými hráči nebo trenérskými tabulkami je referencí oficiální audio. Poslední dokončený stupeň hráč potvrdí Digital Crown (aplikace předvyplní odhad podle času zastavení). Test je maximální, aplikace na to upozorní.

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
- Optický snímač TF při běhu je pro HRex přijatelný, pás by byl přesnější; test zatím pás nevyužívá (pás se páruje v záznamu zápasu).
- Ověřit časování pípání 30-15 IFT proti oficiální zvukové stopě.
