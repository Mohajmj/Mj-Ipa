import SwiftUI
import UniformTypeIdentifiers

struct MainTabView: View {
    @ObservedObject var library: LibraryStore
    @State private var showImporter = false

    var body: some View {
        TabView {
            NavigationStack { DeviceSourceView() }
                .tabItem { Label("tab.device", systemImage: "iphone.gen3") }
            NavigationStack { AppleAccountSourceView() }
                .tabItem { Label("tab.account", systemImage: "person.crop.circle") }
            NavigationStack { LibraryView(library: library, showImporter: $showImporter) }
                .tabItem { Label("tab.library", systemImage: "archivebox.fill") }
        }
        .tint(AppTheme.blue)
        .fileImporter(isPresented: $showImporter, allowedContentTypes: [UTType(filenameExtension: "ipa") ?? .data], allowsMultipleSelection: true) { result in
            switch result {
            case .success(let urls):
                Task {
                    do { try await library.importFiles(urls) }
                    catch { library.lastError = error.localizedDescription }
                }
            case .failure(let error): library.lastError = error.localizedDescription
            }
        }
        .alert("error.title", isPresented: Binding(get: { library.lastError != nil }, set: { if !$0 { library.lastError = nil } })) {
            Button("action.ok", role: .cancel) { library.lastError = nil }
        } message: { Text(library.lastError ?? "") }
    }
}
