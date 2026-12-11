# Kalendář a časová pásma

Kontrola 2.–3. 12. 2026 (#380). Jak aplikace počítá dny, týdny a roky, a co zůstává otevřené.

## Pravidla v kódu
- **Pondělní týdny** všude: `Trends.weekCalendar` nebo pondělní počítání v `Days` (Days.swift).
- **Roky, měsíce a čísla dní jsou gregoriánské**, i když iPhone běží v jiném kalendáři (japonský: 2026 = rok 8,
  buddhistický: 2569, hebrejský): `Calendar.gregorian` v PhoneCalendar.swift. Časové pásmo zůstává z kalendáře telefonu.
- **Celodenní zápas** z rozpisu trvá celý svůj den, i v den změny času, který má 23 nebo 25 hodin (`MatchSchedule.isOver`).
- **Připomínky** ve dnech změny času počítají s místním časem (`clockTime`, `bySettingHour`).
- **Výzva hodinek před zápasem** chodí 20 min před výkopem i v jiném časovém pásmu (pevný okamžik). Výzva k tréninku
  se řídí místními hodinami.
- „Dnes“ je den v časovém pásmu telefonu.
- **Týden je půlotevřený**: pondělí 00:00 dalšího týdne už do něj nepatří (`Trends.week(containing:)`, ne `DateInterval.contains`).
- **Datum v názvu souboru** zálohy, JSON a GPX a sloupec `since` v CSV deníku bolesti jsou místní den hráče (`Calendar.isoDay`; `since` je uložený den, čte se v poledne), ne den v UTC.
- **Uložené dny se čtou v poledne** (P9, P10, rozhodnuto 4. 12. 2026): check-in, noc, HRV a ranní tep, klidový tep,
  důležitý zápas, týmová rozcvička, ruční datum zápasu, „Hotovo“ u navrženého dne, den „od kdy“ v deníku bolesti a
  celodenní zápas z rozpisu jsou půlnoc v pásmu, kde vznikly. Celé AppCore i aplikace je čtou o 12 hodin později
  (`Days.noon`, `Calendar.storedDay`, `Calendar.isStoredDay`, `ActivityLogEntry.day(in:)`, `Fixture.kickoff(in:)`,
  `MatchSchedule.manualDate` v Days.swift a Fixtures.swift), takže den vydrží přelet až o 11 hodin na východ a 12 na
  západ (Praha ↔ Londýn, Praha ↔ New York) i dny změny času. Uložená data se nepřepisují. Začátek plánu se po přeletu čte
  po týdnech (`TrainingPlan.startWeek`).
- **Časy** (trénink, připomínky, vstávání, spánek, výkop ve spánkovém plánu) píše `ScheduleFormat.time` podle nastavení
  iPhonu: region a přepínač 24 h rozhodnou o 12- nebo 24hodinovém čase, slova (dop./odp., AM/PM) jsou v jazyce aplikace
  (P8, rozhodnuto 4. 12. 2026). Testy AppCore dostávají pevný styl jazyka (`ClockStyle.language`).

## K rozhodnutí
1. **Uložené dny po přeletu.** Hotovo (P9, rozhodnuto 4. 12. 2026): jedno pravidlo pro celé AppCore i aplikaci, uložené
   dny se čtou v poledne (viz Pravidla v kódu). Hráč z Prahy v Londýně nebo v New Yorku má dnešní check-in pořád dnešní,
   důležitý zápas si taper nechá a týdenní přehled check-iny filtruje i počítá po dnech.
2. **Celodenní zápasy z rozpisu.** Hotovo (P10, rozhodnuto 4. 12. 2026): stejné pravidlo, zápas zůstane na svém dni i
   před obnovením rozpisu.
3. **Co je „dnes“ po přeletu.** Doporučení: pásmo telefonu jako teď. Uložené dny číst podle bodu 1.
4. **Měsíce výzev uložené před #380** u hráče s japonským nebo buddhistickým kalendářem mají rok éry (8 nebo 2569).
   V historii výzev se ukážou se špatným rokem. Velmi vzácné. Doporučení: nechat bez převodu.
