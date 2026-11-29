# Football Buddy – stav a plán

Stav k 28. 11. 2026. Podklady: `docs/research/*.md`.

## Hotovo (ověřeno testy AppCore a buildem v CI, ne na zařízení)

| Oblast | Co umí |
|---|---|
| Záznam na hodinkách | Zápas (poločasy) i trénink, pauza, značky, HealthKit workout (fotbal, venku) s trasou, GPS, živé metriky, zóny, ovládání, označení hřiště čtyřmi rohy |
| Hrudní pás | Standardní BLE pás přímo k hodinkám (tep 1 Hz má přednost před senzorem hodinek); ranní HRV (lnRMSSD, 2,5 min) přes pás na iPhonu |
| Ukládání a přenos | Binární kompaktní formát + LZFSE (90 min ≈ 38 KB před kompresí), průběžný žurnál a obnova po pádu, potvrzení příjmu z telefonu, opakované odeslání |
| Analýza | Vzdálenost, rychlostní zóny (pevné/osobní), sprinty, heatmapa (kalibrace hřiště nebo odhad), tepové zóny, poločasy, zátěž (sRPE), srovnání, rekordy, trendy |
| Učení hodnot hráče | Robustní max. tep a top rychlost, osobní zóny, experimentální „tep při rychlosti“ z rovnoměrných běhů |
| Zápasy klubu | Země/soutěž/klub v onboardingu a nastavení; zápasy z odkazu na kalendář (ICS/webcal), z kalendáře iPhonu nebo ručně (i týdně se opakující); obrazovka Fixtures; doporučení dne plánuje podle nich a jmenuje soupeře; nápovědy podle země (AT ověřeno, CZ neověřeno) |
| Zrychlení | Zrychlení a zpomalení nad 2 m/s² z GPS (medián přes 5 s, nová rychlost musí vydržet), v souhrnu a po poločasech; jen pro srovnání vlastních tréninků (`docs/research/ACCELERATIONS.md`) |
| Regenerace | Obrazovka Recovery: 4 týdny check-inu, spánku, klidového tepu a HRV proti vlastnímu obvyklému rozsahu, dny „mimo“ označené stejnými pravidly jako verdikt na Dnes |
| Vysvětlivky | U každého ukazatele (ⓘ): co to je, proč na tom záleží, jak ho aplikace čte, co s tím dělat, co neumí říct, síla důkazů; prahy v textu z konstant výpočtu |
| Ikona | iPhone i hodinky (`design/icon.svg`, PNG 1024 bez alfy) |
| Komplikace | Komplikace na ciferník a widget ve Smart Stacku (kruh, roh, obdélník, řádek) spouští aplikaci; statická, bez sdílených dat; ověřeno jen buildem v CI |
| Připravenost | Ranní dotazník, spánek, klidový tep, HRV z pásu, semafor, doporučení dne podle zápasu (pravidla z rešerše s důvody) |
| Jiná zařízení | Import GPX/TCX/FIT, export GPX a celého záznamu (JSON), hromadný export pro testery. FIT čte vlastní dekodér podle popisu protokolu, ne Garmin FIT SDK (licence SDK v čl. 2(c) zakazuje jeho šíření třetím stranám; samotný formát spadá pod FIT Protocol License, před vydáním v App Store ověřit). ZIP z Garmin Connect je potřeba nejdřív rozbalit. |
| Prevence | Rozcvička FIFA 11+ (trénink i varianta před zápasem, 3 úrovně), počet za týden, připomínka v 9:00 ve zvolené tréninkové dny, dokud nejsou v týdnu dvě |
| Připomínky | Ranní dotazník (denně), FIFA 11+ (viz výše); lokální notifikace, bez serveru |
| Apple Zdraví | Čtení spánku a klidového tepu, zápis RPE do `workoutEffortScore` (iOS 18+) pro Training Load |
| Kopy (beta) | Sběr 800Hz oken kolem kandidátů na kop (Series 8+, zapíná se v nastavení), popisky ze značek |

## Čeká na rozhodnutí Martina

1. **Apple Developer Program (99 USD/rok)** – bez něj nejde TestFlight, tedy ani testování s kamarády. S Macem a bezplatným účtem jde jen vlastní zařízení (build platí 7 dní).
2. **Sběr dat od testerů:** (a) ruční export souboru (hotovo) nebo (b) automatický upload z iPhonu do AWS (S3 v EU přes podepsanou URL z Lambdy, anonymní ID testera). Obojí vyžaduje výslovný souhlas testerů (tep = zdravotní údaj, čl. 9 GDPR) a informaci, co se sbírá a proč.
3. **Čeština v aplikaci** – zatím angličtina jako základ.
4. **IMU (800 Hz) pro detekci kopů** – rešerše doporučuje ukládat jen okna kolem kandidátů (~1 MB/zápas); plný záznam jen v „laboratorním“ režimu.
5. **Oura (prsten)** – spánek a tep po minutách už Oura zapisuje do Apple Zdraví, takže je aplikace čte i dnes; HRV do Zdraví nezapisuje (shodují se na tom třetí strany, oficiální seznam Oury jsem neověřil). API v2 by přidalo noční HRV (rMSSD, endpoint `/v2/usercollection/sleep`, pole `average_hrv`, záznam typu `long_sleep`). Bez serveru jde klientský OAuth (`response_type=token`): token platí 30 dní, bez obnovy, hráč se přihlásí jednou měsíčně ([dokumentace](https://cloud.ouraring.com/docs/authentication)). Osobní tokeny Oura v prosinci 2025 zrušila. Potřeba: Martin zaregistruje aplikaci u Oury (client ID); neověřeno: potřebný scope a limit uživatelů neschválené aplikace. Noční HRV se nesmí míchat s ranním měřením pásem (jiná metoda), měla by mít vlastní baseline.
6. **Rozpisy zápasů** (rešerše `docs/research/FIXTURES.md`) – univerzálně odkaz na kalendář týmu (ICS), kalendář v iPhonu nebo ručně. Výběr klubu přímo v aplikaci jen se souhlasem: Slovensko (API Sportnetu, nedokumentované, ID týmu se mění každou sezónu – zeptat se SFZ/Sportnetu?), profi ligy přes OpenLigaDB (ODbL, nutné uvést zdroj). Česko: prosím vyzkoušej v Safari na iPhonu „Export do kalendáře“ na fotbal.cz u své soutěže – jestli dá odkaz .ics, který projde, bude to nejjednodušší cesta pro české hráče. fotbal.cz, fussball.de, FA Full-Time ani PZPN aplikace číst nebude (podmínky to zakazují nebo jsou za ochranou proti robotům).

## Kontrolní seznam pro první test na hodinkách (po příchodu Macu)

- [ ] GPS chodí i se spuštěnou rukou a zhasnutým displejem během celého zápasu (jinak přidat background mode `location` + `allowsBackgroundLocationUpdates`).
- [ ] Tep z HealthKitu chodí zhruba každých 5 s; s pásem každou sekundu; po odpojení pásu převezme hodinky.
- [ ] Pás se připojí během workoutu (limit 2 BLE spojení na hodinkách).
- [ ] Vynucené ukončení aplikace uprostřed zápasu: po znovuotevření pokračuje záznam ze žurnálu a HealthKit workout se obnoví.
- [ ] Konec zápasu bez telefonu v dosahu: trénink zůstane v odchozí složce a po návratu k telefonu se přenese; po potvrzení se smaže.
- [ ] Workout i trasa jsou ve Zdraví na iPhonu.
- [ ] Baterie za 90 minut (rešerše: odhad 8–21 % u současných modelů, víc u Series 4).
- [ ] Always On: displej při spuštěné ruce překresluje jen po 15 s.
- [ ] Označení hřiště: rozměry odpovídají skutečnosti (± několik metrů).
- [ ] Na iPhonu: spánek a klidový tep se načtou ze Zdraví; ranní HRV s pásem dá rozumnou hodnotu (desítky ms).
- [ ] Sběr kopů (Series 8+): okna chodí jen během workoutu, kolik jich je za zápas, kolik stojí baterie.
- [ ] RPE se po uložení objeví u workoutu ve Zdraví a v Training Load (iOS 18 / watchOS 11).
- [ ] Připomínka FIFA 11+ přijde v tréninkový den v 9:00; po dvou rozcvičkách v týdnu do konce týdne nepřijde.
- [ ] Import FIT z Garminu/Corosu (soubor rozbalený ze ZIPu): trasa, tep a pauzy sedí.
- [ ] Zápasy: skutečný odkaz ICS se stáhne a rozpozná doma/venku; kalendář iPhonu (EventKit) se načte; opakované události jsou samostatné zápasy.
- [ ] Zrychlení: počty za zápas dávají smysl proti pocitu (desítky za zápas), skoky GPS nic nepřidávají.
- [ ] Komplikace je v editoru ciferníku ve všech čtyřech rodinách, obdélníková i ve Smart Stacku; klepnutí otevře aplikaci; míč je čitelný na tónovaných cifernících; s podpisem je potřeba zaregistrovat další bundle id (`…watchkitapp.complication`).

## Další kroky (podle síly důkazů a náročnosti)

1. Detekce kopů: nasbírat okna s popisky (testeři + značky „Mark“) → první klasifikátor v AppCore, ověřit na nahrávkách.
2. Upload dat testerů (podle rozhodnutí výše).
3. Oura API (podle rozhodnutí výše).

Co aplikace nesmí tvrdit: viz `docs/research/SPORTS_SCIENCE.md`, kap. 9.1 (žádná predikce zranění, žádné „validované“ readiness skóre).
