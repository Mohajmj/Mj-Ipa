import Foundation
import Testing
@testable import MjIpa

struct IPAAppMetadataTests {
    @Test func parsesRequiredBundleValuesAndDeviceFamilies() throws {
        let plist: [String: Any] = [
            "CFBundleIdentifier": "com.example.demo", "CFBundleDisplayName": "Demo",
            "CFBundleShortVersionString": "2.4", "CFBundleVersion": "42",
            "MinimumOSVersion": "17.0", "UIDeviceFamily": [1, 2], "CFBundleExecutable": "DemoExec"
        ]
        let data = try PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0)
        let metadata = try IPAAppMetadata.parse(data)
        #expect(metadata.bundleIdentifier == "com.example.demo")
        #expect(metadata.appName == "Demo")
        #expect(metadata.version == "2.4")
        #expect(metadata.buildNumber == "42")
        #expect(metadata.minimumOSVersion == "17.0")
        #expect(metadata.supportedDevices == ["iPhone", "iPad"])
        #expect(metadata.executableName == "DemoExec")
    }

    @Test func rejectsNonDictionaryPropertyList() throws {
        let data = try PropertyListSerialization.data(fromPropertyList: ["not", "a", "dictionary"], format: .xml, options: 0)
        #expect(throws: IPAProcessingError.self) { try IPAAppMetadata.parse(data) }
    }
}
