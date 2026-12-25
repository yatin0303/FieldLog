import SwiftUI

struct MainTabView: View {
    enum Destination { case home, visits, settings }

    @Environment(VisitStore.self) private var store
    @Environment(SyncCoordinator.self) private var sync
    @Environment(\.scenePhase) private var phase
    @State private var selected = Destination.home

    var body: some View {
        TabView(selection: $selected) {
            NavigationStack {
                HomeView { selected = .visits }
            }
            .tabItem { Label("Home", systemImage: "house.fill") }
            .tag(Destination.home)

            NavigationStack {
                TodayVisitsView { selected = .home }
            }
            .tabItem { Label("Today's Visits", systemImage: "list.bullet.rectangle") }
            .tag(Destination.visits)

            NavigationStack { SettingsView() }
                .tabItem { Label("Settings", systemImage: "gearshape.fill") }
                .badge(store.outstanding.filter(\.failed).count)
                .tag(Destination.settings)
        }
        .onChange(of: phase, initial: true) { _, phase in
            if phase != .inactive { sync.setActive(phase == .active) }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in
            store.refresh()
            sync.schedule()
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in
            store.refresh()
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSSystemTimeZoneDidChange)) { _ in
            store.refresh()
        }
        .alert("Storage issue", isPresented: Binding(
            get: { store.errorMessage != nil },
            set: { if !$0 { store.errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(store.errorMessage ?? "")
        }
    }
}
