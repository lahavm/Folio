import SwiftUI

struct ArticleReaderView: View {
    @ObservedObject var viewModel: ReaderViewModel

    private var theme: EditorialTheme { viewModel.selectedTheme }

    private func isSameImage(_ lhs: URL, _ rhs: URL) -> Bool {
        if lhs.absoluteString == rhs.absoluteString { return true }
        if !lhs.path.isEmpty && lhs.path == rhs.path { return true }
        let nameA = lhs.lastPathComponent.lowercased()
        let nameB = rhs.lastPathComponent.lowercased()
        return !nameA.isEmpty && nameA != "image.jpg" && nameA != "default.jpg" && nameA == nameB
    }

    private func visibleBlocks(for article: Article) -> [DirectionalBlock] {
        var seenImages: [URL] = []
        return viewModel.extractedBlocks.compactMap { block in
            if case .image(let url, _) = block.kind {
                if viewModel.textOnlyMode {
                    return nil
                }
                if seenImages.contains(where: { isSameImage($0, url) }) {
                    return nil
                }
                seenImages.append(url)
            }
            return block
        }
    }

    var body: some View {
        Group {
            if let article = viewModel.selectedArticle {
                let blocks = visibleBlocks(for: article)
                let hasBodyImages = blocks.contains {
                    if case .image = $0.kind { return true }
                    return false
                }
                ScrollViewReader { proxy in
                    ScrollView {
                        VStack(alignment: .leading, spacing: 20) {
                            Color.clear.frame(height: 1).id("top")
                            articleHeader(article)
                            Divider().overlay(theme.hairlineColor)

                            if viewModel.isShowingAISummaryForSelected {
                                aiSummaryCard(for: article)
                                    .transition(.asymmetric(
                                        insertion: .move(edge: .top).combined(with: .opacity).combined(with: .scale(scale: 0.97, anchor: .top)),
                                        removal: .opacity.combined(with: .scale(scale: 0.98, anchor: .top))
                                    ))
                            }

                            if viewModel.isMarkerMode {
                                HStack(spacing: 8) {
                                    Image(systemName: "highlighter")
                                        .foregroundStyle(Color(hex: 0x9C7A1C))
                                    Text("Marker Mode Active — Click any paragraph to highlight or unhighlight, or select text and press 'h'")
                                        .font(EditorialFont.metadata(11))
                                        .foregroundStyle(theme.primaryTextColor)
                                    Spacer()
                                    if !article.highlights.isEmpty {
                                        Button("Clear All") {
                                            viewModel.clearHighlightsForSelected()
                                        }
                                        .buttonStyle(.plain)
                                        .font(EditorialFont.metadata(11))
                                        .foregroundStyle(theme.accentColor)
                                    }
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(theme.markerHighlightColor.opacity(0.45))
                                .clipShape(RoundedRectangle(cornerRadius: 6))
                            }

                            if !viewModel.textOnlyMode,
                               viewModel.showLeadImages,
                               !hasBodyImages,
                               let imageURLString = article.leadImageURL,
                               let imageURL = URL(string: imageURLString) {
                                AsyncImage(url: imageURL) { phase in
                                    if let image = phase.image {
                                        image
                                            .resizable()
                                            .aspectRatio(contentMode: .fit)
                                            .clipShape(RoundedRectangle(cornerRadius: 4))
                                    }
                                }
                            }

                            ForEach(Array(blocks.enumerated()), id: \.element.id) { index, block in
                                DirectionalBlockView(
                                    block: block,
                                    theme: theme,
                                    fontSize: viewModel.fontSize,
                                    lineSpacing: viewModel.lineSpacing,
                                    fontFamily: block.direction == .rtl ? viewModel.hebrewFontFamily : viewModel.englishFontFamily,
                                    highlights: article.highlights,
                                    isMarkerMode: viewModel.isMarkerMode,
                                    onTapHighlight: {
                                        viewModel.toggleHighlight(for: block.text)
                                    }
                                )
                                .id("block-\(index)")
                            }

                            if viewModel.isFetchingFullText {
                                HStack(spacing: 8) {
                                    ProgressView().controlSize(.small)
                                    Text("Loading full article…")
                                        .font(EditorialFont.metadata(11))
                                        .foregroundStyle(theme.secondaryTextColor)
                                }
                                .padding(.top, 8)
                            }
                        }
                        .frame(maxWidth: viewModel.columnWidth)
                        .padding(.horizontal, 36)
                        .padding(.vertical, 32)
                        .frame(maxWidth: .infinity)
                    }
                    .background(theme.backgroundColor)
                    .onChange(of: viewModel.scrollRequestTrigger) { _, _ in
                        withAnimation(.easeOut(duration: 0.25)) {
                            proxy.scrollTo("block-\(min(4, max(0, blocks.count - 1)))", anchor: .top)
                        }
                    }
                    .onChange(of: article.id) { _, _ in
                        proxy.scrollTo("top", anchor: .top)
                    }
                }
                .toolbar {
                    ToolbarItemGroup(placement: .automatic) {
                        Button {
                            viewModel.toggleAISummaryForSelected()
                        } label: {
                            Label("AI Summary", systemImage: "sparkles")
                                .symbolEffect(.pulse, isActive: viewModel.isSummarizing)
                        }
                        .help("Summarize article with AI (a)")

                        Button {
                            viewModel.toggleTextOnlyMode()
                        } label: {
                            Label("Read Only", systemImage: viewModel.textOnlyMode ? "eye.slash.fill" : "eye.slash")
                        }
                        .help("Toggle Read-Only Mode — hide all pictures (i)")

                        Button {
                            viewModel.highlightSelectedTextOrToggleMarker()
                        } label: {
                            Label("Marker", systemImage: "highlighter")
                        }
                        .help("Highlight selected text or toggle Marker Mode (h)")

                        Button {
                            viewModel.toggleReadLaterSelected()
                        } label: {
                            Label("Read Later", systemImage: article.isReadLater ? "bookmark.fill" : "bookmark")
                        }
                        .help("Save for Read Later (l)")

                        Button {
                            viewModel.toggleStarSelected()
                        } label: {
                            Label("Star", systemImage: article.isStarred ? "star.fill" : "star")
                        }

                        Button {
                            viewModel.saveSelectedArticleToDisk()
                        } label: {
                            Label("Save to Folder", systemImage: "square.and.arrow.down")
                        }
                        .help("Save Article to Folder (Cmd+S)")

                        Button {
                            viewModel.trashSelectedArticle()
                        } label: {
                            Label("Trash", systemImage: "trash")
                        }
                        .help(article.trashedAt != nil ? "Delete permanently (x)" : "Move article to Trash (x)")

                        if !article.url.hasPrefix("local://"), let url = URL(string: article.url) {
                            Button {
                                NSWorkspace.shared.open(url)
                            } label: {
                                Label("Open in Browser", systemImage: "safari")
                            }
                            .help("Open original article in browser")
                        }
                    }
                }
            } else {
                emptyState
            }
        }
        .background(theme.backgroundColor)
        .overlay(alignment: .bottomTrailing) {
            if let status = viewModel.statusMessage {
                Text(status)
                    .font(EditorialFont.metadata(11))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(theme.secondaryBackgroundColor)
                    .foregroundStyle(theme.primaryTextColor)
                    .clipShape(Capsule())
                    .overlay(Capsule().stroke(theme.hairlineColor, lineWidth: 1))
                    .padding(16)
                    .task(id: status) {
                        try? await Task.sleep(for: .seconds(2.5))
                        viewModel.statusMessage = nil
                    }
            }
        }
    }

    private func articleHeader(_ article: Article) -> some View {
        let dir: TextDirection = article.isRTL ? .rtl : .ltr
        let headerFont = article.isRTL ? viewModel.hebrewFontFamily : viewModel.englishFontFamily
        return VStack(alignment: dir.horizontalAlignment, spacing: 10) {
            HStack(spacing: 8) {
                Text(viewModel.feedTitle(for: article).uppercased())
                    .font(EditorialFont.metadata(11))
                    .tracking(1.2)
                    .foregroundStyle(theme.accentColor)
                if viewModel.showReadingTime {
                    Text("·")
                        .foregroundStyle(theme.secondaryTextColor)
                    Text("\(article.estimatedReadingMinutes) MIN READ")
                        .font(EditorialFont.metadata(11))
                        .foregroundStyle(theme.secondaryTextColor)
                }
                Spacer()
                Text(article.publishedAt.formatted(date: .long, time: .shortened))
                    .font(EditorialFont.metadata(11))
                    .foregroundStyle(theme.secondaryTextColor)
            }

            Text(dir.applyBidiIsolate(to: article.title))
                .font(EditorialFont.headline(size: viewModel.fontSize + 10, isRTL: article.isRTL, family: headerFont))
                .foregroundStyle(theme.primaryTextColor)
                .multilineTextAlignment(dir.textAlignment)
                .frame(maxWidth: .infinity, alignment: dir.frameAlignment)
                .textSelection(.enabled)

            if let author = article.author, !author.isEmpty {
                Text(dir.applyBidiIsolate(to: article.isRTL ? "מאת \(author)" : "By \(author)"))
                    .font(EditorialFont.metadata(12))
                    .foregroundStyle(theme.secondaryTextColor)
                    .frame(maxWidth: .infinity, alignment: dir.frameAlignment)
            }
        }
        .environment(\.layoutDirection, dir.layoutDirection)
    }

    @ViewBuilder
    private func aiSummaryCard(for article: Article) -> some View {
        let dir: TextDirection = article.isRTL ? .rtl : .ltr
        let fontFamily = article.isRTL ? viewModel.hebrewFontFamily : viewModel.englishFontFamily
        VStack(alignment: dir.horizontalAlignment, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "sparkles")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(theme.accentColor)
                    .symbolEffect(.pulse, isActive: viewModel.isSummarizing)
                Text(article.isRTL ? "תקציר AI" : "AI SUMMARY")
                    .font(EditorialFont.metadata(10.5))
                    .tracking(1.2)
                    .foregroundStyle(theme.accentColor)
                Spacer()
                Button {
                    viewModel.toggleAISummaryForSelected()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(theme.secondaryTextColor)
                        .padding(4)
                }
                .buttonStyle(.plain)
                .help("Hide AI Summary")
            }

            if viewModel.isSummarizing && viewModel.selectedAISummary == nil {
                HStack(spacing: 10) {
                    ProgressView().controlSize(.small)
                    Text(article.isRTL ? "מסכם את הכתבה…" : "Distilling key points…")
                        .font(EditorialFont.body(size: viewModel.fontSize - 3, isRTL: article.isRTL, family: fontFamily))
                        .foregroundStyle(theme.secondaryTextColor)
                }
                .padding(.vertical, 6)
                .transition(.opacity)
            } else if let summary = viewModel.selectedAISummary {
                Text(dir.applyBidiIsolate(to: summary.leadSentence))
                    .font(EditorialFont.body(size: viewModel.fontSize - 1, isRTL: article.isRTL, family: fontFamily))
                    .fontWeight(.medium)
                    .lineSpacing(viewModel.lineSpacing - 1)
                    .foregroundStyle(theme.primaryTextColor)
                    .multilineTextAlignment(dir.textAlignment)
                    .frame(maxWidth: .infinity, alignment: dir.frameAlignment)
                    .transition(.opacity.combined(with: .move(edge: .bottom)))

                if !summary.keyPoints.isEmpty {
                    VStack(alignment: dir.horizontalAlignment, spacing: 7) {
                        ForEach(summary.keyPoints, id: \.self) { point in
                            HStack(alignment: .top, spacing: 8) {
                                Text("•")
                                    .foregroundStyle(theme.accentColor)
                                Text(dir.applyBidiIsolate(to: point))
                                    .font(EditorialFont.body(size: viewModel.fontSize - 2.5, isRTL: article.isRTL, family: fontFamily))
                                    .lineSpacing(viewModel.lineSpacing - 2)
                                    .foregroundStyle(theme.secondaryTextColor)
                                    .multilineTextAlignment(dir.textAlignment)
                            }
                            .frame(maxWidth: .infinity, alignment: dir.frameAlignment)
                        }
                    }
                    .transition(.opacity)
                }
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(theme.secondaryBackgroundColor.opacity(0.85))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(
                    LinearGradient(
                        colors: [theme.accentColor.opacity(0.55), theme.hairlineColor, theme.accentColor.opacity(0.25)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
        )
        .environment(\.layoutDirection, dir.layoutDirection)
    }

    private var emptyState: some View {
        VStack(spacing: 14) {
            FolioLogoView(size: 60)
            Text("Select an article to read")
                .font(EditorialFont.headline(size: 18, isRTL: false))
                .foregroundStyle(theme.primaryTextColor)
            Text("Shortcuts: j / k navigate · a AI summary · h marker · i read-only · l read later · x trash · s save")
                .font(EditorialFont.metadata(11))
                .foregroundStyle(theme.secondaryTextColor)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

private struct DirectionalBlockView: View {
    let block: DirectionalBlock
    let theme: EditorialTheme
    let fontSize: Double
    let lineSpacing: Double
    let fontFamily: String
    let highlights: [TextHighlight]
    let isMarkerMode: Bool
    let onTapHighlight: () -> Void

    private func highlightedAttributedText(_ raw: String) -> AttributedString {
        var attr = AttributedString(raw)
        for link in block.links {
            if let range = attr.range(of: link.text) {
                attr[range].link = link.url
                attr[range].foregroundColor = theme.accentColor
                attr[range].underlineStyle = .single
            }
        }
        for highlight in highlights where !highlight.text.isEmpty {
            var searchStart = attr.startIndex
            while searchStart < attr.endIndex,
                  let range = attr[searchStart...].range(of: highlight.text, options: .caseInsensitive) {
                attr[range].backgroundColor = theme.markerHighlightColor
                searchStart = range.upperBound
            }
        }
        return attr
    }

    var body: some View {
        let isRTL = block.direction == .rtl
        let isolatedText = block.direction.applyBidiIsolate(to: block.text)

        Group {
            switch block.kind {
            case .heading(let level):
                Text(highlightedAttributedText(isolatedText))
                    .font(EditorialFont.subheading(size: fontSize + CGFloat(max(2, 8 - level * 2)), isRTL: isRTL, family: fontFamily))
                    .foregroundStyle(theme.primaryTextColor)
                    .padding(.top, 8)
            case .blockquote:
                HStack(spacing: 12) {
                    Rectangle()
                        .fill(theme.accentColor)
                        .frame(width: 3)
                    Text(highlightedAttributedText(isolatedText))
                        .font(EditorialFont.body(size: fontSize - 1, isRTL: isRTL, family: fontFamily))
                        .italic()
                        .foregroundStyle(theme.secondaryTextColor)
                }
                .padding(.vertical, 4)
            case .listItem:
                Text(highlightedAttributedText(block.direction.applyBidiIsolate(to: "•  \(block.text)")))
                    .font(EditorialFont.body(size: fontSize, isRTL: isRTL, family: fontFamily))
                    .foregroundStyle(theme.primaryTextColor)
            case .image(let url, let caption):
                VStack(alignment: .leading, spacing: 6) {
                    AsyncImage(url: url) { phase in
                        if let image = phase.image {
                            image
                                .resizable()
                                .aspectRatio(contentMode: .fit)
                                .clipShape(RoundedRectangle(cornerRadius: 4))
                        }
                    }
                    if let caption {
                        Text(caption)
                            .font(EditorialFont.metadata(11))
                            .foregroundStyle(theme.secondaryTextColor)
                    }
                }
            case .paragraph:
                Text(highlightedAttributedText(isolatedText))
                    .font(EditorialFont.body(size: fontSize, isRTL: isRTL, family: fontFamily))
                    .lineSpacing(lineSpacing)
                    .foregroundStyle(theme.primaryTextColor)
            }
        }
        .multilineTextAlignment(block.direction.textAlignment)
        .frame(maxWidth: .infinity, alignment: block.direction.frameAlignment)
        .environment(\.layoutDirection, block.direction.layoutDirection)
        .textSelection(.enabled)
        .contentShape(Rectangle())
        .onTapGesture {
            if isMarkerMode {
                onTapHighlight()
            }
        }
    }
}
