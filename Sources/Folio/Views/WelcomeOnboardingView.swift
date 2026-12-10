import SwiftUI

struct WelcomeOnboardingView: View {
    @ObservedObject var viewModel: ReaderViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var step: Int
    @State private var searchText: String = ""
    @State private var selectedIDs: Set<UUID> = []
    @State private var isSubscribing = false

    init(viewModel: ReaderViewModel, initialStep: Int = 0) {
        self.viewModel = viewModel
        self._step = State(initialValue: initialStep)
    }

    private var theme: EditorialTheme { viewModel.selectedTheme }

    private var filteredPublications: [PopularPublication] {
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return PopularPublication.catalog }
        return PopularPublication.catalog.filter {
            $0.name.lowercased().contains(q) || $0.subtitle.lowercased().contains(q)
        }
    }

    var body: some View {
        ZStack {
            theme.backgroundColor.ignoresSafeArea()
            PaperGrainOverlay(intensity: viewModel.paperGrain)

            if step == 0 {
                welcomeStep
            } else {
                publicationPickerStep
            }
        }
        .frame(width: 720, height: 600)
    }

    // MARK: - Step 1: Editorial Welcome Page (inspired by minimal-notebook)

    private var welcomeStep: some View {
        ScrollView {
            VStack(spacing: 24) {
                VStack(spacing: 12) {
                    FolioLogoView(size: 68)
                        .padding(.bottom, 4)

                    Text("FOLIO")
                        .font(EditorialFont.metadata(11))
                        .tracking(2.5)
                        .foregroundStyle(theme.accentColor)

                    Text("Your quiet daily edition.")
                        .font(EditorialFont.headline(size: 36, isRTL: false))
                        .foregroundStyle(theme.primaryTextColor)

                    Text("A minimalist, bilingual macOS RSS reader crafted like a classic print newspaper — zero accounts, local-first, and distraction-free.")
                        .font(EditorialFont.body(size: 15, isRTL: false))
                        .foregroundStyle(theme.secondaryTextColor)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 480)
                }
                .padding(.top, 28)

                HStack(spacing: 12) {
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            step = 1
                        }
                    } label: {
                        Text("Choose Your Publications")
                            .font(.system(size: 13, weight: .semibold))
                            .padding(.horizontal, 22)
                            .padding(.vertical, 10)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(theme.primaryTextColor)

                    Button("Start with Sample Edition") {
                        viewModel.completeOnboarding()
                        dismiss()
                    }
                    .buttonStyle(.plain)
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(theme.secondaryTextColor)
                }

                LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)], spacing: 14) {
                    featureCard(
                        icon: "textformat.alt",
                        title: "Bilingual RTL & LTR",
                        desc: "Automatically detects Hebrew and English per article and per paragraph for crisp, natural alignment."
                    )
                    featureCard(
                        icon: "doc.plaintext",
                        title: "Clutter-Free Full Text",
                        desc: "Press 'f' to strip ads, navbars, and popups from any link and read the clean story."
                    )
                    featureCard(
                        icon: "sparkles",
                        title: "Newsprint & Paper Grain",
                        desc: "Switch between Newsprint, Night Edition, and Sepia with adjustable analog paper grain."
                    )
                    featureCard(
                        icon: "square.and.arrow.down",
                        title: "Save to Local Folder",
                        desc: "Export any story with Cmd+S as formatted Markdown with YAML frontmatter or standalone HTML."
                    )
                    featureCard(
                        icon: "line.3.horizontal.decrease.circle",
                        title: "Keyword Rules & Search",
                        desc: "Highlight stories that matter and silently mute topics you want to skip."
                    )
                    featureCard(
                        icon: "keyboard",
                        title: "Keyboard-First",
                        desc: "Navigate with j / k, scroll with Space, toggle read with m, and enter Focus Mode with Shift+Cmd+F."
                    )
                }
                .padding(.horizontal, 36)
                .padding(.bottom, 28)
            }
        }
    }

    private func featureCard(icon: String, title: String, desc: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(theme.accentColor)
                Text(title)
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(theme.primaryTextColor)
            }
            Text(desc)
                .font(.system(size: 11.5))
                .lineSpacing(3)
                .foregroundStyle(theme.secondaryTextColor)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(theme.secondaryBackgroundColor.opacity(0.75))
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(theme.hairlineColor, lineWidth: 1))
    }

    // MARK: - Step 2: Spotify-style Circular Publication Picker

    private var publicationPickerStep: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Button {
                        withAnimation { step = 0 }
                    } label: {
                        Label("Back", systemImage: "chevron.left")
                            .font(.system(size: 12, weight: .medium))
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(theme.secondaryTextColor)

                    Spacer()

                    Button("Skip") {
                        viewModel.completeOnboarding()
                        dismiss()
                    }
                    .buttonStyle(.plain)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(theme.secondaryTextColor)
                }

                Text("Choose publications you follow.")
                    .font(EditorialFont.headline(size: 28, isRTL: false))
                    .foregroundStyle(theme.primaryTextColor)

                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(theme.secondaryTextColor)
                    TextField("Search newspapers, Israeli news, tech…", text: $searchText)
                        .textFieldStyle(.plain)
                        .font(.system(size: 13.5))
                        .foregroundStyle(theme.primaryTextColor)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 9)
                .background(theme.secondaryBackgroundColor)
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(theme.hairlineColor, lineWidth: 1))
            }
            .padding(.horizontal, 28)
            .padding(.top, 22)
            .padding(.bottom, 16)

            Divider().overlay(theme.hairlineColor)

            ScrollView {
                LazyVGrid(
                    columns: Array(repeating: GridItem(.flexible(), spacing: 18), count: 4),
                    spacing: 22
                ) {
                    ForEach(filteredPublications) { pub in
                        let isSubscribed = viewModel.subscribedFeed(for: pub) != nil
                        let isSelected = selectedIDs.contains(pub.id)
                        Button {
                            if isSubscribed {
                                viewModel.unsubscribe(from: pub)
                            } else if isSelected {
                                selectedIDs.remove(pub.id)
                            } else {
                                selectedIDs.insert(pub.id)
                            }
                        } label: {
                            VStack(spacing: 8) {
                                ZStack(alignment: .bottomTrailing) {
                                    Circle()
                                        .fill(pub.badgeColor)
                                        .frame(width: 96, height: 96)
                                        .overlay(
                                            Text(pub.monogram)
                                                .font(EditorialFont.headline(size: pub.monogram.count > 2 ? 22 : 34, isRTL: pub.isRTL))
                                                .foregroundStyle(.white)
                                        )
                                        .overlay(
                                            Circle()
                                                .stroke(
                                                    isSubscribed ? Color.green : (isSelected ? theme.accentColor : Color.clear),
                                                    lineWidth: 3.5
                                                )
                                                .padding(-4)
                                        )
                                        .shadow(color: .black.opacity(0.12), radius: 4, y: 2)

                                    if isSubscribed {
                                        Image(systemName: "checkmark.circle.fill")
                                            .font(.system(size: 22))
                                            .foregroundStyle(.green)
                                            .background(Circle().fill(theme.backgroundColor).padding(2))
                                    } else if isSelected {
                                        Image(systemName: "checkmark.circle.fill")
                                            .font(.system(size: 22))
                                            .foregroundStyle(theme.accentColor)
                                            .background(Circle().fill(theme.backgroundColor).padding(2))
                                    }
                                }

                                Text(pub.name)
                                    .font(.system(size: 12.5, weight: .semibold))
                                    .foregroundStyle(theme.primaryTextColor)
                                    .lineLimit(1)

                                if isSubscribed {
                                    Text("Subscribed · Tap to unsubscribe")
                                        .font(.system(size: 10, weight: .medium))
                                        .foregroundStyle(.green)
                                        .lineLimit(1)
                                } else {
                                    Text(pub.subtitle)
                                        .font(.system(size: 10.5))
                                        .foregroundStyle(theme.secondaryTextColor)
                                        .lineLimit(1)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(28)
            }

            Divider().overlay(theme.hairlineColor)

            HStack {
                let subscribedCount = PopularPublication.catalog.filter { viewModel.subscribedFeed(for: $0) != nil }.count
                Text(selectedIDs.isEmpty
                     ? "\(subscribedCount) subscribed · Select publications to add"
                     : "\(selectedIDs.count) selected to add · \(subscribedCount) subscribed")
                    .font(EditorialFont.metadata(12))
                    .foregroundStyle(theme.secondaryTextColor)

                Spacer()

                Button {
                    Task {
                        isSubscribing = true
                        let chosen = PopularPublication.catalog.filter { selectedIDs.contains($0.id) }
                        await viewModel.subscribeToPublications(chosen)
                        viewModel.completeOnboarding()
                        isSubscribing = false
                        dismiss()
                    }
                } label: {
                    HStack(spacing: 8) {
                        if isSubscribing {
                            ProgressView().controlSize(.small)
                        }
                        Text(isSubscribing ? "Subscribing…" : "Subscribe & Start Reading")
                            .font(.system(size: 13, weight: .semibold))
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 8)
                }
                .buttonStyle(.borderedProminent)
                .tint(theme.accentColor)
                .disabled(selectedIDs.isEmpty || isSubscribing)
            }
            .padding(.horizontal, 28)
            .padding(.vertical, 14)
            .background(theme.secondaryBackgroundColor.opacity(0.6))
        }
    }
}
