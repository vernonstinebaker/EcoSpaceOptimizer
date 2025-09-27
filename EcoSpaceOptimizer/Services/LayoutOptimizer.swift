//
//  LayoutOptimizer.swift
//  EcoSpaceOptimizer
//
//  Created by opencode on 2025-01-27.
//

import Foundation
import Combine
import CoreGraphics

@MainActor
class LayoutOptimizer: ObservableObject {
    @Published var isOptimizing = false
    @Published var optimizationProgress: Double = 0.0
    @Published var currentLayout: RoomLayout?

    private var cancellables = Set<AnyCancellable>()

    enum OptimizationError: LocalizedError {
        case invalidLayout
        case noMovableFurniture
        case optimizationFailed(String)

        var errorDescription: String? {
            switch self {
            case .invalidLayout:
                return "Invalid room layout provided"
            case .noMovableFurniture:
                return "No movable furniture found to optimize"
            case .optimizationFailed(let reason):
                return "Optimization failed: \(reason)"
            }
        }
    }

    // MARK: - Public Methods

    func optimizeLayout(
        _ layout: RoomLayout,
        vibePreferences: [VibePreference] = [],
        maxIterations: Int = 100
    ) async throws -> RoomLayout {
        guard layout.furnitureItems.count > 0 else {
            throw OptimizationError.invalidLayout
        }

        let movableItems = layout.furnitureItems.filter { !$0.isFixed }
        guard movableItems.count > 0 else {
            throw OptimizationError.noMovableFurniture
        }

        isOptimizing = true
        optimizationProgress = 0.0

        defer {
            isOptimizing = false
            optimizationProgress = 1.0
        }

        // Create a copy to work with
        let layoutCopy = RoomLayout(
            id: layout.id,
            name: layout.name,
            roomDimensions: layout.roomDimensions,
            furnitureItems: layout.furnitureItems,
            roomFeatures: layout.roomFeatures,
            createdAt: layout.createdAt,
            updatedAt: Date(),
            vibeScore: layout.vibeScore
        )

        // Run force-directed optimization
        let optimizedItems = try await runForceDirectedOptimization(
            movableItems: movableItems,
            roomDimensions: layout.roomDimensions,
            roomFeatures: layout.roomFeatures,
            vibePreferences: vibePreferences,
            maxIterations: maxIterations
        )

        // Update the layout with optimized positions
        layoutCopy.furnitureItems = optimizedItems + layout.furnitureItems.filter { $0.isFixed }

        // Calculate vibe score
        layoutCopy.vibeScore = calculateVibeScore(for: layoutCopy, preferences: vibePreferences)

        currentLayout = layoutCopy
        return layoutCopy
    }

    func generateLayoutSuggestions(
        _ layout: RoomLayout,
        vibePreferences: [VibePreference] = [],
        count: Int = 3
    ) async throws -> [RoomLayout] {
        var suggestions: [RoomLayout] = []

        for i in 0..<count {
            let suggestion = try await optimizeLayout(
                layout,
                vibePreferences: vibePreferences,
                maxIterations: 50 + (i * 25) // Vary iterations for different results
            )

            // Add some randomization to create variety
            let randomizedSuggestion = randomizeLayout(suggestion, factor: 0.1 + Double(i) * 0.05)
            randomizedSuggestion.name = "Suggestion \(i + 1)"
            suggestions.append(randomizedSuggestion)
        }

        return suggestions.sorted { $0.vibeScore > $1.vibeScore }
    }

    // MARK: - Private Methods

    private func runForceDirectedOptimization(
        movableItems: [FurniturePlacement],
        roomDimensions: RoomDimensions,
        roomFeatures: [RoomFeature],
        vibePreferences: [VibePreference],
        maxIterations: Int
    ) async throws -> [FurniturePlacement] {
        var items = movableItems
        let roomBounds = CGRect(x: 0, y: 0, width: roomDimensions.width, height: roomDimensions.length)

        for iteration in 0..<maxIterations {
            optimizationProgress = Double(iteration) / Double(maxIterations)

            // Calculate forces for each item
            var newPositions: [UUID: SIMD3<Double>] = [:]

            for item in items {
                let forces = calculateForces(for: item, in: items, roomBounds: roomBounds, roomFeatures: roomFeatures, vibePreferences: vibePreferences)
                let walkwayForces = calculateWalkwayForces(for: item, in: items, roomBounds: roomBounds, roomFeatures: roomFeatures)
                let totalForces = forces + walkwayForces
                let newPosition = applyForces(to: item.position, forces: totalForces, roomBounds: roomBounds)
                newPositions[item.id] = newPosition
            }

            // Update positions
            for i in 0..<items.count {
                if let newPosition = newPositions[items[i].id] {
                    items[i].position = newPosition
                }
            }

            // Check for convergence (small position changes)
            if iteration > 10 && hasConverged(items, previousPositions: newPositions) {
                break
            }

            // Small delay to prevent blocking the main thread
            try await Task.sleep(nanoseconds: 10_000_000) // 10ms
        }

        return items
    }

    private func calculateForces(
        for item: FurniturePlacement,
        in allItems: [FurniturePlacement],
        roomBounds: CGRect,
        roomFeatures: [RoomFeature],
        vibePreferences: [VibePreference]
    ) -> [SIMD3<Double>] {
        var forces: [SIMD3<Double>] = []

        // Repulsion force from other furniture (collision avoidance)
        for otherItem in allItems where otherItem.id != item.id {
            let distance = distanceBetween(item.position, otherItem.position)
            let minDistance = max(item.furnitureItem.dimensions.width, item.furnitureItem.dimensions.length) / 2.0 +
                             max(otherItem.furnitureItem.dimensions.width, otherItem.furnitureItem.dimensions.length) / 2.0

            if distance < minDistance {
                let force = calculateRepulsionForce(from: item.position, to: otherItem.position, minDistance: minDistance)
                forces.append(force)
            }
        }

        // Attraction to room features (e.g., near windows for plants)
        for feature in roomFeatures {
            let force = calculateFeatureAttraction(item: item, feature: feature, vibePreferences: vibePreferences)
            forces.append(force)
        }

        // Boundary repulsion (keep items within room)
        let boundaryForces = calculateBoundaryForces(position: item.position, roomBounds: roomBounds, itemSize: item.furnitureItem.dimensions)
        forces.append(contentsOf: boundaryForces)

        // Vibe-based forces (e.g., group similar items)
        let vibeForces = calculateVibeForces(for: item, in: allItems, preferences: vibePreferences)
        forces.append(contentsOf: vibeForces)

        return forces
    }

    private func calculateWalkwayForces(for item: FurniturePlacement, in allItems: [FurniturePlacement], roomBounds: CGRect, roomFeatures: [RoomFeature]) -> [SIMD3<Double>] {
        var forces: [SIMD3<Double>] = []

        // Ensure clear paths to doors
        let doors = roomFeatures.filter { $0.type == .door }
        for door in doors {
            let walkwayForce = ensureWalkwayToFeature(item: item, feature: door, allItems: allItems, minWidth: 0.9) // 3 feet minimum
            forces.append(walkwayForce)
        }

        // Ensure clear paths between major furniture groups
        let seatingItems = allItems.filter { $0.furnitureItem.category == .seating }
        let tableItems = allItems.filter { $0.furnitureItem.category == .tables }

        if !seatingItems.isEmpty && !tableItems.isEmpty {
            // Ensure path between seating and tables
            let walkwayForce = ensureWalkwayBetweenGroups(
                from: seatingItems,
                to: tableItems,
                currentItem: item,
                allItems: allItems,
                minWidth: 0.6 // 2 feet minimum
            )
            forces.append(walkwayForce)
        }

        // Prevent blocking of natural pathways
        let pathwayForces = preventPathwayBlocking(item: item, allItems: allItems, roomBounds: roomBounds)
        forces.append(contentsOf: pathwayForces)

        return forces
    }

    private func ensureWalkwayToFeature(item: FurniturePlacement, feature: RoomFeature, allItems: [FurniturePlacement], minWidth: Double) -> SIMD3<Double> {
        let itemCenter = item.position
        let featureCenter = feature.position

        // Calculate the line from item to feature
        let direction = normalize(featureCenter - itemCenter)
        let distance = distanceBetween(itemCenter, featureCenter)

        if distance < 1.0 { // Too close to feature
            // Push away from feature
            return -direction * 2.0
        }

        // Check if this item is blocking the path to the feature
        let pathBlocked = isPathBlocked(from: itemCenter, to: featureCenter, by: allItems.filter { $0.id != item.id }, minWidth: minWidth)

        if pathBlocked {
            // Calculate force to move item away from the path
            let perpendicularDirection = SIMD3<Double>(-direction.z, 0, direction.x) // Perpendicular vector

            // Try both directions and choose the one with more space
            let leftPosition = itemCenter + perpendicularDirection * minWidth
            let rightPosition = itemCenter - perpendicularDirection * minWidth

            let leftSpace = calculateSpaceAt(position: leftPosition, allItems: allItems, roomBounds: CGRect(x: 0, y: 0, width: 4, height: 4)) // Assuming 4x4 room for now
            let rightSpace = calculateSpaceAt(position: rightPosition, allItems: allItems, roomBounds: CGRect(x: 0, y: 0, width: 4, height: 4))

            return leftSpace > rightSpace ? perpendicularDirection : -perpendicularDirection
        }

        return SIMD3<Double>(0, 0, 0)
    }

    private func ensureWalkwayBetweenGroups(from group1: [FurniturePlacement], to group2: [FurniturePlacement], currentItem: FurniturePlacement, allItems: [FurniturePlacement], minWidth: Double) -> SIMD3<Double> {
        // Calculate centroids of each group
        let centroid1 = calculateCentroid(of: group1)
        let centroid2 = calculateCentroid(of: group2)

        // Check if current item is in either group
        let isInGroup1 = group1.contains { $0.id == currentItem.id }
        let isInGroup2 = group2.contains { $0.id == currentItem.id }

        if !isInGroup1 && !isInGroup2 {
            // Item not in either group, check if it's blocking the path between groups
            let pathBlocked = isPathBlocked(from: centroid1, to: centroid2, by: allItems.filter { $0.id != currentItem.id }, minWidth: minWidth)

            if pathBlocked {
                // Move item away from the path
                let direction = normalize(centroid2 - centroid1)
                let perpendicularDirection = SIMD3<Double>(-direction.z, 0, direction.x)

                let leftPosition = currentItem.position + perpendicularDirection * minWidth
                let rightPosition = currentItem.position - perpendicularDirection * minWidth

                let leftSpace = calculateSpaceAt(position: leftPosition, allItems: allItems, roomBounds: CGRect(x: 0, y: 0, width: 4, height: 4))
                let rightSpace = calculateSpaceAt(position: rightPosition, allItems: allItems, roomBounds: CGRect(x: 0, y: 0, width: 4, height: 4))

                return leftSpace > rightSpace ? perpendicularDirection * 1.5 : -perpendicularDirection * 1.5
            }
        }

        return SIMD3<Double>(0, 0, 0)
    }

    private func preventPathwayBlocking(item: FurniturePlacement, allItems: [FurniturePlacement], roomBounds: CGRect) -> [SIMD3<Double>] {
        var forces: [SIMD3<Double>] = []

        // Check cardinal directions for natural pathways
        let directions = [
            SIMD3<Double>(1, 0, 0),   // East
            SIMD3<Double>(-1, 0, 0),  // West
            SIMD3<Double>(0, 0, 1),   // North
            SIMD3<Double>(0, 0, -1)   // South
        ]

        for direction in directions {
            let pathLength = min(roomBounds.width, roomBounds.height) * 0.8 // Check 80% of room dimension
            let endPoint = item.position + direction * pathLength

            let pathBlocked = isPathBlocked(from: item.position, to: endPoint, by: allItems.filter { $0.id != item.id }, minWidth: 0.6)

            if pathBlocked {
                // Push item away from this direction
                forces.append(-direction * 1.0)
            }
        }

        return forces
    }

    private func isPathBlocked(from start: SIMD3<Double>, to end: SIMD3<Double>, by items: [FurniturePlacement], minWidth: Double) -> Bool {
        // Simple line-circle intersection test
        for item in items {
            let itemRadius = max(item.furnitureItem.dimensions.width, item.furnitureItem.dimensions.length) / 2.0
            let effectiveRadius = itemRadius + minWidth / 2.0

            if distanceFromPointToLine(point: item.position, lineStart: start, lineEnd: end) < effectiveRadius {
                return true
            }
        }
        return false
    }

    private func distanceFromPointToLine(point: SIMD3<Double>, lineStart: SIMD3<Double>, lineEnd: SIMD3<Double>) -> Double {
        let lineVector = lineEnd - lineStart
        let pointVector = point - lineStart

        let lineLength = distanceBetween(lineStart, lineEnd)
        if lineLength == 0 {
            return distanceBetween(point, lineStart)
        }

        let t = max(0, min(1, (pointVector.x * lineVector.x + pointVector.z * lineVector.z) / (lineLength * lineLength)))
        let projection = lineStart + t * lineVector

        return distanceBetween(point, projection)
    }

    private func calculateCentroid(of items: [FurniturePlacement]) -> SIMD3<Double> {
        guard !items.isEmpty else { return SIMD3<Double>(0, 0, 0) }

        let sum = items.reduce(SIMD3<Double>(0, 0, 0)) { $0 + $1.position }
        return sum / Double(items.count)
    }

    private func calculateSpaceAt(position: SIMD3<Double>, allItems: [FurniturePlacement], roomBounds: CGRect) -> Double {
        // Calculate available space around a position
        var space = 0.0
        let testDistances = [0.5, 1.0, 1.5, 2.0]

        for distance in testDistances {
            let directions = [
                SIMD3<Double>(1, 0, 0), SIMD3<Double>(-1, 0, 0),
                SIMD3<Double>(0, 0, 1), SIMD3<Double>(0, 0, -1)
            ]

            for direction in directions {
                let testPoint = position + direction * distance
                let isBlocked = allItems.contains { item in
                    distanceBetween(testPoint, item.position) < max(item.furnitureItem.dimensions.width, item.furnitureItem.dimensions.length) / 2.0
                }

                if !isBlocked && roomBounds.contains(CGPoint(x: testPoint.x, y: testPoint.z)) {
                    space += 1.0
                }
            }
        }

        return space
    }

    private func calculateRepulsionForce(from position1: SIMD3<Double>, to position2: SIMD3<Double>, minDistance: Double) -> SIMD3<Double> {
        let direction = normalize(position1 - position2)
        let distance = distanceBetween(position1, position2)
        let forceMagnitude = max(0, minDistance - distance) * 2.0 // Stronger when closer
        return direction * forceMagnitude
    }

    private func calculateFeatureAttraction(item: FurniturePlacement, feature: RoomFeature, vibePreferences: [VibePreference]) -> SIMD3<Double> {
        let distance = distanceBetween(item.position, feature.position)

        // Different attractions based on furniture type and feature type
        var attractionStrength = 0.0

        switch (item.furnitureItem.category, feature.type) {
        case (.decor, .window):
            // Plants near windows
            attractionStrength = vibePreferences.contains(.bohoEco) ? 1.0 : 0.5
        case (.lighting, .window):
            // Lights near windows for natural light balance
            attractionStrength = 0.8
        case (.seating, .window):
            // Comfortable seating with views
            attractionStrength = vibePreferences.contains(.cozy) ? 1.2 : 0.6
        case (.appliances, .outlet):
            // Appliances near outlets
            attractionStrength = 1.5
        default:
            attractionStrength = 0.0
        }

        if distance > 0 {
            let direction = normalize(feature.position - item.position)
            return direction * (attractionStrength / (distance * distance)) // Inverse square law
        }

        return SIMD3<Double>(0, 0, 0)
    }

    private func calculateBoundaryForces(position: SIMD3<Double>, roomBounds: CGRect, itemSize: FurnitureDimensions) -> [SIMD3<Double>] {
        var forces: [SIMD3<Double>] = []

        let halfWidth = itemSize.width / 2.0
        let halfLength = itemSize.length / 2.0

        // Left boundary
        if position.x - halfWidth < roomBounds.minX {
            forces.append(SIMD3<Double>(1, 0, 0))
        }
        // Right boundary
        if position.x + halfWidth > roomBounds.maxX {
            forces.append(SIMD3<Double>(-1, 0, 0))
        }
        // Bottom boundary
        if position.z - halfLength < roomBounds.minY {
            forces.append(SIMD3<Double>(0, 0, 1))
        }
        // Top boundary
        if position.z + halfLength > roomBounds.maxY {
            forces.append(SIMD3<Double>(0, 0, -1))
        }

        return forces
    }

    private func calculateVibeForces(for item: FurniturePlacement, in allItems: [FurniturePlacement], preferences: [VibePreference]) -> [SIMD3<Double>] {
        var forces: [SIMD3<Double>] = []

        for otherItem in allItems where otherItem.id != item.id {
            var attractionStrength = 0.0

            // Group similar categories together
            if item.furnitureItem.category == otherItem.furnitureItem.category {
                attractionStrength = 0.3
            }

            // Vibe-specific groupings
            if preferences.contains(.minimalist) {
                // Minimalist: spread items apart
                attractionStrength -= 0.2
            }

            if preferences.contains(.cozy) {
                // Cozy: group seating and decor together
                if (item.furnitureItem.category == .seating && otherItem.furnitureItem.category == .decor) ||
                   (item.furnitureItem.category == .decor && otherItem.furnitureItem.category == .seating) {
                    attractionStrength += 0.5
                }
            }

            if attractionStrength != 0 {
                let distance = distanceBetween(item.position, otherItem.position)
                if distance > 0 {
                    let direction = normalize(otherItem.position - item.position)
                    forces.append(direction * attractionStrength)
                }
            }
        }

        return forces
    }

    private func applyForces(to position: SIMD3<Double>, forces: [SIMD3<Double>], roomBounds: CGRect) -> SIMD3<Double> {
        let totalForce = forces.reduce(SIMD3<Double>(0, 0, 0), +)
        let dampingFactor = 0.1 // Prevent oscillations
        var newPosition = position + totalForce * dampingFactor

        // Clamp to room bounds
        newPosition.x = max(roomBounds.minX, min(roomBounds.maxX, newPosition.x))
        newPosition.z = max(roomBounds.minY, min(roomBounds.maxY, newPosition.z))

        return newPosition
    }

    private func hasConverged(_ items: [FurniturePlacement], previousPositions: [UUID: SIMD3<Double>]) -> Bool {
        let threshold = 0.01 // 1cm movement threshold
        for item in items {
            if let previousPos = previousPositions[item.id] {
                if distanceBetween(item.position, previousPos) > threshold {
                    return false
                }
            }
        }
        return true
    }

    private func randomizeLayout(_ layout: RoomLayout, factor: Double) -> RoomLayout {
        let randomizedLayout = RoomLayout(
            id: UUID(),
            name: "Randomized \(layout.name)",
            roomDimensions: layout.roomDimensions,
            furnitureItems: layout.furnitureItems.map { item in
                if item.isFixed {
                    return item
                } else {
                    let randomOffset = SIMD3<Double>(
                        Double.random(in: -factor...factor),
                        0, // Keep on floor
                        Double.random(in: -factor...factor)
                    )
                    var newItem = item
                    newItem.position += randomOffset
                    return newItem
                }
            },
            roomFeatures: layout.roomFeatures,
            createdAt: layout.createdAt,
            updatedAt: Date(),
            vibeScore: layout.vibeScore
        )

        return randomizedLayout
    }

    private func calculateVibeScore(for layout: RoomLayout, preferences: [VibePreference]) -> Double {
        var score = 50.0 // Base score

        for preference in preferences {
            switch preference {
            case .minimalist:
                // Prefer fewer, well-spaced items
                let spacingBonus = layout.walkwayArea / layout.roomDimensions.area * 20
                score += spacingBonus

            case .cozy:
                // Prefer grouped seating and decor
                let seatingItems = layout.furnitureItems.filter { $0.furnitureItem.category == .seating }
                let decorItems = layout.furnitureItems.filter { $0.furnitureItem.category == .decor }
                if seatingItems.count > 0 && decorItems.count > 0 {
                    score += 15
                }

            case .bohoEco:
                // Prefer decor near windows
                let windowFeatures = layout.roomFeatures.filter { $0.type == .window }
                let decorNearWindows = layout.furnitureItems.filter { item in
                    item.furnitureItem.category == .decor && windowFeatures.contains { feature in
                        distanceBetween(item.position, feature.position) < 2.0
                    }
                }
                score += Double(decorNearWindows.count) * 10

            case .techForward:
                // Prefer clean, organized layouts
                if layout.hasValidWalkways {
                    score += 10
                }

            default:
                break
            }
        }

        return min(100.0, max(0.0, score))
    }

    // MARK: - Utility Functions

    private func distanceBetween(_ point1: SIMD3<Double>, _ point2: SIMD3<Double>) -> Double {
        let diff = point1 - point2
        return sqrt(diff.x * diff.x + diff.z * diff.z) // Only consider horizontal distance
    }

    private func normalize(_ vector: SIMD3<Double>) -> SIMD3<Double> {
        let length = sqrt(vector.x * vector.x + vector.y * vector.y + vector.z * vector.z)
        return length > 0 ? vector / length : SIMD3<Double>(0, 0, 0)
    }
}