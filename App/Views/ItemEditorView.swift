import SwiftUI

struct ItemEditorView: View {
    @Environment(\.presentationMode) private var presentationMode
    @State private var draft: PlanItem
    @State private var hasDueDate: Bool
    @State private var sourcePageID: UUID?
    @State private var showingDelete = false

    let pages: [PacketPage]
    let isNew: Bool
    let imageProvider: (PacketPage) -> UIImage?
    let onSave: (PlanItem) -> Void
    let onDelete: (() -> Void)?

    private var requiresClarification: Bool {
        draft.reviewState == .conflict
    }

    init(item: PlanItem, pages: [PacketPage], isNew: Bool, imageProvider: @escaping (PacketPage) -> UIImage?, onSave: @escaping (PlanItem) -> Void, onDelete: (() -> Void)?) {
        _draft = State(initialValue: item)
        _hasDueDate = State(initialValue: item.dueDate != nil)
        _sourcePageID = State(initialValue: item.sources.first?.pageID ?? pages.first?.id)
        self.pages = pages
        self.isNew = isNew
        self.imageProvider = imageProvider
        self.onSave = onSave
        self.onDelete = onDelete
    }

    var body: some View {
        Form {
            safetySection
            instructionSection
            sourceSection
            ownershipSection
            confirmationSection
            if onDelete != nil { deleteSection }
        }
        .navigationTitle(isNew ? "Add instruction" : "Review item")
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) { if isNew { Button("Cancel") { presentationMode.wrappedValue.dismiss() } } }
            ToolbarItem(placement: .navigationBarTrailing) { Button("Save", action: save).disabled(draft.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty) }
        }
        .alert(isPresented: $showingDelete) {
            Alert(title: Text("Delete this item?"), message: Text("Its source page stays in the packet."), primaryButton: .destructive(Text("Delete"), action: delete), secondaryButton: .cancel())
        }
    }

    private var safetySection: some View {
        Section {
            if draft.reviewState == .conflict {
                Label("The packet contains conflicting statements. Homeward Seven will not choose one.", systemImage: "arrow.triangle.branch")
                    .foregroundColor(Theme.accent)
                Button("Move this to Questions", action: convertToQuestion)
            } else if draft.reviewState == .lowConfidence || draft.reviewState == .incomplete {
                Label("Check the source page and supply the missing detail before confirming.", systemImage: "exclamationmark.triangle")
                    .foregroundColor(Theme.warning)
            }
        }
    }

    private var instructionSection: some View {
        Section(header: Text("Packet instruction")) {
            Picker("Category", selection: $draft.category) {
                ForEach(InstructionCategory.allCases) { Text($0.title).tag($0) }
            }
            TextField("Short title", text: $draft.title)
            ZStack(alignment: .topLeading) {
                if draft.detail.isEmpty { Text("What the packet says or what needs clarification").foregroundColor(.gray).padding(.top, 8).padding(.leading, 4) }
                TextEditor(text: $draft.detail).frame(minHeight: 90)
            }
        }
    }

    private var sourceSection: some View {
        Section(header: Text("Source"), footer: Text("The saved value can change, but the printed snippet remains visible.")) {
            if !pages.isEmpty {
                Picker("Linked page", selection: $sourcePageID) {
                    ForEach(pages) { Text("Page \($0.order)").tag(Optional($0.id)) }
                }
            }
            ForEach(draft.sources) { source in
                VStack(alignment: .leading, spacing: 5) {
                    Text("PAGE \(source.pageNumber)").font(.caption).fontWeight(.bold).foregroundColor(Theme.accent)
                    Text("“\(source.snippet)”").font(.system(.body, design: .serif))
                    if let page = pages.first(where: { $0.id == source.pageID }) {
                        NavigationLink(destination: SourcePageView(page: page, image: imageProvider(page))) {
                            Label("Open source page", systemImage: "doc.text.magnifyingglass")
                                .font(.subheadline)
                        }
                    }
                }.padding(.vertical, 4)
            }
            if draft.sources.isEmpty { Text("No source linked yet").foregroundColor(Theme.warning) }
        }
    }

    private var ownershipSection: some View {
        Section(header: Text("Who and when")) {
            TextField("Owner name", text: $draft.owner)
            Toggle("This instruction has a date or time", isOn: $hasDueDate)
                .disabled(requiresClarification)
            if hasDueDate {
                DatePicker("When", selection: Binding(get: { draft.dueDate ?? Date() }, set: { draft.dueDate = $0 }), displayedComponents: [.date, .hourAndMinute])
                Toggle("Optional local reminder", isOn: $draft.notificationEnabled)
                    .disabled(draft.reviewState != .confirmed || requiresClarification)
            }
            if requiresClarification {
                Text("A conflict cannot receive a date or reminder. Edit the item from the source statements or move it to Questions.")
                    .font(.footnote)
                    .foregroundColor(Theme.secondaryInk)
            }
        }
    }

    private var confirmationSection: some View {
        Section(header: Text("Review state")) {
            if draft.category == .questions {
                Label("Open question — not scheduled", systemImage: "questionmark.bubble")
                    .foregroundColor(Theme.accent)
            } else {
                Toggle("I verified this against the packet", isOn: Binding(get: { draft.reviewState == .confirmed }, set: { draft.reviewState = $0 ? .confirmed : .draft }))
                    .disabled(draft.reviewState == .conflict || draft.sources.isEmpty)
                    .toggleStyle(SwitchToggleStyle(tint: Theme.sage))
            }
        }
    }

    private var deleteSection: some View {
        Section { Button("Delete item") { showingDelete = true }.foregroundColor(.red) }
    }

    private func convertToQuestion() {
        draft.category = .questions
        draft.reviewState = .conflict
        draft.dueDate = nil
        draft.notificationEnabled = false
    }

    private func save() {
        if requiresClarification { hasDueDate = false }
        if !hasDueDate { draft.dueDate = nil; draft.notificationEnabled = false }
        if let pageID = sourcePageID, draft.sources.isEmpty, let page = pages.first(where: { $0.id == pageID }) {
            draft.sources = [SourceStatement(pageID: page.id, pageNumber: page.order, snippet: page.recognizedText.isEmpty ? "Manual entry linked to page \(page.order)" : page.recognizedText)]
        }
        draft.wasUserEdited = true
        onSave(draft)
        if isNew { presentationMode.wrappedValue.dismiss() }
    }

    private func delete() {
        onDelete?()
        presentationMode.wrappedValue.dismiss()
    }
}

private struct SourcePageView: View {
    let page: PacketPage
    let image: UIImage?

    var body: some View {
        ScrollView([.horizontal, .vertical]) {
            Group {
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .rotationEffect(.degrees(Double(page.rotationQuarterTurns * 90)))
                } else {
                    Label("The local page image is unavailable.", systemImage: "doc.badge.exclamationmark")
                        .padding(32)
                }
            }
            .padding()
        }
        .background(Theme.paper.ignoresSafeArea())
        .navigationTitle("Source page \(page.order)")
        .navigationBarTitleDisplayMode(.inline)
    }
}
