@testable import AppCore
import Foundation
import Testing

struct PitchMemoryTests {
    private let origin = GeoCoordinate(latitude: 49.2, longitude: 16.6)
    private let now = Date(timeIntervalSince1970: 1_795_900_000)
    private let english = PitchStrings.strings(.en)

    private func at(_ x: Double, _ y: Double) -> GeoCoordinate {
        LocalProjection(origin: origin).coordinate(x: x, y: y)
    }

    /// A rectangle `length` × `width` centred on (cx, cy), its length rotated `degrees` from east.
    private func rectangle(cx: Double, cy: Double, length: Double = 105, width: Double = 68, degrees: Double = 0) -> [GeoCoordinate] {
        let a = degrees * .pi / 180
        return [(-0.5, -0.5), (0.5, -0.5), (0.5, 0.5), (-0.5, 0.5)].map { l, w in
            let x = l * length, y = w * width
            return at(cx + x * cos(a) - y * sin(a), cy + x * sin(a) + y * cos(a))
        }
    }

    /// A player running around inside a box, one fix a second; starts at the box's centre.
    private func track(cx: Double, cy: Double, length: Double = 100, width: Double = 60, count: Int = 900) -> [LocationSample] {
        (0..<count).map { i in
            let t = Double(i)
            return LocationSample(time: t, coordinate: at(cx + sin(t * 0.013) * 0.45 * length, cy + sin(t * 0.071) * 0.45 * width),
                                  horizontalAccuracy: 5)
        }
    }

    private func pitch(_ name: String, cx: Double, cy: Double = 0, length: Double = 105, width: Double = 68) -> PitchCalibration {
        PitchCalibration(name: name, corners: rectangle(cx: cx, cy: cy, length: length, width: width), source: .watch)
    }

    /// Tracks played one after the other, re-timed so the fixes follow each other.
    private func joined(_ parts: [[LocationSample]]) -> [LocationSample] {
        var out: [LocationSample] = []
        for part in parts {
            let start = Double(out.count)
            out += part.map { LocationSample(time: start + $0.time, coordinate: $0.coordinate, horizontalAccuracy: 5) }
        }
        return out
    }

    // MARK: Same ground

    @Test func watchCornersAndTheMapOfTheSameFullSizePitchAreOneGround() {
        let full = rectangle(cx: 0, cy: 0)
        let shifted = rectangle(cx: 5, cy: 4, length: 102, width: 66, degrees: 2)
        #expect(PitchMemory.isSameGround(full, full))
        #expect(PitchMemory.isSameGround(full, shifted))
        #expect(PitchMemory.isSameGround(shifted, full))
        #expect(PitchMemory.sameGroundDistance(full, full) == 0)
        #expect(abs(PitchMemory.sameGroundDistance(full, shifted)! - hypot(5, 4)) < 0.5)
        #expect(!PitchMemory.isSameGround(full, rectangle(cx: 130, cy: 0)))
    }

    @Test func aSmallPitchMarkedFourMetresOffIsStillTheSameGround() {
        let marked = rectangle(cx: 0, cy: 0, length: 37, width: 27)
        for (dx, dy) in [(4.0, 0.0), (0.0, 4.0), (-4.0, 0.0), (2.8, 2.8), (-2.8, 2.8)] {
            let again = rectangle(cx: dx, cy: dy, length: 36, width: 28, degrees: 3)
            #expect(PitchMemory.isSameGround(marked, again))
        }
        let cage = rectangle(cx: 0, cy: 0, length: 25, width: 16)
        #expect(PitchMemory.isSameGround(cage, rectangle(cx: 2, cy: 0, length: 24, width: 17, degrees: -4)))
    }

    @Test func aHalfPitchIsItsOwnGround() {
        let full = rectangle(cx: 0, cy: 0)
        #expect(!PitchMemory.isSameGround(full, rectangle(cx: 26.25, cy: 0, length: 52.5, width: 68)))
        #expect(!PitchMemory.isSameGround(full, rectangle(cx: 0, cy: 17, length: 105, width: 34)))
    }

    @Test func aSmallPitchAcrossTheMiddleOfABigOneIsItsOwnGround() {
        let full = rectangle(cx: 0, cy: 0)
        #expect(!PitchMemory.isSameGround(full, rectangle(cx: 0, cy: 0, length: 40, width: 20)))
        #expect(!PitchMemory.isSameGround(full, rectangle(cx: 30, cy: 0, length: 40, width: 20)))
    }

    @Test func twoSmallPitchesSideBySideAreTwoGrounds() {
        let first = rectangle(cx: 0, cy: 0, length: 40, width: 25)
        #expect(!PitchMemory.isSameGround(first, rectangle(cx: 40, cy: 0, length: 40, width: 25)))
        #expect(!PitchMemory.isSameGround(first, rectangle(cx: 0, cy: 25, length: 40, width: 25)))
        let cage = rectangle(cx: 0, cy: 0, length: 25, width: 16)
        #expect(!PitchMemory.isSameGround(cage, rectangle(cx: 0, cy: 17, length: 25, width: 16)))
    }

    @Test func aSmallPitchTurnedNinetyDegreesOnTheSameCentreIsItsOwnGround() {
        let pitch = rectangle(cx: 0, cy: 0, length: 40, width: 25)
        #expect(!PitchMemory.isSameGround(pitch, rectangle(cx: 0, cy: 0, length: 40, width: 25, degrees: 90)))
        #expect(!PitchMemory.isSameGround(pitch, rectangle(cx: 0, cy: 0, length: 40, width: 25, degrees: 20)))
        #expect(PitchMemory.isSameGround(pitch, rectangle(cx: 0, cy: 0, length: 40, width: 25, degrees: 10)))
        #expect(PitchMemory.isSameGround(pitch, rectangle(cx: 0, cy: 0, length: 40, width: 25, degrees: 180)))
    }

    @Test func aNearlySquarePitchHasNoReliableAxisSoItIsComparedModuloNinety() {
        let square = rectangle(cx: 0, cy: 0, length: 40, width: 38)
        // Marked again with the sides the other way round (the long axis flips by 90 degrees): the same ground.
        #expect(PitchMemory.isSameGround(square, rectangle(cx: 1, cy: 1, length: 38, width: 40)))
        #expect(PitchMemory.isSameGround(square, rectangle(cx: 1, cy: 1, length: 39, width: 39, degrees: 7)))
        // Turned by 45 degrees it is another pitch.
        #expect(!PitchMemory.isSameGround(square, rectangle(cx: 0, cy: 0, length: 40, width: 38, degrees: 45)))
        // A pitch that is clearly longer than wide keeps the strict axis rule.
        let oblong = rectangle(cx: 0, cy: 0, length: 40, width: 30)
        #expect(!PitchMemory.isSameGround(oblong, rectangle(cx: 0, cy: 0, length: 40, width: 30, degrees: 90)))
    }

    @Test func theRuleIsSymmetricAndReadsAMappedPolygonByItsEnclosingRectangle() {
        let marked = rectangle(cx: 0, cy: 0, length: 37, width: 27)
        let corners = rectangle(cx: 3, cy: 2, length: 38, width: 26)
        // A mapped outline has extra nodes along its sides.
        var mapped: [GeoCoordinate] = []
        for (index, corner) in corners.enumerated() {
            let next = corners[(index + 1) % 4]
            mapped.append(corner)
            mapped.append(GeoCoordinate(latitude: (corner.latitude + next.latitude) / 2, longitude: (corner.longitude + next.longitude) / 2))
        }
        #expect(mapped.count == 8)
        #expect(PitchMemory.isSameGround(marked, mapped))
        #expect(PitchMemory.isSameGround(mapped, marked))
        #expect(!PitchMemory.isSameGround(marked, []))
    }

    @Test func aSavedPitchOnTheSameGroundIsFoundByTheNearestCentre() throws {
        let near = pitch("Near", cx: 3, length: 37, width: 27)
        let far = pitch("Far", cx: 7, length: 37, width: 27)
        let found = PitchMemory.sameGround(as: rectangle(cx: 0, cy: 0, length: 37, width: 27), osmID: nil, among: [far, near])
        #expect(found?.id == near.id)
        #expect(PitchMemory.sameGround(as: rectangle(cx: 500, cy: 0, length: 37, width: 27), osmID: nil, among: [far, near]) == nil)
    }

    @Test func twoSavedPitchesTheRuleCallsOneGroundStayTwoUntilThePlayerMergesThem() {
        // Saved before the rule changed: one small pitch marked twice, 5 m apart. Nothing is merged on its own.
        let first = pitch("First", cx: 0, length: 37, width: 27)
        let second = pitch("Second", cx: 5, length: 37, width: 27)
        #expect(PitchMemory.isSameGround(first.corners, second.corners))

        let result = PitchMemory.remember(ConfirmedOutline(corners: rectangle(cx: 4, cy: 0, length: 37, width: 27), source: .watch,
                                                           confirmedByPlayer: false),
                                          into: [first, second], now: now, strings: english)
        #expect(result.pitches.count == 2)
        #expect(result.pitchID == second.id)
        let merged = PitchMemory.merge(second.id, into: first.id, in: result.pitches)
        #expect(merged.count == 1)
    }

    @Test func aSmallPitchMarkedAgainDoesNotMakeASecondSavedPitch() {
        let saved = pitch("Small", cx: 0, length: 37, width: 27)
        let outline = rectangle(cx: 4, cy: 0, length: 37, width: 27)
        let result = PitchMemory.remember(ConfirmedOutline(corners: outline, source: .watch, confirmedByPlayer: true),
                                          into: [saved], now: now, strings: english)
        #expect(result.pitches.count == 1)
        #expect(result.pitchID == saved.id)
        #expect(result.pitches[0].corners == outline)
    }

    @Test func theMemoryOfDeletedPitchesUsesTheSameRule() {
        let small = rectangle(cx: 0, cy: 0, length: 37, width: 27)
        let deleted = [DeletedPitch(corners: small, osmIDs: [], deletedAt: now)]
        let sameGround = OSMPitch(id: 60, name: nil, outline: rectangle(cx: 4, cy: 0, length: 37, width: 27))
        let neighbour = OSMPitch(id: 61, name: nil, outline: rectangle(cx: 37, cy: 0, length: 37, width: 27))
        #expect(PitchMemory.notDeleted([sameGround, neighbour], deleted: deleted).map(\.id) == [61])
        #expect(PitchMemory.restoring(rectangle(cx: 4, cy: 0, length: 37, width: 27), osmID: nil, in: deleted).isEmpty)
        #expect(PitchMemory.restoring(rectangle(cx: 37, cy: 0, length: 37, width: 27), osmID: nil, in: deleted) == deleted)
    }

    @Test func aConfirmedOutlineOnASavedGroundUpdatesItInsteadOfDuplicating() throws {
        let home = PitchCalibration(name: "Sokol Lipová", corners: rectangle(cx: 0, cy: 0), source: .openStreetMap, osmID: 42)
        let away = pitch("Away", cx: 3000)
        let adjusted = rectangle(cx: 3, cy: -2, length: 104, width: 67)

        let result = PitchMemory.remember(ConfirmedOutline(corners: adjusted, source: .manual, confirmedByPlayer: true),
                                          into: [home, away], now: now, strings: english)

        #expect(result.pitches.count == 2)
        #expect(result.pitchID == home.id)
        #expect(!result.needsPlaceName)
        let updated = try #require(result.pitches.first { $0.id == home.id })
        #expect(updated.corners == adjusted)
        #expect(updated.source == .manual)
        #expect(updated.name == "Sokol Lipová")
        let savedAt = try #require(updated.savedAt)
        #expect(savedAt == now)
        let hasOSMID = updated.osmID != nil
        #expect(!hasOSMID)
    }

    @Test func anOutlineTheAppFoundNeverOverwritesTheOnesThePlayerConfirmed() throws {
        let marked = pitch("Marked on the watch", cx: 0)
        let mapped = OSMPitch(id: 77, name: "Hlavní hřiště", outline: rectangle(cx: 2, cy: 1, length: 106, width: 69))

        let result = PitchMemory.remember(ConfirmedOutline(corners: mapped.outline, source: .openStreetMap, osm: mapped, confirmedByPlayer: false),
                                          into: [marked], now: now, strings: english)

        #expect(result.pitches.count == 1)
        let kept = try #require(result.pitches.first)
        #expect(kept.corners == marked.corners)
        #expect(kept.source == .watch)
        #expect(kept.name == "Marked on the watch")
    }

    @Test func theSameMappedPitchIsSavedOnceEvenWhenTheOutlinesDiffer() {
        let saved = PitchCalibration(name: "Mapped", corners: rectangle(cx: 0, cy: 0), source: .openStreetMap, osmID: 9)
        let result = PitchMemory.remember(ConfirmedOutline(corners: rectangle(cx: 40, cy: 0, length: 60, width: 40), source: .openStreetMap,
                                                           osmID: 9, confirmedByPlayer: false),
                                          into: [saved], now: now, strings: english)
        #expect(result.pitches.count == 1)
        #expect(result.pitchID == saved.id)
    }

    /// Any change to the saved pitches re-analyses every session (ROZHODNUTI T2), so finding a known pitch on the
    /// map again after a session must leave the list exactly as it was.
    @Test func findingASavedPitchAgainChangesNothing() {
        let saved = PitchCalibration(name: "Mapped", corners: rectangle(cx: 0, cy: 0), source: .openStreetMap, osmID: 9,
                                     savedAt: now.addingTimeInterval(-86_400), namedAutomatically: true)
        let mapped = OSMPitch(id: 9, name: "Mapped", outline: rectangle(cx: 1, cy: 0))

        let result = PitchMemory.remember(ConfirmedOutline(corners: mapped.outline, source: .openStreetMap, osm: mapped,
                                                           confirmedByPlayer: false),
                                          into: [saved], now: now, strings: english)

        #expect(result.pitchID == saved.id)
        #expect(result.pitches == [saved])
    }

    @Test func aNewGroundIsAddedAndATypedNameRenamesAKnownOne() throws {
        let home = pitch("Pitch 1", cx: 0)
        let newID = UUID()

        let added = PitchMemory.remember(ConfirmedOutline(corners: rectangle(cx: 400, cy: 0), source: .watch, confirmedByPlayer: true),
                                         into: [home], now: now, newID: newID, strings: english)
        let renamed = PitchMemory.remember(ConfirmedOutline(corners: home.corners, source: .watch, name: "  Umělka ", confirmedByPlayer: true),
                                           into: [home], now: now, strings: english)

        #expect(added.pitches.count == 2)
        #expect(added.pitchID == newID)
        let new = try #require(added.pitches.last)
        #expect(new.name == "Pitch 2")
        let automaticName = new.namedAutomatically ?? false
        #expect(automaticName)
        #expect(added.needsPlaceName)
        let renamedPitch = try #require(renamed.pitches.first)
        #expect(renamedPitch.name == "Umělka")
        let stillAutomatic = renamedPitch.namedAutomatically == true
        #expect(!stillAutomatic)
    }

    // MARK: Naming

    @Test func automaticNamesComeFromTheMapThenTheAddressThenANumber() throws {
        let corners = rectangle(cx: 0, cy: 0)
        func named(_ osm: OSMPitch?, provisional: String? = nil, existing: [PitchCalibration] = []) -> PitchMemory.Remembered {
            PitchMemory.remember(ConfirmedOutline(corners: corners, source: osm == nil ? .watch : .openStreetMap, osm: osm,
                                                  confirmedByPlayer: true, provisionalName: provisional),
                                 into: existing, now: now, strings: english)
        }
        let all = OSMPitch(id: 1, name: "Hlavní hřiště", outline: corners, operatorName: "TJ Sokol Lipová", groundName: "Sportovní areál")
        let operatorOnly = OSMPitch(id: 2, name: " ", outline: corners, operatorName: "TJ Sokol Lipová", groundName: "Sportovní areál")
        let groundOnly = OSMPitch(id: 3, name: nil, outline: corners, groundName: "Sportovní areál Lipová")
        let unnamed = OSMPitch(id: 4, name: nil, outline: corners)
        let elsewhere = pitch("Pitch 1", cx: 3000)

        #expect((named(all).pitches.last?.name ?? "") == "Hlavní hřiště")
        #expect((named(operatorOnly).pitches.last?.name ?? "") == "TJ Sokol Lipová")
        #expect((named(groundOnly).pitches.last?.name ?? "") == "Sportovní areál Lipová")
        let fromMap = named(groundOnly)
        #expect(!fromMap.needsPlaceName)
        let numbered = named(unnamed, existing: [elsewhere])
        #expect((numbered.pitches.last?.name ?? "") == "Pitch 2")
        #expect(numbered.needsPlaceName)
        let watch = named(nil, provisional: "Pitch 29 Nov")
        #expect((watch.pitches.last?.name ?? "") == "Pitch 29 Nov")
        #expect(watch.needsPlaceName)

        // The address arrives: the automatic name gives way, a name the player typed meanwhile does not.
        let placed = try #require(PitchMemory.applyingPlace("Polní", to: watch.pitchID, provisionalName: "Pitch 29 Nov",
                                                            in: watch.pitches, strings: english))
        #expect((placed.last?.name ?? "") == "Pitch at Polní")
        let typed = PitchMemory.rename(watch.pitchID, to: "Umělka", in: watch.pitches)
        let ignored = PitchMemory.applyingPlace("Polní", to: watch.pitchID, provisionalName: "Pitch 29 Nov", in: typed, strings: english) == nil
        #expect(ignored)
    }

    @Test func automaticNamesStayUniqueAndNumbersSkipTakenOnes() {
        let taken = [pitch("Pitch at Polní", cx: 0), pitch("Pitch 2", cx: 500)]
        #expect(PitchMemory.unique("Pitch at Polní", among: taken, except: nil) == "Pitch at Polní 2")
        #expect(PitchMemory.unique("Pitch at Polní", among: taken, except: taken[0].id) == "Pitch at Polní")
        #expect(PitchMemory.numberedName(among: taken, strings: english) == "Pitch 3")
        #expect(PitchMemory.numberedName(among: [pitch("Pitch 2", cx: 0)], strings: english) == "Pitch 3")
        let czech = PitchStrings.strings(.cs).pitchAt("Polní")
        #expect(czech == "Hřiště – Polní")
    }

    @Test func anAutomaticNameGivesWayToTheMapsName() throws {
        let saved = PitchCalibration(name: "Pitch at Polní", corners: rectangle(cx: 0, cy: 0), source: .watch, namedAutomatically: true)
        let mapped = OSMPitch(id: 5, name: nil, outline: rectangle(cx: 1, cy: 0), groundName: "Sportovní areál Lipová")

        let result = PitchMemory.remember(ConfirmedOutline(corners: mapped.outline, source: .openStreetMap, osm: mapped, confirmedByPlayer: false),
                                          into: [saved], now: now, strings: english)

        let updated = try #require(result.pitches.first)
        #expect(updated.name == "Sportovní areál Lipová")
        #expect(updated.corners == saved.corners)
    }

    // MARK: Recognition

    @Test func theWatchRecognizesASavedPitchWithinTheRadius() {
        let home = WatchPitch(pitch("Home", cx: 0))
        let training = WatchPitch(pitch("Training", cx: 0, cy: 130))
        let small = WatchPitch(pitch("Five-a-side", cx: 30, cy: 0, length: 40, width: 20))
        let pitches = [home, training, small]

        let onHome = PitchMemory.recognize(at: at(-20, 10), among: pitches)
        let inTheSmallOne = PitchMemory.recognize(at: at(30, 0), among: pitches)
        let besideHome = PitchMemory.recognize(at: at(0, -34 - 80), among: pitches)
        let tooFar = PitchMemory.recognize(at: at(0, -34 - 120), among: pitches)
        let nearerTraining = PitchMemory.recognize(at: at(150, 110), among: pitches)
        #expect(onHome == home.id)
        #expect(inTheSmallOne == small.id)
        #expect(besideHome == home.id)
        let nothingNear = tooFar == nil
        #expect(nothingNear)
        #expect(nearerTraining == training.id)
    }

    @Test func theStartPositionNeedsFiveGoodFixes() {
        var fixes = (0..<4).map { LocationSample(time: Double($0), coordinate: at(0, 0), horizontalAccuracy: 6) }
        let tooFew = PitchMemory.startPosition(of: fixes) == nil
        #expect(tooFew)
        fixes.append(LocationSample(time: 4, coordinate: at(900, 900), horizontalAccuracy: 80))
        let stillTooFew = PitchMemory.startPosition(of: fixes) == nil
        #expect(stillTooFew)
        fixes.append(LocationSample(time: 5, coordinate: at(500, 0), horizontalAccuracy: 8))
        let start = PitchMemory.startPosition(of: fixes)
        let distance = start.map { Geo.distanceMeters($0, at(0, 0)) } ?? .infinity
        #expect(distance < 1)
    }

    @Test func theWatchPreselectsThePitchItStartedOn() {
        let home = WatchPitch(pitch("Home", cx: 0))
        var record = SessionRecord(kind: .training, startDate: now)
        record.locations = track(cx: 0, cy: 0, count: 30)

        let preselected = PitchMemory.preselected(record, among: [home])
        let elsewhere = PitchMemory.preselected(record, among: [WatchPitch(pitch("Away", cx: 3000))])

        #expect(preselected.details.pitchID == home.id)
        let choice = preselected.details.pitchChoice
        #expect(choice == PitchChoice.automatic)
        let untouched = elsewhere.details.pitchID == nil
        #expect(untouched)
    }

    @Test func afterSyncTheCoverageRuleConfirmsOrReplacesTheAutomaticChoice() {
        let home = pitch("Home", cx: 0)
        let training = pitch("Training", cx: 0, cy: 130)
        let pitches = [home, training]
        let onHome = track(cx: 0, cy: 0)
        let onTraining = track(cx: 0, cy: 130)
        let nowhere = track(cx: 2000, cy: 0)
        let automatic = SessionDetails(name: "Training", pitchID: home.id)
        var chosen = automatic
        chosen.pitchChoice = .automatic

        #expect(PitchMemory.check(chosen, track: onHome, pitches: pitches) == .keep)
        #expect(PitchMemory.check(chosen, track: onTraining, pitches: pitches) == .assign(training.id))
        #expect(PitchMemory.check(chosen, track: nowhere, pitches: pitches) == .lookUp)
        #expect(PitchMemory.check(SessionDetails(name: "x"), track: onTraining, pitches: pitches) == .assign(training.id))

        // The player's choice and sessions from before the choice was recorded stay as they are.
        var player = automatic
        player.pitchChoice = .player
        #expect(PitchMemory.check(player, track: onTraining, pitches: pitches) == .keep)
        #expect(PitchMemory.check(automatic, track: onTraining, pitches: pitches) == .keep)

        // Too little track for the coverage: the watch's choice stands, else the start position decides.
        let short = Array(onTraining.prefix(20))
        #expect(PitchMemory.check(chosen, track: short, pitches: pitches) == .keep)
        #expect(PitchMemory.check(SessionDetails(name: "x"), track: short, pitches: pitches) == .assign(training.id))
    }

    @Test func afterSyncASmallPitchInsideABigOneKeepsTheSessionsPlayedOnIt() {
        let home = pitch("Home", cx: 0)
        let small = pitch("Five-a-side", cx: 30, length: 40, width: 20)
        let onSmall = track(cx: 30, cy: 0, length: 36, width: 18)
        let onHome = track(cx: 0, cy: 0)
        var chosen = SessionDetails(name: "Training", pitchID: small.id)
        chosen.pitchChoice = .automatic

        for pitches in [[home, small], [small, home]] {
            #expect(PitchMemory.check(chosen, track: onSmall, pitches: pitches) == .keep)
            #expect(PitchMemory.check(SessionDetails(name: "x"), track: onSmall, pitches: pitches) == .assign(small.id))
            #expect(PitchMemory.check(chosen, track: onHome, pitches: pitches) == .assign(home.id))
        }
    }

    /// Z21: a long warm-up beside the pitch (or the bench) no longer drops the watch's choice: it stays from 30 % of the
    /// track when no other saved pitch holds more. 600 fixes, so no sampling: shares are exact.
    @Test func theWatchsChoiceStaysFromThirtyPercentWhenNoOtherPitchHoldsMore() {
        let home = pitch("Home", cx: 0)
        let side = pitch("Side", cx: 0, cy: 150)
        let pitches = [home, side]
        var chosen = SessionDetails(name: "Training", pitchID: home.id)
        chosen.pitchChoice = .automatic
        func beside(_ count: Int) -> [LocationSample] { track(cx: 0, cy: -100, length: 40, width: 20, count: count) }

        // 180 of 600 fixes (30 %) on Home, the rest on open ground 100 m away.
        #expect(PitchMemory.check(chosen, track: joined([track(cx: 0, cy: 0, count: 180), beside(420)]), pitches: pitches) == .keep)
        // 174 of 600 (29 %): the choice goes and the map is asked, as before.
        #expect(PitchMemory.check(chosen, track: joined([track(cx: 0, cy: 0, count: 174), beside(426)]), pitches: pitches) == .lookUp)
        // Side holds more (250 vs 200 fixes), neither reaches 60 %: the choice goes.
        let sideMore = joined([track(cx: 0, cy: 0, count: 200), track(cx: 0, cy: 150, count: 250), beside(150)])
        #expect(PitchMemory.check(chosen, track: sideMore, pitches: pitches) == .lookUp)
        // An equal share keeps it.
        let even = joined([track(cx: 0, cy: 0, count: 240), track(cx: 0, cy: 150, count: 240), beside(120)])
        #expect(PitchMemory.check(chosen, track: even, pitches: pitches) == .keep)
        // 60 % on Side still replaces the watch's choice.
        let mostlySide = joined([track(cx: 0, cy: 0, count: 200), track(cx: 0, cy: 150, count: 400)])
        #expect(PitchMemory.check(chosen, track: mostlySide, pitches: pitches) == .assign(side.id))
        // Without an automatic choice nothing is kept: the map is asked.
        #expect(PitchMemory.check(SessionDetails(name: "x"), track: joined([track(cx: 0, cy: 0, count: 180), beside(420)]),
                                  pitches: pitches) == .lookUp)
    }

    /// Z20: a deleted pitch, or another mapped pitch on its ground, is not added again from the map; a small pitch inside it
    /// and pitches elsewhere still are.
    @Test func aDeletedPitchDoesNotComeBackFromTheMap() {
        let mapped = PitchCalibration(name: "Stadion", corners: rectangle(cx: 0, cy: 0), source: .openStreetMap, osmID: 42)
        let other = pitch("Training", cx: 0, cy: 150)
        let result = PitchMemory.delete(mapped.id, from: [mapped, other], remembering: [], now: now)
        #expect(result.pitches.map(\.id) == [other.id])
        #expect(result.deleted == [DeletedPitch(corners: mapped.corners, osmIDs: [42], deletedAt: now)])

        let sameWay = OSMPitch(id: 42, name: "Stadion", outline: rectangle(cx: 0, cy: 0))
        let sameGround = OSMPitch(id: 77, name: nil, outline: rectangle(cx: 3, cy: 2))
        let smallInside = OSMPitch(id: 43, name: nil, outline: rectangle(cx: 30, cy: 0, length: 40, width: 20))
        let elsewhere = OSMPitch(id: 44, name: nil, outline: rectangle(cx: 0, cy: 300))
        let allowed = PitchMemory.notDeleted([sameWay, sameGround, smallInside, elsewhere], deleted: result.deleted)
        #expect(allowed.map(\.id) == [43, 44])
        #expect(PitchMemory.notDeleted([sameWay], deleted: []).count == 1)
        let unknown = PitchMemory.delete(UUID(), from: [other], remembering: result.deleted, now: now)
        #expect(unknown.pitches == [other] && unknown.deleted == result.deleted)
    }

    /// Z20: deleting a pitch the player marked (no map id) holds back the map's pitch on that ground; saving the ground
    /// again forgets the deletion, saving another ground does not.
    @Test func savingTheGroundAgainForgetsTheDeletion() {
        let marked = pitch("Ours", cx: 0)
        let deleted = PitchMemory.delete(marked.id, from: [marked], remembering: [], now: now).deleted
        let ids = deleted.first?.osmIDs ?? [99]
        #expect(ids.isEmpty)
        #expect(PitchMemory.notDeleted([OSMPitch(id: 50, name: nil, outline: rectangle(cx: 2, cy: 1))], deleted: deleted).isEmpty)
        #expect(PitchMemory.restoring(rectangle(cx: 1, cy: 0), osmID: nil, in: deleted).isEmpty)
        #expect(PitchMemory.restoring(rectangle(cx: 0, cy: 300), osmID: nil, in: deleted) == deleted)
        let mapped = [DeletedPitch(corners: rectangle(cx: 0, cy: 0), osmIDs: [42], deletedAt: now)]
        #expect(PitchMemory.restoring(rectangle(cx: 0, cy: 300), osmID: 42, in: mapped).isEmpty)
    }

    @Test func theDeletedListKeepsTheLatestFifty() {
        var pitches = (0..<51).map { pitch("P\($0)", cx: Double($0) * 1000) }
        let firstCorners = pitches[0].corners
        var deleted: [DeletedPitch] = []
        for i in 0..<51 {
            let result = PitchMemory.delete(pitches[0].id, from: pitches, remembering: deleted, now: now.addingTimeInterval(Double(i)))
            pitches = result.pitches
            deleted = result.deleted
        }
        #expect(deleted.count == PitchMemory.deletedPitchLimit)
        #expect(!deleted.contains { $0.corners == firstCorners })
    }

    @Test func theWatchGetsTheNearestPitchesToWhereThePlayerPlayedLast() throws {
        var pitches: [PitchCalibration] = []
        for i in 0..<12 {
            // Uneven spacing, so no two pitches are equally far from the one played last.
            var p = pitch("Pitch \(i)", cx: Double(i) * 1000 + Double(i * i))
            p.savedAt = now.addingTimeInterval(Double(i))
            pitches.append(p)
        }
        // The player last played on pitch 5.
        let usage = [pitches[5].id: PitchUsage(sessions: 3, lastUsed: now.addingTimeInterval(86_400))]

        let sent = PitchMemory.forWatch(pitches, usage: usage)

        #expect(sent.count == PitchMemory.watchPitchLimit)
        #expect(sent.first?.id == pitches[5].id)
        #expect(Set(sent.map(\.name)) == Set((1...8).map { "Pitch \($0)" }))
        var settings = WatchSettings(maxHeartRate: 190, halfMinutes: 45)
        settings.pitches = sent
        let bytes = try JSONEncoder().encode(settings).count
        #expect(bytes < 4_000)
        let decoded = try #require(WatchSettings(context: try settings.context()))
        #expect(decoded.pitches == sent)
    }

    // MARK: The list

    @Test func usageCountsSessionsAndSortsByLastUse() throws {
        let library = SessionLibrary(store: InMemorySessionStore())
        var settings = AppSettings()
        settings.pitches = DemoData.pitches
        for record in DemoData.library(now: now) {
            try library.save(record, settings: settings, now: now)
        }

        let usage = PitchMemory.usage(of: settings.pitches, summaries: try library.summaries())
        let home = try #require(usage[DemoData.pitch.id])
        let training = try #require(usage[DemoData.trainingPitch.id])
        #expect(home.sessions == 13)
        #expect(training.sessions == 21)
        let homeLast = try #require(home.lastUsed)
        let trainingLast = try #require(training.lastUsed)
        #expect(homeLast > trainingLast)
        let sorted = PitchMemory.sortedByLastUse(settings.pitches.reversed(), usage: usage)
        #expect(sorted.map(\.id) == [DemoData.pitch.id, DemoData.trainingPitch.id])

        // The trainings lie on the training pitch, so its heatmap is filled in.
        let trainingID = try #require(try library.summaries().first { $0.kind == .training }?.id)
        let (_, analysis) = try library.open(trainingID, settings: settings, now: now)
        let peak = analysis.heatmap?.values.max() ?? 0
        #expect(peak > 0)
    }

    @Test func mergingKeepsTheSessionsOfBothPitches() throws {
        let a = pitch("Sokol Lipová", cx: 0)
        let b = pitch("Pitch 2", cx: 3)
        let c = pitch("Pitch 3", cx: 6)
        var settings = AppSettings()
        settings.pitches = [a, b, c]
        let onB = SessionDetails(name: "Training", pitchID: b.id)
        let onC = SessionDetails(name: "Match", pitchID: c.id)

        settings.pitches = PitchMemory.merge(c.id, into: b.id, in: settings.pitches)
        settings.pitches = PitchMemory.merge(b.id, into: a.id, in: settings.pitches)

        #expect(settings.pitches.map(\.id) == [a.id])
        #expect(onB.pitch(in: settings)?.id == a.id)
        #expect(onC.pitch(in: settings)?.id == a.id)
        #expect((onC.pitch(in: settings)?.name ?? "") == "Sokol Lipová")

        var older = sessionSummary(start: now, details: onB)
        older.startDate = now.addingTimeInterval(-86_400)
        let usage = PitchMemory.usage(of: settings.pitches, summaries: [older, sessionSummary(start: now, details: onC)])
        let merged = try #require(usage[a.id])
        #expect(merged.sessions == 2)
        #expect(merged.lastUsed == now)
        let unchanged = PitchMemory.merge(a.id, into: a.id, in: settings.pitches)
        #expect(unchanged == settings.pitches)
    }

    /// The map's pitch merged into the player's own outline: the next lookup of that map pitch finds the merged one.
    @Test func aMergedMapPitchDoesNotComeBack() {
        let drawn = PitchCalibration(name: "Our half", corners: rectangle(cx: 0, cy: 0, length: 70, width: 45), source: .manual)
        let mapped = PitchCalibration(name: "Stadion", corners: rectangle(cx: 0, cy: 0), source: .openStreetMap, osmID: 42)
        let other = PitchCalibration(name: "Club", corners: rectangle(cx: 0, cy: 0, length: 60, width: 40), source: .openStreetMap,
                                     osmID: 41)
        for target in [drawn, other] {
            let merged = PitchMemory.merge(mapped.id, into: target.id, in: [target, mapped])
            let found = ConfirmedOutline(corners: rectangle(cx: 0, cy: 0), source: .openStreetMap, osmID: 42, confirmedByPlayer: false)
            let again = PitchMemory.remember(found, into: merged, now: now, strings: english)
            #expect(again.pitches.count == 1, "\(target.name)")
            #expect(again.pitchID == target.id)
        }
    }

    @Test func deletingAPitchLeavesItsSessionsOnTheEstimatedOutline() throws {
        var settings = AppSettings()
        settings.pitches = [DemoData.pitch]
        var record = DemoData.session(kind: .match, startDate: now, effort: 7, seed: 18)
        record.details.pitchID = DemoData.pitch.id

        settings.pitches = PitchMemory.delete(DemoData.pitch.id, from: settings.pitches)

        let fallsBack = record.details.pitch(in: settings) == nil
        #expect(fallsBack)
        let analysis = SessionAnalysis(record: record, settings: settings, context: AnalysisContext(currentYear: 2026))
        let hasHeatmap = analysis.heatmap != nil
        #expect(hasHeatmap)
    }

    @Test func renameIgnoresBlankNames() {
        let p = pitch("Home", cx: 0)
        #expect(PitchMemory.rename(p.id, to: "  ", in: [p]) == [p])
        #expect((PitchMemory.rename(p.id, to: "Umělka", in: [p]).first?.name ?? "") == "Umělka")
    }

    // MARK: Older data

    @Test func settingsSummariesAndDetailsFromBeforePitchMemoryStillDecode() throws {
        let oldSettings = #"""
        {"onboardingDone":true,"pitches":[{"id":"6F1D8E2A-3C41-4B7E-9A55-0D2C7B1E9F01","name":"Home ground","source":"openStreetMap","osmID":12,
        "corners":[{"latitude":49.2,"longitude":16.6},{"latitude":49.2,"longitude":16.601},{"latitude":49.201,"longitude":16.601},{"latitude":49.201,"longitude":16.6}]}]}
        """#
        let settings = try JSONDecoder().decode(AppSettings.self, from: Data(oldSettings.utf8))
        let saved = try #require(settings.pitches.first)
        let hasDate = saved.savedAt != nil
        let hasMerged = saved.mergedIDs != nil
        let hasAutomatic = saved.namedAutomatically != nil
        #expect(!hasDate && !hasMerged && !hasAutomatic)
        let osmID = saved.osmID ?? 0
        #expect(osmID == 12)
        #expect((settings.pitch(saved.id)?.name ?? "") == "Home ground")

        let details = try JSONDecoder().decode(SessionDetails.self, from: Data(#"{"name":"Training","notes":"","pitchID":"6F1D8E2A-3C41-4B7E-9A55-0D2C7B1E9F01"}"#.utf8))
        let hasChoice = details.pitchChoice != nil
        #expect(!hasChoice)

        let oldWatchSettings = try JSONEncoder().encode(WatchSettings(maxHeartRate: 190, halfMinutes: 45))
        let watch = try JSONDecoder().decode(WatchSettings.self, from: oldWatchSettings)
        let hasPitches = watch.pitches != nil
        #expect(!hasPitches)

        // A summary saved before the pitch link gets it from a one-time recompute.
        let store = InMemorySessionStore()
        let library = SessionLibrary(store: store)
        var record = DemoData.session(kind: .training, startDate: now, effort: 5, seed: 11)
        record.details.pitchID = saved.id
        var summary = try library.save(record, settings: settings, now: now)
        #expect(summary.pitchLink?.pitchID == saved.id)
        summary.pitchLink = nil
        try store.save(record, summary: summary)
        let recomputed = try library.reindexIfOutdated(settings: settings, now: now)
        #expect(recomputed)
        let filled = try library.summaries().first?.pitchLink?.pitchID
        #expect(filled == saved.id)
    }

    @Test func overpassAnswersNameUnnamedPitchesAfterTheirGround() throws {
        let json = """
        {"elements":[
          {"type":"way","id":10,"geometry":[{"lat":49.2000,"lon":16.6000},{"lat":49.2000,"lon":16.6014},{"lat":49.2006,"lon":16.6014},{"lat":49.2006,"lon":16.6000},{"lat":49.2000,"lon":16.6000}],
           "tags":{"leisure":"pitch","sport":"soccer","operator":"TJ Sokol Lipová"}},
          {"type":"way","id":11,"geometry":[{"lat":49.2010,"lon":16.6000},{"lat":49.2010,"lon":16.6014},{"lat":49.2016,"lon":16.6014},{"lat":49.2016,"lon":16.6000}],
           "tags":{"leisure":"pitch","sport":"soccer"}},
          {"type":"way","id":20,"geometry":[{"lat":49.1995,"lon":16.5995},{"lat":49.1995,"lon":16.6020},{"lat":49.2020,"lon":16.6020},{"lat":49.2020,"lon":16.5995},{"lat":49.1995,"lon":16.5995}],
           "tags":{"leisure":"sports_centre","name":"Sportovní areál Lipová"}}
        ]}
        """
        let pitches = try OverpassPitchQuery.parse(Data(json.utf8))

        #expect(pitches.map(\.id).sorted() == [10, 11])
        let first = try #require(pitches.first { $0.id == 10 })
        let second = try #require(pitches.first { $0.id == 11 })
        let firstName = PitchMemory.osmName(first) ?? ""
        let secondName = PitchMemory.osmName(second) ?? ""
        #expect(firstName == "TJ Sokol Lipová")
        #expect(secondName == "Sportovní areál Lipová")
        let query = OverpassPitchQuery.query(for: GeoBox.around(origin, radiusMeters: 300))
        #expect(query.contains("sports_centre|stadium"))
    }

    private func sessionSummary(start: Date, details: SessionDetails) -> SessionSummary {
        var record = SessionRecord(kind: .training, startDate: start)
        record.details = details
        let analysis = SessionAnalysis(record: record, settings: AppSettings(), context: AnalysisContext(currentYear: 2026))
        return SessionSummary(record: record, analysis: analysis)
    }
}
