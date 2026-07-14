import Foundation

public final class PlanRepository {
    public enum RepositoryError: Error {
        case missingPlan
    }

    public let fileURL: URL

    public init(fileURL: URL) {
        self.fileURL = fileURL
    }

    public func save(_ plan: ReturnHomePlan) throws {
        let data = try JSONEncoder.homewardSeven.encode(plan)
        try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: fileURL, options: .atomic)
    }

    public func load() throws -> ReturnHomePlan {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { throw RepositoryError.missingPlan }
        return try JSONDecoder.homewardSeven.decode(ReturnHomePlan.self, from: Data(contentsOf: fileURL))
    }

    public func deletePlanAndPacketFiles() throws {
        let directory = fileURL.deletingLastPathComponent()
        if FileManager.default.fileExists(atPath: directory.path) {
            try FileManager.default.removeItem(at: directory)
        }
    }
}

extension JSONEncoder {
    static var homewardSeven: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return encoder
    }
}

extension JSONDecoder {
    static var homewardSeven: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }
}
