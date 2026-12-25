import Foundation
import SwiftData
import Observation

@MainActor
@Observable
final class VisitStore {
    private enum SaveError: Error { case visitNotFound }

    private let container: ModelContainer
    private let context: ModelContext
    private(set) var today: [Visit] = []
    private(set) var outstanding: [Visit] = []
    private(set) var lastSync: Date?
    private(set) var day = Date.now
    var errorMessage: String?

    init(configuration: ModelConfiguration = ModelConfiguration()) throws {
        container = try ModelContainer(for: Visit.self, configurations: configuration)
        context = ModelContext(container)
        context.autosaveEnabled = false
        try load()
    }

    private func load() throws {
        let now = Date.now
        let calendar = Calendar.autoupdatingCurrent
        guard let interval = calendar.dateInterval(of: .day, for: now) else { return }
        let start = interval.start
        let end = interval.end
        let daily = FetchDescriptor<Visit>(
            predicate: #Predicate { $0.createdAt >= start && $0.createdAt < end },
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )
        let queue = FetchDescriptor<Visit>(
            predicate: #Predicate { $0.syncedAt == nil },
            sortBy: [SortDescriptor(\.createdAt)]
        )
        var latest = FetchDescriptor<Visit>(sortBy: [SortDescriptor(\.syncedAt, order: .reverse)])
        latest.fetchLimit = 1
        let dailyVisits = try context.fetch(daily)
        let waiting = try context.fetch(queue)
        let latestSync = try context.fetch(latest).first?.syncedAt
        today = dailyVisits
        outstanding = waiting
        lastSync = latestSync
        day = now
    }

    func refresh() {
        do {
            try load()
        } catch {
            errorMessage = "Couldn't refresh visits. Reopen FieldLog to try again."
        }
    }

    func insert(_ visit: Visit) throws {
        let id = visit.id
        context.insert(visit)
        try commit()
        guard try containsVisit(id: id) else { throw SaveError.visitNotFound }
    }

    func containsVisit(id: UUID) throws -> Bool {
        // Check the persistent store independently of the writing context's cached models.
        let query = FetchDescriptor<Visit>(predicate: #Predicate { $0.id == id })
        return try ModelContext(container).fetchCount(query) > 0
    }

    func commit() throws {
        do {
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
        // A read error after a successful save must never prompt a duplicate insert.
        refresh()
    }
}
