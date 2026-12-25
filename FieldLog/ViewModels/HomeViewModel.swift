import Foundation
import Observation

@MainActor
@Observable
final class HomeViewModel {
    var draft = VisitDraft()
    var error: String?
    private(set) var savedID: UUID?

    var hasChanges: Bool { draft != VisitDraft() }
    var canSave: Bool { draft.isValid }

    func discardDraft() {
        draft = VisitDraft()
    }

    func save(in store: VisitStore, sync: SyncCoordinator) {
        guard canSave, let visit = Visit(draft: draft) else { return }
        do {
            try store.insert(visit)
            savedID = visit.id
            discardDraft()
            sync.schedule()
        } catch {
            self.error = "Couldn't save this visit. Your draft is still here. Check device storage and try again."
        }
    }
}
