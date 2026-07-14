import Foundation

struct KimiConfiguration {
    let endpoint: URL
    let apiKey: String
}

enum KimiExtractionError: LocalizedError {
    case unavailable
    case invalidResponse

    var errorDescription: String? {
        switch self {
        case .unavailable: return "Cloud analysis is not configured. Continue with on-device text and manual review."
        case .invalidResponse: return "Cloud analysis did not return a reviewable draft. Nothing was saved."
        }
    }
}

final class KimiExtractionClient {
    private struct RequestBody: Encodable {
        struct Message: Encodable { let role: String; let content: String }
        let model: String
        let messages: [Message]
        let temperature: Double
    }

    private struct APIResponse: Decodable {
        struct Choice: Decodable { struct Message: Decodable { let content: String }; let message: Message }
        let choices: [Choice]
    }

    private struct Draft: Decodable {
        struct Item: Decodable {
            let category: String
            let title: String
            let detail: String
            let page: Int
            let snippet: String
            let state: String
        }
        let items: [Item]
    }

    func extract(pages: [PacketPage], configuration: KimiConfiguration?, completion: @escaping (Result<[PlanItem], Error>) -> Void) {
        guard let configuration, !configuration.apiKey.isEmpty else { completion(.failure(KimiExtractionError.unavailable)); return }
        var request = URLRequest(url: configuration.endpoint)
        request.httpMethod = "POST"
        request.setValue("Bearer \(configuration.apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let boundedText = pages.map { "PAGE \($0.order)\n\($0.recognizedText.prefix(12_000))" }.joined(separator: "\n\n")
        let prompt = "Extract only explicit discharge instructions. Return JSON exactly as {\"items\":[{\"category\":\"medicines|appointments|pendingResults|warningSigns|contacts|homeCare|questions\",\"title\":\"...\",\"detail\":\"...\",\"page\":1,\"snippet\":\"exact source text\",\"state\":\"draft|lowConfidence|conflict|incomplete\"}]}. Preserve conflicts verbatim; never diagnose, reconcile doses, or recommend treatment.\n\n\(boundedText)"
        request.httpBody = try? JSONEncoder().encode(RequestBody(model: "moonshot-v1-32k", messages: [.init(role: "user", content: prompt)], temperature: 0))
        URLSession.shared.dataTask(with: request) { data, response, error in
            if let error { completion(.failure(error)); return }
            guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode), let data else {
                completion(.failure(KimiExtractionError.invalidResponse)); return
            }
            do {
                let api = try JSONDecoder().decode(APIResponse.self, from: data)
                guard let content = api.choices.first?.message.content,
                      let jsonStart = content.firstIndex(of: "{"), let jsonEnd = content.lastIndex(of: "}") else { throw KimiExtractionError.invalidResponse }
                let draft = try JSONDecoder().decode(Draft.self, from: Data(content[jsonStart...jsonEnd].utf8))
                let items = draft.items.compactMap { value -> PlanItem? in
                    guard let category = InstructionCategory(rawValue: value.category), let page = pages.first(where: { $0.order == value.page }) else { return nil }
                    let state = ReviewState(rawValue: value.state) ?? .lowConfidence
                    return PlanItem(category: category, title: value.title, detail: value.detail, reviewState: state, sources: [SourceStatement(pageID: page.id, pageNumber: page.order, snippet: value.snippet)])
                }
                guard !items.isEmpty else { throw KimiExtractionError.invalidResponse }
                completion(.success(items))
            } catch { completion(.failure(error)) }
        }.resume()
    }
}
