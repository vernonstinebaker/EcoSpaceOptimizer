//
//  FurnitureCatalog.swift
//  EcoSpaceOptimizer
//
//  Created by opencode on 2025-01-27.
//

import Foundation
import Combine

@MainActor
class FurnitureCatalog: ObservableObject {
    @Published var furnitureItems: [FurnitureItem] = []
    @Published var categories: [FurnitureCategory] = []
    @Published var isLoading = false
    @Published var error: CatalogError?

    enum CatalogError: LocalizedError {
        case fileNotFound
        case parsingFailed(Error)
        case invalidData

        var errorDescription: String? {
            switch self {
            case .fileNotFound:
                return "Furniture catalog file not found"
            case .parsingFailed(let error):
                return "Failed to parse catalog data: \(error.localizedDescription)"
            case .invalidData:
                return "Invalid catalog data format"
            }
        }
    }

    private let persistenceManager = FurniturePersistenceManager()

    init() {
        loadCatalog()
    }

    func loadCatalog() {
        isLoading = true
        error = nil

        Task { [weak self] in
            do {
                let items = try await self?.loadFurnitureFromBundle() ?? []
                await MainActor.run {
                    guard let self = self else { return }
                    self.furnitureItems = items
                    self.categories = Array(Set(items.map { $0.category })).sorted { $0.displayName < $1.displayName }
                    self.isLoading = false
                }
            } catch let catalogError as CatalogError {
                await MainActor.run {
                    guard let self = self else { return }
                    self.error = catalogError
                    self.isLoading = false
                }
            } catch {
                await MainActor.run { [weak self] in
                    guard let self = self else { return }
                    self.error = .parsingFailed(error)
                    self.isLoading = false
                }
            }
        }
    }

    private func loadFurnitureFromBundle() async throws -> [FurnitureItem] {
        guard let url = Bundle.main.url(forResource: "FurnitureCatalog", withExtension: "json") else {
            // If catalog file doesn't exist, create default catalog
            return createDefaultCatalog()
        }

        let data = try Data(contentsOf: url)
        let decoder = JSONDecoder()
        let catalogData = try decoder.decode(FurnitureCatalogData.self, from: data)

        return catalogData.items.map { catalogItem in
            FurnitureItem(
                id: catalogItem.id,
                name: catalogItem.name,
                category: catalogItem.category,
                dimensions: catalogItem.dimensions,
                properties: catalogItem.properties
            )
        }
    }

    private func createDefaultCatalog() -> [FurnitureItem] {
        // Create a basic set of common furniture items
        return [
            // Seating
            FurnitureItem(
                name: "Armchair",
                category: .seating,
                dimensions: FurnitureDimensions(width: 0.8, length: 0.9, height: 0.9),
                properties: FurnitureProperties(weight: 25.0, material: "Fabric", cost: 450.0)
            ),
            FurnitureItem(
                name: "Dining Chair",
                category: .seating,
                dimensions: FurnitureDimensions(width: 0.5, length: 0.6, height: 0.9),
                properties: FurnitureProperties(weight: 8.0, material: "Wood", cost: 120.0)
            ),
            FurnitureItem(
                name: "Sofa (3-seater)",
                category: .seating,
                dimensions: FurnitureDimensions(width: 2.2, length: 0.9, height: 0.8),
                properties: FurnitureProperties(weight: 80.0, material: "Fabric", cost: 1200.0)
            ),

            // Tables
            FurnitureItem(
                name: "Dining Table",
                category: .tables,
                dimensions: FurnitureDimensions(width: 1.8, length: 0.9, height: 0.75),
                properties: FurnitureProperties(weight: 45.0, material: "Wood", cost: 800.0)
            ),
            FurnitureItem(
                name: "Coffee Table",
                category: .tables,
                dimensions: FurnitureDimensions(width: 1.2, length: 0.6, height: 0.45),
                properties: FurnitureProperties(weight: 20.0, material: "Wood/Glass", cost: 250.0)
            ),
            FurnitureItem(
                name: "Desk",
                category: .tables,
                dimensions: FurnitureDimensions(width: 1.5, length: 0.75, height: 0.75),
                properties: FurnitureProperties(weight: 35.0, material: "Wood", cost: 300.0)
            ),

            // Storage
            FurnitureItem(
                name: "Bookshelf (5-tier)",
                category: .storage,
                dimensions: FurnitureDimensions(width: 0.8, length: 0.3, height: 1.8),
                properties: FurnitureProperties(weight: 40.0, material: "Wood", cost: 200.0)
            ),
            FurnitureItem(
                name: "Dresser (6-drawer)",
                category: .storage,
                dimensions: FurnitureDimensions(width: 1.5, length: 0.5, height: 0.8),
                properties: FurnitureProperties(weight: 60.0, material: "Wood", cost: 600.0)
            ),

            // Lighting
            FurnitureItem(
                name: "Floor Lamp",
                category: .lighting,
                dimensions: FurnitureDimensions(width: 0.4, length: 0.4, height: 1.7),
                properties: FurnitureProperties(weight: 12.0, material: "Metal", cost: 150.0)
            ),
            FurnitureItem(
                name: "Table Lamp",
                category: .lighting,
                dimensions: FurnitureDimensions(width: 0.3, length: 0.3, height: 0.6),
                properties: FurnitureProperties(weight: 3.0, material: "Ceramic", cost: 80.0)
            ),

            // Decor
            FurnitureItem(
                name: "Plant (Large)",
                category: .decor,
                dimensions: FurnitureDimensions(width: 0.5, length: 0.5, height: 1.2),
                properties: FurnitureProperties(weight: 15.0, material: "Ceramic", cost: 120.0)
            ),
            FurnitureItem(
                name: "Rug (8x10 ft)",
                category: .decor,
                dimensions: FurnitureDimensions(width: 2.4, length: 3.0, height: 0.02),
                properties: FurnitureProperties(weight: 25.0, material: "Wool", cost: 400.0)
            ),

            // Appliances
            FurnitureItem(
                name: "Refrigerator",
                category: .appliances,
                dimensions: FurnitureDimensions(width: 0.7, length: 0.7, height: 1.7),
                properties: FurnitureProperties(isMovable: false, weight: 120.0, material: "Metal", cost: 1500.0)
            ),

            // Bedding
            FurnitureItem(
                name: "Queen Bed Frame",
                category: .bedding,
                dimensions: FurnitureDimensions(width: 1.6, length: 2.0, height: 0.8),
                properties: FurnitureProperties(weight: 70.0, material: "Wood", cost: 800.0)
            )
        ]
    }

    // MARK: - Filtering and Search

    func items(in category: FurnitureCategory) -> [FurnitureItem] {
        furnitureItems.filter { $0.category == category }
    }

    func searchItems(matching query: String) -> [FurnitureItem] {
        guard !query.isEmpty else { return furnitureItems }

        let lowercasedQuery = query.lowercased()
        return furnitureItems.filter { item in
            item.name.lowercased().contains(lowercasedQuery) ||
            item.category.displayName.lowercased().contains(lowercasedQuery) ||
            item.properties.material.lowercased().contains(lowercasedQuery)
        }
    }

    func items(withPriceRange minPrice: Double?, maxPrice: Double?) -> [FurnitureItem] {
        furnitureItems.filter { item in
            let price = item.properties.cost
            let meetsMin = minPrice == nil || price >= minPrice!
            let meetsMax = maxPrice == nil || price <= maxPrice!
            return meetsMin && meetsMax
        }
    }

    func itemsSorted(by sortOption: SortOption) -> [FurnitureItem] {
        switch sortOption {
        case .name:
            return furnitureItems.sorted { $0.name < $1.name }
        case .priceLowToHigh:
            return furnitureItems.sorted { $0.properties.cost < $1.properties.cost }
        case .priceHighToLow:
            return furnitureItems.sorted { $0.properties.cost > $1.properties.cost }
        case .size:
            return furnitureItems.sorted { $0.area > $1.area }
        }
    }

    enum SortOption {
        case name
        case priceLowToHigh
        case priceHighToLow
        case size
    }

    // MARK: - Favorites and Persistence

    func addToFavorites(_ item: FurnitureItem) async throws {
        try await persistenceManager.addToFavorites(item)
    }

    func removeFromFavorites(_ item: FurnitureItem) async throws {
        try await persistenceManager.removeFromFavorites(item)
    }

    func isFavorite(_ item: FurnitureItem) async -> Bool {
        (try? await persistenceManager.isFavorite(item)) ?? false
    }

    func getFavoriteItems() async -> [FurnitureItem] {
        (try? await persistenceManager.getFavoriteItems()) ?? []
    }

    func markAsViewed(_ item: FurnitureItem) async {
        try? await persistenceManager.markAsViewed(item)
    }

    func getRecentlyViewed(limit: Int = 10) async -> [FurnitureItem] {
        (try? await persistenceManager.getRecentlyViewed(limit: limit)) ?? []
    }

    func saveCustomItem(_ item: FurnitureItem) async throws {
        try await persistenceManager.saveCustomItem(item)
    }

    func getCustomItems() async -> [FurnitureItem] {
        (try? await persistenceManager.getCustomItems()) ?? []
    }
}

// MARK: - Data Structures for JSON Parsing

private struct FurnitureCatalogData: Codable {
    let items: [FurnitureCatalogItem]
}

private struct FurnitureCatalogItem: Codable {
    let id: UUID
    let name: String
    let category: FurnitureCategory
    let dimensions: FurnitureDimensions
    let properties: FurnitureProperties
}