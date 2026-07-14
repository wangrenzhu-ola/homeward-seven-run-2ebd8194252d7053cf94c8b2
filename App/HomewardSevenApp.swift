import SwiftUI

@main
struct HomewardSevenApp: App {
    @StateObject private var store = AppStore.live()

    var body: some Scene {
        WindowGroup {
            ContentView(store: store)
                .accentColor(Theme.accent)
        }
    }
}
