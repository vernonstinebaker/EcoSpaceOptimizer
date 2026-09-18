//
//  FurnitureBrowser.swift
//  EcoSpaceOptimizer
//
//  Created by opencode on 2025-01-27.
//

import SwiftUI

struct FurnitureBrowser: View {
    @StateObject private var catalog = FurnitureCatalog()
    @State private var selectedCategory: FurnitureCategory?
    @State private var searchText = ""
    @State private var sortOption: FurnitureCatalog.SortOption = .name
    @State private var showingFilters = false
    @State private var minPrice: Double?
    @State private var maxPrice: Double?

    var filteredItems: [FurnitureItem] {
        var items = catalog.furnitureItems

        // Apply category filter
        if let category = selectedCategory {
            items = items.filter { $0.category == category }
        }

        // Apply search filter
        if !searchText.isEmpty {
            let lowercasedQuery = searchText.lowercased()
            items = items.filter { item in
                item.name.lowercased().contains(lowercasedQuery) ||
                item.category.displayName.lowercased().contains(lowercasedQuery) ||
                item.properties.material.lowercased().contains(lowercasedQuery)
            }
        }

        // Apply price filter
        if minPrice != nil || maxPrice != nil {
            items = items.filter { item in
                let price = item.properties.cost
                let meetsMin = minPrice == nil || price >= minPrice!
                let meetsMax = maxPrice == nil || price <= maxPrice!
                return meetsMin && meetsMax
            }
        }

        // Apply sorting
        switch sortOption {
        case .name:
            items = items.sorted { $0.name < $1.name }
        case .priceLowToHigh:
            items = items.sorted { $0.properties.cost < $1.properties.cost }
        case .priceHighToLow:
            items = items.sorted { $0.properties.cost > $1.properties.cost }
        case .size:
            items = items.sorted { $0.area > $1.area }
        }

        return items
    }

    var body: some View {
        NavigationStack {
            ZStack {
                if catalog.isLoading {
                    ProgressView("Loading furniture catalog...")
                } else if let error = catalog.error {
                    ErrorView(error: error) {
                        catalog.loadCatalog()
                    }
                } else {
                    VStack(spacing: 0) {
                        // Search and Filter Bar
                        SearchAndFilterBar(
                            searchText: $searchText,
                            selectedCategory: $selectedCategory,
                            categories: catalog.categories,
                            sortOption: $sortOption,
                            showingFilters: $showingFilters
                        )

                        // Results Count
                        Text("\(filteredItems.count) items")
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal)
                            .padding(.vertical, 8)

                        // Furniture Grid
                        ScrollView {
                            LazyVGrid(columns: [GridItem(.adaptive(minimum: 160), spacing: 16)], spacing: 16) {
                                ForEach(filteredItems) { item in
                                    FurnitureItemCard(item: item, catalog: catalog)
                                }
                            }
                            .padding()
                        }
                    }
                }
            }
            .navigationTitle("Furniture Catalog")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { showingFilters.toggle() }) {
                        Image(systemName: "line.horizontal.3.decrease.circle")
                    }
                }
            }
            .sheet(isPresented: $showingFilters) {
                FilterSheet(
                    minPrice: $minPrice,
                    maxPrice: $maxPrice,
                    selectedCategory: $selectedCategory,
                    categories: catalog.categories
                )
            }
        }
    }
}

struct SearchAndFilterBar: View {
    @Binding var searchText: String
    @Binding var selectedCategory: FurnitureCategory?
    let categories: [FurnitureCategory]
    @Binding var sortOption: FurnitureCatalog.SortOption
    @Binding var showingFilters: Bool

    var body: some View {
        VStack(spacing: 12) {
            // Search Bar
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.secondary)
                TextField("Search furniture...", text: $searchText)
                    .textFieldStyle(.plain)
                if !searchText.isEmpty {
                    Button(action: { searchText = "" }) {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.secondary)
                    }
                }
            }
            .padding(12)
            .background(Color(.systemGray6))
            .cornerRadius(12)
            .padding(.horizontal)

            // Category Pills and Sort
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    // All Categories
                    CategoryPill(
                        title: "All",
                        isSelected: selectedCategory == nil,
                        action: { selectedCategory = nil }
                    )

                    // Individual Categories
                    ForEach(categories, id: \.self) { category in
                        CategoryPill(
                            title: category.displayName,
                            isSelected: selectedCategory == category,
                            action: { selectedCategory = category }
                        )
                    }
                }
                .padding(.horizontal)
            }

            // Sort Menu
            HStack {
                Text("Sort by:")
                    .font(.caption)
                    .foregroundColor(.secondary)

                Menu {
                    Button(action: { sortOption = .name }) {
                        Label("Name", systemImage: "textformat")
                    }
                    Button(action: { sortOption = .priceLowToHigh }) {
                        Label("Price: Low to High", systemImage: "dollarsign.circle")
                    }
                    Button(action: { sortOption = .priceHighToLow }) {
                        Label("Price: High to Low", systemImage: "dollarsign.circle.fill")
                    }
                    Button(action: { sortOption = .size }) {
                        Label("Size", systemImage: "square.resize")
                    }
                } label: {
                    HStack {
                        Text(sortOption.displayName)
                            .font(.caption)
                        Image(systemName: "chevron.down")
                            .font(.caption)
                    }
                    .foregroundColor(.blue)
                }

                Spacer()
            }
            .padding(.horizontal)
        }
        .padding(.vertical, 8)
        .background(Color(.systemBackground))
    }
}

struct CategoryPill: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.caption)
                .fontWeight(.medium)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(isSelected ? Color.blue : Color(.systemGray5))
                .foregroundColor(isSelected ? .white : .primary)
                .cornerRadius(16)
        }
    }
}

struct FurnitureItemCard: View {
    let item: FurnitureItem
    let catalog: FurnitureCatalog
    @State private var isFavorite = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ZStack(alignment: .topTrailing) {
                // Item Image Placeholder
                ZStack {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color(.systemGray5))
                        .frame(height: 120)

                    Image(systemName: item.category.iconName)
                        .font(.largeTitle)
                        .foregroundColor(.secondary)
                }

                // Favorite Button
                Button(action: toggleFavorite) {
                    Image(systemName: isFavorite ? "heart.fill" : "heart")
                        .foregroundColor(isFavorite ? .red : .gray)
                        .padding(8)
                        .background(Color.white.opacity(0.8))
                        .clipShape(Circle())
                }
                .padding(8)
            }

            // Item Details
            VStack(alignment: .leading, spacing: 4) {
                Text(item.name)
                    .font(.headline)
                    .lineLimit(1)

                Text(item.category.displayName)
                    .font(.caption)
                    .foregroundColor(.secondary)

                // Dimensions
                Text(String(format: "%.1f\" × %.1f\" × %.1f\"",
                           item.dimensions.width * 39.37,
                           item.dimensions.length * 39.37,
                           item.dimensions.height * 39.37))
                    .font(.caption2)
                    .foregroundColor(.secondary)
                    .lineLimit(1)

                // Price
                Text(String(format: "$%.0f", item.properties.cost))
                    .font(.callout)
                    .fontWeight(.semibold)
                    .foregroundColor(.green)
            }
            .padding(.horizontal, 8)
            .padding(.bottom, 8)
        }
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(radius: 2)
        .task {
            isFavorite = await catalog.isFavorite(item)
        }
    }

    private func toggleFavorite() {
        Task {
            do {
                if isFavorite {
                    try await catalog.removeFromFavorites(item)
                } else {
                    try await catalog.addToFavorites(item)
                }
                isFavorite.toggle()
            } catch {
                // Handle error - could show alert
                print("Failed to toggle favorite: \(error)")
            }
        }
    }
}

struct FilterSheet: View {
    @Binding var minPrice: Double?
    @Binding var maxPrice: Double?
    @Binding var selectedCategory: FurnitureCategory?
    let categories: [FurnitureCategory]

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Price Range") {
                    HStack {
                        TextField("Min Price", value: $minPrice, format: .currency(code: "USD"))
                            .keyboardType(.decimalPad)
                        Text("-")
                        TextField("Max Price", value: $maxPrice, format: .currency(code: "USD"))
                            .keyboardType(.decimalPad)
                    }
                }

                Section("Category") {
                    Picker("Category", selection: $selectedCategory) {
                        Text("All Categories").tag(FurnitureCategory?.none)
                        ForEach(categories, id: \.self) { category in
                            Text(category.displayName).tag(FurnitureCategory?.some(category))
                        }
                    }
                }

                Section {
                    Button("Clear Filters", role: .destructive) {
                        minPrice = nil
                        maxPrice = nil
                        selectedCategory = nil
                    }
                }
            }
            .navigationTitle("Filters")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
}

// MARK: - Extensions

extension FurnitureCategory {
    var iconName: String {
        switch self {
        case .seating: return "chair.lounge"
        case .tables: return "table.furniture"
        case .storage: return "archivebox"
        case .lighting: return "lightbulb"
        case .decor: return "leaf"
        case .appliances: return "refrigerator"
        case .bedding: return "bed.double"
        }
    }
}

extension FurnitureCatalog.SortOption {
    var displayName: String {
        switch self {
        case .name: return "Name"
        case .priceLowToHigh: return "Price: Low to High"
        case .priceHighToLow: return "Price: High to Low"
        case .size: return "Size"
        }
    }
}

#Preview {
    FurnitureBrowser()
}