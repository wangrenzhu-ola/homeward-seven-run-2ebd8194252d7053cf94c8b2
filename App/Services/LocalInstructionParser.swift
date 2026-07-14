import Foundation

enum LocalInstructionParser {
    static func items(from pages: [PacketPage]) -> [PlanItem] {
        pages.flatMap { page in
            page.recognizedText
                .components(separatedBy: .newlines)
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { $0.count >= 8 }
                .map { line in
                    let category = category(for: line)
                    let state: ReviewState = page.quality == .ready ? .draft : .lowConfidence
                    return PlanItem(
                        category: category,
                        title: String(line.prefix(72)),
                        detail: "Review this exact packet statement before confirming it.",
                        reviewState: state,
                        sources: [SourceStatement(pageID: page.id, pageNumber: page.order, snippet: line)]
                    )
                }
        }
    }

    private static func category(for text: String) -> InstructionCategory {
        let lower = text.lowercased()
        if lower.contains("mg") || lower.contains("tablet") || lower.contains("medicine") || lower.contains("medication") { return .medicines }
        if lower.contains("appointment") || lower.contains("follow up") || lower.contains("follow-up") { return .appointments }
        if lower.contains("result") || lower.contains("lab") || lower.contains("test") { return .pendingResults }
        if lower.contains("call") || lower.contains("fever") || lower.contains("emergency") || lower.contains("warning") { return .warningSigns }
        if lower.contains("phone") || lower.contains("contact") || lower.contains("clinic") { return .contacts }
        if lower.contains("ask") || lower.contains("clarify") || lower.contains("?") { return .questions }
        return .homeCare
    }
}
