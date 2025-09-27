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

}
