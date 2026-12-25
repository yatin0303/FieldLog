enum SyncStatus: String {
    case synced = "Synced"
    case syncing = "Syncing"
    case pending = "Pending"
    case failed = "Failed"

    var icon: String {
        switch self {
        case .synced: "icloud"
        case .syncing: "arrow.triangle.2.circlepath"
        case .pending: "clock"
        case .failed: "exclamationmark.triangle"
        }
    }
}
