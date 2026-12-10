import SwiftUI
import AppKit

@main
struct FolioApp: App {
    @StateObject private var viewModel = ReaderViewModel()
    @Environment(\.openWindow) private var openWindow

    init() {
        NSApplication.shared.setActivationPolicy(.regular)
        NSApplication.shared.activate(ignoringOtherApps: true)
    }

    var body: some Scene {
        WindowGroup {
            ContentView(viewModel: viewModel)
                .preferredColorScheme(viewModel.selectedTheme.colorScheme)
                .frame(minWidth: 960, minHeight: 620)
        }
        .commands {
            CommandGroup(replacing: .appInfo) {
                Button("About Folio") {
                    openWindow(id: "about")
                }
            }
            CommandGroup(after: .saveItem) {
                Button("Save Article to Folder") {
                    viewModel.saveSelectedArticleToDisk()
                }
                .keyboardShortcut("s", modifiers: .command)
                .disabled(viewModel.selectedArticle == nil)
            }
            CommandGroup(after: .toolbar) {
                Button(viewModel.isFocusMode ? "Exit Focus Mode" : "Enter Focus Mode") {
                    viewModel.toggleFocusMode()
                }
                .keyboardShortcut("f", modifiers: [.command, .shift])
            }
            CommandGroup(replacing: .help) {
                Button("Folio Help & Guide") {
                    openWindow(id: "help")
                }
                .keyboardShortcut("?", modifiers: .command)

                Button("Browse Popular Publications…") {
                    viewModel.showingOnboarding = true
                }

                Divider()

                if let url = URL(string: "https://github.com/lahavm/Folio") {
                    Link("Folio on GitHub", destination: url)
                }
            }
        }

        Window("About Folio", id: "about") {
            AboutFolioView(viewModel: viewModel)
                .preferredColorScheme(viewModel.selectedTheme.colorScheme)
        }
        .windowResizability(.contentSize)

        Window("Folio Help", id: "help") {
            HelpFolioView(viewModel: viewModel)
                .preferredColorScheme(viewModel.selectedTheme.colorScheme)
        }
        .windowResizability(.contentSize)

        Settings {
            SettingsView(viewModel: viewModel)
        }
    }
}
