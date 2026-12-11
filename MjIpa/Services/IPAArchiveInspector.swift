import Foundation
import ZIPFoundation

enum IPAArchiveInspector {
    static let maximumInfoPlistSize = 2 * 1_024 * 1_024

    static func inspect(_ url: URL) throws -> IPAAppMetadata {
        do {
            let archive = try Archive(url: url, accessMode: .read)
            let candidates = archive.filter { entry in
                let parts = entry.path.split(separator: "/")
                return parts.count == 3 && parts[0] == "Payload" && parts[1].hasSuffix(".app") && parts[2] == "Info.plist"
            }.sorted { $0.path < $1.path }
            guard let infoEntry = candidates.first else { throw IPAProcessingError.missingAppBundle }
            guard infoEntry.uncompressedSize <= Int64(maximumInfoPlistSize) else { throw IPAProcessingError.infoPlistTooLarge }
            var data = Data()
            try archive.extract(infoEntry, consumer: { chunk in
                guard data.count + chunk.count <= maximumInfoPlistSize else { throw IPAProcessingError.infoPlistTooLarge }
                data.append(chunk)
            })
            return try IPAAppMetadata.parse(data)
        } catch let error as IPAProcessingError {
            throw error
        } catch {
            throw IPAProcessingError.malformedArchive(error.localizedDescription)
        }
    }
}
