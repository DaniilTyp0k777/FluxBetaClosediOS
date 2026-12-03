import Foundation
import Observation

@MainActor
@Observable
final class SessionStore {
    enum State: Equatable {
        case loading
        case signedOut
        case signedIn(FluxUser)
    }

    private(set) var state: State = .loading
    private let api = NetworkManager.shared
    private let cacheKey = "flux.currentUser"

    var currentUser: FluxUser? {
        if case .signedIn(let user) = state { return user }
        return nil
    }

    func bootstrap() async {
        guard api.token != nil else {
            state = .signedOut
            return
        }
        do {
            let user = try await api.me()
            setSignedIn(user)
        } catch APIError.unauthorized, APIError.sessionExpired {
            signOut()
        } catch {
            // Сервер недоступен — показываем кэш, чтобы не выкидывать пользователя.
            if let cached = cachedUser() {
                state = .signedIn(cached)
            } else {
                state = .signedOut
            }
        }
    }

    func signIn(email: String) async throws {
        let res = try await api.signIn(email: email)
        setSignedIn(res.user)
    }

    func signUp(name: String, username: String, email: String, password: String) async throws {
        let res = try await api.signUp(name: name, username: username, email: email, password: password)
        setSignedIn(res.user)
    }

    func signOut() {
        api.signOut()
        UserDefaults.standard.removeObject(forKey: cacheKey)
        state = .signedOut
    }

    /// Вызывается при 401 от любого запроса.
    func handle(_ error: Error) {
        if let api = error as? APIError, api == .unauthorized || api == .sessionExpired {
            signOut()
        }
    }

    private func setSignedIn(_ user: FluxUser) {
        if let data = try? JSONEncoder().encode(user) {
            UserDefaults.standard.set(data, forKey: cacheKey)
        }
        state = .signedIn(user)
    }

    private func cachedUser() -> FluxUser? {
        guard let data = UserDefaults.standard.data(forKey: cacheKey) else { return nil }
        return try? JSONDecoder().decode(FluxUser.self, from: data)
    }
}
