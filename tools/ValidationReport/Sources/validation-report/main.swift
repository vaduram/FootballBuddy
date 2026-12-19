import AppCore
import Foundation
import ValidationReportKit

let usage = """
validation-report <file> [options]

  <file>              a .footballbuddy backup (Settings > Backup) or one session file
  --list              list the sessions of the file and stop
  --session <n|id>    session: its number from --list or the start of its id (default: the newest)
  --blocks <file>     the blocks file (kind,label,start,end,known_m,hand_s); see docs/VALIDATION_DAY.md
  --max-hr <bpm>      maximum heart rate, for the minutes above 85 and 90 percent
  --compare <file>    a second backup or session file (other watch, chest strap) to compare heart rate with
  --compare-session <n|id>
  --tz <identifier>   time zone of the clock times (@HH:MM:SS) in the blocks file (default: this computer's)
  --out <folder>      where to write report.txt, locations.csv and heartrate.csv (default: ./validation-out)

The tool reads local files and writes local files. It uses no network.
"""

func fail(_ message: String) -> Never {
    FileHandle.standardError.write(Data((message + "\n").utf8))
    exit(2)
}

nonisolated(unsafe) var arguments = Array(CommandLine.arguments.dropFirst())
if arguments.isEmpty || arguments.contains("--help") || arguments.contains("-h") {
    print(usage)
    exit(arguments.isEmpty ? 2 : 0)
}

var file: String?
var selector: String?
var blocksFile: String?
var maxHeartRate: Double?
var compareFile: String?
var compareSelector: String?
var timeZoneName: String?
var outFolder = "validation-out"
var listOnly = false

func value(for option: String) -> String {
    guard !arguments.isEmpty else { fail("\(option) needs a value.\n\n\(usage)") }
    return arguments.removeFirst()
}

while !arguments.isEmpty {
    let argument = arguments.removeFirst()
    switch argument {
    case "--list": listOnly = true
    case "--session": selector = value(for: argument)
    case "--blocks": blocksFile = value(for: argument)
    case "--max-hr":
        guard let bpm = Double(value(for: argument)), bpm > 100, bpm < 250 else { fail("--max-hr needs a number between 100 and 250.") }
        maxHeartRate = bpm
    case "--compare": compareFile = value(for: argument)
    case "--compare-session": compareSelector = value(for: argument)
    case "--tz": timeZoneName = value(for: argument)
    case "--out": outFolder = value(for: argument)
    default:
        if argument.hasPrefix("--") { fail("Unknown option \(argument).\n\n\(usage)") }
        guard file == nil else { fail("Only one input file; got a second: \(argument).") }
        file = argument
    }
}

guard let file else { fail(usage) }

do {
    let loaded = try SessionSource.load(URL(fileURLWithPath: file))
    if loaded.skipped > 0 { FileHandle.standardError.write(Data("Warning: \(loaded.skipped) entries of the file could not be read and were skipped.\n".utf8)) }
    if listOnly {
        print(SessionSource.listing(loaded.sessions))
        exit(0)
    }
    let (index, record) = try SessionSource.choose(loaded.sessions, selector: selector)

    var timeZone = TimeZone.current
    if let timeZoneName {
        guard let zone = TimeZone(identifier: timeZoneName) else { fail("Unknown time zone \(timeZoneName).") }
        timeZone = zone
    }
    var blocks: [Block] = []
    if let blocksFile {
        guard let text = try? String(contentsOfFile: blocksFile, encoding: .utf8) else { fail("Cannot read the blocks file \(blocksFile).") }
        blocks = try BlockFile.parse(text, sessionStart: record.startDate, timeZone: timeZone)
    }
    var other: SessionRecord?
    if let compareFile {
        other = try SessionSource.choose(try SessionSource.load(URL(fileURLWithPath: compareFile)).sessions, selector: compareSelector).record
    }

    let folder = URL(fileURLWithPath: outFolder, isDirectory: true)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    let report = ReportBuilder.make(index: index, record: record, blocks: blocks,
                                    options: ReportOptions(maxHeartRate: maxHeartRate, timeZone: timeZone, compare: other))
    try report.write(to: folder.appendingPathComponent("report.txt"), atomically: true, encoding: .utf8)
    try CsvExport.locations(record).write(to: folder.appendingPathComponent("locations.csv"), atomically: true, encoding: .utf8)
    try CsvExport.heartRates(record).write(to: folder.appendingPathComponent("heartrate.csv"), atomically: true, encoding: .utf8)
    print("Session \(index) of \(loaded.sessions.count): \(record.locations.count) fixes, \(record.heartRates.count) heart-rate samples.")
    print("Written to \(folder.path): report.txt, locations.csv, heartrate.csv")
} catch {
    fail("\(error)")
}
