import Foundation

enum ArticleCategory: String, CaseIterable, Codable, Identifiable, Hashable {
    case politics
    case defense
    case economy
    case tech
    case sports
    case culture
    case world
    case general

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .politics: return "Politics"
        case .defense: return "Defense & Security"
        case .economy: return "Economy & Business"
        case .tech: return "Tech & Science"
        case .sports: return "Sports"
        case .culture: return "Culture & Lifestyle"
        case .world: return "World"
        case .general: return "General News"
        }
    }

    var shortBadge: String {
        switch self {
        case .politics: return "POLITICS"
        case .defense: return "DEFENSE"
        case .economy: return "ECONOMY"
        case .tech: return "TECH"
        case .sports: return "SPORTS"
        case .culture: return "CULTURE"
        case .world: return "WORLD"
        case .general: return "NEWS"
        }
    }

    var icon: String {
        switch self {
        case .politics: return "building.columns"
        case .defense: return "shield"
        case .economy: return "chart.line.uptrend.xyaxis"
        case .tech: return "cpu"
        case .sports: return "sportscourt"
        case .culture: return "theatermasks"
        case .world: return "globe"
        case .general: return "newspaper"
        }
    }
}

enum ArticleCategoryClassifier {
    static func classify(
        title: String,
        summary: String,
        url: String,
        feedCategories: [String] = []
    ) -> ArticleCategory {
        let lowerURL = url.lowercased()
        let lowerTags = feedCategories.joined(separator: " ").lowercased()
        let text = "\(title) \(summary) \(lowerTags)".lowercased()

        // 1. Check URL paths and explicit RSS category tags first
        if lowerURL.contains("/sport") || lowerURL.contains("one.co.il") || lowerURL.contains("sport5")
            || lowerTags.contains("sport") || lowerTags.contains("ספורט") {
            return .sports
        }
        if lowerURL.contains("news-military") || lowerURL.contains("/defense") || lowerURL.contains("/security")
            || lowerTags.contains("צבא") || lowerTags.contains("ביטחון") || lowerTags.contains("defense") {
            return .defense
        }
        if lowerURL.contains("/politic") || lowerTags.contains("פוליטי") || lowerTags.contains("politic") {
            return .politics
        }
        if lowerURL.contains("/economy") || lowerURL.contains("/finance") || lowerURL.contains("/money")
            || lowerURL.contains("globes.co.il") || lowerTags.contains("כלכלה") || lowerTags.contains("business") || lowerTags.contains("finance") {
            return .economy
        }
        if lowerURL.contains("/tech") || lowerURL.contains("/digital") || lowerURL.contains("geektime")
            || lowerURL.contains("arstechnica") || lowerURL.contains("theverge") || lowerURL.contains("wired")
            || lowerURL.contains("techcrunch") || lowerURL.contains("technologyreview") || lowerURL.contains("ycombinator")
            || lowerTags.contains("טכנולוגיה") || lowerTags.contains("tech") || lowerTags.contains("הייטק") {
            return .tech
        }
        if lowerURL.contains("/culture") || lowerURL.contains("/entertainment") || lowerURL.contains("/celebs")
            || lowerTags.contains("תרבות") || lowerTags.contains("בידור") || lowerTags.contains("culture") {
            return .culture
        }
        if lowerURL.contains("news-world") || lowerURL.contains("/world/")
            || lowerTags.contains("בעולם") || lowerTags.contains("world") {
            return .world
        }

        // 2. Bilingual keyword scoring on title + summary
        let rules: [(ArticleCategory, [String])] = [
            (.sports, [
                "ספורט", "כדורגל", "כדורסל", "ליגת", "מכבי", "הפועל", "בית\"ר", "אליפות",
                "מונדיאל", "יורוליג", "טניס", "אולימפ", "nba", "premier league", "champions league",
                "football", "soccer", "basketball", "tennis", "olympic", "playoff", "nfl", "mlb"
            ]),
            (.defense, [
                "צה\"ל", "צבא", "ביטחון", "חמאס", "חיזבאללה", "רצועת עזה", "עזה", "לבנון",
                "איראן", "טיל", "רקט", "מילואים", "שב\"כ", "מוסד", "פיגוע", "חטופ", "אוגדה",
                "idf", "military", "defense", "ceasefire", "missile", "airstrike", "troops", "army"
            ]),
            (.politics, [
                "ממשלה", "כנסת", "נתניהו", "לפיד", "גנץ", "בנט", "קואליציה", "אופוזיציה",
                "בחירות", "בג\"ץ", "חקיקה", "ראש הממשלה", "שר ה", "מפלג",
                "election", "parliament", "congress", "senate", "minister", "white house", "president", "political"
            ]),
            (.economy, [
                "כלכלה", "בורסה", "שקל", "דולר", "אינפלציה", "ריבית", "בנק ישראל", "נדל\"ן",
                "שוק ההון", "מניות", "תקציב", "משכנת", "יוקר המחיה",
                "economy", "market", "stocks", "inflation", "interest rate", "gdp", "revenue", "wall street"
            ]),
            (.tech, [
                "הייטק", "בינה מלאכותית", "סטארטאפ", "סייבר", "אפליקציה", "תוכנה", "שבבים",
                "artificial intelligence", "software", "startup", "cyber", "iphone", "mac", "openai", "nvidia"
            ]),
            (.culture, [
                "תרבות", "קולנוע", "סדרה", "מוזיקה", "פסטיבל", "טלוויזיה", "רייטינג", "תיאטרון",
                "אירוויזיון", "אוסקר", "movie", "music", "film", "album", "tv show", "theater", "novel"
            ])
        ]

        for (category, keywords) in rules {
            if keywords.contains(where: { text.contains($0) }) {
                return category
            }
        }

        return .general
    }
}

struct TextHighlight: Identifiable, Codable, Hashable {
    var id: UUID
    var text: String
    var createdAt: Date

    init(id: UUID = UUID(), text: String, createdAt: Date = .now) {
        self.id = id
        self.text = text
        self.createdAt = createdAt
    }
}

struct Article: Identifiable, Codable, Hashable {
    var id: UUID
    var guid: String
    var title: String
    var url: String
    var author: String?
    var summary: String
    var rawHTML: String
    var fullTextHTML: String?
    var fullTextPlain: String?
    var leadImageURL: String?
    var publishedAt: Date
    var isRead: Bool
    var isStarred: Bool
    var isReadLater: Bool
    var isFullTextFetched: Bool
    var isRTL: Bool
    var estimatedReadingMinutes: Int
    var feedID: UUID?
    var highlights: [TextHighlight]
    var category: ArticleCategory
    var trashedAt: Date?

    enum CodingKeys: String, CodingKey {
        case id, guid, title, url, author, summary, rawHTML, fullTextHTML, fullTextPlain
        case leadImageURL, publishedAt, isRead, isStarred, isReadLater, isFullTextFetched, isRTL
        case estimatedReadingMinutes, feedID, highlights, category, trashedAt
    }

    init(
        id: UUID = UUID(),
        guid: String,
        title: String,
        url: String,
        author: String? = nil,
        summary: String,
        rawHTML: String,
        fullTextHTML: String? = nil,
        fullTextPlain: String? = nil,
        leadImageURL: String? = nil,
        publishedAt: Date,
        isRead: Bool = false,
        isStarred: Bool = false,
        isReadLater: Bool = false,
        isFullTextFetched: Bool = false,
        isRTL: Bool = false,
        estimatedReadingMinutes: Int = 1,
        feedID: UUID? = nil,
        highlights: [TextHighlight] = [],
        category: ArticleCategory? = nil,
        trashedAt: Date? = nil
    ) {
        self.id = id
        self.guid = guid
        self.title = title
        self.url = url
        self.author = author
        self.summary = summary
        self.rawHTML = rawHTML
        self.fullTextHTML = fullTextHTML
        self.fullTextPlain = fullTextPlain
        self.leadImageURL = leadImageURL
        self.publishedAt = publishedAt
        self.isRead = isRead
        self.isStarred = isStarred
        self.isReadLater = isReadLater
        self.isFullTextFetched = isFullTextFetched
        self.isRTL = isRTL
        self.estimatedReadingMinutes = estimatedReadingMinutes
        self.feedID = feedID
        self.highlights = highlights
        self.category = category ?? ArticleCategoryClassifier.classify(title: title, summary: summary, url: url)
        self.trashedAt = trashedAt
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        guid = try c.decode(String.self, forKey: .guid)
        title = try c.decode(String.self, forKey: .title)
        url = try c.decode(String.self, forKey: .url)
        author = try c.decodeIfPresent(String.self, forKey: .author)
        summary = try c.decode(String.self, forKey: .summary)
        rawHTML = try c.decode(String.self, forKey: .rawHTML)
        fullTextHTML = try c.decodeIfPresent(String.self, forKey: .fullTextHTML)
        fullTextPlain = try c.decodeIfPresent(String.self, forKey: .fullTextPlain)
        leadImageURL = try c.decodeIfPresent(String.self, forKey: .leadImageURL)
        publishedAt = try c.decode(Date.self, forKey: .publishedAt)
        isRead = try c.decode(Bool.self, forKey: .isRead)
        isStarred = try c.decode(Bool.self, forKey: .isStarred)
        isReadLater = try c.decodeIfPresent(Bool.self, forKey: .isReadLater) ?? false
        isFullTextFetched = try c.decode(Bool.self, forKey: .isFullTextFetched)
        isRTL = try c.decode(Bool.self, forKey: .isRTL)
        estimatedReadingMinutes = try c.decode(Int.self, forKey: .estimatedReadingMinutes)
        feedID = try c.decodeIfPresent(UUID.self, forKey: .feedID)
        highlights = try c.decodeIfPresent([TextHighlight].self, forKey: .highlights) ?? []
        trashedAt = try c.decodeIfPresent(Date.self, forKey: .trashedAt)
        if let decodedCategory = try c.decodeIfPresent(ArticleCategory.self, forKey: .category) {
            category = decodedCategory
        } else {
            category = ArticleCategoryClassifier.classify(title: title, summary: summary, url: url)
        }
    }
}
