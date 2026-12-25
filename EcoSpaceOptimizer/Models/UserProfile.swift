//
//  UserProfile.swift
//  EcoSpaceOptimizer
//
//  SwiftData user preferences model and Sendable enums.
//

import Foundation
import SwiftData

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
        vibePreferences: [VibePreference] = [.bohoEco, .minimalist],
        goals: [UserGoal] = [.saveEnergy, .declutter],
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

nonisolated enum SpaceSize: String, Codable, CaseIterable, Hashable, Identifiable, Sendable {
    case studio = "Studio"
    case oneBedroom = "1 Bedroom"
    case twoBedroom = "2 Bedroom"
    case threeBedroom = "3+ Bedroom"
    case tinyHome = "Tiny Home"

    var id: String { rawValue }
}

nonisolated enum VibePreference: String, Codable, CaseIterable, Hashable, Identifiable, Sendable {
    case minimalist = "Minimalist"
    case bohoEco = "Boho Eco"
    case techForward = "Tech Forward"
    case cozy = "Cozy"
    case industrial = "Industrial"
    case scandinavian = "Scandinavian"

    var id: String { rawValue }

    var symbolName: String {
        switch self {
        case .minimalist: return "square.grid.2x2"
        case .bohoEco: return "leaf"
        case .techForward: return "desktopcomputer"
        case .cozy: return "sofa"
        case .industrial: return "cube.transparent"
        case .scandinavian: return "sun.max"
        }
    }
}

nonisolated enum UserGoal: String, Codable, CaseIterable, Hashable, Identifiable, Sendable {
    case saveEnergy = "Save Energy"
    case declutter = "Declutter"
    case hostMore = "Host More"
    case workFromHome = "Work from Home"
    case familyFriendly = "Family Friendly"

    var id: String { rawValue }
}
