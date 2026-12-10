import Foundation

struct Feed: Identifiable, Codable, Hashable {
    var id: UUID
    var title: String
    var feedURL: String
    var siteURL: String?
    var feedDescription: String?
    var lastFetched: Date?
    var folderID: UUID?

    var faviconURL: URL? {
        let candidate = siteURL ?? feedURL
        guard !candidate.hasPrefix("local://"),
              let url = URL(string: candidate),
              let scheme = url.scheme,
              let host = url.host,
              !host.isEmpty else {
            return nil
        }
        return URL(string: "\(scheme)://\(host)/favicon.ico")
    }

    init(
        id: UUID = UUID(),
        title: String,
        feedURL: String,
        siteURL: String? = nil,
        feedDescription: String? = nil,
        lastFetched: Date? = nil,
        folderID: UUID? = nil
    ) {
        self.id = id
        self.title = title
        self.feedURL = feedURL
        self.siteURL = siteURL
        self.feedDescription = feedDescription
        self.lastFetched = lastFetched
        self.folderID = folderID
    }
}
