import Foundation
import Testing
@testable import MjIpa

struct FileHasherTests {
    @Test func calculatesKnownSHA256Digest() throws {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: file) }
        try Data("abc".utf8).write(to: file)
        #expect(try FileHasher.sha256(of: file, chunkSize: 2) == "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad")
    }
}
