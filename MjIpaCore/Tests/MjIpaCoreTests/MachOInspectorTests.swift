import Foundation
import Testing
@testable import MjIpaCore

struct MachOInspectorTests {
    @Test func readsArm64CryptidFromThinMachO() throws {
        let report = try MachOInspector.inspect(data: thinMachO(cryptid: 1))
        #expect(!report.isUniversal)
        #expect(report.slices.count == 1)
        #expect(report.slices[0].architecture == "arm64")
        #expect(report.slices[0].cryptid == 1)
        #expect(report.slices[0].encryption == .encrypted(1))
    }

    @Test func distinguishesPlainAndMissingEncryptionCommand() throws {
        let plain = try MachOInspector.inspect(data: thinMachO(cryptid: 0))
        #expect(plain.slices[0].encryption == .plain)
        let noCommand = try MachOInspector.inspect(data: thinMachO(cryptid: nil))
        #expect(noCommand.slices[0].encryption == .noEncryptionCommand)
    }

    @Test func inspectsFat32SlicesIndependently() throws {
        let report = try MachOInspector.inspect(data: fatMachO())
        #expect(report.isUniversal)
        #expect(report.slices.map(\.architecture) == ["arm64", "x86_64"])
        #expect(report.slices.map(\.cryptid) == [1, 0])
        #expect(report.encryptedSliceCount == 1)
    }

    @Test func inspectsFat64ArchitectureTable() throws {
        let report = try MachOInspector.inspect(data: fatMachO64())
        #expect(report.isUniversal)
        #expect(report.slices.count == 2)
        #expect(report.slices.map(\.cryptid) == [1, 0])
    }

    @Test func rejectsMalformedFatOffsetsAndNonMachO() throws {
        var malformed = fatMachO()
        malformed[12] = 0xff
        malformed[13] = 0xff
        malformed[14] = 0xff
        malformed[15] = 0xff
        #expect(throws: MachOInspectionError.self) { try MachOInspector.inspect(data: malformed) }
        #expect(throws: MachOInspectionError.self) { try MachOInspector.inspect(data: Data("nope".utf8)) }
    }

    private func thinMachO(cryptid: UInt32? = 1, cpu: UInt32 = 0x0100_000c) -> Data {
        var data = Data(repeating: 0, count: 64)
        data.replaceSubrange(0..<4, with: [0xcf, 0xfa, 0xed, 0xfe])
        put32(cpu, into: &data, at: 4)
        put32(0, into: &data, at: 8)
        put32(2, into: &data, at: 12)
        if let cryptid {
            put32(1, into: &data, at: 16)
            put32(24, into: &data, at: 20)
            put32(0x2c, into: &data, at: 32)
            put32(24, into: &data, at: 36)
            put32(56, into: &data, at: 40)
            put32(8, into: &data, at: 44)
            put32(cryptid, into: &data, at: 48)
        } else {
            put32(0, into: &data, at: 16)
            put32(0, into: &data, at: 20)
        }
        return data
    }

    private func fatMachO() -> Data {
        let first = thinMachO(cryptid: 1)
        let second = thinMachO(cryptid: 0, cpu: 0x0100_0007)
        let firstOffset = 48
        let secondOffset = firstOffset + first.count
        var data = Data(repeating: 0, count: secondOffset + second.count)
        data.replaceSubrange(0..<4, with: [0xca, 0xfe, 0xba, 0xbe])
        put32(2, into: &data, at: 4, bigEndian: true)
        put32(0x0100_000c, into: &data, at: 8, bigEndian: true)
        put32(0, into: &data, at: 12, bigEndian: true)
        put32(UInt32(firstOffset), into: &data, at: 16, bigEndian: true)
        put32(UInt32(first.count), into: &data, at: 20, bigEndian: true)
        put32(0, into: &data, at: 24, bigEndian: true)
        put32(0x0100_0007, into: &data, at: 28, bigEndian: true)
        put32(0, into: &data, at: 32, bigEndian: true)
        put32(UInt32(secondOffset), into: &data, at: 36, bigEndian: true)
        put32(UInt32(second.count), into: &data, at: 40, bigEndian: true)
        put32(0, into: &data, at: 44, bigEndian: true)
        data.replaceSubrange(firstOffset..<firstOffset + first.count, with: first)
        data.replaceSubrange(secondOffset..<secondOffset + second.count, with: second)
        return data
    }

    private func fatMachO64() -> Data {
        let first = thinMachO(cryptid: 1)
        let second = thinMachO(cryptid: 0, cpu: 0x0100_0007)
        let firstOffset = 80
        let secondOffset = firstOffset + first.count
        var data = Data(repeating: 0, count: secondOffset + second.count)
        data.replaceSubrange(0..<4, with: [0xca, 0xfe, 0xba, 0xbf])
        put32(2, into: &data, at: 4, bigEndian: true)
        put32(0x0100_000c, into: &data, at: 8, bigEndian: true)
        put32(0, into: &data, at: 12, bigEndian: true)
        put64(UInt64(firstOffset), into: &data, at: 16, bigEndian: true)
        put64(UInt64(first.count), into: &data, at: 24, bigEndian: true)
        put32(0, into: &data, at: 32, bigEndian: true)
        put32(0, into: &data, at: 36, bigEndian: true)
        put32(0x0100_0007, into: &data, at: 40, bigEndian: true)
        put32(0, into: &data, at: 44, bigEndian: true)
        put64(UInt64(secondOffset), into: &data, at: 48, bigEndian: true)
        put64(UInt64(second.count), into: &data, at: 56, bigEndian: true)
        put32(0, into: &data, at: 64, bigEndian: true)
        put32(0, into: &data, at: 68, bigEndian: true)
        data.replaceSubrange(firstOffset..<firstOffset + first.count, with: first)
        data.replaceSubrange(secondOffset..<secondOffset + second.count, with: second)
        return data
    }

    private func put32(_ value: UInt32, into data: inout Data, at offset: Int, bigEndian: Bool = false) {
        let bytes = (0..<4).map { index -> UInt8 in
            let shift = bigEndian ? (3 - index) * 8 : index * 8
            return UInt8((value >> UInt32(shift)) & 0xff)
        }
        data.replaceSubrange(offset..<offset + 4, with: bytes)
    }

    private func put64(_ value: UInt64, into data: inout Data, at offset: Int, bigEndian: Bool) {
        let bytes = (0..<8).map { index -> UInt8 in
            let shift = bigEndian ? (7 - index) * 8 : index * 8
            return UInt8((value >> UInt64(shift)) & 0xff)
        }
        data.replaceSubrange(offset..<offset + 8, with: bytes)
    }
}
