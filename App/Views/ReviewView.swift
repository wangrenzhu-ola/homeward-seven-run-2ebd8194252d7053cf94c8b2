import SwiftUI

struct ReviewView: View {
    @ObservedObject var store: AppStore
    @State private var newItem: PlanItem?

    var body: some View {
        List {
            reviewStatus
            itemSections
            teachBackSection
        }
        .listStyle(InsetGroupedListStyle())
        .navigationTitle("Verify each line")
        .toolbar {
            Button(action: beginManualItem) { Image(systemName: "plus") }
                .accessibilityLabel("Add an instruction manually")
        }
        .sheet(item: $newItem) { item in
            NavigationView {
                ItemEditorView(item: item, pages: store.plan?.pages ?? [], isNew: true, imageProvider: store.image, onSave: { store.addManualItem($0); newItem = nil }, onDelete: nil)
            }
            .navigationViewStyle(StackNavigationViewStyle())
        }
    }

    private var reviewStatus: some View {
        Section {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "quote.bubble").font(.title2).foregroundColor(Theme.accent)
                VStack(alignment: .leading, spacing: 5) {
                    Text("Source first").font(.headline)
                    Text("Open the printed snippet, edit what the app drafted, and confirm only what you can verify. Conflicts stay questions.")
                        .font(.subheadline).foregroundColor(Theme.secondaryInk)
                }
            }
        }
    }

    @ViewBuilder private var itemSections: some View {
        if let items = store.plan?.items, items.isEmpty {
            Section {
                VStack(alignment: .leading, spacing: 10) {
                    Label("No draft items", systemImage: "square.and.pencil").font(.headline)
                    Text("Read packet text on the Packet tab, or add the first instruction manually.").foregroundColor(Theme.secondaryInk)
                    Button("Add an item", action: beginManualItem)
                }.padding(.vertical, 8)
            }
        } else {
            ForEach(InstructionCategory.allCases) { category in
                let items = store.plan?.items.filter { $0.category == category } ?? []
                if !items.isEmpty {
                    Section(header: Text(category.title)) {
                        ForEach(items) { item in
                            NavigationLink(destination: ItemEditorView(item: item, pages: store.plan?.pages ?? [], isNew: false, imageProvider: store.image, onSave: store.replaceItem, onDelete: { store.deleteItem(id: item.id) })) {
                                ReviewItemRow(item: item)
                            }
                        }
                    }
                }
            }
        }
    }

    private var teachBackSection: some View {
        Section(header: Text("Teach-back check"), footer: Text("This confirms you reviewed ownership and timing. It is not clinical approval.")) {
            Toggle("I reviewed who owns each confirmed step, what it says, and when it happens.", isOn: Binding(get: { store.plan?.teachBackConfirmed ?? false }, set: store.setTeachBack))
                .toggleStyle(SwitchToggleStyle(tint: Theme.sage))
        }
    }

    private func beginManualItem() {
        let page = store.plan?.pages.first
        let sources = page.map { [SourceStatement(pageID: $0.id, pageNumber: $0.order, snippet: "Manual entry linked to this page")] } ?? []
        newItem = PlanItem(category: .homeCare, title: "", detail: "", reviewState: .draft, sources: sources, wasUserEdited: true)
    }
}

private struct ReviewItemRow: View {
    let item: PlanItem

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: stateIcon).foregroundColor(stateColor).frame(width: 22)
            VStack(alignment: .leading, spacing: 4) {
                Text(item.title.isEmpty ? "Untitled instruction" : item.title).font(.body).lineLimit(2)
                HStack(spacing: 6) {
                    Text(stateLabel)
                    if item.wasUserEdited { Text("• Edited") }
                    if let source = item.sources.first { Text("• Page \(source.pageNumber)") }
                }.font(.caption).foregroundColor(Theme.secondaryInk)
            }
        }.padding(.vertical, 3)
    }

    private var stateLabel: String {
        switch item.reviewState { case .draft: return "Needs review"; case .lowConfidence: return "Low confidence"; case .conflict: return "Clarify"; case .incomplete: return "Missing detail"; case .confirmed: return "Confirmed" }
    }
    private var stateIcon: String { item.reviewState == .confirmed ? "checkmark.seal.fill" : item.reviewState == .conflict ? "arrow.triangle.branch" : "exclamationmark.circle.fill" }
    private var stateColor: Color { item.reviewState == .confirmed ? Theme.sage : item.reviewState == .conflict ? Theme.accent : Theme.warning }
}
