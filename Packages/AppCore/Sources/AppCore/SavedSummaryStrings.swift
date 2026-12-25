/// Captions and praise of the watch's summary (`SavedSummary`).
public struct SavedSummaryStrings: Sendable {
    /// The word under the number of sprints.
    let sprints: @Sendable (Int) -> String
    let topSpeed, time, heartRate, pace, blocks, effort: String
    let fastestYet, longestSprintYet: String

    public static var current: SavedSummaryStrings { strings(.current) }

    public static func strings(_ language: AppLanguage) -> SavedSummaryStrings {
        switch language {
        case .en: .en
        case .cs: .cs
        case .de: .de
        case .fr: .fr
        case .es: .es
        case .pl: .pl
        }
    }

    public func praise(_ praise: SavedSummary.Praise, language: AppLanguage = .current) -> String {
        switch praise {
        case .topSpeed: fastestYet
        case .longestSprint: longestSprintYet
        case .goalReached: MyRunStrings.strings(language).goalReached
        case .planDone: L10n.guided(language).planDone
        }
    }

    /// The number as written and the word or unit that goes with it.
    public func text(_ figure: SavedSummary.Figure, language: AppLanguage = .current) -> (value: String, caption: String) {
        switch figure {
        case .distance(let meters): (Format.number(meters / 1000, digits: 2, language: language), "km")
        case .time(let seconds): (Format.duration(seconds), time)
        case .minutes(let minutes): ("\(minutes)", "min")
        case .sprints(let count): ("\(count)", sprints(count))
        case .topSpeed(let speed): (Format.number(speed * 3.6, digits: 1, language: language), topSpeed)
        case .heartRate(let bpm): ("\(Int(bpm.rounded()))", heartRate)
        case .pace(let seconds): (RunFormat.pace(secondsPerKilometer: seconds), pace)
        case .blocks(let done, let total): ("\(done)/\(total)", blocks)
        case .effort(let effort): ("\(effort)/10", self.effort)
        }
    }

    static let en = SavedSummaryStrings(
        sprints: { simplePlural($0, "sprint", "sprints") }, topSpeed: "top km/h", time: "time", heartRate: "avg bpm",
        pace: "/km", blocks: "blocks", effort: "effort", fastestYet: "Your fastest yet",
        longestSprintYet: "Your longest sprint yet")
    static let cs = SavedSummaryStrings(
        sprints: { czechPlural($0, one: "sprint", few: "sprinty", many: "sprintů") }, topSpeed: "km/h nejvíc", time: "čas",
        heartRate: "tep průměr", pace: "/km", blocks: "bloky", effort: "námaha", fastestYet: "Rychleji než kdy dřív",
        longestSprintYet: "Tvůj nejdelší sprint")
    static let de = SavedSummaryStrings(
        sprints: { simplePlural($0, "Sprint", "Sprints") }, topSpeed: "km/h max.", time: "Zeit", heartRate: "Ø Puls",
        pace: "/km", blocks: "Blöcke", effort: "Anstrengung", fastestYet: "So schnell wie nie",
        longestSprintYet: "Dein längster Sprint")
    static let fr = SavedSummaryStrings(
        sprints: { frenchPlural($0, "sprint", "sprints") }, topSpeed: "km/h max", time: "temps", heartRate: "FC moy.",
        pace: "/km", blocks: "blocs", effort: "effort", fastestYet: "Ta meilleure vitesse",
        longestSprintYet: "Ton plus long sprint")
    static let es = SavedSummaryStrings(
        sprints: { simplePlural($0, "sprint", "sprints") }, topSpeed: "km/h máx.", time: "tiempo", heartRate: "ppm media",
        pace: "/km", blocks: "bloques", effort: "esfuerzo", fastestYet: "Tu mejor velocidad",
        longestSprintYet: "Tu sprint más largo")
    static let pl = SavedSummaryStrings(
        sprints: { slavicPlural($0, one: "sprint", few: "sprinty", many: "sprintów") }, topSpeed: "km/h maks.", time: "czas",
        heartRate: "śr. tętno", pace: "/km", blocks: "bloki", effort: "wysiłek", fastestYet: "Najszybciej w historii",
        longestSprintYet: "Twój najdłuższy sprint")
}
