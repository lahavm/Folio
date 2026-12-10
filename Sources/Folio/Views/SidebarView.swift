import SwiftUI
import UniformTypeIdentifiers

struct SidebarView: View {
    @ObservedObject var viewModel: ReaderViewModel
    @Environment(\.openWindow) private var openWindow
    @Binding var showingAddFeed: Bool
    var onBrowsePublications: () -> Void

    @State private var importingOPML = false
    @State private var exportingOPML = false
    @State private var opmlDocument = OPMLDocument(xml: "")
    @State private var showingNewFolderAlert = false
    @State private var newFolderName = ""
    @State private var renamingFolder: Folder?
    @State private var renameFolderText = ""

    private var uncategorizedFeeds: [Feed] {
        viewModel.sortedFeeds(in: nil)
    }

    var body: some View {
        List(selection: $viewModel.sidebarSelection) {
            Section("Edition") {
                sidebarRow("All Articles", icon: "newspaper", count: viewModel.activeArticles.filter { !$0.isRead }.count)
                    .tag(SidebarSelection.allArticles)
                sidebarRow("Unread", icon: "circle.inset.filled", count: viewModel.activeArticles.filter { !$0.isRead }.count)
                    .tag(SidebarSelection.unread)
                sidebarRow("Starred", icon: "star", count: viewModel.activeArticles.filter(\.isStarred).count)
                    .tag(SidebarSelection.starred)
                sidebarRow("Read Later", icon: "bookmark", count: viewModel.activeArticles.filter(\.isReadLater).count)
                    .tag(SidebarSelection.readLater)
                sidebarRow("Trash", icon: "trash", count: viewModel.trashedArticles.count)
                    .tag(SidebarSelection.trash)
                    .contextMenu {
                        if !viewModel.trashedArticles.isEmpty {
                            Button("Empty Trash", role: .destructive) {
                                viewModel.emptyTrash()
                            }
                        }
                    }
            }

            let visibleTopics = ArticleCategory.allCases.filter {
                !viewModel.disabledCategories.contains($0) && viewModel.totalCount(for: $0) > 0
            }
            if !visibleTopics.isEmpty {
                Section("Topics") {
                    ForEach(visibleTopics) { category in
                        sidebarRow(category.displayName, icon: category.icon, count: viewModel.unreadCount(for: category))
                            .tag(SidebarSelection.category(category))
                    }
                }
            }

            if !viewModel.sortedFolders.isEmpty {
                Section("Sections") {
                    ForEach(viewModel.sortedFolders) { folder in
                        DisclosureGroup {
                            ForEach(viewModel.sortedFeeds(in: folder)) { feed in
                                feedRow(feed)
                                    .tag(SidebarSelection.feed(feed.id))
                            }
                        } label: {
                            sidebarRow(folder.name, icon: "folder", count: viewModel.unreadCount(for: folder))
                        }
                        .tag(SidebarSelection.folder(folder.id))
                        .contextMenu {
                            Button("Mark All as Read") {
                                viewModel.markAllRead(in: folder)
                            }
                            Button("Rename Section…") {
                                renamingFolder = folder
                                renameFolderText = folder.name
                            }
                            Divider()
                            Button("Delete Section", role: .destructive) {
                                viewModel.deleteFolder(folder)
                            }
                        }
                    }
                }
            }

            if !uncategorizedFeeds.isEmpty {
                Section("Feeds") {
                    ForEach(uncategorizedFeeds) { feed in
                        feedRow(feed)
                            .tag(SidebarSelection.feed(feed.id))
                    }
                }
            }
        }
        .listStyle(.sidebar)
        .scrollContentBackground(.hidden)
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 0) {
                Divider().overlay(viewModel.selectedTheme.hairlineColor)
                HStack(spacing: 12) {
                    Button {
                        openWindow(id: "help")
                    } label: {
                        Label("Help", systemImage: "questionmark.circle")
                            .font(.system(size: 11.5, weight: .medium))
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(viewModel.selectedTheme.secondaryTextColor)

                    Spacer()

                    Button {
                        openWindow(id: "about")
                    } label: {
                        Label("About", systemImage: "info.circle")
                            .font(.system(size: 11.5, weight: .medium))
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(viewModel.selectedTheme.secondaryTextColor)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
            }
            .background(viewModel.selectedTheme.secondaryBackgroundColor)
        }
        .background(viewModel.selectedTheme.secondaryBackgroundColor)
        .toolbar {
            ToolbarItem(placement: .automatic) {
                Menu {
                    Button("Browse Popular Publications…") { onBrowsePublications() }
                    Button("Add Custom URL…") { showingAddFeed = true }
                    Button("New Section…") {
                        newFolderName = ""
                        showingNewFolderAlert = true
                    }
                    Divider()
                    Button("Import OPML…") { importingOPML = true }
                    Button("Export OPML…") {
                        opmlDocument = OPMLDocument(
                            xml: OPMLService.exportOPML(folders: viewModel.folders, feeds: viewModel.feeds)
                        )
                        exportingOPML = true
                    }
                } label: {
                    Label("Add", systemImage: "plus")
                }
            }
        }
        .alert("New Section", isPresented: $showingNewFolderAlert) {
            TextField("Section name", text: $newFolderName)
            Button("Create") {
                let trimmed = newFolderName.trimmingCharacters(in: .whitespacesAndNewlines)
                if !trimmed.isEmpty { viewModel.createFolder(name: trimmed) }
            }
            Button("Cancel", role: .cancel) {}
        }
        .alert("Rename Section", isPresented: Binding(
            get: { renamingFolder != nil },
            set: { if !$0 { renamingFolder = nil } }
        )) {
            TextField("Section name", text: $renameFolderText)
            Button("Rename") {
                if let folder = renamingFolder {
                    viewModel.renameFolder(folder, to: renameFolderText)
                }
                renamingFolder = nil
            }
            Button("Cancel", role: .cancel) { renamingFolder = nil }
        }
        .fileImporter(isPresented: $importingOPML, allowedContentTypes: [.xml, UTType(filenameExtension: "opml") ?? .xml]) { result in
            if case .success(let url) = result, url.startAccessingSecurityScopedResource() {
                defer { url.stopAccessingSecurityScopedResource() }
                if let data = try? Data(contentsOf: url) {
                    let outlines = OPMLService().parse(data: data)
                    Task { await importOutlines(outlines) }
                }
            }
        }
        .fileExporter(isPresented: $exportingOPML, document: opmlDocument, contentType: .xml, defaultFilename: "Folio-Feeds.opml") { _ in }
    }

    private func sidebarRow(_ title: String, icon: String, count: Int) -> some View {
        HStack {
            Label(title, systemImage: icon)
                .foregroundStyle(viewModel.selectedTheme.primaryTextColor)
            Spacer()
            if count > 0 {
                Text("\(count)")
                    .font(EditorialFont.metadata(11))
                    .foregroundStyle(viewModel.selectedTheme.secondaryTextColor)
            }
        }
    }

    private func feedRow(_ feed: Feed) -> some View {
        let count = viewModel.unreadCount(for: feed)
        return HStack(spacing: 7) {
            PublicationLogoView(
                feed: feed,
                fallbackTitle: feed.title,
                accentColor: viewModel.selectedTheme.accentColor,
                size: 14
            )
            Text(feed.title)
                .lineLimit(1)
                .foregroundStyle(viewModel.selectedTheme.primaryTextColor)
            Spacer()
            if count > 0 {
                Text("\(count)")
                    .font(EditorialFont.metadata(11))
                    .foregroundStyle(viewModel.selectedTheme.secondaryTextColor)
            }
        }
        .contextMenu {
            Button("Refresh Feed") {
                Task { await viewModel.refreshFeed(feed) }
            }
            Button("Mark All as Read") {
                viewModel.markAllRead(in: feed)
            }
            Menu("Move to Section") {
                Button("Uncategorized") {
                    viewModel.moveFeed(feed, to: nil)
                }
                if !viewModel.sortedFolders.isEmpty {
                    Divider()
                    ForEach(viewModel.sortedFolders) { folder in
                        Button {
                            viewModel.moveFeed(feed, to: folder)
                        } label: {
                            if feed.folderID == folder.id {
                                Label(folder.name, systemImage: "checkmark")
                            } else {
                                Text(folder.name)
                            }
                        }
                    }
                }
            }
            Divider()
            Button("Unsubscribe", role: .destructive) {
                viewModel.deleteFeed(feed)
            }
        }
    }

    private func importOutlines(_ outlines: [OPMLOutline]) async {
        for item in outlines {
            guard let feedURL = item.feedURL else { continue }
            var targetFolder: Folder?
            if let folderName = item.folderName {
                targetFolder = viewModel.folders.first(where: { $0.name == folderName })
                    ?? viewModel.createFolder(name: folderName)
            }
            try? await viewModel.addFeed(urlString: feedURL, folder: targetFolder)
        }
    }
}

struct OPMLDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.xml] }
    var xml: String

    init(xml: String) { self.xml = xml }
    init(configuration: ReadConfiguration) throws {
        xml = String(data: configuration.file.regularFileContents ?? Data(), encoding: .utf8) ?? ""
    }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: Data(xml.utf8))
    }
}
