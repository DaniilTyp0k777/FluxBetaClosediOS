import SwiftUI

/// Пункты .settings-menu из settings.html (в том же порядке).
enum SettingsSection: String, CaseIterable, Hashable, Identifiable {
    case fluxPlus, myProfile, editProfile, appearance, privacy, notifications,
         data, power, folders, devices, language, advanced, stars

    var id: String { rawValue }

    var title: String {
        switch self {
        case .fluxPlus: return "FluxPlus+"
        case .myProfile: return "Мой профиль"
        case .editProfile: return "Изменить профиль"
        case .appearance: return "Оформление"
        case .privacy: return "Конфиденциальность"
        case .notifications: return "Уведомления и звуки"
        case .data: return "Данные и память"
        case .power: return "Энергосбережение"
        case .folders: return "Папки с чатами"
        case .devices: return "Устройства"
        case .language: return "Язык"
        case .advanced: return "Продвинутые настройки"
        case .stars: return "Мои звёзды"
        }
    }

    var icon: String {
        switch self {
        case .fluxPlus: return "star"
        case .myProfile: return "person.crop.circle"
        case .editProfile: return "pencil"
        case .appearance: return "paintpalette"
        case .privacy: return "lock"
        case .notifications: return "bell"
        case .data: return "externaldrive"
        case .power: return "bolt"
        case .folders: return "folder"
        case .devices: return "laptopcomputer.and.iphone"
        case .language: return "globe"
        case .advanced: return "slider.horizontal.3"
        case .stars: return "sparkles"
        }
    }
}

/// settings.html → .settings-sidebar (мобильный вид: панель открывается отдельным экраном).
struct SettingsView: View {
    @Environment(\.flux) private var p
    @Environment(\.dismiss) private var dismiss
    @Environment(SessionStore.self) private var session
    @Binding var path: [Route]

    var body: some View {
        VStack(spacing: 0) {
            topbar
            ScrollView {
                VStack(spacing: 0) {
                    profile
                    menu
                    // Подпись версии — в самом низу экрана, мелко и серым.
                    Text("non-official beta-test v0.1.0")
                        .font(FluxFont.version)
                        .foregroundStyle(p.muted)
                        .frame(maxWidth: .infinity)
                        .padding(.top, 16)
                        .padding(.bottom, 12)
                }
            }
            .scrollIndicators(.hidden)
        }
        .background(p.surface2.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
    }

    // MARK: .settings-topbar

    private var topbar: some View {
        HStack(spacing: FluxSpacing.topbarGap) {
            SettingsIconButton(systemName: "arrow.left", label: "Back") { dismiss() }
            Spacer(minLength: 0)
            SettingsIconButton(systemName: "rectangle.portrait.and.arrow.right", label: "Logout") {
                path.removeAll()
                withAnimation(.spring()) { session.signOut() }
            }
        }
        .padding(.vertical, FluxSpacing.topbarPaddingV)
        .padding(.horizontal, FluxSpacing.topbarPaddingH)
        .overlay(alignment: .bottom) { Rectangle().fill(p.border).frame(height: FluxSize.hairline) }
    }

    // MARK: .settings-profile

    private var profile: some View {
        VStack(spacing: FluxSpacing.profileGap) {
            AvatarView(user: session.currentUser, size: FluxSize.settingsProfileAvatar,
                       font: FluxFont.settingsAvatarLetter,
                       fill: AnyShapeStyle(FluxColors.settingsAvatarBg),
                       foreground: FluxColors.settingsAvatarText)
            VStack(spacing: 2) {
                Text(session.currentUser?.name ?? "Пользователь")
                    .font(FluxFont.settingsName)
                    .foregroundStyle(p.text)
                Text(session.currentUser?.subtitle ?? "")
                    .font(FluxFont.settingsSub)
                    .foregroundStyle(p.muted)
            }
            .lineLimit(1)
            .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, FluxSpacing.profilePaddingV)
        .padding(.horizontal, FluxSpacing.profilePaddingH)
        .overlay(alignment: .bottom) { Rectangle().fill(p.border).frame(height: FluxSize.hairline) }
    }

    // MARK: .settings-menu

    private var menu: some View {
        LazyVStack(spacing: FluxSpacing.menuGap) {
            ForEach(SettingsSection.allCases) { section in
                Button { path.append(.settingsSection(section)) } label: {
                    HStack(spacing: FluxSpacing.menuItemGap) {
                        Image(systemName: section.icon)
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(p.accent)
                            .frame(width: FluxSize.menuIcon, height: FluxSize.menuIcon)
                            .background(p.bg, in: RoundedRectangle(cornerRadius: FluxRadius.menuIcon, style: .continuous))
                            .fluxBorder(RoundedRectangle(cornerRadius: FluxRadius.menuIcon, style: .continuous), p.border)
                        Text(section.title)
                            .font(FluxFont.menuText)
                            .foregroundStyle(p.text)
                        Spacer(minLength: 0)
                    }
                    .padding(.vertical, FluxSpacing.menuItemPaddingV)
                    .padding(.horizontal, FluxSpacing.menuItemPaddingH)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(RoundedPress(radius: FluxRadius.menuItem, pressed: p.border))
            }
        }
        .padding(FluxSpacing.menuPadding)
    }
}

/// .settings-icon-btn 34×34, radius 10
struct SettingsIconButton: View {
    @Environment(\.flux) private var p
    let systemName: String
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(p.text)
                .frame(width: FluxSize.settingsIconBtn, height: FluxSize.settingsIconBtn)
        }
        .buttonStyle(RoundedPress(radius: FluxRadius.settingsIconBtn, pressed: p.border))
        .accessibilityLabel(label)
    }
}

/// .settings-panel (header + body)
struct SettingsPanelView: View {
    @Environment(\.flux) private var p
    @Environment(\.dismiss) private var dismiss
    @AppStorage("tg_settings.theme") private var themeRaw = FluxThemeID.dark.rawValue
    @AppStorage(NetworkManager.baseURLDefaultsKey) private var apiBase = ""
    let section: SettingsSection

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                SettingsIconButton(systemName: "arrow.left", label: "Back") { dismiss() }
                Text(section.title)
                    .font(FluxFont.panelTitle)
                    .foregroundStyle(p.text)
                    .lineLimit(1)
                Spacer(minLength: 0)
            }
            .padding(.vertical, FluxSpacing.panelHeaderPaddingV)
            .padding(.horizontal, FluxSpacing.panelHeaderPaddingH)
            .background(p.bg)
            .overlay(alignment: .bottom) { Rectangle().fill(p.border).frame(height: FluxSize.hairline) }

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    switch section {
                    case .appearance: appearance
                    case .advanced: advanced
                    default: placeholder
                    }
                }
                .padding(FluxSpacing.panelBodyPadding)
            }
            .scrollIndicators(.hidden)
        }
        .background(p.bg.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
    }

    /// .settings-panel-placeholder
    private var placeholder: some View {
        Text("Раздел в разработке")
            .font(FluxFont.rowTitle)
            .foregroundStyle(p.muted)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(FluxSpacing.cardPadding)
            .background(p.surface, in: RoundedRectangle(cornerRadius: FluxRadius.card, style: .continuous))
            .fluxBorder(RoundedRectangle(cornerRadius: FluxRadius.card, style: .continuous), p.border)
    }

    /// .settings-theme-strip / .settings-theme-card
    private var appearance: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("ТЕМА")
                .font(FluxFont.sectionTitle)
                .tracking(0.72)
                .foregroundStyle(p.muted)
                .padding(.horizontal, 2)
            ScrollView(.horizontal) {
                HStack(spacing: 10) {
                    ForEach(FluxThemeID.allCases) { theme in
                        let selected = theme.rawValue == themeRaw
                        Button {
                            withAnimation(.spring()) { themeRaw = theme.rawValue }
                        } label: {
                            VStack(alignment: .leading, spacing: 8) {
                                RoundedRectangle(cornerRadius: FluxRadius.themePreview, style: .continuous)
                                    .fill(LinearGradient(colors: [theme.palette.bg, theme.palette.surface, theme.palette.accent],
                                                         startPoint: .topLeading, endPoint: .bottomTrailing))
                                    .frame(height: 54)
                                    .fluxBorder(RoundedRectangle(cornerRadius: FluxRadius.themePreview, style: .continuous),
                                                Color(hex: "#334155"))
                                Text(theme.title)
                                    .font(FluxFont.themeLabel)
                                    .foregroundStyle(Color(hex: "#cbd5e1"))
                            }
                            .padding(10)
                            .frame(minWidth: 120, alignment: .leading)
                            .background(Color(hex: "#1e293b"), in: RoundedRectangle(cornerRadius: FluxRadius.card, style: .continuous))
                            .fluxBorder(RoundedRectangle(cornerRadius: FluxRadius.card, style: .continuous),
                                        selected ? p.accent : Color(hex: "#334155"))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.vertical, 6)
                .padding(.horizontal, 2)
            }
            .scrollIndicators(.hidden)
        }
    }

    /// Адрес сервера (аналог localStorage 'tg_api_base').
    private var advanced: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("СЕРВЕР API")
                .font(FluxFont.sectionTitle)
                .tracking(0.72)
                .foregroundStyle(p.muted)
                .padding(.horizontal, 2)
            TextField("", text: $apiBase,
                      prompt: Text(NetworkManager.shared.baseURL.absoluteString).foregroundColor(p.muted))
                .font(FluxFont.field)
                .foregroundStyle(p.text)
                .keyboardType(.URL)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .padding(.vertical, 10)
                .padding(.horizontal, 12)
                .background(p.surface, in: RoundedRectangle(cornerRadius: FluxRadius.card, style: .continuous))
                .fluxBorder(RoundedRectangle(cornerRadius: FluxRadius.card, style: .continuous), p.border)
            Text("Пусто — используется адрес из Info.plist (FluxAPIBaseURL).")
                .font(FluxFont.rowSub)
                .foregroundStyle(p.muted)
        }
    }
}
