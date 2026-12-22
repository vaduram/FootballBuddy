import Foundation

/// The texts of "Values from" (package D12b, decision P5), in the six app languages: the Settings row and its footer, the one
/// sentence where a comparison with a men's reference is left out, the standard speed limits of women's football as the speed
/// zones screen names them, and the one sentence about body mass over the menstrual cycle. The label asks which published values
/// the app starts from; no text explains or judges the choice. The limits of women's football come from professional football
/// (Gualtieri et al. 2023), and the texts say so.
public struct ValuesStrings: Sendable {
    public let title: String
    public let men: String
    public let women: String
    public let footer: String
    /// Where a comparison with a reference from men's football is left out: once per screen.
    public let noReference: String
    /// The explanation of the standard speed zones with the women's pair. Fast-running entry, sprint entry (numbers only).
    public let standardZonesWomen: @Sendable (String, String) -> String
    /// Under the morning body mass note when body measurements and the cycle mark are both on.
    public let cycleMass: String

    public static var current: ValuesStrings { strings(.current) }

    public static func strings(_ language: AppLanguage) -> ValuesStrings {
        switch language {
        case .en: .en
        case .cs: .cs
        case .de: .de
        case .fr: .fr
        case .es: .es
        case .pl: .pl
        }
    }

    public func name(_ values: ReferenceValues) -> String {
        switch values {
        case .men: men
        case .women: women
        }
    }

    static let en = ValuesStrings(
        title: "Values from",
        men: "Men's football",
        women: "Women's football",
        footer: "The app starts from these published values: the standard limits for fast running and sprints until it knows your own (men 19.8 and 25.2 km/h, women 19 and 23 km/h, both from professional football), the weighting of heart-rate load, and which references it compares you with. The choice stays on this iPhone and in your own backup.",
        noReference: "There is no reference from women's amateur football yet, so the app shows your own numbers.",
        standardZonesWomen: { "Standard limits for women's football: fast running from \($0) km/h, sprints from \($1) km/h. They come from professional football, so amateurs reach the top zones less often." },
        cycleMass: "Body mass also changes over the menstrual cycle, by about 0.3 kg on average."
    )

    static let cs = ValuesStrings(
        title: "Hodnoty z",
        men: "Mužský fotbal",
        women: "Ženský fotbal",
        footer: "Aplikace vychází z těchto zveřejněných hodnot: ze standardních mezí pro rychlý běh a sprint, dokud nezná tvoje vlastní (muži 19,8 a 25,2 km/h, ženy 19 a 23 km/h, obojí z profesionálního fotbalu), z váhy tepové zátěže a z toho, s jakými referencemi tě srovnává. Volba zůstává v tomto iPhonu a ve tvé vlastní záloze.",
        noReference: "Zatím neexistuje reference z amatérského ženského fotbalu, proto aplikace ukazuje tvoje vlastní čísla.",
        standardZonesWomen: { "Standardní meze ženského fotbalu: rychlý běh od \($0) km/h, sprint od \($1) km/h. Pocházejí z profesionálního fotbalu, takže v amatérském fotbale se horních zón dosahuje méně často." },
        cycleMass: "Hmotnost se během menstruačního cyklu také mění, v průměru asi o 0,3 kg."
    )

    static let de = ValuesStrings(
        title: "Werte aus",
        men: "Männerfußball",
        women: "Frauenfußball",
        footer: "Die App geht von diesen veröffentlichten Werten aus: den Standardgrenzen für schnelles Laufen und Sprints, bis sie deine eigenen kennt (Männer 19,8 und 25,2 km/h, Frauen 19 und 23 km/h, beide aus dem Profifußball), der Gewichtung der Herzfrequenzbelastung und den Referenzen, mit denen sie dich vergleicht. Die Wahl bleibt auf diesem iPhone und in deinem eigenen Backup.",
        noReference: "Es gibt noch keine Referenz aus dem Amateur-Frauenfußball, deshalb zeigt die App deine eigenen Zahlen.",
        standardZonesWomen: { "Standardgrenzen im Frauenfußball: schnelles Laufen ab \($0) km/h, Sprints ab \($1) km/h. Sie stammen aus dem Profifußball, Amateure erreichen die oberen Zonen daher seltener." },
        cycleMass: "Die Körpermasse ändert sich auch im Verlauf des Menstruationszyklus, im Durchschnitt um etwa 0,3 kg."
    )

    static let fr = ValuesStrings(
        title: "Valeurs issues du",
        men: "Football masculin",
        women: "Football féminin",
        footer: "L’app part de ces valeurs publiées : les limites standard de la course rapide et des sprints, tant qu’elle ne connaît pas les tiennes (hommes 19,8 et 25,2 km/h, femmes 19 et 23 km/h, toutes deux issues du football professionnel), la pondération de la charge cardiaque et les références avec lesquelles elle te compare. Le choix reste sur cet iPhone et dans ta propre sauvegarde.",
        noReference: "Il n’existe pas encore de référence issue du football amateur féminin, l’app te montre donc tes propres chiffres.",
        standardZonesWomen: { "Limites standard du football féminin : course rapide dès \($0) km/h, sprint dès \($1) km/h. Elles viennent du football professionnel, les amateurs atteignent donc moins souvent les zones hautes." },
        cycleMass: "La masse corporelle varie aussi au fil du cycle menstruel, d’environ 0,3 kg en moyenne."
    )

    static let es = ValuesStrings(
        title: "Valores del",
        men: "Fútbol masculino",
        women: "Fútbol femenino",
        footer: "La app parte de estos valores publicados: los límites estándar de carrera rápida y sprints hasta que conozca los tuyos (hombres 19,8 y 25,2 km/h, mujeres 19 y 23 km/h, ambos del fútbol profesional), la ponderación de la carga por frecuencia cardíaca y las referencias con las que te compara. La elección se queda en este iPhone y en tu propia copia de seguridad.",
        noReference: "Todavía no hay una referencia del fútbol amateur femenino, así que la app te muestra tus propios números.",
        standardZonesWomen: { "Límites estándar del fútbol femenino: carrera rápida desde \($0) km/h, sprint desde \($1) km/h. Vienen del fútbol profesional, así que los amateurs llegan menos a las zonas altas." },
        cycleMass: "La masa corporal también cambia a lo largo del ciclo menstrual, unos 0,3 kg de media."
    )

    static let pl = ValuesStrings(
        title: "Wartości z",
        men: "Piłka nożna mężczyzn",
        women: "Piłka nożna kobiet",
        footer: "Aplikacja wychodzi z tych opublikowanych wartości: standardowych progów szybkiego biegu i sprintu, dopóki nie zna twoich własnych (mężczyźni 19,8 i 25,2 km/h, kobiety 19 i 23 km/h, oba z piłki zawodowej), wagi obciążenia tętnem oraz tego, z jakimi odniesieniami cię porównuje. Wybór zostaje na tym iPhonie i w twojej własnej kopii zapasowej.",
        noReference: "Nie ma jeszcze odniesienia z amatorskiej piłki nożnej kobiet, więc aplikacja pokazuje twoje własne liczby.",
        standardZonesWomen: { "Standardowe progi piłki nożnej kobiet: szybki bieg od \($0) km/h, sprint od \($1) km/h. Pochodzą z piłki zawodowej, więc amatorzy rzadziej wchodzą w górne strefy." },
        cycleMass: "Masa ciała zmienia się też w trakcie cyklu miesiączkowego, średnio o około 0,3 kg."
    )
}
