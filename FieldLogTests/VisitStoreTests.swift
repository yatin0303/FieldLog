import Foundation
import SwiftData
import Testing
@testable import FieldLog

@MainActor
struct VisitStoreTests {
    @Test("An offline visit remains queued after reopening the database")
    func offlineVisitSurvivesReopening() throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appending(path: "visits.store")
        let draft = VisitDraft(shopName: "Maple Market", outcome: .followUp, note: "Call Monday")
        let id: UUID

        do {
            let store = try VisitStore(configuration: ModelConfiguration(url: url))
            let visit = try #require(Visit(draft: draft))
            id = visit.id
            try store.insert(visit)
        }

        let reopened = try VisitStore(configuration: ModelConfiguration(url: url))
        let saved = try #require(reopened.outstanding.first)
        #expect(reopened.outstanding.count == 1)
        #expect(saved.id == id)
        #expect(saved.shopName == draft.shopName)
        #expect(saved.outcome == draft.outcome)
        #expect(saved.note == draft.note)
        #expect(saved.syncedAt == nil)
        #expect(saved.failures == 0)
    }
}
