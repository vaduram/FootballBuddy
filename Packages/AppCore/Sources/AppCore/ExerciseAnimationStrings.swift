import Foundation

extension L10n {
    /// Text for the exercise animations in the current language.
    public static var exerciseAnimation: ExerciseAnimationStrings { exerciseAnimation(.current) }

    public static func exerciseAnimation(_ language: AppLanguage) -> ExerciseAnimationStrings {
        switch language {
        case .en: .en.localized(.en)
        case .cs: .cs.localized(.cs)
        case .de: .de.localized(.de)
        case .fr: .fr.localized(.fr)
        case .es: .es.localized(.es)
        case .pl: .pl.localized(.pl)
        }
    }
}

/// The exercise technique screens: names, what each drawing shows (read by VoiceOver), phase names
/// and the cues bound to the phases. Technique only: nothing about pain or injuries.
public struct ExerciseAnimationStrings: Sendable {
    public let title: String
    public let listNote: String
    public let sideView: String
    public let frontView: String
    public let eachSide: String
    public let play: String
    public let pause: String
    public let speed: String
    public let otherSide: String
    /// The scrubber's label.
    public let scrub: String
    public let stillNote: String
    public let howTo: String
    public let sourcesTitle: String
    public let drawingNote: String
    public let done: String
    /// A formatted number of seconds.
    public let seconds: @Sendable (String) -> String

    public let phaseLower: String
    public let phaseRise: String
    public let phaseHold: String
    public let phasePause: String
    public let phaseStepBack: String
    public let phaseStepIn: String
    public let phaseCatch: String
    public let phasePushBack: String
    public let phaseShift: String
    public let phaseRelease: String

    public let backSquat: String
    public let backSquatShows: String
    public let romanianDeadlift: String
    public let romanianDeadliftShows: String
    public let reverseLunge: String
    public let reverseLungeShows: String
    public let pushUp: String
    public let pushUpShows: String
    public let nordicCurl: String
    public let nordicCurlShows: String
    public let copenhagenPlank: String
    public let copenhagenPlankShows: String
    public let gluteBridge: String
    public let gluteBridgeShows: String
    public let hipFlexorStretch: String
    public let hipFlexorStretchShows: String

    public let cueSquatDown: String
    public let cueSquatBottom: String
    public let cueSquatUp: String
    public let cueRdlDown: String
    public let cueRdlBottom: String
    public let cueRdlUp: String
    public let cueLungeStepBack: String
    public let cueLungeLower: String
    public let cueLungeBottom: String
    public let cueLungeRise: String
    public let cuePushUpDown: String
    public let cuePushUpBottom: String
    public let cuePushUpUp: String
    public let cuePushUpLine: String
    public let cueNordicLower: String
    public let cueNordicCatch: String
    public let cueNordicPushBack: String
    public let cueCopenhagenLift: String
    public let cueCopenhagenHold: String
    public let cueCopenhagenLower: String
    public let cueBridgeUp: String
    public let cueBridgeHold: String
    public let cueBridgeDown: String
    public let cueStretchSetup: String
    public let cueStretchShift: String
    public let cueStretchHold: String

    /// The language of the gym drawings' texts (`GymAnimationTexts`), set by `L10n.exerciseAnimation(_:)`.
    var language: AppLanguage = .en

    func localized(_ language: AppLanguage) -> ExerciseAnimationStrings {
        var copy = self
        copy.language = language
        return copy
    }
}

extension ExerciseAnimationStrings {
    public func title(_ id: ExerciseAnimationID) -> String {
        switch id {
        case .backSquat: backSquat
        case .romanianDeadlift: romanianDeadlift
        case .reverseLunge: reverseLunge
        case .pushUp: pushUp
        case .nordicCurl: nordicCurl
        case .copenhagenPlank: copenhagenPlank
        case .gluteBridge: gluteBridge
        case .hipFlexorStretch: hipFlexorStretch
        default: Exercise(rawValue: id.rawValue)?.title(in: language) ?? id.rawValue
        }
    }

    /// What the drawing shows, for VoiceOver.
    public func description(_ id: ExerciseAnimationID) -> String {
        switch id {
        case .backSquat: backSquatShows
        case .romanianDeadlift: romanianDeadliftShows
        case .reverseLunge: reverseLungeShows
        case .pushUp: pushUpShows
        case .nordicCurl: nordicCurlShows
        case .copenhagenPlank: copenhagenPlankShows
        case .gluteBridge: gluteBridgeShows
        case .hipFlexorStretch: hipFlexorStretchShows
        default: GymAnimationTexts.shows[id]?.text(language) ?? ""
        }
    }

    public func phase(_ kind: MovementPhase) -> String {
        switch kind {
        case .lower: phaseLower
        case .rise: phaseRise
        case .hold: phaseHold
        case .pause: phasePause
        case .stepBack: phaseStepBack
        case .stepIn: phaseStepIn
        case .catchFall: phaseCatch
        case .pushBack: phasePushBack
        case .shift: phaseShift
        case .release: phaseRelease
        default: GymAnimationTexts.phases[kind]?.text(language) ?? kind.rawValue
        }
    }

    public func cue(_ cue: ExerciseCue) -> String {
        switch cue {
        case .squatDown: cueSquatDown
        case .squatBottom: cueSquatBottom
        case .squatUp: cueSquatUp
        case .rdlDown: cueRdlDown
        case .rdlBottom: cueRdlBottom
        case .rdlUp: cueRdlUp
        case .lungeStepBack: cueLungeStepBack
        case .lungeLower: cueLungeLower
        case .lungeBottom: cueLungeBottom
        case .lungeRise: cueLungeRise
        case .pushUpDown: cuePushUpDown
        case .pushUpBottom: cuePushUpBottom
        case .pushUpUp: cuePushUpUp
        case .pushUpLine: cuePushUpLine
        case .nordicLower: cueNordicLower
        case .nordicCatch: cueNordicCatch
        case .nordicPushBack: cueNordicPushBack
        case .copenhagenLift: cueCopenhagenLift
        case .copenhagenHold: cueCopenhagenHold
        case .copenhagenLower: cueCopenhagenLower
        case .bridgeUp: cueBridgeUp
        case .bridgeHold: cueBridgeHold
        case .bridgeDown: cueBridgeDown
        case .stretchSetup: cueStretchSetup
        case .stretchShift: cueStretchShift
        case .stretchHold: cueStretchHold
        default: GymAnimationTexts.cues[cue]?.text(language) ?? ""
        }
    }

    /// The loop's rhythm, e.g. "Down 2 s · Hold 0.4 s · Up 1.2 s"; pauses are left out.
    public func timing(_ animation: ExerciseAnimation, language: AppLanguage = .current) -> String {
        var parts: [String] = []
        var last: (MovementPhase, Double)?
        for phase in animation.phases where phase.kind != .pause {
            if let previous = last, previous.0 == phase.kind {
                last = (phase.kind, previous.1 + phase.seconds)
            } else {
                if let previous = last { parts.append(part(previous, language)) }
                last = (phase.kind, phase.seconds)
            }
        }
        if let last { parts.append(part(last, language)) }
        return parts.joined(separator: " · ")
    }

    private func part(_ phase: (MovementPhase, Double), _ language: AppLanguage) -> String {
        let rounded = (phase.1 * 10).rounded() / 10
        let digits = rounded == rounded.rounded() ? 0 : 1
        return self.phase(phase.0) + " " + seconds(Format.number(rounded, digits: digits, language: language))
    }

    public func view(_ view: FigureView) -> String { view == .side ? sideView : frontView }
}

extension ExerciseAnimationStrings {
    static let en = ExerciseAnimationStrings(
        title: "Exercise technique",
        listNote: "Our own drawings of each exercise's key positions. Open one to play it, slow it down or step through it.",
        sideView: "Side view",
        frontView: "Front view",
        eachSide: "Each side",
        play: "Play",
        pause: "Pause",
        speed: "Speed",
        otherSide: "Other side",
        scrub: "Moment in the movement",
        stillNote: "Reduce Motion is on, so the movement is shown as still pictures: the faint figure is where each step ends and the arrow shows the way.",
        howTo: "How to do it",
        sourcesTitle: "Key positions after",
        drawingNote: "A drawing, not a video. Body proportions after Winter (2009). The body's shape starts from the MakeHuman model.",
        done: "Done",
        seconds: { "\($0) s" },
        phaseLower: "Down",
        phaseRise: "Up",
        phaseHold: "Hold",
        phasePause: "Pause",
        phaseStepBack: "Step back",
        phaseStepIn: "Step in",
        phaseCatch: "Catch",
        phasePushBack: "Push back",
        phaseShift: "Shift forward",
        phaseRelease: "Ease off",
        backSquat: "Back squat",
        backSquatShows: "Side view. Standing with a bar on the upper back, the figure sits the hips back and down until the thighs are level with the floor, heels down, then stands up with the hips and shoulders rising together.",
        romanianDeadlift: "Romanian deadlift",
        romanianDeadliftShows: "Side view. Standing with the bar in straight arms and the knees slightly bent, the figure pushes the hips back and tips the flat back forward, sliding the bar down the thighs to just below the knees, then drives the hips forward to stand.",
        reverseLunge: "Reverse lunge",
        reverseLungeShows: "Side view, a dumbbell in each hand. The figure steps back onto the ball of the back foot, lowers the back knee until it is just above the floor with the front knee over the front foot and the trunk upright, then pushes through the front foot and steps back in.",
        pushUp: "Push-up",
        pushUpShows: "Side view. In a straight plank on the hands and toes, hands under the shoulders, the figure lowers the whole body in one line until the chest is close to the floor, then pushes back up until the arms are straight.",
        nordicCurl: "Nordic hamstring curl",
        nordicCurlShows: "Side view. Kneeling with the ankles held down and the arms crossed on the chest, the figure leans forward slowly in one straight line from head to knees, catches itself on the hands near the floor and pushes back up to kneeling.",
        copenhagenPlank: "Copenhagen plank (short lever)",
        copenhagenPlankShows: "Front view, lying on the side. With the forearm on the floor under the shoulder and the top knee on a bench, the figure lifts the hips until head, hips and top knee form a line and brings the bottom knee up to the top one, then lowers slowly.",
        gluteBridge: "Glute bridge",
        gluteBridgeShows: "Side view. Lying on the back with the knees bent and the feet flat, the figure presses through the heels and lifts the hips until the shoulders, hips and knees form a line, holds, then lowers with control.",
        hipFlexorStretch: "Half-kneeling hip flexor stretch",
        hipFlexorStretchShows: "Side view. Kneeling on one knee with the other foot in front, the figure stays tall, tucks the pelvis and shifts the hips a little forward, holds the stretch at the front of the kneeling hip, then eases back.",
        cueSquatDown: "Sit the hips back and down; knees follow the toes.",
        cueSquatBottom: "Thighs level with the floor, heels down, chest up.",
        cueSquatUp: "Drive up: hips and shoulders rise together.",
        cueRdlDown: "Push the hips back; knees stay slightly bent.",
        cueRdlBottom: "Bar close to the legs, back flat; stop just below the knees.",
        cueRdlUp: "Drive the hips forward to stand tall.",
        cueLungeStepBack: "Step back and land on the ball of the foot.",
        cueLungeLower: "Lower the back knee straight down; front knee over the foot.",
        cueLungeBottom: "Back knee just above the floor, trunk upright.",
        cueLungeRise: "Push through the front foot to stand.",
        cuePushUpDown: "Lower the chest close to the floor, body in one line.",
        cuePushUpBottom: "Chest just above the floor; the body stays in one line.",
        cuePushUpUp: "Push the floor away until the elbows are straight.",
        cuePushUpLine: "Hands under the shoulders; hips neither sag nor pike.",
        cueNordicLower: "Lean forward slowly: one straight line from head to knees.",
        cueNordicCatch: "When you can't hold it any more, catch yourself on your hands.",
        cueNordicPushBack: "Push off the floor and come back up to kneeling.",
        cueCopenhagenLift: "Press the top knee into the bench and lift the hips.",
        cueCopenhagenHold: "Head, hips and top knee in one line; knees together.",
        cueCopenhagenLower: "Lower slowly, over about 3 seconds.",
        cueBridgeUp: "Press through the heels and squeeze the glutes.",
        cueBridgeHold: "Shoulders, hips and knees in a line; don't arch the lower back.",
        cueBridgeDown: "Lower the hips with control.",
        cueStretchSetup: "Back knee under the hip, front knee over the ankle.",
        cueStretchShift: "Tuck the pelvis, squeeze the glute of the kneeling leg, shift forward a little.",
        cueStretchHold: "Stay tall and hold 30–45 s; feel it at the front of the back hip."
    )
}
