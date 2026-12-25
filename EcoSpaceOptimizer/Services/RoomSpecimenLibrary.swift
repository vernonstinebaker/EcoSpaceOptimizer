//
//  RoomSpecimenLibrary.swift
//  EcoSpaceOptimizer
//
//  Built-in realistic room specimens so the entire app works immediately
//  offline, on Simulator, and on non-LiDAR devices.
//

import Foundation

nonisolated enum RoomSpecimenLibrary {
    static var allSpecimens: [RoomSnapshot] {
        [
            sunlitStudioLoft,
            compactHomeOffice,
            nordicLivingRoom,
            tinyHomeMicroSuite
        ]
    }

    /// 5.4m × 4.2m studio with a tall bookshelf blocking the north window,
    /// a sofa crowding the doorway, and a radiator pinched by an armchair.
    static var sunlitStudioLoft: RoomSnapshot {
        let sofa = FurnitureItem(
            name: "3-Seat Linen Sofa",
            category: .seating,
            dimensions: FurnitureDimensions(width: 2.1, length: 0.9, height: 0.82),
            properties: FurnitureProperties(weight: 68, material: "Organic Linen", color: "Terracotta", cost: 1180, ecoRating: 4)
        )
        let coffeeTable = FurnitureItem(
            name: "Oak Coffee Table",
            category: .tables,
            dimensions: FurnitureDimensions(width: 1.15, length: 0.6, height: 0.42),
            properties: FurnitureProperties(weight: 18, material: "FSC Oak", color: "Natural", cost: 290, ecoRating: 5)
        )
        let desk = FurnitureItem(
            name: "Studio Work Desk",
            category: .tables,
            dimensions: FurnitureDimensions(width: 1.4, length: 0.7, height: 0.75),
            properties: FurnitureProperties(weight: 30, material: "Bamboo", color: "Sand", cost: 420, ecoRating: 5)
        )
        let bookshelf = FurnitureItem(
            name: "Tall Bookshelf",
            category: .storage,
            dimensions: FurnitureDimensions(width: 1.0, length: 0.35, height: 1.9),
            properties: FurnitureProperties(weight: 42, material: "Reclaimed Pine", color: "Walnut", cost: 310, ecoRating: 4)
        )
        let armchair = FurnitureItem(
            name: "Reading Armchair",
            category: .seating,
            dimensions: FurnitureDimensions(width: 0.82, length: 0.82, height: 0.86),
            properties: FurnitureProperties(weight: 22, material: "Recycled Wool", color: "Sage", cost: 520, ecoRating: 4)
        )
        let plant = FurnitureItem(
            name: "Fiddle Leaf Fig",
            category: .decor,
            dimensions: FurnitureDimensions(width: 0.52, length: 0.52, height: 1.25),
            properties: FurnitureProperties(weight: 14, material: "Terracotta", color: "Forest", cost: 110, ecoRating: 5)
        )
        let lamp = FurnitureItem(
            name: "Arc Floor Lamp",
            category: .lighting,
            dimensions: FurnitureDimensions(width: 0.38, length: 0.38, height: 1.65),
            properties: FurnitureProperties(weight: 9, material: "Recycled Brass", color: "Warm Brass", cost: 185, ecoRating: 4)
        )

        return RoomSnapshot(
            id: UUID(uuidString: "10000000-0000-0000-0000-000000000001")!,
            name: "Sunlit Studio Loft",
            dimensions: RoomDimensions(width: 5.4, length: 4.2, height: 2.75),
            furnitureItems: [
                FurniturePlacement(furnitureItem: bookshelf, position: SIMD3(2.6, 0, 0.28)), // blocks north window!
                FurniturePlacement(furnitureItem: desk, position: SIMD3(4.3, 0, 3.4)), // dark corner far from window
                FurniturePlacement(furnitureItem: sofa, position: SIMD3(1.45, 0, 3.35)), // crowds doorway
                FurniturePlacement(furnitureItem: coffeeTable, position: SIMD3(1.6, 0, 2.35)),
                FurniturePlacement(furnitureItem: armchair, position: SIMD3(5.0, 0, 1.55)), // crowds east radiator
                FurniturePlacement(furnitureItem: plant, position: SIMD3(0.45, 0, 2.0)),
                FurniturePlacement(furnitureItem: lamp, position: SIMD3(3.15, 0, 3.55))
            ],
            roomFeatures: [
                RoomFeature(type: .window, position: SIMD3(2.6, 1.0, 0.0), dimensions: SIMD3(2.2, 1.5, 0.12)),
                RoomFeature(type: .door, position: SIMD3(0.75, 0.0, 4.2), dimensions: SIMD3(0.92, 2.1, 0.12)),
                RoomFeature(type: .radiator, position: SIMD3(5.35, 0.35, 1.55), dimensions: SIMD3(0.12, 0.65, 1.1)),
                RoomFeature(type: .outlet, position: SIMD3(4.6, 0.35, 0.05), dimensions: SIMD3(0.14, 0.14, 0.05))
            ],
            isSpecimen: true
        )
    }

    /// 3.8m × 3.2m compact office with desk in shadows and tall cabinet obstructing light.
    static var compactHomeOffice: RoomSnapshot {
        let desk = FurnitureItem(
            name: "Sit-Stand Desk",
            category: .tables,
            dimensions: FurnitureDimensions(width: 1.5, length: 0.72, height: 0.76),
            properties: FurnitureProperties(weight: 38, material: "Bamboo & Steel", color: "Natural", cost: 640, ecoRating: 5)
        )
        let chair = FurnitureItem(
            name: "Ergonomic Task Chair",
            category: .seating,
            dimensions: FurnitureDimensions(width: 0.66, length: 0.66, height: 1.02),
            properties: FurnitureProperties(weight: 16, material: "Recycled Mesh", color: "Charcoal", cost: 480, ecoRating: 4)
        )
        let cabinet = FurnitureItem(
            name: "Storage Cabinet",
            category: .storage,
            dimensions: FurnitureDimensions(width: 1.0, length: 0.42, height: 1.75),
            properties: FurnitureProperties(weight: 48, material: "FSC Birch", color: "Birch", cost: 340, ecoRating: 4)
        )
        let planter = FurnitureItem(
            name: "Snake Plant",
            category: .decor,
            dimensions: FurnitureDimensions(width: 0.42, length: 0.42, height: 0.95),
            properties: FurnitureProperties(weight: 8, material: "Ceramic", color: "Forest", cost: 75, ecoRating: 5)
        )
        let lamp = FurnitureItem(
            name: "LED Floor Lamp",
            category: .lighting,
            dimensions: FurnitureDimensions(width: 0.32, length: 0.32, height: 1.5),
            properties: FurnitureProperties(weight: 7, material: "Aluminum", color: "Matte Black", cost: 130, ecoRating: 5)
        )

        return RoomSnapshot(
            id: UUID(uuidString: "10000000-0000-0000-0000-000000000002")!,
            name: "Compact Home Office",
            dimensions: RoomDimensions(width: 3.8, length: 3.2, height: 2.55),
            furnitureItems: [
                FurniturePlacement(furnitureItem: cabinet, position: SIMD3(1.9, 0, 0.3)), // blocks north window
                FurniturePlacement(furnitureItem: desk, position: SIMD3(2.85, 0, 2.5)), // overlaps chair slightly / far from light
                FurniturePlacement(furnitureItem: chair, position: SIMD3(2.6, 0, 1.95)),
                FurniturePlacement(furnitureItem: planter, position: SIMD3(0.45, 0, 2.75)),
                FurniturePlacement(furnitureItem: lamp, position: SIMD3(0.45, 0, 1.25))
            ],
            roomFeatures: [
                RoomFeature(type: .window, position: SIMD3(1.9, 1.0, 0.0), dimensions: SIMD3(1.5, 1.35, 0.12)),
                RoomFeature(type: .door, position: SIMD3(0.75, 0.0, 3.2), dimensions: SIMD3(0.86, 2.1, 0.12)),
                RoomFeature(type: .outlet, position: SIMD3(3.15, 0.35, 0.05), dimensions: SIMD3(0.14, 0.14, 0.05)),
                RoomFeature(type: .radiator, position: SIMD3(3.75, 0.35, 1.5), dimensions: SIMD3(0.12, 0.65, 0.9))
            ],
            isSpecimen: true
        )
    }

    /// 5.0m × 4.6m warm Nordic living room with generous rug and conversation seating.
    static var nordicLivingRoom: RoomSnapshot {
        let rug = FurnitureItem(
            name: "Wool Area Rug",
            category: .decor,
            dimensions: FurnitureDimensions(width: 2.6, length: 1.8, height: 0.02),
            properties: FurnitureProperties(weight: 16, material: "Undyed Wool", color: "Oat", cost: 390, ecoRating: 5)
        )
        let sofa = FurnitureItem(
            name: "Modular Sofa",
            category: .seating,
            dimensions: FurnitureDimensions(width: 2.3, length: 0.92, height: 0.8),
            properties: FurnitureProperties(weight: 76, material: "Bouclé Hemp", color: "Cream", cost: 1450, ecoRating: 4)
        )
        let table = FurnitureItem(
            name: "Plinth Coffee Table",
            category: .tables,
            dimensions: FurnitureDimensions(width: 1.1, length: 0.65, height: 0.38),
            properties: FurnitureProperties(weight: 22, material: "Ash Wood", color: "Natural", cost: 360, ecoRating: 4)
        )
        let console = FurnitureItem(
            name: "Media Console",
            category: .storage,
            dimensions: FurnitureDimensions(width: 1.7, length: 0.42, height: 0.56),
            properties: FurnitureProperties(weight: 44, material: "FSC Oak", color: "Oak", cost: 520, ecoRating: 4)
        )
        let bookshelf = FurnitureItem(
            name: "Open Shelving Unit",
            category: .storage,
            dimensions: FurnitureDimensions(width: 1.1, length: 0.36, height: 1.85),
            properties: FurnitureProperties(weight: 34, material: "Ash & Steel", color: "Natural", cost: 380, ecoRating: 4)
        )
        let plant = FurnitureItem(
            name: "Olive Tree Planter",
            category: .decor,
            dimensions: FurnitureDimensions(width: 0.55, length: 0.55, height: 1.45),
            properties: FurnitureProperties(weight: 15, material: "Clay", color: "Olive", cost: 140, ecoRating: 5)
        )

        return RoomSnapshot(
            id: UUID(uuidString: "10000000-0000-0000-0000-000000000003")!,
            name: "Nordic Living Room",
            dimensions: RoomDimensions(width: 5.0, length: 4.6, height: 2.8),
            furnitureItems: [
                FurniturePlacement(furnitureItem: rug, position: SIMD3(2.5, 0, 2.3), isFixed: false),
                FurniturePlacement(furnitureItem: sofa, position: SIMD3(2.6, 0, 1.3)),
                FurniturePlacement(furnitureItem: table, position: SIMD3(2.6, 0, 2.3)),
                FurniturePlacement(furnitureItem: console, position: SIMD3(2.5, 0, 4.2)),
                FurniturePlacement(furnitureItem: bookshelf, position: SIMD3(4.55, 0, 2.3), rotation: .pi / 2), // blocks east window
                FurniturePlacement(furnitureItem: plant, position: SIMD3(0.6, 0, 0.7))
            ],
            roomFeatures: [
                RoomFeature(type: .window, position: SIMD3(5.0, 1.0, 2.3), dimensions: SIMD3(0.12, 1.6, 2.0)),
                RoomFeature(type: .door, position: SIMD3(0.75, 0.0, 4.6), dimensions: SIMD3(0.92, 2.1, 0.12)),
                RoomFeature(type: .outlet, position: SIMD3(2.5, 0.35, 4.55), dimensions: SIMD3(0.14, 0.14, 0.05))
            ],
            isSpecimen: true
        )
    }

    /// 3.6m × 3.2m tiny home stress-test layout with tight circulation.
    static var tinyHomeMicroSuite: RoomSnapshot {
        let bed = FurnitureItem(
            name: "Double Bed",
            category: .bedding,
            dimensions: FurnitureDimensions(width: 1.45, length: 1.95, height: 0.65),
            properties: FurnitureProperties(weight: 60, material: "FSC Pine", color: "Natural", cost: 720, ecoRating: 4)
        )
        let desk = FurnitureItem(
            name: "Folding Desk",
            category: .tables,
            dimensions: FurnitureDimensions(width: 1.05, length: 0.55, height: 0.74),
            properties: FurnitureProperties(weight: 18, material: "Cork & Birch", color: "Cork", cost: 240, ecoRating: 5)
        )
        let wardrobe = FurnitureItem(
            name: "Slim Wardrobe",
            category: .storage,
            dimensions: FurnitureDimensions(width: 0.9, length: 0.45, height: 1.95),
            properties: FurnitureProperties(weight: 46, material: "Recycled Plywood", color: "Warm White", cost: 430, ecoRating: 4)
        )
        let fridge = FurnitureItem(
            name: "Compact Fridge",
            category: .appliances,
            dimensions: FurnitureDimensions(width: 0.58, length: 0.6, height: 1.25),
            properties: FurnitureProperties(isMovable: false, weight: 42, material: "Brushed Steel", color: "Steel", cost: 680, ecoRating: 3)
        )
        let stool = FurnitureItem(
            name: "Cork Stool",
            category: .seating,
            dimensions: FurnitureDimensions(width: 0.38, length: 0.38, height: 0.46),
            properties: FurnitureProperties(weight: 5, material: "Cork", color: "Sand", cost: 85, ecoRating: 5)
        )
        let plant = FurnitureItem(
            name: "Hanging Pothos",
            category: .decor,
            dimensions: FurnitureDimensions(width: 0.34, length: 0.34, height: 0.65),
            properties: FurnitureProperties(weight: 4, material: "Ceramic", color: "Sage", cost: 45, ecoRating: 5)
        )

        return RoomSnapshot(
            id: UUID(uuidString: "10000000-0000-0000-0000-000000000004")!,
            name: "Tiny Home Micro-Suite",
            dimensions: RoomDimensions(width: 3.6, length: 3.2, height: 2.45),
            furnitureItems: [
                FurniturePlacement(furnitureItem: bed, position: SIMD3(2.65, 0, 1.15)),
                FurniturePlacement(furnitureItem: wardrobe, position: SIMD3(1.5, 0, 0.35)),
                FurniturePlacement(furnitureItem: desk, position: SIMD3(0.7, 0, 1.35)),
                FurniturePlacement(furnitureItem: stool, position: SIMD3(1.15, 0, 1.55)), // slight pinch near desk
                FurniturePlacement(furnitureItem: fridge, position: SIMD3(3.2, 0, 2.8), isFixed: true),
                FurniturePlacement(furnitureItem: plant, position: SIMD3(0.45, 0, 2.65))
            ],
            roomFeatures: [
                RoomFeature(type: .window, position: SIMD3(1.5, 1.0, 0.0), dimensions: SIMD3(1.2, 1.1, 0.12)),
                RoomFeature(type: .door, position: SIMD3(0.72, 0.0, 3.2), dimensions: SIMD3(0.82, 2.05, 0.12)),
                RoomFeature(type: .outlet, position: SIMD3(0.06, 0.35, 1.4), dimensions: SIMD3(0.05, 0.14, 0.14))
            ],
            isSpecimen: true
        )
    }
}
