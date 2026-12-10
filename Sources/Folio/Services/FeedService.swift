import Foundation
import FeedKit
import SwiftSoup

struct ParsedArticleDTO {
    let guid: String
    let title: String
    let url: String
    let author: String?
    let summary: String
    let rawHTML: String
    let leadImageURL: String?
    let publishedAt: Date
    let isRTL: Bool
    let estimatedReadingMinutes: Int
    let category: ArticleCategory
}

struct ParsedFeedDTO {
    let title: String
    let feedURL: String
    let siteURL: String?
    let description: String?
    let articles: [ParsedArticleDTO]
}

enum FeedServiceError: LocalizedError {
    case invalidURL
    case noFeedFound
    case parsingFailed(String)

    var errorDescription: String? {
        switch self {
        case .invalidURL: return "The provided URL is invalid."
        case .noFeedFound: return "No RSS or Atom feed could be discovered at this URL."
        case .parsingFailed(let msg): return "Failed to parse feed: \(msg)"
        }
    }
}

final class FeedService {
    private let session: URLSession

    init(session: URLSession = .shared) {
        self.session = session
    }

    func discoverAndFetchFeed(from input: String) async throws -> ParsedFeedDTO {
        let normalized = normalizeURLString(input)
        guard let initialURL = URL(string: normalized) else {
            throw FeedServiceError.invalidURL
        }

        if let directFeed = try? await fetchAndParseFeed(at: initialURL), !directFeed.articles.isEmpty {
            return directFeed
        }

        let discoveredURLs = (try? await discoverFeedURLs(fromHTMLAt: initialURL)) ?? []
        for candidate in discoveredURLs {
            if let feed = try? await fetchAndParseFeed(at: candidate), !feed.articles.isEmpty {
                return feed
            }
        }

        var candidateURLs: [URL] = []
        let host = initialURL.host?.lowercased() ?? ""
        if host.contains("n12.co.il") {
            if let u = URL(string: "https://rcs.mako.co.il/rss/31750a2610f26110VgnVCM1000005201000aRCRD.xml") { candidateURLs.append(u) }
            if let u = URL(string: "https://rcs.mako.co.il/rss/news-israel.xml") { candidateURLs.append(u) }
        } else if host.contains("mako.co.il") {
            if let u = URL(string: "https://rcs.mako.co.il/rss/news-israel.xml") { candidateURLs.append(u) }
            if let u = URL(string: "https://rcs.mako.co.il/rss/31750a2610f26110VgnVCM1000005201000aRCRD.xml") { candidateURLs.append(u) }
        } else if host.contains("israelhayom.co.il") {
            if let u = URL(string: "https://www.israelhayom.co.il/rss.xml") { candidateURLs.append(u) }
        } else if host.contains("haaretz.co.il") {
            if let u = URL(string: "https://www.haaretz.co.il/cmlink/1.1410478") { candidateURLs.append(u) }
        } else if host.contains("walla.co.il") {
            if let u = URL(string: "https://www.walla.co.il/rss/feed/news/israel") { candidateURLs.append(u) }
        } else if host.contains("globes.co.il") {
            if let u = URL(string: "https://www.globes.co.il/webservice/rss/rssfeeder.asmx/FeederNode?iID=2") { candidateURLs.append(u) }
        } else if host.contains("nytimes.com") {
            if let u = URL(string: "https://rss.nytimes.com/services/xml/rss/nyt/HomePage.xml") { candidateURLs.append(u) }
            if let u = URL(string: "https://rss.nytimes.com/services/xml/rss/nyt/World.xml") { candidateURLs.append(u) }
        } else if host.contains("bbc.com") || host.contains("bbc.co.uk") {
            if let u = URL(string: "https://feeds.bbci.co.uk/news/rss.xml") { candidateURLs.append(u) }
        } else if host.contains("economist.com") {
            if let u = URL(string: "https://www.economist.com/the-world-this-week/rss.xml") { candidateURLs.append(u) }
            if let u = URL(string: "https://www.economist.com/latest/rss.xml") { candidateURLs.append(u) }
        }

        let commonPaths = [
            "/feed", "/rss", "/rss.xml", "/atom.xml", "/feed.xml", "/index.xml",
            "/Integration/StoryRss2.xml", "/srv/rss"
        ]
        for path in commonPaths {
            if let candidate = URL(string: path, relativeTo: initialURL)?.absoluteURL {
                candidateURLs.append(candidate)
            }
        }

        for candidate in candidateURLs {
            if let feed = try? await fetchAndParseFeed(at: candidate), !feed.articles.isEmpty {
                return feed
            }
        }

        throw FeedServiceError.noFeedFound
    }

    func fetchAndParseFeed(at url: URL) async throws -> ParsedFeedDTO {
        let userAgents = [
            "Folio/1.0 (macOS RSS Reader)",
            "Mozilla/5.0 (Macintosh; Intel Mac OS X 14_0) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Safari/605.1.15"
        ]

        var rawData: Data?
        var lastError: Error?

        for ua in userAgents {
            var request = URLRequest(url: url)
            request.setValue(ua, forHTTPHeaderField: "User-Agent")
            request.setValue("application/rss+xml, application/atom+xml, application/xml, text/xml, */*", forHTTPHeaderField: "Accept")
            request.timeoutInterval = 15

            do {
                let (data, response) = try await session.data(for: request)
                if let http = response as? HTTPURLResponse, http.statusCode >= 400 {
                    lastError = FeedServiceError.parsingFailed("HTTP \(http.statusCode)")
                    continue
                }
                rawData = data
                break
            } catch {
                lastError = error
            }
        }

        guard let fetchedData = rawData else {
            throw lastError ?? FeedServiceError.parsingFailed("Unable to load feed")
        }

        let normalizedData = normalizeXMLData(fetchedData)
        let parser = FeedParser(data: normalizedData)
        let result = parser.parse()

        switch result {
        case .success(let feed):
            let dto = mapFeed(feed, feedURL: url.absoluteString)
            if !dto.articles.isEmpty {
                return dto
            }
            if let fallback = try? fallbackParseWithSwiftSoup(data: normalizedData, feedURL: url.absoluteString),
               !fallback.articles.isEmpty {
                return fallback
            }
            return dto
        case .failure(let error):
            if let fallback = try? fallbackParseWithSwiftSoup(data: normalizedData, feedURL: url.absoluteString),
               !fallback.articles.isEmpty {
                return fallback
            }
            throw FeedServiceError.parsingFailed(error.localizedDescription)
        }
    }

    /// Lenient XML parser fallback using SwiftSoup for feeds with non-standard dates or unescaped entities.
    private func fallbackParseWithSwiftSoup(data: Data, feedURL: String) throws -> ParsedFeedDTO {
        guard let xml = String(data: data, encoding: .utf8), !xml.isEmpty else {
            throw FeedServiceError.parsingFailed("Empty XML")
        }
        let doc = try SwiftSoup.parse(xml, feedURL, Parser.xmlParser())
        let channelTitle = (try? doc.select("channel > title, feed > title").first()?.text())?.trimmingCharacters(in: .whitespacesAndNewlines)
        let channelLink = try? doc.select("channel > link, feed > link").first()?.text()

        let rssItems = try doc.select("item")
        let atomEntries = try doc.select("entry")
        var parsedArticles: [ParsedArticleDTO] = []

        if !rssItems.isEmpty() {
            for item in rssItems {
                let title = (try? item.select("title").first()?.text())?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                guard !title.isEmpty else { continue }
                let link = (try? item.select("link").first()?.text())?.trimmingCharacters(in: .whitespacesAndNewlines) ?? feedURL
                let guid = (try? item.select("guid").first()?.text())?.trimmingCharacters(in: .whitespacesAndNewlines) ?? link
                let rawHTML = (try? item.select("content\\:encoded, description").first()?.text()) ?? ""
                let plain = stripHTML(rawHTML)
                let summary = String(plain.prefix(240))
                let pubStr = (try? item.select("pubDate").first()?.text()) ?? ""
                let pubDate = parseFlexibleDate(pubStr) ?? .now
                let image = (try? item.select("enclosure").first()?.attr("url")) ?? extractFirstImageURL(from: rawHTML)
                let catTags = (try? item.select("category").array().compactMap { try? $0.text() }) ?? []

                parsedArticles.append(ParsedArticleDTO(
                    guid: guid,
                    title: title,
                    url: link,
                    author: try? item.select("author, dc\\:creator").first()?.text(),
                    summary: summary,
                    rawHTML: rawHTML,
                    leadImageURL: image,
                    publishedAt: pubDate,
                    isRTL: LanguageDirectionDetector.detectDirection(for: "\(title) \(summary)") == .rtl,
                    estimatedReadingMinutes: estimateReadingTime(plain),
                    category: ArticleCategoryClassifier.classify(title: title, summary: summary, url: link, feedCategories: catTags)
                ))
            }
        } else if !atomEntries.isEmpty() {
            for entry in atomEntries {
                let title = (try? entry.select("title").first()?.text())?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                guard !title.isEmpty else { continue }
                let link = (try? entry.select("link").first()?.attr("href")) ?? feedURL
                let guid = (try? entry.select("id").first()?.text()) ?? link
                let rawHTML = (try? entry.select("content, summary").first()?.text()) ?? ""
                let plain = stripHTML(rawHTML)
                let summary = String(plain.prefix(240))
                let pubStr = (try? entry.select("published, updated").first()?.text()) ?? ""
                let pubDate = parseFlexibleDate(pubStr) ?? .now

                let catTags = (try? entry.select("category").array().compactMap { try? $0.attr("term") }) ?? []
                parsedArticles.append(ParsedArticleDTO(
                    guid: guid,
                    title: title,
                    url: link,
                    author: try? entry.select("author > name").first()?.text(),
                    summary: summary,
                    rawHTML: rawHTML,
                    leadImageURL: extractFirstImageURL(from: rawHTML),
                    publishedAt: pubDate,
                    isRTL: LanguageDirectionDetector.detectDirection(for: "\(title) \(summary)") == .rtl,
                    estimatedReadingMinutes: estimateReadingTime(plain),
                    category: ArticleCategoryClassifier.classify(title: title, summary: summary, url: link, feedCategories: catTags)
                ))
            }
        }

        return ParsedFeedDTO(
            title: (channelTitle?.isEmpty == false ? channelTitle! : nil) ?? URL(string: feedURL)?.host ?? "Feed",
            feedURL: feedURL,
            siteURL: channelLink,
            description: nil,
            articles: parsedArticles
        )
    }

    private func parseFlexibleDate(_ raw: String) -> Date? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let iso = ISO8601DateFormatter()
        if let d = iso.date(from: trimmed) { return d }

        let formats = [
            "EEE, dd MMM yyyy HH:mm:ss Z",
            "EEE, dd MMM yyyy HH:mm:ss zzz",
            "dd MMM yyyy HH:mm:ss Z",
            "yyyy-MM-dd'T'HH:mm:ssZ",
            "yyyy-MM-dd HH:mm:ss"
        ]
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        for fmt in formats {
            formatter.dateFormat = fmt
            if let d = formatter.date(from: trimmed) { return d }
        }
        return nil
    }

    private func normalizeXMLData(_ data: Data) -> Data {
        let hebrewWin = String.Encoding(
            rawValue: CFStringConvertEncodingToNSStringEncoding(CFStringEncoding(CFStringEncodings.windowsHebrew.rawValue))
        )
        let hebrewISO = String.Encoding(
            rawValue: CFStringConvertEncodingToNSStringEncoding(CFStringEncoding(CFStringEncodings.isoLatinHebrew.rawValue))
        )

        if let utf8 = String(data: data, encoding: .utf8) {
            let trimmed = utf8.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.lowercased().contains("windows-1255") || trimmed.lowercased().contains("iso-8859-8") {
                let fixed = trimmed
                    .replacingOccurrences(of: "windows-1255", with: "UTF-8", options: .caseInsensitive)
                    .replacingOccurrences(of: "iso-8859-8", with: "UTF-8", options: .caseInsensitive)
                return Data(fixed.utf8)
            }
            return Data(trimmed.utf8)
        }

        if let decoded = String(data: data, encoding: hebrewWin) ?? String(data: data, encoding: hebrewISO) {
            let fixed = decoded
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .replacingOccurrences(of: "windows-1255", with: "UTF-8", options: .caseInsensitive)
                .replacingOccurrences(of: "iso-8859-8", with: "UTF-8", options: .caseInsensitive)
            return Data(fixed.utf8)
        }

        return data
    }

    private func discoverFeedURLs(fromHTMLAt url: URL) async throws -> [URL] {
        var request = URLRequest(url: url)
        request.setValue("Mozilla/5.0 (Macintosh; Intel Mac OS X 14_0)", forHTTPHeaderField: "User-Agent")
        let (data, _) = try await session.data(for: request)
        let hebrewEncoding = String.Encoding(
            rawValue: CFStringConvertEncodingToNSStringEncoding(CFStringEncoding(CFStringEncodings.windowsHebrew.rawValue))
        )
        guard let html = String(data: data, encoding: .utf8) ?? String(data: data, encoding: hebrewEncoding) else {
            return []
        }

        let doc = try SwiftSoup.parse(html, url.absoluteString)
        let links = try doc.select("link[rel~=alternate][type*=rss], link[rel~=alternate][type*=atom], link[rel~=alternate][type*=xml], link[rel~=alternate][type*=json]")

        return links.array().compactMap { el -> URL? in
            let href = (try? el.attr("abs:href")) ?? ""
            return URL(string: href)
        }
    }

    private func mapFeed(_ feed: FeedKit.Feed, feedURL: String) -> ParsedFeedDTO {
        switch feed {
        case .rss(let rss):
            let items = (rss.items ?? []).compactMap { item -> ParsedArticleDTO? in
                guard let title = item.title?.trimmingCharacters(in: .whitespacesAndNewlines), !title.isEmpty else {
                    return nil
                }
                let link = item.link ?? feedURL
                let guid = item.guid?.value ?? link
                let rawHTML = item.content?.contentEncoded ?? item.description ?? ""
                let plain = stripHTML(rawHTML)
                let summary = String(plain.prefix(240))
                let image = item.media?.mediaThumbnails?.first?.attributes?.url
                    ?? item.enclosure?.attributes?.url
                    ?? extractFirstImageURL(from: rawHTML)
                let catTags = item.categories?.compactMap(\.value) ?? []

                return ParsedArticleDTO(
                    guid: guid,
                    title: title,
                    url: link,
                    author: item.author ?? item.dublinCore?.dcCreator,
                    summary: summary,
                    rawHTML: rawHTML,
                    leadImageURL: image,
                    publishedAt: item.pubDate ?? .now,
                    isRTL: LanguageDirectionDetector.detectDirection(for: "\(title) \(summary)") == .rtl,
                    estimatedReadingMinutes: estimateReadingTime(plain),
                    category: ArticleCategoryClassifier.classify(title: title, summary: summary, url: link, feedCategories: catTags)
                )
            }
            return ParsedFeedDTO(
                title: rss.title ?? "Untitled Feed",
                feedURL: feedURL,
                siteURL: rss.link,
                description: rss.description,
                articles: items
            )

        case .atom(let atom):
            let items = (atom.entries ?? []).compactMap { entry -> ParsedArticleDTO? in
                guard let title = entry.title?.trimmingCharacters(in: .whitespacesAndNewlines), !title.isEmpty else {
                    return nil
                }
                let link = entry.links?.first(where: { $0.attributes?.rel != "self" })?.attributes?.href
                    ?? entry.links?.first?.attributes?.href
                    ?? feedURL
                let guid = entry.id ?? link
                let rawHTML = entry.content?.value ?? entry.summary?.value ?? ""
                let plain = stripHTML(rawHTML)
                let summary = String(plain.prefix(240))

                let catTags = entry.categories?.compactMap { $0.attributes?.label ?? $0.attributes?.term } ?? []
                return ParsedArticleDTO(
                    guid: guid,
                    title: title,
                    url: link,
                    author: entry.authors?.first?.name,
                    summary: summary,
                    rawHTML: rawHTML,
                    leadImageURL: extractFirstImageURL(from: rawHTML),
                    publishedAt: entry.published ?? entry.updated ?? .now,
                    isRTL: LanguageDirectionDetector.detectDirection(for: "\(title) \(summary)") == .rtl,
                    estimatedReadingMinutes: estimateReadingTime(plain),
                    category: ArticleCategoryClassifier.classify(title: title, summary: summary, url: link, feedCategories: catTags)
                )
            }
            return ParsedFeedDTO(
                title: atom.title ?? "Untitled Feed",
                feedURL: feedURL,
                siteURL: atom.links?.first?.attributes?.href,
                description: atom.subtitle?.value,
                articles: items
            )

        case .json(let json):
            let items = (json.items ?? []).compactMap { item -> ParsedArticleDTO? in
                guard let title = item.title?.trimmingCharacters(in: .whitespacesAndNewlines), !title.isEmpty else {
                    return nil
                }
                let link = item.url ?? feedURL
                let guid = item.id ?? link
                let rawHTML = item.contentHtml ?? item.contentText ?? item.summary ?? ""
                let plain = stripHTML(rawHTML)
                let summary = String(plain.prefix(240))

                let catTags = item.tags ?? []
                return ParsedArticleDTO(
                    guid: guid,
                    title: title,
                    url: link,
                    author: item.author?.name,
                    summary: summary,
                    rawHTML: rawHTML,
                    leadImageURL: item.image ?? extractFirstImageURL(from: rawHTML),
                    publishedAt: item.datePublished ?? .now,
                    isRTL: LanguageDirectionDetector.detectDirection(for: "\(title) \(summary)") == .rtl,
                    estimatedReadingMinutes: estimateReadingTime(plain),
                    category: ArticleCategoryClassifier.classify(title: title, summary: summary, url: link, feedCategories: catTags)
                )
            }
            return ParsedFeedDTO(
                title: json.title ?? "Untitled Feed",
                feedURL: feedURL,
                siteURL: json.homePageURL,
                description: json.description,
                articles: items
            )
        }
    }

    private func normalizeURLString(_ input: String) -> String {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.hasPrefix("http://") || trimmed.hasPrefix("https://") {
            return trimmed
        }
        return "https://\(trimmed)"
    }

    private func stripHTML(_ html: String) -> String {
        (try? SwiftSoup.parse(html).text()) ?? html
    }

    private func extractFirstImageURL(from html: String) -> String? {
        guard let doc = try? SwiftSoup.parse(html),
              let src = try? doc.select("img").first()?.attr("src"),
              !src.isEmpty else { return nil }
        return src
    }

    private func estimateReadingTime(_ text: String) -> Int {
        let words = text.split(whereSeparator: { $0.isWhitespace }).count
        return max(1, Int(ceil(Double(words) / 220.0)))
    }
}
