import Foundation
import Observation

@MainActor
@Observable
final class HomeViewModel {
    var draft = VisitDraft()
    var error: String?
    private var photoTask: Task<Void, Never>?
    var loadingPhoto: Bool { photoTask != nil }
    private(set) var savedID: UUID?

    var hasChanges: Bool { draft != VisitDraft() }
    var canSave: Bool { draft.isValid && !loadingPhoto }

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
