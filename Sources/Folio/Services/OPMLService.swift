import Foundation

struct OPMLOutline {
    let title: String
    let feedURL: String?
    let siteURL: String?
    let folderName: String?
}

final class OPMLService: NSObject, XMLParserDelegate {
    private var outlines: [OPMLOutline] = []
    private var folderStack: [String] = []
    private var pushedFolderStack: [Bool] = []

    func parse(data: Data) -> [OPMLOutline] {
        outlines = []
        folderStack = []
        pushedFolderStack = []
        let parser = XMLParser(data: data)
        parser.delegate = self
        parser.parse()
        return outlines
    }

    func parser(
        _ parser: XMLParser,
        didStartElement elementName: String,
        namespaceURI: String?,
        qualifiedName qName: String?,
        attributes attributeDict: [String: String] = [:]
    ) {
        guard elementName.lowercased() == "outline" else { return }

        let title = attributeDict["title"] ?? attributeDict["text"] ?? "Untitled"
        if let xmlUrl = attributeDict["xmlUrl"], !xmlUrl.isEmpty {
            outlines.append(OPMLOutline(
                title: title,
                feedURL: xmlUrl,
                siteURL: attributeDict["htmlUrl"],
                folderName: folderStack.last
            ))
            pushedFolderStack.append(false)
        } else {
            folderStack.append(title)
            pushedFolderStack.append(true)
        }
    }

    func parser(
        _ parser: XMLParser,
        didEndElement elementName: String,
        namespaceURI: String?,
        qualifiedName qName: String?
    ) {
        guard elementName.lowercased() == "outline" else { return }
        if pushedFolderStack.popLast() == true, !folderStack.isEmpty {
            folderStack.removeLast()
        }
    }

    static func exportOPML(folders: [Folder], feeds: [Feed]) -> String {
        var xml = """
        <?xml version="1.0" encoding="UTF-8"?>
        <opml version="2.0">
          <head>
            <title>Folio Subscriptions</title>
            <dateCreated>\(ISO8601DateFormatter().string(from: .now))</dateCreated>
          </head>
          <body>
        """

        for folder in folders {
            let folderFeeds = feeds.filter { $0.folderID == folder.id }
            guard !folderFeeds.isEmpty else { continue }
            xml += "\n    <outline text=\"\(escapeXML(folder.name))\" title=\"\(escapeXML(folder.name))\">"
            for feed in folderFeeds {
                xml += "\n      \(feedOutlineTag(feed))"
            }
            xml += "\n    </outline>"
        }

        for feed in feeds where feed.folderID == nil {
            xml += "\n    \(feedOutlineTag(feed))"
        }

        xml += "\n  </body>\n</opml>\n"
        return xml
    }

    private static func feedOutlineTag(_ feed: Feed) -> String {
        let title = escapeXML(feed.title)
        let xmlUrl = escapeXML(feed.feedURL)
        let htmlUrl = escapeXML(feed.siteURL ?? "")
        return "<outline type=\"rss\" text=\"\(title)\" title=\"\(title)\" xmlUrl=\"\(xmlUrl)\" htmlUrl=\"\(htmlUrl)\" />"
    }

    private static func escapeXML(_ string: String) -> String {
        string
            .replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "\"", with: "&quot;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
    }
}
