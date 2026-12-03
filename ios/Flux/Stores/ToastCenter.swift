import SwiftUI
import Observation

/// Аналог window.UI.toast / .fx-toast из веба.
@MainActor
@Observable
final class ToastCenter {
    enum Kind { case info, success, error }

    struct Toast: Identifiable, Equatable {
        let id = UUID()
        let text: String
        let kind: Kind
    }

    private(set) var current: Toast?
    private var hideTask: Task<Void, Never>?

    func show(_ text: String, _ kind: Kind = .info) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        hideTask?.cancel()
        withAnimation(.spring(response: 0.3, dampingFraction: 0.9)) {
            current = Toast(text: trimmed, kind: kind)
        }
        hideTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(2.6))   // как в вебе: 2600 мс
            guard !Task.isCancelled else { return }
            withAnimation(.spring(response: 0.3, dampingFraction: 0.9)) {
                self?.current = nil
            }
        }
    }

    func show(_ error: Error) {
        show((error as? LocalizedError)?.errorDescription ?? error.localizedDescription, .error)
    }
}
