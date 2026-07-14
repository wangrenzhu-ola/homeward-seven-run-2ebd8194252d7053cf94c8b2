import Foundation
import SwiftUI
import UIKit
import UserNotifications

@MainActor
final class AppStore: ObservableObject {
    @Published var plan: ReturnHomePlan?
    @Published var isWorking = false
    @Published var message: String?

    let repository: PlanRepository
    let packetDirectory: URL
    private let recognizer: TextRecognizer
    private let notifications: ReminderScheduler
    private let kimi = KimiExtractionClient()

    init(repository: PlanRepository, packetDirectory: URL, recognizer: TextRecognizer = TextRecognizer(), notifications: ReminderScheduler = ReminderScheduler()) {
        self.repository = repository
        self.packetDirectory = packetDirectory
        self.recognizer = recognizer
        self.notifications = notifications
        load()
    }

    static func live() -> AppStore {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("HomewardSeven", isDirectory: true)
        return AppStore(repository: PlanRepository(fileURL: base.appendingPathComponent("plan.json")), packetDirectory: base)
    }

    func startPlan(label: String) {
        plan = ReturnHomePlan(eventLabel: label.isEmpty ? "Return-home plan" : label)
        persist()
    }

    func setCloudConsent(_ consent: Bool) {
        plan?.cloudConsent = consent
        persist()
    }

    func addPage(image: UIImage) {
        guard var current = plan, let data = image.jpegData(compressionQuality: 0.82) else { return }
        do {
            try FileManager.default.createDirectory(at: packetDirectory, withIntermediateDirectories: true)
            let id = UUID()
            let filename = "page-\(id.uuidString).jpg"
            let url = packetDirectory.appendingPathComponent(filename)
            try data.write(to: url, options: [.atomic, .completeFileProtection])
            current.pages.append(PacketPage(id: id, order: current.pages.count + 1, imageFilename: filename))
            plan = current
            persist()
        } catch {
            message = "This page could not be stored. Try again."
        }
    }

    func removePage(id: UUID) {
        guard var current = plan, let page = current.pages.first(where: { $0.id == id }) else { return }
        try? FileManager.default.removeItem(at: packetDirectory.appendingPathComponent(page.imageFilename))
        current.pages.removeAll { $0.id == id }
        for index in current.pages.indices { current.pages[index].order = index + 1 }
        plan = current
        persist()
    }

    func movePages(from offsets: IndexSet, to destination: Int) {
        guard var current = plan else { return }
        current.pages.move(fromOffsets: offsets, toOffset: destination)
        for index in current.pages.indices { current.pages[index].order = index + 1 }
        plan = current
        persist()
    }

    func rotatePage(id: UUID) {
        guard var current = plan, let index = current.pages.firstIndex(where: { $0.id == id }) else { return }
        current.pages[index].rotationQuarterTurns = (current.pages[index].rotationQuarterTurns + 1) % 4
        plan = current
        persist()
    }

    func recognizePages() {
        guard let current = plan, !current.pages.isEmpty else { return }
        isWorking = true
        let group = DispatchGroup()
        var recognized: [UUID: Result<String, Error>] = [:]
        let lock = NSLock()
        for page in current.pages {
            let url = packetDirectory.appendingPathComponent(page.imageFilename)
            group.enter()
            recognizer.recognize(url: url, quarterTurns: page.rotationQuarterTurns) { result in
                lock.lock(); recognized[page.id] = result; lock.unlock()
                group.leave()
            }
        }
        group.notify(queue: .main) { [weak self] in
            guard let self, var updated = self.plan else { return }
            for index in updated.pages.indices {
                if case let .success(text)? = recognized[updated.pages[index].id] {
                    updated.pages[index].recognizedText = text
                    updated.pages[index].quality = text.count >= 20 ? .ready : .unreadable
                } else {
                    updated.pages[index].quality = .unreadable
                }
            }
            updated.items = LocalInstructionParser.items(from: updated.pages)
            self.plan = updated
            self.isWorking = false
            self.persist()
            self.message = updated.items.isEmpty ? "No clear instructions were found. Add them manually and link each one to a page." : nil
        }
    }

    func analyzeWithKimi() {
        guard let current = plan, current.cloudConsent else {
            message = "Cloud analysis requires explicit consent for this packet."
            return
        }
        let environment = ProcessInfo.processInfo.environment
        let key = environment["APP_FACTORY_IOS_KIMI_API_KEY"] ?? environment["APP_FACTORY_KIMI_API_KEY"] ?? environment["KIMI_API_KEY"] ?? environment["MOONSHOT_API_KEY"]
        let endpoint = URL(string: environment["KIMI_API_ENDPOINT"] ?? "https://api.moonshot.cn/v1/chat/completions")!
        isWorking = true
        kimi.extract(pages: current.pages, configuration: key.map { KimiConfiguration(endpoint: endpoint, apiKey: $0) }) { [weak self] result in
            DispatchQueue.main.async {
                guard let self else { return }
                self.isWorking = false
                switch result {
                case let .success(items):
                    self.plan?.items = items
                    self.persist()
                case let .failure(error):
                    self.message = error.localizedDescription
                }
            }
        }
    }

    func addManualItem(_ item: PlanItem) {
        plan?.items.append(item)
        persist()
    }

    func replaceItem(_ item: PlanItem) {
        guard let index = plan?.items.firstIndex(where: { $0.id == item.id }) else { return }
        plan?.items[index] = item
        persist()
        syncReminder(for: item)
    }

    func deleteItem(id: UUID) {
        plan?.items.removeAll { $0.id == id }
        notifications.cancel(id: id)
        persist()
    }

    func setTeachBack(_ confirmed: Bool) {
        plan?.teachBackConfirmed = confirmed
        persist()
    }

    func deletePlan() {
        guard let current = plan else { return }
        current.items.forEach { notifications.cancel(id: $0.id) }
        do {
            try repository.deletePlanAndPacketFiles()
            plan = nil
            message = "The local plan, packet pages, recognized text, and reminders were deleted."
        } catch {
            message = "The plan could not be fully deleted. Try again before leaving this device."
        }
    }

    func image(for page: PacketPage) -> UIImage? {
        UIImage(contentsOfFile: packetDirectory.appendingPathComponent(page.imageFilename).path)
    }

    private func load() {
        plan = try? repository.load()
    }

    private func persist() {
        guard let plan else { return }
        do {
            try repository.save(plan)
            try? FileManager.default.setAttributes([.protectionKey: FileProtectionType.complete], ofItemAtPath: repository.fileURL.path)
        } catch {
            message = "Changes could not be saved locally."
        }
    }

    private func syncReminder(for item: PlanItem) {
        if PlanRules.canCreateNotification(from: item), let date = item.dueDate {
            notifications.schedule(id: item.id, title: item.title, date: date) { [weak self] granted in
                if !granted { Task { @MainActor in self?.message = "Notifications are off. The task remains visible in the board." } }
            }
        } else {
            notifications.cancel(id: item.id)
        }
    }
}
