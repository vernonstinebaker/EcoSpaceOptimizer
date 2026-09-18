//
//  FurniturePersistence.swift
//  EcoSpaceOptimizer
//
//  Created by opencode on 2025-01-27.
//

import SwiftData
import Foundation

@Model
final class UserFurnitureItem {
    var id: UUID
    var baseItemId: UUID?
    var customName: String?
    var customDimensions: FurnitureDimensions?
    var customProperties: FurnitureProperties?
    var isFavorite: Bool
    var dateAdded: Date
    var lastViewed: Date?

    // Relationship to base catalog item (if it's a modified catalog item)
    var baseItem: FurnitureItem? {
        get {
            // This would need to be resolved from the catalog
            // For now, return nil - this is a simplified implementation
            return nil
        }
    }

    init(
        baseItemId: UUID? = nil,
        customName: String? = nil,
        customDimensions: FurnitureDimensions? = nil,
        customProperties: FurnitureProperties? = nil,
        isFavorite: Bool = false,
        dateAdded: Date = Date(),
        lastViewed: Date? = nil
    ) {
        self.id = UUID()
        self.baseItemId = baseItemId
        self.customName = customName
        self.customDimensions = customDimensions
        self.customProperties = customProperties
        self.isFavorite = isFavorite
        self.dateAdded = dateAdded
        self.lastViewed = lastViewed
    }

    // Convert to FurnitureItem for use in layouts
    func toFurnitureItem(baseItem: FurnitureItem? = nil) -> FurnitureItem {
        let effectiveName = customName ?? baseItem?.name ?? "Custom Item"
        let effectiveDimensions = customDimensions ?? baseItem?.dimensions ?? FurnitureDimensions(width: 1.0, length: 1.0, height: 1.0)
        let effectiveProperties = customProperties ?? baseItem?.properties ?? FurnitureProperties()
        let effectiveCategory = baseItem?.category ?? .decor

        return FurnitureItem(
            id: id,
            name: effectiveName,
            category: effectiveCategory,
            dimensions: effectiveDimensions,
            properties: effectiveProperties
        )
    }
}

@MainActor
class FurniturePersistenceManager {
    private let modelContainer: ModelContainer
    private let modelContext: ModelContext

    init() {
        do {
            let schema = Schema([UserFurnitureItem.self])
            let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
            modelContainer = try ModelContainer(for: schema, configurations: [modelConfiguration])
            modelContext = ModelContext(modelContainer)
        } catch {
            fatalError("Failed to initialize model container: \(error)")
        }
    }

    // MARK: - Favorites

    func addToFavorites(_ item: FurnitureItem) async throws {
        let userItem = UserFurnitureItem(
            baseItemId: item.id,
            isFavorite: true
        )
        modelContext.insert(userItem)
        try modelContext.save()
    }

    func removeFromFavorites(_ item: FurnitureItem) async throws {
        let itemId = item.id
        let descriptor = FetchDescriptor<UserFurnitureItem>(
            predicate: #Predicate { $0.baseItemId == itemId && $0.isFavorite == true }
        )

        let results = try modelContext.fetch(descriptor)
        for userItem in results {
            modelContext.delete(userItem)
        }
        try modelContext.save()
    }

    func isFavorite(_ item: FurnitureItem) async -> Bool {
        let itemId = item.id
        let descriptor = FetchDescriptor<UserFurnitureItem>(
            predicate: #Predicate { $0.baseItemId == itemId && $0.isFavorite == true }
        )

        let count = (try? modelContext.fetchCount(descriptor)) ?? 0
        return count > 0
    }

    func getFavoriteItems() async throws -> [FurnitureItem] {
        let descriptor = FetchDescriptor<UserFurnitureItem>(
            predicate: #Predicate { $0.isFavorite == true },
            sortBy: [SortDescriptor(\.dateAdded, order: .reverse)]
        )

        let userItems = try modelContext.fetch(descriptor)
        // Note: In a real implementation, you'd resolve these against the catalog
        // For now, return empty array as we don't have the catalog reference here
        _ = userItems
        return []
    }

    // MARK: - Recently Viewed

    func markAsViewed(_ item: FurnitureItem) async throws {
        let itemId = item.id
        let descriptor = FetchDescriptor<UserFurnitureItem>(
            predicate: #Predicate { $0.baseItemId == itemId }
        )

        let results = try modelContext.fetch(descriptor)

        if let existingItem = results.first {
            existingItem.lastViewed = Date()
        } else {
            let userItem = UserFurnitureItem(
                baseItemId: item.id,
                lastViewed: Date()
            )
            modelContext.insert(userItem)
        }

        try modelContext.save()
    }

    func getRecentlyViewed(limit: Int = 10) async throws -> [FurnitureItem] {
        let descriptor = FetchDescriptor<UserFurnitureItem>(
            predicate: #Predicate { $0.lastViewed != nil },
            sortBy: [SortDescriptor(\.lastViewed, order: .reverse)]
        )

        let userItems = try modelContext.fetch(descriptor).prefix(limit)
        // Note: In a real implementation, you'd resolve these against the catalog
        _ = userItems
        return []
    }

    // MARK: - Custom Items

    func saveCustomItem(_ item: FurnitureItem) async throws {
        let userItem = UserFurnitureItem(
            customName: item.name,
            customDimensions: item.dimensions,
            customProperties: item.properties,
            isFavorite: false
        )
        modelContext.insert(userItem)
        try modelContext.save()
    }

    func getCustomItems() async throws -> [FurnitureItem] {
        let descriptor = FetchDescriptor<UserFurnitureItem>(
            predicate: #Predicate { $0.baseItemId == nil }, // Custom items have no base item
            sortBy: [SortDescriptor(\.dateAdded, order: .reverse)]
        )

        let userItems = try modelContext.fetch(descriptor)
        return userItems.map { $0.toFurnitureItem() }
    }

    func updateCustomItem(_ item: FurnitureItem) async throws {
        let itemId = item.id
        let descriptor = FetchDescriptor<UserFurnitureItem>(
            predicate: #Predicate { $0.id == itemId }
        )

        let results = try modelContext.fetch(descriptor)
        if let userItem = results.first {
            userItem.customName = item.name
            userItem.customDimensions = item.dimensions
            userItem.customProperties = item.properties
            try modelContext.save()
        }
    }

    func deleteCustomItem(_ item: FurnitureItem) async throws {
        let itemId = item.id
        let descriptor = FetchDescriptor<UserFurnitureItem>(
            predicate: #Predicate { $0.id == itemId }
        )

        let results = try modelContext.fetch(descriptor)
        for userItem in results {
            modelContext.delete(userItem)
        }
        try modelContext.save()
    }

    // MARK: - Statistics

    func getUsageStatistics() async throws -> FurnitureUsageStats {
        let allItems = try modelContext.fetch(FetchDescriptor<UserFurnitureItem>())

        let favoriteCount = allItems.filter { $0.isFavorite }.count
        let customCount = allItems.filter { $0.baseItemId == nil }.count
        let viewedCount = allItems.filter { $0.lastViewed != nil }.count

        return FurnitureUsageStats(
            totalItems: allItems.count,
            favoriteCount: favoriteCount,
            customCount: customCount,
            viewedCount: viewedCount
        )
    }
}

struct FurnitureUsageStats {
    let totalItems: Int
    let favoriteCount: Int
    let customCount: Int
    let viewedCount: Int

    var mostUsedCategory: String {
        // This would require more complex analysis
        // For now, return a placeholder
        return "Seating"
    }
}