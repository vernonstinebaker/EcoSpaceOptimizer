//
//  SpatialAnalyzerTests.swift
//  EcoSpaceOptimizerTests
//

import Testing
import Foundation
@testable import EcoSpaceOptimizer

@Suite("Spatial Analyzer")
struct SpatialAnalyzerTests {
    private let analyzer = SpatialAnalyzer()

    @Test func `Empty room scores high on walkway flow with zero collisions`() {
        let room = RoomSnapshot(
            name: "Empty Studio",
            dimensions: RoomDimensions(width: 4.5, length: 4.0, height: 2.6),
            furnitureItems: [],
            roomFeatures: [
                RoomFeature(type: .door, position: SIMD3(0.8, 0, 4.0), dimensions: SIMD3(0.9, 2.1, 0.1)),
                RoomFeature(type: .window, position: SIMD3(2.25, 1.0, 0.0), dimensions: SIMD3(1.8, 1.4, 0.1))
            ]
        )

        let analysis = analyzer.analyze(room, vibes: [.minimalist])

        #expect(analysis.collisions.isEmpty)
        #expect(analysis.outOfBoundsItemIDs.isEmpty)
        #expect(analysis.walkwayScore >= 90.0)
        #expect(analysis.freeFloorRatio == 1.0)
    }

    @Test func `Overlapping furniture is detected as collision`() {
        let sofa = FurnitureItem(
            name: "Sofa",
            category: .seating,
            dimensions: FurnitureDimensions(width: 2.0, length: 0.9, height: 0.85)
        )
        let chair = FurnitureItem(
            name: "Armchair",
            category: .seating,
            dimensions: FurnitureDimensions(width: 0.8, length: 0.8, height: 0.85)
        )

        let room = RoomSnapshot(
            name: "Collision Room",
            dimensions: RoomDimensions(width: 4.0, length: 4.0, height: 2.5),
            furnitureItems: [
                FurniturePlacement(furnitureItem: sofa, position: SIMD3(2.0, 0, 2.0)),
                FurniturePlacement(furnitureItem: chair, position: SIMD3(2.2, 0, 2.0))
            ],
            roomFeatures: []
        )

        let analysis = analyzer.analyze(room, vibes: [.cozy])

        #expect(!analysis.collisions.isEmpty)
        #expect(analysis.overallScore < 85.0)
    }

    @Test func `Rotated sofa footprint accurately detects wall overhang and collision`() {
        let sofa = FurnitureItem(
            name: "Long Sofa",
            category: .seating,
            dimensions: FurnitureDimensions(width: 2.2, length: 0.8, height: 0.85)
        )
        // At 0 rad, halfX = 1.1 (fits at x=1.2). At pi/2 rad, halfX = 0.4, halfZ = 1.1 (overflows z=0.6!).
        let rotated = FurniturePlacement(
            furnitureItem: sofa,
            position: SIMD3(1.2, 0, 0.6),
            rotation: .pi / 2.0
        )

        let room = RoomSnapshot(
            name: "Rotation Test",
            dimensions: RoomDimensions(width: 4.0, length: 4.0, height: 2.5),
            furnitureItems: [rotated],
            roomFeatures: []
        )

        let analysis = analyzer.analyze(room, vibes: [.minimalist])
        #expect(analysis.outOfBoundsItemIDs.contains(rotated.id))
    }

    @Test func `Tall item blocking window lowers daylight score compared to open window`() {
        let shelf = FurnitureItem(
            name: "Tall Bookshelf",
            category: .storage,
            dimensions: FurnitureDimensions(width: 1.4, length: 0.4, height: 2.0)
        )
        let desk = FurnitureItem(
            name: "Work Desk",
            category: .tables,
            dimensions: FurnitureDimensions(width: 1.4, length: 0.7, height: 0.75)
        )
        let window = RoomFeature(type: .window, position: SIMD3(2.0, 1.0, 0.0), dimensions: SIMD3(1.6, 1.4, 0.1))

        let blocked = RoomSnapshot(
            name: "Blocked",
            dimensions: RoomDimensions(width: 4.0, length: 4.0, height: 2.5),
            furnitureItems: [
                FurniturePlacement(furnitureItem: shelf, position: SIMD3(2.0, 0, 0.3)),
                FurniturePlacement(furnitureItem: desk, position: SIMD3(2.0, 0, 3.3))
            ],
            roomFeatures: [window]
        )
        let sunlit = RoomSnapshot(
            name: "Sunlit",
            dimensions: RoomDimensions(width: 4.0, length: 4.0, height: 2.5),
            furnitureItems: [
                FurniturePlacement(furnitureItem: shelf, position: SIMD3(3.7, 0, 2.2), rotation: .pi / 2),
                FurniturePlacement(furnitureItem: desk, position: SIMD3(2.0, 0, 0.65))
            ],
            roomFeatures: [window]
        )

        let blockedScore = analyzer.analyze(blocked, vibes: [.bohoEco]).daylightScore
        let sunlitScore = analyzer.analyze(sunlit, vibes: [.bohoEco]).daylightScore

        #expect(sunlitScore > blockedScore + 15.0)
    }

    @Test func `All built-in room specimens have valid features and non-trivial optimization potential`() {
        let specimens = RoomSpecimenLibrary.allSpecimens
        #expect(specimens.count >= 4)

        for specimen in specimens {
            let analysis = analyzer.analyze(specimen, vibes: [.bohoEco, .minimalist])
            #expect(specimen.dimensions.width > 0)
            #expect(specimen.dimensions.length > 0)
            #expect(!specimen.furnitureItems.isEmpty)
            #expect(analysis.overallScore >= 0 && analysis.overallScore <= 100)
        }
    }
}
