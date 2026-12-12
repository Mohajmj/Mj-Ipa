import Foundation

public enum MachOInspectionError: Error, Equatable, CustomStringConvertible {
    case notMachO
    case truncated(String)
    case malformed(String)
    case unsupported(String)

    public var description: String {
        switch self {
        case .notMachO: "File is not a supported Mach-O image"
        case .truncated(let detail): "Truncated Mach-O: \(detail)"
        case .malformed(let detail): "Malformed Mach-O: \(detail)"
        case .unsupported(let detail): "Unsupported Mach-O: \(detail)"
        }
    }
}

public struct MachOSliceReport: Equatable, Sendable {
    public let architecture: String
    public let cpuType: UInt32
    public let cpuSubtype: UInt32
    public let fileOffset: UInt64
    public let fileSize: UInt64
    public let cryptOffset: UInt32?
    public let cryptSize: UInt32?
    public let cryptid: UInt32?

    public var encryption: Encryption {
        guard let cryptid else { return .noEncryptionCommand }
        return cryptid == 0 ? .plain : .encrypted(cryptid)
    }

    public enum Encryption: Equatable, Sendable {
        case noEncryptionCommand
        case plain
        case encrypted(UInt32)
    }
}

public struct MachOReport: Equatable, Sendable {
    public let isUniversal: Bool
    public let slices: [MachOSliceReport]
    public var encryptedSliceCount: Int {
        slices.filter { if case .encrypted = $0.encryption { true } else { false } }.count
    }
}

/// Read-only Mach-O header inspection; this code never alters the input file.
public enum MachOInspector {
    private enum ByteOrder: Equatable { case little, big }
    private enum Container { case thin(is64: Bool, order: ByteOrder), fat(is64: Bool, order: ByteOrder) }
    private static let maxSlices = 64
    private static let maxLoadCommands = 65_536

    public static func inspect(file url: URL) throws -> MachOReport {
        try inspect(data: Data(contentsOf: url, options: [.mappedIfSafe]))
    }

    public static func inspect(data: Data) throws -> MachOReport {
        guard data.count >= 4 else { throw MachOInspectionError.truncated("magic") }
        switch try classify(data) {
        case .thin(let is64, let order):
            return MachOReport(isUniversal: false,
                               slices: [try parseSlice(data, offset: 0, size: UInt64(data.count), is64: is64, order: order)])
        case .fat(let is64, let order):
            guard data.count >= 8 else { throw MachOInspectionError.truncated("fat header") }
            let count = Int(try u32(data, 4, order))
            guard count > 0, count <= maxSlices else { throw MachOInspectionError.malformed("invalid architecture count \(count)") }
            let stride = is64 ? 32 : 20
            let table = count.multipliedReportingOverflow(by: stride)
            guard !table.overflow, table.partialValue <= data.count - 8 else {
                throw MachOInspectionError.truncated("fat architecture table")
            }
            var slices: [MachOSliceReport] = []
            for index in 0..<count {
                let base = 8 + index * stride
                let cpu = try u32(data, base, order)
                let subtype = try u32(data, base + 4, order)
                let offset: UInt64
                let size: UInt64
                if is64 {
                    offset = try u64(data, base + 8, order)
                    size = try u64(data, base + 16, order)
                } else {
                    offset = UInt64(try u32(data, base + 8, order))
                    size = UInt64(try u32(data, base + 12, order))
                }
                guard size > 0, offset <= UInt64(data.count), size <= UInt64(data.count) - offset else {
                    throw MachOInspectionError.malformed("fat slice \(index) lies outside the file")
                }
                slices.append(try parseSlice(data, offset: offset, size: size, is64: nil, order: nil,
                                             expectedCPU: cpu, expectedSubtype: subtype))
            }
            return MachOReport(isUniversal: true, slices: slices)
        }
    }

    static func isMachOMagic(_ data: Data) -> Bool {
        guard data.count >= 4 else { return false }
        return [
            [0xce, 0xfa, 0xed, 0xfe], [0xfe, 0xed, 0xfa, 0xce],
            [0xcf, 0xfa, 0xed, 0xfe], [0xfe, 0xed, 0xfa, 0xcf],
            [0xca, 0xfe, 0xba, 0xbe], [0xbe, 0xba, 0xfe, 0xca],
            [0xca, 0xfe, 0xba, 0xbf], [0xbf, 0xba, 0xfe, 0xca]
        ].contains(Array(data.prefix(4)))
    }

    private static func classify(_ data: Data) throws -> Container {
        switch Array(data.prefix(4)) {
        case [0xce, 0xfa, 0xed, 0xfe]: .thin(is64: false, order: .little)
        case [0xfe, 0xed, 0xfa, 0xce]: .thin(is64: false, order: .big)
        case [0xcf, 0xfa, 0xed, 0xfe]: .thin(is64: true, order: .little)
        case [0xfe, 0xed, 0xfa, 0xcf]: .thin(is64: true, order: .big)
        case [0xca, 0xfe, 0xba, 0xbe]: .fat(is64: false, order: .big)
        case [0xbe, 0xba, 0xfe, 0xca]: .fat(is64: false, order: .little)
        case [0xca, 0xfe, 0xba, 0xbf]: .fat(is64: true, order: .big)
        case [0xbf, 0xba, 0xfe, 0xca]: .fat(is64: true, order: .little)
        default: throw MachOInspectionError.notMachO
        }
    }

    private static func parseSlice(_ data: Data, offset: UInt64, size: UInt64, is64 expected64: Bool?,
                                   order expectedOrder: ByteOrder?, expectedCPU: UInt32? = nil,
                                   expectedSubtype: UInt32? = nil) throws -> MachOSliceReport {
        let start = Int(offset)
        guard size >= 4 else { throw MachOInspectionError.truncated("slice magic") }
        let magic = Array(data[start..<start + 4])
        let is64: Bool
        let order: ByteOrder
        switch magic {
        case [0xce, 0xfa, 0xed, 0xfe]: is64 = false; order = .little
        case [0xfe, 0xed, 0xfa, 0xce]: is64 = false; order = .big
        case [0xcf, 0xfa, 0xed, 0xfe]: is64 = true; order = .little
        case [0xfe, 0xed, 0xfa, 0xcf]: is64 = true; order = .big
        default: throw MachOInspectionError.unsupported("fat member is not a 32-bit or 64-bit Mach-O")
        }
        if let expected64, is64 != expected64 { throw MachOInspectionError.malformed("slice header width disagrees with fat table") }
        if let expectedOrder, order != expectedOrder { throw MachOInspectionError.malformed("unexpected byte order") }
        let headerSize = is64 ? 32 : 28
        guard size >= UInt64(headerSize) else { throw MachOInspectionError.truncated("Mach-O header") }
        let cpu = try u32(data, start + 4, order)
        let subtype = try u32(data, start + 8, order)
        let commandCount = Int(try u32(data, start + 16, order))
        let commandBytes = Int(try u32(data, start + 20, order))
        guard commandCount <= maxLoadCommands else { throw MachOInspectionError.malformed("too many load commands") }
        guard commandBytes <= Int(size) - headerSize else { throw MachOInspectionError.truncated("load command area") }
        if let expectedCPU, expectedCPU != cpu { throw MachOInspectionError.malformed("fat CPU type does not match slice") }
        if let expectedSubtype, (expectedSubtype & 0x00ff_ffff) != (subtype & 0x00ff_ffff) {
            throw MachOInspectionError.malformed("fat CPU subtype does not match slice")
        }
        var cursor = start + headerSize
        let commandEnd = cursor + commandBytes
        var cryptid: UInt32?
        var cryptOffset: UInt32?
        var cryptSize: UInt32?
        for _ in 0..<commandCount {
            guard cursor <= commandEnd, commandEnd - cursor >= 8 else { throw MachOInspectionError.truncated("load command header") }
            let command = try u32(data, cursor, order)
            let commandSize = Int(try u32(data, cursor + 4, order))
            guard commandSize >= 8, commandSize <= commandEnd - cursor else {
                throw MachOInspectionError.malformed("invalid load command size")
            }
            if command == 0x21 || command == 0x2c {
                guard commandSize >= 20 else { throw MachOInspectionError.truncated("encryption command") }
                let cryptOff = try u32(data, cursor + 8, order)
                let cryptLen = try u32(data, cursor + 12, order)
                cryptid = try u32(data, cursor + 16, order)
                guard UInt64(cryptOff) <= size, UInt64(cryptLen) <= size - UInt64(cryptOff) else {
                    throw MachOInspectionError.malformed("encrypted range lies outside the Mach-O slice")
                }
                cryptOffset = cryptOff
                cryptSize = cryptLen
            }
            cursor += commandSize
        }
        let subtypeBase = subtype & 0x00ff_ffff
        return MachOSliceReport(architecture: architecture(cpu, subtypeBase), cpuType: cpu, cpuSubtype: subtype,
                                fileOffset: offset, fileSize: size, cryptOffset: cryptOffset,
                                cryptSize: cryptSize, cryptid: cryptid)
    }

    private static func architecture(_ cpu: UInt32, _ subtype: UInt32) -> String {
        switch cpu {
        case 0x0100_000c: subtype == 2 ? "arm64e" : "arm64"
        case 12: "arm"
        case 0x0100_0007: "x86_64"
        case 7: "i386"
        default: String(format: "cpu-%08x", cpu)
        }
    }

    private static func u32(_ data: Data, _ offset: Int, _ order: ByteOrder) throws -> UInt32 {
        guard offset >= 0, offset <= data.count - 4 else { throw MachOInspectionError.truncated("32-bit field") }
        var value: UInt32 = 0
        for i in 0..<4 { value = (value << 8) | UInt32(data[offset + (order == .little ? 3 - i : i)]) }
        return value
    }

    private static func u64(_ data: Data, _ offset: Int, _ order: ByteOrder) throws -> UInt64 {
        guard offset >= 0, offset <= data.count - 8 else { throw MachOInspectionError.truncated("64-bit field") }
        var value: UInt64 = 0
        for i in 0..<8 { value = (value << 8) | UInt64(data[offset + (order == .little ? 7 - i : i)]) }
        return value
    }
}
