import SwiftUI

// MARK: - Palette (styles.css → :root / body[data-theme="..."])

/// 1-в-1 переменные --tg-* из styles.css.
struct FluxPalette: Equatable {
    let bg: Color        // --tg-bg
    let surface: Color   // --tg-surface
    let surface2: Color  // --tg-surface2
    let border: Color    // --tg-border
    let text: Color      // --tg-text
    let muted: Color     // --tg-muted
    let accent: Color    // --tg-accent
    let accent2: Color   // --tg-accent2

    /// linear-gradient(135deg, var(--tg-accent), var(--tg-accent2))
    var avatarGradient: LinearGradient {
        LinearGradient(colors: [accent, accent2], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

enum FluxThemeID: String, CaseIterable, Identifiable {
    case dark, midnight, slate, light

    var id: String { rawValue }

    var title: String {
        switch self {
        case .dark: return "Dark"
        case .midnight: return "Midnight"
        case .slate: return "Slate"
        case .light: return "Light"
        }
    }

    var colorScheme: ColorScheme { self == .light ? .light : .dark }

    var palette: FluxPalette {
        switch self {
        case .dark:
            return FluxPalette(bg: Color(hex: "#0f172a"), surface: Color(hex: "#1e293b"), surface2: Color(hex: "#0b1220"),
                               border: Color(hex: "#334155"), text: Color(hex: "#ffffff"), muted: Color(hex: "#94a3b8"),
                               accent: Color(hex: "#3b82f6"), accent2: Color(hex: "#2563eb"))
        case .midnight:
            return FluxPalette(bg: Color(hex: "#020617"), surface: Color(hex: "#0b2a4a"), surface2: Color(hex: "#071a30"),
                               border: Color(hex: "#16324f"), text: Color(hex: "#e5e7eb"), muted: Color(hex: "#93a4b8"),
                               accent: Color(hex: "#38bdf8"), accent2: Color(hex: "#0284c7"))
        case .slate:
            return FluxPalette(bg: Color(hex: "#0b1220"), surface: Color(hex: "#111b2f"), surface2: Color(hex: "#0b1220"),
                               border: Color(hex: "#1f2a44"), text: Color(hex: "#ffffff"), muted: Color(hex: "#94a3b8"),
                               accent: Color(hex: "#22c55e"), accent2: Color(hex: "#16a34a"))
        case .light:
            return FluxPalette(bg: Color(hex: "#f1f5f9"), surface: Color(hex: "#ffffff"), surface2: Color(hex: "#ffffff"),
                               border: Color(hex: "#e2e8f0"), text: Color(hex: "#0f172a"), muted: Color(hex: "#64748b"),
                               accent: Color(hex: "#2563eb"), accent2: Color(hex: "#1d4ed8"))
        }
    }
}

private struct FluxPaletteKey: EnvironmentKey {
    static let defaultValue: FluxPalette = FluxThemeID.dark.palette
}

extension EnvironmentValues {
    var flux: FluxPalette {
        get { self[FluxPaletteKey.self] }
        set { self[FluxPaletteKey.self] = newValue }
    }
}

// MARK: - Static colors (значения, захардкоженные в CSS вне переменных)

enum FluxColors {
    static let white = Color(hex: "#ffffff")
    static let messageTimeSent = Color(rgba: 255, 255, 255, 0.8)          // .message-time
    static let senderAvatarSent = Color(rgba: 255, 255, 255, 0.18)        // .message-sender-avatar
    static let senderAvatarReceived = Color(rgba: 148, 163, 184, 0.22)    // .message.received .message-sender-avatar
    static let iconPressed = Color(rgba: 148, 163, 184, 0.14)             // .mi-icon:hover
    static let emojiItem = Color(rgba: 148, 163, 184, 0.12)               // .mi-emoji-item
    static let emojiItemPressed = Color(rgba: 148, 163, 184, 0.2)
    static let recording = Color(hex: "#ef4444")                          // .mi-action.is-recording
    static let settingsAvatarBg = Color(hex: "#facc15")                   // .settings-profile-avatar
    static let settingsAvatarText = Color(hex: "#0b1220")
    static let settingsChevron = Color(hex: "#64748b")                    // .settings-row-chevron
    static let welcomeTitle = Color(hex: "#ffffff")                       // .welcome-message h2
    static let online = Color(hex: "#10b981")                             // .user-status
    static let headerSettingsBtn = Color(hex: "#334155")                  // .settings-btn
    static let headerSettingsBtnPressed = Color(hex: "#475569")
    static let logoutBtn = Color(hex: "#ef4444")                          // .logout-btn
    static let logoutBtnPressed = Color(hex: "#dc2626")

    // .fx-toast
    static let toastBg = Color(rgba: 15, 23, 42, 0.92)
    static let toastBorder = Color(rgba: 148, 163, 184, 0.22)
    static let toastSuccessBorder = Color(rgba: 34, 197, 94, 0.45)
    static let toastErrorBorder = Color(rgba: 239, 68, 68, 0.5)
    static let toastShadow = Color(rgba: 0, 0, 0, 0.35)

    // auth.css
    enum Auth {
        static let gradientStart = Color(hex: "#0088cc")
        static let gradientEnd = Color(hex: "#00bcd4")
        static let primary = Color(hex: "#0088cc")
        static let primaryPressed = Color(hex: "#0077b3")
        static let box = Color(hex: "#ffffff")
        static let heading = Color(hex: "#333333")
        static let body = Color(hex: "#666666")
        static let label = Color(hex: "#555555")
        static let inputBorder = Color(hex: "#dddddd")
        static let inputText = Color(hex: "#000000")
        static let placeholder = Color(hex: "#757575")                    // placeholder браузера по умолчанию
        static let focusRing = Color(rgba: 0, 136, 204, 0.2)
        static let codeFocusGlow = Color(rgba: 0, 136, 204, 0.5)
        static let boxShadow = Color(rgba: 0, 0, 0, 0.1)

        /// linear-gradient(135deg, #0088cc 0%, #00bcd4 100%)
        static let background = LinearGradient(colors: [gradientStart, gradientEnd],
                                               startPoint: .topLeading, endPoint: .bottomTrailing)

        /// #fxg: #38BDF8 → #7C3AED (0.55) → #F97316
        static let logoGradient = LinearGradient(
            stops: [
                .init(color: Color(hex: "#38BDF8"), location: 0),
                .init(color: Color(hex: "#7C3AED"), location: 0.55),
                .init(color: Color(hex: "#F97316"), location: 1)
            ],
            startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

// MARK: - Spacing (CSS padding / margin / gap)

enum FluxSpacing {
    // Sidebar / список чатов
    static let sidebarHeaderPadding: CGFloat = 15        // .sidebar-header padding
    static let searchPaddingV: CGFloat = 8               // .search-box input padding 8px 15px
    static let searchPaddingH: CGFloat = 15
    static let chatItemPaddingV: CGFloat = 12            // .chat-item padding 12px 15px
    static let chatItemPaddingH: CGFloat = 15
    static let chatAvatarTrailing: CGFloat = 12          // .chat-avatar margin-right
    static let chatNameBottom: CGFloat = 2               // .chat-name margin-bottom
    static let chatMetaLeading: CGFloat = 8              // .chat-meta margin-left
    static let chatMetaGap: CGFloat = 4                  // .chat-meta gap
    static let userProfileGap: CGFloat = 12              // .user-profile gap
    static let userProfilePaddingV: CGFloat = 12         // .user-profile padding 12px 0
    static let userProfileBottom: CGFloat = 15           // .user-profile margin-bottom
    static let smallBtnPaddingV: CGFloat = 6             // .settings-btn / .logout-btn padding 6px 12px
    static let smallBtnPaddingH: CGFloat = 12
    static let sidebarFooterPadding: CGFloat = 12        // .sidebar-footer padding

    // Чат (mobile media query ≤ 768px)
    static let chatHeaderPadding: CGFloat = 12           // .chat-header padding 12px 12px
    static let messagesPadding: CGFloat = 14             // .messages padding 14px
    static let messageListGap: CGFloat = 10              // .message-list gap
    static let bubblePaddingV: CGFloat = 10              // .message padding 10px 12px
    static let bubblePaddingH: CGFloat = 12
    static let bubbleInnerGap: CGFloat = 6               // .message gap
    static let senderGap: CGFloat = 8                    // .message-sender gap
    static let metaGap: CGFloat = 8                      // .message-meta gap
    static let welcomeTop: CGFloat = 50                  // .welcome-message margin-top
    static let welcomeTitleBottom: CGFloat = 10

    // Поле ввода
    static let inputBarPadding: CGFloat = 12             // .message-input padding 12px
    static let inputBarGap: CGFloat = 8                  // .message-input gap
    static let fieldPaddingV: CGFloat = 11               // .mi-field padding 11px 14px
    static let fieldPaddingH: CGFloat = 14
    static let emojiPanelPadding: CGFloat = 10           // .mi-emoji-panel padding
    static let emojiPanelOffset: CGFloat = 10            // bottom: calc(100% + 10px)

    // Настройки
    static let topbarPaddingV: CGFloat = 10              // .settings-topbar padding 10px 12px
    static let topbarPaddingH: CGFloat = 12
    static let topbarGap: CGFloat = 10
    static let profilePaddingV: CGFloat = 18             // .settings-profile padding 18px 16px
    static let profilePaddingH: CGFloat = 16
    static let profileGap: CGFloat = 10
    static let menuPadding: CGFloat = 8                  // .settings-menu padding
    static let menuGap: CGFloat = 2
    static let menuItemPaddingV: CGFloat = 10            // .settings-menu-item padding 10px 12px
    static let menuItemPaddingH: CGFloat = 12
    static let menuItemGap: CGFloat = 12
    static let panelHeaderPaddingV: CGFloat = 14         // .settings-panel-header padding 14px 18px
    static let panelHeaderPaddingH: CGFloat = 18
    static let panelBodyPadding: CGFloat = 14            // .settings-panel-body (mobile)
    static let cardPadding: CGFloat = 16                 // .settings-panel-card / placeholder

    // Auth (auth.css, max-width 480px)
    static let authContainerPadding: CGFloat = 20        // .auth-container padding
    static let authBoxPaddingV: CGFloat = 30             // .auth-box padding 30px 20px
    static let authBoxPaddingH: CGFloat = 20
    static let logoBottom: CGFloat = 30                  // .logo margin-bottom
    static let logoGap: CGFloat = 10
    static let h2Bottom: CGFloat = 10
    static let pBottom: CGFloat = 25
    static let formGroupBottom: CGFloat = 20
    static let labelBottom: CGFloat = 8
    static let inputPaddingV: CGFloat = 12               // padding 12px 15px
    static let inputPaddingH: CGFloat = 15
    static let buttonPadding: CGFloat = 12
    static let buttonTop: CGFloat = 10
    static let switchTop: CGFloat = 20
    static let codeRowVertical: CGFloat = 30             // .verification-code margin 30px 0
    static let codeGap: CGFloat = 5                      // mobile gap
    static let resendVertical: CGFloat = 15

    // Toast
    static let toastPaddingV: CGFloat = 12
    static let toastPaddingH: CGFloat = 14
    static let toastBottom: CGFloat = 18
}

// MARK: - Corner radius (border-radius)

enum FluxRadius {
    static let bubble: CGFloat = 16          // --tg-bubble-radius
    static let search: CGFloat = 20          // .search-box input
    static let field: CGFloat = 22           // .mi-field
    static let sidebarAction: CGFloat = 14   // .sidebar-action-btn
    static let backButton: CGFloat = 12      // .chat-back-btn
    static let emojiPanel: CGFloat = 14
    static let emojiItem: CGFloat = 10
    static let settingsIconBtn: CGFloat = 10
    static let menuItem: CGFloat = 12
    static let menuIcon: CGFloat = 10
    static let card: CGFloat = 14            // .settings-panel-card / placeholder / row-item
    static let themePreview: CGFloat = 12
    static let toast: CGFloat = 14
    static let authBox: CGFloat = 12
    static let authInput: CGFloat = 8
    static let smallBtn: CGFloat = 12        // .settings-btn / .logout-btn
}

// MARK: - Sizes

enum FluxSize {
    static let chatAvatar: CGFloat = 50
    static let headerAvatar: CGFloat = 40     // .user-avatar
    static let senderAvatar: CGFloat = 18
    static let sidebarAction: CGFloat = 44
    static let sidebarActionIcon: CGFloat = 22
    static let backButton: CGFloat = 38
    static let inputIcon: CGFloat = 42        // .mi-icon
    static let inputIconGlyph: CGFloat = 22
    static let settingsIconBtn: CGFloat = 34
    static let settingsProfileAvatar: CGFloat = 52
    static let menuIcon: CGFloat = 32
    static let rowIcon: CGFloat = 34
    static let senderNameMax: CGFloat = 220
    static let bubbleMaxWidthRatio: CGFloat = 0.88   // .message max-width: 88%
    static let authMaxWidth: CGFloat = 420
    static let logo: CGFloat = 40
    static let codeInputWidth: CGFloat = 40   // mobile .code-input
    static let codeInputHeight: CGFloat = 50
    static let toastMaxWidth: CGFloat = 560
    static let hairline: CGFloat = 1
}
