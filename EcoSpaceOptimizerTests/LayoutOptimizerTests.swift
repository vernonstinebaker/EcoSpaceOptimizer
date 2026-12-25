//
//  LayoutOptimizerTests.swift
//  EcoSpaceOptimizerTests
//

import Testing
import Foundation
@testable import EcoSpaceOptimizer

@Suite("Layout Optimizer Engine")
struct LayoutOptimizerTests {
    private let engine = LayoutOptimizerEngine()
    private let analyzer = SpatialAnalyzer()

    @Test func `Optimizer keeps all movable items inside room bounds and preserves fixed items`() {
        let specimen = RoomSpecimenLibrary.sunlitStudioLoft
        var items = specimen.furnitureItems
        let fixedID = items[0].id
        items[0].isFixed = true
        let fixedPosition = items[0].position
        let room = RoomSnapshot(
            id: specimen.id,
            name: specimen.name,
            dimensions: specimen.dimensions,
            furnitureItems: items,
            roomFeatures: specimen.roomFeatures
        )

        let proposals = engine.generateProposals(for: room, vibes: [.minimalist, .bohoEco])
        #expect(proposals.count == 3)

        for proposal in proposals {
            #expect(proposal.afterAnalysis.outOfBoundsItemIDs.isEmpty)
            let afterFixed = proposal.afterSnapshot.furnitureItems.first { $0.id == fixedID }
            #expect(afterFixed?.position == fixedPosition)
        }
    }

    @Test func `Optimizer produces 3 distinct proposals with real before and after scores`() {
        let room = RoomSpecimenLibrary.compactHomeOffice
        let proposals = engine.generateProposals(for: room, vibes: [.bohoEco])

        #expect(proposals.count == 3)
        let titles = Set(proposals.map(\.title))
        #expect(titles.count == 3)

        let best = proposals.max { $0.afterAnalysis.overallScore < $1.afterAnalysis.overallScore }!
        #expect(best.afterAnalysis.overallScore >= best.beforeAnalysis.overallScore)
        #expect(best.afterAnalysis.collisions.isEmpty)
    }

    @Test func `Optimizer handles empty room safely without crashing`() {
        let empty = RoomSnapshot(
            name: "Empty",
            dimensions: RoomDimensions(width: 4.0, length: 4.0, height: 2.5),
            furnitureItems: [],
            roomFeatures: []
        )
        let proposals = engine.generateProposals(for: empty, vibes: [])
        #expect(proposals.isEmpty)
    }

    @Test func `Optimizer handles crowded room cleanly with bounded output`() {
        let room = RoomSpecimenLibrary.tinyHomeMicroSuite
        let before = analyzer.analyze(room, vibes: [.minimalist])
        let proposals = engine.generateProposals(for: room, vibes: [.minimalist])

        #expect(proposals.count == 3)
        for p in proposals {
            #expect(p.afterAnalysis.outOfBoundsItemIDs.isEmpty)
            #expect(p.beforeAnalysis.overallScore == before.overallScore)
            #expect(p.afterAnalysis.overallScore >= 0 && p.afterAnalysis.overallScore <= 100)
        }
    }
}
