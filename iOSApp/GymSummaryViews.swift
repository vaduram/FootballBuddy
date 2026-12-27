import AppCore
import SwiftUI

/// The body with everything the session worked, from the front and the back, beside the session's three numbers.
struct GymSessionBody: View {
    let session: GymSessionLog
    @State private var store = FigureStore.shared
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 14)) : AnyLayout(HStackLayout(spacing: 12))
        layout {
            HStack(spacing: 0) {
                picture(0.25)
                picture(.pi + 0.25)
            }
            .frame(height: 230)
            .frame(maxWidth: .infinity)
            .accessibilityElement()
            .accessibilityLabel(Text(verbatim: FigureMuscleStrings.current.list(muscles.main.sorted())))
            VStack(alignment: .leading, spacing: 14) {
                if let minutes = session.minutes { number("\(minutes)", "min") }
                number("\(session.setCount)", L10n.gym.setsWord(session.setCount))
                if let effort = session.effort {
                    let value = session.effortEstimated == true ? String(localized: "about \(effort)") : "\(effort)"
                    number((session.effortEstimated == true ? "~" : "") + "\(effort)", L10n.gym.effortWord)
                        .accessibilityLabel(Text(verbatim: L10n.workouts.effortLabel + " " + value))
                }
            }
        }
        .task { await store.load() }
    }

    private func number(_ value: String, _ unit: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(verbatim: value).font(.system(.largeTitle, design: .rounded).bold()).monospacedDigit()
            Text(verbatim: unit).font(.footnote).foregroundStyle(Theme.secondary)
        }
        .accessibilityElement(children: .combine)
    }

    private func picture(_ azimuth: Float) -> some View {
        var scene = BodyPart(muscles: muscles.main, azimuth: azimuth).scene
        scene.second = muscles.second
        return BodyPicture(scene: scene) {
            Image(systemName: session.request.parts.first?.symbol ?? "dumbbell").font(.largeTitle).foregroundStyle(Theme.accent)
        }
    }

    /// Of the exercises that are drawn; the others count with the part of the body they are for.
    private var muscles: (main: Set<String>, second: Set<String>) {
        var main: Set<String> = [], second: Set<String> = []
        for item in session.exercises where !item.sets.isEmpty {
            if let id = ExerciseAnimationID(exercise: item.exercise), let motion = store.renderer?.motion(id.rawValue) {
                main.formUnion(motion.main)
                second.formUnion(motion.second)
            } else if let part = GymCatalog.info(item.exercise)?.primaryPart {
                main.formUnion(part.body.muscles)
            }
        }
        return (main, second.subtracting(main))
    }
}

/// The sets of one exercise as columns: the height is the weight, or the reps without one, the colour how it felt.
/// A tap writes every set out.
struct GymSetColumns: View {
    let sets: [GymSetLog]
    let estimate: String?
    @State private var open = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .bottom, spacing: 10) {
                ForEach(Array(GymFormat.columns(sets).enumerated()), id: \.offset) { index, column in
                    VStack(spacing: 4) {
                        Text(verbatim: column.top).font(.footnote.weight(.semibold))
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .fill(colour(column.rating))
                            .frame(height: 70 * column.share)
                        Text(verbatim: column.bottom).font(.footnote).foregroundStyle(Theme.secondary)
                    }
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .frame(maxWidth: 64)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(Text(verbatim: "\(index + 1). " + GymFormat.set(sets[index])))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
            .onTapGesture { withAnimation(.snappy) { open.toggle() } }
            if open {
                ForEach(Array(sets.enumerated()), id: \.offset) { index, set in
                    Text(verbatim: "\(index + 1). " + GymFormat.set(set)).font(.subheadline).monospacedDigit()
                }
                .accessibilityHidden(true)
                if let estimate { Text(verbatim: estimate).font(.footnote).foregroundStyle(Theme.secondary) }
            }
        }
    }

    private func colour(_ rating: SetRating) -> Color {
        switch rating {
        case .easy: Theme.accent.opacity(0.45)
        case .right: Theme.accent
        case .hard: Theme.heart
        }
    }
}
