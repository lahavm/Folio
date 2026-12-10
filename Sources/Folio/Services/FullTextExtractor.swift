import Foundation
import SwiftSoup

struct ExtractedArticleContent {
    let blocks: [DirectionalBlock]
    let cleanHTML: String
    let plainText: String
    let leadImageURL: String?
    let estimatedReadingMinutes: Int
}

final class FullTextExtractor {
    private let session: URLSession

    init(session: URLSession = .shared) {
        self.session = session
    }

    func extract(from urlString: String) async throws -> ExtractedArticleContent {
        guard let url = URL(string: urlString) else {
            throw URLError(.badURL)
        }

        var request = URLRequest(url: url)
        request.setValue(
            "Mozilla/5.0 (Macintosh; Intel Mac OS X 14_0) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Safari/605.1.15",
            forHTTPHeaderField: "User-Agent"
        )
        request.timeoutInterval = 15

        let (data, _) = try await session.data(for: request)
        let hebrewEncoding = String.Encoding(
            rawValue: CFStringConvertEncodingToNSStringEncoding(CFStringEncoding(CFStringEncodings.windowsHebrew.rawValue))
        )
        guard let html = String(data: data, encoding: .utf8) ?? String(data: data, encoding: hebrewEncoding) else {
            throw URLError(.cannotDecodeContentData)
        }

        let extracted = try parseHTML(html, baseURL: url, isFullPage: true)
        if Self.isBlockedOrChallengePage(extracted.plainText) {
            throw URLError(.resourceUnavailable)
        }
        return extracted
    }

    static func isBlockedOrChallengePage(_ text: String) -> Bool {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.count < 80 { return true }
        let lower = trimmed.lowercased()
        let challengePhrases = [
            "please enable js",
            "disable any ad blocker",
            "enable javascript",
            "checking your browser",
            "just a moment...",
            "verify you are human",
            "attention required! | cloudflare",
            "access to this page has been denied",
            "pardon our interruption"
        ]
        return trimmed.count < 700 && challengePhrases.contains(where: { lower.contains($0) })
    }

    func parseHTML(_ html: String, baseURL: URL?, isFullPage: Bool = false) throws -> ExtractedArticleContent {
        let doc = try SwiftSoup.parse(html, baseURL?.absoluteString ?? "")

        let ogImage = try doc.select("meta[property=og:image], meta[name=twitter:image]").first()?.attr("abs:content")
        let jsonLDBody = isFullPage ? extractJSONLDArticleBody(from: doc) : nil

        if isFullPage {
            let clutterSelectors = [
                "script", "style", "noscript", "iframe", "svg", "form", "button",
                "nav", "header", "footer", "aside",
                "[role=navigation]", "[role=banner]", "[role=complementary]",
                ".advertisement", ".ad", ".ads", ".promo", ".popup", ".modal",
                ".newsletter", ".subscribe", ".comments", ".comment-section",
                ".related-posts", ".related", ".more-stories", ".tags", ".breadcrumbs",
                ".share-buttons", ".social-share", ".share", ".social", ".cookie-banner",
                ".talkbacks", ".author-card", ".outbrain", ".taboola",
                "[class*=taboola]", "[class*=outbrain]", "[class*=talkback]",
                "[class*=related]", "[class*=promo]", "[class*=newsletter]",
                "[id*=taboola]", "[id*=outbrain]", "[id*=talkback]"
            ]
            for selector in clutterSelectors {
                try doc.select(selector).remove()
            }
        } else {
            try doc.select("script, style, noscript, iframe").remove()
        }

        let contentRoot: Element = isFullPage ? (try findMainContentContainer(in: doc)) : (doc.body() ?? doc)
        var blocks: [DirectionalBlock] = []
        var cleanHTMLParts: [String] = []
        var plainParts: [String] = []
        var firstImageURL: String? = (ogImage?.isEmpty == false) ? ogImage : nil

        // Include Ynet/Draft.js paragraph divs (.text_editor_paragraph, [data-block=true]) alongside standard tags
        let selector = isFullPage
            ? "h1, h2, h3, h4, p, blockquote, li, img, div.text_editor_paragraph, div[data-block=true]"
            : "h1, h2, h3, h4, p, blockquote, li, img"
        let elements = try contentRoot.select(selector)
        var seenText = Set<String>()
        var seenImages = Set<String>()

        for el in elements {
            let tag = el.tagName().lowercased()

            if tag == "img" {
                let absSrc = try el.attr("abs:src")
                let src = absSrc.isEmpty ? (try el.attr("src")) : absSrc
                guard isValidArticleImage(src: src, element: el), !seenImages.contains(src) else {
                    continue
                }
                seenImages.insert(src)
                if firstImageURL == nil { firstImageURL = src }
                let alt = try? el.attr("alt")
                blocks.append(DirectionalBlock(
                    kind: .image(url: URL(string: src)!, caption: alt?.isEmpty == true ? nil : alt),
                    text: alt ?? "",
                    direction: .ltr
                ))
                cleanHTMLParts.append("<figure><img src=\"\(src)\" alt=\"\(alt ?? "")\" /></figure>")
                continue
            }

            // Skip link-heavy <li> items in full-page scrapes (usually nav/tag/related-article lists)
            if isFullPage && tag == "li" {
                let totalLen = (try? el.text().count) ?? 0
                let linkLen = (try? el.select("a").array().reduce(0) { $0 + (try $1.text().count) }) ?? 0
                if totalLen == 0 || Double(linkLen) / Double(totalLen) > 0.6 {
                    continue
                }
            }

            // Skip div wrappers that contain nested <p> tags to avoid duplicating text
            if tag == "div", (try? el.select("p").isEmpty()) == false {
                continue
            }

            let text = try el.text().trimmingCharacters(in: .whitespacesAndNewlines)
            guard text.count > 1, !seenText.contains(text) else { continue }
            seenText.insert(text)

            let links = extractLinks(from: el)
            let dir = LanguageDirectionDetector.detectDirection(for: text)

            switch tag {
            case "h1", "h2", "h3", "h4":
                let level = Int(String(tag.dropFirst())) ?? 2
                blocks.append(DirectionalBlock(kind: .heading(level: level), text: text, direction: dir, links: links))
                cleanHTMLParts.append("<\(tag) dir=\"\(dir.htmlDir)\">\(Entities.escape(text))</\(tag)>")
            case "blockquote":
                blocks.append(DirectionalBlock(kind: .blockquote, text: text, direction: dir, links: links))
                cleanHTMLParts.append("<blockquote dir=\"\(dir.htmlDir)\">\(Entities.escape(text))</blockquote>")
            case "li":
                blocks.append(DirectionalBlock(kind: .listItem, text: text, direction: dir, links: links))
                cleanHTMLParts.append("<p dir=\"\(dir.htmlDir)\">• \(Entities.escape(text))</p>")
            default:
                blocks.append(DirectionalBlock(kind: .paragraph, text: text, direction: dir, links: links))
                cleanHTMLParts.append("<p dir=\"\(dir.htmlDir)\">\(Entities.escape(text))</p>")
            }

            plainParts.append(text)
        }

        // Prefer JSON-LD articleBody if DOM extraction yielded very little text
        if isFullPage, plainParts.joined(separator: " ").count < 250, let jsonLDBody, jsonLDBody.count > 200 {
            let ldBlocks = LanguageDirectionDetector.splitIntoDirectionalParagraphs(jsonLDBody)
            blocks = ldBlocks
            plainParts = [jsonLDBody]
            cleanHTMLParts = ldBlocks.map { "<p dir=\"\($0.direction.htmlDir)\">\(Entities.escape($0.text))</p>" }
        } else if plainParts.isEmpty {
            let fallbackText = try contentRoot.text().trimmingCharacters(in: .whitespacesAndNewlines)
            if !fallbackText.isEmpty {
                let fallbackBlocks = LanguageDirectionDetector.splitIntoDirectionalParagraphs(fallbackText)
                blocks.append(contentsOf: fallbackBlocks)
                plainParts.append(fallbackText)
            }
        }

        let plainText = plainParts.joined(separator: "\n\n")
        let wordCount = plainText.split(whereSeparator: { $0.isWhitespace }).count
        let readingMinutes = max(1, Int(ceil(Double(wordCount) / 220.0)))

        return ExtractedArticleContent(
            blocks: blocks,
            cleanHTML: cleanHTMLParts.joined(separator: "\n"),
            plainText: plainText,
            leadImageURL: firstImageURL,
            estimatedReadingMinutes: readingMinutes
        )
    }

    private func isValidArticleImage(src: String, element: Element) -> Bool {
        guard !src.isEmpty, URL(string: src) != nil else { return false }
        let lower = src.lowercased()
        let banned = ["pixel", "tracker", "1x1", "icon", "logo", "avatar", "badge", "share", "facebook", "twitter", "whatsapp", "telegram", "spacer", ".svg"]
        if banned.contains(where: { lower.contains($0) }) { return false }

        if let w = Int((try? element.attr("width")) ?? ""), w > 0, w < 100 { return false }
        if let h = Int((try? element.attr("height")) ?? ""), h > 0, h < 100 { return false }
        return true
    }

    private func extractJSONLDArticleBody(from doc: Document) -> String? {
        guard let scripts = try? doc.select("script[type=application/ld+json]") else { return nil }
        for script in scripts {
            guard let jsonText = try? script.html(),
                  let data = jsonText.data(using: .utf8),
                  let obj = try? JSONSerialization.jsonObject(with: data) else { continue }

            if let body = findArticleBody(in: obj), !body.isEmpty {
                return body
            }
        }
        return nil
    }

    private func findArticleBody(in json: Any) -> String? {
        if let dict = json as? [String: Any] {
            if let body = dict["articleBody"] as? String, !body.isEmpty {
                return body
            }
            for value in dict.values {
                if let found = findArticleBody(in: value) { return found }
            }
        } else if let arr = json as? [Any] {
            for item in arr {
                if let found = findArticleBody(in: item) { return found }
            }
        }
        return nil
    }

    private func extractLinks(from element: Element) -> [InlineLink] {
        guard let anchors = try? element.select("a[href]") else { return [] }
        var result: [InlineLink] = []
        for anchor in anchors {
            let linkText = (try? anchor.text().trimmingCharacters(in: .whitespacesAndNewlines)) ?? ""
            let absHref = (try? anchor.attr("abs:href")) ?? ""
            let rawHref = absHref.isEmpty ? ((try? anchor.attr("href")) ?? "") : absHref
            guard !linkText.isEmpty, let url = URL(string: rawHref),
                  url.scheme == "http" || url.scheme == "https" else {
                continue
            }
            result.append(InlineLink(text: linkText, url: url))
        }
        return result
    }

    private func findMainContentContainer(in doc: Document) throws -> Element {
        let prioritySelectors = [
            "article", "[role=main]", "main",
            ".article-body", ".article-content", ".post-content", ".entry-content", ".story-body",
            ".art_body", "#article-body"
        ]

        var bestElement: Element?
        var bestScore = 0

        for selector in prioritySelectors {
            let candidates = try doc.select(selector)
            for candidate in candidates {
                let score = try scoreElement(candidate)
                if score > bestScore {
                    bestScore = score
                    bestElement = candidate
                }
            }
        }

        if let best = bestElement, bestScore > 150 {
            return best
        }

        for container in try doc.select("div, section") {
            let score = try scoreElement(container)
            if score > bestScore {
                bestScore = score
                bestElement = container
            }
        }

        return bestElement ?? doc.body() ?? doc
    }

    private func scoreElement(_ element: Element) throws -> Int {
        let paragraphs = try element.select("p, div.text_editor_paragraph, div[data-block=true]")
        let pTextLength = try paragraphs.array().reduce(0) { $0 + (try $1.text().count) }
        let linkTextLength = try element.select("a").array().reduce(0) { $0 + (try $1.text().count) }
        let linkDensity = pTextLength > 0 ? Double(linkTextLength) / Double(pTextLength) : 1.0

        if linkDensity > 0.6 { return 0 }
        return pTextLength + (paragraphs.size() * 25)
    }
}
