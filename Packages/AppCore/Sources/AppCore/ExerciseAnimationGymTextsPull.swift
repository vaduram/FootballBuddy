import Foundation

extension GymAnimationTexts {
    static let pullCues: [ExerciseCue: GymText] = [
        .pullUpPull: GymText(
            "Start from a full hang, pull the elbows down towards the ribs and get the chin over the bar.",
            "Začni ve volném visu, táhni lokty dolů k žebrům a dostaň bradu nad hrazdu.",
            "Aus dem vollen Hang starten, die Ellbogen nach unten zu den Rippen ziehen und das Kinn über die Stange bringen.",
            "Pars d'une suspension complète, tire les coudes vers les côtes et amène le menton au-dessus de la barre.",
            "Parte de una suspensión completa, lleva los codos hacia las costillas y sube la barbilla por encima de la barra.",
            "Zacznij z pełnego zwisu, ciągnij łokcie w dół do żeber i wynieś brodę nad drążek."),
        .pullUpLower: GymText(
            "Lower slowly until the arms are straight again, no swinging.",
            "Spouštěj se pomalu, až jsou paže zase natažené, bez houpání.",
            "Langsam ablassen, bis die Arme wieder gestreckt sind, ohne zu schwingen.",
            "Redescends lentement jusqu'à ce que les bras soient de nouveau tendus, sans balancer.",
            "Baja despacio hasta tener otra vez los brazos rectos, sin balancearte.",
            "Opuszczaj się powoli, aż ramiona znów będą wyprostowane, bez bujania."),
        .latPull: GymText(
            "Pull the bar to the upper chest, elbows down and back, shoulder blades pulled down.",
            "Tyč stáhni k hornímu hrudníku, lokty dolů a dozadu, lopatky stažené dolů.",
            "Die Stange zur oberen Brust ziehen, Ellbogen nach unten und hinten, Schulterblätter nach unten.",
            "Tire la barre vers le haut de la poitrine, coudes vers le bas et l'arrière, omoplates abaissées.",
            "Tira de la barra hasta la parte alta del pecho, con los codos abajo y atrás y los omóplatos hacia abajo.",
            "Ściągnij drążek do górnej części klatki piersiowej, łokcie w dół i do tyłu, łopatki w dół."),
        .latReturn: GymText(
            "Let the bar rise slowly until the arms are straight, keeping the trunk still.",
            "Nech tyč pomalu vystoupat, až jsou paže natažené, trup drž v klidu.",
            "Die Stange langsam hochkommen lassen, bis die Arme gestreckt sind, der Rumpf bleibt ruhig.",
            "Laisse la barre remonter lentement jusqu'aux bras tendus en gardant le buste immobile.",
            "Deja subir la barra despacio hasta tener los brazos rectos, con el tronco quieto.",
            "Pozwól drążkowi wrócić powoli, aż ramiona będą wyprostowane, tułów pozostaje nieruchomy."),
        .rowPull: GymText(
            "Keep the back flat and pull the bar to the lower ribs, elbows back.",
            "Záda drž rovná a tyč přitáhni ke spodním žebrům, lokty dozadu.",
            "Den Rücken gerade halten und die Stange zu den unteren Rippen ziehen, Ellbogen nach hinten.",
            "Garde le dos plat et tire la barre vers les côtes basses, coudes vers l'arrière.",
            "Mantén la espalda recta y lleva la barra a las costillas inferiores, con los codos hacia atrás.",
            "Plecy proste, przyciągnij sztangę do dolnych żeber, łokcie do tyłu."),
        .rowLower: GymText(
            "Lower the bar under control without rounding the back.",
            "Tyč spouštěj pod kontrolou a záda nekulat.",
            "Die Stange kontrolliert absenken, ohne den Rücken rund zu machen.",
            "Descends la barre en contrôlant, sans arrondir le dos.",
            "Baja la barra con control sin redondear la espalda.",
            "Opuszczaj sztangę pod kontrolą, nie zaokrąglając pleców."),
        .dbRowPull: GymText(
            "Pull the dumbbell towards the hip, elbow close to the body, trunk still.",
            "Činku přitahuj k boku, loket blízko u těla, trup v klidu.",
            "Die Kurzhantel zur Hüfte ziehen, Ellbogen nah am Körper, Rumpf ruhig.",
            "Tire l'haltère vers la hanche, coude près du corps, buste immobile.",
            "Lleva la mancuerna hacia la cadera, con el codo cerca del cuerpo y el tronco quieto.",
            "Przyciągaj hantel do biodra, łokieć blisko ciała, tułów nieruchomy."),
        .dbRowLower: GymText(
            "Lower it until the arm is straight, shoulder blade moving forward.",
            "Spusť ji, až je paže natažená, lopatka jde dopředu.",
            "Absenken, bis der Arm gestreckt ist, das Schulterblatt gleitet nach vorn.",
            "Redescends jusqu'au bras tendu, l'omoplate glisse vers l'avant.",
            "Bájala hasta tener el brazo recto, con el omóplato desplazándose hacia delante.",
            "Opuść ją do wyprostu ramienia, łopatka przesuwa się do przodu."),
        .cableRowPull: GymText(
            "Sit tall and pull the handle to the abdomen, elbows back, shoulder blades together.",
            "Seď vzpřímeně a madlo přitáhni k břichu, lokty dozadu, lopatky k sobě.",
            "Aufrecht sitzen und den Griff zum Bauch ziehen, Ellbogen nach hinten, Schulterblätter zusammen.",
            "Assieds-toi bien droit et tire la poignée vers le ventre, coudes en arrière, omoplates serrées.",
            "Siéntate erguido y lleva el agarre al abdomen, con los codos atrás y los omóplatos juntos.",
            "Siedź prosto i przyciągnij uchwyt do brzucha, łokcie do tyłu, łopatki ściągnięte."),
        .cableRowReturn: GymText(
            "Let the handle go forward slowly with straight arms, without rounding the back.",
            "Madlo nech pomalu odjet dopředu s nataženými pažemi, záda nekulat.",
            "Den Griff mit gestreckten Armen langsam nach vorn lassen, ohne den Rücken rund zu machen.",
            "Laisse la poignée repartir lentement vers l'avant, bras tendus, sans arrondir le dos.",
            "Deja ir el agarre hacia delante despacio con los brazos rectos, sin redondear la espalda.",
            "Pozwól uchwytowi powoli wrócić do przodu z wyprostowanymi ramionami, bez zaokrąglania pleców."),
        .invRowPull: GymText(
            "Body straight from heels to head; pull the chest up to the bar.",
            "Tělo v jedné přímce od pat po hlavu; přitáhni hrudník k tyči.",
            "Körper von den Fersen bis zum Kopf gerade; die Brust zur Stange ziehen.",
            "Corps droit des talons à la tête ; tire la poitrine vers la barre.",
            "Cuerpo recto de talones a cabeza; lleva el pecho hacia la barra.",
            "Ciało proste od pięt do głowy; przyciągnij klatkę piersiową do drążka."),
        .invRowLower: GymText(
            "Lower slowly until the arms are straight, hips staying up.",
            "Spouštěj se pomalu, až jsou paže natažené, boky zůstávají nahoře.",
            "Langsam absenken, bis die Arme gestreckt sind, die Hüfte bleibt oben.",
            "Redescends lentement jusqu'aux bras tendus, hanches toujours hautes.",
            "Baja despacio hasta tener los brazos rectos, con las caderas arriba.",
            "Opuszczaj się powoli do wyprostu ramion, biodra pozostają wysoko."),
    ]

    static let pullShows: [ExerciseAnimationID: GymText] = [
        .pullUp: GymText(
            "Side view. Hanging from a bar, the figure pulls up until the chin is over the bar and lowers back to a full hang.",
            "Pohled z boku. Postava visí na hrazdě, přitáhne se, až je brada nad hrazdou, a spustí se zpět do volného visu.",
            "Seitenansicht. Am Reck hängend, zieht sich die Figur hoch, bis das Kinn über der Stange ist, und lässt sich wieder in den Hang ab.",
            "Vue de côté. Suspendue à une barre, la silhouette se tire jusqu'à ce que le menton passe au-dessus de la barre, puis redescend en suspension complète.",
            "Vista lateral. Colgada de una barra, la figura sube hasta pasar la barbilla por encima y baja de nuevo a la suspensión completa.",
            "Widok z boku. Zwisając na drążku, postać podciąga się, aż broda znajdzie się nad drążkiem, i wraca do pełnego zwisu."),
        .latPulldown: GymText(
            "Side view. Seated at a lat pulldown machine, the figure pulls the bar down to the upper chest and lets it back up.",
            "Pohled z boku. Postava sedí u kladky na stahování, stáhne tyč k hornímu hrudníku a nechá ji vrátit nahoru.",
            "Seitenansicht. Am Latzug sitzend, zieht die Figur die Stange zur oberen Brust und lässt sie wieder nach oben gleiten.",
            "Vue de côté. Assise à une machine de tirage vertical, la silhouette tire la barre vers le haut de la poitrine puis la laisse remonter.",
            "Vista lateral. Sentada en la polea al pecho, la figura baja la barra hasta la parte alta del pecho y la deja subir.",
            "Widok z boku. Siedząc przy wyciągu górnym, postać ściąga drążek do górnej części klatki piersiowej i pozwala mu wrócić w górę."),
        .barbellRow: GymText(
            "Side view. Hinged forward with a flat back, the figure pulls the bar to the lower ribs and lowers it again.",
            "Pohled z boku. Postava je předkloněná s rovnými zády, přitáhne tyč ke spodním žebrům a zase ji spustí.",
            "Seitenansicht. Mit geradem Rücken nach vorn gebeugt, zieht die Figur die Stange zu den unteren Rippen und senkt sie wieder.",
            "Vue de côté. Penchée en avant, dos plat, la silhouette tire la barre vers les côtes basses puis la redescend.",
            "Vista lateral. Inclinada hacia delante con la espalda recta, la figura lleva la barra a las costillas inferiores y la baja de nuevo.",
            "Widok z boku. Pochylona z prostymi plecami postać przyciąga sztangę do dolnych żeber i znów ją opuszcza."),
        .dumbbellRow: GymText(
            "Side view. One hand rests on a bench; the other arm pulls a dumbbell to the hip and lowers it. The other side is offered too.",
            "Pohled z boku. Jedna ruka se opírá o lavici, druhá přitáhne činku k boku a spustí ji. Nabídnuta je i druhá strana.",
            "Seitenansicht. Eine Hand stützt sich auf der Bank, der andere Arm zieht eine Kurzhantel zur Hüfte und senkt sie. Die andere Seite gibt es auch.",
            "Vue de côté. Une main prend appui sur un banc, l'autre bras tire un haltère vers la hanche puis le redescend. L'autre côté est proposé aussi.",
            "Vista lateral. Una mano se apoya en un banco y el otro brazo lleva una mancuerna a la cadera y la baja. También se ofrece el otro lado.",
            "Widok z boku. Jedna dłoń opiera się na ławce, druga ręka przyciąga hantel do biodra i opuszcza go. Dostępna jest też druga strona."),
        .seatedCableRow: GymText(
            "Side view. Seated with the feet on a plate, the figure pulls the handle to the abdomen and lets it go forward again.",
            "Pohled z boku. Postava sedí s chodidly na opěrce, přitáhne madlo k břichu a zase ho nechá jet dopředu.",
            "Seitenansicht. Mit den Füßen an der Platte sitzend, zieht die Figur den Griff zum Bauch und lässt ihn wieder nach vorn.",
            "Vue de côté. Assise, les pieds sur la plaque, la silhouette tire la poignée vers le ventre puis la laisse repartir vers l'avant.",
            "Vista lateral. Sentada con los pies en la placa, la figura lleva el agarre al abdomen y lo deja ir de nuevo hacia delante.",
            "Widok z boku. Siedząc ze stopami na podnóżku, postać przyciąga uchwyt do brzucha i znów pozwala mu wrócić do przodu."),
        .invertedRow: GymText(
            "Side view. Lying under a low bar with the body straight, the figure pulls the chest up to the bar and lowers back.",
            "Pohled z boku. Postava leží pod nízkou tyčí s tělem v přímce, přitáhne hrudník k tyči a spustí se zpět.",
            "Seitenansicht. Unter einer niedrigen Stange liegend, den Körper gerade, zieht die Figur die Brust zur Stange und senkt sich wieder ab.",
            "Vue de côté. Allongée sous une barre basse, le corps droit, la silhouette tire la poitrine vers la barre puis redescend.",
            "Vista lateral. Tumbada bajo una barra baja con el cuerpo recto, la figura lleva el pecho a la barra y baja de nuevo.",
            "Widok z boku. Leżąc pod niskim drążkiem z prostym ciałem, postać przyciąga klatkę piersiową do drążka i opuszcza się z powrotem."),
    ]
}
