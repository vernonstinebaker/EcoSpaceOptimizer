//
//  FurniturePersistence.swift
//  EcoSpaceOptimizer
//
//  SwiftData persistence for favorites, recently viewed, and custom furniture items.
//

import Foundation
import SwiftData

@Model
final class UserFurnitureItem {
    var id: UUID
    var baseItemId: UUID?
    var customName: String?
    var customCategoryRaw: String?
    var customDimensions: FurnitureDimensions?
    var customProperties: FurnitureProperties?
    var isFavorite: Bool
    var dateAdded: Date
    var lastViewed: Date?

    init(
        id: UUID = UUID(),
        baseItemId: UUID? = nil,
        customName: String? = nil,
        customCategoryRaw: String? = nil,
        customDimensions: FurnitureDimensions? = nil,
        customProperties: FurnitureProperties? = nil,
        isFavorite: Bool = false,
        dateAdded: Date = Date(),
        lastViewed: Date? = nil
    ) {
        self.id = id
        self.baseItemId = baseItemId
        self.customName = customName
        self.customCategoryRaw = customCategoryRaw
        self.customDimensions = customDimensions
        self.customProperties = customProperties
        self.isFavorite = isFavorite
        self.dateAdded = dateAdded
        self.lastViewed = lastViewed
    }

    func toFurnitureItem(baseItem: FurnitureItem? = nil) -> FurnitureItem {
        let effectiveCategory = customCategoryRaw.flatMap { FurnitureCategory(rawValue: $0) } ?? baseItem?.category ?? .decor
        return FurnitureItem(
            id: id,
            name: customName ?? baseItem?.name ?? "Custom Item",
            category: effectiveCategory,
            dimensions: customDimensions ?? baseItem?.dimensions ?? FurnitureDimensions(width: 1.0, length: 0.6, height: 0.8),
            properties: customProperties ?? baseItem?.properties ?? FurnitureProperties()
        )
    }
}

@MainActor
final class FurniturePersistenceManager {
    private let modelContainer: ModelContainer
    private let modelContext: ModelContext

    init(modelContainer: ModelContainer) {
        self.modelContainer = modelContainer
        self.modelContext = ModelContext(modelContainer)
    }

    init(inMemoryOnly: Bool = false) {
        let schema = Schema([UserFurnitureItem.self])
        do {
            let config = ModelConfiguration("FurnitureUserItems", schema: schema, isStoredInMemoryOnly: inMemoryOnly, cloudKitDatabase: .none)
            modelContainer = try ModelContainer(for: schema, configurations: [config])
            modelContext = ModelContext(modelContainer)
        } catch {
            do {
                let fallback = ModelConfiguration("FurnitureUserItemsFallback", schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
                modelContainer = try ModelContainer(for: schema, configurations: [fallback])
                modelContext = ModelContext(modelContainer)
            } catch {
                fatalError("Failed to initialize furniture model container: \(error)")
            }
        }
    }

    // MARK: - Favorites

    func addToFavorites(_ item: FurnitureItem) throws {
        let itemId = item.id
        let descriptor = FetchDescriptor<UserFurnitureItem>(
            predicate: #Predicate { $0.baseItemId == itemId }
        )
        if let existing = try modelContext.fetch(descriptor).first {
            existing.isFavorite = true
        } else {
            let userItem = UserFurnitureItem(baseItemId: item.id, isFavorite: true)
            modelContext.insert(userItem)
        }
        try modelContext.save()
    }

    func removeFromFavorites(_ item: FurnitureItem) throws {
        let itemId = item.id
        let descriptor = FetchDescriptor<UserFurnitureItem>(
            predicate: #Predicate { $0.baseItemId == itemId && $0.isFavorite == true }
        )
        let results = try modelContext.fetch(descriptor)
        for userItem in results {
            if userItem.lastViewed != nil {
                userItem.isFavorite = false
            } else {
                modelContext.delete(userItem)
            }
        }
        try modelContext.save()
    }

    func isFavorite(_ item: FurnitureItem) -> Bool {
        let itemId = item.id
        let descriptor = FetchDescriptor<UserFurnitureItem>(
            predicate: #Predicate { $0.baseItemId == itemId && $0.isFavorite == true }
        )
        return ((try? modelContext.fetchCount(descriptor)) ?? 0) > 0
    }

    func getFavoriteItems(from catalogItems: [FurnitureItem]) throws -> [FurnitureItem] {
        let descriptor = FetchDescriptor<UserFurnitureItem>(
            predicate: #Predicate { $0.isFavorite == true },
            sortBy: [SortDescriptor(\.dateAdded, order: .reverse)]
        )
        let byID = Dictionary(uniqueKeysWithValues: catalogItems.map { ($0.id, $0) })
        let userItems = try modelContext.fetch(descriptor)
        return userItems.compactMap { entry in
            guard let baseID = entry.baseItemId else { return nil }
            return byID[baseID]
        }
    }

    // MARK: - Recently Viewed

    func markAsViewed(_ item: FurnitureItem) throws {
        let itemId = item.id
        let descriptor = FetchDescriptor<UserFurnitureItem>(
            predicate: #Predicate { $0.baseItemId == itemId }
        )
        if let existing = try modelContext.fetch(descriptor).first {
            existing.lastViewed = Date()
        } else {
            let userItem = UserFurnitureItem(baseItemId: item.id, lastViewed: Date())
            modelContext.insert(userItem)
        }
        try modelContext.save()
    }

    func getRecentlyViewed(from catalogItems: [FurnitureItem], limit: Int = 10) throws -> [FurnitureItem] {
        let descriptor = FetchDescriptor<UserFurnitureItem>(
            predicate: #Predicate { $0.lastViewed != nil },
            sortBy: [SortDescriptor(\.lastViewed, order: .reverse)]
        )
        let byID = Dictionary(uniqueKeysWithValues: catalogItems.map { ($0.id, $0) })
        let userItems = try modelContext.fetch(descriptor).prefix(limit)
        return userItems.compactMap { entry in
            guard let baseID = entry.baseItemId else { return nil }
            return byID[baseID]
        }
    }

    // MARK: - Custom Items

    func saveCustomItem(_ item: FurnitureItem) throws {
        let userItem = UserFurnitureItem(
            id: item.id,
            baseItemId: nil,
            customName: item.name,
            customCategoryRaw: item.category.rawValue,
            customDimensions: item.dimensions,
            customProperties: item.properties,
            isFavorite: false
        )
        modelContext.insert(userItem)
        try modelContext.save()
    }

    func getCustomItems() throws -> [FurnitureItem] {
        let descriptor = FetchDescriptor<UserFurnitureItem>(
            predicate: #Predicate { $0.baseItemId == nil },
            sortBy: [SortDescriptor(\.dateAdded, order: .reverse)]
        )
        let userItems = try modelContext.fetch(descriptor)
        return userItems.map { $0.toFurnitureItem() }
    }

    func deleteCustomItem(_ item: FurnitureItem) throws {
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
}
