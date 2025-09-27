//
//  UserProfile.swift
//  EcoSpaceOptimizer
//
//  Created by opencode on 2025-01-27.
//

import SwiftData
import Foundation

@Model
final class UserProfile {
    var id: UUID
    var name: String
    var spaceSize: SpaceSize
    var vibePreferences: [VibePreference]
    var goals: [UserGoal]
    var createdAt: Date
    var updatedAt: Date

    init(
        id: UUID = UUID(),
        name: String = "",
        spaceSize: SpaceSize = .studio,
        vibePreferences: [VibePreference] = [],
        goals: [UserGoal] = [],
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.spaceSize = spaceSize
        self.vibePreferences = vibePreferences
        self.goals = goals
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

enum SpaceSize: String, Codable {
    case studio = "Studio"
    case oneBedroom = "1 Bedroom"
    case twoBedroom = "2 Bedroom"
    case threeBedroom = "3+ Bedroom"
    case tinyHome = "Tiny Home"
}

enum VibePreference: String, Codable {
    case minimalist = "Minimalist"
    case bohoEco = "Boho Eco"
    case techForward = "Tech Forward"
    case cozy = "Cozy"
    case industrial = "Industrial"
    case scandinavian = "Scandinavian"
}

enum UserGoal: String, Codable {
    case saveEnergy = "Save Energy"
    case declutter = "Declutter"
    case hostMore = "Host More"
    case workFromHome = "Work from Home"
    case familyFriendly = "Family Friendly"
}