import Foundation

struct VisitUpload: Sendable {
    let id: UUID
    let shopName: String
    let outcome: Outcome
    let note: String
    let createdAt: Date
    let photo: Data?

    @MainActor
    init(_ visit: Visit) {
        id = visit.id
        shopName = visit.shopName
        outcome = visit.outcome
        note = visit.note
        createdAt = visit.createdAt
        photo = visit.photo
    }
}

protocol VisitAPI: Sendable {
    func submit(_ upload: VisitUpload) async throws
}

actor MockVisitAPI: VisitAPI {
    private var accepted = Set<UUID>()

    func submit(_ upload: VisitUpload) async throws {
        try await Task.sleep(for: .seconds(1))
        // The mock acknowledges the same ID safely on repeated submissions.
        accepted.insert(upload.id)
    }
}
