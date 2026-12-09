# Překlady

Aplikace mluví anglicky (základ), česky, německy, francouzsky, španělsky a polsky. Francouzština hráči tyká, polština píše „ty/twój“ malým písmenem (velké jen na začátku textu nebo věty).
Texty AppCore hlídá `LocalizationAuditTests`, catalogy iPhonu, widgetů a hodinek kontroluje CI exportem z Xcode.

## Zvolené termíny (kontrola překladů 2. 12. 2026, #372, #373)

- Týmový trénink: de „Mannschaftstraining“ (dřív i „Teamtraining“).
- Celý trénink v posilovně: cs „trénink“ (ne „set“); série zůstává „série“.
- Úrovně soutěže bez názvů skutečných lig: es a pl obecně „třetí úroveň“.
- Mobilita a jóga, celá sestava cviků: cs „sestava“, de „Programm“, es „rutina“ (en „set“, fr „série“, pl „seria“ beze změny; výzkumné dokumenty dál píšou „set“).
- Polsky oslovení malým písmenem („ty, cię, twój, twoja…“), velké jen na začátku textu nebo věty; hlídá to test.
- Německy minuty vždy „Min.“; vypsané „Minuten“ ve větě a složené jednotky („ml/kg/min“) zůstávají.
- Cvik Nordic česky „severské zakopávání“ (v názvech cviků „Severské zakopávání (Nordic)“), i v textech FIFA 11+.
- Vážení před tréninkem a po něm: cs „trénink“; časové řádky („Další jednotka…“) dál „jednotka“. pl „jednostka“ beze změny.
- Partie core: pl „Core“ (ne „Korpus“). Odporová guma: es „banda elástica“.

## Rozhodnutí z kontroly překladů (rozhodnuto 4. 12. 2026, provedeno ve WP11)

Kontrola prošla 1 310 textů přidaných nebo změněných od 1. 12. Martin rozhodl 4. 12. podle doporučení (ROZHODNUTI.md §11, J1–J10).

1. **Mobilita: „set“ = celá sestava cviků** (cs set, de Set, es serie) se pletl se sérií v posilovně. **Hotovo:** cs
   „sestava“, de „Programm“, es „rutina“.
2. **Hodnocení série „Right“:** fr „Juste“ a es „Justo“ šlo číst jako „tak tak“. **Hotovo:** fr „Bien“ („la dernière
   série était bien dosée“), es „En su punto“ („la última serie estuvo en su punto“).
3. **de „Obere/Untere Regionalligen“:** Regionalliga je v Německu 4. liga. **Hotovo:** „Ober- und Verbandsligen“ /
   „Landes- und Bezirksligen“. Názvy se liší podle regionu.
4. **pl „Wyżsi/Niżsi amatorzy“** znělo jako vyšší a menší postavou. **Hotovo:** „Amatorzy wyższych lig“ / „Amatorzy
   niższych lig“.
5. **pl „Twój/Ty“ s velkým písmenem** (v AppCore 89×, v catalogu 55× uprostřed věty). **Hotovo:** všude malým písmenem;
   velké jen na začátku textu nebo věty. Hlídá `LocalizationAuditTests.polishAddressesThePlayerInLowercase`.
6. **de „min“ a „Min.“** byly obojí na jedné obrazovce hodinek. **Hotovo:** všude „Min.“ (i tři obrazovky iPhonu, které
   jednotku psaly mimo catalog). Hlídá `LocalizationAuditTests.germanWritesMinutesAsMin`.
7. **de „Schnelle Läufe“** se nevešlo do přepínače na obrazovce Úrovně. **Hotovo:** „Tempoläufe“ (Martinovo slovo;
   „Sprints“ by se opakovalo se segmentem sprintů).
8. **es fáze „Build“ = „Carga“**, stejně jako zátěž. **Hotovo:** „Desarrollo“.
9. **fr „Courses d'élan“** pro build-upy znamenalo rozběh ke skoku. **Hotovo:** „Montées en vitesse“.
10. **Drobnosti.** **Hotovo:** cs Nordic všude „severské zakopávání“; cs vážení „před tréninkem a po něm“ místo
    „jednotky“; pl „Core“; es „banda elástica“ místo „goma“; es „Mejorar“ místo „Trabajar en mí“. pl „jednostka“ zůstává
    (doporučení: nechat).

Věta o sériích (odznaky) nově jmenuje i pauzu: „Dny s nemocí, zapsanou bolestí nebo pauzou sérii nepřeruší: přeskočí
se.“ (6 jazyků, poznámka k WP11 z 4. 12. 2026).

Podklady: `D:/OSOBNI/FootballBuddy-work/l10n/review/fixes-{cs,de,fr,es,pl}.json` (mimo repo).
