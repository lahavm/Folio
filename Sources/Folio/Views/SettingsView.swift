import SwiftUI

struct SettingsView: View {
    @ObservedObject var viewModel: ReaderViewModel
    @State private var newKeyword: String = ""
    @State private var newRuleType: FilterRuleType = .highlight

    private let shortcuts: [(keys: [String], action: String)] = [
        (["j", "k"], "Next / Previous article"),
        (["Space"], "Scroll down"),
        (["m"], "Toggle read / unread"),
        (["l"], "Save / remove from Read Later"),
        (["f"], "Fetch full article text"),
        (["h"], "Highlight / toggle marker mode"),
        (["i"], "Toggle Read-Only (hide pictures)"),
        (["x"], "Move article to Trash"),
        (["s"], "Save article to folder"),
        (["⌘", "S"], "Save article to folder"),
        (["⇧", "⌘", "F"], "Toggle Focus Mode"),
        (["⌘", ","], "Open Settings")
    ]

    var body: some View {
        TabView {
            // 1. Visualization & Typography
            Form {
                Picker("Reading Theme", selection: $viewModel.selectedTheme) {
                    ForEach(EditorialTheme.allCases) { theme in
                        Text(theme.displayName).tag(theme)
                    }
                }
                .pickerStyle(.menu)

                Picker("English Font", selection: $viewModel.englishFontFamily) {
                    ForEach(EditorialFont.availableEnglishFonts, id: \.self) { font in
                        Text(font).tag(font)
                    }
                }

                Picker("Hebrew Font", selection: $viewModel.hebrewFontFamily) {
                    ForEach(EditorialFont.availableHebrewFonts, id: \.self) { font in
                        Text(font).tag(font)
                    }
                }

                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("Animated Paper Grain")
                        Spacer()
                        Text("\(Int(viewModel.paperGrain))%")
                            .font(.system(.caption, design: .monospaced))
                            .foregroundStyle(.secondary)
                    }
                    Slider(value: $viewModel.paperGrain, in: 0...100, step: 5)
                    Text("Subtle animated analog film texture over the newsprint surface. 0% is smooth.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Slider(value: $viewModel.fontSize, in: 14...26, step: 1) {
                    Text("Body Font Size: \(Int(viewModel.fontSize)) pt")
                }

                Slider(value: $viewModel.lineSpacing, in: 3...14, step: 1) {
                    Text("Line Spacing: \(Int(viewModel.lineSpacing)) pt")
                }

                Slider(value: $viewModel.columnWidth, in: 560...800, step: 20) {
                    Text("Column Width: \(Int(viewModel.columnWidth)) pt")
                }

                Toggle("Read-Only Mode (Hide All Pictures)", isOn: $viewModel.textOnlyMode)
                Toggle("Show Lead Images", isOn: $viewModel.showLeadImages)
                Toggle("Show Estimated Reading Time", isOn: $viewModel.showReadingTime)
            }
            .padding(20)
            .tabItem { Label("Visualization", systemImage: "sparkles") }

            // 2. Categories (Topic Filtering)
            VStack(alignment: .leading, spacing: 10) {
                Text("News Categories")
                    .font(.headline)
                Text("Turn off any topic you don't want to read. Disabled categories are hidden from your feed and skipped when loading new articles.")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                List {
                    ForEach(ArticleCategory.allCases) { category in
                        let isEnabled = !viewModel.disabledCategories.contains(category)
                        HStack(spacing: 10) {
                            Image(systemName: category.icon)
                                .frame(width: 20)
                                .foregroundStyle(isEnabled ? viewModel.selectedTheme.accentColor : .secondary)
                            VStack(alignment: .leading, spacing: 1) {
                                Text(category.displayName)
                                    .font(.system(size: 13, weight: .medium))
                                Text("\(viewModel.totalCount(for: category)) articles")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Toggle("", isOn: Binding(
                                get: { !viewModel.disabledCategories.contains(category) },
                                set: { viewModel.setCategory(category, enabled: $0) }
                            ))
                            .labelsHidden()
                            .toggleStyle(.switch)
                        }
                        .padding(.vertical, 2)
                    }
                }
            }
            .padding(20)
            .tabItem { Label("Categories", systemImage: "tag") }

            // 3. Subscriptions
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("Subscribed Publications (\(viewModel.feeds.count))")
                        .font(.headline)
                    Spacer()
                }

                if viewModel.feeds.isEmpty {
                    ContentUnavailableView(
                        "No Subscriptions",
                        systemImage: "newspaper",
                        description: Text("Add a feed or browse popular publications to start reading.")
                    )
                } else {
                    List {
                        ForEach(viewModel.feeds.sorted { $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending }) { feed in
                            let folderName = viewModel.folders.first(where: { $0.id == feed.folderID })?.name ?? "Uncategorized"
                            let count = viewModel.articles.filter { $0.feedID == feed.id && $0.trashedAt == nil }.count
                            HStack(spacing: 10) {
                                PublicationLogoView(
                                    feed: feed,
                                    fallbackTitle: feed.title,
                                    accentColor: viewModel.selectedTheme.accentColor,
                                    size: 18
                                )
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(feed.title)
                                        .font(.system(size: 13, weight: .medium))
                                        .lineLimit(1)
                                    Text("\(folderName) · \(count) articles")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Button("Unsubscribe", role: .destructive) {
                                    viewModel.deleteFeed(feed)
                                }
                                .buttonStyle(.bordered)
                                .controlSize(.small)
                            }
                            .padding(.vertical, 2)
                        }
                    }
                }
            }
            .padding(20)
            .tabItem { Label("Subscriptions", systemImage: "newspaper") }

            // 4. Keyboard Shortcuts
            VStack(alignment: .leading, spacing: 8) {
                ForEach(shortcuts, id: \.action) { row in
                    HStack {
                        Text(row.action)
                            .font(.system(size: 12.5))
                        Spacer()
                        HStack(spacing: 4) {
                            ForEach(row.keys, id: \.self) { key in
                                Text(key)
                                    .font(.system(size: 10.5, design: .monospaced))
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Color.secondary.opacity(0.14))
                                    .clipShape(RoundedRectangle(cornerRadius: 4))
                            }
                        }
                    }
                    .padding(.vertical, 2)
                }
                Spacer()
            }
            .padding(20)
            .tabItem { Label("Shortcuts", systemImage: "command") }

            // 5. Local Export
            Form {
                Picker("Default Format", selection: $viewModel.exportFormat) {
                    ForEach(ExportFormat.allCases) { format in
                        Text(format.displayName).tag(format)
                    }
                }

                LabeledContent("Save Location") {
                    HStack {
                        Text(viewModel.exporterService.configuredFolderPath ?? "Not configured")
                            .lineLimit(1)
                            .truncationMode(.middle)
                            .foregroundStyle(.secondary)
                        Button("Choose…") {
                            viewModel.exporterService.selectExportFolder()
                        }
                    }
                }
            }
            .padding(20)
            .tabItem { Label("Export", systemImage: "folder") }

            // 6. Keyword Rules
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    TextField("Keyword (e.g. Swift, AI, סייבר)", text: $newKeyword)
                    Picker("", selection: $newRuleType) {
                        ForEach(FilterRuleType.allCases) { type in
                            Text(type.displayName).tag(type)
                        }
                    }
                    .frame(width: 110)
                    Button("Add") {
                        let trimmed = newKeyword.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !trimmed.isEmpty else { return }
                        viewModel.addRule(keyword: trimmed, type: newRuleType)
                        newKeyword = ""
                    }
                }

                List {
                    ForEach(viewModel.rules) { rule in
                        HStack {
                            Toggle("", isOn: Binding(
                                get: { rule.isEnabled },
                                set: { _ in viewModel.toggleRule(rule) }
                            ))
                            .labelsHidden()
                            Text(rule.keyword)
                            Spacer()
                            Text(rule.ruleType.displayName)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Button(role: .destructive) {
                                viewModel.deleteRule(rule)
                            } label: {
                                Image(systemName: "trash")
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding(20)
            .tabItem { Label("Rules", systemImage: "line.3.horizontal.decrease.circle") }
        }
        .frame(width: 600, height: 480)
    }
}
