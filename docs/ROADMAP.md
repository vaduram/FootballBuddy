# Football Buddy – stav a plán

Stav k 30. 11. 2026 (main po PR #277). Podrobný seznam úkolů je v GitHub Issues, podklady v `docs/research/*.md`.

Nic z toho zatím neběželo na skutečném iPhonu ani hodinkách. Ověřené je to testy AppCore (1450 testů) a buildem se screenshoty v macOS CI.

## Hotovo

| Oblast | Co umí |
|---|---|
| Záznam na hodinkách | Zápas (poločasy) i trénink, pauza, značky, HealthKit workout s trasou, GPS, živé metriky a zóny, označení hřiště rohy, uložení při slabé baterii, obnova po pádu (i nový workout, když ten v HealthKitu nepřežil) |
| Spuštění záznamu | Z aplikace, z komplikace a Smart Stacku, Siri a Zkratky, Action button, Ovládání ve watchOS 26 (Ovládací centrum). Nový záznam se nespustí přes otevřený zápas, test ani vedený trénink |
| Hrudní pás | BLE pás přímo k hodinkám (tep 1 Hz má přednost), ranní HRV přes pás na iPhonu, automatické připojení |
| Přenos | Kompaktní binární formát + LZFSE, žurnál, potvrzení příjmu, opakované odeslání |
| Analýza tréninku | Vzdálenost, rychlostní a tepové zóny (osobní), sprinty, zrychlení, heatmapa a zóny hřiště, poločasy, rekordy, srovnání. Uskočený GPS bod nedělá falešný sprint, zóny končí s poločasem, seznam a detail ukazují stejná čísla i po novějších záznamech, hodinky po poločase a zápase počítají sprinty jako telefon |
| Zátěž a únava | sRPE a tepové kanály, zbývající únava, těžké dny, týdenní zátěž proti obvyklé; pauza ≥ 10 dní pozastaví srovnání |
| Připravenost | Ranní dotazník, spánek (fáze, potřeba, večerka), klidový tep, HRV, semafor proti vlastnímu normálu, nemoc, deník návyků |
| Plánování | Doporučení dne podle zápasů, týdenní plán, tréninkové plány a ladění formy, knihovna extra tréninků s osobní intenzitou, FIFA 11+ |
| Vedené tréninky | Plán z iPhonu na hodinky (intervaly, sprinty, posilovna), hodinky se po odeslání otevřou samy, krátké názvy, délka z plánu, haptika s hysterezí, vlastní tempo běhů se zrychlujícím a zpomalujícím rytmem, bez GPS podle tepu, pauza do poklesu tepu |
| Kondiční testy | 30-15 IFT na hodinkách (automatický konec, trať podle vápna), výskok a sprint na 30 m z kamery iPhonu, nápověda k technice sprintu (beta) |
| Bolest a tělo | Deník bolesti s bezpečnostními otázkami a souhlasem (čl. 9 GDPR), jen v telefonu, žádné cviky na bolest; měření z chytré váhy (dobrovolné) |
| Zápasy klubu | Země, soutěž, klub; zápasy z ICS odkazu, kalendáře iPhonu nebo ručně; hřiště se pamatují a poznají sama; počasí se doplní samo |
| Sezóna a motivace | Karta hráče s fotkou (T-skóre), úrovně soutěží, odznaky, nekonečné úrovně (bronz až platina, pak čísla), 2–3 měsíční výzvy z vlastních dat s historií, nemoc a bolest sérii jen pozastaví, rekordy, týdenní souhrn v neděli |
| Komunita (vypnutá) | Kód pro CloudKit je hotový a opravený podle rešerše (zápis jen vlastních záznamů, úplný výmaz, ID v zálohách). Zapnutí potřebuje placený Apple Developer Program |
| Ovládání na iPhonu | Ranní dotazník a přidání tréninku z Ovládacího centra, zamčené obrazovky a Action buttonu (iOS 18+) |
| Widgety a komplikace | Připravenost na iPhonu (i při nemoci), komplikace a Smart Stack na hodinkách |
| Jazyky | Angličtina, čeština, němčina, francouzština (tyká), španělština, polština |
| Data | Import GPX/TCX/FIT (vlastní dekodér, ne Garmin SDK), export GPX a JSON, zálohy, smazání všech dat |

## Čeká na rozhodnutí Martina

Všechno je v GitHub Issues se štítkem `needs decision`. Nejdůležitější:

1. **Apple Developer Program, 99 USD/rok (#84).** Bez něj nejde TestFlight (#90), iCloud (#56), komunita (#136) ani push. S Macem a bezplatným účtem jde jen vlastní zařízení (build platí 7 dní). Rozbor je v `docs/research/BACKEND_ARCHITECTURE.md`.
2. **Otázky z ověření metrik (#263).** Asi 15 bodů, u každého moje doporučení. Stačí odpovědět „ano“ nebo „jinak“.
3. **Backend komunity:** AWS místo CloudKitu (#252), souhrnné záznamy po soutěžích (#237). Na AWS nic nenasadím bez tvého souhlasu.
4. **Video Veo:** klipy podle časové osy hodinek (#229), vlastní sledování hráčů (#230). Potřebuju ukázkové MP4 a souhlas klubu.
5. **Sběr nahrávek od kamarádů (#60):** ruční export (hotovo), nebo automatický upload. Obojí potřebuje výslovný souhlas (tep je zdravotní údaj, čl. 9 GDPR).
6. **Další:** týmový režim pro trenéra (#128), výzvy s kamarády (#127), sdílená databáze hřišť (#205), odhad hřiště ze zbloudilých bodů (#148), cviky k deníku bolesti (#192, doporučuji ne kvůli MDR), rozpisy ze svazových dat (#41), top 15 z rozboru konkurence (#130).
7. **Oura:** spánek a tep už jdou přes Apple Zdraví. Noční HRV by potřebovalo API v2 a registraci aplikace u Oury (client ID, token na 30 dní bez obnovy).

## Kontrolní seznam pro první test na zařízení (po příchodu Macu, asi 17. 12.)

Hodinky musí mít watchOS 10 nebo novější (Series 3 nestačí). Ovládání potřebuje watchOS 26 na hodinkách a iOS 18 na iPhonu.

**Hodinky**
- [ ] GPS chodí se spuštěnou rukou a zhasnutým displejem celý zápas; baterie za 90 minut (rešerše: 8–21 %).
- [ ] Tep z HealthKitu asi každých 5 s, s pásem každou sekundu; po odpojení pásu převezmou hodinky.
- [ ] Vynucené ukončení uprostřed zápasu: záznam pokračuje ze žurnálu, workout se obnoví a tep z hodinek chodí dál.
- [ ] Konec bez telefonu v dosahu: trénink počká v odchozí složce a po návratu se přenese.
- [ ] Always On překresluje jen po 15 s; označení hřiště sedí na několik metrů.
- [ ] Vedený trénink: „Spustit na hodinkách“ hodinky opravdu otevře (`startWatchApp`), připravená session se nespustí dvakrát, haptika při tepu mimo pásmo neotravuje.
- [ ] Tempo běhu (H2): zrychlující a zpomalující rytmus jdou při běhu rozlišit; hodinky přehrají 5 cvaknutí s nejkratší mezerou 0,3 s bez slití a vynechání (jinak upravit `PaceHaptics.speedUpGaps`); cvaknutí je při běhu cítit (jinak `PaceHaptics.atom = .strong`); jak dlouho rytmus přeruší tep ze zápěstí; při stálém tempu na dráze žádné falešné ťuknutí, při zpomalení o 15 % ťuknutí do 2 minut; tunel nebo les nic nespustí; na pásu bez GPS po minutě ťukání podle tepu (H8).
- [ ] Vynucené ukončení, když workout v HealthKitu nepřežije (H13): do 5 min začne nový workout, tep a GPS se spuštěnou rukou jdou dál; ve Zdraví jsou dva workouty.
- [ ] Sběr kopů (Series 8+, H14): velikost okna (odhad 5–10 KB) a počet oken za zápas; strop 500.
- [ ] Trénink ve Zdraví má kalorie i bez čtení aktivní energie (S14).
- [ ] Siri na hodinkách: „What's my plan today in Football Buddy“ odpoví ze snímku (H18); gesto pauzy na Ultra pozastaví vedený trénink (H12); hotová obrazovka vedeného tréninku nebo testu nebrání startu (H4).
- [ ] IFT: Ještě běžím po falešném automatickém konci vrátí pípání (Z14).
- [ ] Pauza podle tepu: po sprintu začne úsek až po plánované pauze, u sérií 15/15 dřív, když tep klesne; bez tepu podle času.
- [ ] Počítání opakování (beta): 50 Hz pohybu i se zhasnutým displejem, znaménko zrychlení (dno dřepu, vrchol tlaku), přesnost po cvicích ±1 v ≥ 90 % sérií, korunka a dvojí klepnutí, baterie. Celý seznam je v `docs/research/GYM.md` §4.7.
- [ ] Ovládání (watchOS 26): oba prvky jsou v Ovládacím centru a ve Smart Stacku, klepnutí otevře aplikaci a záznam začne i ze zavřené aplikace.
- [ ] Siri a Action button při otevřeném vedeném tréninku nic nespustí; hotová obrazovka se zavře a záznam začne (H4).
- [ ] Komplikace ve všech čtyřech rodinách a ve Smart Stacku.

**iPhone**
- [ ] Zdraví: spánek, fáze spánku a klidový tep se načtou (HRV a tep iPhone ve Zdraví nežádá ani nečte); RPE se zapíše k workoutu.
- [ ] Ranní HRV s pásem dá rozumnou hodnotu (desítky ms).
- [ ] Ranní HRV: telefon se během měření (30 s usazení + 2 min záznam) sám nezamkne; zamknutí tlačítkem, odchod z aplikace nebo odpojení pásu měření přeruší s hláškou, ne se zkresleným výsledkem.
- [ ] Kamera: výskok a sprint na 30 m dají rozumné hodnoty při 240 fps.
- [ ] Ovládání (iOS 18): ranní dotazník a přidání tréninku z Ovládacího centra a zamčené obrazovky, i když aplikace neběží.
- [ ] Zápasy: ICS odkaz se stáhne, kalendář iPhonu se načte.
- [ ] Import FIT z Garminu/Corosu: trasa, tep a pauzy sedí.
- [ ] Připomínky (dotazník, FIFA 11+, trénink) přijdou ve správný čas.

## Co aplikace nesmí tvrdit

Viz `docs/research/SPORTS_SCIENCE.md`, kap. 9.1: žádná predikce zranění, žádné „validované“ skóre připravenosti, žádné diagnózy u bolesti.
