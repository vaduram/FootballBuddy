import AppCore
import SwiftUI

/// The ⓘ next to a metric; opens its explanation. With a `label` it reads as a text link instead.
struct MetricInfoButton: View {
    let explanation: MetricExplanation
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
        .buttonStyle(.plain)
        .foregroundStyle(label == nil ? Theme.secondary : Theme.accent)
        .accessibilityLabel(label.map { Text($0) } ?? Text("About \(explanation.title)"))
        .sheet(isPresented: $showing) {
            NavigationStack {
                MetricInfoView(explanation: explanation)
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

    var body: some View {
        ScrollView {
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
            .padding(20)
            .readableWidth()
        }
        .background(Theme.background)
        .navigationTitle(explanation.title)
        .navigationBarTitleDisplayMode(.inline)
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

/// Every explanation in one place, reachable from the Today tab.
struct MetricGuideView: View {
    var body: some View {
        List(MetricGuide.all) { explanation in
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
