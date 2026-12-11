import Foundation
import Testing
@testable import MjIpa

@MainActor
struct LibraryStoreTests {
    @Test func importsDuplicateFilenamesVerifiesAndDeletes() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        let firstFolder = root.appendingPathComponent("one", isDirectory: true)
        let secondFolder = root.appendingPathComponent("two", isDirectory: true)
        try FileManager.default.createDirectory(at: firstFolder, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: secondFolder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let first = firstFolder.appendingPathComponent("same.ipa")
        let second = secondFolder.appendingPathComponent("same.ipa")
        try Data("first archive".utf8).write(to: first)
        try Data("second archive".utf8).write(to: second)
        let store = LibraryStore(rootDirectory: root.appendingPathComponent("store"))
        try await store.importFiles([first, second])
        #expect(store.records.count == 2)
        #expect(store.records[0].storedFilename != store.records[1].storedFilename)
        let verified = try await store.verify(store.records[0])
        #expect(verified)
        #expect(store.records.allSatisfy { $0.inspectionError != nil })
        let deleted = store.records[0]
        try store.delete(deleted)
        #expect(store.records.count == 1)
        #expect(!FileManager.default.fileExists(atPath: store.fileURL(for: deleted).path))
    }
}
