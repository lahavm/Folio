import SwiftUI

struct ContentView: View {
    @ObservedObject var viewModel: ReaderViewModel
    @State private var showingAddFeed = false
    @State private var onboardingInitialStep = 0

    var body: some View {
        ZStack {
            if viewModel.isFocusMode {
                ArticleReaderView(viewModel: viewModel)
                    .background(viewModel.selectedTheme.backgroundColor)
                    .tint(viewModel.selectedTheme.accentColor)
            } else {
                NavigationSplitView(columnVisibility: $viewModel.columnVisibility) {
                    SidebarView(
                        viewModel: viewModel,
                        showingAddFeed: $showingAddFeed,
                        onBrowsePublications: {
                            onboardingInitialStep = 1
                            viewModel.showingOnboarding = true
                        }
                    )
                    .navigationSplitViewColumnWidth(min: 200, ideal: 230, max: 280)
                } content: {
                    ArticleListView(viewModel: viewModel)
                        .navigationSplitViewColumnWidth(min: 280, ideal: 340, max: 440)
                } detail: {
                    ArticleReaderView(viewModel: viewModel)
                }
                .background(viewModel.selectedTheme.backgroundColor)
                .tint(viewModel.selectedTheme.accentColor)
            }

            PaperGrainOverlay(intensity: viewModel.paperGrain)
        }
        .searchable(text: $viewModel.searchQuery, prompt: "Search headlines & articles")
        .sheet(isPresented: $showingAddFeed) {
            AddFeedSheet(viewModel: viewModel)
        }
        .sheet(isPresented: $viewModel.showingOnboarding) {
            WelcomeOnboardingView(viewModel: viewModel, initialStep: onboardingInitialStep)
        }
        .alert("Notice", isPresented: Binding(
            get: { viewModel.errorMessage != nil },
            set: { if !$0 { viewModel.errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
        .focusable()
        .focusEffectDisabled()
        .onKeyPress(characters: CharacterSet(charactersIn: "jkmfshilxa ")) { press in
            handleKeyboardShortcut(press.characters)
        }
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                Button {
                    onboardingInitialStep = 1
                    viewModel.showingOnboarding = true
                } label: {
                    Label("Discover", systemImage: "newspaper")
                }
                .help("Browse & manage popular publications")

                Picker(selection: $viewModel.selectedTheme) {
                    ForEach(EditorialTheme.allCases) { theme in
                        Text(theme.displayName).tag(theme)
                    }
                } label: {
                    Label("Theme", systemImage: "paintpalette")
                }
                .pickerStyle(.menu)
                .help("Reading Theme")

                Button {
                    Task { await viewModel.refreshAllFeeds() }
                } label: {
                    if viewModel.isRefreshing {
                        ProgressView().controlSize(.small)
                    } else {
                        Label("Refresh", systemImage: "arrow.clockwise")
                    }
                }
                .help("Refresh all feeds")

                Button {
                    viewModel.toggleFocusMode()
                } label: {
                    Label("Focus Mode", systemImage: viewModel.isFocusMode ? "arrow.down.right.and.arrow.up.left" : "arrow.up.left.and.arrow.down.right")
                }
                .help("Toggle Focus Mode (Shift+Cmd+F)")
            }
        }
    }

    private func handleKeyboardShortcut(_ chars: String) -> KeyPress.Result {
        switch chars {
        case "j":
            viewModel.navigateArticles(offset: 1)
            return .handled
        case "k":
            viewModel.navigateArticles(offset: -1)
            return .handled
        case "m":
            viewModel.toggleReadSelected()
            return .handled
        case "l":
            viewModel.toggleReadLaterSelected()
            return .handled
        case "f":
            Task { await viewModel.fetchFullTextForSelected() }
            return .handled
        case "s":
            viewModel.saveSelectedArticleToDisk()
            return .handled
        case "h":
            viewModel.highlightSelectedTextOrToggleMarker()
            return .handled
        case "i":
            viewModel.toggleTextOnlyMode()
            return .handled
        case "a":
            viewModel.toggleAISummaryForSelected()
            return .handled
        case "x":
            viewModel.trashSelectedArticle()
            return .handled
        case " ":
            viewModel.scrollRequestTrigger += 1
            return .handled
        default:
            return .ignored
        }
    }
}
