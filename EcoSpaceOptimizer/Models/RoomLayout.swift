//
//  RoomLayout.swift
//  EcoSpaceOptimizer
//
//  Created by opencode on 2025-01-27.
//

import SwiftData
import Foundation

@Model
final class RoomLayout {
    var id: UUID
    var name: String
    var roomDimensions: RoomDimensions
    var furnitureItems: [FurniturePlacement]
    var roomFeatures: [RoomFeature]
    var createdAt: Date
    var updatedAt: Date
    var vibeScore: Double // 0-100 score for how well it matches user preferences

    init(
        id: UUID = UUID(),
        name: String = "New Layout",
        roomDimensions: RoomDimensions = RoomDimensions(),
        furnitureItems: [FurniturePlacement] = [],
        roomFeatures: [RoomFeature] = [],
        createdAt: Date = Date(),
        updatedAt: Date = Date(),
        vibeScore: Double = 0.0
    ) {
        self.id = id
        self.name = name
        self.roomDimensions = roomDimensions
        self.furnitureItems = furnitureItems
        self.roomFeatures = roomFeatures
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.vibeScore = vibeScore
    }

    // Computed properties for layout analysis
    var totalFurnitureArea: Double {
        furnitureItems.reduce(0) { $0 + $1.furnitureItem.area }
    }

    var walkwayArea: Double {
        roomDimensions.area - totalFurnitureArea
    }

    var furnitureCount: Int {
        furnitureItems.count
    }

    var hasValidWalkways: Bool {
        // Basic check - ensure walkways are at least 2 feet wide
        walkwayArea > roomDimensions.area * 0.3 // At least 30% free space
    }
}

struct RoomDimensions: Codable {
    var width: Double // in meters
    var length: Double // in meters
    var height: Double // in meters

    var area: Double {
        width * length
    }

    var volume: Double {
        width * length * height
    }

    init(width: Double = 4.0, length: Double = 4.0, height: Double = 2.5) {
        self.width = width
        self.length = length
        self.height = height
    }
}

struct FurniturePlacement: Codable, Identifiable {
    var id: UUID
    var furnitureItem: FurnitureItem
    var position: SIMD3<Double> // x, y, z coordinates in meters
    var rotation: Double // rotation angle in radians
    var isFixed: Bool // true if this item cannot be moved (e.g., built-in furniture)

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

    // Computed properties for collision detection
    var boundingBox: (min: SIMD3<Double>, max: SIMD3<Double>) {
        let halfWidth = furnitureItem.dimensions.width / 2.0
        let halfLength = furnitureItem.dimensions.length / 2.0
        let halfHeight = furnitureItem.dimensions.height / 2.0

        let min = SIMD3<Double>(
            position.x - halfWidth,
            position.y - halfHeight,
            position.z - halfLength
        )
        let max = SIMD3<Double>(
            position.x + halfWidth,
            position.y + halfHeight,
            position.z + halfLength
        )

        return (min, max)
    }

    func intersects(with other: FurniturePlacement) -> Bool {
        let box1 = self.boundingBox
        let box2 = other.boundingBox

        return !(box1.max.x < box2.min.x || box1.min.x > box2.max.x ||
                box1.max.y < box2.min.y || box1.min.y > box2.max.y ||
                box1.max.z < box2.min.z || box1.min.z > box2.max.z)
    }
}

struct FurnitureItem: Codable, Identifiable {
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

struct FurnitureDimensions: Codable {
    var width: Double // in meters
    var length: Double // in meters
    var height: Double // in meters

    init(width: Double, length: Double, height: Double) {
        self.width = width
        self.length = length
        self.height = height
    }
}

struct FurnitureProperties: Codable {
    var isMovable: Bool
    var weight: Double // in kg
    var material: String
    var color: String
    var cost: Double // estimated cost in USD

    init(
        isMovable: Bool = true,
        weight: Double = 10.0,
        material: String = "Wood",
        color: String = "Natural",
        cost: Double = 100.0
    ) {
        self.isMovable = isMovable
        self.weight = weight
        self.material = material
        self.color = color
        self.cost = cost
    }
}

enum FurnitureCategory: String, Codable {
    case seating = "Seating"
    case tables = "Tables"
    case storage = "Storage"
    case lighting = "Lighting"
    case decor = "Decor"
    case appliances = "Appliances"
    case bedding = "Bedding"

    var displayName: String {
        switch self {
        case .seating: return "Seating"
        case .tables: return "Tables"
        case .storage: return "Storage"
        case .lighting: return "Lighting"
        case .decor: return "Decor"
        case .appliances: return "Appliances"
        case .bedding: return "Bedding"
        }
    }
}

struct RoomFeature: Codable, Identifiable {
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

enum RoomFeatureType: String, Codable {
    case door = "Door"
    case window = "Window"
    case outlet = "Outlet"
    case lightSwitch = "Light Switch"
    case radiator = "Radiator"
    case builtinStorage = "Built-in Storage"
}