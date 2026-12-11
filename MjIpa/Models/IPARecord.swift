import Foundation

struct IPARecord: Codable, Identifiable, Equatable {
    let id: UUID
    let storedFilename: String
    let originalFilename: String
    let importedAt: Date
    let byteCount: Int64
    let sha256: String
    let metadata: IPAAppMetadata?
    let inspectionError: String?

    var formattedSize: String { ByteCountFormatter.string(fromByteCount: byteCount, countStyle: .file) }
}
