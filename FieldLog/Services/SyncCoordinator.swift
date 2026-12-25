import Foundation
import Network
import Observation

@Observable
@MainActor
final class SyncCoordinator {
    private let store: VisitStore
    private let api: any VisitAPI
    private let monitor: NWPathMonitor?
    private let delays: [TimeInterval]
    private var connected = false
    private var active = false
    @ObservationIgnored private var wakeUp: Task<Void, Never>?
    @ObservationIgnored private var upload: Task<Void, Never>?
    private(set) var uploadingID: UUID?
    private(set) var progressError: String?

    #if DEBUG
    var simulateOffline: Bool {
        didSet {
            UserDefaults.standard.set(simulateOffline, forKey: "simulateOffline")
            schedule()
        }
    }
    var failNext = false
    var serverUnavailable = false
    #endif

    var online: Bool {
        #if DEBUG
        connected && !simulateOffline
        #else
        connected
        #endif
    }

    init(
        store: VisitStore,
        api: any VisitAPI = MockVisitAPI(),
        monitor: NWPathMonitor? = NWPathMonitor(),
        retryDelays: [TimeInterval] = [2, 4, 8]
    ) {
        self.store = store
        self.api = api
        self.monitor = monitor
        self.delays = retryDelays
        #if DEBUG
        simulateOffline = monitor != nil && UserDefaults.standard.bool(forKey: "simulateOffline")
        #endif
        guard let monitor else { return }
        monitor.pathUpdateHandler = { [weak self] path in
            let available = path.status == .satisfied
            Task { @MainActor in
                self?.setConnected(available)
            }
        }
        monitor.start(queue: DispatchQueue(label: "FieldLog.Connectivity"))
    }

    func setConnected(_ available: Bool) {
        connected = available
        schedule()
    }

    func setActive(_ isActive: Bool) {
        active = isActive
        if active { store.refresh() }
        schedule()
    }

    func status(of visit: Visit) -> SyncStatus {
        if visit.syncedAt != nil { return .synced }
        if visit.id == uploadingID { return .syncing }
        return visit.failed ? .failed : .pending
    }

    func retry(_ visits: [Visit]) {
        guard online else { return }
        for visit in visits where visit.syncedAt == nil && visit.id != uploadingID {
            visit.resetRetries()
        }
        if saveProgress() { schedule() }
    }

    // Only one request can be in flight. A new save can interrupt a backoff timer.
    func schedule() {
        wakeUp?.cancel()
        wakeUp = nil
        guard active && online else {
            upload?.cancel()
            return
        }
        guard upload == nil else { return }
        let now = Date.now
        let queue = store.outstanding.filter { $0.syncedAt == nil && !$0.failed }
        if let visit = queue.first(where: { ($0.retryAt ?? .distantPast) <= now }) {
            uploadingID = visit.id
            upload = Task { await self.send(visit) }
        } else if let next = queue.compactMap(\.retryAt).min() {
            wakeUp = Task {
                do {
                    try await Task.sleep(for: .seconds(next.timeIntervalSince(now)))
                    schedule()
                } catch { /* Another trigger replaced this timer. */ }
            }
        }
    }

    private func send(_ visit: Visit) async {
        do {
            #if DEBUG
            if failNext || serverUnavailable {
                try await Task.sleep(for: .seconds(1))
                failNext = false
                throw URLError(.badServerResponse)
            }
            #endif
            try await api.submit(VisitUpload(visit))
            try Task.checkCancellation()
            visit.resetRetries()
            visit.syncedAt = .now
        } catch {
            if !Task.isCancelled {
                visit.lastError = "Server unavailable"
                visit.retryAt = delays.indices.contains(visit.failures)
                    ? Date.now.addingTimeInterval(delays[visit.failures]) : nil
                visit.failures += 1
            }
        }
        upload = nil
        uploadingID = nil
        if Task.isCancelled || saveProgress() { schedule() }
    }

    private func saveProgress() -> Bool {
        do {
            try store.commit()
            progressError = nil
            return true
        } catch {
            progressError = "Couldn't save sync progress. Your visits are safe. Try Sync now."
            return false
        }
    }
}
