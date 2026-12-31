@testable import AppCore
import Foundation
import Testing

/// The app's Xcode string catalogs (iOSApp, WatchApp, iOSWidgets, WatchComplication) are compiled only on macOS, so a dropped
/// language, a `new` state, a broken format specifier or a plural without its Czech or Polish class would reach a device unseen.
/// This reads the JSON on every platform. project.yml lists no languages (XcodeGen takes them from the catalogs), so the shipped
/// languages are the ones the catalogs use, and they must equal `AppLanguage`.
struct StringCatalogAuditTests {
    struct Entry {
        var catalog: String
        var key: String
        var source: [String: Any]
        var localizations: [String: [String: Any]]
        var translatable: Bool
    }

    struct Catalog {
        var name: String
        var sourceLanguage: String
        var entries: [Entry]
    }

    static let repoRoot: URL = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .deletingLastPathComponent().deletingLastPathComponent()

    /// Every `*.xcstrings` one folder below the repo root (the app, widget and watch targets).
    nonisolated(unsafe) static let catalogs: [Catalog] = {
        let manager = FileManager.default
        var result: [Catalog] = []
        let folders = ((try? manager.contentsOfDirectory(atPath: repoRoot.path)) ?? []).sorted()
        for folder in folders where !folder.hasPrefix(".") {
            let directory = repoRoot.appendingPathComponent(folder)
            for file in ((try? manager.contentsOfDirectory(atPath: directory.path)) ?? []).sorted() where file.hasSuffix(".xcstrings") {
                guard let data = manager.contents(atPath: directory.appendingPathComponent(file).path),
                      let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                      let strings = json["strings"] as? [String: [String: Any]] else { continue }
                let name = "\(folder)/\(file)"
                let entries = strings.keys.sorted().map { key -> Entry in
                    let value = strings[key] ?? [:]
                    return Entry(catalog: name, key: key, source: value,
                                 localizations: value["localizations"] as? [String: [String: Any]] ?? [:],
                                 translatable: (value["shouldTranslate"] as? Bool) ?? true)
                }
                result.append(Catalog(name: name, sourceLanguage: json["sourceLanguage"] as? String ?? "en", entries: entries))
            }
        }
        return result
    }()

    /// Keys that carry no words (units, letters, the app name, a CSV file name): Xcode keeps them as an empty entry and shows the key.
    static let literalKeys: Set<String> = [
        "iOSApp/Localizable.xcstrings: ",
        "iOSApp/Localizable.xcstrings: %@ km", "iOSApp/Localizable.xcstrings: %@ km/h", "iOSApp/Localizable.xcstrings: %@ s",
        "iOSApp/Localizable.xcstrings: %lld m", "iOSApp/Localizable.xcstrings: %lld ms", "iOSApp/Localizable.xcstrings: %lld s",
        "iOSApp/Localizable.xcstrings: %lld \u{00D7} %lld m",
        "iOSApp/Localizable.xcstrings: A", "iOSApp/Localizable.xcstrings: B", "iOSApp/Localizable.xcstrings: C",
        "iOSApp/Localizable.xcstrings: D", "iOSApp/Localizable.xcstrings: m", "iOSApp/Localizable.xcstrings: BETA",
        "iOSApp/Localizable.xcstrings: Apple Watch", "iOSApp/Localizable.xcstrings: Football Buddy",
        "iOSApp/Localizable.xcstrings: Football Buddy sessions.csv", "iOSApp/Localizable.xcstrings: RMSSD",
    ]

    /// One text with its plural class (`""` for a plain string unit).
    struct Text {
        var catalog: String
        var key: String
        var language: String
        var category: String
        var value: String
        var state: String
    }

    /// The texts of one localization: its string unit, or one per plural variant.
    static func texts(_ entry: Entry, _ language: String) -> [Text] {
        guard let localization = entry.localizations[language] else { return [] }
        func text(_ category: String, _ unit: [String: Any]?) -> Text {
            Text(catalog: entry.catalog, key: entry.key, language: language, category: category,
                 value: unit?["value"] as? String ?? "", state: unit?["state"] as? String ?? "")
        }
        var result: [Text] = []
        if let unit = localization["stringUnit"] as? [String: Any] { result.append(text("", unit)) }
        if let variations = localization["variations"] as? [String: Any],
           let plural = variations["plural"] as? [String: [String: Any]] {
            for category in plural.keys.sorted() { result.append(text(category, plural[category]?["stringUnit"] as? [String: Any])) }
        }
        return result
    }

    /// The source text: the source-language localization if the catalog has one (Info.plist keys), else the key itself.
    static func sourceTexts(_ catalog: Catalog, _ entry: Entry) -> [Text] {
        let own = texts(entry, catalog.sourceLanguage)
        if !own.isEmpty { return own }
        return [Text(catalog: entry.catalog, key: entry.key, language: catalog.sourceLanguage, category: "", value: entry.key, state: "translated")]
    }

    static func languages(_ catalog: Catalog) -> Set<String> {
        Set(catalog.entries.flatMap { $0.localizations.keys }).union([catalog.sourceLanguage])
    }

    static func isLiteral(_ entry: Entry) -> Bool {
        entry.localizations.isEmpty && entry.translatable && literalKeys.contains("\(entry.catalog): \(entry.key)")
    }

    static var translatedEntries: [(Catalog, Entry)] {
        catalogs.flatMap { catalog in catalog.entries.filter { $0.translatable && !isLiteral($0) }.map { (catalog, $0) } }
    }

    @Test func theFourTargetCatalogsAreFound() {
        let names = Set(Self.catalogs.map(\.name))
        for required in ["iOSApp/Localizable.xcstrings", "WatchApp/Localizable.xcstrings",
                         "iOSWidgets/Localizable.xcstrings", "WatchComplication/Localizable.xcstrings"] {
            #expect(names.contains(required), "\(required) was not read from \(Self.repoRoot.path)")
        }
        #expect(Self.catalogs.flatMap(\.entries).count > 500)
    }

    @Test func catalogsShipExactlyTheAppLanguages() {
        let app = Set(AppLanguage.allCases.map(\.rawValue))
        for catalog in Self.catalogs {
            #expect(catalog.sourceLanguage == "en", "\(catalog.name): source language")
            #expect(Self.languages(catalog) == app, "\(catalog.name) has \(Self.languages(catalog).sorted()), the app ships \(app.sorted())")
        }
    }

    @Test func everyKeyHasEveryLanguage() {
        var checked = 0
        for (catalog, entry) in Self.translatedEntries {
            for language in Self.languages(catalog).sorted() where language != catalog.sourceLanguage {
                checked += 1
                #expect(!Self.texts(entry, language).isEmpty, "\(catalog.name): \"\(entry.key)\" has no \(language)")
            }
        }
        #expect(checked > 3000, "the catalogs were not read")
    }

    @Test func emptyEntriesAreOnlyTheListedLiterals() {
        for catalog in Self.catalogs {
            for entry in catalog.entries where entry.localizations.isEmpty && entry.translatable {
                #expect(Self.literalKeys.contains("\(catalog.name): \(entry.key)"),
                        "\(catalog.name): \"\(entry.key)\" has no translations; translate it, mark it shouldTranslate false, or list it in literalKeys")
            }
        }
        for key in Self.literalKeys {
            let present = Self.catalogs.contains { catalog in catalog.entries.contains { "\(catalog.name): \($0.key)" == key && $0.localizations.isEmpty } }
            #expect(present, "literalKeys lists \(key), which is not an empty entry any more")
        }
    }

    @Test func noValueIsEmptyOrUnreviewed() {
        var checked = 0
        for (catalog, entry) in Self.translatedEntries {
            for language in Self.languages(catalog).sorted() {
                for text in Self.texts(entry, language) {
                    checked += 1
                    #expect(!text.value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                            "\(catalog.name): \"\(entry.key)\" \(language) \(text.category) is empty")
                    #expect(text.state == "translated",
                            "\(catalog.name): \"\(entry.key)\" \(language) \(text.category) is in state \"\(text.state)\"")
                }
            }
        }
        #expect(checked > 3000)
    }

    /// A format specifier as (argument position, length and conversion): `%1$@` -> (1, "@"), the second implicit `%lld` -> (2, "lld").
    static func specifiers(_ text: String) -> [String] {
        let pattern = #"%(?:(\d+)\$)?[-+ 0#]*\d*(?:\.\d+)?(hh|h|ll|l|z|q)?([@dDiuUxXoOfeEgGcCsSp%])"#
        guard let expression = try? NSRegularExpression(pattern: pattern) else { return [] }
        let ns = text as NSString
        var implicit = 0
        var result: [String] = []
        for match in expression.matches(in: text, range: NSRange(location: 0, length: ns.length)) {
            let conversion = ns.substring(with: match.range(at: 3))
            if conversion == "%" { continue }
            let length = match.range(at: 2).location == NSNotFound ? "" : ns.substring(with: match.range(at: 2))
            var position = 0
            if match.range(at: 1).location != NSNotFound { position = Int(ns.substring(with: match.range(at: 1))) ?? 0 } else { implicit += 1; position = implicit }
            result.append("\(position):\(length)\(conversion)")
        }
        return result.sorted()
    }

    @Test func formatSpecifiersMatchTheSourceInEveryTranslationAndVariant() {
        var checked = 0
        for (catalog, entry) in Self.translatedEntries {
            let source = Self.sourceTexts(catalog, entry)
            let sourceSpecifiers = source.map { Self.specifiers($0.value) }
            let reference = Set(sourceSpecifiers.flatMap { $0 })
            for language in Self.languages(catalog).sorted() where language != catalog.sourceLanguage {
                for text in Self.texts(entry, language) {
                    checked += 1
                    let own = Self.specifiers(text.value)
                    // A plural variant may drop the number in a form that implies it ("one" -> "a"), but never add or change one.
                    let allowed = reference
                    #expect(own.allSatisfy { allowed.contains($0) },
                            "\(catalog.name): \"\(entry.key)\" \(language) \(text.category) has \(own), the source has \(sourceSpecifiers)")
                    if text.category.isEmpty || source.count == 1 {
                        #expect(own == sourceSpecifiers.first, "\(catalog.name): \"\(entry.key)\" \(language) \(text.category) has \(own), the source has \(String(describing: sourceSpecifiers.first))")
                    }
                }
            }
        }
        #expect(checked > 3000)
    }

    /// Categories an integer count can reach: CLDR `one`/`other` for en, de, fr, es; Czech also `few`; Polish also `few` and `many`.
    /// Czech `many` is for fractions and French/Spanish `many` for millions, so a count never picks them, but Xcode writes them
    /// and the catalogs keep them filled.
    static let required: [String: Set<String>] = [
        "en": ["one", "other"], "de": ["one", "other"], "fr": ["one", "other"], "es": ["one", "other"],
        "cs": ["one", "few", "other"], "pl": ["one", "few", "many", "other"],
    ]

    /// Plural entries whose words do not change between two classes of that language (Czech "1/2 nadcházející", Polish "2 dni"/"5 dni").
    static let sharedWording: Set<String> = [
        "cs|%lld upcoming|one|few", "cs|%lld planned|one|few", "cs|%lld planned|one|other", "cs|%lld planned|few|other",
        "pl|%lld damaged sessions could not be read.|few|many", "pl|%lld days|few|many",
        "pl|%lld sessions could not be read and are not in the backup.|few|many",
        "de|%lld upcoming|one|other", "de|%lld planned|one|other", "en|%lld upcoming|one|other", "en|%lld planned|one|other",
    ]

    @Test func pluralEntriesHaveTheClassesEachLanguageNeeds() {
        var checked = 0
        for catalog in Self.catalogs {
            for entry in catalog.entries where entry.translatable {
                guard !Self.texts(entry, catalog.sourceLanguage).filter({ !$0.category.isEmpty }).isEmpty else { continue }
                for language in Self.languages(catalog).sorted() {
                    let variants = Dictionary(uniqueKeysWithValues: Self.texts(entry, language).map { ($0.category, $0.value) })
                    checked += 1
                    let needed = Self.required[language] ?? []
                    #expect(needed.isSubset(of: Set(variants.keys)),
                            "\(catalog.name): \"\(entry.key)\" \(language) lacks \(needed.subtracting(variants.keys).sorted())")
                    var pairs: [(String, String)] = []
                    switch language {
                    case "cs": pairs = [("one", "other"), ("few", "other"), ("one", "few")]
                    case "pl": pairs = [("one", "few"), ("few", "many"), ("one", "many")]
                    case "en", "de", "fr", "es": pairs = [("one", "other")]
                    default: break
                    }
                    for (a, b) in pairs where (language != "fr" && language != "es") || a != "one" || b != "other" {
                        guard let first = variants[a], let second = variants[b], first == second else { continue }
                        #expect(Self.sharedWording.contains("\(language)|\(entry.key)|\(a)|\(b)"),
                                "\(catalog.name): \"\(entry.key)\" \(language) reads the same for \(a) and \(b): \(first)")
                    }
                }
            }
        }
        #expect(checked > 50)
        for shared in Self.sharedWording {
            let parts = shared.split(separator: "|").map(String.init)
            let entry = Self.catalogs.flatMap(\.entries).first { $0.key == parts[1] }
            let variants = Dictionary(uniqueKeysWithValues: Self.texts(entry ?? Entry(catalog: "", key: "", source: [:], localizations: [:], translatable: true), parts[0]).map { ($0.category, $0.value) })
            #expect(variants[parts[2]] != nil && variants[parts[2]] == variants[parts[3]], "sharedWording lists \(shared), which differs now")
        }
    }

    @Test func aSourceWithPluralVariantsHasThemInEveryLanguage() {
        for (catalog, entry) in Self.translatedEntries {
            let sourcePlural = !Self.texts(entry, catalog.sourceLanguage).filter { !$0.category.isEmpty }.isEmpty
            for language in Self.languages(catalog).sorted() where language != catalog.sourceLanguage && !entry.localizations.isEmpty {
                let plural = !Self.texts(entry, language).filter { !$0.category.isEmpty }.isEmpty
                #expect(plural == sourcePlural, "\(catalog.name): \"\(entry.key)\" \(language) differs from the source in having plural variants")
            }
        }
    }
}
