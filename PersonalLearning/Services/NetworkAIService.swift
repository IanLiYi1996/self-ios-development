import Foundation

/// 调用 OpenAI-compatible API 生成食谱
struct NetworkAIService: AIServiceProtocol {
    private let config: APIConfig

    init(config: APIConfig = .shared) {
        self.config = config
    }

    func generateRecipe(from ingredients: [String]) async throws -> RecipeData {
        let url = try buildURL()

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(config.apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 60 // 大模型可能需要更长时间

        let body = ChatRequest(
            model: config.model,
            messages: [
                .init(role: "system", content: systemPrompt),
                .init(role: "user", content: "我的食材：\(ingredients.joined(separator: "、"))")
            ]
        )

        request.httpBody = try JSONEncoder().encode(body)

        // Debug logging
        print("[FridgeChef] Request URL: \(url.absoluteString)")
        print("[FridgeChef] Model: \(config.model)")

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw AIError.networkError("无效的服务器响应")
        }

        print("[FridgeChef] Response status: \(httpResponse.statusCode)")

        guard httpResponse.statusCode == 200 else {
            let responseBody = String(data: data, encoding: .utf8) ?? "(empty)"
            print("[FridgeChef] Error body: \(responseBody)")
            throw AIError.apiError(statusCode: httpResponse.statusCode, message: responseBody)
        }

        let chatResponse = try JSONDecoder().decode(ChatResponse.self, from: data)

        guard let content = chatResponse.choices.first?.message.content else {
            throw AIError.emptyResponse
        }

        return try parseRecipe(from: content)
    }

    /// 测试 API 连通性（发送一个最简单的请求）
    static func testConnection(config: APIConfig) async throws -> String {
        let service = NetworkAIService(config: config)
        let url = try service.buildURL()

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(config.apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 15

        let body = ChatRequest(
            model: config.model,
            messages: [.init(role: "user", content: "hi")]
        )
        request.httpBody = try JSONEncoder().encode(body)

        print("[FridgeChef] Test URL: \(url.absoluteString)")

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw AIError.networkError("无效的服务器响应")
        }

        guard httpResponse.statusCode == 200 else {
            let responseBody = String(data: data, encoding: .utf8) ?? "(empty)"
            print("[FridgeChef] Test error: \(httpResponse.statusCode) - \(responseBody)")
            throw AIError.apiError(statusCode: httpResponse.statusCode, message: responseBody)
        }

        let chatResponse = try JSONDecoder().decode(ChatResponse.self, from: data)
        return chatResponse.choices.first?.message.content ?? "(empty)"
    }

    // MARK: - URL Construction

    /// 智能构建 API URL，处理各种用户输入格式
    private func buildURL() throws -> URL {
        var base = config.baseURL.trimmingCharacters(in: .whitespacesAndNewlines)

        // 移除尾部斜杠
        while base.hasSuffix("/") {
            base.removeLast()
        }

        // 如果用户已经输入了完整的 /chat/completions 路径，直接使用
        if base.hasSuffix("/chat/completions") {
            guard let url = URL(string: base) else {
                throw AIError.networkError("无效的 URL: \(base)")
            }
            return url
        }

        // 如果用户没有包含 /v1，也没有其他路径，尝试加上
        let fullPath = base + "/chat/completions"
        guard let url = URL(string: fullPath) else {
            throw AIError.networkError("无效的 URL: \(fullPath)")
        }
        return url
    }

    // MARK: - Parse LLM Response

    private func parseRecipe(from content: String) throws -> RecipeData {
        let jsonString = extractJSON(from: content)

        guard let jsonData = jsonString.data(using: .utf8) else {
            throw AIError.parseError("无法读取响应内容")
        }

        do {
            return try JSONDecoder().decode(RecipeData.self, from: jsonData)
        } catch {
            print("[FridgeChef] Parse error. Raw content:\n\(content)")
            throw AIError.parseError("AI 返回的格式不正确，请重试")
        }
    }

    /// 从 LLM 输出中提取 JSON 字符串（处理 ```json 包裹）
    private func extractJSON(from text: String) -> String {
        if let range = text.range(of: "```json"),
           let endRange = text.range(of: "```", range: range.upperBound..<text.endIndex) {
            return String(text[range.upperBound..<endRange.lowerBound]).trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if let range = text.range(of: "```"),
           let endRange = text.range(of: "```", range: range.upperBound..<text.endIndex) {
            return String(text[range.upperBound..<endRange.lowerBound]).trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if let start = text.firstIndex(of: "{"),
           let end = text.lastIndex(of: "}") {
            return String(text[start...end])
        }
        return text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // MARK: - System Prompt

    private var systemPrompt: String {
        """
        你是一个专业的中餐厨师助手。用户会告诉你冰箱里有什么食材，你需要用这些食材推荐一道家常菜。

        要求：
        1. 尽量只使用用户提供的食材，可以额外添加基础调味料（盐、油、酱油等）
        2. 步骤要详细、可执行，适合厨房新手
        3. 严格返回以下 JSON 格式，不要添加任何其他文字：

        {
          "title": "菜名",
          "ingredients": [
            {"name": "食材名", "amount": "用量"}
          ],
          "steps": [
            "步骤1的描述",
            "步骤2的描述"
          ]
        }
        """
    }
}

// MARK: - API Request/Response Models

private struct ChatRequest: Encodable {
    let model: String
    let messages: [Message]

    struct Message: Encodable {
        let role: String
        let content: String
    }
}

private struct ChatResponse: Decodable {
    let choices: [Choice]

    struct Choice: Decodable {
        let message: ResponseMessage
    }

    struct ResponseMessage: Decodable {
        let content: String?
    }
}

// MARK: - Error Types

enum AIError: LocalizedError {
    case networkError(String)
    case apiError(statusCode: Int, message: String)
    case emptyResponse
    case parseError(String)

    var errorDescription: String? {
        switch self {
        case .networkError(let msg):
            return "网络错误: \(msg)"
        case .apiError(let code, let msg):
            if code == 401 { return "API Key 无效，请在设置中检查" }
            if code == 403 { return "访问被拒绝(403)，请检查 API Key 和 Base URL 是否正确\n\n服务器返回: \(msg.prefix(200))" }
            if code == 429 { return "请求太频繁，请稍后再试" }
            return "服务器错误 (\(code))\n\(msg.prefix(200))"
        case .emptyResponse:
            return "AI 未返回内容，请重试"
        case .parseError(let msg):
            return msg
        }
    }
}
