import SwiftUI
import UIKit

struct IPAInspectorView: View {
    let record: IPARecord
    @ObservedObject var library: LibraryStore
    @State private var shareURL: URL?
    @State private var verificationText: String?
    @State private var isVerifying = false

    private var importedDateText: String {
        record.importedAt.formatted(date: .abbreviated, time: .shortened)
    }

    var body: some View {
        ZStack {
            AppTheme.background.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    SurfaceCard {
                        VStack(alignment: .leading, spacing: 10) {
                            Image(systemName: "app.fill").font(.largeTitle).foregroundStyle(AppTheme.gradient)
                            Text(record.metadata?.appName ?? record.originalFilename).font(.title2.bold()).textSelection(.enabled)
                            if let metadata = record.metadata { Text(metadata.bundleIdentifier ?? "—").font(.subheadline.monospaced()).foregroundStyle(AppTheme.muted).textSelection(.enabled) }
                            else { Label("inspector.unavailableMetadata", systemImage: "exclamationmark.triangle.fill").font(.subheadline).foregroundStyle(.orange) }
                        }
                    }
                    if let metadata = record.metadata {
                        SurfaceCard {
                            VStack(spacing: 0) {
                                MetadataRow(title: "metadata.version", value: metadata.version)
                                MetadataRow(title: "metadata.build", value: metadata.buildNumber)
                                MetadataRow(title: "metadata.minimumOS", value: metadata.minimumOSVersion)
                                MetadataRow(title: "metadata.executable", value: metadata.executableName)
                                MetadataRow(title: "metadata.devices", value: metadata.supportedDevices.isEmpty ? nil : metadata.supportedDevices.joined(separator: ", "))
                            }
                        }
                    } else if let error = record.inspectionError {
                        SurfaceCard { Text(error).font(.footnote).foregroundStyle(.orange).textSelection(.enabled) }
                    }
                    SurfaceCard {
                        VStack(alignment: .leading, spacing: 12) {
                            MetadataRow(title: "metadata.filename", value: record.originalFilename)
                            MetadataRow(title: "metadata.size", value: record.formattedSize)
                            MetadataRow(title: "metadata.imported", value: importedDateText)
                            VStack(alignment: .leading, spacing: 5) {
                                Text("metadata.sha256").font(.caption).foregroundStyle(AppTheme.muted)
                                Text(record.sha256).font(.system(.caption, design: .monospaced)).textSelection(.enabled).foregroundStyle(.white)
                            }
                        }
                    }
                    if let verificationText { Label(verificationText, systemImage: verificationText == NSLocalizedString("verify.match", comment: "") ? "checkmark.seal.fill" : "exclamationmark.triangle.fill").font(.subheadline).foregroundStyle(verificationText == NSLocalizedString("verify.match", comment: "") ? .green : .orange) }
                    Button {
                        isVerifying = true
                        Task {
                            do { verificationText = try await library.verify(record) ? NSLocalizedString("verify.match", comment: "") : NSLocalizedString("verify.mismatch", comment: "") }
                            catch { verificationText = error.localizedDescription }
                            isVerifying = false
                        }
                    } label: {
                        Label(isVerifying ? "verify.running" : "verify.button", systemImage: "checkmark.shield")
                            .frame(maxWidth: .infinity).padding(14).background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 16))
                    }
                    .disabled(isVerifying)
                    Button {
                        Task {
                            do {
                                guard try await library.verify(record) else { throw ExportError.hashMismatch }
                                shareURL = library.fileURL(for: record)
                            } catch { library.lastError = error.localizedDescription }
                        }
                    } label: {
                        Label("action.export", systemImage: "square.and.arrow.up")
                            .font(.headline).foregroundStyle(.white).frame(maxWidth: .infinity).padding(16).background(AppTheme.gradient, in: RoundedRectangle(cornerRadius: 17))
                    }
                }
                .padding(18)
            }
        }
        .navigationTitle("inspector.title")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: Binding(get: { shareURL.map(ShareItem.init(url:)) }, set: { shareURL = $0?.url })) { item in ActivityShareSheet(url: item.url) }
    }
}

private enum ExportError: LocalizedError {
    case hashMismatch
    var errorDescription: String? { NSLocalizedString("verify.mismatch", comment: "Export integrity check failed") }
}

private struct ShareItem: Identifiable {
    let url: URL
    var id: String { url.absoluteString }
}

private struct MetadataRow: View {
    let title: LocalizedStringKey
    let value: String?
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text(title).font(.caption).foregroundStyle(AppTheme.muted)
            Spacer(minLength: 8)
            Text(value ?? "—").font(.subheadline).multilineTextAlignment(.trailing).textSelection(.enabled)
        }
        .padding(.vertical, 7)
    }
}

private struct ActivityShareSheet: UIViewControllerRepresentable {
    let url: URL
    func makeUIViewController(context: Context) -> UIActivityViewController { UIActivityViewController(activityItems: [url], applicationActivities: nil) }
    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}
