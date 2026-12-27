import AppCore
import SwiftUI

/// Stretching by the body: a tap on the front or the back chooses the area, under it the length and the way in. What
/// today does not allow is said once on top when it holds for every area.
struct MobilityBodyView: View {
    @State private var store = FigureStore.shared
    @State private var area = MobilityArea.hips
    @State private var length: MobilityLength?
    let planner: WorkoutPlanner

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if let shared = sharedBlock {
                    Card { MobilityBlockLines(block: shared.block, nextDay: shared.nextDay) }
                }
                Card {
                    HStack(spacing: 8) {
                        BodyMap(areas: [.shoulders, .hips, .quads, .groin, .neck], azimuth: 0.12, chosen: area, choose: choose)
                        BodyMap(areas: [.thoracic, .lowerBack, .hamstrings, .calvesAnkles], azimuth: .pi + 0.12, chosen: area, choose: choose)
                    }
                    .frame(height: 340)
                }
                chosenCard
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .background(Theme.background)
        .task { await store.load() }
    }

    private func choose(_ area: MobilityArea) {
        withAnimation(.snappy) { self.area = area }
        length = nil
    }

    private func options(_ area: MobilityArea) -> [MobilityOption] {
        MobilitySetID(rawValue: area.rawValue).map(planner.mobilityOptions) ?? []
    }

    /// The reason nothing can be done today, when it is the same everywhere.
    private var sharedBlock: (block: MobilityBlock, nextDay: Date?)? {
        let all = MobilityArea.allCases.map(options)
        guard all.allSatisfy({ !$0.contains(where: \.availability.isAllowed) }), let first = all.first?.first,
              let block = first.availability.block, all.allSatisfy({ $0.first?.availability.block == block }) else { return nil }
        return (block, first.nextDay)
    }

    @ViewBuilder private var chosenCard: some View {
        let options = options(area)
        if let id = MobilitySetID(rawValue: area.rawValue), let first = options.first {
            let allowed = options.first(where: \.availability.isAllowed)
            let selected = length ?? (allowed ?? first).set.key.length
            let option = options.first { $0.set.key.length == selected } ?? first
            Card {
                Text(verbatim: id.title()).font(.title3.bold()).accessibilityAddTraits(.isHeader)
                Text(verbatim: L10n.mobility.setPurpose(id)).font(.subheadline).foregroundStyle(Theme.secondary)
                Picker(selection: Binding(get: { selected }, set: { length = $0 })) {
                    ForEach(options) { option in
                        Text(verbatim: MobilityFormat.picker(option.set.key, minutes: option.set.plannedMinutes)).tag(option.set.key.length)
                    }
                } label: {
                    Text(verbatim: id.title())
                }
                .pickerStyle(.segmented)
                if sharedBlock == nil, let block = option.availability.block {
                    MobilityBlockLines(block: block, nextDay: option.nextDay)
                }
                NavigationLink(value: Route.mobilitySet(id, selected)) {
                    Text(verbatim: L10n.gym.start).font(.headline).frame(maxWidth: .infinity, minHeight: 48)
                }
                .buttonStyle(.action(option.availability.isAllowed ? .primary : .secondary))
            }
        }
    }
}

/// One side of the body with its areas to tap: a dot on each, the chosen one coloured.
private struct BodyMap: View {
    let areas: [MobilityArea]
    let azimuth: Float
    let chosen: MobilityArea
    let choose: (MobilityArea) -> Void
    @State private var store = FigureStore.shared

    /// The whole body with little room around: the two pictures are narrow.
    private static let box: [Float] = [0, 0.516, 0, 9.3, 4.7]

    private var scene: FigureScene {
        BodyPart(muscles: chosen.body.muscles, azimuth: azimuth, box: Self.box).scene
    }

    var body: some View {
        GeometryReader { space in
            ZStack {
                BodyPicture(scene: scene) { Color.clear }.accessibilityHidden(true)
                if let renderer = store.renderer, let motion = renderer.motions.standing, space.size.height > 0 {
                    let camera = renderer.camera(scene, motion: motion, aspect: Float(space.size.width / space.size.height))
                    let place: (BodyJoint) -> CGPoint = { joint in
                        let at = renderer.motions.path(motion, of: joint, from: 0, to: 0, steps: 1).first ?? .zero
                        let p = camera.place(at)
                        return CGPoint(x: CGFloat(p.x) * space.size.width, y: CGFloat(p.y) * space.size.height)
                    }
                    ForEach(areas) { area in
                        spot(area, area.spot(place))
                    }
                }
            }
        }
    }

    private func spot(_ area: MobilityArea, _ rect: CGRect) -> some View {
        Button {
            choose(area)
        } label: {
            Circle()
                .fill(area == chosen ? Theme.accentFill : Theme.card)
                .overlay(Circle().strokeBorder(area == chosen ? Theme.onAccent : Theme.accent, lineWidth: 2.5))
                .frame(width: 15, height: 15)
                .frame(width: rect.width, height: rect.height)
                .contentShape(Rectangle())
        }
        .buttonStyle(.press)
        .accessibilityLabel(Text(verbatim: MobilitySetID(rawValue: area.rawValue)?.title() ?? ""))
        .accessibilityAddTraits(area == chosen ? .isSelected : [])
        .position(x: rect.midX, y: rect.midY)
    }
}

private extension MobilityArea {
    /// Where to tap, from the places of the joints on the picture; both legs or shoulders are one place.
    func spot(_ place: (BodyJoint) -> CGPoint) -> CGRect {
        func middle(_ a: CGPoint, _ b: CGPoint, _ t: CGFloat = 0.5) -> CGPoint { CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t) }
        func rect(_ centre: CGPoint, _ width: CGFloat, _ height: CGFloat) -> CGRect {
            CGRect(x: centre.x - width / 2, y: centre.y - height / 2, width: width, height: height)
        }
        let neck = place(.neck), pelvis = place(.pelvis)
        let hip = middle(place(.leftHip), place(.rightHip)), knee = middle(place(.leftKnee), place(.rightKnee))
        let ankle = middle(place(.leftAnkle), place(.rightAnkle)), shoulder = place(.leftShoulder), other = place(.rightShoulder)
        let wide = abs(place(.leftHip).x - place(.rightHip).x) + 60
        switch self {
        case .neck: return rect(CGPoint(x: neck.x, y: neck.y - 8), 44, 34)
        // One shoulder: the dot between the two would sit on the neck.
        case .shoulders: return rect(shoulder.x > other.x ? shoulder : other, 50, 50)
        case .hips: return rect(CGPoint(x: max(place(.leftHip).x, place(.rightHip).x) + 2, y: hip.y + 2), 48, 44)
        case .groin: return rect(CGPoint(x: hip.x, y: hip.y + 20), 40, 40)
        case .quads: return rect(CGPoint(x: min(place(.leftKnee).x, place(.rightKnee).x), y: middle(hip, knee, 0.55).y), 50, 56)
        case .thoracic: return rect(middle(neck, pelvis, 0.25), 90, 56)
        case .lowerBack: return rect(middle(neck, pelvis, 0.8), 80, 48)
        case .hamstrings: return rect(middle(hip, knee, 0.55), wide, 64)
        case .calvesAnkles: return rect(middle(knee, ankle, 0.4), wide, 72)
        }
    }
}
