import Foundation
import CryptoKit
import ZIPFoundation
import Testing
@testable import MjIpaCore

struct IPAValidatorTests {
    @Test func validatesStructureMetadataHashesAndMachO() throws {
        let ipa = try makeIPA(bundleID: "org.test.sample", executable: "Sample")
        defer { try? FileManager.default.removeItem(at: ipa.deletingLastPathComponent()) }
        let report = IPAValidator.validate(ipa)
        #expect(report.state == .complete)
        #expect(report.app?.bundleIdentifier == "org.test.sample")
        #expect(report.app?.executableName == "Sample")
        let resourceHash = SHA256.hash(data: Data("fixture resource".utf8)).map { String(format: "%02x", $0) }.joined()
        #expect(report.memberSHA256["Payload/Sample.app/Resources/data.txt"] == resourceHash)
        #expect(report.machOEntries.count == 1)
        #expect(report.machOEntries[0].report.slices[0].cryptid == 0)
        #expect(report.verifiedEntryCount == report.archiveEntryCount)
    }

    @Test func rejectsMissingExecutableAndMalformedInfoPlist() throws {
        let ipa = try makeIPA(bundleID: "org.test.sample", executable: "Missing", includeExecutable: false)
        defer { try? FileManager.default.removeItem(at: ipa.deletingLastPathComponent()) }
        #expect(IPAValidator.validate(ipa).state == .failed)

        let malformed = try makeIPA(bundleID: "org.test.sample", executable: "Sample", malformedInfoPlist: true)
        defer { try? FileManager.default.removeItem(at: malformed.deletingLastPathComponent()) }
        #expect(IPAValidator.validate(malformed).state == .failed)
    }

    @Test func rejectsNonZipInput() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let file = folder.appendingPathComponent("bad.ipa")
        try Data("not a zip".utf8).write(to: file)
        #expect(IPAValidator.validate(file).state == .failed)
    }

    @Test func sourceManagerValidatesProvenanceAndExpectedBundleID() async throws {
        let ipa = try makeIPA(bundleID: "org.test.sample", executable: "Sample")
        defer { try? FileManager.default.removeItem(at: ipa.deletingLastPathComponent()) }
        let source = FixtureSource(url: ipa, expectedBundleIdentifier: "org.test.sample")
        let engine = ExtractionEngine(sources: [source])

        let (_, matching) = try await engine.acquireAndValidate(from: .installedDeviceBundle, identifier: "org.test.sample")
        #expect(matching.state == .complete)

        let mismatchEngine = ExtractionEngine(sources: [FixtureSource(url: ipa, expectedBundleIdentifier: "org.other.app")])
        let (_, mismatch) = try await mismatchEngine.acquireAndValidate(from: .installedDeviceBundle, identifier: "org.test.sample")
        #expect(mismatch.state == .failed)
        #expect(mismatch.issues.contains("Bundle identifier does not match the source record"))
    }

    @Test func sourceManagerDoesNotAdvertiseMissingProviders() async throws {
        let engine = ExtractionEngine()
        #expect(!engine.isRegistered(.installedDeviceBundle))
        #expect(!engine.isRegistered(.appleAccountDownload))
        await #expect(throws: ExtractionSourceError.sourceUnavailable(.installedDeviceBundle)) {
            try await engine.acquireAndValidate(from: .installedDeviceBundle, identifier: "org.test.sample")
        }
        await #expect(throws: ExtractionSourceError.sourceUnavailable(.appleAccountDownload)) {
            try await engine.acquireAndValidate(from: .appleAccountDownload, identifier: "org.test.sample")
        }
    }

    private func makeIPA(bundleID: String, executable: String, includeExecutable: Bool = true,
                         malformedInfoPlist: Bool = false) throws -> URL {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let plist = folder.appendingPathComponent("Info.plist")
        let values: [String: Any] = ["CFBundleIdentifier": bundleID, "CFBundleName": "Sample", "CFBundleExecutable": executable, "CFBundleVersion": "1"]
        let plistData = malformedInfoPlist
            ? Data("not a property list".utf8)
            : try PropertyListSerialization.data(fromPropertyList: values, format: .xml, options: 0)
        try plistData.write(to: plist)
        let resource = folder.appendingPathComponent("data.txt")
        try Data("fixture resource".utf8).write(to: resource)
        let binary = folder.appendingPathComponent("binary")
        try thinMachO().write(to: binary)
        let ipa = folder.appendingPathComponent("fixture.ipa")
        let archive = try Archive(url: ipa, accessMode: .create)
        try archive.addEntry(with: "Payload/Sample.app/Info.plist", fileURL: plist)
        try archive.addEntry(with: "Payload/Sample.app/Resources/data.txt", fileURL: resource)
        if includeExecutable {
            try archive.addEntry(with: "Payload/Sample.app/\(executable)", fileURL: binary)
        }
        return ipa
    }

    private func thinMachO() -> Data {
        var bytes = Data(repeating: 0, count: 64)
        bytes.replaceSubrange(0..<4, with: [0xcf, 0xfa, 0xed, 0xfe])
        put32(0x0100_000c, into: &bytes, at: 4)
        put32(2, into: &bytes, at: 12)
        put32(1, into: &bytes, at: 16)
        put32(24, into: &bytes, at: 20)
        put32(0x2c, into: &bytes, at: 32)
        put32(24, into: &bytes, at: 36)
        put32(56, into: &bytes, at: 40)
        put32(8, into: &bytes, at: 44)
        put32(0, into: &bytes, at: 48)
        return bytes
    }

    private func put32(_ value: UInt32, into data: inout Data, at offset: Int) {
        let bytes = (0..<4).map { UInt8((value >> UInt32($0 * 8)) & 0xff) }
        data.replaceSubrange(offset..<offset + 4, with: bytes)
    }

    private struct FixtureSource: ExtractionSource {
        let url: URL
        let expectedBundleIdentifier: String?
        var kind: ExtractionSourceKind { .installedDeviceBundle }

        func acquire(identifier: String) async throws -> AcquiredIPA {
            AcquiredIPA(url: url, source: kind, expectedBundleIdentifier: expectedBundleIdentifier, provenance: "synthetic test fixture")
        }
    }
}
