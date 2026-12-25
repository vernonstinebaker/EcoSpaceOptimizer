//
//  LayoutSuggestion.swift
//  EcoSpaceOptimizer
//
//  SwiftData persisted suggestion record and Sendable ImprovementMetrics.
//

import Foundation
import SwiftData

@Model
final class LayoutSuggestion {
    var id: UUID
    var title: String
    var suggestionDescription: String
    var beforeLayoutId: UUID
    var afterLayoutId: UUID
    var improvementMetrics: ImprovementMetrics
    var createdAt: Date
    var isApplied: Bool
    var beforeSnapshotData: Data?
    var afterSnapshotData: Data?

    init(
        id: UUID = UUID(),
        title: String,
        description: String,
        beforeLayoutId: UUID,
        afterLayoutId: UUID,
        improvementMetrics: ImprovementMetrics = ImprovementMetrics(),
        createdAt: Date = Date(),
        isApplied: Bool = false,
        beforeSnapshotData: Data? = nil,
        afterSnapshotData: Data? = nil
    ) {
        self.id = id
        self.title = title
        self.suggestionDescription = description
        self.beforeLayoutId = beforeLayoutId
        self.afterLayoutId = afterLayoutId
        self.improvementMetrics = improvementMetrics
        self.createdAt = createdAt
        self.isApplied = isApplied
        self.beforeSnapshotData = beforeSnapshotData
        self.afterSnapshotData = afterSnapshotData
    }

    var improvementPercentage: Double {
        improvementMetrics.overallScore
    }

    var isSignificantImprovement: Bool {
        improvementPercentage >= 5.0
    }
}

nonisolated struct ImprovementMetrics: Codable, Equatable, Hashable, Sendable {
    var spaceEfficiency: Double // 0-100
    var walkwayOptimization: Double // 0-100
    var vibeAlignment: Double // 0-100
    var energyEfficiency: Double // 0-100
    var costSavings: Double // estimated annual savings in USD

    var overallScore: Double {
        let weighted = (spaceEfficiency * 0.25) +
            (walkwayOptimization * 0.25) +
            (vibeAlignment * 0.25) +
            (energyEfficiency * 0.25)
        return min(100.0, max(0.0, weighted))
    }

    init(
        spaceEfficiency: Double = 0.0,
        walkwayOptimization: Double = 0.0,
        vibeAlignment: Double = 0.0,
        energyEfficiency: Double = 0.0,
        costSavings: Double = 0.0
    ) {
        self.spaceEfficiency = spaceEfficiency
        self.walkwayOptimization = walkwayOptimization
        self.vibeAlignment = vibeAlignment
        self.energyEfficiency = energyEfficiency
        self.costSavings = costSavings
    }
}
