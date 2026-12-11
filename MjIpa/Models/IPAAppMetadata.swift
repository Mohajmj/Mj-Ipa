import Foundation

struct IPAAppMetadata: Codable, Equatable {
    let bundleIdentifier: String?
    let appName: String?
    let version: String?
    let buildNumber: String?
    let minimumOSVersion: String?
    let supportedDevices: [String]
    let executableName: String?

    static func parse(_ data: Data) throws -> IPAAppMetadata {
        let value = try PropertyListSerialization.propertyList(from: data, options: [], format: nil)
        guard let plist = value as? [String: Any] else { throw IPAProcessingError.invalidInfoPlist }

        let families = (plist["UIDeviceFamily"] as? [NSNumber] ?? []).map { number in
            switch number.intValue {
            case 1: "iPhone"
            case 2: "iPad"
            case 3: "Apple TV"
            case 4: "Apple Watch"
            case 6: "Mac Catalyst"
            case 7: "Apple Vision"
            default: "Device family \(number.intValue)"
            }
        }
        return IPAAppMetadata(
            bundleIdentifier: plist["CFBundleIdentifier"] as? String,
            appName: (plist["CFBundleDisplayName"] as? String) ?? (plist["CFBundleName"] as? String),
            version: plist["CFBundleShortVersionString"] as? String,
            buildNumber: plist["CFBundleVersion"] as? String,
            minimumOSVersion: plist["MinimumOSVersion"] as? String,
            supportedDevices: families,
            executableName: plist["CFBundleExecutable"] as? String
        )
    }
}

enum IPAProcessingError: LocalizedError {
    case invalidInfoPlist
    case missingAppBundle
    case infoPlistTooLarge
    case malformedArchive(String)

    var errorDescription: String? {
        switch self {
        case .invalidInfoPlist: NSLocalizedString("error.invalidPlist", comment: "Invalid Info.plist")
        case .missingAppBundle: NSLocalizedString("error.missingApp", comment: "Missing Payload app bundle")
        case .infoPlistTooLarge: NSLocalizedString("error.plistTooLarge", comment: "Info.plist exceeds the inspection limit")
        case .malformedArchive(let detail): String(format: NSLocalizedString("error.archive", comment: "Malformed IPA archive"), detail)
        }
    }
}
