import AppCore
import SwiftUI

struct SummaryView: View {
    let report: SessionReport

    var body: some View {
        NavigationStack {
            List {
                Section("Movement") {
                    LabeledContent("Duration", value: Format.duration(report.duration))
                    LabeledContent("Distance", value: Format.kilometers(report.movement.meters))
                    LabeledContent("Top speed", value: Format.speedKmh(report.movement.topSpeed))
                    LabeledContent("Sprints", value: "\(report.movement.sprints.count)")
                }

                Section("Speed zones") {
                    ForEach(report.movement.zones, id: \.band.id) { zone in
                        LabeledContent(zone.band.title) {
                            Text("\(Format.duration(zone.seconds)) · \(Format.kilometers(zone.meters))")
                        }
                    }
                }

                if let heartRate = report.heartRate {
                    Section("Heart rate") {
                        LabeledContent("Average", value: Format.bpm(heartRate.average))
                        LabeledContent("Maximum", value: Format.bpm(heartRate.maximum))
                        ForEach(heartRate.zones, id: \.band.id) { zone in
                            LabeledContent(zone.band.title, value: Format.duration(zone.seconds))
                        }
                    }
                }
            }
            .navigationTitle("Football Buddy")
        }
    }
}
