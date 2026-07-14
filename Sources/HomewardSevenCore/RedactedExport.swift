import Foundation

public enum RedactedExport {
    public static func text(plan: ReturnHomePlan, selectedIDs: Set<UUID>) -> String {
        let selected = plan.items.filter { selectedIDs.contains($0.id) }
        var lines = ["HOMEWARD SEVEN — SELECTED HANDOFF", "Generated from caregiver-confirmed selections.", ""]
        for item in selected {
            let state = item.reviewState == .confirmed ? "CONFIRMED" : "OPEN QUESTION"
            lines.append("[\(state)] \(item.category.title): \(item.title)")
            if !item.detail.isEmpty { lines.append(item.detail) }
            if !item.owner.isEmpty { lines.append("Owner: \(item.owner)") }
            lines.append("")
        }
        lines.append("This handoff does not replace the discharge packet or care team instructions.")
        return lines.joined(separator: "\n")
    }

    public static func writeTextFile(plan: ReturnHomePlan, selectedIDs: Set<UUID>, to fileURL: URL) throws {
        let data = Data(text(plan: plan, selectedIDs: selectedIDs).utf8)
        try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: fileURL, options: [.atomic, .completeFileProtection])
    }
}
