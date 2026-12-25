import Foundation
import SwiftData

@Model
final class Visit {
    @Attribute(.unique) var id: UUID
    var createdAt: Date
    var shopName: String
    var outcome: Outcome
    var note: String
    @Attribute(.externalStorage) var photo: Data?

    var syncedAt: Date?
    var retryAt: Date?
    var failures = 0
    var lastError: String?

    // An interrupted upload stays eligible for a retry on the next launch.
    var failed: Bool { syncedAt == nil && lastError != nil && retryAt == nil }

    init?(draft: VisitDraft) {
        guard let outcome = draft.outcome, !draft.trimmedName.isEmpty else { return nil }
        id = UUID()
        createdAt = .now
        shopName = draft.trimmedName
        self.outcome = outcome
        note = draft.note.trimmingCharacters(in: .whitespacesAndNewlines)
        photo = draft.photo
    }

    func resetRetries() {
        failures = 0
        retryAt = nil
        lastError = nil
    }
}
