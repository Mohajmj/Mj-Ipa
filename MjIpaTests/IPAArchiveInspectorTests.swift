import Foundation
import ZIPFoundation
import Testing
@testable import MjIpa

struct IPAArchiveInspectorTests {
    @Test func findsPayloadAppAndReadsItsInfoPlist() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let plistURL = root.appendingPathComponent("Info.plist")
        let plist: [String: Any] = ["CFBundleIdentifier": "org.test.archive", "CFBundleName": "Archive Test", "CFBundleVersion": "7"]
        let data = try PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0)
        try data.write(to: plistURL)
        let archiveURL = root.appendingPathComponent("fixture.ipa")
        let archive = try Archive(url: archiveURL, accessMode: .create)
        try archive.addEntry(with: "Payload/Fixture.app/Info.plist", fileURL: plistURL)
        let result = try IPAArchiveInspector.inspect(archiveURL)
        #expect(result.bundleIdentifier == "org.test.archive")
        #expect(result.appName == "Archive Test")
        #expect(result.buildNumber == "7")
    }

    @Test func rejectsArchiveWithoutPayloadApp() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let content = root.appendingPathComponent("readme.txt")
        try Data("not an app".utf8).write(to: content)
        let archiveURL = root.appendingPathComponent("missing-app.ipa")
        let archive = try Archive(url: archiveURL, accessMode: .create)
        try archive.addEntry(with: "readme.txt", fileURL: content)
        #expect(throws: IPAProcessingError.self) { try IPAArchiveInspector.inspect(archiveURL) }
    }
}
