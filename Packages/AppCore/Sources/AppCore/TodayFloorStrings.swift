import Foundation

/// The headings of Today's three floors and the row the day's plan waits in.
public struct TodayFloorStrings: Sendable {
    public let now: String
    public let state: String
    public let later: String
    public let plan: String
    public let done: String

    public static var current: TodayFloorStrings { strings(.current) }

    public static func strings(_ language: AppLanguage) -> TodayFloorStrings {
        switch language {
        case .en: TodayFloorStrings(now: "Now", state: "How you are", later: "Later", plan: "Plan for today", done: "Done")
        case .cs: TodayFloorStrings(now: "Teď", state: "Jak na tom jsi", later: "Později", plan: "Plán na dnešek", done: "Hotovo")
        case .de: TodayFloorStrings(now: "Jetzt", state: "Wie es dir geht", later: "Später", plan: "Plan für heute", done: "Erledigt")
        case .fr: TodayFloorStrings(now: "Maintenant", state: "Ton état", later: "Plus tard", plan: "Plan du jour", done: "Fait")
        case .es: TodayFloorStrings(now: "Ahora", state: "Cómo estás", later: "Más tarde", plan: "Plan de hoy", done: "Hecho")
        case .pl: TodayFloorStrings(now: "Teraz", state: "Jak się masz", later: "Później", plan: "Plan na dziś", done: "Gotowe")
        }
    }
}
