import SwiftUI

private enum CaptureSheet: String, Identifiable {
    case camera
    case pdf
    var id: String { rawValue }
}

struct PacketCaptureView: View {
    @ObservedObject var store: AppStore
    @State private var sheet: CaptureSheet?

    var body: some View {
        List {
            PacketHeaderSection()
                .listRowBackground(Theme.paper)
            captureActions
            pageSection
            analysisSection
        }
        .listStyle(InsetGroupedListStyle())
        .navigationTitle("Packet")
        .toolbar { EditButton().disabled(store.plan?.pages.isEmpty ?? true) }
        .sheet(item: $sheet) { destination in
            switch destination {
            case .camera:
                CameraPicker(onImage: store.addPage)
            case .pdf:
                PDFPicker(onImages: { $0.forEach(store.addPage) }, onError: { store.message = $0 })
            }
        }
    }

    private var captureActions: some View {
        Section(header: Text("Add the complete packet"), footer: Text("Check that every page is present and in order before analysis.")) {
            Button(action: { sheet = .camera }) { Label("Photograph a page", systemImage: "camera") }
                .accessibilityIdentifier("capture.camera")
            Button(action: { sheet = .pdf }) { Label("Import a PDF", systemImage: "doc") }
                .accessibilityIdentifier("capture.pdf")
        }
    }

    private var pageSection: some View {
        Section(header: Text("Page order")) {
            if let pages = store.plan?.pages, !pages.isEmpty {
                ForEach(pages) { page in PageRow(page: page, image: store.image(for: page), rotate: { store.rotatePage(id: page.id) }, remove: { store.removePage(id: page.id) }) }
                    .onMove(perform: store.movePages)
            } else {
                Label("No pages yet", systemImage: "doc.badge.plus").foregroundColor(Theme.secondaryInk)
            }
        }
    }

    private var analysisSection: some View {
        Section(header: Text("Prepare the draft"), footer: Text("On-device recognition and cloud results are drafts. Nothing becomes a task until you confirm it in Review.")) {
            Button(action: store.recognizePages) {
                Label(store.isWorking ? "Reading pages…" : "Read text on this device", systemImage: "text.viewfinder")
            }
            .disabled(store.isWorking || (store.plan?.pages.isEmpty ?? true))
            Toggle("Allow Kimi cloud analysis for this packet", isOn: Binding(get: { store.plan?.cloudConsent ?? false }, set: store.setCloudConsent))
                .toggleStyle(SwitchToggleStyle(tint: Theme.sage))
            if store.plan?.cloudConsent == true {
                Text("Recognized packet text may be sent to the configured Kimi provider. Review provider region and retention terms before continuing. Content and credentials are never logged by the app.")
                    .font(.footnote).foregroundColor(Theme.secondaryInk)
                Button(action: store.analyzeWithKimi) { Label("Create Kimi-assisted draft", systemImage: "sparkles") }
                    .disabled(store.isWorking || store.plan?.pages.isEmpty == true)
            } else {
                Label("Cloud analysis was not performed. On-device text, manual entry, source-page linking, confirmation, and the seven-day board remain available.", systemImage: "iphone.and.arrow.forward")
                    .font(.footnote)
                    .foregroundColor(Theme.secondaryInk)
            }
        }
    }
}

private struct PacketHeaderSection: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("One stay. One packet. Seven days.").font(.system(.title2, design: .serif)).fontWeight(.bold)
            Text("Retake blur, remove duplicates, and drag pages into the printed order.").foregroundColor(Theme.secondaryInk)
        }
        .padding(.vertical, 8)
    }
}

private struct PageRow: View {
    let page: PacketPage
    let image: UIImage?
    let rotate: () -> Void
    let remove: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Group {
                if let image { Image(uiImage: image).resizable().scaledToFill() }
                else { Color.gray.opacity(0.2).overlay(Image(systemName: "doc")) }
            }
            .frame(width: 54, height: 68).clipped().cornerRadius(6)
            VStack(alignment: .leading, spacing: 4) {
                Text("Page \(page.order)").font(.headline)
                Label(qualityText, systemImage: qualityIcon).font(.caption).foregroundColor(qualityColor)
            }
            Spacer()
            Menu {
                Button("Rotate", action: rotate)
                Button("Remove", action: remove)
            } label: { Image(systemName: "ellipsis.circle").padding(8) }
            .accessibilityLabel("Actions for page \(page.order)")
        }
    }

    private var qualityText: String {
        switch page.quality { case .ready: return "Text ready"; case .unreadable: return "Retake or enter manually"; case .needsReview: return "Not read yet" }
    }
    private var qualityIcon: String { page.quality == .ready ? "checkmark.circle.fill" : "exclamationmark.circle.fill" }
    private var qualityColor: Color { page.quality == .ready ? Theme.sage : Theme.warning }
}
