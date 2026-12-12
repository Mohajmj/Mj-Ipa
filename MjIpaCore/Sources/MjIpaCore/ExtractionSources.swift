import Foundation

public enum ExtractionSourceKind: String, Codable, Hashable, Sendable {
    case installedDeviceBundle
    case appleAccountDownload
}

public struct AcquiredIPA: Sendable {
    public let url: URL
    public let source: ExtractionSourceKind
    public let expectedBundleIdentifier: String?
    public let provenance: String

    public init(url: URL, source: ExtractionSourceKind, expectedBundleIdentifier: String? = nil, provenance: String) {
        self.url = url
        self.source = source
        self.expectedBundleIdentifier = expectedBundleIdentifier
        self.provenance = provenance
    }
}

/// A source adapter must provide a real IPA or bundle-derived IPA and its provenance.
public protocol ExtractionSource: Sendable {
    var kind: ExtractionSourceKind { get }
    func acquire(identifier: String) async throws -> AcquiredIPA
}

public enum ExtractionSourceError: Error, Equatable {
    case sourceUnavailable(ExtractionSourceKind)
    case emptyIdentifier
    case sourceMismatch(expected: ExtractionSourceKind, actual: ExtractionSourceKind)
}

/// Validates packages supplied by independently registered sources. No provider is enabled by default.
public struct ExtractionEngine: Sendable {
    private let sources: [ExtractionSourceKind: any ExtractionSource]

    public init(sources: [any ExtractionSource] = []) {
        self.sources = Dictionary(sources.map { ($0.kind, $0) }, uniquingKeysWith: { _, latest in latest })
    }

    public func isRegistered(_ kind: ExtractionSourceKind) -> Bool {
        sources[kind] != nil
    }

    public func acquireAndValidate(from kind: ExtractionSourceKind, identifier: String) async throws -> (AcquiredIPA, IPAValidationReport) {
        guard !identifier.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw ExtractionSourceError.emptyIdentifier
        }
        guard let source = sources[kind] else { throw ExtractionSourceError.sourceUnavailable(kind) }
        let acquired = try await source.acquire(identifier: identifier)
        guard acquired.source == kind else {
            throw ExtractionSourceError.sourceMismatch(expected: kind, actual: acquired.source)
        }
        let report = IPAValidator.validate(acquired.url)
        guard report.state != .failed,
              let expected = acquired.expectedBundleIdentifier else {
            return (acquired, report)
        }
        guard report.app?.bundleIdentifier != expected else { return (acquired, report) }
        let mismatch = IPAValidationReport(state: .failed, app: report.app,
                                           archiveEntryCount: report.archiveEntryCount,
                                           verifiedEntryCount: report.verifiedEntryCount,
                                           memberSHA256: report.memberSHA256,
                                           machOEntries: report.machOEntries,
                                           issues: report.issues + ["Bundle identifier does not match the source record"])
        return (acquired, mismatch)
    }
}
