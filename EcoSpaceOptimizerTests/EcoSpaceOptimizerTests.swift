//
//  EcoSpaceOptimizerTests.swift
//  EcoSpaceOptimizerTests
//
//  Created by Vernon Stinebaker on 9/27/25.
//

import Testing
import Foundation
@testable import EcoSpaceOptimizer

struct EcoSpaceOptimizerTests {

    @Test func testARScannerViewModelInitialization() async throws {
        let viewModel = await ARScannerViewModel()

        await #expect(viewModel.isScanning == false)
        await #expect(viewModel.scanProgress == 0.0)
        await #expect(viewModel.canCaptureMesh == false)
        await #expect(viewModel.error == nil)
    }

    @Test func testARScannerViewModelStartStopScanning() async throws {
        let viewModel = await ARScannerViewModel()

        // Initially not scanning
        await #expect(viewModel.isScanning == false)

        // Note: We can't fully test startScanning/stopScanning without ARView setup
        // But we can verify the initial state and that the methods don't crash
        await viewModel.startScanning()
        await viewModel.stopScanning()

        // Should still be false since no ARView was set up
        await #expect(viewModel.isScanning == false)
    }

    @Test func testModelViewerViewModelInitialization() async throws {
        let viewModel = await ModelViewerViewModel()

        await #expect(viewModel.isLoading == false)
        await #expect(viewModel.error == nil)
        await #expect(viewModel.lightingEnabled == true)
        await #expect(viewModel.modelInfo == nil)
    }

    @Test func testModelViewerViewModelErrorHandling() async throws {
        let viewModel = await ModelViewerViewModel()

        // Test invalid URL error
        await viewModel.loadModel(from: URL(string: "not-a-file-url")!)
        await #expect(viewModel.error != nil)
        await #expect(viewModel.error is ModelViewerViewModel.ModelViewerError)

        // Reset error
        await viewModel.resetError()
        await #expect(viewModel.error == nil)
    }

    @Test func testUserProfileModel() async throws {
        // Test UserProfile initialization
        let profile = UserProfile(
            name: "Test User",
            spaceSize: .studio,
            vibePreferences: [.minimalist],
            goals: [.saveEnergy, .declutter]
        )

        #expect(profile.name == "Test User")
        #expect(profile.spaceSize == .studio)
        #expect(profile.vibePreferences == [.minimalist])
        #expect(profile.goals.count == 2)
    }

    // MARK: - Grid Overlay Tests

    @Test func testGridOverlayDefaultState() async throws {
        let viewModel = await ARScannerViewModel()

        // Grid overlay should be enabled by default
        await #expect(viewModel.showGridOverlay == true)
    }

    @Test func testToggleGridOverlay() async throws {
        let viewModel = await ARScannerViewModel()

        // Initially enabled
        await #expect(viewModel.showGridOverlay == true)

        // Toggle off
        await viewModel.toggleGridOverlay()
        await #expect(viewModel.showGridOverlay == false)

        // Toggle back on
        await viewModel.toggleGridOverlay()
        await #expect(viewModel.showGridOverlay == true)
    }

    @Test func testPlaneStatisticsWithoutARView() async throws {
        let viewModel = await ARScannerViewModel()

        // Without ARView setup, plane statistics should return zeros
        let stats = await viewModel.planeStatistics
        #expect(stats.total == 0)
        #expect(stats.horizontal == 0)
        #expect(stats.vertical == 0)
    }

    @Test func testMeshStatisticsWithoutARView() async throws {
        let viewModel = await ARScannerViewModel()

        // Without ARView setup, mesh statistics should return zeros
        let stats = await viewModel.meshStatistics
        #expect(stats.segments == 0)
        #expect(stats.vertices == 0)
        #expect(stats.faces == 0)
    }

    @Test func testMeshVisualizationModes() async throws {
        let viewModel = await ARScannerViewModel()

        // Test mesh visualization toggle
        await #expect(viewModel.showMeshVisualization == true)
        await #expect(viewModel.meshVisualizationMode == .wireframe)

        // Toggle mesh visualization off
        await MainActor.run {
            viewModel.showMeshVisualization = false
            viewModel.meshVisualizationMode = .hidden
        }
        await #expect(viewModel.showMeshVisualization == false)
        await #expect(viewModel.meshVisualizationMode == .hidden)
    }

    @Test func testARModeToggle() async throws {
        let viewModel = await ARScannerViewModel()

        // Initially in scanning mode
        await #expect(viewModel.isInScanningMode == true)
        await #expect(viewModel.isInPlacementMode == false)

        // Toggle to placement mode
        await viewModel.toggleARMode()
        await #expect(viewModel.isInScanningMode == false)
        await #expect(viewModel.isInPlacementMode == true)

        // Toggle back to scanning mode
        await viewModel.toggleARMode()
        await #expect(viewModel.isInScanningMode == true)
        await #expect(viewModel.isInPlacementMode == false)
    }

    @Test func testCameraZoomProperties() async throws {
        let viewModel = await ARScannerViewModel()

        // Default zoom should be 1.0
        await #expect(viewModel.cameraZoom == 1.0)

        // Test zoom in
        await viewModel.zoomIn()
        await #expect(viewModel.cameraZoom > 1.0)

        // Reset to 1.0
        await viewModel.setZoom(1.0)
        await #expect(viewModel.cameraZoom == 1.0)

        // Test zoom out
        await viewModel.zoomOut()
        await #expect(viewModel.cameraZoom < 1.0)
    }

    @Test func testCameraZoomBounds() async throws {
        let viewModel = await ARScannerViewModel()

        // Test upper bound (max zoom is 3.0)
        await viewModel.setZoom(10.0)
        await #expect(viewModel.cameraZoom == 3.0)

        // Test lower bound (min zoom is 0.5)
        await viewModel.setZoom(0.1)
        await #expect(viewModel.cameraZoom == 0.5)
    }

    @Test func testFurnitureDetectionToggle() async throws {
        let viewModel = await ARScannerViewModel()

        // Initially disabled
        await #expect(viewModel.furnitureDetectionEnabled == false)

        // Toggle on
        await viewModel.toggleFurnitureDetection()
        await #expect(viewModel.furnitureDetectionEnabled == true)

        // Toggle off
        await viewModel.toggleFurnitureDetection()
        await #expect(viewModel.furnitureDetectionEnabled == false)
    }

    @Test func testResetScan() async throws {
        let viewModel = await ARScannerViewModel()

        // Set some state
        await MainActor.run {
            viewModel.scanCompleted = true
            viewModel.scanMessage = "Test message"
            viewModel.scanProgress = 0.75
            viewModel.canCaptureMesh = true
        }

        // Reset
        await viewModel.resetScan()

        // Verify state is reset
        await #expect(viewModel.scanCompleted == false)
        await #expect(viewModel.scanMessage == "")
        await #expect(viewModel.scanProgress == 0.0)
        await #expect(viewModel.canCaptureMesh == false)
    }

}
