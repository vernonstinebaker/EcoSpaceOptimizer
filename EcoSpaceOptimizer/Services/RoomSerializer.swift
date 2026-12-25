//
//  RoomSerializer.swift
//  EcoSpaceOptimizer
//
//  Strict JSON encoder/decoder with dimension and coordinate validation.
//

import Foundation

nonisolated enum RoomSerializationError: LocalizedError, Sendable {
    case invalidJSON(String)
    case invalidDimensions(String)
    case invalidPlacement(String)

    var errorDescription: String? {
        switch self {
        case .invalidJSON(let detail):
            return "Could not read room JSON: \(detail)"
        case .invalidDimensions(let detail):
            return "Invalid room dimensions: \(detail)"
        case .invalidPlacement(let detail):
            return "Invalid furniture placement: \(detail)"
        }
    }
}

nonisolated enum RoomSerializer {
    static func encode(_ snapshot: RoomSnapshot) throws -> Data {
        try validate(snapshot)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return try encoder.encode(snapshot)
    }

    static func decode(_ data: Data) throws -> RoomSnapshot {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let fallbackDecoder = JSONDecoder()

        let snapshot: RoomSnapshot
        if let parsed = try? decoder.decode(RoomSnapshot.self, from: data) {
            snapshot = parsed
        } else if let parsed = try? fallbackDecoder.decode(RoomSnapshot.self, from: data) {
            snapshot = parsed
        } else {
            throw RoomSerializationError.invalidJSON("File does not match EcoSpace room layout format.")
        }

        try validate(snapshot)
        return snapshot
    }

    static func validate(_ snapshot: RoomSnapshot) throws {
        let d = snapshot.dimensions
        guard d.width.isFinite, d.length.isFinite, d.height.isFinite,
              d.width >= 1.0, d.width <= 30.0,
              d.length >= 1.0, d.length <= 30.0,
              d.height >= 1.8, d.height <= 10.0 else {
            throw RoomSerializationError.invalidDimensions("Width/length must be 1–30 m and height 1.8–10 m.")
        }

        for item in snapshot.furnitureItems {
            let p = item.position
            let fd = item.furnitureItem.dimensions
            guard p.x.isFinite, p.y.isFinite, p.z.isFinite, item.rotation.isFinite else {
                throw RoomSerializationError.invalidPlacement("\(item.furnitureItem.name) has non-finite coordinates.")
            }
            guard fd.width > 0, fd.length > 0, fd.height > 0 else {
                throw RoomSerializationError.invalidPlacement("\(item.furnitureItem.name) has non-positive dimensions.")
            }
        }
    }
}
