import Combine
import Foundation

@MainActor
final class LibraryStore: ObservableObject {
    @Published private(set) var records: [IPARecord] = []
    @Published var lastError: String?

    private let fileManager: FileManager
    private let libraryDirectory: URL
    private let indexURL: URL

    init(fileManager: FileManager = .default, rootDirectory: URL? = nil) {
        self.fileManager = fileManager
        let root = rootDirectory ?? fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("MjIpa", isDirectory: true)
        libraryDirectory = root.appendingPathComponent("Library", isDirectory: true)
        indexURL = root.appendingPathComponent("library.json")
        do {
            try fileManager.createDirectory(at: libraryDirectory, withIntermediateDirectories: true)
            if fileManager.fileExists(atPath: indexURL.path) {
                records = try JSONDecoder().decode([IPARecord].self, from: Data(contentsOf: indexURL))
                    .filter { fileManager.fileExists(atPath: libraryDirectory.appendingPathComponent($0.storedFilename).path) }
                    .sorted { $0.importedAt > $1.importedAt }
            }
        } catch {
            lastError = error.localizedDescription
        }
    }

    func fileURL(for record: IPARecord) -> URL { libraryDirectory.appendingPathComponent(record.storedFilename) }

    func importFiles(_ sourceURLs: [URL]) async throws {
        for source in sourceURLs {
            let hasScope = source.startAccessingSecurityScopedResource()
            defer { if hasScope { source.stopAccessingSecurityScopedResource() } }
            let dir = libraryDirectory
            let fm = fileManager
            let record = try await Task.detached(priority: .userInitiated) {
                try Self.copyAndInspect(source, into: dir, fileManager: fm)
            }.value
            records.insert(record, at: 0)
            try persist()
        }
    }

    func delete(_ record: IPARecord) throws {
        let url = fileURL(for: record)
        if fileManager.fileExists(atPath: url.path) { try fileManager.removeItem(at: url) }
        records.removeAll { $0.id == record.id }
        try persist()
    }

    func verify(_ record: IPARecord) async throws -> Bool {
        let url = fileURL(for: record)
        let expected = record.sha256
        return try await Task.detached(priority: .userInitiated) { try FileHasher.sha256(of: url) == expected }.value
    }

    private func persist() throws {
        let data = try JSONEncoder().encode(records)
        try data.write(to: indexURL, options: .atomic)
    }

    private nonisolated static func copyAndInspect(_ source: URL, into directory: URL, fileManager: FileManager) throws -> IPARecord {
        let originalName = source.lastPathComponent.isEmpty ? "Imported.ipa" : source.lastPathComponent
        let safeName = originalName.replacingOccurrences(of: "/", with: "_")
        let destination = directory.appendingPathComponent("\(UUID().uuidString)-\(safeName)")
        do {
            try fileManager.copyItem(at: source, to: destination)
            let attributes = try fileManager.attributesOfItem(atPath: destination.path)
            let size = (attributes[.size] as? NSNumber)?.int64Value ?? 0
            let hash = try FileHasher.sha256(of: destination)
            let metadata: IPAAppMetadata?
            let inspectionError: String?
            do {
                metadata = try IPAArchiveInspector.inspect(destination)
                inspectionError = nil
            } catch {
                metadata = nil
                inspectionError = error.localizedDescription
            }
            return IPARecord(id: UUID(), storedFilename: destination.lastPathComponent, originalFilename: originalName, importedAt: Date(), byteCount: size, sha256: hash, metadata: metadata, inspectionError: inspectionError)
        } catch {
            try? fileManager.removeItem(at: destination)
            throw error
        }
    }
}
