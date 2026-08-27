import SwiftUI
import PhotosUI
import UniformTypeIdentifiers

struct ProfileView: View {
    @State private var viewModel = ProfileViewModel()
    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var isDocumentPickerPresented = false

    // MARK: - Body

    var body: some View {
        Group {
            switch viewModel.state {
            case .idle, .loading:
                LoadingView(message: "Loading profile...")
            case .loaded, .empty:
                form
            case .error(let error):
                ErrorView(message: error.userMessage) {
                    Task { await viewModel.loadProfile() }
                }
            }
        }
        .navigationTitle("Profile")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Log Out", role: .destructive) {
                    viewModel.confirmLogout()
                }
            }
        }
        .task {
            if case .idle = viewModel.state {
                await viewModel.loadProfile()
            }
        }
        .toast($viewModel.toast)
        .alert(
            viewModel.alert?.title ?? "",
            isPresented: isAlertPresented,
            presenting: viewModel.alert,
            actions: alertActions,
            message: alertMessage
        )
        .onChange(of: selectedPhotoItem) { _, newItem in
            handlePickedPhoto(newItem)
        }
        .fileImporter(
            isPresented: $isDocumentPickerPresented,
            allowedContentTypes: [.pdf, .plainText, .item],
            allowsMultipleSelection: false
        ) { result in
            handlePickedDocument(result)
        }
    }

    // MARK: - Subviews

    private var form: some View {
        Form {
            Section("Profile") {
                CustomTextField(title: "Name", text: $viewModel.name)
                CustomTextField(title: "Bio", text: $viewModel.bio)
            }

            Section("Photo & Documents") {
                PhotosPicker("Choose Photo", selection: $selectedPhotoItem, matching: .images)
                Button("Attach Document") {
                    isDocumentPickerPresented = true
                }
                if viewModel.isUploading {
                    ProgressView(value: viewModel.uploadProgress) {
                        Text("Uploading...")
                    }
                }
            }

            Section {
                CommonButton(title: "Save Changes", isLoading: viewModel.isSaving) {
                    Task { await viewModel.saveProfile() }
                }
                .listRowInsets(EdgeInsets())
                .padding(.vertical, 4)
            }
        }
    }

    // MARK: - Alert

    private var isAlertPresented: Binding<Bool> {
        Binding(
            get: { viewModel.alert != nil },
            set: { isPresented in if !isPresented { viewModel.alert = nil } }
        )
    }

    @ViewBuilder
    private func alertActions(_ alert: AlertMessage) -> some View {
        if let cancelTitle = alert.cancelTitle {
            Button(cancelTitle, role: .cancel) {}
        }
        Button(alert.confirmTitle, role: alert.isDestructive ? .destructive : nil) {
            alert.onConfirm?()
        }
    }

    private func alertMessage(_ alert: AlertMessage) -> some View {
        Text(alert.message)
    }

    // MARK: - Media Picking

    private func handlePickedPhoto(_ item: PhotosPickerItem?) {
        Task {
            guard let item, let data = try? await item.loadTransferable(type: Data.self) else { return }
            let file = MultipartFile(data: data, name: "image", fileName: "profile.jpg", mimeType: "image/jpeg")
            await viewModel.uploadMedia([file])
            selectedPhotoItem = nil
        }
    }

    private func handlePickedDocument(_ result: Result<[URL], Error>) {
        guard case .success(let urls) = result, let url = urls.first else { return }
        Task {
            guard url.startAccessingSecurityScopedResource() else { return }
            defer { url.stopAccessingSecurityScopedResource() }
            guard let file = try? MultipartFile.url(url, name: "document") else { return }
            await viewModel.uploadMedia([file])
        }
    }
}

#Preview {
    NavigationStack {
        ProfileView()
    }
}
