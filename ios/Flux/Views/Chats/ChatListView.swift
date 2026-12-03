import SwiftUI

enum Route: Hashable {
    case chat(FluxUser)
    case settings
    case settingsSection(SettingsSection)
}

/// index.html → .sidebar (мобильный layout: сайдбар на весь экран, чат открывается поверх).
struct ChatListView: View {
    @Environment(\.flux) private var p
    @Environment(SessionStore.self) private var session
    @Environment(ToastCenter.self) private var toast

    @State private var store = ChatsStore()
    @State private var path: [Route] = []
    @State private var showNewMessage = false
    @FocusState private var searchFocused: Bool

    private var isSearching: Bool {
        !store.query.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var body: some View {
        NavigationStack(path: $path) {
            VStack(spacing: 0) {
                header
                list
                footer
            }
            .background(p.surface.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: Route.self) { route in
                switch route {
                case .chat(let peer):
                    ConversationView(peer: peer)
                case .settings:
                    SettingsView(path: $path)
                case .settingsSection(let section):
                    SettingsPanelView(section: section)
                }
            }
        }
        .task { await pollThreads() }
        .task(id: store.query) {
            try? await Task.sleep(for: .milliseconds(300))
            guard !Task.isCancelled else { return }
            do { try await store.search() } catch { session.handle(error) }
        }
        .sheet(isPresented: $showNewMessage) {
            NewMessageSheet { user in
                showNewMessage = false
                path.append(.chat(user))
            }
            .presentationDetents([.medium, .large])
        }
    }

    // MARK: .sidebar-header

    private var header: some View {
        VStack(spacing: 0) {
            if let me = session.currentUser {
                HStack(spacing: FluxSpacing.userProfileGap) {
                    AvatarView(user: me, size: FluxSize.headerAvatar, font: FluxFont.headerAvatarLetter,
                               fill: AnyShapeStyle(LinearGradient(colors: [Color(hex: "#3b82f6"), Color(hex: "#2563eb")],
                                                                  startPoint: .topLeading, endPoint: .bottomTrailing)))
                    VStack(alignment: .leading, spacing: 0) {
                        Text(me.name)
                            .font(FluxFont.userName)
                            .foregroundStyle(p.text)
                            .lineLimit(1)
                        Text("Online")
                            .font(FluxFont.userStatus)
                            .foregroundStyle(FluxColors.online)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    SmallPillButton(title: "Settings", normal: FluxColors.headerSettingsBtn,
                                    pressed: FluxColors.headerSettingsBtnPressed) {
                        path.append(.settings)
                    }
                    SmallPillButton(title: "Logout", normal: FluxColors.logoutBtn,
                                    pressed: FluxColors.logoutBtnPressed) {
                        withAnimation(.spring()) { session.signOut() }
                    }
                }
                .padding(.vertical, FluxSpacing.userProfilePaddingV)
                .padding(.bottom, FluxSpacing.userProfileBottom)
            }

            TextField("", text: $store.query,
                      prompt: Text("Search or start new chat").foregroundColor(p.muted))
                .font(FluxFont.search)
                .foregroundStyle(p.text)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.search)
                .focused($searchFocused)
                .padding(.vertical, FluxSpacing.searchPaddingV)
                .padding(.horizontal, FluxSpacing.searchPaddingH)
                .background(p.border, in: RoundedRectangle(cornerRadius: FluxRadius.search, style: .continuous))
        }
        .padding(FluxSpacing.sidebarHeaderPadding)
        .overlay(alignment: .bottom) { Rectangle().fill(p.border).frame(height: FluxSize.hairline) }
    }

    // MARK: .chat-list

    private var list: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                if isSearching {
                    ForEach(store.searchResults) { user in
                        ChatRow(user: user, preview: user.subtitle, time: "") { open(user) }
                    }
                } else {
                    ForEach(store.threads) { thread in
                        ChatRow(user: thread.peer, preview: thread.lastMessage,
                                time: FluxFormat.time.string(from: thread.date)) { open(thread.peer) }
                    }
                    if store.threads.isEmpty && !store.isLoading {
                        VStack(spacing: FluxSpacing.welcomeTitleBottom) {
                            Text("Welcome to Flux")
                                .font(FluxFont.welcomeTitle)
                                .foregroundStyle(p.text)
                            Text("Start messaging by selecting a chat")
                                .font(FluxFont.welcomeText)
                                .foregroundStyle(p.muted)
                        }
                        .multilineTextAlignment(.center)
                        .padding(.top, FluxSpacing.welcomeTop)
                        .padding(.horizontal, FluxSpacing.chatItemPaddingH)
                    }
                }
            }
            .animation(.spring(response: 0.35, dampingFraction: 0.9), value: store.threads)
        }
        .scrollIndicators(.hidden)
        .scrollDismissesKeyboard(.interactively)
        .refreshable { await reload() }
        .overlay {
            if store.isLoading { ProgressView().tint(p.muted) }
        }
    }

    // MARK: .sidebar-footer

    private var footer: some View {
        HStack {
            Spacer()
            Button { showNewMessage = true } label: {
                Image(systemName: "square.and.pencil")
                    .font(.system(size: 19, weight: .regular))
                    .foregroundStyle(p.text)
                    .frame(width: FluxSize.sidebarAction, height: FluxSize.sidebarAction)
                    .background(p.bg, in: RoundedRectangle(cornerRadius: FluxRadius.sidebarAction, style: .continuous))
                    .fluxBorder(RoundedRectangle(cornerRadius: FluxRadius.sidebarAction, style: .continuous), p.border)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("New contact")
        }
        .padding(FluxSpacing.sidebarFooterPadding)
        .background(p.surface)
        .overlay(alignment: .top) { Rectangle().fill(p.border).frame(height: FluxSize.hairline) }
    }

    // MARK: Logic

    private func open(_ user: FluxUser) {
        searchFocused = false
        path.append(.chat(user))
    }

    private func reload() async {
        do { try await store.load() } catch {
            session.handle(error)
            toast.show(error)
        }
    }

    /// Обновление списка тредов каждые 5 сек, пока экран жив.
    private func pollThreads() async {
        while !Task.isCancelled {
            do { try await store.load() } catch { session.handle(error) }
            try? await Task.sleep(for: .seconds(5))
        }
    }
}

// MARK: - .chat-item

struct ChatRow: View {
    @Environment(\.flux) private var p
    let user: FluxUser
    let preview: String
    let time: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 0) {
                AvatarView(user: user, size: FluxSize.chatAvatar, font: FluxFont.chatAvatarLetter,
                           fill: AnyShapeStyle(p.avatarGradient))
                    .padding(.trailing, FluxSpacing.chatAvatarTrailing)

                VStack(alignment: .leading, spacing: FluxSpacing.chatNameBottom) {
                    Text(user.name)
                        .font(FluxFont.chatName)
                        .foregroundStyle(p.text)
                    Text(preview)
                        .font(FluxFont.chatLastMessage)
                        .foregroundStyle(p.muted)
                }
                .lineLimit(1)
                .truncationMode(.tail)
                .frame(maxWidth: .infinity, alignment: .leading)

                if !time.isEmpty {
                    VStack(alignment: .trailing, spacing: FluxSpacing.chatMetaGap) {
                        Text(time)
                            .font(FluxFont.chatTime)
                            .foregroundStyle(p.muted)
                    }
                    .padding(.leading, FluxSpacing.chatMetaLeading)
                }
            }
            .padding(.vertical, FluxSpacing.chatItemPaddingV)
            .padding(.horizontal, FluxSpacing.chatItemPaddingH)
            .frame(maxWidth: .infinity, alignment: .leading)
            .overlay(alignment: .bottom) { Rectangle().fill(p.border).frame(height: FluxSize.hairline) }
        }
        .buttonStyle(PressableBackground(pressed: p.border))
        .accessibilityElement(children: .combine)
    }
}

/// .settings-btn / .logout-btn
struct SmallPillButton: View {
    let title: String
    let normal: Color
    let pressed: Color
    let action: () -> Void

    var body: some View {
        Button(title, action: action)
            .buttonStyle(Style(normal: normal, pressed: pressed))
    }

    private struct Style: ButtonStyle {
        let normal: Color
        let pressed: Color
        func makeBody(configuration: Configuration) -> some View {
            configuration.label
                .font(FluxFont.smallButton)
                .foregroundStyle(FluxColors.white)
                .padding(.vertical, FluxSpacing.smallBtnPaddingV)
                .padding(.horizontal, FluxSpacing.smallBtnPaddingH)
                .background(configuration.isPressed ? pressed : normal,
                            in: RoundedRectangle(cornerRadius: FluxRadius.smallBtn, style: .continuous))
        }
    }
}

// MARK: - Новый чат (кнопка-карандаш в .sidebar-footer)

struct NewMessageSheet: View {
    @Environment(\.flux) private var p
    @Environment(SessionStore.self) private var session
    @State private var store = ChatsStore()
    @FocusState private var focused: Bool
    let onSelect: (FluxUser) -> Void

    var body: some View {
        VStack(spacing: 0) {
            TextField("", text: $store.query,
                      prompt: Text("Email, @username или имя").foregroundColor(p.muted))
                .font(FluxFont.search)
                .foregroundStyle(p.text)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .keyboardType(.emailAddress)
                .focused($focused)
                .padding(.vertical, FluxSpacing.searchPaddingV)
                .padding(.horizontal, FluxSpacing.searchPaddingH)
                .background(p.border, in: RoundedRectangle(cornerRadius: FluxRadius.search, style: .continuous))
                .padding(FluxSpacing.sidebarHeaderPadding)
                .overlay(alignment: .bottom) { Rectangle().fill(p.border).frame(height: FluxSize.hairline) }

            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(store.searchResults) { user in
                        ChatRow(user: user, preview: user.subtitle, time: "") { onSelect(user) }
                    }
                }
            }
            .scrollIndicators(.hidden)
        }
        .background(p.surface.ignoresSafeArea())
        .onAppear { focused = true }
        .task(id: store.query) {
            try? await Task.sleep(for: .milliseconds(300))
            guard !Task.isCancelled else { return }
            do { try await store.search() } catch { session.handle(error) }
        }
    }
}
