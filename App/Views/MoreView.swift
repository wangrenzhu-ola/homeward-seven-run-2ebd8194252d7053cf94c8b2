import SwiftUI

struct MoreView: View {
    @ObservedObject var store: AppStore
    @State private var showingDelete = false

    var body: some View {
        List {
            Section {
                NavigationLink(destination: ShareHandoffView(store: store)) { Label("Create a redacted handoff", systemImage: "square.and.arrow.up") }
                NavigationLink(destination: PrivacyView()) { Label("Privacy & safety", systemImage: "lock.shield") }
            }
            Section(header: Text("Current plan")) {
                HStack { Text("Name"); Spacer(); Text(store.plan?.eventLabel ?? "").foregroundColor(Theme.secondaryInk) }
                HStack { Text("Stored pages"); Spacer(); Text("\(store.plan?.pages.count ?? 0)").foregroundColor(Theme.secondaryInk) }
                HStack { Text("Cloud consent"); Spacer(); Text(store.plan?.cloudConsent == true ? "Allowed for this packet" : "Not allowed").foregroundColor(Theme.secondaryInk) }
            }
            Section(header: Text("Delete local health data"), footer: Text("Deletion removes packet images, recognized text, structured items, and pending reminders from this device.")) {
                Button("Delete this return-home plan") { showingDelete = true }.foregroundColor(.red)
            }
        }
        .listStyle(InsetGroupedListStyle())
        .navigationTitle("More")
        .alert(isPresented: $showingDelete) {
            Alert(title: Text("Delete the whole plan?"), message: Text("This cannot be undone. Export anything you need first."), primaryButton: .destructive(Text("Delete everything"), action: store.deletePlan), secondaryButton: .cancel())
        }
    }
}

private struct PrivacyView: View {
    var body: some View {
        List {
            Section(header: Text("Local by default")) {
                PrivacyRow(icon: "lock", title: "Protected storage", detail: "Packet images, recognized text, and the seven-day plan are stored in the app’s protected local container.")
                PrivacyRow(icon: "camera", title: "Camera", detail: "The camera opens only when you choose Photograph a page. The app does not use the microphone or continuous capture.")
                PrivacyRow(icon: "bell", title: "Notifications", detail: "A local reminder is requested only for a dated item you individually confirmed and enabled.")
            }
            Section(header: Text("Optional cloud analysis")) {
                Text("Kimi analysis is off until you consent for the current packet. When enabled, recognized packet text is sent only to the configured provider endpoint for bounded extraction. The app does not log packet content or credentials. If provider region or retention terms do not meet your needs, leave cloud analysis off and use on-device text plus manual entry.")
            }
            Section(header: Text("Safety boundary")) {
                Text("Homeward Seven organizes explicit packet statements. It does not diagnose, reconcile medicines, recommend a dose, monitor symptoms, contact providers, or guarantee notification delivery.")
                Text("For urgent symptoms, follow the emergency instructions printed in the discharge packet or contact local emergency services.").fontWeight(.semibold)
            }
        }
        .listStyle(InsetGroupedListStyle())
        .navigationTitle("Privacy & safety")
    }
}

private struct PrivacyRow: View {
    let icon: String
    let title: String
    let detail: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon).foregroundColor(Theme.sage).frame(width: 24)
            VStack(alignment: .leading, spacing: 4) { Text(title).font(.headline); Text(detail).font(.subheadline).foregroundColor(Theme.secondaryInk) }
        }.padding(.vertical, 4)
    }
}
