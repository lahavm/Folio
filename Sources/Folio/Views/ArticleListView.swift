import SwiftUI

struct ArticleListView: View {
    @ObservedObject var viewModel: ReaderViewModel

    private var theme: EditorialTheme { viewModel.selectedTheme }
    private var articles: [Article] { viewModel.visibleArticles }
    private var isTrashView: Bool { viewModel.sidebarSelection == .trash }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Text(isTrashView ? "\(articles.count) TRASHED" : "\(articles.count) STORIES")
                    .font(EditorialFont.metadata(10))
                    .tracking(1.1)
                    .foregroundStyle(theme.secondaryTextColor)

                Spacer()

                if isTrashView {
                    if !articles.isEmpty {
                        Button("Empty Trash", role: .destructive) {
                            viewModel.emptyTrash()
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.mini)
                    }
                } else {
                    Menu {
                        ForEach(ArticleSortOrder.allCases) { order in
                            Button {
                                viewModel.sortOrder = order
                            } label: {
                                if viewModel.sortOrder == order {
                                    Label(order.displayName, systemImage: "checkmark")
                                } else {
                                    Text(order.displayName)
                                }
                            }
                        }
                    } label: {
                        Image(systemName: "arrow.up.arrow.down")
                            .font(.system(size: 11))
                            .foregroundStyle(theme.secondaryTextColor)
                    }
                    .menuStyle(.borderlessButton)
                    .fixedSize()
                    .help("Sort stories")

                    Toggle("Unread", isOn: $viewModel.showUnreadOnly)
                        .toggleStyle(.switch)
                        .controlSize(.mini)
                        .font(EditorialFont.metadata(11))
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(theme.backgroundColor)

            if isTrashView {
                HStack(spacing: 6) {
                    Image(systemName: "clock.arrow.circlepath")
                        .font(.system(size: 10.5))
                    Text("Trashed articles are automatically deleted after 7 days.")
                        .font(.system(size: 11))
                    Spacer()
                }
                .foregroundStyle(theme.secondaryTextColor)
                .padding(.horizontal, 14)
                .padding(.bottom, 6)
                .background(theme.backgroundColor)
            }

            Divider().overlay(theme.hairlineColor)

            List(articles, selection: Binding(
                get: { viewModel.selectedArticleID },
                set: { id in
                    if let article = articles.first(where: { $0.id == id }) {
                        viewModel.selectArticle(article)
                    }
                }
            )) { article in
                ArticleRowView(
                    article: article,
                    feed: viewModel.feed(for: article),
                    sourceTitle: viewModel.feedTitle(for: article),
                    theme: theme,
                    fontFamily: article.isRTL ? viewModel.hebrewFontFamily : viewModel.englishFontFamily
                )
                .tag(article.id)
                .listRowBackground(
                    viewModel.selectedArticleID == article.id
                        ? theme.secondaryBackgroundColor
                        : (viewModel.isHighlighted(article) ? theme.highlightTintColor : theme.backgroundColor)
                )
                .listRowSeparatorTint(theme.hairlineColor)
                .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                    Button(role: .destructive) {
                        viewModel.trashArticle(article)
                    } label: {
                        Label(article.trashedAt != nil ? "Delete" : "Trash", systemImage: "trash")
                    }
                }
                .swipeActions(edge: .leading, allowsFullSwipe: true) {
                    if article.trashedAt != nil {
                        Button {
                            viewModel.restoreArticle(article)
                        } label: {
                            Label("Restore", systemImage: "arrow.uturn.backward")
                        }
                        .tint(.green)
                    } else {
                        Button {
                            viewModel.toggleReadLater(article)
                        } label: {
                            Label(article.isReadLater ? "Remove" : "Read Later", systemImage: article.isReadLater ? "bookmark.slash" : "bookmark.fill")
                        }
                        .tint(theme.accentColor)
                    }
                }
                .contextMenu {
                    if article.trashedAt != nil {
                        Button("Restore from Trash") {
                            viewModel.restoreArticle(article)
                        }
                        Divider()
                        Button("Delete Permanently", role: .destructive) {
                            viewModel.permanentlyDeleteArticle(article)
                        }
                    } else {
                        Button(article.isRead ? "Mark as Unread" : "Mark as Read") {
                            viewModel.selectArticle(article)
                            viewModel.toggleReadSelected()
                        }
                        Button(article.isStarred ? "Remove Star" : "Star Story") {
                            viewModel.selectArticle(article)
                            viewModel.toggleStarSelected()
                        }
                        Button(article.isReadLater ? "Remove from Read Later" : "Save for Read Later") {
                            viewModel.toggleReadLater(article)
                        }
                        Divider()
                        Button("Move to Trash", role: .destructive) {
                            viewModel.trashArticle(article)
                        }
                    }
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .background(theme.backgroundColor)
        }
    }
}

private struct ArticleRowView: View {
    let article: Article
    let feed: Feed?
    let sourceTitle: String
    let theme: EditorialTheme
    let fontFamily: String

    private var direction: TextDirection { article.isRTL ? .rtl : .ltr }

    var body: some View {
        VStack(alignment: direction.horizontalAlignment, spacing: 6) {
            HStack(spacing: 6) {
                if !article.isRead && article.trashedAt == nil {
                    Circle()
                        .fill(theme.accentColor)
                        .frame(width: 6, height: 6)
                }
                PublicationLogoView(
                    feed: feed,
                    fallbackTitle: sourceTitle,
                    accentColor: theme.accentColor,
                    size: 14
                )
                Text(sourceTitle.uppercased())
                    .font(EditorialFont.metadata(10))
                    .tracking(0.8)
                    .foregroundStyle(theme.secondaryTextColor)
                    .lineLimit(1)

                Text(article.category.shortBadge)
                    .font(EditorialFont.metadata(8.5))
                    .tracking(0.5)
                    .foregroundStyle(theme.accentColor)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 1)
                    .background(theme.accentColor.opacity(0.12))
                    .clipShape(Capsule())

                Spacer()

                if article.isReadLater {
                    Image(systemName: "bookmark.fill")
                        .font(.system(size: 9.5))
                        .foregroundStyle(theme.accentColor)
                }

                Text(article.publishedAt, style: .relative)
                    .font(EditorialFont.metadata(10))
                    .foregroundStyle(theme.secondaryTextColor)
            }

            Text(direction.applyBidiIsolate(to: article.title))
                .font(EditorialFont.headline(size: 15, isRTL: article.isRTL, family: fontFamily))
                .foregroundStyle(article.isRead ? theme.secondaryTextColor : theme.primaryTextColor)
                .multilineTextAlignment(direction.textAlignment)
                .frame(maxWidth: .infinity, alignment: direction.frameAlignment)
                .lineLimit(3)

            if !article.summary.isEmpty {
                Text(direction.applyBidiIsolate(to: article.summary))
                    .font(EditorialFont.body(size: 12.5, isRTL: article.isRTL, family: fontFamily))
                    .foregroundStyle(theme.secondaryTextColor)
                    .multilineTextAlignment(direction.textAlignment)
                    .frame(maxWidth: .infinity, alignment: direction.frameAlignment)
                    .lineLimit(2)
            }
        }
        .padding(.vertical, 6)
        .environment(\.layoutDirection, direction.layoutDirection)
    }
}
