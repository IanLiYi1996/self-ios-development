import Foundation
import Security

/// 管理 AI API 的配置信息
@Observable
class APIConfig {
    static let shared = APIConfig()

    /// 预设的 API 提供商
    enum Provider: String, CaseIterable, Identifiable {
        case openAI = "OpenAI"
        case deepSeek = "DeepSeek"
        case custom = "自定义"

        var id: String { rawValue }

        var baseURL: String {
            switch self {
            case .openAI:   return "https://api.openai.com/v1"
            case .deepSeek: return "https://api.deepseek.com/v1"
            case .custom:   return ""
            }
        }

        var defaultModel: String {
            switch self {
            case .openAI:   return "gpt-4o-mini"
            case .deepSeek: return "deepseek-chat"
            case .custom:   return ""
            }
        }
    }

    // MARK: - Stored Properties

    var provider: Provider {
        didSet {
            UserDefaults.standard.set(provider.rawValue, forKey: "api_provider")
            if provider != .custom {
                baseURL = provider.baseURL
                model = provider.defaultModel
            }
        }
    }

    var baseURL: String {
        didSet { UserDefaults.standard.set(baseURL, forKey: "api_base_url") }
    }

    var model: String {
        didSet { UserDefaults.standard.set(model, forKey: "api_model") }
    }

    var apiKey: String {
        get { Self.readKeychain(key: "fridgechef_api_key") ?? "" }
        set { Self.writeKeychain(key: "fridgechef_api_key", value: newValue) }
    }

    /// API 是否已配置
    var isConfigured: Bool {
        !apiKey.isEmpty && !baseURL.isEmpty && !model.isEmpty
    }

    // MARK: - Init

    private init() {
        let savedProvider = UserDefaults.standard.string(forKey: "api_provider") ?? ""
        self.provider = Provider(rawValue: savedProvider) ?? .openAI

        self.baseURL = UserDefaults.standard.string(forKey: "api_base_url")
            ?? Provider.openAI.baseURL
        self.model = UserDefaults.standard.string(forKey: "api_model")
            ?? Provider.openAI.defaultModel
    }

    // MARK: - Keychain Helpers

    private static func writeKeychain(key: String, value: String) {
        let data = Data(value.utf8)
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key
        ]
        SecItemDelete(query as CFDictionary)

        guard !value.isEmpty else { return }

        let addQuery: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecValueData as String: data
        ]
        SecItemAdd(addQuery as CFDictionary, nil)
    }

    private static func readKeychain(key: String) -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        guard status == errSecSuccess, let data = result as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }
}
