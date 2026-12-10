import SwiftUI
import AppKit

enum EditorialTheme: String, CaseIterable, Identifiable {
    case newsprint
    case nightEdition
    case sepia
    case nord
    case catppuccin
    case dracula

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .newsprint: return "Newsprint"
        case .nightEdition: return "Night Edition"
        case .sepia: return "Sepia"
        case .nord: return "Nord"
        case .catppuccin: return "Catppuccin"
        case .dracula: return "Dracula"
        }
    }

    var colorScheme: ColorScheme {
        switch self {
        case .newsprint, .sepia:
            return .light
        case .nightEdition, .nord, .catppuccin, .dracula:
            return .dark
        }
    }

    var backgroundColor: Color {
        switch self {
        case .newsprint: return Color(hex: 0xFAF8F5)
        case .nightEdition: return Color(hex: 0x121212)
        case .sepia: return Color(hex: 0xF4ECD8)
        case .nord: return Color(hex: 0x2E3440)
        case .catppuccin: return Color(hex: 0x1E1E2E)
        case .dracula: return Color(hex: 0x282A36)
        }
    }

    var secondaryBackgroundColor: Color {
        switch self {
        case .newsprint: return Color(hex: 0xF2EFE9)
        case .nightEdition: return Color(hex: 0x1A1A1A)
        case .sepia: return Color(hex: 0xEBE1C8)
        case .nord: return Color(hex: 0x3B4252)
        case .catppuccin: return Color(hex: 0x181825)
        case .dracula: return Color(hex: 0x21222C)
        }
    }

    var primaryTextColor: Color {
        switch self {
        case .newsprint: return Color(hex: 0x1A1A1A)
        case .nightEdition: return Color(hex: 0xE5E5E0)
        case .sepia: return Color(hex: 0x3B2F23)
        case .nord: return Color(hex: 0xECEFF4)
        case .catppuccin: return Color(hex: 0xCDD6F4)
        case .dracula: return Color(hex: 0xF8F8F2)
        }
    }

    var secondaryTextColor: Color {
        switch self {
        case .newsprint: return Color(hex: 0x5C5C5C)
        case .nightEdition: return Color(hex: 0x9A9A94)
        case .sepia: return Color(hex: 0x756452)
        case .nord: return Color(hex: 0xD8DEE9)
        case .catppuccin: return Color(hex: 0xA6ADC8)
        case .dracula: return Color(hex: 0xB8BED9)
        }
    }

    var accentColor: Color {
        switch self {
        case .newsprint: return Color(hex: 0x8B261D)
        case .nightEdition: return Color(hex: 0xE06C5F)
        case .sepia: return Color(hex: 0x8C4A27)
        case .nord: return Color(hex: 0x88C0D0)
        case .catppuccin: return Color(hex: 0xCBA6F7)
        case .dracula: return Color(hex: 0xBD93F9)
        }
    }

    var highlightTintColor: Color {
        switch self {
        case .newsprint: return Color(hex: 0xFDF3D1)
        case .nightEdition: return Color(hex: 0x2F2918)
        case .sepia: return Color(hex: 0xEAD9B0)
        case .nord: return Color(hex: 0x434C5E)
        case .catppuccin: return Color(hex: 0x313244)
        case .dracula: return Color(hex: 0x44475A)
        }
    }

    /// Pastel dark yellow highlighter marker color
    var markerHighlightColor: Color {
        switch self {
        case .newsprint: return Color(hex: 0xD4B24C, alpha: 0.48)
        case .nightEdition: return Color(hex: 0xB5932F, alpha: 0.45)
        case .sepia: return Color(hex: 0xC9A642, alpha: 0.48)
        case .nord: return Color(hex: 0xEBCB8B, alpha: 0.40)
        case .catppuccin: return Color(hex: 0xF9E2AF, alpha: 0.36)
        case .dracula: return Color(hex: 0xF1FA8C, alpha: 0.34)
        }
    }

    var hairlineColor: Color {
        switch self {
        case .newsprint: return Color(hex: 0xE3DFD6)
        case .nightEdition: return Color(hex: 0x2A2A2A)
        case .sepia: return Color(hex: 0xDCD0B6)
        case .nord: return Color(hex: 0x4C566A)
        case .catppuccin: return Color(hex: 0x313244)
        case .dracula: return Color(hex: 0x44475A)
        }
    }

    var backgroundHex: String {
        switch self {
        case .newsprint: return "#FAF8F5"
        case .nightEdition: return "#121212"
        case .sepia: return "#F4ECD8"
        case .nord: return "#2E3440"
        case .catppuccin: return "#1E1E2E"
        case .dracula: return "#282A36"
        }
    }

    var textHex: String {
        switch self {
        case .newsprint: return "#1A1A1A"
        case .nightEdition: return "#E5E5E0"
        case .sepia: return "#3B2F23"
        case .nord: return "#ECEFF4"
        case .catppuccin: return "#CDD6F4"
        case .dracula: return "#F8F8F2"
        }
    }
}

enum EditorialFont {
    static let systemSerifOption = "System Serif"
    static let systemSansOption = "System Sans"

    static var availableEnglishFonts: [String] {
        let preferred = ["Charter", "Georgia", "Baskerville", "Palatino", "Times New Roman", "Hoefler Text", "Helvetica Neue", "Avenir Next"]
        let installed = Set(NSFontManager.shared.availableFontFamilies)
        return [systemSerifOption, systemSansOption] + preferred.filter { installed.contains($0) }
    }

    static var availableHebrewFonts: [String] {
        let preferred = ["Frank Ruhl Libre", "David", "Times New Roman", "Arial Hebrew", "Raanana", "Corsiva Hebrew", "New Peninim MT", "Tahoma", "Arial"]
        let installed = Set(NSFontManager.shared.availableFontFamilies)
        return [systemSerifOption, systemSansOption] + preferred.filter { installed.contains($0) }
    }

    static func headline(size: CGFloat, isRTL: Bool, family: String? = nil) -> Font {
        font(size: size, weight: .bold, isRTL: isRTL, family: family)
    }

    static func body(size: CGFloat, isRTL: Bool, family: String? = nil) -> Font {
        font(size: size, weight: .regular, isRTL: isRTL, family: family)
    }

    static func subheading(size: CGFloat, isRTL: Bool, family: String? = nil) -> Font {
        font(size: size, weight: .semibold, isRTL: isRTL, family: family)
    }

    static func metadata(_ size: CGFloat = 11) -> Font {
        .system(size: size, weight: .medium, design: .default)
    }

    private static func font(size: CGFloat, weight: Font.Weight, isRTL: Bool, family: String?) -> Font {
        let chosen = family ?? (isRTL
            ? (UserDefaults.standard.string(forKey: "FolioHebrewFont") ?? systemSerifOption)
            : (UserDefaults.standard.string(forKey: "FolioEnglishFont") ?? systemSerifOption))

        switch chosen {
        case systemSerifOption:
            return .system(size: size, weight: weight, design: .serif)
        case systemSansOption:
            return .system(size: size, weight: weight, design: .default)
        default:
            return .custom(chosen, size: size).weight(weight)
        }
    }
}

extension Color {
    init(hex: UInt, alpha: Double = 1.0) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255.0,
            green: Double((hex >> 8) & 0xFF) / 255.0,
            blue: Double(hex & 0xFF) / 255.0,
            opacity: alpha
        )
    }
}
