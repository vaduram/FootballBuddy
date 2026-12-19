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

1. **Apple Developer Program, 99 USD/rok (#84).** Bez něj nejde TestFlight (#90), iCloud (#56), komunita (#136) ani push. S Macem a bezplatným účtem jde jen vlastní zařízení (build platí 7 dní). Rozbor je v `docs/research/BACKEND_ARCHITECTURE.md`. Model příjmů (V2, 19. 12. 2026: fáze 1 zdarma, později rozhodnout znovu) ovlivní dvě věci (rešerše 12/2026, témata 18 a 24): poskytovatele počasí (Open-Meteo je zdarma jen nekomerčně, `docs/PRIVACY.md`) a status obchodníka podle DSA, který se řeší až před placenou verzí (V3, odloženo).
2. **Otázky z ověření metrik (#263).** Asi 15 bodů, u každého moje doporučení. Stačí odpovědět „ano“ nebo „jinak“.
3. **Backend komunity:** AWS místo CloudKitu (#252), souhrnné záznamy po soutěžích (#237). Na AWS nic nenasadím bez tvého souhlasu.
4. **Video Veo:** klipy podle časové osy hodinek (#229), vlastní sledování hráčů (#230). Potřebuju ukázkové MP4 a souhlas klubu.
5. **Sběr nahrávek od kamarádů (#60):** ruční export (hotovo), nebo automatický upload. Obojí potřebuje výslovný souhlas (tep je zdravotní údaj, čl. 9 GDPR).
6. **Další:** týmový režim pro trenéra (#128), výzvy s kamarády (#127), sdílená databáze hřišť (#205), odhad hřiště ze zbloudilých bodů (#148), cviky k deníku bolesti (#192, doporučuji ne kvůli MDR), rozpisy ze svazových dat (#41), top 15 z rozboru konkurence (#130).
7. **Oura:** spánek a tep už jdou přes Apple Zdraví. Noční HRV by potřebovalo API v2 a registraci aplikace u Oury (client ID, token na 30 dní bez obnovy).

## Kontrola na zařízení

Co ověřit na skutečném iPhonu a hodinkách (Series 4+), po sezeních, je v [`docs/DEVICE_CHECKLIST.md`](DEVICE_CHECKLIST.md).

## Co aplikace nesmí tvrdit

Viz `docs/research/SPORTS_SCIENCE.md`, kap. 9.1: žádná predikce zranění, žádné „validované“ skóre připravenosti, žádné diagnózy u bolesti.
