import AppCore
import SwiftUI
import UIKit

extension AppModel {
    /// One deletion waiting for its "Undo" time to pass.
    struct Removal {
        var message: String
        /// Removes it for good; empty for a deletion that already happened and is only put back by `undo`.
        var commit: () -> Void = {}
        var undo: () -> Void = {}
    }

    func delete(_ removal: Removal, key: String) {
        pendingDelete.delete(removal, key: key)?.commit()
        guard let id = pendingDelete.pending?.id else { return }
        let voiceOver = UIAccessibility.isVoiceOverRunning
        let spoken = "\(removal.message). \(UndoStrings.current.undo)"
        AccessibilityNotification.Announcement(spoken).post()
        Task {
            try? await Task.sleep(for: .seconds(PendingDelete<Removal>.seconds(voiceOver: voiceOver)))
            pendingDelete.expire(id)?.commit()
        }
    }

    func undoDelete() {
        pendingDelete.undo()?.undo()
    }

    func finishPendingDelete() {
        pendingDelete.finish()?.commit()
    }

    /// Whether the item is deleted as far as its list is concerned.
    func isDeleting(_ kind: String, _ id: some CustomStringConvertible) -> Bool {
        pendingDelete.hides("\(kind):\(id)")
    }

    private func delete(_ kind: String, _ id: some CustomStringConvertible, _ message: String, commit: @escaping () -> Void) {
        delete(Removal(message: message, commit: commit), key: "\(kind):\(id)")
    }

    func deleteWithUndo(fixture id: String) {
        delete("fixture", id, UndoStrings.current.matchDeleted) { [weak self] in self?.deleteFixture(id) }
    }

    func deleteWithUndo(training id: UUID) {
        delete("training", id, UndoStrings.current.trainingDeleted) { [weak self] in
            guard let self else { return }
            updateSchedule(WeeklySchedule(sessions: settings.schedule.sessions.filter { $0.id != id }))
        }
    }

    func deleteWithUndo(pitch id: UUID) {
        delete("pitch", id, UndoStrings.current.pitchDeleted) { [weak self] in self?.deletePitch(id) }
    }

    func deleteWithUndo(myRun id: UUID) {
        delete("myRun", id, UndoStrings.current.runDeleted) { [weak self] in self?.deleteRun(id) }
    }

    func deleteWithUndo(videoTest id: UUID) {
        delete("videoTest", id, UndoStrings.current.testDeleted) { [weak self] in self?.deleteVideoTest(id) }
    }

    func removeWhenWherePlanWithUndo() {
        delete("plan", "whenWhere", UndoStrings.current.planRemoved) { [weak self] in self?.setWhenWherePlan(nil) }
    }

    /// The photo goes at once, so every card shows it gone; "Undo" saves it again.
    func removePlayerPhotoWithUndo() {
        guard let photo = playerPhoto else { return }
        setPlayerPhoto(nil)
        delete(Removal(message: UndoStrings.current.photoRemoved, undo: { [weak self] in
            // A photo chosen meanwhile stays.
            if self?.playerPhoto == nil { self?.setPlayerPhoto(photo) }
        }), key: "photo")
    }
}
