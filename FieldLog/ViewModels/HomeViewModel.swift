import Foundation
import Observation

@MainActor
@Observable
final class HomeViewModel {
    var draft = VisitDraft()
    var error: String?
    private var photoTask: Task<Void, Never>?
    private var pendingSave: (id: UUID, draft: VisitDraft)?
    var loadingPhoto: Bool { photoTask != nil }
    private(set) var savedID: UUID?

    var hasChanges: Bool { draft != VisitDraft() }
    var canSave: Bool { draft.isValid && !loadingPhoto }

    func discardDraft() {
        pendingSave = nil
        draft = VisitDraft()
    }

    func save(in store: VisitStore, sync: SyncCoordinator) {
        guard canSave else { return }
        do {
            // A failed verification read can follow a successful write. Check before retrying.
            if let previous = pendingSave, try store.containsVisit(id: previous.id) {
                store.refresh()
                guard draft == previous.draft else {
                    pendingSave = nil
                    sync.schedule()
                    error = "The previous visit was saved. Your edits are still here. Save again to log a separate visit."
                    return
                }
                savedID = previous.id
            } else {
                guard let visit = Visit(draft: draft) else { return }
                pendingSave = (visit.id, draft)
                try store.insert(visit)
                savedID = visit.id
            }
            discardDraft()
            sync.schedule()
        } catch {
            self.error = "Couldn't confirm this visit was saved. Your draft is still here. Check device storage and try again."
        }
    }

    func loadPhoto(_ load: @escaping @MainActor () async -> Data?) {
        cancelPhotoLoad()
        photoTask = Task {
            defer { if !Task.isCancelled { photoTask = nil } }
            guard let data = await load(), !Task.isCancelled,
                  let image = await PhotoProcessor.compress(data) else {
                if !Task.isCancelled { error = "Couldn't load the photo. Please choose another." }
                return
            }
            if !Task.isCancelled { draft.photo = image }
        }
    }

    func cancelPhotoLoad() {
        photoTask?.cancel()
        photoTask = nil
    }
}
