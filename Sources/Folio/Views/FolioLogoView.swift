import SwiftUI
import AppKit

struct FolioLogoView: View {
    var size: CGFloat = 72

    private var bundleLogo: NSImage? {
        guard let url = Bundle.main.url(forResource: "FolioLogo", withExtension: "png") else {
            return nil
        }
        return NSImage(contentsOf: url)
    }

    var body: some View {
        if let nsImage = bundleLogo {
            Image(nsImage: nsImage)
                .resizable()
                .interpolation(.high)
                .aspectRatio(contentMode: .fit)
                .frame(width: size, height: size)
        } else {
            ZStack(alignment: .topTrailing) {
                RoundedRectangle(cornerRadius: size * 0.22, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color(hex: 0xFBF7F0), Color(hex: 0xEFE8DA)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: size * 0.22, style: .continuous)
                            .stroke(Color(hex: 0x1A1918).opacity(0.14), lineWidth: 1)
                    )
                    .shadow(color: .black.opacity(0.14), radius: size * 0.08, y: size * 0.04)

                // Editorial bookmark ribbon
                BookmarkRibbonShape()
                    .fill(Color(hex: 0x8F2E21))
                    .frame(width: size * 0.09, height: size * 0.20)
                    .padding(.trailing, size * 0.19)

                VStack(spacing: size * 0.04) {
                    Text("F")
                        .font(.custom("Georgia-Bold", size: size * 0.54))
                        .foregroundStyle(Color(hex: 0x1A1918))
                    Rectangle()
                        .fill(Color(hex: 0x8F2E21).opacity(0.85))
                        .frame(width: size * 0.36, height: max(1.5, size * 0.015))
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .frame(width: size, height: size)
        }
    }
}

private struct BookmarkRibbonShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY - rect.width * 0.45))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}
