import Foundation

/// getUserPublic() из server.js
struct FluxUser: Codable, Identifiable, Hashable {
    let id: String
    let name: String
    let username: String
    let email: String
    let avatarDataUrl: String?

    var initial: String {
        guard let first = name.trimmingCharacters(in: .whitespaces).first else { return "?" }
        return String(first).uppercased()
    }

    /// Подпись под именем: @username, иначе email.
    var subtitle: String { username.isEmpty ? email : "@\(username)" }
}

/// Сообщение из /api/messages/dm/:peerId
struct Message: Codable, Identifiable, Hashable {
    let id: String
    let fromUserId: String
    let toUserId: String
    let text: String
    let ts: Double

    var date: Date { Date(timeIntervalSince1970: ts / 1000) }
}

/// Тред из /api/messages/threads
struct ChatThread: Decodable, Identifiable, Hashable {
    let peer: FluxUser
    let lastMessage: String
    let ts: Double

    var id: String { peer.id }
    var date: Date { Date(timeIntervalSince1970: ts / 1000) }
}

// MARK: - DTO

struct AuthResponse: Decodable { let token: String; let user: FluxUser }
struct UserResponse: Decodable { let user: FluxUser }
struct UsersResponse: Decodable { let users: [FluxUser] }
struct ThreadsResponse: Decodable { let threads: [ChatThread] }
struct DMResponse: Decodable { let peer: FluxUser; let messages: [Message] }
struct SendMessageResponse: Decodable { let message: Message }
struct HealthResponse: Decodable { let ok: Bool }
struct APIErrorBody: Decodable { let error: String }

struct SignInBody: Encodable { let email: String }
struct SignUpBody: Encodable { let name: String; let username: String; let email: String; let password: String }
struct SendMessageBody: Encodable { let text: String }

// MARK: - Formatting

enum FluxFormat {
    /// toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' })
    static let time: DateFormatter = {
        let f = DateFormatter()
        f.locale = .current
        f.setLocalizedDateFormatFromTemplate("HH:mm")
        return f
    }()
}
