import Foundation

extension GymAnimationTexts {
    static let armCues: [ExerciseCue: GymText] = [
        .chinUpPull: GymText(
            "Palms facing you, hands about shoulder width; pull until the chin is over the bar.",
            "Dlaně k sobě, ruce asi na šířku ramen; přitáhni se, až je brada nad hrazdou.",
            "Handflächen zu dir, Hände etwa schulterbreit; hochziehen, bis das Kinn über der Stange ist.",
            "Paumes face à toi, mains à peu près à la largeur des épaules ; tire-toi jusqu'à ce que le menton passe la barre.",
            "Palmas hacia ti, manos a la anchura de los hombros; sube hasta que la barbilla pase la barra.",
            "Dłonie do siebie, ręce mniej więcej na szerokość barków; podciągnij się, aż broda znajdzie się nad drążkiem."),
        .chinUpLower: GymText(
            "Lower under control to straight arms before the next repetition.",
            "Spouštěj se pod kontrolou do natažených paží, než začneš další opakování.",
            "Kontrolliert bis zu gestreckten Armen ablassen, bevor die nächste Wiederholung beginnt.",
            "Redescends en contrôlant jusqu'aux bras tendus avant la répétition suivante.",
            "Baja con control hasta tener los brazos rectos antes de la siguiente repetición.",
            "Opuszczaj się pod kontrolą do wyprostu ramion, zanim zaczniesz kolejne powtórzenie."),
        .closeGripLower: GymText(
            "Hands under the chest, elbows brushing the ribs; lower in one straight line.",
            "Ruce pod hrudníkem, lokty podél žeber; klesej v jedné přímce.",
            "Hände unter der Brust, Ellbogen an den Rippen entlang; in einer geraden Linie absenken.",
            "Mains sous la poitrine, coudes le long des côtes ; descends en ligne droite.",
            "Manos bajo el pecho, codos rozando las costillas; baja en una línea recta.",
            "Dłonie pod klatką piersiową, łokcie wzdłuż żeber; opuszczaj się w jednej linii."),
        .closeGripPress: GymText(
            "Press up until the arms are straight, keeping the elbows close to the body.",
            "Vytlač se nahoru do natažených paží, lokty drž u těla.",
            "Hochdrücken, bis die Arme gestreckt sind, die Ellbogen nah am Körper halten.",
            "Repousse-toi jusqu'aux bras tendus en gardant les coudes près du corps.",
            "Empuja hacia arriba hasta extender los brazos, con los codos pegados al cuerpo.",
            "Wypchnij się w górę do wyprostu ramion, łokcie trzymaj blisko ciała."),
        .curlUp: GymText(
            "Upper arms stay at your sides; curl the dumbbells up, turning the palms up.",
            "Paže zůstávají u těla; činky zvedej pokrčením loktů a otáčej dlaně nahoru.",
            "Die Oberarme bleiben an den Seiten; die Kurzhanteln hochcurlen und die Handflächen nach oben drehen.",
            "Les bras restent le long du corps ; monte les haltères en fléchissant les coudes et tourne les paumes vers le haut.",
            "Los brazos se quedan a los lados; sube las mancuernas girando las palmas hacia arriba.",
            "Ramiona zostają przy bokach; unoś hantle, uginając łokcie i obracając dłonie ku górze."),
        .curlLower: GymText(
            "Lower slowly until the arms are straight, without swinging the trunk.",
            "Spouštěj pomalu do natažených paží, bez houpání trupem.",
            "Langsam bis zu gestreckten Armen absenken, ohne den Rumpf zu schwingen.",
            "Redescends lentement jusqu'aux bras tendus, sans balancer le buste.",
            "Baja despacio hasta tener los brazos rectos, sin balancear el tronco.",
            "Opuszczaj powoli do wyprostu ramion, bez bujania tułowiem."),
        .hammerUp: GymText(
            "Thumbs up, a neutral grip; curl both dumbbells up with the elbows pinned at your sides.",
            "Palce nahoru, neutrální úchop; obě činky zvedej s lokty přitisknutými k tělu.",
            "Daumen oben, neutraler Griff; beide Kurzhanteln hochcurlen, die Ellbogen bleiben an den Seiten.",
            "Pouces vers le haut, prise neutre ; monte les deux haltères, coudes collés aux côtés.",
            "Pulgares arriba, agarre neutro; sube ambas mancuernas con los codos pegados a los lados.",
            "Kciuki w górę, chwyt neutralny; unoś oba hantle, łokcie przyklejone do boków."),
        .hammerLower: GymText(
            "Lower with control, keeping the shoulders still.",
            "Spouštěj pod kontrolou a drž ramena v klidu.",
            "Kontrolliert absenken und die Schultern ruhig halten.",
            "Redescends en contrôlant, épaules immobiles.",
            "Baja con control manteniendo los hombros quietos.",
            "Opuszczaj pod kontrolą, barki pozostają nieruchome."),
        .pushdownDown: GymText(
            "Elbows pinned at your sides; push the handle down until the arms are straight.",
            "Lokty přitisknuté k tělu; tlač madlo dolů, až jsou paže natažené.",
            "Ellbogen an den Seiten fixieren; den Griff nach unten drücken, bis die Arme gestreckt sind.",
            "Coudes collés aux côtés ; pousse la poignée vers le bas jusqu'aux bras tendus.",
            "Codos pegados a los lados; empuja el agarre hacia abajo hasta extender los brazos.",
            "Łokcie przy bokach; naciskaj uchwyt w dół, aż ramiona będą wyprostowane."),
        .pushdownUp: GymText(
            "Let the handle rise slowly back to elbows bent about 90 degrees.",
            "Nech madlo pomalu vystoupat zpět, až jsou lokty pokrčené asi na 90 stupňů.",
            "Den Griff langsam zurückkommen lassen, bis die Ellbogen etwa 90 Grad gebeugt sind.",
            "Laisse la poignée remonter lentement jusqu'aux coudes fléchis à environ 90 degrés.",
            "Deja subir el agarre despacio hasta que los codos queden flexionados unos 90 grados.",
            "Pozwól uchwytowi powoli wrócić, aż łokcie będą ugięte pod kątem około 90 stopni."),
        .ohExtDown: GymText(
            "Upper arms point up and stay still; lower the dumbbell behind the head.",
            "Paže míří nahoru a zůstávají v klidu; činku spouštěj za hlavu.",
            "Die Oberarme zeigen nach oben und bleiben ruhig; die Kurzhantel hinter den Kopf senken.",
            "Les bras pointent vers le haut et restent immobiles ; descends l'haltère derrière la tête.",
            "Los brazos apuntan hacia arriba y se quedan quietos; baja la mancuerna detrás de la cabeza.",
            "Ramiona skierowane w górę i nieruchome; opuszczaj hantel za głowę."),
        .ohExtUp: GymText(
            "Extend the elbows until the arms are straight overhead, ribs down.",
            "Natáhni lokty, až jsou paže natažené nad hlavou, žebra dole.",
            "Die Ellbogen strecken, bis die Arme über dem Kopf gestreckt sind, Rippen unten.",
            "Tends les coudes jusqu'aux bras tendus au-dessus de la tête, côtes basses.",
            "Extiende los codos hasta tener los brazos rectos sobre la cabeza, con las costillas abajo.",
            "Wyprostuj łokcie, aż ramiona będą wyprostowane nad głową, żebra w dół."),
    ]

    static let armShows: [ExerciseAnimationID: GymText] = [
        .underhandChinUp: GymText(
            "Side view. Hanging from a bar with an underhand grip, the figure pulls up until the chin is over the bar and lowers back to a full hang.",
            "Pohled z boku. Postava visí na hrazdě podchytem, přitáhne se, až je brada nad hrazdou, a spustí se zpět do volného visu.",
            "Seitenansicht. Im Untergriff an der Stange hängend, zieht sich die Figur hoch, bis das Kinn über der Stange ist, und lässt sich wieder in den Hang ab.",
            "Vue de côté. Suspendue à une barre en prise supination, la silhouette se tire jusqu'à ce que le menton passe la barre, puis redescend en suspension complète.",
            "Vista lateral. Colgada de una barra con agarre supino, la figura sube hasta pasar la barbilla por encima y baja de nuevo a la suspensión completa.",
            "Widok z boku. Zwisając na drążku podchwytem, postać podciąga się, aż broda znajdzie się nad drążkiem, i wraca do pełnego zwisu."),
        .closeGripPushUp: GymText(
            "Side view. In a push-up with the hands close under the chest, the figure lowers with the elbows along the ribs and presses back up.",
            "Pohled z boku. Postava dělá klik s rukama blízko pod hrudníkem, klesá s lokty podél žeber a vytlačí se zpět nahoru.",
            "Seitenansicht. Im Liegestütz mit den Händen eng unter der Brust senkt sich die Figur mit den Ellbogen an den Rippen und drückt sich wieder hoch.",
            "Vue de côté. En pompe avec les mains rapprochées sous la poitrine, la silhouette descend les coudes le long des côtes puis se repousse vers le haut.",
            "Vista lateral. En una flexión con las manos juntas bajo el pecho, la figura baja con los codos junto a las costillas y vuelve a empujar hacia arriba.",
            "Widok z boku. W pompce z dłońmi blisko pod klatką piersiową postać opuszcza się z łokciami wzdłuż żeber i wypycha się w górę."),
        .bicepsCurl: GymText(
            "Side view. Standing with a dumbbell in each hand, the figure curls the weights up with the upper arms still at the sides and lowers them.",
            "Pohled z boku. Postava stojí s činkou v každé ruce, zvedne závaží pokrčením loktů při nehybných pažích u těla a zase je spustí.",
            "Seitenansicht. Stehend mit je einer Kurzhantel in der Hand, curlt die Figur die Gewichte hoch, die Oberarme bleiben ruhig an den Seiten, und senkt sie wieder.",
            "Vue de côté. Debout avec un haltère dans chaque main, la silhouette monte les poids, bras immobiles le long du corps, puis les redescend.",
            "Vista lateral. De pie con una mancuerna en cada mano, la figura sube los pesos con los brazos quietos a los lados y los baja.",
            "Widok z boku. Stojąca z hantlem w każdej ręce postać unosi ciężary przy nieruchomych ramionach przy bokach i opuszcza je."),
        .hammerCurl: GymText(
            "Front view. Standing with a dumbbell in each hand, thumbs up, the figure curls both weights up with the elbows at the sides and lowers them.",
            "Pohled zepředu. Postava stojí s činkou v každé ruce, palce nahoru, zvedne obě závaží s lokty u těla a zase je spustí.",
            "Frontansicht. Stehend mit je einer Kurzhantel, Daumen oben, curlt die Figur beide Gewichte mit den Ellbogen an den Seiten hoch und senkt sie wieder.",
            "Vue de face. Debout avec un haltère dans chaque main, pouces vers le haut, la silhouette monte les deux poids, coudes le long du corps, puis les redescend.",
            "Vista frontal. De pie con una mancuerna en cada mano, pulgares arriba, la figura sube ambos pesos con los codos a los lados y los baja.",
            "Widok z przodu. Stojąca z hantlem w każdej ręce, kciuki w górę, postać unosi oba ciężary z łokciami przy bokach i opuszcza je."),
        .tricepsPushdown: GymText(
            "Side view. At a cable above head height, the figure keeps the elbows at the sides and pushes the handle down until the arms are straight, then lets it rise.",
            "Pohled z boku. U kladky nad hlavou drží postava lokty u těla, tlačí madlo dolů do natažených paží a pak ho nechá vystoupat.",
            "Seitenansicht. An einem Kabel über Kopfhöhe hält die Figur die Ellbogen an den Seiten, drückt den Griff nach unten, bis die Arme gestreckt sind, und lässt ihn wieder hochkommen.",
            "Vue de côté. À une poulie au-dessus de la tête, la silhouette garde les coudes le long du corps, pousse la poignée vers le bas jusqu'aux bras tendus, puis la laisse remonter.",
            "Vista lateral. En una polea por encima de la cabeza, la figura mantiene los codos a los lados, empuja el agarre hacia abajo hasta extender los brazos y lo deja subir.",
            "Widok z boku. Przy wyciągu nad głową postać trzyma łokcie przy bokach, naciska uchwyt w dół do wyprostu ramion, po czym pozwala mu wrócić."),
        .overheadTricepsExtension: GymText(
            "Side view. Standing with one dumbbell held in both hands overhead, the figure lowers it behind the head by bending the elbows and extends the arms again.",
            "Pohled z boku. Postava stojí s jednou činkou v obou rukách nad hlavou, pokrčením loktů ji spustí za hlavu a paže zase natáhne.",
            "Seitenansicht. Stehend mit einer Kurzhantel in beiden Händen über dem Kopf, senkt die Figur sie durch Beugen der Ellbogen hinter den Kopf und streckt die Arme wieder.",
            "Vue de côté. Debout avec un haltère tenu à deux mains au-dessus de la tête, la silhouette le descend derrière la tête en fléchissant les coudes puis tend de nouveau les bras.",
            "Vista lateral. De pie con una mancuerna sostenida con ambas manos sobre la cabeza, la figura la baja detrás de la cabeza flexionando los codos y vuelve a extender los brazos.",
            "Widok z boku. Stojąca z jednym hantlem w obu dłoniach nad głową postać opuszcza go za głowę, uginając łokcie, i znów prostuje ramiona."),
    ]
}
