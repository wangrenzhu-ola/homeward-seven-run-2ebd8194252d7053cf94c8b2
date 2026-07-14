import SwiftUI

struct RootTabView: View {
    @ObservedObject var store: AppStore

    var body: some View {
        TabView {
            NavigationView { PacketCaptureView(store: store) }
                .navigationViewStyle(StackNavigationViewStyle())
                .tabItem { Label("Packet", systemImage: "doc.viewfinder") }
            NavigationView { ReviewView(store: store) }
                .navigationViewStyle(StackNavigationViewStyle())
                .tabItem { Label("Review", systemImage: "checkmark.circle") }
            NavigationView { BoardView(store: store) }
                .navigationViewStyle(StackNavigationViewStyle())
                .tabItem { Label("Seven days", systemImage: "calendar") }
            NavigationView { MoreView(store: store) }
                .navigationViewStyle(StackNavigationViewStyle())
                .tabItem { Label("More", systemImage: "ellipsis.circle") }
        }
        .paperBackground()
    }
}
