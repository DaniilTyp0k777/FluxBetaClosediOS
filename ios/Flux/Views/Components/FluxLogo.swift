import SwiftUI

/// SVG-звезда из auth.html (viewBox 0 0 64 64).
struct FluxStarShape: Shape {
    func path(in rect: CGRect) -> Path {
        let points: [CGPoint] = [
            .init(x: 32, y: 6), .init(x: 40.2, y: 22.6), .init(x: 58.5, y: 25.3),
            .init(x: 45.2, y: 38.3), .init(x: 48.3, y: 56.5), .init(x: 32, y: 48.4),
            .init(x: 15.7, y: 56.5), .init(x: 18.8, y: 38.3), .init(x: 5.5, y: 25.3),
            .init(x: 23.8, y: 22.6)
        ]
        let sx = rect.width / 64, sy = rect.height / 64
        var path = Path()
        for (i, p) in points.enumerated() {
            let pt = CGPoint(x: rect.minX + p.x * sx, y: rect.minY + p.y * sy)
            if i == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
        }
        path.closeSubpath()
        return path
    }
}

struct FluxLogo: View {
    var size: CGFloat = FluxSize.logo

    var body: some View {
        FluxStarShape()
            .fill(LinearGradient(
                stops: [
                    .init(color: Color(hex: "#38BDF8"), location: 0),
                    .init(color: Color(hex: "#7C3AED"), location: 0.55),
                    .init(color: Color(hex: "#F97316"), location: 1)
                ],
                // x1=8 y1=8 x2=56 y2=56 в системе 64×64
                startPoint: UnitPoint(x: 0.125, y: 0.125),
                endPoint: UnitPoint(x: 0.875, y: 0.875)))
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}
