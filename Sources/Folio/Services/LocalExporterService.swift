import Foundation
import AppKit
import SwiftSoup

enum ExportFormat: String, CaseIterable, Identifiable {
    case markdown = "md"
    case html = "html"

    var id: String { rawValue }
    var displayName: String {
        switch self {
        case .markdown: return "Markdown (.md)"
        case .html: return "Standalone HTML (.html)"
        }
    }
}

enum ExporterError: LocalizedError {
    case noFolderConfigured
    case bookmarkResolutionFailed

    var errorDescription: String? {
        switch self {
        case .noFolderConfigured:
            return "No export folder is configured. Choose a folder in Settings or when prompted."
        case .bookmarkResolutionFailed:
            return "Could not access the saved export folder. Please re-select it in Settings."
        }
    }
}

@MainActor
final class LocalExporterService {
    private let bookmarkKey = "FolioExportFolderBookmark"

    var hasConfiguredFolder: Bool {
        UserDefaults.standard.data(forKey: bookmarkKey) != nil
    }

    var configuredFolderPath: String? {
        guard let url = try? resolveBookmarkedURL() else { return nil }
        return url.path
    }

    @discardableResult
    func selectExportFolder() -> URL? {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.canCreateDirectories = true
        panel.allowsMultipleSelection = false
        panel.prompt = "Select Export Folder"
        panel.message = "Choose a local folder where Folio will save articles."

        guard panel.runModal() == .OK, let url = panel.url else {
            return nil
        }

        if let bookmark = try? url.bookmarkData(
            options: .withSecurityScope,
            includingResourceValuesForKeys: nil,
            relativeTo: nil
        ) {
            UserDefaults.standard.set(bookmark, forKey: bookmarkKey)
        }
        return url
    }

    func exportArticle(_ article: Article, sourceTitle: String, format: ExportFormat, theme: EditorialTheme) throws -> URL {
        if !hasConfiguredFolder {
            guard selectExportFolder() != nil else {
                throw ExporterError.noFolderConfigured
            }
        }

        let folderURL = try resolveBookmarkedURL()
        guard folderURL.startAccessingSecurityScopedResource() else {
            throw ExporterError.bookmarkResolutionFailed
        }
        defer { folderURL.stopAccessingSecurityScopedResource() }

        let filename = "\(sanitizedFilename(article.title)).\(format.rawValue)"
        let fileURL = folderURL.appendingPathComponent(filename)

        let content: String
        switch format {
        case .markdown:
            content = buildMarkdown(for: article, sourceTitle: sourceTitle)
        case .html:
            content = buildStandaloneHTML(for: article, sourceTitle: sourceTitle, theme: theme)
        }

        try content.write(to: fileURL, atomically: true, encoding: .utf8)
        return fileURL
    }

    private func resolveBookmarkedURL() throws -> URL {
        guard let data = UserDefaults.standard.data(forKey: bookmarkKey) else {
            throw ExporterError.noFolderConfigured
        }
        var isStale = false
        let url = try URL(
            resolvingBookmarkData: data,
            options: .withSecurityScope,
            relativeTo: nil,
            bookmarkDataIsStale: &isStale
        )
        if isStale, let refreshed = try? url.bookmarkData(options: .withSecurityScope) {
            UserDefaults.standard.set(refreshed, forKey: bookmarkKey)
        }
        return url
    }

    private func buildMarkdown(for article: Article, sourceTitle: String) -> String {
        let isoDate = ISO8601DateFormatter().string(from: article.publishedAt)
        let author = article.author ?? ""
        let direction = article.isRTL ? "rtl" : "ltr"

        let bodyText: String
        if let fullPlain = article.fullTextPlain, !fullPlain.isEmpty {
            bodyText = fullPlain
        } else {
            bodyText = (try? SwiftSoup.parse(article.rawHTML).text()) ?? article.summary
        }

        var yaml = """
        ---
        title: "\(article.title.replacingOccurrences(of: "\"", with: "\\\""))"
        source: "\(sourceTitle.replacingOccurrences(of: "\"", with: "\\\""))"
        """
        if !author.isEmpty {
            yaml += "\nauthor: \"\(author.replacingOccurrences(of: "\"", with: "\\\""))\""
        }
        yaml += """
        
        date: \(isoDate)
        url: \(article.url)
        direction: \(direction)
        ---

        """

        return yaml + "# \(article.title)\n\n" + bodyText + "\n"
    }

    private func buildStandaloneHTML(for article: Article, sourceTitle: String, theme: EditorialTheme) -> String {
        let dir = article.isRTL ? "rtl" : "ltr"
        let bodyContent = article.fullTextHTML ?? article.rawHTML
        let dateStr = article.publishedAt.formatted(date: .abbreviated, time: .shortened)

        return """
        <!DOCTYPE html>
        <html lang="en" dir="\(dir)">
        <head>
          <meta charset="utf-8" />
          <meta name="viewport" content="width=device-width, initial-scale=1" />
          <title>\(Entities.escape(article.title))</title>
          <style>
            body {
              background: \(theme.backgroundHex);
              color: \(theme.textHex);
              font-family: Georgia, "Frank Ruhl Libre", serif;
              max-width: 700px;
              margin: 3rem auto;
              padding: 0 1.5rem;
              line-height: 1.7;
            }
            header { border-bottom: 1px solid #ccc; padding-bottom: 1rem; margin-bottom: 2rem; }
            .meta { font-family: -apple-system, sans-serif; font-size: 0.85rem; opacity: 0.7; text-transform: uppercase; letter-spacing: 0.05em; }
            img { max-width: 100%; height: auto; margin: 1.5rem 0; }
            blockquote { border-inline-start: 3px solid #8B261D; padding-inline-start: 1rem; opacity: 0.85; font-style: italic; }
          </style>
        </head>
        <body>
          <header>
            <div class="meta">\(Entities.escape(sourceTitle)) · \(Entities.escape(dateStr))</div>
            <h1>\(Entities.escape(article.title))</h1>
            <a href="\(article.url)">Original Article</a>
          </header>
          <main>\(bodyContent)</main>
        </body>
        </html>
        """
    }

    private func sanitizedFilename(_ title: String) -> String {
        let invalid = CharacterSet(charactersIn: "/\\?%*|\"<>:")
        let cleaned = title.components(separatedBy: invalid).joined(separator: "-")
        return String(cleaned.prefix(80)).trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
