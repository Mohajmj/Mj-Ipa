import CryptoKit
import Foundation
import ZIPFoundation

public struct IPAAppSummary: Equatable, Sendable {
    public let bundleIdentifier: String
    public let appName: String?
    public let version: String?
    public let buildNumber: String?
    public let executableName: String
}

public struct IPAMachOEntry: Equatable, Sendable {
    public let path: String
    public let report: MachOReport
}

public struct IPAValidationReport: Equatable, Sendable {
    public enum State: String, Sendable { case complete, partial, failed }
    public let state: State
    public let app: IPAAppSummary?
    public let archiveEntryCount: Int
    public let verifiedEntryCount: Int
    public let memberSHA256: [String: String]
    public let machOEntries: [IPAMachOEntry]
    public let issues: [String]
}

/// Validates ZIP structure, app metadata, member CRCs and Mach-O headers without changing the IPA.
public enum IPAValidator {
    public static let maximumInfoPlistSize = 2 * 1_024 * 1_024
    private static let maxEntryCount = 100_000

    public static func validate(_ url: URL) -> IPAValidationReport {
        guard url.isFileURL, let archive = try? Archive(url: url, accessMode: .read, pathEncoding: nil) else {
            return report(.failed, nil, 0, 0, [:], [], ["Unreadable ZIP archive"])
        }
        let entries = Array(archive)
        guard !entries.isEmpty, entries.count <= maxEntryCount else {
            return report(.failed, nil, entries.count, 0, [:], [], ["Archive is empty or has too many entries"])
        }
        var issues: [String] = []
        var hashes: [String: String] = [:]
        var machOs: [IPAMachOEntry] = []
        var verifiedCount = 0
        var rootApps = Set<String>()
        var paths = Set<String>()

        for entry in entries {
            guard safeArchivePath(entry.path), paths.insert(entry.path).inserted else {
                issues.append("Unsafe or duplicate ZIP path: \(entry.path)")
                continue
            }
            if entry.type == .directory { verifiedCount += 1 }
            let components = entry.path.split(separator: "/").map(String.init)
            if components.count >= 2, components[0] == "Payload", components[1].hasSuffix(".app") {
                rootApps.insert(components[1])
            }
        }
        guard issues.isEmpty else { return report(.failed, nil, entries.count, verifiedCount, hashes, machOs, issues) }
        guard rootApps.count == 1, let appDirectory = rootApps.first else {
            return report(.failed, nil, entries.count, verifiedCount, hashes, machOs, ["Expected exactly one Payload/*.app bundle"])
        }

        let infoPath = "Payload/\(appDirectory)/Info.plist"
        guard let infoEntry = entries.first(where: { $0.path == infoPath }), infoEntry.type == .file else {
            return report(.failed, nil, entries.count, verifiedCount, hashes, machOs, ["Missing app Info.plist"])
        }
        var infoData = Data()
        do {
            let crc = try archive.extract(infoEntry, consumer: { chunk in
                guard infoData.count + chunk.count <= maximumInfoPlistSize else { throw ValidationError.infoTooLarge }
                infoData.append(chunk)
            })
            guard crc == infoEntry.checksum else { throw ValidationError.crcMismatch }
            verifiedCount += 1
            hashes[infoPath] = SHA256.hash(data: infoData).hexString
        } catch {
            return report(.failed, nil, entries.count, verifiedCount, hashes, machOs, ["Info.plist archive verification failed: \(error)"])
        }

        let summary: IPAAppSummary
        do {
            let object = try PropertyListSerialization.propertyList(from: infoData, options: [], format: nil)
            guard let plist = object as? [String: Any],
                  let bundleID = plist["CFBundleIdentifier"] as? String, !bundleID.isEmpty,
                  let executable = plist["CFBundleExecutable"] as? String, !executable.isEmpty else {
                throw ValidationError.invalidInfoPlist
            }
            summary = IPAAppSummary(bundleIdentifier: bundleID,
                                    appName: (plist["CFBundleDisplayName"] as? String) ?? (plist["CFBundleName"] as? String),
                                    version: plist["CFBundleShortVersionString"] as? String,
                                    buildNumber: plist["CFBundleVersion"] as? String,
                                    executableName: executable)
        } catch {
            return report(.failed, nil, entries.count, verifiedCount, hashes, machOs, ["Info.plist is invalid: \(error)"])
        }

        let executablePath = "Payload/\(appDirectory)/\(summary.executableName)"
        guard entries.contains(where: { $0.path == executablePath && $0.type == .file }) else {
            return report(.failed, summary, entries.count, verifiedCount, hashes, machOs, ["CFBundleExecutable does not exist in the app bundle"])
        }

        let appPrefix = "Payload/\(appDirectory)/"
        var partial = false
        for entry in entries where entry.type != .directory && entry.path != infoPath {
            var hasher = SHA256()
            var prefix = Data()
            var isMachO: Bool?
            var tempURL: URL?
            var tempHandle: FileHandle?
            var symlinkTarget = Data()
            do {
                let crc = try archive.extract(entry, consumer: { chunk in
                    hasher.update(data: chunk)
                    if entry.type == .symlink {
                        guard symlinkTarget.count + chunk.count <= 4_096 else { throw ValidationError.unsafeSymlink }
                        symlinkTarget.append(chunk)
                    }
                    if entry.path.hasPrefix(appPrefix), isMachO == nil {
                        let needed = max(0, 4 - prefix.count)
                        prefix.append(chunk.prefix(needed))
                        if prefix.count == 4 {
                            isMachO = MachOInspector.isMachOMagic(prefix)
                            if isMachO == true {
                                let file = FileManager.default.temporaryDirectory.appendingPathComponent("mjipa-\(UUID().uuidString).macho")
                                guard FileManager.default.createFile(atPath: file.path, contents: nil) else {
                                    throw ValidationError.temporaryFile
                                }
                                tempURL = file
                                tempHandle = try FileHandle(forWritingTo: file)
                                try tempHandle?.write(contentsOf: prefix)
                                let rest = chunk.dropFirst(needed)
                                if !rest.isEmpty { try tempHandle?.write(contentsOf: rest) }
                            }
                        }
                    } else if entry.path.hasPrefix(appPrefix), isMachO == true {
                        try tempHandle?.write(contentsOf: chunk)
                    }
                })
                try tempHandle?.close()
                tempHandle = nil
                guard crc == entry.checksum else { throw ValidationError.crcMismatch }
                verifiedCount += 1
                hashes[entry.path] = hasher.finalize().hexString
                if entry.type == .symlink,
                   !safeSymlinkTarget(String(data: symlinkTarget, encoding: .utf8) ?? "", entryPath: entry.path, appDirectory: appDirectory) {
                    throw ValidationError.unsafeSymlink
                }
                if isMachO == true, let tempURL {
                    machOs.append(IPAMachOEntry(path: entry.path, report: try MachOInspector.inspect(file: tempURL)))
                    try? FileManager.default.removeItem(at: tempURL)
                }
            } catch {
                try? tempHandle?.close()
                if let tempURL { try? FileManager.default.removeItem(at: tempURL) }
                issues.append("Entry verification failed (\(entry.path)): \(error)")
                partial = true
            }
        }

        if !machOs.contains(where: { $0.path == executablePath }) {
            issues.append("The main executable is missing or is not a supported Mach-O")
            partial = true
        }
        let state: IPAValidationReport.State
        if issues.isEmpty && verifiedCount == entries.count {
            state = .complete
        } else if partial || verifiedCount < entries.count {
            state = .partial
        } else {
            state = .failed
        }
        return report(state, summary, entries.count, verifiedCount, hashes, machOs, issues)
    }

    private enum ValidationError: Error, CustomStringConvertible {
        case infoTooLarge, invalidInfoPlist, crcMismatch, unsafeSymlink, temporaryFile
        var description: String {
            switch self {
            case .infoTooLarge: "Info.plist exceeds the size limit"
            case .invalidInfoPlist: "Required bundle metadata is missing"
            case .crcMismatch: "ZIP CRC mismatch"
            case .unsafeSymlink: "Symlink target is invalid or escapes the app bundle"
            case .temporaryFile: "Could not create a temporary Mach-O inspection file"
            }
        }
    }

    private static func report(_ state: IPAValidationReport.State, _ app: IPAAppSummary?, _ count: Int, _ verified: Int,
                               _ hashes: [String: String], _ machOs: [IPAMachOEntry], _ issues: [String]) -> IPAValidationReport {
        IPAValidationReport(state: state, app: app, archiveEntryCount: count, verifiedEntryCount: verified,
                            memberSHA256: hashes, machOEntries: machOs, issues: issues)
    }

    private static func safeArchivePath(_ path: String) -> Bool {
        guard !path.isEmpty, !path.hasPrefix("/"), !path.contains("\\"), !path.unicodeScalars.contains(where: { $0.value == 0 }) else { return false }
        return !path.split(separator: "/", omittingEmptySubsequences: false).contains { $0 == ".." || $0 == "." }
    }

    private static func safeSymlinkTarget(_ target: String, entryPath: String, appDirectory: String) -> Bool {
        guard !target.isEmpty, !target.hasPrefix("/"), !target.contains("\\"), !target.contains(":") else { return false }
        var components = Array(entryPath.split(separator: "/").dropLast()).map(String.init)
        for part in target.split(separator: "/") {
            if part == "." || part.isEmpty { continue }
            if part == ".." {
                guard components.count > 2 else { return false }
                components.removeLast()
            } else {
                components.append(String(part))
            }
        }
        return components.count >= 2 && components[0] == "Payload" && components[1] == appDirectory
    }
}

private extension SHA256.Digest {
    var hexString: String { map { String(format: "%02x", $0) }.joined() }
}
