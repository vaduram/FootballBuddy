import AppCore
import SwiftUI

/// The ⓘ next to a metric; opens its explanation. With a `label` it reads as a text link instead.
struct MetricInfoButton: View {
    let explanation: MetricExplanation
    /// One more sentence, shown first.
    var note: String?
    var label: LocalizedStringKey?
    @State private var showing = false

    var body: some View {
        Button {
            showing = true
        } label: {
            if let label {
                Label(label, systemImage: "info.circle")
                    .font(.subheadline.weight(.semibold))
            } else {
                Image(systemName: "info.circle")
                    .font(.body)
                    .foregroundStyle(Theme.secondary)
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
            }
        }
        .buttonStyle(.press)
        .foregroundStyle(label == nil ? Theme.secondary : Theme.accent)
        .accessibilityLabel(label.map { Text($0) } ?? Text("About \(explanation.title)"))
        .sheet(isPresented: $showing) {
            NavigationStack {
                MetricInfoView(explanation: explanation, note: note)
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Done") { showing = false }
                        }
                    }
            }
            .presentationDetents([.medium, .large])
        }
    }
}

struct MetricInfoView: View {
    let explanation: MetricExplanation
    var note: String?
    @Environment(AppModel.self) private var model
    @State private var showsGeneral = false

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    if let note { Text(verbatim: note) }
                    if let insight = model.personalInsight(explanation.id) {
                        PersonalInsightSection(insight: insight)
                        if explanation.id == "sleep" {
                            SleepRegularitySection()
                            sleepStages
                            SleepDetailChartsSection()
                        }
                        DisclosureGroup(isExpanded: $showsGeneral) {
                            general
                                .padding(.top, 10)
                        } label: {
                            Label("How it works", systemImage: "book")
                                .font(.headline)
                                .foregroundStyle(Theme.accent)
                        }
                        .tint(Theme.accent)
                    } else {
                        general
                    }
                }
                .padding(20)
                .readableWidth()
            }
            .task {
                guard explanation.id == "sleep", model.scrollToSleepStages || model.scrollToSleepCharts else { return }
                let target = model.scrollToSleepCharts ? "sleepCharts" : "sleepStages"
                model.scrollToSleepStages = false
                model.scrollToSleepCharts = false
                try? await Task.sleep(for: .milliseconds(400))
                withAnimation { proxy.scrollTo(target, anchor: .top) }
            }
        }
        .background(Theme.background)
        .navigationTitle(explanation.title)
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder
    private var sleepStages: some View {
        let report = model.sleepStageReport
        if report.status != .noNight {
            Divider().overlay(Theme.divider)
            SleepStagesSection(report: report, startExpanded: model.scrollToSleepStages)
                .id("sleepStages")
        }
    }

    private var general: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text(explanation.summary)
                .font(.title3.weight(.semibold))
            section("What it is", explanation.what, symbol: "questionmark.circle")
            section("Why it matters", explanation.why, symbol: "figure.soccer")
            section("How Football Buddy reads it", explanation.howItWorks, symbol: "gauge.medium")
            section("What to do with it", explanation.whatToDo, symbol: "checkmark.circle")
            section("What it can't tell you", explanation.limits, symbol: "exclamationmark.circle")
            VStack(alignment: .leading, spacing: 4) {
                Text("HOW STRONG IS THE EVIDENCE").font(.caption.weight(.bold)).kerning(0.8)
                Text(explanation.evidence).font(.footnote)
            }
            .foregroundStyle(Theme.secondary)
        }
    }

    private func section(_ title: LocalizedStringKey, _ text: String, symbol: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(title, systemImage: symbol)
                .font(.headline)
                .foregroundStyle(Theme.accent)
            Text(text)
                .font(.body)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// What the metric says about this player: their numbers, what they mean, what to watch and improve.
struct PersonalInsightSection: View {
    let insight: PersonalInsight

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("FOR YOU").font(.caption.weight(.bold)).kerning(0.8).foregroundStyle(Theme.secondary)
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Circle().fill(color(insight.tone)).frame(width: 10, height: 10)
                Text(insight.headline)
                    .font(.title3.weight(.semibold))
                    .fixedSize(horizontal: false, vertical: true)
            }
            if !insight.numbers.isEmpty {
                VStack(spacing: 0) {
                    ForEach(insight.numbers) { number in
                        HStack(alignment: .firstTextBaseline, spacing: 12) {
                            Text(number.label).font(.subheadline)
                            Spacer(minLength: 8)
                            VStack(alignment: .trailing, spacing: 2) {
                                Text(number.value)
                                    .font(.subheadline.weight(.bold))
                                    .monospacedDigit()
                                    .foregroundStyle(number.tone == .caution ? color(.caution) : Theme.text)
                                if let usual = number.usual {
                                    Text(usual).font(.caption).foregroundStyle(Theme.secondary)
                                }
                            }
                        }
                        .padding(.vertical, 9)
                        if number.id != insight.numbers.last?.id {
                            Divider().overlay(Theme.divider)
                        }
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 4)
                .background(Theme.surface, in: RoundedRectangle(cornerRadius: Corner.row, style: .continuous))
            }
            list("What it means for you", insight.meaning, symbol: "text.bubble", tint: Theme.accent)
            list("Watch out", insight.watchOut, symbol: "exclamationmark.triangle.fill", tint: color(.caution))
            list("What to improve", insight.improve, symbol: "arrow.up.right.circle.fill", tint: Theme.accent)
            if !insight.patterns.isEmpty {
                list("Your patterns", insight.patterns.map(\.text), symbol: "chart.line.uptrend.xyaxis", tint: Theme.accent)
                Text(L10n.insights.patternNote)
                    .font(.footnote)
                    .foregroundStyle(Theme.secondary)
            }
        }
    }

    @ViewBuilder
    private func list(_ title: LocalizedStringKey, _ items: [String], symbol: String, tint: Color) -> some View {
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text(title).font(.headline)
                ForEach(items, id: \.self) { item in
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: symbol).foregroundStyle(tint).frame(width: 18)
                            .accessibilityHidden(true)
                        Text(item).font(.body).fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
    }

    private func color(_ tone: InsightTone) -> Color {
        switch tone {
        case .good: Theme.accent
        case .caution: Theme.heartZones[3]
        case .neutral, .learning: Theme.secondary
        }
    }
}

/// Every explanation in one place, reachable from the Today tab.
struct MetricGuideView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        List(MetricGuide.all(in: .current, limits: model.trainingMemory.limits)) { explanation in
            NavigationLink {
                MetricInfoView(explanation: explanation)
            } label: {
                VStack(alignment: .leading, spacing: 3) {
                    Text(explanation.title).font(.headline)
                    Text(explanation.summary).font(.footnote).foregroundStyle(Theme.secondary)
                }
                .padding(.vertical, 4)
            }
        }
        .scrollContentBackground(.hidden)
        .readableWidth()
        .background(Theme.background)
        .navigationTitle("How it works")
    }
}
