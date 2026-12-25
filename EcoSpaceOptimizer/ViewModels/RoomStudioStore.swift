//
//  RoomStudioStore.swift
//  EcoSpaceOptimizer
//
//  Shared @Observable @MainActor state container for the active room,
//  undo/redo stack, spatial analysis, saved SwiftData rooms/suggestions,
//  and measurement preferences.
//

import Foundation
import Observation
import SwiftData
import SwiftUI

@Observable
@MainActor
final class RoomStudioStore {
    var activeRoom: RoomSnapshot
    var savedRooms: [RoomSnapshot] = []
    var activeVibes: [VibePreference] = [.bohoEco, .minimalist]
    var selectedItemID: UUID?
    var proposals: [OptimizationProposal] = []
    var selectedTab: AppTab = .studio
    var unit: MeasurementUnit = .metric {
        didSet {
            UserDefaults.standard.set(unit.rawValue, forKey: Self.unitStorageKey)
        }
    }
    var bannerMessage: String?
    var lastError: String?

    private(set) var undoStack: [RoomSnapshot] = []
    private(set) var redoStack: [RoomSnapshot] = []

    let analyzer = SpatialAnalyzer()
    let optimizer = LayoutOptimizer()
    private var modelContext: ModelContext?

    private static let unitStorageKey = "ecospace.measurementUnit"
    private static let lastRoomIDKey = "ecospace.activeRoomID"

    enum AppTab: String, CaseIterable, Hashable, Identifiable {
        case studio
        case catalog
        case scan
        case settings

        var id: String { rawValue }
    }

    var currentAnalysis: RoomAnalysis {
        analyzer.analyze(activeRoom, vibes: activeVibes)
    }

    var canUndo: Bool { !undoStack.isEmpty }
    var canRedo: Bool { !redoStack.isEmpty }

    var selectedPlacement: FurniturePlacement? {
        guard let id = selectedItemID else { return nil }
        return activeRoom.furnitureItems.first { $0.id == id }
    }

    init(initialRoom: RoomSnapshot = RoomSpecimenLibrary.sunlitStudioLoft) {
        self.activeRoom = initialRoom
        if let savedUnit = UserDefaults.standard.string(forKey: Self.unitStorageKey),
           let parsed = MeasurementUnit(rawValue: savedUnit) {
            self.unit = parsed
        }
    }

    func attach(modelContext: ModelContext) {
        guard self.modelContext == nil else { return }
        self.modelContext = modelContext
        loadPersistedRooms()
    }

    func loadPersistedRooms() {
        guard let context = modelContext else {
            savedRooms = RoomSpecimenLibrary.allSpecimens
            return
        }

        let descriptor = FetchDescriptor<RoomLayout>(sortBy: [SortDescriptor(\.updatedAt, order: .reverse)])
        let existing = (try? context.fetch(descriptor)) ?? []

        if existing.isEmpty {
            // Seed the 4 real built-in room specimens on first launch
            for specimen in RoomSpecimenLibrary.allSpecimens {
                let model = RoomLayout(
                    id: specimen.id,
                    name: specimen.name,
                    roomDimensions: specimen.dimensions,
                    furnitureItems: specimen.furnitureItems,
                    roomFeatures: specimen.roomFeatures,
                    vibeScore: analyzer.analyze(specimen, vibes: activeVibes).overallScore,
                    isSpecimen: true
                )
                context.insert(model)
            }
            try? context.save()
        }

        let refreshed = (try? context.fetch(descriptor)) ?? []
        savedRooms = refreshed.map { $0.toSnapshot() }

        if let lastIDString = UserDefaults.standard.string(forKey: Self.lastRoomIDKey),
           let lastID = UUID(uuidString: lastIDString),
           let match = savedRooms.first(where: { $0.id == lastID }) {
            activeRoom = match
        } else if let first = savedRooms.first(where: { $0.id == RoomSpecimenLibrary.sunlitStudioLoft.id }) ?? savedRooms.first {
            activeRoom = first
        }
    }

    func selectRoom(_ snapshot: RoomSnapshot) {
        activeRoom = snapshot
        selectedItemID = nil
        undoStack.removeAll()
        redoStack.removeAll()
        proposals.removeAll()
        UserDefaults.standard.set(snapshot.id.uuidString, forKey: Self.lastRoomIDKey)
    }

    func createRoom(name: String, width: Double, length: Double, height: Double, includeWindowAndDoor: Bool = true) {
        var features: [RoomFeature] = []
        if includeWindowAndDoor {
            features.append(RoomFeature(type: .window, position: SIMD3(width * 0.5, 1.0, 0.0), dimensions: SIMD3(min(1.8, width * 0.45), 1.4, 0.12)))
            features.append(RoomFeature(type: .door, position: SIMD3(min(0.85, width * 0.25), 0.0, length), dimensions: SIMD3(0.9, 2.1, 0.12)))
        }
        let snapshot = RoomSnapshot(
            name: name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Custom Room" : name.trimmingCharacters(in: .whitespacesAndNewlines),
            dimensions: RoomDimensions(width: max(2.0, min(20.0, width)), length: max(2.0, min(20.0, length)), height: max(2.0, min(6.0, height))),
            furnitureItems: [],
            roomFeatures: features,
            isSpecimen: false
        )
        persistSnapshot(snapshot)
        selectRoom(snapshot)
        showBanner("Created \(snapshot.name)")
    }

    func duplicateActiveRoom() {
        var copy = activeRoom
        copy.id = UUID()
        copy.name = "\(activeRoom.name) Copy"
        copy.isSpecimen = false
        copy.createdAt = Date()
        copy.updatedAt = Date()
        persistSnapshot(copy)
        selectRoom(copy)
        showBanner("Duplicated room")
    }

    func deleteRoom(_ snapshot: RoomSnapshot) {
        if let context = modelContext {
            let targetID = snapshot.id
            let descriptor = FetchDescriptor<RoomLayout>(predicate: #Predicate { $0.id == targetID })
            if let model = (try? context.fetch(descriptor))?.first {
                context.delete(model)
                try? context.save()
            }
        }
        savedRooms.removeAll { $0.id == snapshot.id }
        if activeRoom.id == snapshot.id {
            if let fallback = savedRooms.first {
                selectRoom(fallback)
            } else {
                resetSpecimens()
            }
        }
    }

    func resetSpecimens() {
        if let context = modelContext {
            for specimen in RoomSpecimenLibrary.allSpecimens {
                let targetID = specimen.id
                let descriptor = FetchDescriptor<RoomLayout>(predicate: #Predicate { $0.id == targetID })
                if let existing = (try? context.fetch(descriptor))?.first {
                    existing.apply(snapshot: specimen)
                    existing.vibeScore = analyzer.analyze(specimen, vibes: activeVibes).overallScore
                } else {
                    context.insert(RoomLayout(
                        id: specimen.id,
                        name: specimen.name,
                        roomDimensions: specimen.dimensions,
                        furnitureItems: specimen.furnitureItems,
                        roomFeatures: specimen.roomFeatures,
                        vibeScore: analyzer.analyze(specimen, vibes: activeVibes).overallScore,
                        isSpecimen: true
                    ))
                }
            }
            try? context.save()
        }
        loadPersistedRooms()
        if let loft = savedRooms.first(where: { $0.id == RoomSpecimenLibrary.sunlitStudioLoft.id }) {
            selectRoom(loft)
        }
        showBanner("Built-in specimens restored")
    }

    // MARK: - Editing & Undo / Redo

    func beginEditSnapshot() {
        undoStack.append(activeRoom)
        if undoStack.count > 40 { undoStack.removeFirst() }
        redoStack.removeAll()
    }

    func moveItem(id: UUID, to proposedPosition: SIMD3<Double>, recordUndo: Bool = false) {
        guard let index = activeRoom.furnitureItems.firstIndex(where: { $0.id == id }) else { return }
        guard !activeRoom.furnitureItems[index].isFixed else { return }
        if recordUndo { beginEditSnapshot() }

        let clamped = activeRoom.clampedPosition(for: activeRoom.furnitureItems[index], proposed: proposedPosition)
        activeRoom.furnitureItems[index].position = clamped
        activeRoom.updatedAt = Date()
        if recordUndo { persistSnapshot(activeRoom) }
    }

    func commitCurrentRoomState() {
        persistSnapshot(activeRoom)
    }

    func rotateSelected(by radians: Double = .pi / 2.0) {
        guard let id = selectedItemID,
              let index = activeRoom.furnitureItems.firstIndex(where: { $0.id == id }),
              !activeRoom.furnitureItems[index].isFixed else { return }
        beginEditSnapshot()
        activeRoom.furnitureItems[index].rotation += radians
        let clamped = activeRoom.clampedPosition(for: activeRoom.furnitureItems[index], proposed: activeRoom.furnitureItems[index].position)
        activeRoom.furnitureItems[index].position = clamped
        activeRoom.updatedAt = Date()
        persistSnapshot(activeRoom)
    }

    func toggleLockSelected() {
        guard let id = selectedItemID,
              let index = activeRoom.furnitureItems.firstIndex(where: { $0.id == id }) else { return }
        beginEditSnapshot()
        activeRoom.furnitureItems[index].isFixed.toggle()
        activeRoom.updatedAt = Date()
        persistSnapshot(activeRoom)
    }

    func deleteSelected() {
        guard let id = selectedItemID else { return }
        beginEditSnapshot()
        activeRoom.furnitureItems.removeAll { $0.id == id }
        selectedItemID = nil
        activeRoom.updatedAt = Date()
        persistSnapshot(activeRoom)
        showBanner("Removed piece from room")
    }

    func addFurnitureItem(_ item: FurnitureItem) {
        beginEditSnapshot()
        let center = SIMD3<Double>(activeRoom.dimensions.width / 2.0, 0, activeRoom.dimensions.length / 2.0)
        var placement = FurniturePlacement(furnitureItem: item, position: center)
        // Find a non-overlapping spot on a coarse grid if possible
        let steps = [0.0, 0.7, -0.7, 1.3, -1.3]
        outer: for dz in steps {
            for dx in steps {
                let candidate = activeRoom.clampedPosition(for: placement, proposed: SIMD3(center.x + dx, 0, center.z + dz))
                placement.position = candidate
                if !activeRoom.furnitureItems.contains(where: { $0.intersects(with: placement, margin: 0.08) }) {
                    break outer
                }
            }
        }
        placement.position = activeRoom.clampedPosition(for: placement, proposed: placement.position)
        activeRoom.furnitureItems.append(placement)
        selectedItemID = placement.id
        activeRoom.updatedAt = Date()
        persistSnapshot(activeRoom)
        showBanner("Added \(item.name) to \(activeRoom.name)")
    }

    func undo() {
        guard let previous = undoStack.popLast() else { return }
        redoStack.append(activeRoom)
        activeRoom = previous
        persistSnapshot(activeRoom)
    }

    func redo() {
        guard let next = redoStack.popLast() else { return }
        undoStack.append(activeRoom)
        activeRoom = next
        persistSnapshot(activeRoom)
    }

    // MARK: - Optimization & Persistence

    func toggleVibe(_ vibe: VibePreference) {
        if activeVibes.contains(vibe) {
            if activeVibes.count > 1 {
                activeVibes.removeAll { $0 == vibe }
            }
        } else {
            activeVibes.append(vibe)
        }
    }

    @discardableResult
    func runOptimization() -> [OptimizationProposal] {
        let generated = optimizer.generateProposals(for: activeRoom, vibes: activeVibes)
        proposals = generated
        return generated
    }

    func applyProposal(_ proposal: OptimizationProposal) {
        beginEditSnapshot()
        var updated = activeRoom
        updated.furnitureItems = proposal.afterSnapshot.furnitureItems
        updated.updatedAt = Date()
        activeRoom = updated
        persistSnapshot(activeRoom)
        showBanner("Applied \(proposal.title)")
    }

    func saveProposal(_ proposal: OptimizationProposal) {
        guard let context = modelContext else { return }
        let beforeData = try? RoomSerializer.encode(proposal.beforeSnapshot)
        let afterData = try? RoomSerializer.encode(proposal.afterSnapshot)
        let record = LayoutSuggestion(
            title: proposal.title,
            description: proposal.subtitle,
            beforeLayoutId: proposal.beforeSnapshot.id,
            afterLayoutId: proposal.afterSnapshot.id,
            improvementMetrics: proposal.metrics,
            isApplied: false,
            beforeSnapshotData: beforeData,
            afterSnapshotData: afterData
        )
        context.insert(record)
        try? context.save()
        showBanner("Saved proposal")
    }

    func importRoom(from data: Data) throws {
        let decoded = try RoomSerializer.decode(data)
        var imported = decoded
        imported.id = UUID()
        imported.isSpecimen = false
        imported.updatedAt = Date()
        persistSnapshot(imported)
        selectRoom(imported)
        showBanner("Imported \(imported.name)")
    }

    func exportActiveRoomJSON() throws -> URL {
        let data = try RoomSerializer.encode(activeRoom)
        let safeName = activeRoom.name
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty }
            .joined(separator: "-")
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("\(safeName.isEmpty ? "EcoSpaceRoom" : safeName).ecospace.json")
        try data.write(to: url, options: .atomic)
        return url
    }

    func exportActiveRoomUSDZ() throws -> URL {
        try USDZRoomExporter.export(activeRoom)
    }

    func showBanner(_ message: String) {
        bannerMessage = message
    }

    private func persistSnapshot(_ snapshot: RoomSnapshot) {
        if let idx = savedRooms.firstIndex(where: { $0.id == snapshot.id }) {
            savedRooms[idx] = snapshot
        } else {
            savedRooms.insert(snapshot, at: 0)
        }
        UserDefaults.standard.set(snapshot.id.uuidString, forKey: Self.lastRoomIDKey)

        guard let context = modelContext else { return }
        let targetID = snapshot.id
        let descriptor = FetchDescriptor<RoomLayout>(predicate: #Predicate { $0.id == targetID })
        let score = analyzer.analyze(snapshot, vibes: activeVibes).overallScore
        if let existing = (try? context.fetch(descriptor))?.first {
            existing.apply(snapshot: snapshot)
            existing.vibeScore = score
        } else {
            context.insert(RoomLayout(
                id: snapshot.id,
                name: snapshot.name,
                roomDimensions: snapshot.dimensions,
                furnitureItems: snapshot.furnitureItems,
                roomFeatures: snapshot.roomFeatures,
                createdAt: snapshot.createdAt,
                updatedAt: Date(),
                vibeScore: score,
                isSpecimen: snapshot.isSpecimen
            ))
        }
        try? context.save()
    }
}
