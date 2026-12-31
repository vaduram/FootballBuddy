# Kontrolní seznam pro první test na zařízení

Až bude mít Martin Mac (asi 17.–18. 12. 2026). Položky jsou seskupené podle sezení. V každé skupině jsou nahoře riziková místa (⚠): ztráta dat, špatně uložená data, pády. U položky je v závorce zdroj (číslo PR nebo ID rozhodnutí).

Protokol terénního ověřovacího dne (drift, rychlost, tep, kontrolní nahrávky s pásem) je v `docs/VALIDATION_DAY.md`.

## Co je potřeba

- Apple Watch Series 4 nebo novější s watchOS 10+. Ovládací prvky (Control Center) potřebují watchOS 26.
- iPhone s iOS 17+. Ovládací prvky potřebují iOS 18.
- Hrudní pás pro ranní HRV, pokud je k dispozici.
- Vlastní hodinky Series 3 aplikaci spustit nemůžou (watchOS 10 je minimum).
- Bezplatný Apple účet stačí jen pro vlastní zařízení (build platí 7 dní). Skupina 8 potřebuje placený účet (#84).

## 1. První instalace a oprávnění

- [ ] ⚠ Nová instalace: na listu Zdraví (Health) není HRV ani tep iPhonu. Čtou se spánek, fáze spánku a klidový tep (#525, WP2).
- [ ] ⚠ Podpis s bezplatným účtem: projde App Group (sdílení dat s widgety a hodinkami)? (WP10, docs/WIDGETS.md)
- [ ] Spárování hodinek a instalace aplikace na hodinky: iPhone pošle kontext hned, hodinky nečekají na další změnu (docs/AUTOMATION.md).
- [ ] Souhlas „Počasí a hledání hřiště“ v úvodním průvodci; po „Nepovolit“ se fronta vyprázdní (S1).
- [ ] Oznámení: povolit; tlačítko v aplikaci otevře nastavení oznámení v iOS (WP10, U2).
- [ ] Souhlas k deníku bolesti: „Souhlasím“ / „Teď ne“; v Nastavení je vidět „zapnuto od“; po „Teď ne“ se aplikace znovu zeptá po 2 dnech (WP7, S6).
- [ ] Souhlas komunity (CloudKit je zatím vypnutý): texty souhlasu se ve všech 6 jazycích vejdou a čtou dobře (#527).

## 2. iPhone doma

- [ ] ⚠ Záloha: obnovení na plném disku ukáže hlášku a nic nesmaže (#518).
- [ ] ⚠ Obnovení zálohy s asi 300 tréninky: jak dlouho trvá a zda aplikace zůstane použitelná (#526).
- [ ] ⚠ Záloha nad limitem pro rozbalení na iPhonu: odmítne se se srozumitelnou hláškou (#526).
- [ ] ⚠ Po aktualizaci na novou verzi se načte starý deník aktivit a nastavení (#529).
- [ ] ⚠ Import skutečných FIT souborů z Garminu a Corosu: trasa, tep a pauzy sedí. Kontrola CRC může odmítnout zařízení, které píše špatné CRC (#526; ROADMAP).
- [ ] ⚠ Import GPX/TCX z Garminu a Stravy: mezera 120 s mezi body neznehodnotí záznam (chytré nahrávání je riziko) (WP8, Z15).
- [ ] Importy z doby před WP8 nemají `importedFrom`; zkontrolovat, že se zobrazí (WP8).
- [ ] Karta hráče po importu skutečného zápasu: podíl GPS (gpsShare) je ≥ 0,9 (WP8).
- [ ] Karta hráče: Detaily a Trendy při velkém písmu (WP8, O10 jako záložní řešení).
- [ ] Zápasy: ICS ze skutečného klubového kalendáře se stáhne (stream, strop 10 MB) a kalendář iPhonu se načte (#519; ROADMAP).
- [ ] Kalendář z Outlooku/Exchange s názvy časových pásem Windows se přečte správně (#519).
- [ ] Skutečné názvy týmů z klubového kalendáře; po novém načtení kalendáře zůstane vybraný tým (WP10, L22).
- [ ] Přepočet „Recalculating sessions…“ se nespustí při posunu připomínky dotazníku ani data zápasu; spustí se při změně max. tepu nebo zón (#525).
- [ ] Vlastní max. tep 250 se odmítne; 205 se uloží hned po napsání (#525).
- [ ] Hodnocení námahy zadané na iPhonu víc než 48 h po tréninku má značku „Doplněno později“ a týdenní zátěž řekne, kolik takových hodnocení má; hodnocení z hodinek značku nemá (B4).
- [ ] Týdenní přehled: „Trénoval jsi bez hodinek?“ přidá jednotku (druh, začátek, délka, námaha); počítá se do týdenní zátěže, ne do karty hráče (B4).
- [ ] Hodnocení z iPhonu se zapíše do Zdraví jako námaha tréninku; Apple Zdraví nabídne oprávnění až po otevření aplikace. Jestli to Apple započítá do své zátěže, je neověřené (B4).
- [ ] Hodinky: po vedeném tréninku začíná výběr námahy na 5, ne na cílové hodnotě (B4).
- [ ] Rozbor dotazníku přerušení (Po–So) dá plán bez neděle (#525).
- [ ] Dialog „Smazat všechna data“ je čitelný v ostatních jazycích (#525).
- [ ] Widgety: objeví se v galerii (plocha, zamčená obrazovka, hodinky) v jazyce telefonu; po vyplnění dotazníku se do pár sekund změní (docs/WIDGETS.md).
- [ ] Widget druhý den ráno bez otevření aplikace ukáže „Otevři Football Buddy pro aktualizaci“ (docs/WIDGETS.md).
- [ ] Ráno bez otevření aplikace je widget na iPhonu nahoře ve Smart Stacku a klepnutí otevře dotazník (WP10, H15).
- [ ] Zamčený iPhone, StandBy a hodinky ve sníženém jasu: při vypnutém „Allow Access When Locked“ se skryje číslo, úroveň a ukazatele; doporučení a zápas zůstanou. Zkusit i VoiceOver (WP10, S12).
- [ ] S otevřenou podstránkou na Dnes klepnutí na widget Dnes ukáže Dnes nahoře; s rozběhnutou posilovnou zůstane posilovna (WP10, U3).
- [ ] Ovládací prvky (iOS 18): ranní dotazník a Přidat trénink z Ovládacího centra a zamčené obrazovky, i když aplikace předtím neběžela; na iOS 17 se nenabízejí (docs/WIDGETS.md; ROADMAP).
- [ ] Siri na iPhonu: „What's my plan today in Football Buddy“ odpoví; zamčený iPhone si řekne o odemčení (WP10, U1).
- [ ] Jazyky a oblasti: en iPhone s 24 h zapnutým („07:00“); cs jazyk s oblastí USA („6:00 odp.“); en s oblastí UK. Viditelný text: en „PM“, fr „22:45“, de bez „Uhr“ (WP9).
- [ ] Překlady: fr/es zadání hodnocení (J2), es „Desarrollo“ (J8), de/pl úrovně (J3, J4), cs/es (J10), mobilita cs/de/es (J1), poznámka k sérii ve všech jazycích, iPhone „Min.“ (Dauer 90 Min., týdenní přehled, Pause 2 Min. 30 s) (WP11, J6).
- [ ] Zalamování textů v ostatních jazycích u deníku bolesti a plánu týdne (WP7).
- [ ] VoiceOver: kroky skóre (steppery) čtou hodnotu; „Přidat skóre“ umožní zadat 0:0 (#521).
- [ ] Známý neopravený problém: popisek obrázku techniky VoiceOver čte dvakrát; mluvený text tepového pásma „140–155 bpm“ na hodinkách a oříznuté „Schnel…“ při AX3 (přijato).
- [ ] Kamera: výskok a sprint na 30 m dají rozumné hodnoty při 240 fps (ROADMAP).
- [ ] Kamera: zrušení během nahrávání i odpočtu (sprint, výskok) a během ukládání do Fotek (#521).
- [ ] Výskok: doba letu s vynechaným snímkem je rozumná (#521).
- [ ] Editor hřiště: úchyty se nezablokují při „Find“ (#521).
- [ ] Večerka před půlnocí a po půlnoci se chová stejně (#522).
- [ ] Zdraví: RPE se zapíše k workoutu; změna hodnocení během zápisu nezpůsobí chybu (#518, ROADMAP).
- [ ] Běhy ze Zdraví (docs/RUN_LOG.md): běh zaznamenaný Apple Tréninkem (a druhý třeba ve Stravě) se po návratu do aplikace objeví v Sezeních (Vše, Běh) se zdrojem malým písmem, s trasou, tepem a rychlostními zónami; poprvé se systém zeptá jen na nová oprávnění (trasa, tep, vzdálenost). Běh vedený hodinkami této aplikace se neobjeví dvakrát. Dva záznamy téhož běhu dají jeden. Smazaný běh se po dalším čtení nevrátí. Běh bez trasy (na pásu) ukáže vzdálenost a tempo bez zón. Po odmítnutí čtení se nic nezmění a aplikace se znovu neptá. Ověřit: bundle id zdroje u běhu z Apple Tréninku (nemá končit na ID této aplikace).
- [ ] V4: klipy Martina a spoluhráčů se souhlasem, hodnocení trenérem nebo fyzioterapeutem (PLAN, V4).

## 3. Trénink s hodinkami

- [ ] ⚠ GPS se spuštěnou rukou: 90 minut záznamu bez mezery delší než pár sekund; hodinky mají v Info.plist `location` a `audio`.
- [ ] ⚠ Odmítnutá Poloha, vypnutá Přesná poloha a odmítnuté Zdraví: živá obrazovka ukáže „GPS vypnutá“, „GPS nepřesná“, „Zdraví vypnuté“.
- [ ] ⚠ Během záznamu spustit Cvičení od Applu: po návratu do aplikace přijde otázka „Pokračovat v měření?“ a po potvrzení jde tep dál.
- [ ] ⚠ Plné úložiště hodinek: živá obrazovka ukáže „Plné hodinky“; po uvolnění místa hláška do 10 s zmizí a na konci se záznam uloží.
- [ ] Konec záznamu dřív, než se vyřídí dotaz na Zdraví: v hodinkách nezůstane běžet trénink.
- [ ] ⚠ Vynucené ukončení aplikace uprostřed zápasu: záznam pokračuje ze žurnálu, workout se obnoví, tep a GPS jdou dál (ROADMAP, H13).
- [ ] ⚠ Vynucené ukončení aplikace uprostřed běhu: do 5 minut pokračuje i s trasou a kilometry; po delší době se běh uloží do chvíle ukončení.
- [ ] Běh zmizí ze složky `RunOutbox` na hodinkách až po uložení na iPhonu.
- [ ] ⚠ Obnova po pádu: trasa ve Zdraví bez zdvojených bodů (#523).
- [ ] ⚠ Když workout v HealthKitu nepřežije: do 5 min začne nový, ve Zdraví jsou dva workouty (H13).
- [ ] ⚠ Konec bez telefonu: trénink počká v odchozí složce a po návratu se přenese; čekající přenosy se pošlou, když aplikace přijde do popředí (#523; ROADMAP).
- [ ] ⚠ Smazat trénink hned po přenosu a pak otevřít hodinky se starým kontextem: smazaný trénink se nevrátí (#518).
- [ ] ⚠ iPhone s `-demo` a nepotvrzený trénink v odchozí složce hodinek: demo ho nesmí převzít; po restartu bez `-demo` dorazí (#518).
- [ ] ⚠ Test kondice, dialog Stop (oba testy, i při odpočtu): zahození nic neodešle (#523).
- [ ] ⚠ Zdraví ukončí workout zvenku (jiná aplikace s workoutem): hodinky zavibrují a ukážou hlášku (#523).
- [ ] Workout při startu, pauze, konci a obnově nepadá (#523).
- [ ] GPS jde se spuštěnou rukou a zhasnutým displejem celý zápas; baterie za 90 minut (rešerše: 8–21 %) (ROADMAP).
- [ ] Tep z HealthKitu asi každých 5 s, s pásem každou sekundu; po odpojení pásu převezmou hodinky (ROADMAP).
- [ ] Živý tep ukáže „--“ po 15 s bez vzorků (#523).
- [ ] Always On překresluje jen po 15 s; označení hřiště sedí na několik metrů (ROADMAP).
- [ ] Označení hřiště na hodinkách (D5b): totéž hřiště označit ve třech různých dnech, vždy čtyři rohy za sebou bez přestávky. Porovnat rohy na mapě v editoru proti leteckému snímku a zapsat obě čísla z hodinek (zbytek a hlášená přesnost). Dívat se, jestli se rohy ze tří dnů liší o 2 až 5 m a jestli se k nim zbytek chová jako šum, nebo ne; číslo „dobrého“ zbytku zatím neznáme.
- [ ] Pauza a poločas: živý počet sprintů na hodinkách se shoduje s obrazovkou poločasu ve skutečném zápase (#524).
- [ ] Pauza podle tepu: po sprintu začne úsek až po plánované pauze, u sérií 15/15 dřív, když tep klesne; bez tepu podle času (ROADMAP).
- [ ] Vedený trénink: „Spustit na hodinkách“ hodinky otevře (`startWatchApp`), připravená session se nespustí dvakrát, haptika při tepu mimo pásmo neotravuje (ROADMAP).
- [ ] Siri a Action button při otevřeném vedeném tréninku nic nespustí; hotová obrazovka se zavře a záznam začne (H4).
- [ ] Siri na hodinkách „What's my plan today in Football Buddy“ odpoví ze snímku (H18). Gesto pauzy na Ultra pozastaví vedený trénink (H12) (ROADMAP).
- [ ] Ovládání (watchOS 26): oba prvky v Ovládacím centru a Smart Stacku; klepnutí otevře aplikaci a záznam začne i ze zavřené aplikace (ROADMAP).
- [ ] Komplikace ve všech čtyřech rodinách a ve Smart Stacku; dlouhé názvy se vejdou do rohu a řádku (ROADMAP, docs/WIDGETS.md).
- [ ] Tempo běhu (22. 12. 2026, nahrazuje H2): bzučení (zpomal) a dvojité ťuky (zrychli) jdou při běhu rozlišit; úrovně 1–3 (delší a silnější, čím dál od tempa) jsou znát; 0,2 s mezery se slijí v jedno bzučení (jinak `PaceHaptics.buzzGap`); jak dlouho bzučení (až 3 s) přeruší tep ze zápěstí (ROADMAP, PLAN). Nastavení → Zvuky a haptika → Haptika → Výrazná podle Applu jen přidá úvodní ťuk před některá upozornění; zda změní i ťuky aplikace, neověřeno (§5.4).
- [ ] Tempo běhu: při stálém tempu žádné falešné ťuknutí, při zpomalení o 15 % ťuknutí do 2 minut; tunel nebo les nic nespustí; na pásu bez GPS po minutě ťukání podle tepu (H8).
- [ ] IFT: pípání na čáře; konec ve chvíli Stop; po „Ještě běžím“ se GPS znovu spustí a pípání se vrátí po falešném automatickém konci (#523, Z14).
- [ ] Test kondice: tep z bodovaných minut (Z13) (WP2).
- [ ] Kalorie ve Zdraví: trénink je má i bez čtení aktivní energie (S14).
- [ ] Sběr kopů (Series 8+, H14): velikost okna (odhad 5–10 KB), počet oken za zápas, strop 500 (nejvýš 25 za 5 minut) a 300 oken silných kopů; velikost záznamu a zálohy po zápase, přenos z hodinek, výdrž baterie, dotaz na přístup k pohybu při prvním tréninku (KICKS.md).
- [ ] Posílat automaticky (docs/KICKS_FOLDER.md), dva iPhony a dvě Apple ID: sdílená složka se testerovi objeví a jde vybrat; po tréninku soubor dorazí majiteli; po restartu aplikace se píše dál (záložka); zápis na pozadí po příchodu z hodinek; režim v letadle; zrušené sdílení a smazaná složka (ukáže se chyba?); „Vybrat složku znovu“ soubory nezdvojí.
- [ ] Počítání opakování (beta, G10): 50 Hz pohybu i se zhasnutým displejem, přesnost po cvicích ±1 v ≥ 90 % sérií, korunka a dvojí klepnutí, baterie. Zapnout nahrávání sérií a nasbírat data. Celý seznam je v `docs/research/GYM.md` §4.7 (ROADMAP, PLAN).
- [ ] Nový hráč v posilovně: noha dostane ležící addukci (úroveň 1), ne Copenhagen; RDL doma začíná z tabulky činky (20 kg) a je použitelný (#520).
- [ ] ⚠ Rychlost a kurz od přijímače (B1): ve skutečném záznamu z hodinek mají fixy `speed`, `speedAccuracy`, `course` a `courseAccuracy` (sdílený soubor JSON je bez nich schválně; vidět jsou v záloze, kde je záznam s polem označen `FBS2`); zjistit, které z nich hodinky hlásí jako neplatné (záporné → uloženo jako `nil`) a jak často (při stání, při pomalé chůzi, po startu GPS) (docs/research/STORAGE_TRANSFER_BATTERY.md kap. 5.1a).
- [ ] Model hodinek (B1): záznam z hodinek nese `watchModel` ve tvaru „Watch…“ odpovídajícím skutečným hodinkám; v simulátoru je tam jiný řetězec.
- [ ] Velikost záznamu (B1): zápas 90 min po přenosu na telefon; měřeno bylo jen na simulovaných datech (+7,4 B/fix).
- [ ] Přenos na telefon: trénink dorazí, trasa, tep a pauzy sedí (ROADMAP).

## 4. Zápas

- [ ] ⚠ Celý zápas se spuštěnou rukou a zhasnutým displejem: záznam nepřeruší (viz skupina 3, GPS a baterie) (ROADMAP).
- [ ] Hodinky v den zápasu bez zadaného výkopu: nenabídnou trénink (#519).
- [ ] Žádná připomínka rozcvičky v den ručně zadaného zápasu (#529).
- [ ] Dnes a dotazník v den zápasu a den před ním: řádky se zobrazí správně (WP7).
- [ ] Po zápase: sprinty a HSR metry na kartě hráče po přepočtu (analysis 11) dávají smysl; u starých tréninků s GPS skoky mohou klesnout (#524).
- [ ] Po zápase: podíl GPS ≥ 0,9 (viz skupina 2) (WP8).
- [ ] Zápas: zadání skóre „Přidat skóre“ včetně 0:0 (#521).
- [ ] Počasí a hřiště se doplní automaticky po tréninku s aspoň 10 body GPS (docs/PRIVACY.md).

## 5. Ranní rutina

- [ ] ⚠ Ranní HRV s pásem: rozumná hodnota (desítky ms) (ROADMAP).
- [ ] ⚠ Během měření (30 s usazení + 2 min záznam) se telefon sám nezamkne. Zamknutí tlačítkem, odchod z aplikace nebo odpojení pásu měření přeruší s hláškou, ne se zkresleným výsledkem (#525; ROADMAP).
- [ ] Po vyplnění dotazníku se widget do pár sekund změní (docs/WIDGETS.md).
- [ ] Ráno z Ovládacího centra otevřít dotazník (viz skupina 2) (ROADMAP).
- [ ] Zdraví: spánek, fáze spánku a klidový tep se načtou (ROADMAP).
- [ ] Připomínka dotazníku přijde ve správný čas; posunuje se nahoru, nikdy před obvyklé vstávání (#519).

## 6. Další dny

- [ ] ⚠ Přepočet (reindex) na iPhonu na pozadí: doba (T1) a aplikace zůstane použitelná; po změně max. tepu nebo zón se spustí (PLAN, #525).
- [ ] Plán týdne s bolestí: koleno 5/10 všech 7 dní, kotník 2/10 jen dnes (WP7).
- [ ] Deník bolesti: S6 znovu zeptání po 2 dnech (WP7).
- [ ] Deník bolesti, rána do hlavy: výsledek ukáže časovou osu a varovné příznaky z britské příručky 2024 ve všech 6 jazycích, nikde nezní jako „můžeš hrát“. ⚠ Tento text potřebuje před veřejným vydáním právní kontrolu (rozhodnutí V7 je odložené; rešerše 2026, kap. 6.4).
- [ ] Připomínky (dotazník, FIFA 11+, trénink) přijdou ve správný čas (ROADMAP).
- [ ] Večerní karta spánku (večerka) se chová stejně před půlnocí i po ní (#522).

## 7. Cesty a časová pásma

- [ ] ⚠ Skutečný let Praha → Londýn nebo New York: plán, připomínky a čas zápasu se nerozjedou (WP9).
- [ ] Výzva k zápasu na hodinkách (výkop − 20 min) při zápase v jiném pásmu; hodinky ji přestaví až s novým nastavením z telefonu (docs/AUTOMATION.md).
- [ ] Připomínky se přestaví při otevření aplikace; zkontrolovat, že přišly v pravý čas (docs/AUTOMATION.md).
- [ ] Týden kamaráda se správným datem ve více časových pásmech (#527).
- [ ] Zápasy z kalendáře s názvy časových pásem Windows (viz skupina 2) (#519).

## 8. Co potřebuje placený účet

- [ ] ⚠ CloudKit: uložení do veřejné databáze s `skippingForeign` a `permissionFailure` (#527).
- [ ] ⚠ Mazání dat při odesílání komunity: žádné odeslání profilu ani týdne, běží druhý průchod mazání (#527, #444).
- [ ] TestFlight: první interní build, nový identifikátor aplikace (#90, P2).
- [ ] Záloha v iCloud Drive: po novém tréninku vznikne `Football Buddy/Latest.footballbuddy`; na druhém iPhonu se stejným Apple ID nabídne úvodní obrazovka „Restore from iCloud backup“ (docs/ICLOUD.md; #56).
- [ ] Komunita: ve CloudKit Console vytvořit typy záznamů a indexy a ověřit první dotaz (docs/COMMUNITY.md; #136).
- [ ] Po zapnutí iCloudu upravit texty, které slibují, že data iPhone neopustí (docs/PRIVACY.md kap. 6).

## Hodinky během hry (balíček B8, rozhodnutí C22)

- [ ] Tepové ťuky vedeného běhu (22. 12. 2026): pod pásmem dvojité ťuky (zrychli), nad pásmem bzučení (zpomal); fungují i s tempovými ťuky vypnutými na „Jen na displeji“ (`docs/research/algorithms/WORKOUTS.md` §5.2).
- [ ] Obrazovka plánu před startem (22. 12. 2026 zde hodinky zamrzly, příčina nenalezena): nastavit tempo ťukáním i korunkou, i po spuštění z iPhonu; hodinky nesmí zamrznout. Když zamrznou, uložit z iPhonu Analytická data (soubory FootballBuddy a stacks).
- [ ] Ťuky u tempa jsou ve výchozím stavu zapnuté (od 22. 12. 2026); na obrazovce plánu jdou vypnout („Jen na displeji“) a po zapnutí se přehraje „zpomal“ a „zrychli“. Poznají hráči při běhu 10 a 14 km/h bzučení od dvojitého ťuku? (§5.4)
- [ ] Změna fáze (§5.7): začátek práce 3 silné pulzy, začátek odpočinku 2 + „dolů“, konec plánu úspěch + 2 pulzy; poslední 3 tiky před prací silné; cítit za běhu. Po posledním bloku běh pokračuje („Plán hotov“), Konec vede na otázku o úsilí a souhrn s kroky a kadencí.
- [ ] Displej při nahrávání (zápas, trénink, běh): první stránka se na 41 mm vejde bez posouvání ve všech jazycích; další čísla jsou o otočení korunky dál. Se zapnutým Water Lock: jde na další stránku bez odemčení? (Apple to u stránkování korunkou neuvádí.)
- [ ] Po zápase sedí zrychlení, nejrychlejší sprint a kopy z displeje s tím, co ukáže iPhone.
- [ ] Zámek displeje při aktivitě (Nastavení → Apple Watch, výchozí zapnuto): Water Lock se zapne po začátku zápasu, tréninku, běhu, kola a lehkého kondičního testu, po začátku druhého poločasu a po pokračování z pauzy; při startu z iPhonu po zvednutí zápěstí (do 60 s). Posilovna, mobilita, test 30-15 a běh s krokem na ťuknutí zůstanou odemčené. Na hodinkách s odolností jen IPX7 se nezapne nic; na Apple Watch Ultra (WR100) ověřit, že se zapne (dokumentace Applu jmenuje jen WR50). Pauza, Poločas a Konec na dotek nereagují, dokud hráč nepodrží korunku; Action button a Double Tap při zapnutém Water Lock Apple v dokumentaci neuvádí, ověřit.
- [ ] Brankář (Nastavení → Pozice): stránka „Hodinky v ligovém zápase“ má pod textem o rozhodčím druhý odstavec o nošení hodinek, stejný odstavec je i na stránce „Nošení hodinek“; karta zápasového dne ho má pod krokem „Zjisti, co o nošení hodinek říkají pravidla…“ šedě. U ostatních pozic a bez pozice tam není. Čte se poznámka klidně, bez dojmu varování? Vejde se v němčině a při velkém písmu? Hodinky pozici neznají, jejich upozornění před zápasem je pro všechny stejné (D8).
- [ ] Upozornění na rozhodčího se ukáže před prvním zápasem, i při startu ze Siri nebo Action buttonu, a pak už ne. Zápas se po „Začít zápas“ opravdu spustí; ťuknutí na nadpis se šipkou vrátí na úvodní obrazovku a nic nenahrává.

## Tipy v poločase na hodinkách (balíček D3b)

- [ ] Nastavení → Apple Watch → „Tipy v poločase na hodinkách“ je ve výchozím stavu vypnuté. Vypnuté: obrazovka poločasu je jako dřív (čísla, dvě tlačítka) a nic nezavibruje.
- [ ] Zapnuté, zápas: po klepnutí na Poločas jsou hned pod nadpisem dva řádky (pití a sladké; asi 3 min lehkého klusu), pod nimi tlačítko Začít 2. poločas a až pak čísla. Čtou se na 41 mm hodinkách v nejdelším jazyce (němčina) i při největší velikosti písma, nic se neusekne a obrazovka jde posunout korunkou. Je tlačítko Začít 2. poločas na 41 mm vidět bez posouvání, i když je nad druhým řádkem „Teď“?
- [ ] Zapnuté, trénink: obrazovka poločasu se tipů netýká (trénink Poločas nemá); po zápase nic navíc.
- [ ] Sedm minut po začátku přestávky hodinky jednou zavibrují (`.notification`) a druhý řádek dostane „Teď“. Přijde to mezi 7:00 a 7:10? Zavibrují hodinky, když je zápěstí dole a aplikace běží na pozadí s pozastaveným tréninkem?
- [ ] Žádná další vibrace v téže přestávce; žádná, když hráč začne 2. poločas dřív; žádná, když přestávku ukončí tlačítkem Konec.
- [ ] Když je „Mimo hřiště“ zapnuté a hráč pak klepne na Poločas, začíná přestávka klepnutím (ne dřívějším zastavením). Obrazovka poločasu je stejná jako jindy.
- [ ] Water Lock zapnutý v přestávce: zavibrují hodinky? Aplikace ho nikdy neodemyká, jen vibruje; že vibrace při zámku projde, Apple v dokumentaci neuvádí, ověřit. Hráč musí zámek odemknout, aby klepl na Začít 2. poločas; tady se čte, jestli ho tipy nebo vibrace nezmátly.
- [ ] Aplikace restartovaná uprostřed přestávky (obnova ze žurnálu): tipy se ukážou znovu; vibrace přijde jen do 20 minut od začátku přestávky.

## Posilování doma podle partií

- [ ] Trénink → Všechny tréninky (a záložka Trénink) → sestavit cvičení: vybrat partie a vybavení, projít dnešní cvičení, u cviku „Vyměnit“; kde jiná možnost není, je to napsané. Bez vybavení jde cvičit jen s vlastní vahou. Čte se to česky i německy při velkém písmu?
- [ ] „Spustit na hodinkách“: rozcvička je „Pochod na místě“, u cviků se zátěží je vidět, kam zátěž patří (celá věta, na 41 mm nic useknutého), a tempo („spouštěj 3 s“, „asi 6 s“). Výsledek se vrátí do deníku s názvy partií.
- [ ] Hodinky se starší verzí aplikace po „Spustit na hodinkách“ požádají o aktualizaci.
- [ ] Připomenutí: zapnout (objeví se žádost o oznámení), dorazí v nastavený čas jen ve dnech, kdy cvičení vychází, nikdy v hodině před výkopem ani po odcvičení; ťuknutí otevře dnešní cvičení.
- [ ] Hodnocení úsilí: po tréninku bez zadané náročnosti přijde „How hard was it?“ a okno ukazuje partie.

## Co dělat při chybě

- Aplikace loguje jen na iPhonu přes `os.Logger`, subsystém `app.footballbuddy.player`, kategorie sync, backup, persistence, pitch, weather a reindex. Hodinky a widgety nelogují. Při chybě na hodinkách se tedy dívej do logu iPhonu a do Zdraví (docs/PRIVACY.md kap. 4).
- Log se čte v Xcode (konzole při běhu z Xcode) nebo v aplikaci Console na Macu s připojeným iPhonem.
- Pošli Claudovi snímek obrazovky a přesný čas, kdy se to stalo. Podle času se dá chyba najít v logu.
