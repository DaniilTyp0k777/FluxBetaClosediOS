import SwiftUI

/// Liquid Glass (iOS 26+) применяется только там, где в вебе уже был
/// полупрозрачный слой с backdrop-filter (тосты). Остальные поверхности — сплошные,
/// как в styles.css, чтобы не менять дизайн.
extension View {
    @ViewBuilder
    func fluxGlass<S: Shape>(in shape: S, fallback: Color) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            self.glassEffect(.regular.tint(fallback), in: shape)
        } else {
            self.background(fallback, in: shape)
                .background(.ultraThinMaterial, in: shape)
        }
        #else
        self.background(fallback, in: shape)
            .background(.ultraThinMaterial, in: shape)
        #endif
    }

    /// Аналог `border: 1px solid ...` для произвольной формы.
    func fluxBorder<S: InsettableShape>(_ shape: S, _ color: Color, width: CGFloat = FluxSize.hairline) -> some View {
        overlay(shape.strokeBorder(color, lineWidth: width))
    }
}

/// Нажатие = :hover/:active из CSS (смена фона), без системной подсветки.
struct PressableBackground: ButtonStyle {
    var normal: Color = .clear
    var pressed: Color

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(configuration.isPressed ? pressed : normal)
            .contentShape(Rectangle())
    }
}
