import SwiftUI

/// В вебе используется Roboto (Google Fonts, веса 300/400/500/700).
/// Шрифт вшит в бандл (Resources/Fonts) и подключён через UIAppFonts.
/// CSS font-weight 600/800 браузер рендерит ближайшим более жирным загруженным весом → Bold.
enum FluxFont {
    enum Weight: String {
        case light = "Roboto-Light"      // 300
        case regular = "Roboto-Regular"  // 400
        case medium = "Roboto-Medium"    // 500
        case bold = "Roboto-Bold"        // 600 / 700 / 800
    }

    /// Размер = px из CSS. relativeTo сохраняет поддержку Dynamic Type,
    /// при стандартной настройке размер совпадает с вебом 1-в-1.
    static func roboto(_ size: CGFloat, _ weight: Weight = .regular, relativeTo style: Font.TextStyle = .body) -> Font {
        .custom(weight.rawValue, size: size, relativeTo: style)
    }

    // Sidebar
    static let search = roboto(14)                                  // .search-box input
    static let chatName = roboto(16, .medium, relativeTo: .headline) // .chat-name
    static let chatLastMessage = roboto(14, relativeTo: .subheadline)
    static let chatTime = roboto(12, relativeTo: .caption)
    static let chatAvatarLetter = roboto(18, .bold)                  // 600 → Bold
    static let headerAvatarLetter = roboto(16, .bold)
    static let userName = roboto(16, .medium, relativeTo: .headline) // .user-name
    static let userStatus = roboto(12, relativeTo: .caption)        // .user-status
    static let smallButton = roboto(12, .medium, relativeTo: .caption) // .settings-btn / .logout-btn

    // Chat
    static let chatTitle = roboto(16, .medium, relativeTo: .headline) // mobile .chat-title
    static let backArrow = roboto(13.33)                              // кнопка «←» (дефолтный размер button)
    static let message = roboto(14)                                   // --tg-message-font-size
    static let messageLineSpacing: CGFloat = 2.5                      // line-height 1.35 (Roboto natural ≈ 1.17)
    static let messageSender = roboto(12, .bold, relativeTo: .caption) // .message-sender-name (600)
    static let senderAvatarLetter = roboto(11, .bold, relativeTo: .caption2)
    static let messageMeta = roboto(11, relativeTo: .caption2)        // .message-meta
    static let field = roboto(14)                                     // .mi-field
    static let emoji = roboto(18)
    static let welcomeTitle = roboto(24, .bold, relativeTo: .title2)  // h2 по умолчанию 1.5em
    static let welcomeText = roboto(16)

    // Settings
    static let settingsName = roboto(16, .bold, relativeTo: .headline) // .settings-profile-name (600)
    static let settingsSub = roboto(13, relativeTo: .footnote)
    static let settingsAvatarLetter = roboto(18, .bold)
    static let menuText = roboto(14, .medium)
    static let menuRight = roboto(12, relativeTo: .caption)
    static let panelTitle = roboto(18, .bold, relativeTo: .title3)    // 600
    static let rowTitle = roboto(14, .medium)
    static let rowSub = roboto(12, relativeTo: .caption)
    static let sectionTitle = roboto(12, relativeTo: .caption)
    static let themeLabel = roboto(12, relativeTo: .caption)
    static let version = roboto(11, relativeTo: .caption2)

    // Auth
    static let logoTitle = roboto(24, .medium, relativeTo: .title2)  // .logo h1
    static let formTitle = roboto(22, .bold, relativeTo: .title2)    // .form-container h2
    static let formText = roboto(14)
    static let label = roboto(14, .medium)
    static let input = roboto(14)
    static let button = roboto(16, .medium)
    static let codeDigit = roboto(20)                                 // mobile .code-input

    // Toast
    static let toast = roboto(14)
}
