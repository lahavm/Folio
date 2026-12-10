import Foundation
import SwiftUI

enum SidebarSelection: Hashable {
    case allArticles
    case unread
    case starred
    case readLater
    case trash
    case category(ArticleCategory)
    case folder(UUID)
    case feed(UUID)
}

enum ArticleSortOrder: String, CaseIterable, Identifiable {
    case newest
    case oldest
    case unreadFirst
    case bySource

    var id: String { rawValue }
    var displayName: String {
        switch self {
        case .newest: return "Newest First"
        case .oldest: return "Oldest First"
        case .unreadFirst: return "Unread First"
        case .bySource: return "By Publication"
        }
    }
}

@MainActor
final class ReaderViewModel: ObservableObject {
    @Published var folders: [Folder] = []
    @Published var feeds: [Feed] = []
    @Published var articles: [Article] = []
    @Published var rules: [FilterRule] = []

    @Published var sidebarSelection: SidebarSelection? = .allArticles {
        didSet {
            if oldValue == .readLater && sidebarSelection != .readLater {
                flushPendingReadLaterRemoval()
            }
        }
    }
    @Published var selectedArticleID: UUID?
    @Published var searchQuery: String = ""
    @Published var showUnreadOnly: Bool = false
    @Published var sortOrder: ArticleSortOrder {
        didSet { UserDefaults.standard.set(sortOrder.rawValue, forKey: "FolioSortOrder") }
    }
    @Published var isFocusMode: Bool = false
    @Published var columnVisibility: NavigationSplitViewVisibility = .all
    @Published var showingOnboarding: Bool = false

    @Published var selectedTheme: EditorialTheme {
        didSet { UserDefaults.standard.set(selectedTheme.rawValue, forKey: "FolioTheme") }
    }
    @Published var englishFontFamily: String {
        didSet { UserDefaults.standard.set(englishFontFamily, forKey: "FolioEnglishFont") }
    }
    @Published var hebrewFontFamily: String {
        didSet { UserDefaults.standard.set(hebrewFontFamily, forKey: "FolioHebrewFont") }
    }
    @Published var fontSize: Double {
        didSet { UserDefaults.standard.set(fontSize, forKey: "FolioFontSize") }
    }
    @Published var lineSpacing: Double {
        didSet { UserDefaults.standard.set(lineSpacing, forKey: "FolioLineSpacing") }
    }
    @Published var columnWidth: Double {
        didSet { UserDefaults.standard.set(columnWidth, forKey: "FolioColumnWidth") }
    }
    @Published var paperGrain: Double {
        didSet { UserDefaults.standard.set(paperGrain, forKey: "FolioPaperGrain") }
    }
    @Published var showLeadImages: Bool {
        didSet { UserDefaults.standard.set(showLeadImages, forKey: "FolioShowLeadImages") }
    }
    @Published var textOnlyMode: Bool {
        didSet { UserDefaults.standard.set(textOnlyMode, forKey: "FolioTextOnlyMode") }
    }
    @Published var showReadingTime: Bool {
        didSet { UserDefaults.standard.set(showReadingTime, forKey: "FolioShowReadingTime") }
    }
    @Published var exportFormat: ExportFormat {
        didSet { UserDefaults.standard.set(exportFormat.rawValue, forKey: "FolioExportFormat") }
    }
    @Published var disabledCategories: Set<ArticleCategory> {
        didSet {
            let raw = disabledCategories.map(\.rawValue)
            UserDefaults.standard.set(raw, forKey: "FolioDisabledCategories")
        }
    }

    @Published var isRefreshing: Bool = false
    @Published var isFetchingFullText: Bool = false
    @Published var isSummarizing: Bool = false
    @Published var isMarkerMode: Bool = false
    @Published var aiSummaries: [UUID: ArticleAISummary] = [:]
    @Published var visibleSummaryArticleIDs: Set<UUID> = []
    @Published var extractedBlocks: [DirectionalBlock] = []
    @Published var statusMessage: String?
    @Published var errorMessage: String?
    @Published var scrollRequestTrigger: Int = 0

    let feedService = FeedService()
    let fullTextExtractor = FullTextExtractor()
    let exporterService = LocalExporterService()
    private var trashedGUIDs: Set<String> = []
    private var pendingReadLaterClearID: UUID?
    private var readLaterClearTask: Task<Void, Never>?
    private let store = LocalStore()
    private let onboardingKey = "FolioHasCompletedOnboarding"

    var selectedArticle: Article? {
        guard let id = selectedArticleID else { return nil }
        return articles.first(where: { $0.id == id })
    }

    init() {
        let defaults = UserDefaults.standard
        self.selectedTheme = EditorialTheme(rawValue: defaults.string(forKey: "FolioTheme") ?? "") ?? .newsprint
        self.sortOrder = ArticleSortOrder(rawValue: defaults.string(forKey: "FolioSortOrder") ?? "") ?? .newest
        self.englishFontFamily = defaults.string(forKey: "FolioEnglishFont") ?? EditorialFont.systemSerifOption
        self.hebrewFontFamily = defaults.string(forKey: "FolioHebrewFont") ?? EditorialFont.systemSerifOption
        let savedFontSize = defaults.double(forKey: "FolioFontSize")
        self.fontSize = savedFontSize > 0 ? savedFontSize : 18
        let savedLineSpacing = defaults.double(forKey: "FolioLineSpacing")
        self.lineSpacing = savedLineSpacing > 0 ? savedLineSpacing : 7
        let savedColWidth = defaults.double(forKey: "FolioColumnWidth")
        self.columnWidth = savedColWidth > 0 ? savedColWidth : 680
        self.paperGrain = defaults.object(forKey: "FolioPaperGrain") != nil ? defaults.double(forKey: "FolioPaperGrain") : 25
        self.showLeadImages = defaults.object(forKey: "FolioShowLeadImages") != nil ? defaults.bool(forKey: "FolioShowLeadImages") : true
        self.textOnlyMode = defaults.bool(forKey: "FolioTextOnlyMode")
        self.showReadingTime = defaults.object(forKey: "FolioShowReadingTime") != nil ? defaults.bool(forKey: "FolioShowReadingTime") : true
        self.exportFormat = ExportFormat(rawValue: defaults.string(forKey: "FolioExportFormat") ?? "") ?? .markdown
        let savedDisabled = defaults.stringArray(forKey: "FolioDisabledCategories") ?? []
        self.disabledCategories = Set(savedDisabled.compactMap(ArticleCategory.init(rawValue:)))

        let snapshot = store.load()
        self.folders = snapshot.folders
        self.feeds = snapshot.feeds
        self.articles = snapshot.articles.sorted { $0.publishedAt > $1.publishedAt }
        self.rules = snapshot.rules
        self.trashedGUIDs = Set(snapshot.trashedGUIDs)

        purgeExpiredTrash()

        if !defaults.bool(forKey: onboardingKey) {
            self.showingOnboarding = true
        }

        if self.feeds.isEmpty {
            seedSampleEdition()
        } else {
            cleanupDuplicateSampleFeeds()
            if let first = self.visibleArticles.first ?? self.activeArticles.first {
                selectArticle(first)
            }
        }
    }

    func completeOnboarding() {
        UserDefaults.standard.set(true, forKey: onboardingKey)
        showingOnboarding = false
    }

    func subscribeToPublications(_ publications: [PopularPublication]) async {
        var failedNames: [String] = []
        for pub in publications {
            let folder = folders.first(where: { $0.name == pub.folderName }) ?? createFolder(name: pub.folderName)
            do {
                try await addFeed(urlString: pub.feedURL, folder: folder)
            } catch {
                failedNames.append(pub.name)
            }
        }
        cleanupDuplicateSampleFeeds()
        if let first = visibleArticles.first ?? articles.first {
            selectArticle(first)
        }
        if failedNames.isEmpty {
            statusMessage = "Subscribed to \(publications.count) publications"
        } else {
            errorMessage = "Could not load: \(failedNames.joined(separator: ", ")). You can retry or add their direct RSS URL."
        }
    }

    private func cleanupDuplicateSampleFeeds() {
        var changed = false
        let hasRealFeeds = feeds.contains { !$0.feedURL.hasPrefix("local://") }
        if hasRealFeeds {
            let sampleGeektimeIDs = feeds.filter { $0.feedURL == "local://hebrew-edition" }.map(\.id)
            if !sampleGeektimeIDs.isEmpty && feeds.contains(where: { $0.feedURL.contains("geektime.co.il") }) {
                feeds.removeAll { sampleGeektimeIDs.contains($0.id) }
                articles.removeAll { $0.feedID.map { sampleGeektimeIDs.contains($0) } ?? false }
                changed = true
            }
        }
        let legacySampleFolderNames: Set<String> = ["Technology & Design", "עיתונות וטכנולוגיה"]
        let emptyLegacyFolderIDs = folders.filter { folder in
            legacySampleFolderNames.contains(folder.name) && !feeds.contains(where: { $0.folderID == folder.id })
        }.map(\.id)
        if !emptyLegacyFolderIDs.isEmpty {
            folders.removeAll { emptyLegacyFolderIDs.contains($0.id) }
            changed = true
        }
        if changed {
            persist()
        }
    }

    private func persist() {
        store.save(LibrarySnapshot(
            folders: folders,
            feeds: feeds,
            articles: articles,
            rules: rules,
            trashedGUIDs: Array(trashedGUIDs)
        ))
    }

    func subscribedFeed(for pub: PopularPublication) -> Feed? {
        feeds.first { feed in
            feed.feedURL == pub.feedURL ||
            (URL(string: feed.feedURL)?.host != nil && URL(string: feed.feedURL)?.host == URL(string: pub.feedURL)?.host && feed.title.localizedCaseInsensitiveContains(pub.name.components(separatedBy: " · ").first ?? pub.name))
        }
    }

    func unsubscribe(from pub: PopularPublication) {
        guard let feed = subscribedFeed(for: pub) else { return }
        deleteFeed(feed)
        statusMessage = "Unsubscribed from \(pub.name)"
    }

    func toggleTextOnlyMode() {
        textOnlyMode.toggle()
        statusMessage = textOnlyMode ? "Read-only mode: pictures hidden" : "Pictures visible"
    }

    func trashSelectedArticle() {
        guard let article = selectedArticle else { return }
        trashArticle(article)
    }

    var activeArticles: [Article] {
        articles.filter { $0.trashedAt == nil && !disabledCategories.contains($0.category) }
    }

    var trashedArticles: [Article] {
        articles
            .filter { $0.trashedAt != nil }
            .sorted { ($0.trashedAt ?? $0.publishedAt) > ($1.trashedAt ?? $1.publishedAt) }
    }

    func setCategory(_ category: ArticleCategory, enabled: Bool) {
        if enabled {
            disabledCategories.remove(category)
        } else {
            disabledCategories.insert(category)
        }
        if let current = selectedArticle, disabledCategories.contains(current.category) {
            selectedArticleID = visibleArticles.first?.id
            if let next = selectedArticle { rebuildReaderBlocks(for: next) } else { extractedBlocks = [] }
        }
    }

    func purgeExpiredTrash() {
        let cutoff = Date().addingTimeInterval(-7 * 24 * 60 * 60)
        let expired = articles.filter { ($0.trashedAt ?? .distantFuture) <= cutoff }
        guard !expired.isEmpty else { return }
        for item in expired {
            trashedGUIDs.insert(item.guid)
        }
        let expiredIDs = Set(expired.map(\.id))
        articles.removeAll { expiredIDs.contains($0.id) }
        persist()
    }

    func trashArticle(_ article: Article) {
        if article.trashedAt != nil {
            permanentlyDeleteArticle(article)
            return
        }
        let currentVisible = visibleArticles
        let nextCandidate: Article? = {
            guard let idx = currentVisible.firstIndex(where: { $0.id == article.id }) else { return nil }
            if idx + 1 < currentVisible.count { return currentVisible[idx + 1] }
            if idx - 1 >= 0 { return currentVisible[idx - 1] }
            return nil
        }()

        if let idx = articles.firstIndex(where: { $0.id == article.id }) {
            articles[idx].trashedAt = Date()
        }
        if selectedArticleID == article.id {
            if let next = nextCandidate {
                selectArticle(next)
            } else {
                selectedArticleID = nil
                extractedBlocks = []
            }
        }
        persist()
        statusMessage = "Moved to Trash (auto-deletes in 7 days)"
    }

    func restoreArticle(_ article: Article) {
        guard let idx = articles.firstIndex(where: { $0.id == article.id }) else { return }
        articles[idx].trashedAt = nil
        persist()
        statusMessage = "Restored from Trash"
    }

    func permanentlyDeleteArticle(_ article: Article) {
        trashedGUIDs.insert(article.guid)
        articles.removeAll { $0.id == article.id }
        if selectedArticleID == article.id {
            selectedArticleID = visibleArticles.first?.id
            if let next = selectedArticle { rebuildReaderBlocks(for: next) } else { extractedBlocks = [] }
        }
        persist()
        statusMessage = "Deleted permanently"
    }

    func emptyTrash() {
        let trashed = articles.filter { $0.trashedAt != nil }
        for item in trashed { trashedGUIDs.insert(item.guid) }
        articles.removeAll { $0.trashedAt != nil }
        if sidebarSelection == .trash {
            selectedArticleID = nil
            extractedBlocks = []
        }
        persist()
        statusMessage = "Trash emptied"
    }

    private func seedSampleEdition() {
        let techFolder = Folder(name: "Tech & Business", sortOrder: 0)
        let israelFolder = Folder(name: "Israel News", sortOrder: 1)
        folders = [techFolder, israelFolder]

        let englishFeed = Feed(
            title: "The Editorial Dispatch",
            feedURL: "local://dispatch",
            siteURL: nil,
            feedDescription: "Long-form essays on software craftsmanship and typography.",
            lastFetched: .now,
            folderID: techFolder.id
        )
        let hebrewFeed = Feed(
            title: "גיקטיים · Geektime",
            feedURL: "local://hebrew-edition",
            siteURL: nil,
            feedDescription: "חדשות הייטק, סטארטאפים וטכנולוגיה בישראל",
            lastFetched: .now,
            folderID: israelFolder.id
        )
        feeds = [englishFeed, hebrewFeed]

        let sampleEnglish = Article(
            guid: "sample-en-1",
            title: "The Quiet Return of Editorial Typography in Native Software",
            url: "local://dispatch/editorial-typography",
            author: "Clara Vance",
            summary: "Why classic print proportions—generous margins, crisp hairlines, and serif body copy—make reading on desktop displays calmer and faster.",
            rawHTML: "<article><p>For over a decade, software interfaces chased uniformity: rounded cards, sans-serif everything, and endless infinite feeds competing for attention.</p><p>Yet the enduring lesson of print publications like The Economist and The New York Times is that hierarchy and restraint create effortless comprehension. A 680-point column width, a 1px hairline rule, and warm newsprint contrast reduce eye fatigue during deep reading.</p><blockquote>Good typography is invisible until it is absent; great editorial layout invites you to stay.</blockquote><h2>Bilingual Harmony</h2><p>When a reader moves seamlessly between English and Hebrew stories—even within the same article—each paragraph deserves its own natural directionality and serif voice.</p></article>",
            publishedAt: .now.addingTimeInterval(-3600),
            isRead: false,
            isStarred: true,
            isRTL: false,
            estimatedReadingMinutes: 3,
            feedID: englishFeed.id
        )

        let sampleHebrew = Article(
            guid: "sample-he-1",
            title: "כך בונים קורא חדשות דו-לשוני מהיר עם SwiftUI",
            url: "local://hebrew-edition/bilingual-reader",
            author: "מערכת פוליו",
            summary: "השילוב בין זיהוי אוטומטי של כיוון טקסט ברמת הפסקה לבין עיצוב עיתונאי קלאסי מאפשר קריאה רציפה בעברית ובאנגלית.",
            rawHTML: "<article><p>קריאת עדכוני טכנולוגיה וחדשות בישראל מחייבת מעבר טבעי בין כתבות בעברית מימין לשמאל לבין מאמרים באנגלית משמאל לימין.</p><p>באמצעות זיהוי תווים חכם ושימוש ב-NaturalLanguage של אפל, כל פסקה מקבלת יישור וכיוון קריאה מדויקים ללא תלות בשפת המערכת של ה-Mac.</p><p>שילוב מילים באנגלית כמו SwiftUI ו-AppKit בתוך פסקה בעברית נשמר מיושר לימין בצורה טבעית ומדויקת.</p><blockquote>טיפוגרפיה נקייה היא המפתח לקריאה ממושכת ללא הסחות דעת.</blockquote></article>",
            publishedAt: .now.addingTimeInterval(-7200),
            isRead: false,
            isStarred: false,
            isRTL: true,
            estimatedReadingMinutes: 2,
            feedID: hebrewFeed.id
        )

        articles = [sampleEnglish, sampleHebrew]
        rules = [FilterRule(keyword: "Typography", ruleType: .highlight)]
        persist()
        selectArticle(sampleEnglish)
    }

    func feed(for article: Article) -> Feed? {
        feeds.first(where: { $0.id == article.feedID })
    }

    func feedTitle(for article: Article) -> String {
        feed(for: article)?.title ?? "Editorial"
    }

    func unreadCount(for feed: Feed) -> Int {
        activeArticles.reduce(0) { $0 + ($1.feedID == feed.id && !$1.isRead ? 1 : 0) }
    }

    func unreadCount(for folder: Folder) -> Int {
        let feedIDs = Set(feeds.filter { $0.folderID == folder.id }.map(\.id))
        return activeArticles.reduce(0) { $0 + (($1.feedID.map { feedIDs.contains($0) } ?? false) && !$1.isRead ? 1 : 0) }
    }

    func unreadCount(for category: ArticleCategory) -> Int {
        activeArticles.reduce(0) { $0 + ($1.category == category && !$1.isRead ? 1 : 0) }
    }

    func totalCount(for category: ArticleCategory) -> Int {
        activeArticles.reduce(0) { $0 + ($1.category == category ? 1 : 0) }
    }

    var sortedFolders: [Folder] {
        folders.sorted { lhs, rhs in
            let lhsHasFeeds = feeds.contains { $0.folderID == lhs.id }
            let rhsHasFeeds = feeds.contains { $0.folderID == rhs.id }
            if lhsHasFeeds != rhsHasFeeds { return lhsHasFeeds }

            let lhsUnread = unreadCount(for: lhs)
            let rhsUnread = unreadCount(for: rhs)
            if (lhsUnread > 0) != (rhsUnread > 0) { return lhsUnread > 0 }

            if lhs.sortOrder != rhs.sortOrder { return lhs.sortOrder < rhs.sortOrder }
            return lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending
        }
    }

    func sortedFeeds(in folder: Folder?) -> [Feed] {
        feeds
            .filter { $0.folderID == folder?.id }
            .sorted { lhs, rhs in
                let lhsUnread = unreadCount(for: lhs)
                let rhsUnread = unreadCount(for: rhs)
                if lhsUnread != rhsUnread { return lhsUnread > rhsUnread }
                return lhs.title.localizedCaseInsensitiveCompare(rhs.title) == .orderedAscending
            }
    }

    func toggleFocusMode() {
        withAnimation(.easeInOut(duration: 0.2)) {
            isFocusMode.toggle()
            columnVisibility = isFocusMode ? .detailOnly : .all
        }
    }

    var visibleArticles: [Article] {
        let activeMuteKeywords = rules
            .filter { $0.isEnabled && $0.ruleType == .mute }
            .map { $0.keyword.lowercased() }

        let filtered = articles.filter { article in
            if sidebarSelection == .trash {
                return article.trashedAt != nil
            }

            guard article.trashedAt == nil else { return false }
            guard !disabledCategories.contains(article.category) else { return false }

            switch sidebarSelection {
            case .allArticles, .none:
                break
            case .unread:
                if article.isRead { return false }
            case .starred:
                if !article.isStarred { return false }
            case .readLater:
                if !article.isReadLater { return false }
            case .trash:
                return false
            case .category(let cat):
                if article.category != cat { return false }
            case .folder(let folderID):
                let feedIDs = Set(feeds.filter { $0.folderID == folderID }.map(\.id))
                guard let fid = article.feedID, feedIDs.contains(fid) else { return false }
            case .feed(let feedID):
                if article.feedID != feedID { return false }
            }

            if showUnreadOnly && article.isRead {
                return false
            }

            let haystack = "\(article.title) \(article.summary)".lowercased()
            if activeMuteKeywords.contains(where: { haystack.contains($0) }) {
                return false
            }

            let query = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            if !query.isEmpty {
                let fullHaystack = "\(haystack) \(article.fullTextPlain ?? "")".lowercased()
                if !fullHaystack.contains(query) { return false }
            }

            return true
        }

        switch sortOrder {
        case .newest:
            return filtered.sorted { $0.publishedAt > $1.publishedAt }
        case .oldest:
            return filtered.sorted { $0.publishedAt < $1.publishedAt }
        case .unreadFirst:
            return filtered.sorted {
                if $0.isRead != $1.isRead { return !$0.isRead }
                return $0.publishedAt > $1.publishedAt
            }
        case .bySource:
            return filtered.sorted {
                let s0 = feedTitle(for: $0)
                let s1 = feedTitle(for: $1)
                if s0 != s1 { return s0.localizedCaseInsensitiveCompare(s1) == .orderedAscending }
                return $0.publishedAt > $1.publishedAt
            }
        }
    }

    func isHighlighted(_ article: Article) -> Bool {
        let activeHighlights = rules
            .filter { $0.isEnabled && $0.ruleType == .highlight }
            .map { $0.keyword.lowercased() }
        let haystack = "\(article.title) \(article.summary)".lowercased()
        return activeHighlights.contains(where: { haystack.contains($0) })
    }

    @discardableResult
    func createFolder(name: String) -> Folder {
        let folder = Folder(name: name, sortOrder: folders.count)
        folders.append(folder)
        persist()
        return folder
    }

    func renameFolder(_ folder: Folder, to newName: String) {
        let trimmed = newName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let idx = folders.firstIndex(where: { $0.id == folder.id }) else { return }
        folders[idx].name = trimmed
        persist()
    }

    func deleteFolder(_ folder: Folder) {
        for idx in feeds.indices where feeds[idx].folderID == folder.id {
            feeds[idx].folderID = nil
        }
        folders.removeAll { $0.id == folder.id }
        if sidebarSelection == .folder(folder.id) {
            sidebarSelection = .allArticles
        }
        persist()
    }

    func moveFeed(_ feed: Feed, to folder: Folder?) {
        guard let idx = feeds.firstIndex(where: { $0.id == feed.id }) else { return }
        feeds[idx].folderID = folder?.id
        persist()
    }

    func markAllRead(in folder: Folder) {
        let feedIDs = Set(feeds.filter { $0.folderID == folder.id }.map(\.id))
        for idx in articles.indices where articles[idx].feedID.map({ feedIDs.contains($0) }) ?? false {
            articles[idx].isRead = true
        }
        persist()
    }

    func markAllRead(in feed: Feed) {
        for idx in articles.indices where articles[idx].feedID == feed.id {
            articles[idx].isRead = true
        }
        persist()
    }

    func addFeed(urlString: String, folder: Folder?) async throws {
        let parsed = try await feedService.discoverAndFetchFeed(from: urlString)
        if let existing = feeds.first(where: { $0.feedURL == parsed.feedURL }) {
            if let folder, existing.folderID != folder.id {
                moveFeed(existing, to: folder)
            }
            insertNewArticles(parsed.articles, into: existing)
            persist()
            return
        }

        let feed = Feed(
            title: parsed.title,
            feedURL: parsed.feedURL,
            siteURL: parsed.siteURL,
            feedDescription: parsed.description,
            lastFetched: .now,
            folderID: folder?.id
        )
        feeds.append(feed)
        insertNewArticles(parsed.articles, into: feed)
        persist()
    }

    func deleteFeed(_ feed: Feed) {
        feeds.removeAll { $0.id == feed.id }
        articles.removeAll { $0.feedID == feed.id }
        if selectedArticle?.feedID == feed.id {
            selectedArticleID = articles.first?.id
        }
        persist()
    }

    func refreshAllFeeds() async {
        guard !isRefreshing else { return }
        isRefreshing = true
        defer { isRefreshing = false }

        purgeExpiredTrash()

        for idx in feeds.indices {
            let feed = feeds[idx]
            guard !feed.feedURL.hasPrefix("local://"), let url = URL(string: feed.feedURL) else { continue }
            if let parsed = try? await feedService.fetchAndParseFeed(at: url) {
                feeds[idx].lastFetched = .now
                insertNewArticles(parsed.articles, into: feeds[idx])
            }
        }
        persist()
        statusMessage = "Feeds updated"
    }

    func refreshFeed(_ feed: Feed) async {
        guard !feed.feedURL.hasPrefix("local://"), let url = URL(string: feed.feedURL) else { return }
        if let parsed = try? await feedService.fetchAndParseFeed(at: url) {
            if let idx = feeds.firstIndex(where: { $0.id == feed.id }) {
                feeds[idx].lastFetched = .now
                insertNewArticles(parsed.articles, into: feeds[idx])
                persist()
                statusMessage = "\(feed.title) updated"
            }
        }
    }

    private func flushPendingReadLaterRemoval(excluding currentID: UUID? = nil) {
        readLaterClearTask?.cancel()
        readLaterClearTask = nil
        guard let pendingID = pendingReadLaterClearID, pendingID != currentID else { return }
        if let idx = articles.firstIndex(where: { $0.id == pendingID }), articles[idx].isReadLater {
            articles[idx].isReadLater = false
            persist()
        }
        pendingReadLaterClearID = nil
    }

    func selectArticle(_ article: Article) {
        if sidebarSelection == .readLater {
            flushPendingReadLaterRemoval(excluding: article.id)
            pendingReadLaterClearID = article.id
            let targetID = article.id
            readLaterClearTask = Task { [weak self] in
                try? await Task.sleep(for: .seconds(1.5))
                guard !Task.isCancelled, let self else { return }
                if let idx = self.articles.firstIndex(where: { $0.id == targetID }), self.articles[idx].isReadLater {
                    self.articles[idx].isReadLater = false
                    if self.pendingReadLaterClearID == targetID {
                        self.pendingReadLaterClearID = nil
                    }
                    self.persist()
                }
            }
        }
        selectedArticleID = article.id
        if let idx = articles.firstIndex(where: { $0.id == article.id }), !articles[idx].isRead {
            articles[idx].isRead = true
            persist()
        }
        rebuildReaderBlocks(for: article)

        if !article.isFullTextFetched, !article.url.hasPrefix("local://") {
            Task { await fetchFullTextForSelected(isAutomatic: true) }
        }
    }

    func rebuildReaderBlocks(for article: Article) {
        let useFullText = article.isFullTextFetched
            && !FullTextExtractor.isBlockedOrChallengePage(article.fullTextPlain ?? "")
        let htmlToParse = useFullText ? (article.fullTextHTML ?? article.rawHTML) : article.rawHTML
        if let extracted = try? fullTextExtractor.parseHTML(
            htmlToParse,
            baseURL: URL(string: article.url),
            isFullPage: useFullText
        ), !extracted.blocks.isEmpty {
            extractedBlocks = extracted.blocks
        } else {
            extractedBlocks = LanguageDirectionDetector.splitIntoDirectionalParagraphs(article.summary)
        }
    }

    func fetchFullTextForSelected(isAutomatic: Bool = false) async {
        guard let article = selectedArticle else { return }
        guard !article.url.hasPrefix("local://") else {
            if !isAutomatic { statusMessage = "Sample article already loaded" }
            return
        }
        isFetchingFullText = true
        defer { isFetchingFullText = false }

        do {
            let extracted = try await fullTextExtractor.extract(from: article.url)
            guard !FullTextExtractor.isBlockedOrChallengePage(extracted.plainText),
                  extracted.plainText.count >= max(100, article.summary.count / 2) else {
                if !isAutomatic {
                    statusMessage = "Showing RSS edition (full page requires browser)"
                }
                return
            }
            if let idx = articles.firstIndex(where: { $0.id == article.id }) {
                articles[idx].fullTextHTML = extracted.cleanHTML
                articles[idx].fullTextPlain = extracted.plainText
                articles[idx].estimatedReadingMinutes = extracted.estimatedReadingMinutes
                if let fullLead = extracted.leadImageURL {
                    articles[idx].leadImageURL = fullLead
                }
                articles[idx].isFullTextFetched = true
                persist()
            }
            if selectedArticleID == article.id {
                extractedBlocks = extracted.blocks
            }
            if !isAutomatic {
                statusMessage = "Full article loaded"
            }
        } catch {
            if !isAutomatic {
                errorMessage = "Could not extract full text: \(error.localizedDescription)"
            }
        }
    }

    var selectedAISummary: ArticleAISummary? {
        guard let id = selectedArticleID, visibleSummaryArticleIDs.contains(id) else { return nil }
        return aiSummaries[id]
    }

    var isShowingAISummaryForSelected: Bool {
        guard let id = selectedArticleID else { return false }
        return visibleSummaryArticleIDs.contains(id)
    }

    func toggleAISummaryForSelected() {
        guard let article = selectedArticle else { return }
        if visibleSummaryArticleIDs.contains(article.id) {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                visibleSummaryArticleIDs.remove(article.id)
            }
            return
        }

        withAnimation(.spring(response: 0.42, dampingFraction: 0.82)) {
            visibleSummaryArticleIDs.insert(article.id)
        }

        if aiSummaries[article.id] != nil {
            return
        }

        isSummarizing = true
        let targetID = article.id
        let title = article.title
        let fallback = article.summary
        let isRTL = article.isRTL
        let bodyText = article.fullTextPlain
            ?? extractedBlocks.map(\.text).joined(separator: "\n")

        Task {
            try? await Task.sleep(for: .milliseconds(380))
            let result = ArticleSummarizer.summarize(
                title: title,
                text: bodyText,
                summaryFallback: fallback,
                isRTL: isRTL
            )
            withAnimation(.spring(response: 0.42, dampingFraction: 0.82)) {
                aiSummaries[targetID] = result
                isSummarizing = false
            }
        }
    }

    func toggleStarSelected() {
        guard let id = selectedArticleID, let idx = articles.firstIndex(where: { $0.id == id }) else { return }
        articles[idx].isStarred.toggle()
        persist()
    }

    func toggleReadLaterSelected() {
        guard let id = selectedArticleID, let idx = articles.firstIndex(where: { $0.id == id }) else { return }
        toggleReadLater(articles[idx])
    }

    func toggleReadLater(_ article: Article) {
        guard let idx = articles.firstIndex(where: { $0.id == article.id }) else { return }
        articles[idx].isReadLater.toggle()
        if pendingReadLaterClearID == article.id {
            readLaterClearTask?.cancel()
            readLaterClearTask = nil
            pendingReadLaterClearID = nil
        }
        persist()
        statusMessage = articles[idx].isReadLater ? "Saved to Read Later" : "Removed from Read Later"
    }

    func toggleReadSelected() {
        guard let id = selectedArticleID, let idx = articles.firstIndex(where: { $0.id == id }) else { return }
        articles[idx].isRead.toggle()
        persist()
    }

    func highlightSelectedTextOrToggleMarker() {
        if let captured = captureSelectedText(), !captured.isEmpty {
            toggleHighlight(for: captured)
            return
        }
        isMarkerMode.toggle()
        statusMessage = isMarkerMode ? "Marker mode on — click any paragraph to highlight" : "Marker mode off"
    }

    func toggleHighlight(for text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let id = selectedArticleID, let idx = articles.firstIndex(where: { $0.id == id }) else { return }

        if let existingIdx = articles[idx].highlights.firstIndex(where: { $0.text == trimmed }) {
            articles[idx].highlights.remove(at: existingIdx)
            statusMessage = "Highlight removed"
        } else {
            articles[idx].highlights.append(TextHighlight(text: trimmed))
            statusMessage = "Highlighted with marker"
        }
        persist()
    }

    func clearHighlightsForSelected() {
        guard let id = selectedArticleID, let idx = articles.firstIndex(where: { $0.id == id }) else { return }
        articles[idx].highlights.removeAll()
        persist()
        statusMessage = "Cleared highlights"
    }

    private func captureSelectedText() -> String? {
        let pasteboard = NSPasteboard.general
        let previousChangeCount = pasteboard.changeCount
        let previousString = pasteboard.string(forType: .string)

        NSApp.sendAction(#selector(NSText.copy(_:)), to: nil, from: nil)
        guard pasteboard.changeCount != previousChangeCount,
              let copied = pasteboard.string(forType: .string),
              !copied.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return nil
        }

        if let previousString {
            pasteboard.clearContents()
            pasteboard.setString(previousString, forType: .string)
        }
        return copied
    }

    func saveSelectedArticleToDisk() {
        guard let article = selectedArticle else { return }
        do {
            let url = try exporterService.exportArticle(
                article,
                sourceTitle: feedTitle(for: article),
                format: exportFormat,
                theme: selectedTheme
            )
            statusMessage = "Saved to \(url.lastPathComponent)"
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func navigateArticles(offset: Int) {
        let list = visibleArticles
        guard !list.isEmpty else { return }
        if let current = selectedArticle, let idx = list.firstIndex(where: { $0.id == current.id }) {
            let nextIdx = min(max(idx + offset, 0), list.count - 1)
            selectArticle(list[nextIdx])
        } else {
            selectArticle(list[0])
        }
    }

    func addRule(keyword: String, type: FilterRuleType) {
        rules.append(FilterRule(keyword: keyword, ruleType: type))
        persist()
    }

    func toggleRule(_ rule: FilterRule) {
        guard let idx = rules.firstIndex(where: { $0.id == rule.id }) else { return }
        rules[idx].isEnabled.toggle()
        persist()
    }

    func deleteRule(_ rule: FilterRule) {
        rules.removeAll { $0.id == rule.id }
        persist()
    }

    private func insertNewArticles(_ dtos: [ParsedArticleDTO], into feed: Feed) {
        let existingGUIDs = Set(articles.map(\.guid))
        var added: [Article] = []
        for dto in dtos where !existingGUIDs.contains(dto.guid) && !trashedGUIDs.contains(dto.guid) && !disabledCategories.contains(dto.category) {
            added.append(Article(
                guid: dto.guid,
                title: dto.title,
                url: dto.url,
                author: dto.author,
                summary: dto.summary,
                rawHTML: dto.rawHTML,
                leadImageURL: dto.leadImageURL,
                publishedAt: dto.publishedAt,
                isRTL: dto.isRTL,
                estimatedReadingMinutes: dto.estimatedReadingMinutes,
                feedID: feed.id,
                category: dto.category
            ))
        }
        articles.append(contentsOf: added)
        articles.sort { $0.publishedAt > $1.publishedAt }
    }
}
