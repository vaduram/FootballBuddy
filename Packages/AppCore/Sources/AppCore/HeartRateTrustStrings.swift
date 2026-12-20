import Foundation

/// The texts of the honest heart-rate display, in the six app languages: the muted minutes above 90 %, the coverage line
/// and the advice on wearing the watch. Kept apart from `Strings` so this work does not touch the shared tables.
/// Sources (research Dec 2026): the report's chapter 4.1, 5.1 and 6.2 row 10; notes 02 and 27.
public struct HeartRateTrustStrings: Sendable {
    public let whyTitle: String
    /// Under the muted tile of the minutes above 90 %: what is needed.
    public let minutesNeed: String
    /// Why the 90 % number is not shown.
    public let minutesWhy: String
    /// "Heart rate: 86 % of the time".
    public let coverage: @Sendable (Int) -> String
    /// The share while running fast, appended to `coverage`: "61 % while running fast".
    public let coverageFast: @Sendable (Int) -> String
    /// What the share means and what the app does with a gap.
    public let coverageWhy: String
    public let wearAdvice: String
    /// The reason for the wearing advice.
    public let wearWhy: String

    public static var current: HeartRateTrustStrings { strings(.current) }

    public static func strings(_ language: AppLanguage) -> HeartRateTrustStrings {
        switch language {
        case .en: .en
        case .cs: .cs
        case .de: .de
        case .fr: .fr
        case .es: .es
        case .pl: .pl
        }
    }

    /// "Heart rate: 86 % of the time · 61 % while running fast"; the second part only when it differs clearly.
    public func coverageLine(_ coverage: HeartRateCoverage) -> String {
        var line = self.coverage(coverage.percent)
        if coverage.showsFastShare, let fast = coverage.fastPercent { line += " · " + coverageFast(fast) }
        return line
    }

    static let en = HeartRateTrustStrings(
        whyTitle: "Why?",
        minutesNeed: "Needs a chest strap or an arm sensor, or a measured maximum heart rate.",
        minutesWhy: "The wrist sensor tends to drop out in the hardest moments, and the age estimate of your maximum can be off by up to ±20 beats. With both, the 90 % line would be drawn at random.",
        coverage: { "Heart rate: \($0) % of the time" },
        coverageFast: { "\($0) % while running fast" },
        coverageWhy: "The share of the playing time with a heart-rate reading. The wrist sensor holds back readings that movement has spoiled, so the gaps probably sit in the most intense moments. Time in a gap while you ran fast is not counted in any zone (the app's own rule), and the time in the top zones is probably understated.",
        wearAdvice: "Wear the watch snug but comfortable. With a tattoo on the wrist, use a chest strap or an arm sensor.",
        wearWhy: "Too loose and too tight both make the reading worse (a 2026 review of 21 studies), and Apple says tattoo ink can block the sensor's light."
    )

    static let cs = HeartRateTrustStrings(
        whyTitle: "Proč?",
        minutesNeed: "Chce to hrudní pás nebo pažní senzor, nebo změřený maximální tep.",
        minutesWhy: "Snímač na zápěstí vypadává spíš v nejtěžších chvílích a odhad tvého maxima z věku se může lišit až o ±20 tepů. S obojím by byla hranice 90 % vedená náhodně.",
        coverage: { "Tep: \($0) % času" },
        coverageFast: { "\($0) % při rychlém běhu" },
        coverageWhy: "Podíl hrací doby, kdy je k dispozici hodnota tepu. Snímač na zápěstí zadrží hodnoty, které pokazil pohyb, takže mezery jsou nejspíš v nejintenzivnějších chvílích. Čas v mezeře, kdy jsi běžel rychle, se nezapočítá do žádné zóny (vlastní pravidlo aplikace) a čas ve vysokých zónách je pravděpodobně podhodnocený.",
        wearAdvice: "Hodinky nos těsně, ale pohodlně. S tetováním na zápěstí použij hrudní pás nebo pažní senzor.",
        wearWhy: "Příliš volné i příliš těsné zhoršuje měření (přehled 21 studií z roku 2026) a Apple uvádí, že inkoust tetování může blokovat světlo snímače."
    )

    static let de = HeartRateTrustStrings(
        whyTitle: "Warum?",
        minutesNeed: "Dafür braucht es einen Brustgurt oder einen Armsensor oder eine gemessene maximale Herzfrequenz.",
        minutesWhy: "Der Sensor am Handgelenk fällt eher in den härtesten Momenten aus, und die Schätzung deines Maximums aus dem Alter kann um bis zu ±20 Schläge danebenliegen. Mit beidem wäre die 90-%-Linie zufällig gezogen.",
        coverage: { "Herzfrequenz: \($0) % der Zeit" },
        coverageFast: { "\($0) % beim schnellen Laufen" },
        coverageWhy: "Der Anteil der Spielzeit mit einem Herzfrequenzwert. Der Sensor am Handgelenk hält Werte zurück, die durch Bewegung gestört sind, deshalb liegen die Lücken wahrscheinlich in den intensivsten Momenten. Zeit in einer Lücke, in der du schnell gelaufen bist, zählt in keiner Zone (eigene Regel der App), und die Zeit in den oberen Zonen ist wahrscheinlich zu niedrig.",
        wearAdvice: "Trag die Uhr eng, aber bequem. Bei einem Tattoo am Handgelenk nimm einen Brustgurt oder einen Armsensor.",
        wearWhy: "Zu lose und zu fest verschlechtern beide die Messung (Übersichtsarbeit über 21 Studien, 2026), und Apple schreibt, dass Tattoo-Tinte das Licht des Sensors blockieren kann."
    )

    static let fr = HeartRateTrustStrings(
        whyTitle: "Pourquoi ?",
        minutesNeed: "Il faut une ceinture cardio ou un capteur de bras, ou une fréquence cardiaque maximale mesurée.",
        minutesWhy: "Le capteur du poignet décroche plutôt aux moments les plus durs, et l’estimation de ton maximum d’après l’âge peut se tromper jusqu’à ±20 battements. Avec les deux, la ligne des 90 % serait tracée au hasard.",
        coverage: { "Fréquence cardiaque : \($0) % du temps" },
        coverageFast: { "\($0) % en course rapide" },
        coverageWhy: "La part du temps de jeu avec une valeur de fréquence cardiaque. Le capteur du poignet retient les valeurs que le mouvement a faussées, donc les trous tombent probablement dans les moments les plus intenses. Le temps d’un trou pendant lequel tu as couru vite n’est compté dans aucune zone (règle propre à l’app), et le temps dans les zones hautes est probablement sous-estimé.",
        wearAdvice: "Porte la montre ajustée mais confortable. Avec un tatouage au poignet, utilise une ceinture cardio ou un capteur de bras.",
        wearWhy: "Trop lâche comme trop serré dégrade la mesure (revue de 21 études, 2026), et Apple indique que l’encre d’un tatouage peut bloquer la lumière du capteur."
    )

    static let es = HeartRateTrustStrings(
        whyTitle: "¿Por qué?",
        minutesNeed: "Hace falta una banda de pecho o un sensor de brazo, o una frecuencia cardiaca máxima medida.",
        minutesWhy: "El sensor de la muñeca tiende a perderse en los momentos más duros, y la estimación de tu máximo por la edad puede fallar hasta ±20 latidos. Con ambas cosas, la línea del 90 % se trazaría al azar.",
        coverage: { "Frecuencia cardiaca: \($0) % del tiempo" },
        coverageFast: { "\($0) % al correr rápido" },
        coverageWhy: "La parte del tiempo de juego con un valor de frecuencia cardiaca. El sensor de la muñeca retiene los valores que el movimiento ha alterado, así que los huecos caen probablemente en los momentos más intensos. El tiempo de un hueco en el que corriste rápido no cuenta en ninguna zona (regla propia de la app), y el tiempo en las zonas altas probablemente está subestimado.",
        wearAdvice: "Lleva el reloj ajustado pero cómodo. Con un tatuaje en la muñeca, usa una banda de pecho o un sensor de brazo.",
        wearWhy: "Demasiado flojo y demasiado apretado empeoran la medida (revisión de 21 estudios, 2026), y Apple dice que la tinta de un tatuaje puede bloquear la luz del sensor."
    )

    static let pl = HeartRateTrustStrings(
        whyTitle: "Dlaczego?",
        minutesNeed: "Potrzebny jest pas piersiowy lub czujnik na ramię albo zmierzone tętno maksymalne.",
        minutesWhy: "Czujnik na nadgarstku wypada raczej w najcięższych momentach, a oszacowanie twojego maksimum z wieku może się mylić nawet o ±20 uderzeń. Przy obu naraz granica 90 % byłaby wyznaczona losowo.",
        coverage: { "Tętno: \($0) % czasu" },
        coverageFast: { "\($0) % podczas szybkiego biegu" },
        coverageWhy: "Udział czasu gry, w którym jest odczyt tętna. Czujnik na nadgarstku wstrzymuje odczyty zakłócone ruchem, więc luki wypadają prawdopodobnie w najintensywniejszych momentach. Czas w luce podczas szybkiego biegu nie liczy się do żadnej strefy (własna reguła aplikacji), a czas w wysokich strefach jest prawdopodobnie zaniżony.",
        wearAdvice: "Noś zegarek ciasno, ale wygodnie. Przy tatuażu na nadgarstku użyj pasa piersiowego lub czujnika na ramię.",
        wearWhy: "Zbyt luźno i zbyt ciasno pogarszają pomiar (przegląd 21 badań z 2026), a Apple podaje, że tusz tatuażu może blokować światło czujnika."
    )
}
