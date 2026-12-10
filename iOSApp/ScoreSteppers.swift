import AppCore
import SwiftUI

/// The score of a match as the diary and the Details sheet edit it. Both sides are written together
/// (`SessionDetails.setGoalsFor`), so what a stepper shows is what is saved, and a 0:0 draw is
/// entered with "Add score".
struct ScoreSteppers: View {
    @Binding var details: SessionDetails

    var body: some View {
        if details.hasScoreInput {
            HStack {
                Stepper("\(details.goalsFor ?? 0)", value: Binding(
                    get: { details.goalsFor ?? 0 }, set: { details.setGoalsFor($0) }
                ), in: 0...30).fixedSize()
                    .accessibilityLabel(Text("Your team's goals"))
                    .accessibilityValue(Text(verbatim: "\(details.goalsFor ?? 0)"))
                Text(":").foregroundStyle(Theme.secondary).accessibilityHidden(true)
                Stepper("\(details.goalsAgainst ?? 0)", value: Binding(
                    get: { details.goalsAgainst ?? 0 }, set: { details.setGoalsAgainst($0) }
                ), in: 0...30).fixedSize()
                    .accessibilityLabel(Text("Opponent's goals"))
                    .accessibilityValue(Text(verbatim: "\(details.goalsAgainst ?? 0)"))
                Button { details.clearScore() } label: {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(Theme.secondary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("Clear score"))
            }
        } else {
            Button("Add score") { details.startScore() }
        }
    }
}
