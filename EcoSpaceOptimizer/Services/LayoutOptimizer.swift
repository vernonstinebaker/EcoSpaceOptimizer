//
//  LayoutOptimizer.swift
//  EcoSpaceOptimizer
//
//  Pure Sendable LayoutOptimizerEngine plus @Observable @MainActor wrapper.
//  Fixes early convergence, avoids main-actor sleeps, snaps orientations cleanly,
//  clamps rotated footprints strictly inside room walls, and respects fixed items.
//

import Foundation
import Observation

nonisolated struct LayoutOptimizerEngine: Sendable {
    private let analyzer = SpatialAnalyzer()

    enum Strategy: String, CaseIterable, Sendable {
        case daylightEco
        case openWalkway
        case balancedSocial

        var title: String {
            switch self {
            case .daylightEco: return "Daylight & Eco Flow"
            case .openWalkway: return "Open Walkway Minimalist"
            case .balancedSocial: return "Balanced Social Hub"
            }
        }

        var subtitle: String {
            switch self {
            case .daylightEco:
                return "Clears tall pieces off windows, respects radiator airflow, and brings desks & plants into natural light."
            case .openWalkway:
                return "Widens door swing clearance and pulls seating toward the perimeter for effortless circulation."
            case .balancedSocial:
                return "Groups seating and tables into a calm conversation zone with clear walkways around them."
            }
        }
    }

    func generateProposals(
        for snapshot: RoomSnapshot,
        vibes: [VibePreference] = [.bohoEco, .minimalist]
    ) -> [OptimizationProposal] {
        guard snapshot.furnitureItems.contains(where: { !$0.isFixed && $0.furnitureItem.properties.isMovable }) else {
            return []
        }

        let beforeAnalysis = analyzer.analyze(snapshot, vibes: vibes)
        var proposals: [OptimizationProposal] = []

        for strategy in Strategy.allCases {
            let optimizedSnapshot = optimize(snapshot: snapshot, strategy: strategy, vibes: vibes)
            let afterAnalysis = analyzer.analyze(optimizedSnapshot, vibes: vibes)
            let deltas = computeMovementDeltas(before: snapshot, after: optimizedSnapshot, strategy: strategy)

            let metrics = ImprovementMetrics(
                spaceEfficiency: max(0, min(100, afterAnalysis.freeFloorRatio * 100.0 + (afterAnalysis.collisions.isEmpty ? 20.0 : -10.0))),
                walkwayOptimization: afterAnalysis.walkwayScore,
                vibeAlignment: afterAnalysis.vibeScore,
                energyEfficiency: afterAnalysis.daylightScore,
                costSavings: afterAnalysis.estimatedAnnualUSDSavings
            )

            proposals.append(
                OptimizationProposal(
                    title: strategy.title,
                    subtitle: strategy.subtitle,
                    strategy: strategy.rawValue,
                    beforeSnapshot: snapshot,
                    afterSnapshot: optimizedSnapshot,
                    beforeAnalysis: beforeAnalysis,
                    afterAnalysis: afterAnalysis,
                    metrics: metrics,
                    changes: deltas
                )
            )
        }

        return proposals.sorted { $0.afterAnalysis.overallScore > $1.afterAnalysis.overallScore }
    }

    func optimize(
        snapshot: RoomSnapshot,
        strategy: Strategy,
        vibes: [VibePreference] = [],
        maxIterations: Int = 90
    ) -> RoomSnapshot {
        var items = snapshot.furnitureItems
        let dims = snapshot.dimensions
        let doors = snapshot.roomFeatures.filter { $0.type == .door }
        let windows = snapshot.roomFeatures.filter { $0.type == .window }
        let radiators = snapshot.roomFeatures.filter { $0.type == .radiator }
        let outlets = snapshot.roomFeatures.filter { $0.type == .outlet }

        // Step 1: Initial smart anchor placement per strategy for non-fixed movable items
        for idx in items.indices where canMove(items[idx]) {
            var item = items[idx]
            let isTallStorage = item.furnitureItem.category == .storage && item.furnitureItem.dimensions.height >= 1.15
            let isDesk = item.furnitureItem.name.lowercased().contains("desk")
            let isPlant = item.furnitureItem.category == .decor && item.furnitureItem.dimensions.height >= 0.3

            switch strategy {
            case .daylightEco:
                if isTallStorage {
                    // Move tall storage away from windows to the far wall opposite the first window
                    if let window = windows.first {
                        let targetZ = window.position.z < dims.length / 2.0
                            ? dims.length - item.effectiveHalfExtents.z - 0.12
                            : item.effectiveHalfExtents.z + 0.12
                        let targetX = dims.width * (window.position.x < dims.width / 2.0 ? 0.78 : 0.22)
                        item.rotation = 0
                        item.position = snapshot.clampedPosition(for: item, proposed: SIMD3(targetX, 0, targetZ))
                    }
                } else if isDesk, let window = windows.first {
                    let offsetZ: Double = window.position.z < dims.length / 2.0 ? 0.75 : -0.75
                    item.rotation = 0
                    item.position = snapshot.clampedPosition(for: item, proposed: SIMD3(window.position.x, 0, window.position.z + offsetZ))
                } else if isPlant, let window = windows.first {
                    let cornerX = window.position.x < dims.width / 2.0 ? window.position.x + 0.9 : window.position.x - 0.9
                    let offsetZ: Double = window.position.z < dims.length / 2.0 ? 0.55 : -0.55
                    item.position = snapshot.clampedPosition(for: item, proposed: SIMD3(cornerX, 0, window.position.z + offsetZ))
                }

            case .openWalkway:
                if item.furnitureItem.category == .storage || item.furnitureItem.category == .bedding {
                    // Align large pieces flush to walls away from doors
                    let doorX = doors.first?.position.x ?? 0.5
                    let targetX = doorX < dims.width / 2.0 ? dims.width - item.effectiveHalfExtents.x - 0.12 : item.effectiveHalfExtents.x + 0.12
                    item.rotation = 0
                    item.position = snapshot.clampedPosition(for: item, proposed: SIMD3(targetX, 0, item.position.z))
                } else if item.furnitureItem.category == .seating {
                    item.rotation = 0
                    let targetX = dims.width * 0.54
                    let targetZ = dims.length * 0.58
                    item.position = snapshot.clampedPosition(for: item, proposed: SIMD3(targetX, 0, targetZ))
                }

            case .balancedSocial:
                if isDesk, let outlet = outlets.first {
                    item.rotation = 0
                    let offsetX: Double = outlet.position.x < dims.width / 2.0 ? 0.45 : -0.45
                    let offsetZ: Double = outlet.position.z < dims.length / 2.0 ? 0.55 : -0.55
                    item.position = snapshot.clampedPosition(for: item, proposed: SIMD3(outlet.position.x + offsetX, 0, outlet.position.z + offsetZ))
                } else if item.furnitureItem.name.lowercased().contains("coffee table") {
                    item.position = snapshot.clampedPosition(for: item, proposed: SIMD3(dims.width * 0.52, 0, dims.length * 0.48))
                }
            }
            items[idx] = item
        }

        // Step 2: Force-directed relaxation with convergence check BEFORE assignment
        let clearanceMargin: Double = strategy == .openWalkway ? 0.30 : 0.20

        for iteration in 0..<maxIterations {
            let previousPositions = items.map(\.position)
            var forces = Array(repeating: SIMD3<Double>.zero, count: items.count)

            for i in items.indices where canMove(items[i]) {
                let item = items[i]
                var net = SIMD3<Double>.zero

                // 1) Strong overlap & clearance repulsion against all other solid items
                for j in items.indices where i != j {
                    let other = items[j]
                    if item.furnitureItem.dimensions.height < 0.05 || other.furnitureItem.dimensions.height < 0.05 {
                        continue
                    }
                    let a = item.effectiveHalfExtents
                    let b = other.effectiveHalfExtents
                    let dx = item.position.x - other.position.x
                    let dz = item.position.z - other.position.z
                    let minDX = a.x + b.x + clearanceMargin
                    let minDZ = a.z + b.z + clearanceMargin
                    let overlapX = minDX - abs(dx)
                    let overlapZ = minDZ - abs(dz)

                    if overlapX > 0 && overlapZ > 0 {
                        if overlapX < overlapZ {
                            let signX = dx == 0 ? (i < j ? -1.0 : 1.0) : (dx > 0 ? 1.0 : -1.0)
                            net.x += signX * overlapX * 1.35
                        } else {
                            let signZ = dz == 0 ? (i < j ? -1.0 : 1.0) : (dz > 0 ? 1.0 : -1.0)
                            net.z += signZ * overlapZ * 1.35
                        }
                    }
                }

                // 2) Keep doors clear (1.05 m radius from door center)
                for door in doors {
                    let diff = item.position - door.position
                    let dist = sqrt(diff.x * diff.x + diff.z * diff.z)
                    let minDoorDist = 1.05 + max(item.effectiveHalfExtents.x, item.effectiveHalfExtents.z) * 0.65
                    if dist < minDoorDist {
                        let nx = dist > 0.001 ? diff.x / dist : 0.3
                        let nz = dist > 0.001 ? diff.z / dist : -1.0
                        let push = (minDoorDist - dist) * 1.25
                        net.x += nx * push
                        net.z += nz * push
                    }
                }

                // 3) Keep radiators unblocked (0.52 m edge clearance)
                for rad in radiators {
                    let half = item.effectiveHalfExtents
                    let dx = item.position.x - rad.position.x
                    let dz = item.position.z - rad.position.z
                    let edgeDist = sqrt(pow(max(abs(dx) - half.x, 0), 2) + pow(max(abs(dz) - half.z, 0), 2))
                    if edgeDist < 0.55 {
                        let dist = max(0.05, sqrt(dx * dx + dz * dz))
                        let push = (0.58 - edgeDist) * 1.15
                        net.x += (dx / dist) * push
                        net.z += (dz / dist) * push
                    }
                }

                // 4) Keep tall storage out of window daylight cone
                if item.furnitureItem.category == .storage && item.furnitureItem.dimensions.height >= 1.15 {
                    for win in windows {
                        let dx = item.position.x - win.position.x
                        let dz = item.position.z - win.position.z
                        let dist = max(0.05, sqrt(dx * dx + dz * dz))
                        if dist < 1.65 {
                            net.x += (dx / dist) * (1.7 - dist) * 0.85
                            net.z += (dz / dist) * (1.7 - dist) * 0.85
                        }
                    }
                }

                // 5) Gentle strategy-specific attraction
                if strategy == .balancedSocial && item.furnitureItem.category == .tables && !item.furnitureItem.name.lowercased().contains("desk") {
                    if let sofa = items.first(where: { $0.furnitureItem.category == .seating }) {
                        let targetZ = sofa.position.z + (sofa.position.z < dims.length / 2.0 ? 1.05 : -1.05)
                        net.x += (sofa.position.x - item.position.x) * 0.14
                        net.z += (targetZ - item.position.z) * 0.14
                    }
                } else if vibes.contains(.bohoEco) && item.furnitureItem.category == .decor && item.furnitureItem.dimensions.height >= 0.3 {
                    if let win = windows.first {
                        let dist = horizontalDistance(item.position, win.position)
                        if dist > 1.4 {
                            net.x += (win.position.x - item.position.x) * 0.12
                            net.z += (win.position.z - item.position.z) * 0.12
                        }
                    }
                }

                forces[i] = net
            }

            let stepScale = 0.42
            var maxDelta = 0.0
            for i in items.indices where canMove(items[i]) {
                let deltaX = max(-0.28, min(0.28, forces[i].x * stepScale))
                let deltaZ = max(-0.28, min(0.28, forces[i].z * stepScale))
                let proposed = SIMD3<Double>(items[i].position.x + deltaX, 0.0, items[i].position.z + deltaZ)
                let clamped = snapshot.clampedPosition(for: items[i], proposed: proposed)
                let moved = horizontalDistance(previousPositions[i], clamped)
                maxDelta = max(maxDelta, moved)
                items[i].position = clamped
            }

            if iteration > 12 && maxDelta < 0.008 {
                break
            }
        }

        // Step 3: Final hard overlap resolution pass so returned layouts stay clean
        for _ in 0..<24 {
            var anyOverlap = false
            for i in 0..<items.count {
                for j in (i + 1)..<items.count {
                    guard items[i].intersects(with: items[j]) else { continue }
                    anyOverlap = true
                    let a = items[i].effectiveHalfExtents
                    let b = items[j].effectiveHalfExtents
                    let dx = items[i].position.x - items[j].position.x
                    let dz = items[i].position.z - items[j].position.z
                    let overlapX = (a.x + b.x + 0.04) - abs(dx)
                    let overlapZ = (a.z + b.z + 0.04) - abs(dz)
                    let shiftX = overlapX <= overlapZ ? (dx >= 0 ? overlapX : -overlapX) : 0
                    let shiftZ = overlapX > overlapZ ? (dz >= 0 ? overlapZ : -overlapZ) : 0

                    if canMove(items[i]) && canMove(items[j]) {
                        items[i].position = snapshot.clampedPosition(for: items[i], proposed: SIMD3(items[i].position.x + shiftX * 0.55, 0, items[i].position.z + shiftZ * 0.55))
                        items[j].position = snapshot.clampedPosition(for: items[j], proposed: SIMD3(items[j].position.x - shiftX * 0.55, 0, items[j].position.z - shiftZ * 0.55))
                    } else if canMove(items[i]) {
                        items[i].position = snapshot.clampedPosition(for: items[i], proposed: SIMD3(items[i].position.x + shiftX, 0, items[i].position.z + shiftZ))
                    } else if canMove(items[j]) {
                        items[j].position = snapshot.clampedPosition(for: items[j], proposed: SIMD3(items[j].position.x - shiftX, 0, items[j].position.z - shiftZ))
                    }
                }
            }
            if !anyOverlap { break }
        }

        var result = snapshot
        result.id = UUID()
        result.name = "\(snapshot.name) · \(strategy.title)"
        result.furnitureItems = items
        result.updatedAt = Date()
        return result
    }

    private func canMove(_ placement: FurniturePlacement) -> Bool {
        !placement.isFixed && placement.furnitureItem.properties.isMovable
    }

    private func horizontalDistance(_ a: SIMD3<Double>, _ b: SIMD3<Double>) -> Double {
        let dx = a.x - b.x
        let dz = a.z - b.z
        return sqrt(dx * dx + dz * dz)
    }

    private func computeMovementDeltas(
        before: RoomSnapshot,
        after: RoomSnapshot,
        strategy: Strategy
    ) -> [MovementDelta] {
        var deltas: [MovementDelta] = []
        for afterItem in after.furnitureItems {
            guard let beforeItem = before.furnitureItems.first(where: { $0.id == afterItem.id }) else { continue }
            let dist = horizontalDistance(beforeItem.position, afterItem.position)
            let rotDeg = abs((afterItem.rotation - beforeItem.rotation) * 180.0 / .pi)
            if dist >= 0.08 || rotDeg >= 5.0 {
                let reason: String
                switch strategy {
                case .daylightEco:
                    reason = afterItem.furnitureItem.category == .storage
                        ? "Cleared window daylight path"
                        : (afterItem.furnitureItem.category == .decor ? "Moved into natural sunlight" : "Improved daylight & airflow")
                case .openWalkway:
                    reason = "Widened circulation corridor"
                case .balancedSocial:
                    reason = "Balanced seating & walkway flow"
                }
                deltas.append(
                    MovementDelta(
                        id: afterItem.id,
                        itemName: afterItem.furnitureItem.name,
                        distanceMeters: dist,
                        rotationDegrees: rotDeg,
                        reason: reason
                    )
                )
            }
        }
        return deltas.sorted { $0.distanceMeters > $1.distanceMeters }
    }
}

// MARK: - Observable MainActor Wrapper

@Observable
@MainActor
final class LayoutOptimizer {
    var isOptimizing = false
    var proposals: [OptimizationProposal] = []
    var lastError: String?

    private let engine = LayoutOptimizerEngine()

    func generateProposals(for snapshot: RoomSnapshot, vibes: [VibePreference]) -> [OptimizationProposal] {
        isOptimizing = true
        lastError = nil
        defer { isOptimizing = false }

        let generated = engine.generateProposals(for: snapshot, vibes: vibes)
        proposals = generated
        if generated.isEmpty {
            lastError = "Add at least one unlocked, movable piece of furniture to optimize."
        }
        return generated
    }
}
