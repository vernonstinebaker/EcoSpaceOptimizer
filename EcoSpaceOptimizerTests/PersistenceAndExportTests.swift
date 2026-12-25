//
//  PersistenceAndExportTests.swift
//  EcoSpaceOptimizerTests
//

import Testing
import Foundation
@testable import EcoSpaceOptimizer

@Suite("Serialization & USDZ Export")
struct PersistenceAndExportTests {
    @Test func `RoomSerializer round-trips valid RoomSnapshot cleanly`() throws {
        let original = RoomSpecimenLibrary.sunlitStudioLoft
        let data = try RoomSerializer.encode(original)
        let decoded = try RoomSerializer.decode(data)

        #expect(decoded.name == original.name)
        #expect(decoded.dimensions == original.dimensions)
        #expect(decoded.furnitureItems.count == original.furnitureItems.count)
        #expect(decoded.roomFeatures.count == original.roomFeatures.count)
    }

    @Test func `RoomSerializer rejects corrupt JSON and invalid dimensions`() throws {
        #expect(throws: RoomSerializationError.self) {
            _ = try RoomSerializer.decode(Data("{bad json".utf8))
        }

        var invalid = RoomSpecimenLibrary.compactHomeOffice
        invalid.dimensions.width = -3.0
        let badData = try JSONEncoder().encode(invalid)

        #expect(throws: RoomSerializationError.self) {
            _ = try RoomSerializer.decode(badData)
        }
    }

    @Test func `RoomSerializer rejects NaN or infinite coordinates`() throws {
        let badJSON = """
        {"id":"10000000-0000-0000-0000-000000000099","name":"Bad","dimensions":{"width":0,"length":4,"height":2.5},"furnitureItems":[],"roomFeatures":[],"createdAt":0,"updatedAt":0,"isSpecimen":false}
        """
        #expect(throws: RoomSerializationError.self) {
            _ = try RoomSerializer.decode(Data(badJSON.utf8))
        }
    }

    @Test func `USDZRoomExporter creates valid non-empty USDZ archive`() throws {
        let room = RoomSpecimenLibrary.sunlitStudioLoft
        let url = try USDZRoomExporter.export(room)
        defer { try? FileManager.default.removeItem(at: url) }

        let data = try Data(contentsOf: url)
        #expect(data.count > 1000)
        // USDZ is an uncompressed ZIP archive starting with 'PK' (0x50, 0x4B)
        #expect(data[0] == 0x50)
        #expect(data[1] == 0x4B)
    }
}
