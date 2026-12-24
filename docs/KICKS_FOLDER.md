# Data o kopech do sdílené složky: návod pro majitele

Tester nemusí nic sdílet ručně: jednou vybere v aplikaci složku, kterou mu nasdílíš na iCloud Drive, a aplikace do ní zapisuje
sama. Bez serveru a bez placeného vývojářského účtu; synchronizaci dělá iOS. Na skutečném iPhonu to zatím nikdo nezkoušel.

## Ty (jednou pro každého testera)
1. V aplikaci Soubory na iCloud Drive udělej pro testera **vlastní složku**, např. `FootballBuddy kicks – 1`. Jedna složka na
   testera: kdo složku sdílí, vidí všechno v ní.
2. Podrž složku, **Share** (Sdílet), pod názvem zvol **Share a Link**.
3. Nastav **jen pozvaní lidé** („People you choose“) a **mohou upravovat** („can edit“), u nových účastníků taky.
4. Pošli pozvánku jen tomu testerovi.

Názvy tlačítek podle [Apple: Share files and folders in iCloud Drive on iPhone](https://support.apple.com/guide/iphone/iph17f9f92a6/ios)
(anglická verze; české popisky a přesná podoba na tvé verzi iOS se mohou lišit).

## Tester (jednou)
1. Otevře odkaz z pozvánky a potvrdí ji. Složka se mu má objevit v Souborech na iCloud Drive (ověř na prvním testerovi).
2. V aplikaci: Nastavení → „Beta: shots and passes“ → **Posílat automaticky** → **Vybrat složku** a vybere tu složku.
   Sbírání dat o kopech musí být zapnuté. Výběrem složky souhlasí; do té doby se nic nezapisuje.

## Co do složky chodí
Jeden soubor na trénink nebo zápas a jeden na nahrávku kopů: `kick-<číslo hráče>-<rrrrMMdd-HHmm v UTC>-<id>.json`
(obsah jako sdílený soubor v [KICKS.md](KICKS.md)). Stejná data mají stejný název, takže se nezdvojují.

## Kdy soubor přijde
Aplikaci na iPhonu není potřeba otevírat: hodinky ji po uložení probudí na pozadí. Když iPhone není v dosahu (šatna), dorazí data,
až budou zařízení u sebe a otevře se aplikace na hodinkách nebo na iPhonu, případně až iOS sám spustí obnovu na pozadí (v Nastavení
iPhonu musí být povolená „Aktualizace na pozadí“). Kdo aplikaci na iPhonu zavírá tažením v přepínači, možná ji bude muset otevřít.
Na zařízení zatím neověřeno.

## Starej se o to
- Soubory si **pravidelně stahuj a ze složky mazej**: zabírají tvoje místo na iCloudu (účastníkovi se sdílená složka do místa
  nepočítá, [Apple](https://support.apple.com/en-us/108922)). Zápas má nejvýš asi 6 MB (odhad z nejhoršího případu, KICKS.md).
  Smazané soubory aplikace neposílá znovu, dokud tester nevybere složku znovu.
- „Zapsáno do složky“ v aplikaci neznamená, že ti soubor došel: nahrání na iCloud dělá systém a aplikace o něm neví.
- Když sdílení zrušíš nebo složku smažeš, aplikace to nemusí hned poznat (neověřeno). Zkontroluj, že ti soubory chodí.
