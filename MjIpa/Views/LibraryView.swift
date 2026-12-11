import SwiftUI

struct LibraryView: View {
    @ObservedObject var library: LibraryStore
    @Binding var showImporter: Bool
    @State private var pendingDeletion: IPARecord?

    var body: some View {
        ZStack {
            AppTheme.background.ignoresSafeArea()
            if library.records.isEmpty {
                ContentUnavailableView {
                    Label("library.emptyTitle", systemImage: "archivebox")
                } description: { Text("library.emptyBody") } actions: {
                    Button("action.import") { showImporter = true }.buttonStyle(.borderedProminent)
                }
            } else {
                List {
                    ForEach(library.records) { record in
                        NavigationLink {
                            IPAInspectorView(record: record, library: library)
                        } label: {
                            LibraryRow(record: record)
                        }
                        .listRowBackground(AppTheme.surface)
                        .swipeActions {
                            Button(role: .destructive) { pendingDeletion = record } label: { Label("action.delete", systemImage: "trash") }
                        }
                    }
                }
                .scrollContentBackground(.hidden)
            }
        }
        .navigationTitle("tab.library")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) { Button { showImporter = true } label: { Image(systemName: "plus") } }
        }
        .confirmationDialog("delete.title", isPresented: Binding(get: { pendingDeletion != nil }, set: { if !$0 { pendingDeletion = nil } }), titleVisibility: .visible) {
            Button("action.delete", role: .destructive) {
                if let record = pendingDeletion { do { try library.delete(record) } catch { library.lastError = error.localizedDescription } }
                pendingDeletion = nil
            }
            Button("action.cancel", role: .cancel) { pendingDeletion = nil }
        } message: { Text("delete.message") }
    }
}

private struct LibraryRow: View {
    let record: IPARecord
    var body: some View {
        HStack(spacing: 13) {
            Image(systemName: record.metadata == nil ? "doc.zipper" : "app.fill")
                .font(.title3).foregroundStyle(AppTheme.gradient).frame(width: 44, height: 44).background(AppTheme.background, in: RoundedRectangle(cornerRadius: 13))
            VStack(alignment: .leading, spacing: 4) {
                Text(record.metadata?.appName ?? record.originalFilename).font(.headline).lineLimit(1)
                Text(record.metadata?.bundleIdentifier ?? record.formattedSize).font(.caption).foregroundStyle(AppTheme.muted).lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 5)
    }
}
