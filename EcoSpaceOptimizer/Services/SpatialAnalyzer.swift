//
//  SpatialAnalyzer.swift
//  EcoSpaceOptimizer
//
//  Pure, deterministic spatial geometry analyzer computing collisions,
//  10cm BFS walkway circulation, window daylight cones, radiator clearances,
//  eco energy savings, vibe alignment, and human-readable diagnostic findings.
//

import Foundation

nonisolated struct SpatialAnalyzer: Sendable {
    private let gridResolution: Double = 0.10 // 10 cm grid cells
    private let targetDoorClearance: Double = 0.90 // 90 cm clear arc in front of doors
    private let targetRadiatorClearance: Double = 0.40 // 40 cm clearance around radiators
    private let kWhRateUSD: Double = 0.18 // avg USD/kWh for transparent estimate
    private let kgCO2PerkWh: Double = 0.39 // avg kg CO2/kWh

    func analyze(_ snapshot: RoomSnapshot, vibes: [VibePreference] = []) -> RoomAnalysis {
        let solidItems = snapshot.furnitureItems.filter { $0.furnitureItem.dimensions.height >= 0.05 }
        let collisions = detectCollisions(in: snapshot.furnitureItems)
        let outOfBounds = snapshot.furnitureItems
            .filter { $0.isOutOfBounds(in: snapshot.dimensions) }
            .map(\.id)

        let totalArea = max(0.01, snapshot.dimensions.area)
        let occupiedArea = solidItems.reduce(0.0) { $0 + $1.furnitureItem.area }
        let freeFloorRatio = max(0.0, min(1.0, (totalArea - occupiedArea) / totalArea))

        let doors = snapshot.roomFeatures.filter { $0.type == .door }
        let windows = snapshot.roomFeatures.filter { $0.type == .window }
        let radiators = snapshot.roomFeatures.filter { $0.type == .radiator }
        let outlets = snapshot.roomFeatures.filter { $0.type == .outlet }

        let reachableRatio = computeReachableFloorRatio(snapshot: snapshot, solidItems: solidItems, doors: doors)
        let minDoorClearance = computeMinimumDoorClearance(doors: doors, solidItems: solidItems, dimensions: snapshot.dimensions)

        // Walkway score combines reachable ratio, open floor ratio, door clearance, and collision penalty.
        var walkwayScore = (reachableRatio * 55.0) + (min(1.0, freeFloorRatio / 0.65) * 25.0)
        if doors.isEmpty {
            walkwayScore += 20.0
        } else {
            walkwayScore += min(1.0, minDoorClearance / targetDoorClearance) * 20.0
        }
        walkwayScore -= Double(collisions.count) * 18.0
        walkwayScore -= Double(outOfBounds.count) * 12.0
        walkwayScore = clampScore(walkwayScore)

        // Daylight & Eco score
        let windowBlockers = detectWindowBlockers(windows: windows, solidItems: solidItems, dimensions: snapshot.dimensions)
        let radiatorBlockers = detectRadiatorBlockers(radiators: radiators, solidItems: solidItems)
        let daylightScore = computeDaylightAndEcoScore(
            snapshot: snapshot,
            windows: windows,
            radiators: radiators,
            windowBlockers: windowBlockers,
            radiatorBlockers: radiatorBlockers
        )

        // Transparent, deterministic annual savings model tied to daylight, radiator airflow, and eco-rated materials
        let lightingEfficiencyGain = max(0.0, (daylightScore - 40.0) / 60.0) * 160.0
        let hvacEfficiencyGain = radiatorBlockers.isEmpty ? 120.0 : max(0.0, 120.0 - Double(radiatorBlockers.count) * 55.0)
        let ecoRatingBonus = snapshot.furnitureItems.isEmpty ? 0.0 : (snapshot.averageEcoRating - 2.5) * 18.0
        let annualKWh = max(0.0, lightingEfficiencyGain + hvacEfficiencyGain + ecoRatingBonus)
        let annualCO2 = annualKWh * kgCO2PerkWh
        let annualUSD = annualKWh * kWhRateUSD

        // Vibe score
        let vibeScore = computeVibeScore(
            snapshot: snapshot,
            vibes: vibes.isEmpty ? [.bohoEco, .minimalist] : vibes,
            freeFloorRatio: freeFloorRatio,
            walkwayScore: walkwayScore,
            daylightScore: daylightScore,
            windows: windows,
            outlets: outlets
        )

        let overallScore = clampScore(
            (walkwayScore * 0.36) + (daylightScore * 0.34) + (vibeScore * 0.30)
        )

        let findings = buildFindings(
            snapshot: snapshot,
            collisions: collisions,
            outOfBounds: outOfBounds,
            minDoorClearance: minDoorClearance,
            hasDoors: !doors.isEmpty,
            windowBlockers: windowBlockers,
            radiatorBlockers: radiatorBlockers,
            freeFloorRatio: freeFloorRatio
        )

        return RoomAnalysis(
            overallScore: overallScore,
            walkwayScore: walkwayScore,
            daylightScore: daylightScore,
            vibeScore: vibeScore,
            freeFloorRatio: freeFloorRatio,
            reachableFloorRatio: reachableRatio,
            minimumDoorClearance: minDoorClearance,
            estimatedAnnualKWhSavings: annualKWh,
            estimatedAnnualCO2SavingsKg: annualCO2,
            estimatedAnnualUSDSavings: annualUSD,
            collisions: collisions,
            outOfBoundsItemIDs: outOfBounds,
            blockedRadiatorItemIDs: radiatorBlockers,
            windowBlockingItemIDs: windowBlockers,
            findings: findings
        )
    }

    // MARK: - Collision & Bounds

    func detectCollisions(in items: [FurniturePlacement]) -> [CollisionPair] {
        var pairs: [CollisionPair] = []
        guard items.count > 1 else { return pairs }
        for i in 0..<(items.count - 1) {
            for j in (i + 1)..<items.count {
                if items[i].intersects(with: items[j]) {
                    pairs.append(
                        CollisionPair(
                            firstID: items[i].id,
                            secondID: items[j].id,
                            firstName: items[i].furnitureItem.name,
                            secondName: items[j].furnitureItem.name
                        )
                    )
                }
            }
        }
        return pairs
    }

    // MARK: - 10 cm BFS Walkway Flow

    private func computeReachableFloorRatio(
        snapshot: RoomSnapshot,
        solidItems: [FurniturePlacement],
        doors: [RoomFeature]
    ) -> Double {
        let cols = max(4, Int(ceil(snapshot.dimensions.width / gridResolution)))
        let rows = max(4, Int(ceil(snapshot.dimensions.length / gridResolution)))
        var blocked = Array(repeating: false, count: cols * rows)
        var totalFree = 0

        for r in 0..<rows {
            let z = (Double(r) + 0.5) * gridResolution
            for c in 0..<cols {
                let x = (Double(c) + 0.5) * gridResolution
                let isOccupied = solidItems.contains { $0.containsPoint(x: x, z: z, inflation: 0.0) }
                blocked[r * cols + c] = isOccupied
                if !isOccupied { totalFree += 1 }
            }
        }

        guard totalFree > 0 else { return 0.0 }

        var visited = Array(repeating: false, count: cols * rows)
        var queue: [(Int, Int)] = []

        func enqueueNearestFree(x: Double, z: Double) {
            let sc = min(max(Int(x / gridResolution), 0), cols - 1)
            let sr = min(max(Int(z / gridResolution), 0), rows - 1)
            if !blocked[sr * cols + sc] {
                visited[sr * cols + sc] = true
                queue.append((sc, sr))
                return
            }
            for radius in 1...6 {
                for dr in -radius...radius {
                    for dc in -radius...radius {
                        let nc = sc + dc
                        let nr = sr + dr
                        guard nc >= 0, nc < cols, nr >= 0, nr < rows else { continue }
                        if !blocked[nr * cols + nc] {
                            visited[nr * cols + nc] = true
                            queue.append((nc, nr))
                            return
                        }
                    }
                }
            }
        }

        if let door = doors.first {
            enqueueNearestFree(x: door.position.x, z: door.position.z)
        } else {
            enqueueNearestFree(x: snapshot.dimensions.width / 2.0, z: snapshot.dimensions.length / 2.0)
        }

        var head = 0
        var reached = 0
        let dirs = [(1, 0), (-1, 0), (0, 1), (0, -1)]
        while head < queue.count {
            let (c, r) = queue[head]
            head += 1
            reached += 1
            for (dc, dr) in dirs {
                let nc = c + dc
                let nr = r + dr
                guard nc >= 0, nc < cols, nr >= 0, nr < rows else { continue }
                let idx = nr * cols + nc
                if !visited[idx] && !blocked[idx] {
                    visited[idx] = true
                    queue.append((nc, nr))
                }
            }
        }

        return min(1.0, Double(reached) / Double(totalFree))
    }

    private func computeMinimumDoorClearance(
        doors: [RoomFeature],
        solidItems: [FurniturePlacement],
        dimensions: RoomDimensions
    ) -> Double {
        guard !doors.isEmpty else { return min(dimensions.width, dimensions.length) }
        guard !solidItems.isEmpty else { return min(dimensions.width, dimensions.length) }

        var minClearance = max(dimensions.width, dimensions.length)
        for door in doors {
            for item in solidItems {
                let dist = distanceFromPointToItemEdge(x: door.position.x, z: door.position.z, item: item)
                minClearance = min(minClearance, dist)
            }
        }
        return max(0.0, minClearance)
    }

    // MARK: - Daylight & Radiator Analysis

    private func detectWindowBlockers(
        windows: [RoomFeature],
        solidItems: [FurniturePlacement],
        dimensions: RoomDimensions
    ) -> [UUID] {
        var blockers = Set<UUID>()
        for window in windows {
            let winHalfSpan = max(0.5, window.dimensions.x / 2.0)
            for item in solidItems where item.furnitureItem.dimensions.height >= 1.15 {
                let dx = abs(item.position.x - window.position.x)
                let dz = abs(item.position.z - window.position.z)
                let nearNorthOrSouth = (window.position.z < 0.25 || window.position.z > dimensions.length - 0.25)
                let half = item.effectiveHalfExtents
                if nearNorthOrSouth {
                    if dz - half.z < 0.85 && dx < winHalfSpan + half.x * 0.6 {
                        blockers.insert(item.id)
                    }
                } else {
                    if dx - half.x < 0.85 && dz < winHalfSpan + half.z * 0.6 {
                        blockers.insert(item.id)
                    }
                }
            }
        }
        return Array(blockers)
    }

    private func detectRadiatorBlockers(
        radiators: [RoomFeature],
        solidItems: [FurniturePlacement]
    ) -> [UUID] {
        var blockers = Set<UUID>()
        for rad in radiators {
            for item in solidItems {
                let dist = distanceFromPointToItemEdge(x: rad.position.x, z: rad.position.z, item: item)
                if dist < targetRadiatorClearance {
                    blockers.insert(item.id)
                }
            }
        }
        return Array(blockers)
    }

    private func computeDaylightAndEcoScore(
        snapshot: RoomSnapshot,
        windows: [RoomFeature],
        radiators: [RoomFeature],
        windowBlockers: [UUID],
        radiatorBlockers: [UUID]
    ) -> Double {
        var score = windows.isEmpty ? 55.0 : 72.0

        // Penalize tall furniture obstructing windows
        score -= Double(windowBlockers.count) * 20.0

        // Penalize furniture suffocating radiators
        score -= Double(radiatorBlockers.count) * 16.0

        // Reward desks, seating, and plants placed inside daylight range of windows
        if !windows.isEmpty {
            var sunlitBenefitCount = 0
            for item in snapshot.furnitureItems {
                let isLightSeeker = item.furnitureItem.category == .tables ||
                    item.furnitureItem.category == .decor ||
                    item.furnitureItem.category == .seating
                guard isLightSeeker else { continue }
                let closest = windows.map { horizontalDistance(item.position, $0.position) }.min() ?? 99.0
                if closest <= 2.1 {
                    sunlitBenefitCount += 1
                }
            }
            score += min(18.0, Double(sunlitBenefitCount) * 6.0)
        }

        // Eco material bonus (1..5 avg)
        if !snapshot.furnitureItems.isEmpty {
            score += (snapshot.averageEcoRating - 3.0) * 4.5
        }

        return clampScore(score)
    }

    // MARK: - Vibe Scoring

    private func computeVibeScore(
        snapshot: RoomSnapshot,
        vibes: [VibePreference],
        freeFloorRatio: Double,
        walkwayScore: Double,
        daylightScore: Double,
        windows: [RoomFeature],
        outlets: [RoomFeature]
    ) -> Double {
        guard !vibes.isEmpty else { return 70.0 }
        var total = 0.0

        for vibe in vibes {
            switch vibe {
            case .minimalist:
                let openness = min(1.0, freeFloorRatio / 0.65) * 70.0
                let uncluttered = walkwayScore * 0.30
                total += openness + uncluttered

            case .bohoEco:
                let ecoPart = (snapshot.averageEcoRating / 5.0) * 40.0
                let plantCount = snapshot.furnitureItems.filter { $0.furnitureItem.category == .decor }.count
                let plantsNearLight = snapshot.furnitureItems.filter { item in
                    item.furnitureItem.category == .decor &&
                        windows.contains { horizontalDistance(item.position, $0.position) <= 2.2 }
                }.count
                let naturePart = plantCount == 0 ? 20.0 : min(35.0, Double(plantsNearLight) * 18.0 + 10.0)
                total += ecoPart + naturePart + (daylightScore * 0.25)

            case .cozy:
                let seating = snapshot.furnitureItems.filter { $0.furnitureItem.category == .seating }
                let tables = snapshot.furnitureItems.filter { $0.furnitureItem.category == .tables }
                var grouping = 45.0
                if let s = seating.first, let t = tables.first {
                    let dist = horizontalDistance(s.position, t.position)
                    grouping = dist <= 1.6 ? 88.0 : max(45.0, 88.0 - (dist - 1.6) * 20.0)
                }
                let lightingBonus = snapshot.furnitureItems.contains { $0.furnitureItem.category == .lighting } ? 10.0 : 0.0
                total += min(100.0, grouping + lightingBonus)

            case .techForward:
                let desks = snapshot.furnitureItems.filter { $0.furnitureItem.name.lowercased().contains("desk") || $0.furnitureItem.category == .tables }
                var outletScore = 60.0
                if let desk = desks.first, !outlets.isEmpty {
                    let minOutletDist = outlets.map { horizontalDistance(desk.position, $0.position) }.min() ?? 5.0
                    outletScore = minOutletDist <= 1.5 ? 92.0 : max(45.0, 92.0 - (minOutletDist - 1.5) * 20.0)
                }
                total += (outletScore * 0.55) + (walkwayScore * 0.45)

            case .industrial:
                let flowPart = walkwayScore * 0.65
                let metalOrWood = snapshot.furnitureItems.filter {
                    let m = $0.furnitureItem.properties.material.lowercased()
                    return m.contains("steel") || m.contains("metal") || m.contains("walnut") || m.contains("oak")
                }.count
                let ratio = snapshot.furnitureItems.isEmpty ? 0.5 : Double(metalOrWood) / Double(snapshot.furnitureItems.count)
                total += flowPart + (ratio * 35.0)

            case .scandinavian:
                total += (daylightScore * 0.50) + (walkwayScore * 0.30) + min(20.0, freeFloorRatio * 32.0)
            }
        }

        return clampScore(total / Double(vibes.count))
    }

    // MARK: - Findings Builder

    private func buildFindings(
        snapshot: RoomSnapshot,
        collisions: [CollisionPair],
        outOfBounds: [UUID],
        minDoorClearance: Double,
        hasDoors: Bool,
        windowBlockers: [UUID],
        radiatorBlockers: [UUID],
        freeFloorRatio: Double
    ) -> [SpatialFinding] {
        var findings: [SpatialFinding] = []

        for pair in collisions.prefix(3) {
            findings.append(
                SpatialFinding(
                    severity: .critical,
                    title: "Overlap detected",
                    detail: "\(pair.firstName) overlaps \(pair.secondName)."
                )
            )
        }

        if !outOfBounds.isEmpty {
            findings.append(
                SpatialFinding(
                    severity: .critical,
                    title: "Out of wall bounds",
                    detail: "\(outOfBounds.count) piece(s) extend past room walls."
                )
            )
        }

        if hasDoors && minDoorClearance < targetDoorClearance {
            findings.append(
                SpatialFinding(
                    severity: .warning,
                    title: "Tight doorway clearance",
                    detail: "Clearance is \(Int((minDoorClearance * 100).rounded())) cm (target ≥ 90 cm)."
                )
            )
        }

        for id in windowBlockers {
            if let item = snapshot.furnitureItems.first(where: { $0.id == id }) {
                findings.append(
                    SpatialFinding(
                        severity: .warning,
                        title: "Daylight obstructed",
                        detail: "\(item.furnitureItem.name) blocks natural window light."
                    )
                )
            }
        }

        for id in radiatorBlockers {
            if let item = snapshot.furnitureItems.first(where: { $0.id == id }) {
                findings.append(
                    SpatialFinding(
                        severity: .warning,
                        title: "Radiator airflow blocked",
                        detail: "\(item.furnitureItem.name) is within 40 cm of a radiator."
                    )
                )
            }
        }

        if findings.isEmpty {
            findings.append(
                SpatialFinding(
                    severity: .positive,
                    title: "Balanced spatial flow",
                    detail: "\(Int((freeFloorRatio * 100).rounded()))% open floor with zero overlaps or airflow obstructions."
                )
            )
        }

        return findings
    }

    // MARK: - Geometry Helpers

    private func horizontalDistance(_ a: SIMD3<Double>, _ b: SIMD3<Double>) -> Double {
        let dx = a.x - b.x
        let dz = a.z - b.z
        return sqrt(dx * dx + dz * dz)
    }

    private func distanceFromPointToItemEdge(x: Double, z: Double, item: FurniturePlacement) -> Double {
        let half = item.effectiveHalfExtents
        let dx = max(abs(x - item.position.x) - half.x, 0.0)
        let dz = max(abs(z - item.position.z) - half.z, 0.0)
        return sqrt(dx * dx + dz * dz)
    }

    private func clampScore(_ value: Double) -> Double {
        min(100.0, max(0.0, value))
    }
}
