import SwiftUI

struct MainTabView: View {
    enum Destination { case home, visits, settings }

    @State private var selected = Destination.home

    var body: some View {
        TabView(selection: $selected) {
            NavigationStack {
                Text("Home")
            }
            .tabItem { Label("Home", systemImage: "house.fill") }
            .tag(Destination.home)

            NavigationStack {
                Text("Today's Visits")
            }
            .tabItem { Label("Today's Visits", systemImage: "list.bullet.rectangle") }
            .tag(Destination.visits)

            NavigationStack {
                Text("Settings")
            }
            .tabItem { Label("Settings", systemImage: "gearshape.fill") }
            .tag(Destination.settings)
        }
    }
}
