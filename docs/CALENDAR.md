# Kalendář a časová pásma

Kontrola 2.–3. 12. 2026 (#380). Jak aplikace počítá dny, týdny a roky, a co zůstává otevřené.

## Pravidla v kódu
- **Pondělní týdny** všude: `Trends.weekCalendar` nebo pondělní počítání v `Days` (Achievements.swift).
- **Roky, měsíce a čísla dní jsou gregoriánské**, i když iPhone běží v jiném kalendáři (japonský: 2026 = rok 8,
  buddhistický: 2569, hebrejský): `Calendar.gregorian` v PhoneCalendar.swift. Časové pásmo zůstává z kalendáře telefonu.
- **Celodenní zápas** z rozpisu trvá celý svůj den, i v den změny času, který má 23 nebo 25 hodin (`MatchSchedule.isOver`).
- **Připomínky** ve dnech změny času počítají s místním časem (`clockTime`, `bySettingHour`).
- **Výzva hodinek před zápasem** chodí 20 min před výkopem i v jiném časovém pásmu (pevný okamžik). Výzva k tréninku
  se řídí místními hodinami.
- „Dnes“ je den v časovém pásmu telefonu.

## K rozhodnutí
1. **Uložené dny po přeletu.** Check-in, spánek, HRV, důležitý zápas, týmová rozcvička, ruční datum zápasu a „Hotovo“
   se ukládají jako půlnoc v pásmu, kde vznikly. Úspěchy je čtou v poledne (vydrží posun až o 11 h), ostatní místa
   porovnávají `isDate(inSameDayAs:)`. Příklad: hráč z Prahy v Londýně. Dnešní check-in je půlnoc v Praze, tedy 23:00
   předchozího dne v Londýně. Dnes ho proto chce znovu a důležitý zápas přijde o taper. Týdenní přehled si odporuje:
   check-iny filtruje podle okamžiku, ale počítá je po dnech. Doporučení kontroly: jedno pravidlo pro celé AppCore,
   uložené dny číst v poledne, jako to dělá `Days.stampDay`.
2. **Celodenní zápasy z rozpisu** se ukládají jako půlnoc v pásmu telefonu v době stažení. Po přeletu jsou o den vedle,
   dokud se rozpis neobnoví. Doporučení: stejné pravidlo jako v bodě 1.
3. **Co je „dnes“ po přeletu.** Doporučení: pásmo telefonu jako teď. Uložené dny číst podle bodu 1.
4. **Měsíce výzev uložené před #380** u hráče s japonským nebo buddhistickým kalendářem mají rok éry (8 nebo 2569).
   V historii výzev se ukážou se špatným rokem. Velmi vzácné. Doporučení: nechat bez převodu.
