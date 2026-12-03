import SwiftUI

/// auth.html + auth.css (мобильная версия, max-width: 480px).
struct AuthView: View {
    private enum Step: Equatable { case signIn, signUp, verify }
    private enum Pending: Equatable {
        case signIn(email: String)
        case signUp(name: String, email: String, username: String, password: String)
    }
    private enum Field: Hashable { case email, name, signupEmail, username, password, code }

    @Environment(SessionStore.self) private var session
    @Environment(ToastCenter.self) private var toast

    @State private var step: Step = .signIn
    @State private var pending: Pending?
    @State private var email = ""
    @State private var name = ""
    @State private var signupEmail = ""
    @State private var username = ""
    @State private var password = ""
    @State private var code = ""
    @State private var generatedCode = ""
    @State private var isBusy = false
    @State private var showServer = false
    @AppStorage(NetworkManager.baseURLDefaultsKey) private var apiBase = ""
    @FocusState private var focus: Field?

    var body: some View {
        GeometryReader { geo in
            ScrollView {
                VStack(spacing: 16) {
                    box
                    serverButton
                }
                    .frame(maxWidth: FluxSize.authMaxWidth)
                    .padding(FluxSpacing.authContainerPadding)
                    .frame(maxWidth: .infinity, minHeight: geo.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollDismissesKeyboard(.interactively)
        }
        .background(FluxColors.Auth.background.ignoresSafeArea())
        .environment(\.colorScheme, .light)
        .sheet(isPresented: $showServer) {
            ServerSettingsSheet(apiBase: $apiBase)
                .presentationDetents([.medium])
        }
    }

    /// Адрес server.js (до входа в аккаунт). Тот же ключ, что в «Продвинутых настройках».
    private var serverButton: some View {
        Button { showServer = true } label: {
            Text("Сервер: \(NetworkManager.shared.baseURL.absoluteString)")
                .font(FluxFont.formText)
                .foregroundStyle(FluxColors.white.opacity(0.85))
                .lineLimit(1)
                .truncationMode(.middle)
        }
        .buttonStyle(.plain)
        .id(apiBase)
    }

    // MARK: Box

    private var box: some View {
        VStack(spacing: 0) {
            VStack(spacing: FluxSpacing.logoGap) {
                FluxLogo()
                Text("Flux")
                    .font(FluxFont.logoTitle)
                    .foregroundStyle(FluxColors.Auth.primary)
            }
            .padding(.bottom, FluxSpacing.logoBottom)

            Group {
                switch step {
                case .signIn: signInForm
                case .signUp: signUpForm
                case .verify: verifyForm
                }
            }
            .transition(.opacity)
        }
        .padding(.vertical, FluxSpacing.authBoxPaddingV)
        .padding(.horizontal, FluxSpacing.authBoxPaddingH)
        .background(FluxColors.Auth.box, in: RoundedRectangle(cornerRadius: FluxRadius.authBox, style: .continuous))
        .shadow(color: FluxColors.Auth.boxShadow, radius: 12.5, y: 10)
    }

    // MARK: Sign in

    private var signInForm: some View {
        VStack(alignment: .leading, spacing: 0) {
            formHeader("Sign in to Flux", "Please enter your email.")
            AuthField(label: "Email", placeholder: "Email", text: $email, isFocused: focus == .email)
                .focused($focus, equals: .email)
                .keyboardType(.emailAddress)
                .textContentType(.emailAddress)
                .submitLabel(.next)
                .onSubmit(startSignIn)
            PrimaryAuthButton(title: "Next", isBusy: isBusy, action: startSignIn)
            switchLink("Don't have an account?", "Sign up") { go(.signUp) }
        }
    }

    // MARK: Sign up

    private var signUpForm: some View {
        VStack(alignment: .leading, spacing: 0) {
            formHeader("Create your account", "Please enter your details to sign up.")
            AuthField(label: "Full Name", placeholder: "John Doe", text: $name, isFocused: focus == .name)
                .focused($focus, equals: .name)
                .textContentType(.name)
                .submitLabel(.next)
                .onSubmit { focus = .signupEmail }
            AuthField(label: "Email", placeholder: "Email", text: $signupEmail, isFocused: focus == .signupEmail)
                .focused($focus, equals: .signupEmail)
                .keyboardType(.emailAddress)
                .textContentType(.emailAddress)
                .submitLabel(.next)
                .onSubmit { focus = .username }
            AuthField(label: "Username", placeholder: "username", text: $username, isFocused: focus == .username)
                .focused($focus, equals: .username)
                .textContentType(.username)
                .submitLabel(.next)
                .onSubmit { focus = .password }
            AuthField(label: "Password", placeholder: "Create a password", text: $password,
                      isSecure: true, isFocused: focus == .password)
                .focused($focus, equals: .password)
                .textContentType(.newPassword)
                .submitLabel(.go)
                .onSubmit(startSignUp)
            PrimaryAuthButton(title: "Sign Up", isBusy: isBusy, action: startSignUp)
            switchLink("Already have an account?", "Sign in") { go(.signIn) }
        }
    }

    // MARK: Verification

    private var verifyForm: some View {
        VStack(alignment: .leading, spacing: 0) {
            formHeader("Verification", "We've sent a code to your email. Please enter it below.")
            Text("Код: \(generatedCode)")
                .font(FluxFont.formText)
                .foregroundStyle(FluxColors.Auth.body)

            CodeBoxes(code: $code, isFocused: focus == .code)
                .focused($focus, equals: .code)
                .padding(.vertical, FluxSpacing.codeRowVertical)
                .onChange(of: code) { _, newValue in
                    let digits = String(newValue.filter(\.isNumber).prefix(5))
                    if digits != newValue { code = digits }
                    if digits.count == 5 { verify() }
                }

            HStack(spacing: 4) {
                Text("Didn't receive the code?")
                Button("Resend code", action: resend)
                    .font(FluxFont.label)
                    .foregroundStyle(FluxColors.Auth.primary)
            }
            .font(FluxFont.formText)
            .foregroundStyle(FluxColors.Auth.body)
            .padding(.vertical, FluxSpacing.resendVertical)

            PrimaryAuthButton(title: "Verify", isBusy: isBusy, action: verify)
        }
        .onAppear { focus = .code }
    }

    // MARK: Pieces

    private func formHeader(_ title: String, _ subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title)
                .font(FluxFont.formTitle)
                .foregroundStyle(FluxColors.Auth.heading)
                .padding(.bottom, FluxSpacing.h2Bottom)
            Text(subtitle)
                .font(FluxFont.formText)
                .foregroundStyle(FluxColors.Auth.body)
                .padding(.bottom, FluxSpacing.pBottom)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func switchLink(_ text: String, _ link: String, action: @escaping () -> Void) -> some View {
        HStack(spacing: 4) {
            Text(text).foregroundStyle(FluxColors.Auth.body)
            Button(link, action: action)
                .font(FluxFont.label)
                .foregroundStyle(FluxColors.Auth.primary)
        }
        .font(FluxFont.formText)
        .frame(maxWidth: .infinity)
        .padding(.top, FluxSpacing.switchTop)
    }

    // MARK: Logic (auth.js)

    private func go(_ next: Step) {
        withAnimation(.spring()) { step = next }
    }

    private func startSignIn() {
        let value = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard value.contains("@") else {
            toast.show("Введите корректный email", .error)
            return
        }
        pending = .signIn(email: value)
        sendCode()
    }

    private func startSignUp() {
        let n = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let e = signupEmail.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let u = username.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !n.isEmpty, !e.isEmpty, !u.isEmpty, !password.isEmpty else {
            toast.show("Заполните все поля", .error)
            return
        }
        pending = .signUp(name: n, email: e, username: u, password: password)
        sendCode()
    }

    /// generateVerificationCode(): 5-значный тестовый код.
    private func sendCode() {
        generatedCode = String(Int.random(in: 10000...99999))
        code = ""
        go(.verify)
    }

    private func resend() {
        generatedCode = String(Int.random(in: 10000...99999))
        code = ""
        toast.show("Код отправлен повторно", .info)
    }

    private func verify() {
        guard !isBusy, let pending else { return }
        guard code == generatedCode else {
            if code.count == 5 { toast.show("Неверный код", .error) }
            return
        }
        isBusy = true
        Task {
            defer { isBusy = false }
            do {
                switch pending {
                case .signIn(let email):
                    try await session.signIn(email: email)
                case let .signUp(name, email, username, password):
                    try await session.signUp(name: name, username: username, email: email, password: password)
                }
                toast.show("Добро пожаловать!", .success)
            } catch {
                toast.show(error)
            }
        }
    }
}

// MARK: - Components

/// .form-group: label + input (padding 12/15, border 1px #ddd, radius 8, focus ring).
private struct AuthField: View {
    let label: String
    let placeholder: String
    @Binding var text: String
    var isSecure = false
    var isFocused = false

    var body: some View {
        VStack(alignment: .leading, spacing: FluxSpacing.labelBottom) {
            Text(label)
                .font(FluxFont.label)
                .foregroundStyle(FluxColors.Auth.label)
            Group {
                let prompt = Text(placeholder).foregroundColor(FluxColors.Auth.placeholder)
                if isSecure {
                    SecureField("", text: $text, prompt: prompt)
                } else {
                    TextField("", text: $text, prompt: prompt)
                }
            }
            .font(FluxFont.input)
            .foregroundStyle(FluxColors.Auth.inputText)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .padding(.vertical, FluxSpacing.inputPaddingV)
            .padding(.horizontal, FluxSpacing.inputPaddingH)
            .overlay(
                RoundedRectangle(cornerRadius: FluxRadius.authInput, style: .continuous)
                    .strokeBorder(isFocused ? FluxColors.Auth.primary : FluxColors.Auth.inputBorder, lineWidth: 1)
            )
            .overlay(
                RoundedRectangle(cornerRadius: FluxRadius.authInput + 1, style: .continuous)
                    .stroke(FluxColors.Auth.focusRing, lineWidth: 2)
                    .padding(-1)
                    .opacity(isFocused ? 1 : 0)
            )
            .animation(.spring(response: 0.3, dampingFraction: 0.9), value: isFocused)
        }
        .padding(.bottom, FluxSpacing.formGroupBottom)
    }
}

/// .btn-primary
private struct PrimaryAuthButton: View {
    let title: String
    var isBusy = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                Text(title).opacity(isBusy ? 0 : 1)
                if isBusy { ProgressView().tint(FluxColors.white) }
            }
            .font(FluxFont.button)
            .foregroundStyle(FluxColors.white)
            .frame(maxWidth: .infinity)
            .padding(FluxSpacing.buttonPadding)
        }
        .buttonStyle(AuthPrimaryStyle())
        .disabled(isBusy)
        .padding(.top, FluxSpacing.buttonTop)
    }
}

private struct AuthPrimaryStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(configuration.isPressed ? FluxColors.Auth.primaryPressed : FluxColors.Auth.primary,
                        in: RoundedRectangle(cornerRadius: FluxRadius.authInput, style: .continuous))
    }
}

/// .verification-code: 5 ячеек 40×50, border 2px, radius 8. Один скрытый TextField
/// (поддерживает автоподстановку кода iOS через .oneTimeCode).
private struct CodeBoxes: View {
    @Binding var code: String
    var isFocused: Bool

    var body: some View {
        ZStack {
            HStack(spacing: FluxSpacing.codeGap) {
                ForEach(0..<5, id: \.self) { index in
                    let chars = Array(code)
                    let active = isFocused && index == min(chars.count, 4)
                    Text(index < chars.count ? String(chars[index]) : "")
                        .font(FluxFont.codeDigit)
                        .foregroundStyle(FluxColors.Auth.inputText)
                        .frame(width: FluxSize.codeInputWidth, height: FluxSize.codeInputHeight)
                        .overlay(
                            RoundedRectangle(cornerRadius: FluxRadius.authInput, style: .continuous)
                                .strokeBorder(active ? FluxColors.Auth.primary : FluxColors.Auth.inputBorder, lineWidth: 2)
                        )
                        .shadow(color: active ? FluxColors.Auth.codeFocusGlow : .clear, radius: 2.5)
                    if index < 4 { Spacer(minLength: 0) }
                }
            }
            TextField("", text: $code)
                .keyboardType(.numberPad)
                .textContentType(.oneTimeCode)
                .foregroundStyle(.clear)
                .tint(.clear)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .opacity(0.02)
                .accessibilityLabel("Код подтверждения")
        }
        .frame(height: FluxSize.codeInputHeight)
        .animation(.spring(response: 0.3, dampingFraction: 0.9), value: code)
    }
}

// MARK: - Адрес сервера

private struct ServerSettingsSheet: View {
    @Binding var apiBase: String
    @Environment(\.dismiss) private var dismiss
    @State private var draft = ""
    @State private var status: String?
    @State private var isChecking = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Адрес сервера")
                .font(FluxFont.formTitle)
                .foregroundStyle(FluxColors.Auth.heading)
                .padding(.bottom, FluxSpacing.h2Bottom)
            Text("Укажите адрес, где запущен server.js. Например http://192.168.1.10:3000 или https://your-app.onrender.com")
                .font(FluxFont.formText)
                .foregroundStyle(FluxColors.Auth.body)
                .padding(.bottom, FluxSpacing.pBottom)
            AuthField(label: "URL", placeholder: "http://192.168.1.10:3000", text: $draft, isFocused: true)
                .keyboardType(.URL)
            if let status {
                Text(status)
                    .font(FluxFont.formText)
                    .foregroundStyle(FluxColors.Auth.body)
            }
            PrimaryAuthButton(title: "Сохранить и проверить", isBusy: isChecking, action: save)
            Spacer(minLength: 0)
        }
        .padding(.vertical, FluxSpacing.authBoxPaddingV)
        .padding(.horizontal, FluxSpacing.authBoxPaddingH)
        .background(FluxColors.Auth.box.ignoresSafeArea())
        .environment(\.colorScheme, .light)
        .onAppear { draft = apiBase.isEmpty ? NetworkManager.shared.baseURL.absoluteString : apiBase }
    }

    private func save() {
        var value = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        while value.hasSuffix("/") { value.removeLast() }
        if !value.isEmpty, !value.lowercased().hasPrefix("http") { value = "http://" + value }
        apiBase = value
        draft = value
        isChecking = true
        Task {
            let ok = await NetworkManager.shared.health()
            isChecking = false
            if ok {
                dismiss()
            } else {
                status = "Сервер не отвечает по адресу \(NetworkManager.shared.baseURL.absoluteString)"
            }
        }
    }
}
