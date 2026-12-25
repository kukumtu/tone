import Foundation

public enum DeepSeekError: Error, LocalizedError, Sendable {
    case missingKey
    case http(Int, String)
    case badResponse(String)

    public var errorDescription: String? {
        switch self {
        case .missingKey:
            return "Add your DeepSeek API key in Settings → AI Insights."
        case .http(let code, let body):
            if code == 401 { return "DeepSeek rejected the API key (401). Check it in Settings → AI Insights." }
            if code == 402 { return "DeepSeek says the account has insufficient balance (402)." }
            if code == 429 { return "DeepSeek rate limit reached (429). Try again shortly." }
            let excerpt = body.trimmingCharacters(in: .whitespacesAndNewlines).prefix(180)
            return "DeepSeek error HTTP \(code): \(excerpt)"
        case .badResponse(let message):
            return "Unexpected DeepSeek response: \(message)"
        }
    }
}

public enum DeepSeekClient {
    public static let endpoint = URL(string: "https://api.deepseek.com/chat/completions")!
    public static let defaultModel = "deepseek-chat"

    public static func analyze(
        apiKey: String,
        model: String = defaultModel,
        system: String,
        user: String,
        maxTokens: Int = 700
    ) async throws -> String {
        let trimmedKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedKey.isEmpty else { throw DeepSeekError.missingKey }

        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.timeoutInterval = 60
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(trimmedKey)", forHTTPHeaderField: "Authorization")

        let body: [String: Any] = [
            "model": model,
            "messages": [
                ["role": "system", "content": system],
                ["role": "user", "content": user],
            ],
            "temperature": 0.5,
            "max_tokens": maxTokens,
            "stream": false,
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch {
            throw DeepSeekError.badResponse(error.localizedDescription)
        }
        guard let http = response as? HTTPURLResponse else {
            throw DeepSeekError.badResponse("No HTTP response")
        }
        guard (200..<300).contains(http.statusCode) else {
            let text = String(data: data, encoding: .utf8) ?? ""
            throw DeepSeekError.http(http.statusCode, text)
        }
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let choices = json["choices"] as? [[String: Any]],
              let message = choices.first?["message"] as? [String: Any],
              let content = message["content"] as? String,
              !content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw DeepSeekError.badResponse("no message content")
        }
        return content.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
