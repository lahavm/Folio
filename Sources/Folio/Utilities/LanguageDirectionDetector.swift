import Foundation
import NaturalLanguage
import SwiftUI

enum TextDirection: String, Codable {
    case ltr
    case rtl

    var layoutDirection: LayoutDirection {
        self == .rtl ? .rightToLeft : .leftToRight
    }

    var textAlignment: TextAlignment { .leading }
    var horizontalAlignment: HorizontalAlignment { .leading }
    var frameAlignment: Alignment { .leading }

    var htmlDir: String { rawValue }

    func applyBidiIsolate(to text: String) -> String {
        switch self {
        case .rtl:
            return "\u{2067}\(text)\u{2069}"
        case .ltr:
            return "\u{2066}\(text)\u{2069}"
        }
    }
}

struct InlineLink: Hashable {
    let text: String
    let url: URL
}

struct DirectionalBlock: Identifiable, Hashable {
    enum Kind: Hashable {
        case paragraph
        case heading(level: Int)
        case blockquote
        case listItem
        case image(url: URL, caption: String?)
    }

    let id = UUID()
    let kind: Kind
    let text: String
    let direction: TextDirection
    let links: [InlineLink]

    init(kind: Kind, text: String, direction: TextDirection, links: [InlineLink] = []) {
        self.kind = kind
        self.text = text
        self.direction = direction
        self.links = links
    }
}

enum LanguageDirectionDetector {
    static func detectDirection(for text: String) -> TextDirection {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return .ltr }

        var rtlCount = 0
        var ltrCount = 0

        for scalar in trimmed.unicodeScalars {
            let v = scalar.value
            if (0x0590...0x05FF).contains(v) || (0x0600...0x06FF).contains(v) || (0xFB1D...0xFDFF).contains(v) {
                rtlCount += 1
            } else if (0x0041...0x005A).contains(v) || (0x0061...0x007A).contains(v) {
                ltrCount += 1
            }
        }

        if rtlCount > 0 && rtlCount >= ltrCount {
            return .rtl
        }
        if ltrCount > rtlCount * 2 {
            return .ltr
        }

        let recognizer = NLLanguageRecognizer()
        recognizer.processString(trimmed)
        if let lang = recognizer.dominantLanguage {
            let rtlLanguages: Set<NLLanguage> = [.hebrew, .arabic, .persian, .urdu]
            return rtlLanguages.contains(lang) ? .rtl : .ltr
        }

        return rtlCount > 0 ? .rtl : .ltr
    }

    static func splitIntoDirectionalParagraphs(_ plainText: String) -> [DirectionalBlock] {
        plainText
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .map { line in
                DirectionalBlock(
                    kind: .paragraph,
                    text: line,
                    direction: detectDirection(for: line)
                )
            }
    }
}
