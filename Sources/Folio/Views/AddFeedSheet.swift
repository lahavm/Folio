import SwiftUI

struct AddFeedSheet: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var viewModel: ReaderViewModel

    @State private var urlInput: String = ""
    @State private var selectedFolder: Folder?
    @State private var newFolderName: String = ""
    @State private var isLoading = false
    @State private var errorText: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Add Subscription")
                .font(EditorialFont.headline(size: 18, isRTL: false))

            TextField("Website or Feed URL (e.g. ynet.co.il)", text: $urlInput)
                .textFieldStyle(.roundedBorder)

            Picker("Folder", selection: $selectedFolder) {
                Text("None").tag(Folder?.none)
                ForEach(viewModel.folders) { folder in
                    Text(folder.name).tag(Folder?.some(folder))
                }
            }

            TextField("Or create new folder (optional)", text: $newFolderName)
                .textFieldStyle(.roundedBorder)

            if let errorText {
                Text(errorText)
                    .font(.caption)
                    .foregroundStyle(.red)
            }

            HStack {
                Spacer()
                Button("Cancel") { dismiss() }
                Button("Subscribe") {
                    Task { await subscribe() }
                }
                .buttonStyle(.borderedProminent)
                .disabled(urlInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isLoading)
            }
        }
        .padding(24)
        .frame(width: 420)
    }

    private func subscribe() async {
        isLoading = true
        errorText = nil
        defer { isLoading = false }

        var folder = selectedFolder
        let trimmedFolder = newFolderName.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedFolder.isEmpty {
            folder = viewModel.createFolder(name: trimmedFolder)
        }

        do {
            try await viewModel.addFeed(urlString: urlInput, folder: folder)
            dismiss()
        } catch {
            errorText = error.localizedDescription
        }
    }
}
