//
//  EcoSpaceOptimizerTests.swift
//  EcoSpaceOptimizerTests
//
//  Core ViewModel, Store, and Profile unit tests using Swift Testing.
//

import Foundation
import SwiftUI
import Testing
import UIKit
@testable import EcoSpaceOptimizer

@Suite("ViewModels & Studio Store")
struct EcoSpaceOptimizerTests {
    @MainActor
    @Test func `ARScannerViewModel initializes with safe defaults and lazy permission`() {
        let vm = ARScannerViewModel()
        #expect(vm.isScanning == false)
        #expect(vm.scanProgress == 0.0)
        #expect(vm.canCaptureMesh == false)
        #expect(vm.error == nil)
        #expect(vm.showGridOverlay == true)
        #expect(vm.isInScanningMode == true)
        #expect(vm.isInPlacementMode == false)

        vm.toggleGridOverlay()
        #expect(vm.showGridOverlay == false)
        vm.toggleARMode()
        #expect(vm.isInPlacementMode == true)
        vm.toggleFurnitureDetection()
        #expect(vm.furnitureDetectionEnabled == true)
        vm.resetScan()
        #expect(vm.scanCompleted == false)
        #expect(vm.scanProgress == 0.0)
    }

    @MainActor
    @Test func `ModelViewerViewModel rejects invalid URLs and unsupported formats`() {
        let vm = ModelViewerViewModel()
        #expect(vm.isLoading == false)
        #expect(vm.lightingEnabled == true)

        vm.loadModel(from: URL(string: "https://example.com/room.usdz")!)
        #expect(vm.error != nil)
        vm.resetError()
        #expect(vm.error == nil)

        vm.loadModel(from: URL(fileURLWithPath: "/nonexistent/file.usdz"))
        #expect(vm.error != nil)
    }

    @MainActor
    @Test func `RoomStudioStore supports undo, redo, rotation, lock, and proposal apply`() {
        let store = RoomStudioStore(initialRoom: RoomSpecimenLibrary.sunlitStudioLoft)
        let firstID = store.activeRoom.furnitureItems[0].id
        let originalPos = store.activeRoom.furnitureItems[0].position

        store.selectedItemID = firstID
        store.moveItem(id: firstID, to: SIMD3(1.5, 0, 1.5), recordUndo: true)
        #expect(store.canUndo == true)
        #expect(store.activeRoom.furnitureItems[0].position != originalPos)

        store.undo()
        #expect(store.activeRoom.furnitureItems[0].position == originalPos)
        #expect(store.canRedo == true)

        store.redo()
        #expect(store.activeRoom.furnitureItems[0].position != originalPos)

        store.toggleLockSelected()
        #expect(store.selectedPlacement?.isFixed == true)
        let lockedPos = store.selectedPlacement?.position
        store.moveItem(id: firstID, to: SIMD3(2.2, 0, 2.2), recordUndo: true)
        #expect(store.selectedPlacement?.position == lockedPos)

        let proposals = store.runOptimization()
        #expect(proposals.count == 3)
        store.applyProposal(proposals[0])
        #expect(store.canUndo == true)
    }

    @Test func `UserProfile stores preferences cleanly`() {
        let profile = UserProfile(
            name: "Studio Owner",
            spaceSize: .studio,
            vibePreferences: [.minimalist, .bohoEco],
            goals: [.saveEnergy, .declutter]
        )
        #expect(profile.name == "Studio Owner")
        #expect(profile.spaceSize == .studio)
        #expect(profile.vibePreferences.count == 2)
        #expect(profile.goals.count == 2)
    }

    @Test func `MeasurementUnit formats metric and imperial values`() {
        #expect(MeasurementUnit.metric.formatLength(4.2) == "4.20 m")
        #expect(MeasurementUnit.imperial.formatClearance(0.9).contains("in"))
        #expect(MeasurementUnit.metric.formatArea(20.0) == "20.0 m²")
    }

    @Test func `AppTheme dynamic colors resolve safely off the main thread`() async {
        let resolvedOffMain = await Task.detached(priority: .userInitiated) {
            let lightTraits = UITraitCollection(userInterfaceStyle: .light)
            let darkTraits = UITraitCollection(userInterfaceStyle: .dark)
            let colors: [UIColor] = [
                UIColor(AppTheme.canvas),
                UIColor(AppTheme.floorplanPaper),
                UIColor(AppTheme.sage),
                UIColor(AppTheme.terracotta)
            ]
            for color in colors {
                _ = color.resolvedColor(with: lightTraits)
                _ = color.resolvedColor(with: darkTraits)
            }
            return true
        }.value
        #expect(resolvedOffMain)
    }
}
