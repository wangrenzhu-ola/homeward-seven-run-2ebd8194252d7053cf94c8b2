import Foundation

public enum InstructionCategory: String, Codable, CaseIterable, Identifiable {
    case medicines
    case appointments
    case pendingResults
    case warningSigns
    case contacts
    case homeCare
    case questions

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .medicines: return "Medicines"
        case .appointments: return "Appointments"
        case .pendingResults: return "Pending results"
        case .warningSigns: return "Warning signs"
        case .contacts: return "Contacts"
        case .homeCare: return "Home care"
        case .questions: return "Questions"
        }
    }
}

public enum PageQuality: String, Codable {
    case ready
    case unreadable
    case needsReview
}

public struct PacketPage: Identifiable, Codable, Equatable {
    public var id: UUID
    public var order: Int
    public var imageFilename: String
    public var recognizedText: String
    public var quality: PageQuality
    public var rotationQuarterTurns: Int

    public init(id: UUID = UUID(), order: Int, imageFilename: String, recognizedText: String = "", quality: PageQuality = .needsReview, rotationQuarterTurns: Int = 0) {
        self.id = id
        self.order = order
        self.imageFilename = imageFilename
        self.recognizedText = recognizedText
        self.quality = quality
        self.rotationQuarterTurns = rotationQuarterTurns
    }
}

public enum ReviewState: String, Codable {
    case draft
    case lowConfidence
    case conflict
    case incomplete
    case confirmed
}

public struct SourceStatement: Identifiable, Codable, Equatable {
    public var id: UUID
    public var pageID: UUID
    public var pageNumber: Int
    public var snippet: String

    public init(id: UUID = UUID(), pageID: UUID, pageNumber: Int, snippet: String) {
        self.id = id
        self.pageID = pageID
        self.pageNumber = pageNumber
        self.snippet = snippet
    }
}

public struct PlanItem: Identifiable, Codable, Equatable {
    public var id: UUID
    public var category: InstructionCategory
    public var title: String
    public var detail: String
    public var dueDate: Date?
    public var owner: String
    public var reviewState: ReviewState
    public var sources: [SourceStatement]
    public var wasUserEdited: Bool
    public var notificationEnabled: Bool
    public var isComplete: Bool
    public var providerContacted: Bool

    public init(
        id: UUID = UUID(),
        category: InstructionCategory,
        title: String,
        detail: String,
        dueDate: Date? = nil,
        owner: String = "",
        reviewState: ReviewState = .draft,
        sources: [SourceStatement] = [],
        wasUserEdited: Bool = false,
        notificationEnabled: Bool = false,
        isComplete: Bool = false,
        providerContacted: Bool = false
    ) {
        self.id = id
        self.category = category
        self.title = title
        self.detail = detail
        self.dueDate = dueDate
        self.owner = owner
        self.reviewState = reviewState
        self.sources = sources
        self.wasUserEdited = wasUserEdited
        self.notificationEnabled = notificationEnabled
        self.isComplete = isComplete
        self.providerContacted = providerContacted
    }
}

public struct ReturnHomePlan: Identifiable, Codable, Equatable {
    public var id: UUID
    public var createdAt: Date
    public var eventLabel: String
    public var cloudConsent: Bool
    public var pages: [PacketPage]
    public var items: [PlanItem]
    public var teachBackConfirmed: Bool

    public init(id: UUID = UUID(), createdAt: Date = Date(), eventLabel: String = "Return-home plan", cloudConsent: Bool = false, pages: [PacketPage] = [], items: [PlanItem] = [], teachBackConfirmed: Bool = false) {
        self.id = id
        self.createdAt = createdAt
        self.eventLabel = eventLabel
        self.cloudConsent = cloudConsent
        self.pages = pages
        self.items = items
        self.teachBackConfirmed = teachBackConfirmed
    }
}

public enum BoardLane: String, CaseIterable, Identifiable {
    case today
    case upcoming
    case questions

    public var id: String { rawValue }
    public var title: String { rawValue.capitalized }
}
