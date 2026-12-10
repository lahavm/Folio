import SwiftUI

struct HelpFolioView: View {
    @ObservedObject var viewModel: ReaderViewModel
    private let githubURL = URL(string: "https://github.com/lahavm/Folio")!

    private var theme: EditorialTheme { viewModel.selectedTheme }

    private let shortcuts: [(keys: String, title: String)] = [
        ("j / k", "Next / Previous story"),
        ("Space", "Scroll down in article"),
        ("a", "AI Summarize current story"),
        ("m", "Toggle read / unread"),
        ("l", "Save / remove from Read Later"),
        ("h", "Highlight selected text or toggle Marker Mode"),
        ("i", "Toggle Read-Only Mode (hide all pictures)"),
        ("x", "Move story to Trash (auto-deletes in 7 days)"),
        ("s / ⌘S", "Export story to local folder (Markdown / HTML)"),
        ("⇧⌘F", "Collapse sidebars (Focus Mode)"),
        ("⌘,", "Open Settings"),
        ("⌘?", "Open Folio Help")
    ]

    var body: some View {
        ZStack {
            theme.backgroundColor.ignoresSafeArea()
            PaperGrainOverlay(intensity: viewModel.paperGrain)

            VStack(spacing: 0) {
                HStack(spacing: 14) {
                    FolioLogoView(size: 46)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Folio Reader Guide")
                            .font(EditorialFont.headline(size: 22, isRTL: false))
                            .foregroundStyle(theme.primaryTextColor)
                        Text("Tips, gestures, and keyboard shortcuts")
                            .font(EditorialFont.metadata(11.5))
                            .foregroundStyle(theme.secondaryTextColor)
                    }
                    Spacer()
                    Link(destination: githubURL) {
                        Label("GitHub", systemImage: "arrow.up.right.square")
                            .font(.system(size: 12, weight: .medium))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(theme.secondaryBackgroundColor)
                            .foregroundStyle(theme.accentColor)
                            .clipShape(Capsule())
                            .overlay(Capsule().stroke(theme.hairlineColor, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
                .padding(22)

                Divider().overlay(theme.hairlineColor)

                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        helpSection(
                            icon: "sparkles",
                            title: "AI Summarization & Reading",
                            items: [
                                "Click the AI Star (sparkles) button or press 'a' to generate a concise bilingual summary at the top of any story.",
                                "Full articles load automatically when you select a story, stripping ads and navigation clutter.",
                                "Click the Focus button (or press Shift+Cmd+F) to collapse the sidebar and story list.",
                                "Toggle Read-Only Mode (eye icon or 'i') to hide all pictures for pure text focus."
                            ]
                        )

                        helpSection(
                            icon: "bookmark",
                            title: "Editions, Read Later & Trash",
                            items: [
                                "Read Later ('l' or bookmark icon) saves stories for later; once you open and read them inside Read Later, they are automatically cleared from that list.",
                                "Trash ('x' or trash icon) holds deleted stories for 7 days before permanently removing them. You can restore or empty Trash anytime.",
                                "Swipe left on a story (two-finger trackpad swipe) to Trash, or swipe right to add/remove Read Later."
                            ]
                        )

                        helpSection(
                            icon: "tag",
                            title: "Topics & Subscriptions",
                            items: [
                                "Stories are automatically sorted into topics like Politics, Defense, Economy, Tech, Sports, and Culture.",
                                "Open Settings (Cmd+,) → Categories to disable any topic you don't want to see or load.",
                                "Manage or unsubscribe from publications in Settings → Subscriptions or via the Discover menu."
                            ]
                        )

                        helpSection(
                            icon: "highlighter",
                            title: "Marker & Local Export",
                            items: [
                                "Select any text and press 'h' (or toggle Marker Mode and click a paragraph) to highlight in pastel dark yellow.",
                                "Press Cmd+S to export the current story as Markdown or HTML to your chosen local folder."
                            ]
                        )

                        VStack(alignment: .leading, spacing: 10) {
                            HStack(spacing: 8) {
                                Image(systemName: "command")
                                    .foregroundStyle(theme.accentColor)
                                Text("Keyboard Shortcuts")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundStyle(theme.primaryTextColor)
                            }

                            VStack(spacing: 6) {
                                ForEach(shortcuts, id: \.keys) { row in
                                    HStack {
                                        Text(row.title)
                                            .font(.system(size: 12.5))
                                            .foregroundStyle(theme.primaryTextColor)
                                        Spacer()
                                        Text(row.keys)
                                            .font(.system(size: 11, design: .monospaced))
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 3)
                                            .background(theme.secondaryBackgroundColor)
                                            .foregroundStyle(theme.secondaryTextColor)
                                            .clipShape(RoundedRectangle(cornerRadius: 4))
                                            .overlay(RoundedRectangle(cornerRadius: 4).stroke(theme.hairlineColor, lineWidth: 1))
                                    }
                                }
                            }
                            .padding(14)
                            .background(theme.secondaryBackgroundColor.opacity(0.5))
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                            .overlay(RoundedRectangle(cornerRadius: 8).stroke(theme.hairlineColor, lineWidth: 1))
                        }
                    }
                    .padding(22)
                }
            }
        }
        .frame(width: 620, height: 560)
    }

    private func helpSection(icon: String, title: String, items: [String]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .foregroundStyle(theme.accentColor)
                Text(title)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(theme.primaryTextColor)
            }
            VStack(alignment: .leading, spacing: 5) {
                ForEach(items, id: \.self) { item in
                    HStack(alignment: .top, spacing: 8) {
                        Text("•")
                            .foregroundStyle(theme.accentColor)
                        Text(item)
                            .font(.system(size: 12.5))
                            .lineSpacing(3)
                            .foregroundStyle(theme.secondaryTextColor)
                    }
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(theme.secondaryBackgroundColor.opacity(0.5))
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(theme.hairlineColor, lineWidth: 1))
        }
    }
}

struct AboutFolioView: View {
    @ObservedObject var viewModel: ReaderViewModel
    private let githubURL = URL(string: "https://github.com/lahavm/Folio")!

    private var theme: EditorialTheme { viewModel.selectedTheme }

    var body: some View {
        ZStack {
            theme.backgroundColor.ignoresSafeArea()
            PaperGrainOverlay(intensity: viewModel.paperGrain)

            VStack(spacing: 16) {
                FolioLogoView(size: 88)

                VStack(spacing: 4) {
                    Text("Folio")
                        .font(EditorialFont.headline(size: 28, isRTL: false))
                        .foregroundStyle(theme.primaryTextColor)

                    Text("Editorial Bilingual RSS Reader · v1.0")
                        .font(EditorialFont.metadata(11.5))
                        .foregroundStyle(theme.secondaryTextColor)
                }

                Divider().overlay(theme.hairlineColor).padding(.horizontal, 28)

                Text("A calm, local-first macOS newsreader inspired by classic print editions. Built with SwiftUI for effortless Hebrew (RTL) and English (LTR) reading.")
                    .font(EditorialFont.body(size: 13.5, isRTL: false))
                    .foregroundStyle(theme.secondaryTextColor)
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
                    .frame(maxWidth: 320)

                Link(destination: githubURL) {
                    HStack(spacing: 8) {
                        Image(systemName: "link")
                            .font(.system(size: 12, weight: .semibold))
                        Text("View on GitHub")
                            .font(.system(size: 13, weight: .semibold))
                        Image(systemName: "arrow.up.right")
                            .font(.system(size: 10.5, weight: .semibold))
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 8)
                    .background(theme.accentColor)
                    .foregroundStyle(.white)
                    .clipShape(Capsule())
                }
                .buttonStyle(.plain)
                .padding(.top, 4)
            }
            .padding(28)
        }
        .frame(width: 400, height: 370)
    }
}
