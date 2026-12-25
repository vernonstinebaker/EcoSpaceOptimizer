//
//  FurnitureCatalog.swift
//  EcoSpaceOptimizer
//
//  @Observable @MainActor furniture catalog with 28 eco-rated pieces across
//  all 7 categories, backed by local SwiftData persistence.
//

import Foundation
import Observation

@Observable
@MainActor
final class FurnitureCatalog {
    var furnitureItems: [FurnitureItem] = []
    var customItems: [FurnitureItem] = []
    var favoriteIDs: Set<UUID> = []
    var isLoading = false
    var error: CatalogError?

    enum CatalogError: LocalizedError {
        case fileNotFound
        case parsingFailed(Error)
        case invalidData

        var errorDescription: String? {
            switch self {
            case .fileNotFound: return "Furniture catalog file not found."
            case .parsingFailed(let error): return "Failed to parse catalog data: \(error.localizedDescription)"
            case .invalidData: return "Invalid catalog data format."
            }
        }
    }

    enum SortOption: String, CaseIterable, Identifiable, Sendable {
        case name = "Name"
        case ecoRating = "Eco Rating"
        case priceLowToHigh = "Price: Low–High"
        case priceHighToLow = "Price: High–Low"
        case size = "Footprint"

        var id: String { rawValue }
        var displayName: String { rawValue }
    }

    let persistenceManager: FurniturePersistenceManager

    var categories: [FurnitureCategory] {
        FurnitureCategory.allCases
    }

    var allItems: [FurnitureItem] {
        customItems + furnitureItems
    }

    init(persistenceManager: FurniturePersistenceManager? = nil, inMemoryPersistence: Bool = false) {
        if let persistenceManager {
            self.persistenceManager = persistenceManager
        } else {
            self.persistenceManager = FurniturePersistenceManager(inMemoryOnly: inMemoryPersistence)
        }
        loadCatalog()
    }

    func loadCatalog() {
        isLoading = true
        error = nil

        if let url = Bundle.main.url(forResource: "FurnitureCatalog", withExtension: "json"),
           let data = try? Data(contentsOf: url),
           let decoded = try? JSONDecoder().decode(FurnitureCatalogData.self, from: data) {
            furnitureItems = decoded.items
        } else {
            furnitureItems = Self.defaultCatalog
        }

        reloadUserState()
        isLoading = false
    }

    func reloadUserState() {
        let favItems = (try? persistenceManager.getFavoriteItems(from: allItems)) ?? []
        favoriteIDs = Set(favItems.map(\.id))
        customItems = (try? persistenceManager.getCustomItems()) ?? []
    }

    func items(in category: FurnitureCategory) -> [FurnitureItem] {
        allItems.filter { $0.category == category }
    }

    func searchItems(matching query: String) -> [FurnitureItem] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return allItems }
        let lower = trimmed.lowercased()
        return allItems.filter { item in
            item.name.lowercased().contains(lower) ||
            item.category.displayName.lowercased().contains(lower) ||
            item.properties.material.lowercased().contains(lower)
        }
    }

    func isFavorite(_ item: FurnitureItem) -> Bool {
        favoriteIDs.contains(item.id)
    }

    func toggleFavorite(_ item: FurnitureItem) {
        do {
            if favoriteIDs.contains(item.id) {
                try persistenceManager.removeFromFavorites(item)
                favoriteIDs.remove(item.id)
            } else {
                try persistenceManager.addToFavorites(item)
                favoriteIDs.insert(item.id)
            }
        } catch {
            self.error = .parsingFailed(error)
        }
    }

    func markAsViewed(_ item: FurnitureItem) {
        try? persistenceManager.markAsViewed(item)
    }

    func getRecentlyViewed(limit: Int = 10) -> [FurnitureItem] {
        (try? persistenceManager.getRecentlyViewed(from: allItems, limit: limit)) ?? []
    }

    func addCustomItem(_ item: FurnitureItem) throws {
        try persistenceManager.saveCustomItem(item)
        customItems = try persistenceManager.getCustomItems()
    }

    func deleteCustomItem(_ item: FurnitureItem) throws {
        try persistenceManager.deleteCustomItem(item)
        customItems = try persistenceManager.getCustomItems()
    }

    // MARK: - Built-in Eco-Rated Catalog (28 pieces across 7 categories)

    static let defaultCatalog: [FurnitureItem] = [
        // Seating (5)
        FurnitureItem(id: UUID(uuidString: "20000000-0000-0000-0000-000000000001")!, name: "3-Seat Linen Sofa", category: .seating, dimensions: FurnitureDimensions(width: 2.1, length: 0.9, height: 0.82), properties: FurnitureProperties(weight: 68, material: "Organic Linen", color: "Terracotta", cost: 1180, ecoRating: 4)),
        FurnitureItem(id: UUID(uuidString: "20000000-0000-0000-0000-000000000002")!, name: "Compact Loveseat", category: .seating, dimensions: FurnitureDimensions(width: 1.55, length: 0.85, height: 0.8), properties: FurnitureProperties(weight: 46, material: "Hemp Blend", color: "Oat", cost: 820, ecoRating: 5)),
        FurnitureItem(id: UUID(uuidString: "20000000-0000-0000-0000-000000000003")!, name: "Reading Armchair", category: .seating, dimensions: FurnitureDimensions(width: 0.82, length: 0.82, height: 0.86), properties: FurnitureProperties(weight: 22, material: "Recycled Wool", color: "Sage", cost: 520, ecoRating: 4)),
        FurnitureItem(id: UUID(uuidString: "20000000-0000-0000-0000-000000000004")!, name: "Dining Chair", category: .seating, dimensions: FurnitureDimensions(width: 0.48, length: 0.54, height: 0.84), properties: FurnitureProperties(weight: 6, material: "FSC Oak", color: "Natural", cost: 145, ecoRating: 5)),
        FurnitureItem(id: UUID(uuidString: "20000000-0000-0000-0000-000000000005")!, name: "Cork Stool", category: .seating, dimensions: FurnitureDimensions(width: 0.38, length: 0.38, height: 0.46), properties: FurnitureProperties(weight: 5, material: "Natural Cork", color: "Sand", cost: 90, ecoRating: 5)),

        // Tables (5)
        FurnitureItem(id: UUID(uuidString: "20000000-0000-0000-0000-000000000006")!, name: "Studio Work Desk", category: .tables, dimensions: FurnitureDimensions(width: 1.4, length: 0.7, height: 0.75), properties: FurnitureProperties(weight: 30, material: "Bamboo", color: "Sand", cost: 420, ecoRating: 5)),
        FurnitureItem(id: UUID(uuidString: "20000000-0000-0000-0000-000000000007")!, name: "Sit-Stand Desk", category: .tables, dimensions: FurnitureDimensions(width: 1.5, length: 0.72, height: 0.76), properties: FurnitureProperties(weight: 38, material: "Bamboo & Steel", color: "Natural", cost: 640, ecoRating: 5)),
        FurnitureItem(id: UUID(uuidString: "20000000-0000-0000-0000-000000000008")!, name: "Oak Coffee Table", category: .tables, dimensions: FurnitureDimensions(width: 1.15, length: 0.6, height: 0.42), properties: FurnitureProperties(weight: 18, material: "FSC Oak", color: "Natural", cost: 290, ecoRating: 5)),
        FurnitureItem(id: UUID(uuidString: "20000000-0000-0000-0000-000000000009")!, name: "Dining Table (4-seat)", category: .tables, dimensions: FurnitureDimensions(width: 1.6, length: 0.88, height: 0.75), properties: FurnitureProperties(weight: 42, material: "Reclaimed Ash", color: "Natural", cost: 740, ecoRating: 4)),
        FurnitureItem(id: UUID(uuidString: "20000000-0000-0000-0000-000000000010")!, name: "Round Side Table", category: .tables, dimensions: FurnitureDimensions(width: 0.48, length: 0.48, height: 0.54), properties: FurnitureProperties(weight: 8, material: "FSC Walnut", color: "Walnut", cost: 165, ecoRating: 4)),

        // Storage (5)
        FurnitureItem(id: UUID(uuidString: "20000000-0000-0000-0000-000000000011")!, name: "Tall Bookshelf", category: .storage, dimensions: FurnitureDimensions(width: 1.0, length: 0.35, height: 1.9), properties: FurnitureProperties(weight: 42, material: "Reclaimed Pine", color: "Walnut", cost: 310, ecoRating: 4)),
        FurnitureItem(id: UUID(uuidString: "20000000-0000-0000-0000-000000000012")!, name: "Media Console", category: .storage, dimensions: FurnitureDimensions(width: 1.7, length: 0.42, height: 0.56), properties: FurnitureProperties(weight: 44, material: "FSC Oak", color: "Oak", cost: 520, ecoRating: 4)),
        FurnitureItem(id: UUID(uuidString: "20000000-0000-0000-0000-000000000013")!, name: "Slim Wardrobe", category: .storage, dimensions: FurnitureDimensions(width: 0.9, length: 0.45, height: 1.95), properties: FurnitureProperties(weight: 46, material: "Recycled Plywood", color: "Warm White", cost: 430, ecoRating: 4)),
        FurnitureItem(id: UUID(uuidString: "20000000-0000-0000-0000-000000000014")!, name: "6-Drawer Dresser", category: .storage, dimensions: FurnitureDimensions(width: 1.45, length: 0.48, height: 0.82), properties: FurnitureProperties(weight: 56, material: "FSC Birch", color: "Birch", cost: 590, ecoRating: 4)),
        FurnitureItem(id: UUID(uuidString: "20000000-0000-0000-0000-000000000015")!, name: "Low Bench Credenza", category: .storage, dimensions: FurnitureDimensions(width: 1.2, length: 0.38, height: 0.52), properties: FurnitureProperties(weight: 28, material: "FSC Ash", color: "Natural", cost: 340, ecoRating: 5)),

        // Lighting (3)
        FurnitureItem(id: UUID(uuidString: "20000000-0000-0000-0000-000000000016")!, name: "Arc Floor Lamp", category: .lighting, dimensions: FurnitureDimensions(width: 0.38, length: 0.38, height: 1.65), properties: FurnitureProperties(weight: 9, material: "Recycled Brass", color: "Warm Brass", cost: 185, ecoRating: 4)),
        FurnitureItem(id: UUID(uuidString: "20000000-0000-0000-0000-000000000017")!, name: "LED Floor Lamp", category: .lighting, dimensions: FurnitureDimensions(width: 0.32, length: 0.32, height: 1.5), properties: FurnitureProperties(weight: 7, material: "Recycled Aluminum", color: "Matte Black", cost: 130, ecoRating: 5)),
        FurnitureItem(id: UUID(uuidString: "20000000-0000-0000-0000-000000000018")!, name: "Ceramic Table Lamp", category: .lighting, dimensions: FurnitureDimensions(width: 0.3, length: 0.3, height: 0.52), properties: FurnitureProperties(weight: 3, material: "Stoneware", color: "Sand", cost: 85, ecoRating: 4)),

        // Decor (4)
        FurnitureItem(id: UUID(uuidString: "20000000-0000-0000-0000-000000000019")!, name: "Fiddle Leaf Fig", category: .decor, dimensions: FurnitureDimensions(width: 0.52, length: 0.52, height: 1.25), properties: FurnitureProperties(weight: 14, material: "Terracotta", color: "Forest", cost: 110, ecoRating: 5)),
        FurnitureItem(id: UUID(uuidString: "20000000-0000-0000-0000-000000000020")!, name: "Olive Tree Planter", category: .decor, dimensions: FurnitureDimensions(width: 0.55, length: 0.55, height: 1.45), properties: FurnitureProperties(weight: 15, material: "Clay", color: "Olive", cost: 140, ecoRating: 5)),
        FurnitureItem(id: UUID(uuidString: "20000000-0000-0000-0000-000000000021")!, name: "Snake Plant", category: .decor, dimensions: FurnitureDimensions(width: 0.42, length: 0.42, height: 0.95), properties: FurnitureProperties(weight: 8, material: "Ceramic", color: "Forest", cost: 75, ecoRating: 5)),
        FurnitureItem(id: UUID(uuidString: "20000000-0000-0000-0000-000000000022")!, name: "Wool Area Rug", category: .decor, dimensions: FurnitureDimensions(width: 2.6, length: 1.8, height: 0.02), properties: FurnitureProperties(weight: 16, material: "Undyed Wool", color: "Oat", cost: 390, ecoRating: 5)),

        // Appliances (3)
        FurnitureItem(id: UUID(uuidString: "20000000-0000-0000-0000-000000000023")!, name: "Compact Fridge", category: .appliances, dimensions: FurnitureDimensions(width: 0.58, length: 0.6, height: 1.25), properties: FurnitureProperties(isMovable: false, weight: 42, material: "Brushed Steel", color: "Steel", cost: 680, ecoRating: 3)),
        FurnitureItem(id: UUID(uuidString: "20000000-0000-0000-0000-000000000024")!, name: "Air Purifier", category: .appliances, dimensions: FurnitureDimensions(width: 0.34, length: 0.34, height: 0.62), properties: FurnitureProperties(weight: 6, material: "Recycled Polymer", color: "Warm White", cost: 240, ecoRating: 4)),
        FurnitureItem(id: UUID(uuidString: "20000000-0000-0000-0000-000000000025")!, name: "Energy-Star Fridge", category: .appliances, dimensions: FurnitureDimensions(width: 0.72, length: 0.7, height: 1.78), properties: FurnitureProperties(isMovable: false, weight: 95, material: "Recycled Steel", color: "Matte Silver", cost: 1320, ecoRating: 4)),

        // Bedding (3)
        FurnitureItem(id: UUID(uuidString: "20000000-0000-0000-0000-000000000026")!, name: "Queen Platform Bed", category: .bedding, dimensions: FurnitureDimensions(width: 1.6, length: 2.05, height: 0.72), properties: FurnitureProperties(weight: 68, material: "FSC Oak", color: "Natural", cost: 890, ecoRating: 5)),
        FurnitureItem(id: UUID(uuidString: "20000000-0000-0000-0000-000000000027")!, name: "Double Bed", category: .bedding, dimensions: FurnitureDimensions(width: 1.45, length: 1.95, height: 0.65), properties: FurnitureProperties(weight: 60, material: "FSC Pine", color: "Natural", cost: 720, ecoRating: 4)),
        FurnitureItem(id: UUID(uuidString: "20000000-0000-0000-0000-000000000028")!, name: "Daybed / Guest Twin", category: .bedding, dimensions: FurnitureDimensions(width: 1.0, length: 1.95, height: 0.62), properties: FurnitureProperties(weight: 42, material: "Bamboo", color: "Sand", cost: 580, ecoRating: 5))
    ]
}

private struct FurnitureCatalogData: Codable {
    let items: [FurnitureItem]
}
