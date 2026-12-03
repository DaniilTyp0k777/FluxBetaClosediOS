import SwiftUI

/// .chat-area: .chat-header + .messages (.message-list) + .message-input
struct ConversationView: View {
    @Environment(\.flux) private var p
    @Environment(\.dismiss) private var dismiss
    @Environment(SessionStore.self) private var session
    @Environment(ToastCenter.self) private var toast

    @State private var store: ConversationStore
    @State private var draft = ""
    @State private var showEmoji = false
    @FocusState private var fieldFocused: Bool

    private static let emojis = ["😀", "😁", "😂", "🤣", "😊", "😍", "😘", "😎", "😭", "😡",
                                 "👍", "🙏", "👏", "🎉", "❤️", "🔥", "💯", "🤔", "🙃", "🥳"]

    init(peer: FluxUser) {
        _store = State(initialValue: ConversationStore(peer: peer))
    }

    private var me: FluxUser? { session.currentUser }

    var body: some View {
        VStack(spacing: 0) {
            header
            messages
        }
        .background(p.bg.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        // Поле ввода всегда над клавиатурой.
        .safeAreaInset(edge: .bottom, spacing: 0) { inputBar }
        .task { await poll() }
    }

    // MARK: .chat-header

    private var header: some View {
        HStack(spacing: 0) {
            Button { dismiss() } label: {
                Text("←")
                    .font(FluxFont.backArrow)
                    .foregroundStyle(p.text)
                    .frame(width: FluxSize.backButton, height: FluxSize.backButton)
                    .contentShape(Rectangle())
            }
            .buttonStyle(RoundedPress(radius: FluxRadius.backButton, pressed: p.border))
            .accessibilityLabel("Back")

            Text(store.peer.name)
                .font(FluxFont.chatTitle)
                .foregroundStyle(p.text)
                .lineLimit(1)
            Spacer(minLength: 0)
        }
        .padding(FluxSpacing.chatHeaderPadding)
        .background(p.bg)
        .overlay(alignment: .bottom) { Rectangle().fill(p.border).frame(height: FluxSize.hairline) }
    }

    // MARK: .messages

    private var messages: some View {
        GeometryReader { geo in
            let maxBubble = (geo.size.width - FluxSpacing.messagesPadding * 2) * FluxSize.bubbleMaxWidthRatio
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: FluxSpacing.messageListGap) {
                        if store.didLoad && store.messages.isEmpty {
                            Text("This is the beginning of your conversation with \(store.peer.name)")
                                .font(FluxFont.welcomeText)
                                .foregroundStyle(p.muted)
                                .multilineTextAlignment(.center)
                                .frame(maxWidth: .infinity)
                                .padding(.top, FluxSpacing.welcomeTop)
                        }
                        ForEach(store.messages) { message in
                            let isMine = message.fromUserId == me?.id
                            MessageBubble(message: message,
                                          isMine: isMine,
                                          sender: isMine ? me : store.peer,
                                          isPending: store.pendingIds.contains(message.id),
                                          maxWidth: maxBubble)
                                .id(message.id)
                                .transition(.asymmetric(insertion: .opacity.combined(with: .offset(y: 8)),
                                                        removal: .opacity))
                        }
                    }
                    .padding(FluxSpacing.messagesPadding)
                    .animation(.spring(response: 0.35, dampingFraction: 0.9), value: store.messages)
                }
                .scrollIndicators(.hidden)
                .scrollDismissesKeyboard(.interactively)
                .defaultScrollAnchor(.bottom)
                .onChange(of: store.messages.last?.id) { _, last in
                    guard let last else { return }
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.9)) {
                        proxy.scrollTo(last, anchor: .bottom)
                    }
                }
                .onChange(of: fieldFocused) { _, focused in
                    guard focused, let last = store.messages.last?.id else { return }
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.9)) {
                        proxy.scrollTo(last, anchor: .bottom)
                    }
                }
                .onTapGesture { fieldFocused = false; showEmoji = false }
            }
        }
    }

    // MARK: .message-input

    private var inputBar: some View {
        HStack(spacing: FluxSpacing.inputBarGap) {
            InputIconButton(systemName: "paperclip", label: "Attach") {
                toast.show("Вложения пока недоступны")
            }

            TextField("", text: $draft, prompt: Text("Message").foregroundColor(p.muted), axis: .vertical)
                .lineLimit(1...5)
                .font(FluxFont.field)
                .foregroundStyle(p.text)
                .focused($fieldFocused)
                .submitLabel(.send)
                .onSubmit(send)
                .padding(.vertical, FluxSpacing.fieldPaddingV)
                .padding(.horizontal, FluxSpacing.fieldPaddingH)
                .background(p.border, in: RoundedRectangle(cornerRadius: FluxRadius.field, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: FluxRadius.field, style: .continuous)
                        .strokeBorder(fieldFocused ? p.accent : p.border, lineWidth: FluxSize.hairline)
                )
                .overlay(alignment: .top) {
                    if showEmoji { emojiPanel }
                }

            InputIconButton(systemName: "face.smiling", label: "Emoji") {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) { showEmoji.toggle() }
            }

            let hasText = !draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            Button {
                if hasText { send() } else { toast.show("Голосовые сообщения пока недоступны") }
            } label: {
                Image(systemName: hasText ? "paperplane" : "mic")
                    .font(.system(size: 19, weight: .regular))
                    .foregroundStyle(FluxColors.white)
                    .contentTransition(.symbolEffect(.replace))
                    .frame(width: FluxSize.inputIcon, height: FluxSize.inputIcon)
            }
            .buttonStyle(CirclePress(normal: p.accent, pressed: p.accent2))
            .accessibilityLabel(hasText ? "Send" : "Voice message")
            .animation(.spring(response: 0.3, dampingFraction: 0.85), value: hasText)
        }
        .padding(FluxSpacing.inputBarPadding)
        .background(p.surface.ignoresSafeArea(edges: .bottom))
    }

    /// .mi-emoji-panel — над полем ввода, отступ 10px.
    private var emojiPanel: some View {
        let columns = Array(repeating: GridItem(.flexible(), spacing: 6), count: 5)
        return LazyVGrid(columns: columns, spacing: 6) {
            ForEach(Self.emojis, id: \.self) { emoji in
                Button { draft += emoji } label: {
                    Text(emoji)
                        .font(FluxFont.emoji)
                        .frame(maxWidth: .infinity)
                        .aspectRatio(1, contentMode: .fit)
                }
                .buttonStyle(RoundedPress(radius: FluxRadius.emojiItem,
                                          normal: FluxColors.emojiItem,
                                          pressed: FluxColors.emojiItemPressed))
            }
        }
        .padding(FluxSpacing.emojiPanelPadding)
        .background(p.surface, in: RoundedRectangle(cornerRadius: FluxRadius.emojiPanel, style: .continuous))
        .fluxBorder(RoundedRectangle(cornerRadius: FluxRadius.emojiPanel, style: .continuous), p.border)
        .shadow(color: Color(rgba: 0, 0, 0, 0.25), radius: 15, y: 12)
        .fixedSize(horizontal: false, vertical: true)
        .alignmentGuide(.top) { d in d.height + FluxSpacing.emojiPanelOffset }
        .transition(.opacity.combined(with: .scale(scale: 0.96, anchor: .bottom)))
    }

    // MARK: Logic

    private func send() {
        guard let me else { return }
        let text = draft
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        draft = ""
        Task {
            do {
                try await store.send(text, from: me)
            } catch {
                draft = text
                session.handle(error)
                toast.show(error)
            }
        }
    }

    /// Получение новых сообщений раз в 3 секунды, пока чат открыт.
    private func poll() async {
        while !Task.isCancelled {
            do {
                try await store.load()
            } catch {
                session.handle(error)
            }
            try? await Task.sleep(for: .seconds(3))
        }
    }
}

// MARK: - .message

struct MessageBubble: View {
    @Environment(\.flux) private var p
    let message: Message
    let isMine: Bool
    let sender: FluxUser?
    let isPending: Bool
    let maxWidth: CGFloat

    var body: some View {
        HStack(spacing: 0) {
            if isMine { Spacer(minLength: 0) }
            bubble
            if !isMine { Spacer(minLength: 0) }
        }
    }

    private var bubble: some View {
        let shape = RoundedRectangle(cornerRadius: FluxRadius.bubble, style: .continuous)
        return VStack(alignment: isMine ? .trailing : .leading, spacing: FluxSpacing.bubbleInnerGap) {
            // .message-sender (row-reverse у исходящих)
            HStack(spacing: FluxSpacing.senderGap) {
                if isMine { senderName; senderAvatar } else { senderAvatar; senderName }
            }
            .opacity(0.95)

            Text(message.text)
                .font(FluxFont.message)
                .lineSpacing(FluxFont.messageLineSpacing)
                .foregroundStyle(p.text)
                .textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: FluxSpacing.metaGap) {
                Text(FluxFormat.time.string(from: message.date))
                if isMine { Text(isPending ? "🕓" : "✓") }
            }
            .font(FluxFont.messageMeta)
            .foregroundStyle(isMine ? FluxColors.messageTimeSent : p.muted)
            .opacity(0.9)
            .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .padding(.vertical, FluxSpacing.bubblePaddingV)
        .padding(.horizontal, FluxSpacing.bubblePaddingH)
        .background(isMine ? p.accent2 : p.surface, in: shape)
        .overlay { if !isMine { shape.strokeBorder(p.border, lineWidth: FluxSize.hairline) } }
        .frame(maxWidth: maxWidth, alignment: isMine ? .trailing : .leading)
        .fixedSize(horizontal: false, vertical: true)
    }

    private var senderAvatar: some View {
        AvatarView(user: sender, size: FluxSize.senderAvatar, font: FluxFont.senderAvatarLetter,
                   fill: AnyShapeStyle(isMine ? FluxColors.senderAvatarSent : FluxColors.senderAvatarReceived),
                   foreground: p.text)
    }

    private var senderName: some View {
        Text(sender?.name ?? (isMine ? "Me" : "User"))
            .font(FluxFont.messageSender)
            .foregroundStyle(p.text)
            .lineLimit(1)
            .frame(maxWidth: FluxSize.senderNameMax, alignment: isMine ? .trailing : .leading)
            .fixedSize()
    }
}

// MARK: - Buttons

/// .mi-icon: 42×42, круг, цвет --tg-muted, hover rgba(148,163,184,0.14)
struct InputIconButton: View {
    @Environment(\.flux) private var p
    let systemName: String
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 19, weight: .regular))
                .foregroundStyle(p.muted)
                .frame(width: FluxSize.inputIcon, height: FluxSize.inputIcon)
        }
        .buttonStyle(CirclePress(normal: .clear, pressed: FluxColors.iconPressed))
        .accessibilityLabel(label)
    }
}

struct CirclePress: ButtonStyle {
    var normal: Color
    var pressed: Color
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(configuration.isPressed ? pressed : normal, in: Circle())
            .contentShape(Circle())
    }
}

struct RoundedPress: ButtonStyle {
    var radius: CGFloat
    var normal: Color = .clear
    var pressed: Color
    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        return configuration.label
            .background(configuration.isPressed ? pressed : normal, in: shape)
            .contentShape(shape)
    }
}
