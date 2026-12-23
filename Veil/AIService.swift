import Foundation

/// Which vision-capable backend to talk to.
enum AIProvider: String, CaseIterable, Identifiable {
    case claude = "Claude"
    case openAI = "OpenAI"
    case gemini = "Gemini"
    var id: String { rawValue }
}

enum AIError: Error, LocalizedError {
    case missingKey
    case badResponse(String)
    case decoding

    var errorDescription: String? {
        switch self {
        case .missingKey:         return "Add an API key in Settings first."
        case .badResponse(let s): return s
        case .decoding:           return "Couldn't parse the model's response."
        }
    }
}

/// Sends a screenshot + a question to the chosen model and returns the
/// answer. Uses async URLSession — no third-party dependencies.
struct AIService {

    let provider: AIProvider
    let apiKey: String

    func ask(question: String, imageJPEG: Data) async throws -> String {
        guard !apiKey.isEmpty else { throw AIError.missingKey }
        let base64 = imageJPEG.base64EncodedString()
        switch provider {
        case .claude: return try await askClaude(question: question, base64: base64)
        case .openAI: return try await askOpenAI(question: question, base64: base64)
        case .gemini: return try await askGemini(question: question, base64: base64)
        }
    }

    // MARK: - Claude (Anthropic Messages API)

    private func askClaude(question: String, base64: String) async throws -> String {
        var req = URLRequest(url: URL(string: "https://api.anthropic.com/v1/messages")!)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        req.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")

        let body: [String: Any] = [
            // Swap for any current vision-capable model you have access to.
            "model": "claude-sonnet-5-5",
            "max_tokens": 1000,
            "system": Self.systemPrompt,
            "messages": [
                ["role": "user", "content": [
                    ["type": "text", "text": question],
                    ["type": "image", "source": [
                        "type": "base64",
                        "media_type": "image/jpeg",
                        "data": base64
                    ]]
                ]]
            ]
        ]
        req.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, resp) = try await URLSession.shared.data(for: req)
        try Self.checkHTTP(resp, data)

        guard
            let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
            let content = json["content"] as? [[String: Any]],
            let text = content.first(where: { ($0["type"] as? String) == "text" })?["text"] as? String
        else { throw AIError.decoding }
        return text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static let systemPrompt =
        "You are a concise on-screen assistant. The user shares a screenshot of their Mac and a question. Answer directly and briefly, referring to what's visible on screen when relevant."

    // MARK: - OpenAI (gpt-4o vision)

    private func askOpenAI(question: String, base64: String) async throws -> String {
        var req = URLRequest(url: URL(string: "https://api.openai.com/v1/chat/completions")!)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")

        let body: [String: Any] = [
            "model": "gpt-4o",
            "max_tokens": 1000,
            "messages": [
                ["role": "system", "content": Self.systemPrompt],
                ["role": "user", "content": [
                    ["type": "text", "text": question],
                    ["type": "image_url",
                     "image_url": ["url": "data:image/jpeg;base64,\(base64)"]]
                ]]
            ]
        ]
        req.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, resp) = try await URLSession.shared.data(for: req)
        try Self.checkHTTP(resp, data)

        guard
            let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
            let choices = json["choices"] as? [[String: Any]],
            let message = choices.first?["message"] as? [String: Any],
            let content = message["content"] as? String
        else { throw AIError.decoding }
        return content.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // MARK: - Gemini (2.0 Flash)

    private func askGemini(question: String, base64: String) async throws -> String {
        let model = "gemini-2.0-flash"
        let url = URL(string: "https://generativelanguage.googleapis.com/v1beta/models/\(model):generateContent?key=\(apiKey)")!
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let body: [String: Any] = [
            "system_instruction": ["parts": [["text": Self.systemPrompt]]],
            "contents": [[
                "parts": [
                    ["text": question],
                    ["inline_data": ["mime_type": "image/jpeg", "data": base64]]
                ]
            ]]
        ]
        req.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, resp) = try await URLSession.shared.data(for: req)
        try Self.checkHTTP(resp, data)

        guard
            let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
            let candidates = json["candidates"] as? [[String: Any]],
            let content = candidates.first?["content"] as? [String: Any],
            let parts = content["parts"] as? [[String: Any]],
            let text = parts.first?["text"] as? String
        else { throw AIError.decoding }
        return text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // MARK: - Helpers

    private static func checkHTTP(_ resp: URLResponse, _ data: Data) throws {
        guard let http = resp as? HTTPURLResponse else { return }
        guard (200...299).contains(http.statusCode) else {
            let msg = String(data: data, encoding: .utf8) ?? "HTTP \(http.statusCode)"
            throw AIError.badResponse("HTTP \(http.statusCode): \(msg)")
        }
    }
}
