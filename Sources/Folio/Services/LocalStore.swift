import Foundation

struct LibrarySnapshot: Codable {
    var folders: [Folder] = []
    var feeds: [Feed] = []
    var articles: [Article] = []
    var rules: [FilterRule] = []
    var trashedGUIDs: [String] = []

    init(
        folders: [Folder] = [],
        feeds: [Feed] = [],
        articles: [Article] = [],
        rules: [FilterRule] = [],
        trashedGUIDs: [String] = []
    ) {
        self.folders = folders
        self.feeds = feeds
        self.articles = articles
        self.rules = rules
        self.trashedGUIDs = trashedGUIDs
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        folders = try container.decodeIfPresent([Folder].self, forKey: .folders) ?? []
        feeds = try container.decodeIfPresent([Feed].self, forKey: .feeds) ?? []
        articles = try container.decodeIfPresent([Article].self, forKey: .articles) ?? []
        rules = try container.decodeIfPresent([FilterRule].self, forKey: .rules) ?? []
        trashedGUIDs = try container.decodeIfPresent([String].self, forKey: .trashedGUIDs) ?? []
    }
}

final class LocalStore {
    private let fileURL: URL

    init() {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        let dir = appSupport.appendingPathComponent("Folio", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        self.fileURL = dir.appendingPathComponent("library.json")
    }

    func load() -> LibrarySnapshot {
        guard let data = try? Data(contentsOf: fileURL) else {
            return LibrarySnapshot()
        }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return (try? decoder.decode(LibrarySnapshot.self, from: data)) ?? LibrarySnapshot()
    }

    func save(_ snapshot: LibrarySnapshot) {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted]
        guard let data = try? encoder.encode(snapshot) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }
}
