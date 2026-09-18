//
//  LayoutSuggestion.swift
//  EcoSpaceOptimizer
//
//  Created by opencode on 2025-01-27.
//

import SwiftData
import Foundation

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

    init(
        id: UUID = UUID(),
        title: String,
        description: String,
        beforeLayoutId: UUID,
        afterLayoutId: UUID,
        improvementMetrics: ImprovementMetrics = ImprovementMetrics(),
        createdAt: Date = Date(),
        isApplied: Bool = false
    ) {
        self.id = id
        self.title = title
        self.suggestionDescription = description
        self.beforeLayoutId = beforeLayoutId
        self.afterLayoutId = afterLayoutId
        self.improvementMetrics = improvementMetrics
        self.createdAt = createdAt
        self.isApplied = isApplied
    }

    // Computed properties
    var improvementPercentage: Double {
        improvementMetrics.overallScore
    }

    var isSignificantImprovement: Bool {
        improvementPercentage > 15.0 // More than 15% improvement
    }
}

struct ImprovementMetrics: Codable, Sendable {
    var spaceEfficiency: Double // 0-100, higher is better
    var walkwayOptimization: Double // 0-100, higher is better
    var vibeAlignment: Double // 0-100, higher is better
    var energyEfficiency: Double // 0-100, higher is better
    var costSavings: Double // estimated annual savings in USD

    var overallScore: Double {
        // Weighted average of all metrics
        let weights = [0.25, 0.25, 0.25, 0.15, 0.10] // Sum to 1.0
        let scores = [spaceEfficiency, walkwayOptimization, vibeAlignment, energyEfficiency, costSavings / 100.0] // Normalize cost
        return zip(weights, scores).map(*).reduce(0, +)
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