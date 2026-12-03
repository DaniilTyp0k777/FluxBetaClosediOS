import Foundation
import Security

enum APIError: LocalizedError, Equatable {
    case invalidURL
    case unauthorized
    case sessionExpired
    case server(code: String, status: Int)
    case transport(String)
    case decoding(String)

    var errorDescription: String? {
        switch self {
        case .invalidURL: return "Неверный адрес сервера"
        case .unauthorized: return "Требуется авторизация"
        case .sessionExpired: return "Сессия истекла, войдите снова"
        case .transport(let address): return "Нет соединения с сервером \(address)"
        case .decoding: return "Некорректный ответ сервера"
        case .server(let code, _):
            switch code {
            case "missing_fields": return "Заполните все поля"
            case "username_taken": return "Это имя пользователя уже занято"
            case "email_taken": return "Этот email уже зарегистрирован"
            case "invalid_credentials": return "Пользователь с таким email не найден"
            case "empty_message": return "Сообщение пустое"
            case "missing_peer", "not_found": return "Пользователь не найден"
            default: return "Ошибка сервера"
            }
        }
    }
}

/// Клиент для server.js (Express + nedb). Авторизация — Bearer-токен сессии.
final class NetworkManager {
    static let shared = NetworkManager()

    /// Тот же ключ, что и в вебе (localStorage 'tg_api_base').
    static let baseURLDefaultsKey = "tg_api_base"

    private let session: URLSession
    private let decoder = JSONDecoder()
    private let encoder = JSONEncoder()

    init(session: URLSession = .shared) {
        self.session = session
    }

    // MARK: Config

    var baseURL: URL {
        if let custom = UserDefaults.standard.string(forKey: Self.baseURLDefaultsKey)?
            .trimmingCharacters(in: .whitespacesAndNewlines),
           !custom.isEmpty, let url = URL(string: custom) {
            return url
        }
        if let plist = Bundle.main.object(forInfoDictionaryKey: "FluxAPIBaseURL") as? String,
           !plist.isEmpty, let url = URL(string: plist) {
            return url
        }
        return URL(string: "http://localhost:3000")!
    }

    var token: String? { TokenStore.read() }

    // MARK: Auth

    func signIn(email: String) async throws -> AuthResponse {
        let res: AuthResponse = try await send("POST", "/api/auth/signin", body: SignInBody(email: email), auth: false)
        TokenStore.save(res.token)
        return res
    }

    func signUp(name: String, username: String, email: String, password: String) async throws -> AuthResponse {
        let body = SignUpBody(name: name, username: username, email: email, password: password)
        let res: AuthResponse = try await send("POST", "/api/auth/signup", body: body, auth: false)
        TokenStore.save(res.token)
        return res
    }

    func me() async throws -> FluxUser {
        let res: UserResponse = try await send("GET", "/api/me")
        return res.user
    }

    func signOut() {
        TokenStore.delete()
    }

    func health() async -> Bool {
        do {
            let res: HealthResponse = try await send("GET", "/api/health", auth: false)
            return res.ok
        } catch {
            return false
        }
    }

    // MARK: Users

    func searchUsers(_ query: String) async throws -> [FluxUser] {
        let res: UsersResponse = try await send("GET", "/api/users/search", query: [URLQueryItem(name: "q", value: query)])
        return res.users
    }

    func userByEmail(_ email: String) async throws -> FluxUser {
        let res: UserResponse = try await send("GET", "/api/users/by-email", query: [URLQueryItem(name: "email", value: email)])
        return res.user
    }

    // MARK: Messages

    func threads() async throws -> [ChatThread] {
        let res: ThreadsResponse = try await send("GET", "/api/messages/threads")
        return res.threads
    }

    func messages(with peerId: String) async throws -> DMResponse {
        try await send("GET", "/api/messages/dm/\(peerId)")
    }

    func sendMessage(_ text: String, to peerId: String) async throws -> Message {
        let res: SendMessageResponse = try await send("POST", "/api/messages/dm/\(peerId)", body: SendMessageBody(text: text))
        return res.message
    }

    // MARK: Core

    private func send<T: Decodable>(_ method: String,
                                    _ path: String,
                                    query: [URLQueryItem] = [],
                                    body: (any Encodable)? = nil,
                                    auth: Bool = true) async throws -> T {
        guard var comps = URLComponents(url: baseURL, resolvingAgainstBaseURL: false) else { throw APIError.invalidURL }
        let basePath = comps.path.hasSuffix("/") ? String(comps.path.dropLast()) : comps.path
        comps.path = basePath + path
        if !query.isEmpty { comps.queryItems = query }
        guard let url = comps.url else { throw APIError.invalidURL }

        var request = URLRequest(url: url, timeoutInterval: 20)
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if let body {
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try encoder.encode(body)
        }
        if auth {
            guard let token else { throw APIError.unauthorized }
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw APIError.transport(baseURL.absoluteString)
        }

        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard (200..<300).contains(status) else {
            let code = (try? decoder.decode(APIErrorBody.self, from: data))?.error ?? "server_error"
            if status == 401 {
                if code == "session_expired" { throw APIError.sessionExpired }
                if code == "unauthorized" { throw APIError.unauthorized }
            }
            throw APIError.server(code: code, status: status)
        }

        do {
            return try decoder.decode(T.self, from: data)
        } catch {
            throw APIError.decoding(error.localizedDescription)
        }
    }
}

/// Токен сессии хранится в Keychain (в вебе — localStorage 'telegramSession').
enum TokenStore {
    private static let service = "com.fluxbeta.ios.session"
    private static let account = "token"

    static func save(_ token: String) {
        delete()
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlock,
            kSecValueData as String: Data(token.utf8)
        ]
        SecItemAdd(query as CFDictionary, nil)
    }

    static func read() -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    static func delete() {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        SecItemDelete(query as CFDictionary)
    }
}
