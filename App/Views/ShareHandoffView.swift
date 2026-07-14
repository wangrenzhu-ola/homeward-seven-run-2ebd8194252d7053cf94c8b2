import SwiftUI

struct ShareHandoffView: View {
    @ObservedObject var store: AppStore
    @State private var selectedIDs: Set<UUID> = []
    @State private var exportFile: ExportFile?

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
                Button(action: prepareExport) { Label("Share selected handoff file", systemImage: "square.and.arrow.up") }
                    .disabled(selectedIDs.isEmpty)
            }
        }
        .listStyle(InsetGroupedListStyle())
        .navigationTitle("Redacted handoff")
        .sheet(item: $exportFile) { file in ActivityView(items: [file.url]) }
    }

    private var exportText: String {
        guard let plan = store.plan else { return "" }
        return RedactedExport.text(plan: plan, selectedIDs: selectedIDs)
    }

    private func toggle(_ id: UUID) {
        if selectedIDs.contains(id) { selectedIDs.remove(id) } else { selectedIDs.insert(id) }
    }

    private func prepareExport() {
        guard let plan = store.plan else { return }
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("HomewardSeven-Handoff", isDirectory: true)
        let url = directory.appendingPathComponent("selected-handoff.txt")
        do {
            try RedactedExport.writeTextFile(plan: plan, selectedIDs: selectedIDs, to: url)
            exportFile = ExportFile(url: url)
        } catch {
            store.message = "The redacted handoff file could not be created. Try again."
        }
    }
}

private struct ExportFile: Identifiable {
    let url: URL
    var id: URL { url }
}
