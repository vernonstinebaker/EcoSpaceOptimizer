//
//  FurnitureCatalogTests.swift
//  EcoSpaceOptimizerTests
//

import Testing
import Foundation
import SwiftData
@testable import EcoSpaceOptimizer

@Suite("Furniture Catalog & Persistence")
struct FurnitureCatalogTests {
    @MainActor
    @Test func `Catalog loads 24 or more eco-rated items across all 7 categories`() {
        let catalog = FurnitureCatalog(inMemoryPersistence: true)
        #expect(catalog.furnitureItems.count >= 24)
        #expect(Set(catalog.furnitureItems.map(\.category)) == Set(FurnitureCategory.allCases))
        #expect(catalog.furnitureItems.allSatisfy { (1...5).contains($0.properties.ecoRating) })
    }

    @MainActor
    @Test func `Search and category filtering return expected matches`() {
        let catalog = FurnitureCatalog(inMemoryPersistence: true)
        let sofas = catalog.searchItems(matching: "sofa")
        #expect(!sofas.isEmpty)
        #expect(sofas.allSatisfy { $0.name.lowercased().contains("sofa") || $0.category == .seating })

        let lighting = catalog.items(in: .lighting)
        #expect(!lighting.isEmpty)
        #expect(lighting.allSatisfy { $0.category == .lighting })
    }

    @MainActor
    @Test func `Favorites, recently viewed, and custom items persist and resolve properly`() throws {
        let schema = Schema([UserFurnitureItem.self])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        let container = try ModelContainer(for: schema, configurations: [config])
        let manager = FurniturePersistenceManager(modelContainer: container)
        let catalog = FurnitureCatalog(persistenceManager: manager)

        let first = try #require(catalog.furnitureItems.first)
        try manager.addToFavorites(first)
        #expect(manager.isFavorite(first))
        let favs = try manager.getFavoriteItems(from: catalog.furnitureItems)
        #expect(favs.contains(where: { $0.id == first.id }))

        try manager.markAsViewed(first)
        let viewed = try manager.getRecentlyViewed(from: catalog.furnitureItems, limit: 5)
        #expect(viewed.contains(where: { $0.id == first.id }))

        let custom = FurnitureItem(
            name: "Reclaimed Bench",
            category: .seating,
            dimensions: FurnitureDimensions(width: 1.4, length: 0.4, height: 0.45),
            properties: FurnitureProperties(material: "Reclaimed Cedar", cost: 260, ecoRating: 5)
        )
        try manager.saveCustomItem(custom)
        let savedCustoms = try manager.getCustomItems()
        #expect(savedCustoms.contains(where: { $0.name == "Reclaimed Bench" }))

        try manager.removeFromFavorites(first)
        #expect(!manager.isFavorite(first))
    }
}
