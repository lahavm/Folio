import SwiftUI

/// Small 14x14pt publication favicon with a crisp monogram fallback.
struct PublicationLogoView: View {
    let feed: Feed?
    let fallbackTitle: String
    let accentColor: Color
    var size: CGFloat = 15

    var body: some View {
        Group {
            if let url = feed?.faviconURL {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .success(let image):
                        image
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                    default:
                        monogramBadge
                    }
                }
            } else {
                monogramBadge
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: 3.5))
    }

    private var monogramBadge: some View {
        let initial = String(fallbackTitle.trimmingCharacters(in: .whitespacesAndNewlines).prefix(1)).uppercased()
        return ZStack {
            accentColor.opacity(0.18)
            Text(initial.isEmpty ? "F" : initial)
                .font(.system(size: size * 0.62, weight: .bold, design: .serif))
                .foregroundStyle(accentColor)
        }
    }
}
