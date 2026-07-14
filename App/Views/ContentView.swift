import SwiftUI

struct ContentView: View {
    @ObservedObject var store: AppStore

    var body: some View {
        Group {
            if store.plan == nil {
                WelcomeView(store: store)
            } else {
                RootTabView(store: store)
            }
        }
        .alert(isPresented: Binding(get: { store.message != nil }, set: { if !$0 { store.message = nil } })) {
            Alert(title: Text("Homeward Seven"), message: Text(store.message ?? ""), dismissButton: .default(Text("OK")))
        }
    }
}
