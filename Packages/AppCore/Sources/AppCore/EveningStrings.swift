import Foundation

/// The texts of the evening marks and the cycle mark, in the six app languages: the check-in row, the two Settings switches
/// and the "affected" sentences under the HRV and the resting heart rate. Kept apart from `ReadinessStrings` so this work
/// does not touch the shared tables. Sources: docs/research/algorithms/READINESS.md section 3.10 (package D2, decisions C25,
/// P63 and Q6). The cycle texts assume nothing about who the player is.
public struct EveningStrings: Sendable {
    public let eveningTitle: String
    /// Under the row and the cycle tap: where the answers stay.
    public let eveningNote: String
    public let coldWater: String
    public let coldWaterHint: String
    public let sauna: String
    public let noneOfThese: String
    /// The one cycle tap in the check-in.
    public let cycleTap: String
    public let cycleNote: String
    public let eveningSwitch: String
    public let eveningSwitchFooter: String
    public let cycleSwitch: String
    public let cycleSwitchFooter: String
    /// The word beside the HRV and the resting heart rate on a marked morning.
    public let affectedTag: String
    public let sentenceColdWater: String
    /// The same mark under the resting heart rate.
    public let sentenceColdWaterResting: String
    public let sentenceAlcohol: String
    public let sentenceCycle: String
    public let markColdWater: String
    public let markAlcohol: String
    public let markCycle: String
    /// An evening match and marks other than alcohol alone: both named, no verdict which one it was. The argument is the list.
    public let eveningMatchWithMarks: @Sendable (String) -> String
    /// The guard: the marked mornings are so many that leaving them out would leave too few days for the usual values.
    public let guardNote: String
    public let shownSauna: String
    public let shownLateCaffeine: String
    /// "Yesterday: sauna, late caffeine." The argument is the list.
    public let yesterdayLine: @Sendable (String) -> String

    public static var current: EveningStrings { strings(.current) }

    public static func strings(_ language: AppLanguage) -> EveningStrings {
        switch language {
        case .en: .en
        case .cs: .cs
        case .de: .de
        case .fr: .fr
        case .es: .es
        case .pl: .pl
        }
    }

    func sentence(_ mark: EveningMark, resting: Bool = false) -> String {
        switch mark {
        case .coldWater: resting ? sentenceColdWaterResting : sentenceColdWater
        case .alcohol: sentenceAlcohol
        case .cycle: sentenceCycle
        }
    }

    func name(_ mark: EveningMark) -> String {
        switch mark {
        case .coldWater: markColdWater
        case .alcohol: markAlcohol
        case .cycle: markCycle
        }
    }

    static let en = EveningStrings(
        eveningTitle: "Yesterday evening",
        eveningNote: "Optional. Stays on your iPhone and in your own backups, never sent anywhere.",
        coldWater: "Cold water",
        coldWaterHint: "Ice bath, cold tub or cold plunge. A cold shower is not meant.",
        sauna: "Sauna",
        noneOfThese: "None of these",
        cycleTap: "My cycle affects me today",
        cycleNote: "Optional. Only this tap is saved: no dates, no phase, no prediction. Stays on your iPhone and in your own backups, never sent anywhere.",
        eveningSwitch: "Yesterday evening: cold water and sauna",
        eveningSwitchFooter: "Adds a row to the morning check-in. After cold water, or after alcohol if the alcohol question is on, the night's HRV and resting heart rate are shown as affected, without a colour, and do not decide the light that morning. Sauna is only shown. The answers stay on your iPhone and in your own backups and are never sent anywhere.",
        cycleSwitch: "Cycle mark",
        cycleSwitchFooter: "Only for those who have a menstrual cycle. Adds one optional tap to the morning check-in: it marks the day, and the night's HRV and resting heart rate are shown as affected. Nothing else is kept: no dates, no phase, no prediction, nothing read from Health. The tap stays on your iPhone and in your own backups and is never sent anywhere.",
        affectedTag: "Affected",
        sentenceColdWater: "Cold water in the evening can move the night's HRV up or down. It says little about your recovery today.",
        sentenceColdWaterResting: "Cold water yesterday evening: the resting heart rate and the HRV are shown without a verdict today.",
        sentenceAlcohol: "After alcohol the heart rate tends to be higher and the HRV lower.",
        sentenceCycle: "HRV and resting heart rate shift during the cycle. Today they are shown without a verdict.",
        markColdWater: "cold water",
        markAlcohol: "alcohol",
        markCycle: "the cycle mark",
        eveningMatchWithMarks: { "Yesterday was an evening match. Also marked: \($0). Each of them can move the night's heart rate and HRV, so last night's numbers cannot say which it was; they are shown without a verdict." },
        guardNote: "This morning is marked, but it is how many of your mornings look: leaving them out would leave too few days for your usual values. So \u{201C}affected\u{201D} is not applied and the light works as before.",
        shownSauna: "sauna",
        shownLateCaffeine: "late caffeine",
        yesterdayLine: { "Yesterday: \($0)." }
    )

    static let cs = EveningStrings(
        eveningTitle: "Včera večer",
        eveningNote: "Volitelné. Zůstává v tvém iPhonu a ve tvých zálohách, nikam se neposílá.",
        coldWater: "Studená voda",
        coldWaterHint: "Ledová lázeň, studená vana nebo ponor do studené vody. Studená sprcha se nepočítá.",
        sauna: "Sauna",
        noneOfThese: "Nic z toho",
        cycleTap: "Můj cyklus mě dnes ovlivňuje",
        cycleNote: "Volitelné. Ukládá se jen toto klepnutí: žádná data, žádná fáze, žádný odhad. Zůstává v tvém iPhonu a ve tvých zálohách, nikam se neposílá.",
        eveningSwitch: "Včera večer: studená voda a sauna",
        eveningSwitchFooter: "Přidá do ranního dotazníku řádek. Po studené vodě (nebo po alkoholu, je-li otázka na alkohol zapnutá) se noční HRV a klidový tep ukážou jako ovlivněné, bez barvy, a o ranním semaforu nerozhodují. Sauna se jen zobrazí. Odpovědi zůstávají v tvém iPhonu a ve tvých zálohách a nikam se neposílají.",
        cycleSwitch: "Značka cyklu",
        cycleSwitchFooter: "Jen pro toho, kdo menstruační cyklus má. Přidá do ranního dotazníku jedno volitelné klepnutí: den označí a noční HRV s klidovým tepem se ukážou jako ovlivněné. Nic dalšího se neukládá: žádná data, žádná fáze, žádný odhad, nic ze Zdraví. Klepnutí zůstává v tvém iPhonu a ve tvých zálohách a nikam se neposílá.",
        affectedTag: "Ovlivněno",
        sentenceColdWater: "Studená voda večer může noční HRV posunout nahoru i dolů. O tvém dnešním zotavení říká málo.",
        sentenceColdWaterResting: "Včera večer studená voda: klidový tep a HRV se dnes ukazují bez hodnocení.",
        sentenceAlcohol: "Po alkoholu bývá tep vyšší a HRV nižší.",
        sentenceCycle: "HRV a klidový tep se během cyklu mění. Dnes se ukazují bez hodnocení.",
        markColdWater: "studená voda",
        markAlcohol: "alkohol",
        markCycle: "značka cyklu",
        eveningMatchWithMarks: { "Včera byl večerní zápas. Zapsáno je i: \($0). Každé z toho může posunout noční tep a HRV, takže z čísel poslední noci nepoznáš, které to bylo; ukazují se bez hodnocení." },
        guardNote: "Dnešní ráno je označené, ale takových rán máš hodně: po jejich vynechání by zbylo málo dní pro tvé obvyklé hodnoty. „Ovlivněno“ se proto nepoužije a semafor funguje jako dřív.",
        shownSauna: "sauna",
        shownLateCaffeine: "pozdní kofein",
        yesterdayLine: { "Včera: \($0)." }
    )

    static let de = EveningStrings(
        eveningTitle: "Gestern Abend",
        eveningNote: "Optional. Bleibt auf deinem iPhone und in deinen eigenen Backups, wird nirgendwohin gesendet.",
        coldWater: "Kaltes Wasser",
        coldWaterHint: "Eisbad, kalte Wanne oder Tauchen in kaltem Wasser. Eine kalte Dusche ist nicht gemeint.",
        sauna: "Sauna",
        noneOfThese: "Nichts davon",
        cycleTap: "Mein Zyklus beeinflusst mich heute",
        cycleNote: "Optional. Gespeichert wird nur dieses Antippen: keine Daten, keine Phase, keine Vorhersage. Bleibt auf deinem iPhone und in deinen eigenen Backups, wird nirgendwohin gesendet.",
        eveningSwitch: "Gestern Abend: kaltes Wasser und Sauna",
        eveningSwitchFooter: "Fügt dem Morgen-Check-in eine Zeile hinzu. Nach kaltem Wasser (oder nach Alkohol, wenn die Alkoholfrage an ist) werden die nächtliche HRV und der Ruhepuls als beeinflusst gezeigt, ohne Farbe, und entscheiden an diesem Morgen nicht über die Ampel. Sauna wird nur angezeigt. Die Antworten bleiben auf deinem iPhone und in deinen eigenen Backups und werden nirgendwohin gesendet.",
        cycleSwitch: "Zyklus-Markierung",
        cycleSwitchFooter: "Nur für Menschen mit Menstruationszyklus. Fügt dem Morgen-Check-in ein optionales Antippen hinzu: Es markiert den Tag, und die nächtliche HRV und der Ruhepuls werden als beeinflusst gezeigt. Sonst wird nichts gespeichert: keine Daten, keine Phase, keine Vorhersage, nichts aus Health. Das Antippen bleibt auf deinem iPhone und in deinen eigenen Backups und wird nirgendwohin gesendet.",
        affectedTag: "Beeinflusst",
        sentenceColdWater: "Kaltes Wasser am Abend kann die nächtliche HRV nach oben oder unten verschieben. Über deine Erholung heute sagt es wenig.",
        sentenceColdWaterResting: "Gestern Abend kaltes Wasser: Ruhepuls und HRV werden heute ohne Urteil gezeigt.",
        sentenceAlcohol: "Nach Alkohol sind der Puls meist höher und die HRV niedriger.",
        sentenceCycle: "HRV und Ruhepuls verschieben sich im Verlauf des Zyklus. Heute werden sie ohne Urteil gezeigt.",
        markColdWater: "kaltes Wasser",
        markAlcohol: "Alkohol",
        markCycle: "Zyklus-Markierung",
        eveningMatchWithMarks: { "Gestern war ein Abendspiel. Zusätzlich eingetragen: \($0). Jedes davon kann Puls und HRV der Nacht verschieben, deshalb sagen die Zahlen der letzten Nacht nicht, was es war; sie werden ohne Urteil gezeigt." },
        guardNote: "Dieser Morgen ist markiert, aber so sehen viele deiner Morgen aus: Würden sie weggelassen, blieben zu wenige Tage für deine üblichen Werte. Darum wird „beeinflusst“ nicht angewendet, und die Ampel arbeitet wie bisher.",
        shownSauna: "Sauna",
        shownLateCaffeine: "spätes Koffein",
        yesterdayLine: { "Gestern: \($0)." }
    )

    static let fr = EveningStrings(
        eveningTitle: "Hier soir",
        eveningNote: "Facultatif. Reste sur ton iPhone et dans tes propres sauvegardes, n’est envoyé nulle part.",
        coldWater: "Eau froide",
        coldWaterHint: "Bain de glace, bac d’eau froide ou immersion en eau froide. Une douche froide n’est pas concernée.",
        sauna: "Sauna",
        noneOfThese: "Rien de tout ça",
        cycleTap: "Mon cycle m’influence aujourd’hui",
        cycleNote: "Facultatif. Seul ce geste est enregistré : pas de dates, pas de phase, pas de prévision. Reste sur ton iPhone et dans tes propres sauvegardes, n’est envoyé nulle part.",
        eveningSwitch: "Hier soir : eau froide et sauna",
        eveningSwitchFooter: "Ajoute une ligne au bilan du matin. Après de l’eau froide (ou de l’alcool, si la question sur l’alcool est activée), la VFC de la nuit et la fréquence cardiaque au repos sont indiquées comme influencées, sans couleur, et ne décident pas du feu ce matin-là. Le sauna est seulement affiché. Les réponses restent sur ton iPhone et dans tes propres sauvegardes et ne sont envoyées nulle part.",
        cycleSwitch: "Repère du cycle",
        cycleSwitchFooter: "Seulement pour les personnes qui ont un cycle menstruel. Ajoute un geste facultatif au bilan du matin : il marque la journée, et la VFC de la nuit et la fréquence cardiaque au repos sont indiquées comme influencées. Rien d’autre n’est enregistré : pas de dates, pas de phase, pas de prévision, rien lu dans Santé. Le geste reste sur ton iPhone et dans tes propres sauvegardes et n’est envoyé nulle part.",
        affectedTag: "Influencé",
        sentenceColdWater: "L’eau froide le soir peut déplacer la VFC de la nuit vers le haut ou vers le bas. Elle dit peu de choses sur ta récupération d’aujourd’hui.",
        sentenceColdWaterResting: "Eau froide hier soir : la fréquence cardiaque au repos et la VFC sont affichées aujourd’hui sans verdict.",
        sentenceAlcohol: "Après l’alcool, la fréquence cardiaque tend à être plus haute et la VFC plus basse.",
        sentenceCycle: "La VFC et la fréquence cardiaque au repos varient au cours du cycle. Aujourd’hui, elles sont affichées sans verdict.",
        markColdWater: "eau froide",
        markAlcohol: "alcool",
        markCycle: "repère du cycle",
        eveningMatchWithMarks: { "Hier, il y avait un match du soir. Aussi noté : \($0). Chacun peut déplacer la fréquence cardiaque et la VFC de la nuit ; les chiffres de la nuit dernière ne disent donc pas lequel c’était, et ils sont affichés sans verdict." },
        guardNote: "Ce matin est marqué, mais beaucoup de tes matins sont ainsi : les écarter laisserait trop peu de jours pour tes valeurs habituelles. « Influencé » n’est donc pas appliqué et le feu fonctionne comme avant.",
        shownSauna: "sauna",
        shownLateCaffeine: "caféine tardive",
        yesterdayLine: { "Hier : \($0)." }
    )

    static let es = EveningStrings(
        eveningTitle: "Anoche",
        eveningNote: "Opcional. Se queda en tu iPhone y en tus propias copias de seguridad, no se envía a ningún sitio.",
        coldWater: "Agua fría",
        coldWaterHint: "Baño de hielo, bañera fría o inmersión en agua fría. No se refiere a una ducha fría.",
        sauna: "Sauna",
        noneOfThese: "Nada de esto",
        cycleTap: "Mi ciclo me afecta hoy",
        cycleNote: "Opcional. Solo se guarda este toque: sin fechas, sin fase, sin predicción. Se queda en tu iPhone y en tus propias copias de seguridad, no se envía a ningún sitio.",
        eveningSwitch: "Anoche: agua fría y sauna",
        eveningSwitchFooter: "Añade una fila al registro de la mañana. Tras agua fría (o tras alcohol, si la pregunta sobre el alcohol está activada), la VFC de la noche y el pulso en reposo se muestran como afectados, sin color, y no deciden el semáforo de esa mañana. La sauna solo se muestra. Las respuestas se quedan en tu iPhone y en tus propias copias de seguridad y no se envían a ningún sitio.",
        cycleSwitch: "Marca del ciclo",
        cycleSwitchFooter: "Solo para quien tiene ciclo menstrual. Añade un toque opcional al registro de la mañana: marca el día, y la VFC de la noche y el pulso en reposo se muestran como afectados. No se guarda nada más: sin fechas, sin fase, sin predicción, nada leído de Salud. El toque se queda en tu iPhone y en tus propias copias de seguridad y no se envía a ningún sitio.",
        affectedTag: "Afectado",
        sentenceColdWater: "El agua fría por la noche puede mover la VFC de la noche hacia arriba o hacia abajo. Dice poco sobre tu recuperación de hoy.",
        sentenceColdWaterResting: "Agua fría ayer por la noche: el pulso en reposo y la VFC se muestran hoy sin veredicto.",
        sentenceAlcohol: "Después del alcohol el pulso suele ser más alto y la VFC más baja.",
        sentenceCycle: "La VFC y el pulso en reposo cambian a lo largo del ciclo. Hoy se muestran sin veredicto.",
        markColdWater: "agua fría",
        markAlcohol: "alcohol",
        markCycle: "marca del ciclo",
        eveningMatchWithMarks: { "Ayer hubo un partido nocturno. También anotado: \($0). Cada uno puede mover el pulso y la VFC de la noche, así que los números de anoche no dicen cuál fue; se muestran sin veredicto." },
        guardNote: "Esta mañana está marcada, pero así son muchas de tus mañanas: dejarlas fuera dejaría muy pocos días para tus valores habituales. Por eso «afectado» no se aplica y el semáforo funciona como antes.",
        shownSauna: "sauna",
        shownLateCaffeine: "cafeína tardía",
        yesterdayLine: { "Ayer: \($0)." }
    )

    static let pl = EveningStrings(
        eveningTitle: "Wczoraj wieczorem",
        eveningNote: "Opcjonalne. Zostaje na twoim iPhonie i w twoich kopiach zapasowych, nigdzie nie jest wysyłane.",
        coldWater: "Zimna woda",
        coldWaterHint: "Kąpiel lodowa, zimna wanna lub zanurzenie w zimnej wodzie. Zimny prysznic nie jest tu brany pod uwagę.",
        sauna: "Sauna",
        noneOfThese: "Nic z tych",
        cycleTap: "Mój cykl wpływa dziś na mnie",
        cycleNote: "Opcjonalne. Zapisywane jest tylko to stuknięcie: bez dat, bez fazy, bez prognozy. Zostaje na twoim iPhonie i w twoich kopiach zapasowych, nigdzie nie jest wysyłane.",
        eveningSwitch: "Wczoraj wieczorem: zimna woda i sauna",
        eveningSwitchFooter: "Dodaje wiersz do porannej ankiety. Po zimnej wodzie (albo po alkoholu, jeśli pytanie o alkohol jest włączone) nocne HRV i tętno spoczynkowe są pokazane jako zmienione, bez koloru, i nie decydują o porannym świetle. Sauna jest tylko pokazywana. Odpowiedzi zostają na twoim iPhonie i w twoich kopiach zapasowych i nigdzie nie są wysyłane.",
        cycleSwitch: "Znacznik cyklu",
        cycleSwitchFooter: "Tylko dla osób, które mają cykl menstruacyjny. Dodaje do porannej ankiety jedno opcjonalne stuknięcie: oznacza dzień, a nocne HRV i tętno spoczynkowe są pokazane jako zmienione. Nic więcej nie jest zapisywane: bez dat, bez fazy, bez prognozy, nic z aplikacji Zdrowie. Stuknięcie zostaje na twoim iPhonie i w twoich kopiach zapasowych i nigdzie nie jest wysyłane.",
        affectedTag: "Zmienione",
        sentenceColdWater: "Zimna woda wieczorem może przesunąć nocne HRV w górę lub w dół. Mało mówi o twojej dzisiejszej regeneracji.",
        sentenceColdWaterResting: "Wczoraj wieczorem zimna woda: tętno spoczynkowe i HRV są dziś pokazane bez oceny.",
        sentenceAlcohol: "Po alkoholu tętno bywa wyższe, a HRV niższe.",
        sentenceCycle: "HRV i tętno spoczynkowe zmieniają się w trakcie cyklu. Dziś są pokazane bez oceny.",
        markColdWater: "zimna woda",
        markAlcohol: "alkohol",
        markCycle: "znacznik cyklu",
        eveningMatchWithMarks: { "Wczoraj był wieczorny mecz. Zapisano też: \($0). Każde z nich może przesunąć nocne tętno i HRV, więc liczby z ostatniej nocy nie mówią, co to było; są pokazane bez oceny." },
        guardNote: "Ten poranek jest oznaczony, ale tak wygląda wiele twoich poranków: pominięcie ich zostawiłoby za mało dni na twoje zwykłe wartości. Dlatego „zmienione” nie jest stosowane i światło działa jak dotąd.",
        shownSauna: "sauna",
        shownLateCaffeine: "późna kofeina",
        yesterdayLine: { "Wczoraj: \($0)." }
    )
}
