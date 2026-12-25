//
//  FurnitureBrowser.swift
//  EcoSpaceOptimizer
//
//  Eco-rated furniture catalog browser with search, category pills,
//  favorites filter, Add-to-Room placement, and Custom Piece creation.
//

import SwiftUI

struct FurnitureBrowser: View {
    @Environment(FurnitureCatalog.self) private var catalog
    @Environment(RoomStudioStore.self) private var store

    @State private var selectedCategory: FurnitureCategory?
    @State private var searchText = ""
    @State private var sortOption: FurnitureCatalog.SortOption = .ecoRating
    @State private var favoritesOnly = false
    @State private var showingAddCustom = false
    @State private var hapticAdd = 0

    private var filteredItems: [FurnitureItem] {
        var items = catalog.allItems

        if favoritesOnly {
            items = items.filter { catalog.favoriteIDs.contains($0.id) }
        }
        if let category = selectedCategory {
            items = items.filter { $0.category == category }
        }
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if !query.isEmpty {
            items = items.filter {
                $0.name.lowercased().contains(query) ||
                $0.category.displayName.lowercased().contains(query) ||
                $0.properties.material.lowercased().contains(query)
            }
        }

        switch sortOption {
        case .name: return items.sorted { $0.name < $1.name }
        case .ecoRating: return items.sorted { $0.properties.ecoRating > $1.properties.ecoRating || ($0.properties.ecoRating == $1.properties.ecoRating && $0.name < $1.name) }
        case .priceLowToHigh: return items.sorted { $0.properties.cost < $1.properties.cost }
        case .priceHighToLow: return items.sorted { $0.properties.cost > $1.properties.cost }
        case .size: return items.sorted { $0.area > $1.area }
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Filter header
                VStack(spacing: 10) {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            filterChip(title: "All", isSelected: selectedCategory == nil && !favoritesOnly) {
                                selectedCategory = nil
                                favoritesOnly = false
                            }
                            filterChip(title: "Favorites", icon: "heart.fill", isSelected: favoritesOnly) {
                                favoritesOnly.toggle()
                            }
                            ForEach(catalog.categories) { category in
                                filterChip(title: category.displayName, isSelected: selectedCategory == category) {
                                    selectedCategory = (selectedCategory == category) ? nil : category
                                }
                            }
                        }
                        .padding(.horizontal, AppTheme.Spacing.lg)
                    }

                    HStack {
                        Text("\(filteredItems.count) pieces")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(AppTheme.inkSecondary)
                        Spacer()
                        Menu {
                            ForEach(FurnitureCatalog.SortOption.allCases) { opt in
                                Button {
                                    sortOption = opt
                                } label: {
                                    HStack {
                                        Text(opt.displayName)
                                        if sortOption == opt { Image(systemName: "checkmark") }
                                    }
                                }
                            }
                        } label: {
                            HStack(spacing: 4) {
                                Text(sortOption.displayName)
                                    .font(.caption.weight(.semibold))
                                Image(systemName: "chevron.down")
                                    .font(.caption2)
                            }
                            .foregroundStyle(AppTheme.sage)
                        }
                    }
                    .padding(.horizontal, AppTheme.Spacing.lg)
                }
                .padding(.vertical, 8)
                .background(AppTheme.canvas)

                Divider().overlay(AppTheme.rule)

                if filteredItems.isEmpty {
                    ContentUnavailableView(
                        favoritesOnly ? "No Favorites Yet" : "No Matching Furniture",
                        systemImage: favoritesOnly ? "heart" : "magnifyingglass",
                        description: Text(favoritesOnly ? "Tap the heart on any piece to save it here." : "Try clearing your search or category filter.")
                    )
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(AppTheme.canvas)
                } else {
                    ScrollView {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 162), spacing: 12)], spacing: 12) {
                            ForEach(filteredItems) { item in
                                FurnitureItemCard(
                                    item: item,
                                    isFavorite: catalog.isFavorite(item),
                                    unit: store.unit,
                                    onToggleFavorite: { catalog.toggleFavorite(item) },
                                    onAddToRoom: {
                                        catalog.markAsViewed(item)
                                        store.addFurnitureItem(item)
                                        hapticAdd += 1
                                        store.selectedTab = .studio
                                    }
                                )
                            }
                        }
                        .padding(AppTheme.Spacing.lg)
                    }
                    .background(AppTheme.canvas)
                }
            }
            .background(AppTheme.canvas)
            .navigationTitle("Catalog")
            .searchable(text: $searchText, prompt: "Search furniture or material...")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingAddCustom = true
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("Add custom furniture piece")
                }
            }
            .sensoryFeedback(.success, trigger: hapticAdd)
            .sheet(isPresented: $showingAddCustom) {
                AddCustomFurnitureSheet()
            }
        }
    }

    private func filterChip(title: String, icon: String? = nil, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 4) {
                if let icon {
                    Image(systemName: icon)
                        .font(.caption2)
                }
                Text(title)
                    .font(.caption.weight(.medium))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(isSelected ? AppTheme.sageSoft : AppTheme.surface, in: Capsule())
            .overlay(Capsule().stroke(isSelected ? AppTheme.sage : AppTheme.rule, lineWidth: 1))
            .foregroundStyle(isSelected ? AppTheme.sage : AppTheme.ink)
        }
        .buttonStyle(.plain)
    }
}

private struct FurnitureItemCard: View {
    let item: FurnitureItem
    let isFavorite: Bool
    let unit: MeasurementUnit
    let onToggleFavorite: () -> Void
    let onAddToRoom: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ZStack(alignment: .topTrailing) {
                RoundedRectangle(cornerRadius: AppTheme.Radius.md, style: .continuous)
                    .fill(AppTheme.surfaceSubtle)
                    .frame(height: 92)
                    .overlay(
                        Image(systemName: item.category.iconName)
                            .font(.system(size: 32, weight: .light))
                            .foregroundStyle(AppTheme.sage)
                    )

                Button(action: onToggleFavorite) {
                    Image(systemName: isFavorite ? "heart.fill" : "heart")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(isFavorite ? AppTheme.terracotta : AppTheme.inkSecondary)
                        .frame(width: 32, height: 32)
                        .background(AppTheme.surface.opacity(0.9), in: Circle())
                }
                .padding(6)
                .accessibilityLabel(isFavorite ? "Remove from favorites" : "Add to favorites")
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(item.name)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppTheme.ink)
                    .lineLimit(1)

                Text(item.properties.material)
                    .font(.caption)
                    .foregroundStyle(AppTheme.inkSecondary)
                    .lineLimit(1)

                Text(unit.formatDimensions(width: item.dimensions.width, length: item.dimensions.length, height: item.dimensions.height))
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(AppTheme.inkSecondary)
                    .lineLimit(1)

                HStack(spacing: 2) {
                    ForEach(1...5, id: \.self) { idx in
                        Image(systemName: idx <= item.properties.ecoRating ? "leaf.fill" : "leaf")
                            .font(.system(size: 9))
                            .foregroundStyle(idx <= item.properties.ecoRating ? AppTheme.sage : AppTheme.rule)
                    }
                    Spacer()
                    Text("$\(Int(item.properties.cost))")
                        .font(.caption.weight(.semibold).monospacedDigit())
                        .foregroundStyle(AppTheme.ink)
                }
                .padding(.top, 2)
            }

            Button(action: onAddToRoom) {
                Label("Add to Room", systemImage: "plus")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.sage)
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: 34)
                    .background(AppTheme.sageSoft, in: Capsule())
                    .overlay(Capsule().stroke(AppTheme.sage.opacity(0.45), lineWidth: 1))
            }
            .buttonStyle(.plain)
        }
        .padding(10)
        .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: AppTheme.Radius.lg, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.Radius.lg, style: .continuous)
                .stroke(AppTheme.rule, lineWidth: 1)
        )
    }
}

private struct AddCustomFurnitureSheet: View {
    @Environment(FurnitureCatalog.self) private var catalog
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var category: FurnitureCategory = .seating
    @State private var width = 1.0
    @State private var length = 0.6
    @State private var height = 0.8
    @State private var material = "FSC Oak"
    @State private var cost = 250.0
    @State private var ecoRating = 4
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("Piece Details") {
                    TextField("Name (e.g. Vintage Credenza)", text: $name)
                    Picker("Category", selection: $category) {
                        ForEach(FurnitureCategory.allCases) { cat in
                            Text(cat.displayName).tag(cat)
                        }
                    }
                    TextField("Material", text: $material)
                }
                Section("Dimensions (meters)") {
                    Stepper(value: $width, in: 0.2...3.5, step: 0.05) {
                        LabeledContent("Width", value: String(format: "%.2f m", width))
                    }
                    Stepper(value: $length, in: 0.2...3.5, step: 0.05) {
                        LabeledContent("Depth", value: String(format: "%.2f m", length))
                    }
                    Stepper(value: $height, in: 0.02...2.6, step: 0.05) {
                        LabeledContent("Height", value: String(format: "%.2f m", height))
                    }
                }
                Section("Sustainability & Cost") {
                    Stepper(value: $ecoRating, in: 1...5) {
                        LabeledContent("Eco Rating", value: "\(ecoRating) / 5")
                    }
                    TextField("Estimated cost (USD)", value: $cost, format: .currency(code: "USD"))
                        .keyboardType(.decimalPad)
                }
                if let errorMessage {
                    Section {
                        Text(errorMessage).foregroundStyle(AppTheme.terracotta)
                    }
                }
            }
            .navigationTitle("Custom Piece")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !trimmed.isEmpty else {
                            errorMessage = "Enter a name for this piece."
                            return
                        }
                        let item = FurnitureItem(
                            name: trimmed,
                            category: category,
                            dimensions: FurnitureDimensions(width: width, length: length, height: height),
                            properties: FurnitureProperties(material: material.isEmpty ? "Wood" : material, cost: max(0, cost), ecoRating: ecoRating)
                        )
                        do {
                            try catalog.addCustomItem(item)
                            dismiss()
                        } catch {
                            errorMessage = error.localizedDescription
                        }
                    }
                }
            }
        }
    }
}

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
