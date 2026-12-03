import SwiftUI
import UIKit

/// Декодирует avatarDataUrl ("data:image/png;base64,...") вне главного потока и кэширует.
final class DataURLImageCache {
    static let shared = DataURLImageCache()
    private let cache = NSCache<NSString, UIImage>()

    func cached(_ dataURL: String) -> UIImage? {
        cache.object(forKey: dataURL as NSString)
    }

    func image(for dataURL: String) async -> UIImage? {
        if let hit = cached(dataURL) { return hit }
        let decoded: UIImage? = await Task.detached(priority: .utility) {
            guard let comma = dataURL.firstIndex(of: ",") else { return nil }
            let base64 = String(dataURL[dataURL.index(after: comma)...])
            guard let data = Data(base64Encoded: base64, options: .ignoreUnknownCharacters),
                  let image = UIImage(data: data) else { return nil }
            return image.preparingForDisplay() ?? image
        }.value
        if let decoded { cache.setObject(decoded, forKey: dataURL as NSString) }
        return decoded
    }
}

/// .chat-avatar / .user-avatar / .message-sender-avatar / .settings-profile-avatar
struct AvatarView: View {
    let initial: String
    let dataURL: String?
    let size: CGFloat
    let font: Font
    let fill: AnyShapeStyle
    var foreground: Color = FluxColors.white

    @State private var image: UIImage?

    init(user: FluxUser?, size: CGFloat, font: Font, fill: AnyShapeStyle, foreground: Color = FluxColors.white) {
        self.initial = user?.initial ?? "?"
        self.dataURL = user?.avatarDataUrl
        self.size = size
        self.font = font
        self.fill = fill
        self.foreground = foreground
        if let url = user?.avatarDataUrl, !url.isEmpty {
            _image = State(initialValue: DataURLImageCache.shared.cached(url))
        }
    }

    var body: some View {
        ZStack {
            Circle().fill(fill)
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                Text(initial)
                    .font(font)
                    .foregroundStyle(foreground)
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .accessibilityHidden(true)
        .task(id: dataURL) {
            guard let dataURL, !dataURL.isEmpty, image == nil else { return }
            image = await DataURLImageCache.shared.image(for: dataURL)
        }
    }
}
