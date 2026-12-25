//
//  RoomLayout.swift
//  EcoSpaceOptimizer
//
//  Core spatial value types (Sendable, nonisolated) and SwiftData @Model bridge.
//

import Foundation
import SwiftData

// MARK: - SwiftData Persisted Model

@Model
final class RoomLayout {
    var id: UUID
    var name: String
    var roomDimensions: RoomDimensions
    var furnitureItems: [FurniturePlacement]
    var roomFeatures: [RoomFeature]
    var createdAt: Date
    var updatedAt: Date
    var vibeScore: Double
    var isSpecimen: Bool

    init(
        id: UUID = UUID(),
        name: String = "New Layout",
        roomDimensions: RoomDimensions = RoomDimensions(),
        furnitureItems: [FurniturePlacement] = [],
        roomFeatures: [RoomFeature] = [],
        createdAt: Date = Date(),
        updatedAt: Date = Date(),
        vibeScore: Double = 0.0,
        isSpecimen: Bool = false
    ) {
        self.id = id
        self.name = name
        self.roomDimensions = roomDimensions
        self.furnitureItems = furnitureItems
        self.roomFeatures = roomFeatures
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.vibeScore = vibeScore
        self.isSpecimen = isSpecimen
    }

    func toSnapshot() -> RoomSnapshot {
        RoomSnapshot(
            id: id,
            name: name,
            dimensions: roomDimensions,
            furnitureItems: furnitureItems,
            roomFeatures: roomFeatures,
            createdAt: createdAt,
            updatedAt: updatedAt,
            isSpecimen: isSpecimen
        )
    }

    func apply(snapshot: RoomSnapshot) {
        name = snapshot.name
        roomDimensions = snapshot.dimensions
        furnitureItems = snapshot.furnitureItems
        roomFeatures = snapshot.roomFeatures
        updatedAt = Date()
    }

    var totalFurnitureArea: Double {
        furnitureItems.reduce(0) { $0 + $1.furnitureItem.area }
    }

    var walkwayArea: Double {
        max(0, roomDimensions.area - totalFurnitureArea)
    }

    var furnitureCount: Int {
        furnitureItems.count
    }

    var hasValidWalkways: Bool {
        roomDimensions.area > 0 && walkwayArea >= roomDimensions.area * 0.3
    }
}

// MARK: - Pure Value-Type Room Snapshot

nonisolated struct RoomSnapshot: Codable, Equatable, Hashable, Identifiable, Sendable {
    var id: UUID
    var name: String
    var dimensions: RoomDimensions
    var furnitureItems: [FurniturePlacement]
    var roomFeatures: [RoomFeature]
    var createdAt: Date
    var updatedAt: Date
    var isSpecimen: Bool

    init(
        id: UUID = UUID(),
        name: String = "Untitled Room",
        dimensions: RoomDimensions = RoomDimensions(),
        furnitureItems: [FurniturePlacement] = [],
        roomFeatures: [RoomFeature] = [],
        createdAt: Date = Date(),
        updatedAt: Date = Date(),
        isSpecimen: Bool = false
    ) {
        self.id = id
        self.name = name
        self.dimensions = dimensions
        self.furnitureItems = furnitureItems
        self.roomFeatures = roomFeatures
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.isSpecimen = isSpecimen
    }

    var totalFurnitureArea: Double {
        furnitureItems.reduce(0) { $0 + $1.furnitureItem.area }
    }

    var freeFloorArea: Double {
        max(0, dimensions.area - totalFurnitureArea)
    }

    var averageEcoRating: Double {
        guard !furnitureItems.isEmpty else { return 0 }
        let total = furnitureItems.reduce(0) { $0 + $1.furnitureItem.properties.ecoRating }
        return Double(total) / Double(furnitureItems.count)
    }

    /// Clamps a placement's center so its rotated footprint stays strictly within the room walls.
    func clampedPosition(for placement: FurniturePlacement, proposed: SIMD3<Double>) -> SIMD3<Double> {
        let half = placement.effectiveHalfExtents
        let pad = 0.04
        let minX = min(dimensions.width / 2.0, half.x + pad)
        let maxX = max(dimensions.width / 2.0, dimensions.width - half.x - pad)
        let minZ = min(dimensions.length / 2.0, half.z + pad)
        let maxZ = max(dimensions.length / 2.0, dimensions.length - half.z - pad)
        return SIMD3<Double>(
            min(max(proposed.x, minX), maxX),
            0.0,
            min(max(proposed.z, minZ), maxZ)
        )
    }
}

// MARK: - Dimensions & Furniture Value Types

nonisolated struct RoomDimensions: Codable, Equatable, Hashable, Sendable {
    var width: Double // meters (X axis)
    var length: Double // meters (Z axis)
    var height: Double // meters (Y axis)

    var area: Double {
        width * length
    }

    var volume: Double {
        width * length * height
    }

    init(width: Double = 4.5, length: Double = 4.0, height: Double = 2.6) {
        self.width = width
        self.length = length
        self.height = height
    }
}

nonisolated struct FurniturePlacement: Codable, Equatable, Hashable, Identifiable, Sendable {
    var id: UUID
    var furnitureItem: FurnitureItem
    var position: SIMD3<Double> // x, y, z center in meters (y = 0 on floor)
    var rotation: Double // radians around Y axis
    var isFixed: Bool

    init(
        id: UUID = UUID(),
        furnitureItem: FurnitureItem,
        position: SIMD3<Double> = SIMD3<Double>(0, 0, 0),
        rotation: Double = 0.0,
        isFixed: Bool = false
    ) {
        self.id = id
        self.furnitureItem = furnitureItem
        self.position = position
        self.rotation = rotation
        self.isFixed = isFixed
    }

    /// Half-extents projected onto world X and Z axes taking rotation into account.
    var effectiveHalfExtents: (x: Double, z: Double) {
        let hw = furnitureItem.dimensions.width / 2.0
        let hl = furnitureItem.dimensions.length / 2.0
        let c = abs(cos(rotation))
        let s = abs(sin(rotation))
        return (x: hw * c + hl * s, z: hw * s + hl * c)
    }

    var boundingBox: (min: SIMD3<Double>, max: SIMD3<Double>) {
        let half = effectiveHalfExtents
        let minVec = SIMD3<Double>(
            position.x - half.x,
            position.y,
            position.z - half.z
        )
        let maxVec = SIMD3<Double>(
            position.x + half.x,
            position.y + furnitureItem.dimensions.height,
            position.z + half.z
        )
        return (minVec, maxVec)
    }

    /// 2D horizontal rectangle overlap with small floating-point tolerance.
    /// Flat rugs (height < 0.05m) do not collide with furniture resting on top of them.
    func intersects(with other: FurniturePlacement, margin: Double = 0.0) -> Bool {
        if furnitureItem.dimensions.height < 0.05 || other.furnitureItem.dimensions.height < 0.05 {
            return false
        }
        let a = effectiveHalfExtents
        let b = other.effectiveHalfExtents
        let dx = abs(position.x - other.position.x)
        let dz = abs(position.z - other.position.z)
        let eps = 0.005
        return dx < (a.x + b.x + margin - eps) && dz < (a.z + b.z + margin - eps)
    }

    func containsPoint(x: Double, z: Double, inflation: Double = 0.0) -> Bool {
        let dx = x - position.x
        let dz = z - position.z
        let c = cos(-rotation)
        let s = sin(-rotation)
        let localX = dx * c - dz * s
        let localZ = dx * s + dz * c
        let hw = furnitureItem.dimensions.width / 2.0 + inflation
        let hl = furnitureItem.dimensions.length / 2.0 + inflation
        return abs(localX) <= hw && abs(localZ) <= hl
    }

    func isOutOfBounds(in dimensions: RoomDimensions) -> Bool {
        let half = effectiveHalfExtents
        let eps = 0.01
        return position.x - half.x < -eps ||
            position.x + half.x > dimensions.width + eps ||
            position.z - half.z < -eps ||
            position.z + half.z > dimensions.length + eps
    }
}

nonisolated struct FurnitureItem: Codable, Equatable, Hashable, Identifiable, Sendable {
    var id: UUID
    var name: String
    var category: FurnitureCategory
    var dimensions: FurnitureDimensions
    var properties: FurnitureProperties

    var area: Double {
        dimensions.width * dimensions.length
    }

    init(
        id: UUID = UUID(),
        name: String,
        category: FurnitureCategory,
        dimensions: FurnitureDimensions,
        properties: FurnitureProperties = FurnitureProperties()
    ) {
        self.id = id
        self.name = name
        self.category = category
        self.dimensions = dimensions
        self.properties = properties
    }
}

nonisolated struct FurnitureDimensions: Codable, Equatable, Hashable, Sendable {
    var width: Double // meters
    var length: Double // meters
    var height: Double // meters

    init(width: Double, length: Double, height: Double) {
        self.width = width
        self.length = length
        self.height = height
    }
}

nonisolated struct FurnitureProperties: Codable, Equatable, Hashable, Sendable {
    var isMovable: Bool
    var weight: Double // kg
    var material: String
    var color: String
    var cost: Double // USD
    var ecoRating: Int // 1 (low) to 5 (sustainable certified/recycled)

    init(
        isMovable: Bool = true,
        weight: Double = 10.0,
        material: String = "FSC Oak",
        color: String = "Natural",
        cost: Double = 100.0,
        ecoRating: Int = 3
    ) {
        self.isMovable = isMovable
        self.weight = weight
        self.material = material
        self.color = color
        self.cost = cost
        self.ecoRating = min(max(ecoRating, 1), 5)
    }

    private enum CodingKeys: String, CodingKey {
        case isMovable, weight, material, color, cost, ecoRating
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        isMovable = try container.decodeIfPresent(Bool.self, forKey: .isMovable) ?? true
        weight = try container.decodeIfPresent(Double.self, forKey: .weight) ?? 10.0
        material = try container.decodeIfPresent(String.self, forKey: .material) ?? "Wood"
        color = try container.decodeIfPresent(String.self, forKey: .color) ?? "Natural"
        cost = try container.decodeIfPresent(Double.self, forKey: .cost) ?? 100.0
        ecoRating = min(max(try container.decodeIfPresent(Int.self, forKey: .ecoRating) ?? 3, 1), 5)
    }
}

nonisolated enum FurnitureCategory: String, Codable, CaseIterable, Hashable, Identifiable, Sendable {
    case seating = "Seating"
    case tables = "Tables"
    case storage = "Storage"
    case lighting = "Lighting"
    case decor = "Decor"
    case appliances = "Appliances"
    case bedding = "Bedding"

    var id: String { rawValue }

    var displayName: String { rawValue }
}

nonisolated struct RoomFeature: Codable, Equatable, Hashable, Identifiable, Sendable {
    var id: UUID
    var type: RoomFeatureType
    var position: SIMD3<Double>
    var dimensions: SIMD3<Double> // width, height, depth

    init(
        id: UUID = UUID(),
        type: RoomFeatureType,
        position: SIMD3<Double>,
        dimensions: SIMD3<Double>
    ) {
        self.id = id
        self.type = type
        self.position = position
        self.dimensions = dimensions
    }
}

nonisolated enum RoomFeatureType: String, Codable, CaseIterable, Hashable, Sendable {
    case door = "Door"
    case window = "Window"
    case outlet = "Outlet"
    case lightSwitch = "Light Switch"
    case radiator = "Radiator"
    case builtinStorage = "Built-in Storage"
}

// MARK: - Spatial Analysis & Optimization Models

nonisolated struct SpatialFinding: Identifiable, Equatable, Sendable {
    enum Severity: String, Sendable {
        case critical
        case warning
        case positive
    }

    let id: UUID
    let severity: Severity
    let title: String
    let detail: String

    init(id: UUID = UUID(), severity: Severity, title: String, detail: String) {
        self.id = id
        self.severity = severity
        self.title = title
        self.detail = detail
    }
}

nonisolated struct CollisionPair: Equatable, Hashable, Sendable {
    let firstID: UUID
    let secondID: UUID
    let firstName: String
    let secondName: String
}

nonisolated struct RoomAnalysis: Equatable, Sendable {
    let overallScore: Double // 0-100
    let walkwayScore: Double // 0-100
    let daylightScore: Double // 0-100
    let vibeScore: Double // 0-100
    let freeFloorRatio: Double // 0-1
    let reachableFloorRatio: Double // 0-1
    let minimumDoorClearance: Double // meters
    let estimatedAnnualKWhSavings: Double
    let estimatedAnnualCO2SavingsKg: Double
    let estimatedAnnualUSDSavings: Double
    let collisions: [CollisionPair]
    let outOfBoundsItemIDs: [UUID]
    let blockedRadiatorItemIDs: [UUID]
    let windowBlockingItemIDs: [UUID]
    let findings: [SpatialFinding]
}

nonisolated struct MovementDelta: Identifiable, Equatable, Sendable {
    let id: UUID
    let itemName: String
    let distanceMeters: Double
    let rotationDegrees: Double
    let reason: String
}

nonisolated struct OptimizationProposal: Identifiable, Equatable, Sendable {
    let id: UUID
    let title: String
    let subtitle: String
    let strategy: String
    let beforeSnapshot: RoomSnapshot
    let afterSnapshot: RoomSnapshot
    let beforeAnalysis: RoomAnalysis
    let afterAnalysis: RoomAnalysis
    let metrics: ImprovementMetrics
    let changes: [MovementDelta]

    init(
        id: UUID = UUID(),
        title: String,
        subtitle: String,
        strategy: String,
        beforeSnapshot: RoomSnapshot,
        afterSnapshot: RoomSnapshot,
        beforeAnalysis: RoomAnalysis,
        afterAnalysis: RoomAnalysis,
        metrics: ImprovementMetrics,
        changes: [MovementDelta]
    ) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.strategy = strategy
        self.beforeSnapshot = beforeSnapshot
        self.afterSnapshot = afterSnapshot
        self.beforeAnalysis = beforeAnalysis
        self.afterAnalysis = afterAnalysis
        self.metrics = metrics
        self.changes = changes
    }

    var overallDelta: Double {
        afterAnalysis.overallScore - beforeAnalysis.overallScore
    }
}
