import Foundation
import SwiftData
import Testing
@testable import FieldLog

@MainActor
struct SyncCoordinatorTests {
    private let store: VisitStore
    private let api = RecordingAPI()
    private let sync: SyncCoordinator
    private let visit: Visit

    init() throws {
        store = try VisitStore(configuration: ModelConfiguration(isStoredInMemoryOnly: true))
        sync = SyncCoordinator(store: store, api: api, monitor: nil, retryDelays: [0.02, 0.02, 0.02])
        visit = try #require(Visit(draft: VisitDraft(shopName: "Maple Market", outcome: .order)))
        try store.insert(visit)
    }

    @Test("Offline visits upload automatically when connectivity returns")
    func reconnect() async throws {
        sync.setActive(true)
        #expect(sync.status(of: visit) == .pending)
        #expect(await api.attempts.isEmpty)

        sync.setConnected(true)
        #expect(sync.status(of: visit) == .syncing)
        try await waitForStatus(.synced)

        #expect(await api.attempts == [visit.id])
        #expect(store.outstanding.isEmpty)
        #expect(store.lastSync != nil)
    }

    @Test("A transient failure retries the same visit and clears retry state")
    func automaticRetry() async throws {
        await api.failNext(1)
        sync.setConnected(true)
        sync.setActive(true)
        try await waitForStatus(.synced)

        #expect(await api.attempts == [visit.id, visit.id])
        #expect(visit.failures == 0)
        #expect(visit.retryAt == nil)
        #expect(visit.lastError == nil)
        #expect(store.outstanding.isEmpty)
    }

    @Test("After three retries the visit stays queued until manual retry")
    func manualRetry() async throws {
        await api.failNext(4)
        sync.setConnected(true)
        sync.setActive(true)
        try await waitForStatus(.failed)

        #expect(await api.attempts.count == 4)
        #expect(store.outstanding.map(\.id) == [visit.id])
        #expect(visit.retryAt == nil)
        #expect(visit.lastError != nil)

        sync.retry([visit])
        try await waitForStatus(.synced)
        #expect(await api.attempts.count == 5)
        #expect(store.outstanding.isEmpty)
    }

    @Test("Reactivation and reconnect do not resubmit a synced visit")
    func noDuplicateUpload() async throws {
        sync.setConnected(true)
        sync.setActive(true)
        try await waitForStatus(.synced)

        sync.setActive(false)
        sync.setConnected(false)
        sync.setActive(true)
        sync.setConnected(true)

        #expect(sync.uploadingID == nil)
        #expect(sync.status(of: visit) == .synced)
        #expect(await api.attempts == [visit.id])
    }

    private func waitForStatus(_ expected: SyncStatus) async throws {
        let deadline = ContinuousClock.now + .seconds(3)
        while sync.status(of: visit) != expected && ContinuousClock.now < deadline {
            try await Task.sleep(for: .milliseconds(10))
        }
        try #require(sync.status(of: visit) == expected)
    }
}

private actor RecordingAPI: VisitAPI {
    private(set) var attempts: [UUID] = []
    private var failuresRemaining = 0

    func failNext(_ count: Int) {
        failuresRemaining = count
    }

    func submit(_ upload: VisitUpload) async throws {
        attempts.append(upload.id)
        if failuresRemaining > 0 {
            failuresRemaining -= 1
            throw URLError(.timedOut)
        }
    }
}
