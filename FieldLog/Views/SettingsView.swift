import SwiftUI

struct SettingsView: View {
    @Environment(VisitStore.self) private var store
    @Environment(SyncCoordinator.self) private var sync

    var body: some View {
        List {
            Section {
                LabeledContent("Connection") {
                    ConnectionLabel()
                        .labelStyle(.titleAndIcon)
                        .fixedSize()
                }
                LabeledContent("Last sync") {
                    if let date = store.lastSync {
                        Text(date, format: .dateTime.month(.abbreviated).day().hour().minute())
                    } else { Text("Never") }
                }
                if let error = sync.progressError {
                    Text(error).font(.subheadline).foregroundStyle(Color.warning)
                }
                if !store.outstanding.isEmpty || sync.progressError != nil {
                    Button(sync.uploadingID == nil ? "Sync now" : "Syncing…", systemImage: SyncStatus.syncing.icon) {
                        sync.retry(store.outstanding)
                    }
                    .disabled(!sync.online || sync.uploadingID != nil)
                }
            }
            .listRowBackground(Color.surface)
            if !store.outstanding.isEmpty {
                Section("Awaiting sync") {
                    ForEach(store.outstanding) { visit in
                        SyncDetailRow(visit: visit)
                    }
                }
                .listRowBackground(Color.surface)
            }
            #if DEBUG
            Section {
                DisclosureGroup("Developer options") {
                    @Bindable var sync = sync
                    Toggle("Simulate offline", isOn: $sync.simulateOffline)
                    Toggle("Fail next request", isOn: $sync.failNext)
                        .disabled(sync.serverUnavailable)
                    Toggle("Server unavailable", isOn: $sync.serverUnavailable)
                }
            }
            .listRowBackground(Color.surface)
            #endif
            if let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String {
                Text("FieldLog \(version)")
                    .font(.footnote)
                    .foregroundStyle(Color.fieldHint)
                    .frame(maxWidth: .infinity)
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
            }
        }
        .scrollContentBackground(.hidden)
        .background(Color.paper)
        .navigationTitle("Settings")
    }
}

private struct SyncDetailRow: View {
    let visit: Visit
    @Environment(SyncCoordinator.self) private var sync

    var body: some View {
        let status = sync.status(of: visit)
        HStack {
            VStack(alignment: .leading, spacing: 5) {
                Text(visit.shopName).font(.headline)
                Text(visit.createdAt, format: .dateTime.month(.abbreviated).day().hour().minute())
                    .font(.caption).foregroundStyle(.secondary)
                Label(status.rawValue, systemImage: status.icon)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(status == .failed ? Color.warning : Color.lagoonTint)
                if status != .syncing, let error = visit.lastError {
                    Text(error).font(.caption).foregroundStyle(.secondary)
                }
                if status == .pending, sync.online, let next = visit.retryAt, next > .now {
                    Text("Retry in \(next, style: .timer)").font(.caption).foregroundStyle(.secondary)
                }
            }
            Spacer()
            if status == .failed {
                Button("Retry") { sync.retry([visit]) }
                    .buttonStyle(.bordered)
                    .accessibilityLabel("Retry \(visit.shopName)")
                    .disabled(!sync.online)
            }
        }
        .padding(.vertical, 4)
    }
}
