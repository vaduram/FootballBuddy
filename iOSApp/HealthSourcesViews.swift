import AppCore
import SwiftUI

/// Settings → Health data sources: which device's sleep and resting heart rate Football Buddy uses.
struct HealthSourcesView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        List {
            sourceSection(
                title: "Sleep",
                usage: model.sleepSourceUsage,
                countText: { count in Text("\(count) nights") },
                choice: Binding(
                    get: { model.settings.sleepSource },
                    set: { value in
                        model.update { $0.sleepSource = value }
                        model.applyHealthSources()
                    }
                )
            )
            sourceSection(
                title: "Resting heart rate",
                usage: model.restingSourceUsage,
                countText: { count in Text("\(count) days") },
                choice: Binding(
                    get: { model.settings.restingHeartRateSource },
                    set: { value in
                        model.update { $0.restingHeartRateSource = value }
                        model.applyHealthSources()
                    }
                )
            )
        }
        .scrollContentBackground(.hidden)
        .background(Theme.background)
        .navigationTitle("Health data sources")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                InfoTextButton(title: String(localized: "Health data sources"), lines: explanations)
            }
        }
    }

    private var explanations: [String] {
        [
            String(localized: "Sleep") + ": " + String(localized: "Automatic takes the most complete night from any device, so nights you slept with a ring still count. Apple Watch wins when two devices agree within 10 minutes. Devices are never added together."),
            String(localized: "Resting heart rate") + ": " + String(localized: "Automatic prefers Apple Watch, then the device that recorded the most days. One device per day."),
            String(localized: "A ring or another watch shows up here once its app writes to Apple Health (in that app's settings, allow Apple Health). Heart rate variability from other devices is not used: readiness compares only the morning strap measurement."),
            String(localized: "HRV, breathing, wrist temperature and blood oxygen are read from Apple Health only to show them to you: the night's values on the Sleep sheet, blood oxygen also on Recovery and on a match day. They do not change readiness."),
        ]
    }

    private func sourceSection(title: LocalizedStringKey, usage: [HealthSourceUsage],
                               countText: @escaping (Int) -> Text, choice: Binding<HealthSourceChoice>) -> some View {
        Section {
            if usage.isEmpty {
                Text("No data in Apple Health in the last 30 days.")
                    .foregroundStyle(Theme.secondary)
            } else {
                Picker("Use", selection: choice) {
                    Text("Automatic").tag(HealthSourceChoice.automatic)
                    ForEach(usage) { row in
                        Text(verbatim: row.source.name).tag(HealthSourceChoice.source(row.source.id))
                    }
                }
                ForEach(usage) { row in
                    HStack {
                        Image(systemName: row.source.isAppleWatch ? "applewatch" : "circle.dashed")
                            .foregroundStyle(Theme.secondary)
                            .frame(width: 22)
                            .accessibilityHidden(true)
                        Text(verbatim: row.source.name)
                        Spacer()
                        countText(row.count)
                            .foregroundStyle(Theme.secondary)
                            .monospacedDigit()
                    }
                    .accessibilityElement(children: .combine)
                }
            }
        } header: {
            Text(title)
        }
    }
}
