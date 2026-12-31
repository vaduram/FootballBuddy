# Texty a odpovědi pro App Store Connect

Návrh. Texty vkládá Martin.

## Aplikace

| Pole | Anglicky | Česky |
|---|---|---|
| Název (max. 30) | Football Buddy | Football Buddy |
| Podtitul (max. 30) | Training and match tracker | Tréninky a zápasy na hodinkách |
| Klíčová slova (max. 100) | soccer,match,sprint,heatmap,heart rate,recovery,gym,mobility,gps,watch | fotbal,zápas,sprint,heatmapa,tep,regenerace,posilovna,mobilita,gps,hodinky |

Kategorie: Health & Fitness, druhá Sports. Zásady soukromí: `https://github.com/vaduram/FootballBuddy/blob/main/docs/store/PRIVACY_POLICY.md`. Adresu podpory (povinná) musí Martin vybrat; bude veřejná. Patří i do `AppLinks.support` v `iOSApp/AppLinks.swift`, bez ní `testflight.sh --app-store` nenahraje.

**Popis anglicky**

> Start it on your Apple Watch and leave the phone in the locker room. Football Buddy records your training and matches and shows them on your iPhone: distance, sprints, heart rate and a heatmap of the pitch.
>
> Every morning it looks at your sleep, resting heart rate and recent load and suggests what the day is good for. You also get gym sessions, short mobility, guided runs, a pain log and a match-day plan.
>
> Compare your matches with players in your competition and follow friends who approve you. Joining the community is optional.
>
> Your data is stored on your devices and in Apple Health. If you join the community, your handle, country, club, competition, position and weekly totals are stored in Apple's iCloud; heart rate, sleep, check-ins and location are never shared. No ads.
>
> Football Buddy is not a medical device and does not diagnose injuries.

**Popis česky**

> Zapni to na Apple Watch a telefon nech v šatně. Football Buddy nahraje trénink i zápas a na iPhonu ukáže vzdálenost, sprinty, tep a heatmapu hřiště.
>
> Ráno se podívá na spánek, klidový tep a poslední zátěž a poradí, na co je den dobrý. Najdeš tu i posilovnu, krátkou mobilitu, vedené běhy, deník bolesti a plán na den zápasu.
>
> Porovnej své zápasy s hráči ze své soutěže a sleduj kamarády, kteří ti to povolí. Komunita je dobrovolná.
>
> Data jsou uložená v tvých zařízeních a v Apple Zdraví. Když se přidáš do komunity, uloží se do iCloudu Applu tvoje přezdívka, země, klub, soutěž, pozice a týdenní součty. Tep, spánek, dotazníky a poloha se nesdílí nikdy. Bez reklam.
>
> Football Buddy není zdravotnický prostředek a neurčuje zranění.

Popis platí pro build s komunitou (`--app-store --community`). Bez ní vynechat odstavec o srovnání a větu o iCloudu.

Až se bude prodávat Plus, přidat na konec popisu:

> Football Buddy Plus is an optional yearly or monthly subscription that renews until you cancel it. Terms: https://www.apple.com/legal/internet-services/itunes/dev/stdeula/

## Předplatné

Skupina `Football Buddy Plus`, obě s úvodní nabídkou 1 měsíc zdarma. Ceny 590 Kč a 79 Kč jsou návrh.

| Product ID | Délka | Název EN / CS |
|---|---|---|
| `app.footballbuddy.player.plus.year` | 1 rok | Plus yearly / Plus na rok |
| `app.footballbuddy.player.plus.month` | 1 měsíc | Plus monthly / Plus na měsíc |

## Soukromí v App Store Connect

- `PrivacyInfo.xcprivacy` uvádí přesnou a přibližnou polohu: bez vazby na uživatele, bez sledování, účel App Functionality (počasí; hledání hřiště jen v buildu bez `--app-store`). Obchodní build (`--app-store`) se veřejného serveru Overpass neptá a hřiště Applu nepojmenovává; hřiště si hráč vyznačí na mapě. Data o kopech v něm hodinky sbírají, až když si to hráč zapne v Nastavení; karta „během testování“ se neukáže. Odpovědi musí sedět s ním. Jestli jde podle definice Applu o sběr, rozhodnout před vydáním (`docs/PRIVACY.md`).
- Data o kopech posílaná do vybrané složky: obchodní build (`--app-store`) řádek složky neukazuje a do dřív vybrané nezapisuje. Zbývá jen vlastní sdílení hráče.

## Poznámka pro kontrolu Applu (anglicky)

> Recording needs an Apple Watch with GPS outdoors. No sign-in is required. Data read from Apple Health is used to show training and recovery. Weather uses WeatherKit; the source is shown under a session's weather.
>
> Community (optional, off until the player agrees on a screen that lists what is shared): handle, country, club, competition, position and weekly training totals (minutes, distance, speed, sprints, accelerations, number of sessions and matches) are stored with CloudKit under the player's own iCloud account. Heart rate, sleep, check-ins, the pain log and location are never uploaded. Handles are filtered; every other player has Report and Block in the menu; "Stop sharing and delete my shared data" removes everything the player shared.

**Riziko komunity:** pravidlo 5.1.3(ii) zakazuje ukládat do iCloudu osobní zdravotní údaje ([Apple](https://developer.apple.com/app-store/review/guidelines/)). Týdenní součty výkonu za ně nepovažujeme, je to náš výklad a Apple ho může odmítnout. Ukáže to už kontrola prvního externího buildu v TestFlightu, proto do něj dát `--community`. Záložní cesta je build bez `--community`.
