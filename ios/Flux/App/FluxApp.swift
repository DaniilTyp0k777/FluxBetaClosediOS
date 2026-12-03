import SwiftUI
import UIKit

@main
struct FluxApp: App {
    @State private var session = SessionStore()
    @State private var toasts = ToastCenter()
    @AppStorage("tg_settings.theme") private var themeRaw = FluxThemeID.dark.rawValue

    private var theme: FluxThemeID { FluxThemeID(rawValue: themeRaw) ?? .dark }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(session)
                .environment(toasts)
                .environment(\.flux, theme.palette)
                .preferredColorScheme(theme.colorScheme)
                .tint(theme.palette.accent)
        }
    }
}

struct RootView: View {
    @Environment(\.flux) private var p
    @Environment(SessionStore.self) private var session

    var body: some View {
        ZStack {
            switch session.state {
            case .loading:
                p.bg.ignoresSafeArea()
                    .overlay { ProgressView().tint(p.muted) }
            case .signedOut:
                AuthView()
                    .transition(.opacity)
            case .signedIn:
                ChatListView()
                    .transition(.opacity)
            }
        }
        .overlay { ToastOverlay() }
        .animation(.spring(response: 0.4, dampingFraction: 0.9), value: session.state)
        .task { await session.bootstrap() }
    }
}

/// Свайп «назад» работает и при скрытом navigation bar (кастомные хедеры как в вебе).
extension UINavigationController: UIGestureRecognizerDelegate {
    override open func viewDidLoad() {
        super.viewDidLoad()
        interactivePopGestureRecognizer?.delegate = self
    }

    public func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        viewControllers.count > 1
    }
}
