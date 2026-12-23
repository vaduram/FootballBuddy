# Grafy na obrazovce Spánek (14 nocí)

Zadání Martina (22. 12. 2026): po klepnutí na kartu spánku vidět víc grafů, HRV a dechy za minutu z hodinek, všechno naráz, hlavně obrázkem a barvou.

Kód: `Packages/AppCore/Sources/AppCore/SleepDetailCharts.swift` (agregace a pásmo), `iOSApp/SleepDetailChartsViews.swift` (kreslení), `HealthReader.sleepMeasurementSamples` (čtení). Testy: `SleepDetailChartsTests`. Demo obrazovka `sleepcharts`.

## Co se ukazuje

Posledních 14 nocí, nejnovější vpravo. Graf, který nemá v 14 nocích žádnou hodnotu, se nezobrazí.

1. Doba spánku, fáze naskládané (hluboký, jádrový, REM, bdění; barvy jako pruh fází), s obvyklým pásmem karty spánku na Dnes (`RecoverySeries` "sleep"). Noc bez fází je jeden šedomodrý sloupec.
2. HRV ve spánku: `heartRateVariabilitySDNN`, ms.
3. Dech ve spánku: `respiratoryRate`, dechů za minutu.
4. Teplota zápěstí: `appleSleepingWristTemperature`, kreslí se jako rozdíl od vlastního mediánu hráče (°C). Jen kde to hodinky měří.
5. Okysličení krve: `oxygenSaturation`, v procentech. Jen kde je.
6. Tep ve spánku (přidáno 23. 12. 2026, rozhodnutí C9): medián vzorků `heartRate` mezi usnutím a probuzením, aspoň 10 vzorků za noc. Klidový tep od Apple spánek vynechává. Zatím jen graf, do připravenosti nevstupuje.
6. Klidový tep po dnech (už se četl).

U každého grafu: dnešní (poslední) hodnota číslem, obvyklé pásmo, bez slovního hodnocení. Pod grafy věta, že to není lékařské měření.

## Rozhodnutí (návrh, ne převzaté z literatury)

- Hodnota noci = průměr vzorků jednoho zapisovatele uvnitř okna spánku (první usnutí až probuzení; probuzení se už nepočítá). Zapisovatel = ten, jehož spánek noc počítá; jinak Apple Watch; jinak ten s nejvíc vzorky. Zařízení se nesčítají (stejně jako u spánku).
- Obvyklé pásmo = medián nocí za posledních 42 dní ± jedna robustní směrodatná odchylka (1,4826 × MAD, stejná míra jako jinde v aplikaci), nejméně 7 nocí. Spodní mez rozptylu proti čáře bez šířky: HRV 1 ms, dech 0,3, teplota 0,1 °C, SpO2 0,5 %, klidový tep 1.
- Teplota potřebuje aspoň 7 nocí, jinak se nekreslí (není od čeho odečíst).
- HRV z hodinek (SDNN) se měří v náhodných chvílích v klidu, je šumivé a vychází nižší než z hrudního pásu (SPORTS_SCIENCE.md 2, R47; SENSORS_AND_SAMPLING.md 1.2). Proto jen trend a poznámka u grafu, žádný denní verdikt.
- Nic z toho nevstupuje do připravenosti ani do žádného skóre. Připravenost dál bere jen ranní RMSSD z pásu.
- Data zůstávají v zařízení (PRIVACY.md). Povolení čtení se žádá spolu s ostatními typy ze Zdraví (`requestHealthAccess`); kdo už povolení dal dřív, dostane dotaz na nové typy.

## Neověřeno

Skutečná data z Health (jednotky, hustota vzorků, zapisovatelé) zatím nikdo neviděl; ověřeno jen na demo datech a testech.
