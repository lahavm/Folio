import SwiftUI

struct PopularPublication: Identifiable, Hashable {
    let id = UUID()
    let name: String
    let subtitle: String
    let monogram: String
    let feedURL: String
    let folderName: String
    let colorHex: UInt
    let isRTL: Bool

    var badgeColor: Color { Color(hex: colorHex) }

    static let catalog: [PopularPublication] = [
        // Israel News
        PopularPublication(name: "ynet", subtitle: "חדשות · ישראל", monogram: "y", feedURL: "https://www.ynet.co.il/Integration/StoryRss2.xml", folderName: "Israel News", colorHex: 0xC8102E, isRTL: true),
        PopularPublication(name: "N12", subtitle: "חדשות 12 · ישראל", monogram: "12", feedURL: "https://rcs.mako.co.il/rss/31750a2610f26110VgnVCM1000005201000aRCRD.xml", folderName: "Israel News", colorHex: 0xD91E2A, isRTL: true),
        PopularPublication(name: "ישראל היום", subtitle: "חדשות · דעות", monogram: "יה", feedURL: "https://www.israelhayom.co.il/rss.xml", folderName: "Israel News", colorHex: 0xB71C1C, isRTL: true),
        PopularPublication(name: "mako", subtitle: "חדשות · בארץ", monogram: "m", feedURL: "https://rcs.mako.co.il/rss/news-israel.xml", folderName: "Israel News", colorHex: 0x1A1A1A, isRTL: true),
        PopularPublication(name: "הארץ · Haaretz", subtitle: "חדשות ודעות", monogram: "ה", feedURL: "https://www.haaretz.co.il/cmlink/1.1410478", folderName: "Israel News", colorHex: 0x006699, isRTL: true),
        PopularPublication(name: "וואלה! · Walla", subtitle: "חדשות · בארץ", monogram: "W!", feedURL: "https://www.walla.co.il/rss/feed/news/israel", folderName: "Israel News", colorHex: 0x1E40AF, isRTL: true),
        PopularPublication(name: "Times of Israel", subtitle: "Israel · English", monogram: "ToI", feedURL: "https://www.timesofisrael.com/feed/", folderName: "Israel News", colorHex: 0x0F4C81, isRTL: false),

        // World News
        PopularPublication(name: "New York Times", subtitle: "US · Global", monogram: "T", feedURL: "https://rss.nytimes.com/services/xml/rss/nyt/HomePage.xml", folderName: "World News", colorHex: 0x111111, isRTL: false),
        PopularPublication(name: "The Guardian", subtitle: "World · UK", monogram: "G", feedURL: "https://www.theguardian.com/world/rss", folderName: "World News", colorHex: 0x052962, isRTL: false),
        PopularPublication(name: "The Economist", subtitle: "Analysis · Finance", monogram: "E", feedURL: "https://www.economist.com/the-world-this-week/rss.xml", folderName: "World News", colorHex: 0xE3120B, isRTL: false),
        PopularPublication(name: "BBC News", subtitle: "World · Breaking", monogram: "BBC", feedURL: "https://feeds.bbci.co.uk/news/rss.xml", folderName: "World News", colorHex: 0xBB1919, isRTL: false),
        PopularPublication(name: "The Atlantic", subtitle: "Culture · Politics", monogram: "A", feedURL: "https://www.theatlantic.com/feed/all/", folderName: "World News", colorHex: 0x991B1B, isRTL: false),

        // Tech & Business
        PopularPublication(name: "גיקטיים · Geektime", subtitle: "הייטק וטכנולוגיה", monogram: "GT", feedURL: "https://www.geektime.co.il/feed/", folderName: "Tech & Business", colorHex: 0x1E7E34, isRTL: true),
        PopularPublication(name: "גלובס · Globes", subtitle: "כלכלה ושוק ההון", monogram: "ג", feedURL: "https://www.globes.co.il/webservice/rss/rssfeeder.asmx/FeederNode?iID=2", folderName: "Tech & Business", colorHex: 0x1B365D, isRTL: true),
        PopularPublication(name: "Ars Technica", subtitle: "Tech · Science", monogram: "Ars", feedURL: "https://feeds.arstechnica.com/arstechnica/index", folderName: "Tech & Business", colorHex: 0xFF4E00, isRTL: false),
        PopularPublication(name: "The Verge", subtitle: "Tech · Reviews", monogram: "V", feedURL: "https://www.theverge.com/rss/index.xml", folderName: "Tech & Business", colorHex: 0xE1127A, isRTL: false),
        PopularPublication(name: "Hacker News", subtitle: "Engineering · Links", monogram: "Y", feedURL: "https://news.ycombinator.com/rss", folderName: "Tech & Business", colorHex: 0xFF6600, isRTL: false),
        PopularPublication(name: "WIRED", subtitle: "Culture · Tech", monogram: "W", feedURL: "https://www.wired.com/feed/rss", folderName: "Tech & Business", colorHex: 0x222222, isRTL: false),
        PopularPublication(name: "MIT Tech Review", subtitle: "AI · Deep Tech", monogram: "MIT", feedURL: "https://www.technologyreview.com/feed/", folderName: "Tech & Business", colorHex: 0xA31F34, isRTL: false),
        PopularPublication(name: "TechCrunch", subtitle: "Startups · VC", monogram: "TC", feedURL: "https://techcrunch.com/feed/", folderName: "Tech & Business", colorHex: 0x0A9E01, isRTL: false)
    ]
}
