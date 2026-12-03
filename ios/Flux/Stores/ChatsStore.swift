import Foundation
import Observation

@MainActor
@Observable
final class ChatsStore {
    private(set) var threads: [ChatThread] = []
    private(set) var searchResults: [FluxUser] = []
    private(set) var isLoading = false
    var query = ""

    private let api = NetworkManager.shared

    func load() async throws {
        isLoading = threads.isEmpty
        defer { isLoading = false }
        let fresh = try await api.threads()
        if fresh != threads { threads = fresh }
    }

    /// Поиск как в вебе: по имени/username, а если введён email — /api/users/by-email.
    func search() async throws {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else {
            searchResults = []
            return
        }
        if q.contains("@"), q.contains("."), !q.hasPrefix("@") {
            if let user = try? await api.userByEmail(q) {
                searchResults = [user]
                return
            }
        }
        searchResults = try await api.searchUsers(q)
    }
}
