import SwiftUI

/// .fx-toast — фиксирован снизу по центру, bottom: 18px.
struct ToastOverlay: View {
    @Environment(ToastCenter.self) private var toasts

    var body: some View {
        VStack {
            Spacer()
            if let toast = toasts.current {
                let shape = RoundedRectangle(cornerRadius: FluxRadius.toast, style: .continuous)
                Text(toast.text)
                    .font(FluxFont.toast)
                    .foregroundStyle(FluxColors.white)
                    .multilineTextAlignment(.center)
                    .padding(.vertical, FluxSpacing.toastPaddingV)
                    .padding(.horizontal, FluxSpacing.toastPaddingH)
                    .frame(maxWidth: FluxSize.toastMaxWidth)
                    .fluxGlass(in: shape, fallback: FluxColors.toastBg)
                    .fluxBorder(shape, borderColor(toast.kind))
                    .shadow(color: FluxColors.toastShadow, radius: 15, y: 12)
                    .padding(.horizontal, 12)
                    .padding(.bottom, FluxSpacing.toastBottom)
                    .transition(.opacity.combined(with: .offset(y: 8)))
                    .id(toast.id)
                    .accessibilityAddTraits(.isStaticText)
            }
        }
        .allowsHitTesting(false)
    }

    private func borderColor(_ kind: ToastCenter.Kind) -> Color {
        switch kind {
        case .info: return FluxColors.toastBorder
        case .success: return FluxColors.toastSuccessBorder
        case .error: return FluxColors.toastErrorBorder
        }
    }
}
