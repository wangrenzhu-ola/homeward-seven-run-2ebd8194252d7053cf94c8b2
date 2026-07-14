import SwiftUI

struct ShareHandoffView: View {
    @ObservedObject var store: AppStore
    @State private var selectedIDs: Set<UUID> = []
    @State private var showingShare = false

    var body: some View {
        List {
            Section(header: Text("Choose each line"), footer: Text("Packet images and recognized page text are never included. Medicines remain excluded unless you select them.")) {
                ForEach(store.plan?.items ?? []) { item in
                    Button(action: { toggle(item.id) }) {
                        HStack {
                            Image(systemName: selectedIDs.contains(item.id) ? "checkmark.square.fill" : "square").foregroundColor(Theme.sage)
                            VStack(alignment: .leading) {
                                Text(item.title).foregroundColor(Theme.ink)
                                Text(item.reviewState == .confirmed ? "Confirmed • \(item.category.title)" : "Open question • \(item.category.title)")
                                    .font(.caption).foregroundColor(Theme.secondaryInk)
                            }
                        }
                    }.buttonStyle(PlainButtonStyle())
                }
            }
            Section(header: Text("Preview")) {
                Text(exportText).font(.system(.footnote, design: .monospaced))
            }
            Section {
                Button(action: { showingShare = true }) { Label("Share selected handoff", systemImage: "square.and.arrow.up") }
                    .disabled(selectedIDs.isEmpty)
            }
        }
        .listStyle(InsetGroupedListStyle())
        .navigationTitle("Redacted handoff")
        .sheet(isPresented: $showingShare) { ActivityView(items: [exportText]) }
    }

    private var exportText: String {
        guard let plan = store.plan else { return "" }
        return RedactedExport.text(plan: plan, selectedIDs: selectedIDs)
    }

    private func toggle(_ id: UUID) {
        if selectedIDs.contains(id) { selectedIDs.remove(id) } else { selectedIDs.insert(id) }
    }
}
