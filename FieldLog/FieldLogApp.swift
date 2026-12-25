import SwiftUI

@main
struct FieldLogApp: App {
    @State private var store: VisitStore?
    @State private var sync: SyncCoordinator?
    @State private var unableToOpen = false

    var body: some Scene {
        WindowGroup {
            if let store, let sync {
                MainTabView()
                    .environment(store)
                    .environment(sync)
                    .tint(.lagoonTint)
            } else if unableToOpen {
                ContentUnavailableView {
                    Label("Can't open visits", systemImage: "externaldrive.badge.exclamationmark")
                } description: {
                    Text("Check available device storage and try again.")
                } actions: {
                    Button("Try again", action: openStore)
                }
            } else {
                ProgressView().onAppear(perform: openStore)
            }
        }
    }

    private func openStore() {
        do {
            let store = try VisitStore()
            self.store = store
            sync = SyncCoordinator(store: store)
        } catch {
            unableToOpen = true
        }
    }
}
