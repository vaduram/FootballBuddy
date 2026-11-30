import Foundation

extension DemoData {
    /// Three weeks of gym sessions for the demo screens: two leg sessions (squat from 60 to 75 kg, the player
    /// typing his own weights over the light first suggestion) and one chest session.
    public static func gymLog(now: Date, calendar: Calendar = .current) -> GymLog {
        func day(_ offset: Int) -> Date {
            let start = calendar.startOfDay(for: now)
            return calendar.date(byAdding: .day, value: -offset, to: start)?.addingTimeInterval(18.5 * 3600) ?? now
        }
        func logged(_ load: Double?, _ reps: Int, _ rating: SetRating, suggested: Double? = nil, target: Int) -> GymSetLog {
            GymSetLog(load: load, reps: reps, rating: rating, suggested: suggested ?? load, target: target)
        }
        func demoID(_ offset: Int) -> UUID {
            let digits = String(offset)
            return UUID(uuidString: "6A1D0000-0000-4000-8000-" + String(repeating: "0", count: 12 - digits.count) + digits) ?? UUID()
        }
        let legs = GymSetRequest(part: .legs, variant: .strength, mechanics: .mix, place: .gym)
        func legsSession(_ offset: Int, squat: [GymSetLog], split: [GymSetLog], calf: [GymSetLog], nordicReps: Int) -> GymSessionLog {
            let plan = GymGenerator.generate(legs, recent: [.backSquat: day(30)])
            func prescription(_ exercise: Exercise) -> GymPrescription {
                plan.exercises.first { $0.exercise == exercise }?.prescription ?? GymPrescription.secondary
            }
            return GymSessionLog(
                id: demoID(offset), date: day(offset), request: legs,
                exercises: [
                    GymExerciseLog(exercise: .backSquat, prescription: prescription(.backSquat), sets: squat),
                    GymExerciseLog(exercise: .splitSquatRearFoot, prescription: prescription(.splitSquatRearFoot), sets: split),
                    GymExerciseLog(exercise: .nordic, prescription: prescription(.nordic),
                                   sets: [GymSetLog(reps: nordicReps, rating: .right, target: nordicReps),
                                          GymSetLog(reps: nordicReps, rating: .hard, target: nordicReps)]),
                    GymExerciseLog(exercise: .standingCalfRaise, prescription: prescription(.standingCalfRaise), sets: calf),
                ],
                minutes: 52, effort: 7)
        }
        let first = legsSession(16,
                                squat: [logged(60, 5, .easy, suggested: 20, target: 4), logged(65, 5, .right, suggested: 62.5, target: 4),
                                        logged(70, 5, .right, target: 4), logged(70, 4, .hard, target: 4)],
                                split: [logged(10, 6, .right, suggested: 6, target: 6), logged(10, 6, .right, target: 6), logged(10, 6, .hard, target: 6)],
                                calf: [logged(40, 8, .right, suggested: 5, target: 8), logged(40, 8, .right, target: 8), logged(40, 8, .right, target: 8)],
                                nordicReps: 4)
        let second = legsSession(9,
                                 squat: [logged(72.5, 4, .right, target: 4), logged(72.5, 4, .right, target: 4), logged(72.5, 5, .easy, target: 4),
                                         logged(75, 4, .right, suggested: 75, target: 4)],
                                 split: [logged(12, 6, .right, target: 6), logged(12, 6, .right, target: 6), logged(12, 6, .right, target: 6)],
                                 calf: [logged(42.5, 8, .right, target: 8), logged(42.5, 9, .easy, target: 8), logged(45, 8, .right, target: 8)],
                                 nordicReps: 4)
        let chest = GymSetRequest(part: .chest, variant: .strength, mechanics: .mix, place: .gym)
        let chestPlan = GymGenerator.generate(chest)
        func chestPrescription(_ exercise: Exercise) -> GymPrescription {
            chestPlan.exercises.first { $0.exercise == exercise }?.prescription ?? GymPrescription.secondary
        }
        let upper = GymSessionLog(
            id: demoID(5), date: day(5), request: chest,
            exercises: [
                GymExerciseLog(exercise: .barbellBenchPress, prescription: chestPrescription(.barbellBenchPress),
                               sets: [logged(50, 4, .right, suggested: 20, target: 4), logged(52.5, 4, .right, target: 4),
                                      logged(52.5, 4, .right, target: 4), logged(52.5, 3, .hard, target: 4)]),
                GymExerciseLog(exercise: .inclineDumbbellPress, prescription: chestPrescription(.inclineDumbbellPress),
                               sets: [logged(16, 6, .right, suggested: 4, target: 6), logged(16, 6, .right, target: 6), logged(16, 5, .hard, target: 6)]),
                GymExerciseLog(exercise: .dips, prescription: chestPrescription(.dips),
                               sets: [GymSetLog(reps: 8, rating: .right, target: 8), GymSetLog(reps: 8, rating: .right, target: 8),
                                      GymSetLog(reps: 7, rating: .hard, target: 8)]),
            ],
            minutes: 41, effort: 6)
        return GymLog(sessions: [first, upper, second].sorted { $0.date < $1.date }, disliked: [.forwardLunge], place: .gym)
    }
}
