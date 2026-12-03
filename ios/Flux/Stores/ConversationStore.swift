import Foundation
import Observation

@MainActor
@Observable
final class ConversationStore {
    let peer: FluxUser
    private(set) var messages: [Message] = []
    private(set) var pendingIds: Set<String> = []
    private(set) var didLoad = false

    private let api = NetworkManager.shared

    init(peer: FluxUser) {
        self.peer = peer
    }

    func load() async throws {
        let res = try await api.messages(with: peer.id)
        let pending = messages.filter { pendingIds.contains($0.id) }
        let merged = res.messages + pending
        if merged != messages { messages = merged }
        didLoad = true
    }

    /// Оптимистичная отправка: сообщение появляется сразу, затем заменяется серверным.
    func send(_ raw: String, from me: FluxUser) async throws {
        let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }

        let tempId = "local_\(UUID().uuidString)"
        let temp = Message(id: tempId, fromUserId: me.id, toUserId: peer.id, text: text,
                           ts: Date().timeIntervalSince1970 * 1000)
        pendingIds.insert(tempId)
        messages.append(temp)

        do {
            let saved = try await api.sendMessage(text, to: peer.id)
            pendingIds.remove(tempId)
            if let idx = messages.firstIndex(where: { $0.id == tempId }) {
                messages[idx] = saved
            }
        } catch {
            pendingIds.remove(tempId)
            messages.removeAll { $0.id == tempId }
            throw error
        }
    }
}
