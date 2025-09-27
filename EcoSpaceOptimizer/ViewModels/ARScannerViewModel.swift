//
//  ARScannerViewModel.swift
//  EcoSpaceOptimizer
//
//  Created by opencode on 2025-01-27.
//

import SwiftUI
import RealityKit
import ARKit
import Combine

class ARScannerViewModel: NSObject, ObservableObject {
    @Published var isScanning = false
    @Published var scanProgress: Double = 0.0
    @Published var canCaptureMesh = false
    @Published var error: AROnboardingError?

    // Furniture detection
    @Published var detectedObjects: [FurnitureDetectionService.DetectedObject] = []
    @Published var isDetectingFurniture = false
    @Published var furnitureDetectionEnabled = false

    private var arView: ARView?
    private var cancellables = Set<AnyCancellable>()
    private let furnitureDetectionService = FurnitureDetectionService()

    override init() {
        super.init()
        setupFurnitureDetectionBindings()
    }

    private func setupFurnitureDetectionBindings() {
        furnitureDetectionService.$detectedObjects
            .receive(on: DispatchQueue.main)
            .assign(to: &$detectedObjects)

        furnitureDetectionService.$isProcessing
            .receive(on: DispatchQueue.main)
            .assign(to: &$isDetectingFurniture)

        furnitureDetectionService.$error
            .receive(on: DispatchQueue.main)
            .sink { [weak self] error in
                if let error = error {
                    self?.error = .detectionFailed(error)
                }
            }
            .store(in: &cancellables)
    }

    enum AROnboardingError: LocalizedError {
        case cameraPermissionDenied
        case cameraNotAvailable
        case arNotSupported
        case sessionFailed(Error)
        case detectionFailed(FurnitureDetectionService.DetectionError)

        var errorDescription: String? {
            switch self {
            case .cameraPermissionDenied:
                return "Camera access is required for room scanning. Please enable camera permissions in Settings."
            case .cameraNotAvailable:
                return "Camera is not available on this device."
            case .arNotSupported:
                return "AR is not supported on this device."
            case .sessionFailed(let error):
                return "AR session failed: \(error.localizedDescription)"
            case .detectionFailed(let error):
                return "Furniture detection failed: \(error.localizedDescription)"
            }
        }

        var recoverySuggestion: String? {
            switch self {
            case .cameraPermissionDenied:
                return "Go to Settings > Privacy & Security > Camera and enable access for EcoSpace Optimizer."
            case .cameraNotAvailable:
                return "Try using a device with a camera."
            case .arNotSupported:
                return "AR requires a device with LiDAR scanner (iPhone 12 Pro or later)."
            case .sessionFailed:
                return "Try restarting the app or check device storage space."
            case .detectionFailed:
                return "Try adjusting camera angle or lighting conditions."
            }
        }
    }

    func requestCameraPermission() {
        let status = AVCaptureDevice.authorizationStatus(for: .video)
        switch status {
        case .authorized:
            checkARSupport()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                DispatchQueue.main.async {
                    if granted {
                        self?.checkARSupport()
                    } else {
                        self?.error = .cameraPermissionDenied
                    }
                }
            }
        case .denied, .restricted:
            error = .cameraPermissionDenied
        @unknown default:
            error = .cameraNotAvailable
        }
    }

    private func checkARSupport() {
        guard ARWorldTrackingConfiguration.isSupported else {
            error = .arNotSupported
            return
        }

        // Check for scene reconstruction support (LiDAR)
        let config = ARWorldTrackingConfiguration()
        if ARWorldTrackingConfiguration.supportsSceneReconstruction(.mesh) {
            config.sceneReconstruction = .mesh
        }

        // AR is supported, ready to start
    }

    func setupARView(_ arView: ARView) {
        self.arView = arView

        // Configure AR session
        let configuration = ARWorldTrackingConfiguration()

        // Enable scene reconstruction if supported
        if ARWorldTrackingConfiguration.supportsSceneReconstruction(.mesh) {
            configuration.sceneReconstruction = .mesh
        }

        // Enable plane detection for better tracking
        configuration.planeDetection = [.horizontal, .vertical]

        // Configure session
        arView.session.run(configuration)

        // Set up session delegate
        arView.session.delegate = self

        // Add coaching overlay for better UX
        let coachingOverlay = ARCoachingOverlayView()
        coachingOverlay.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        coachingOverlay.session = arView.session
        coachingOverlay.goal = .horizontalPlane
        arView.addSubview(coachingOverlay)
    }

    func startScanning() {
        guard let arView = arView else { return }

        isScanning = true
        scanProgress = 0.0
        canCaptureMesh = false

        // Reset any existing anchors
        arView.scene.anchors.removeAll()

        // Start fresh AR session
        let configuration = ARWorldTrackingConfiguration()
        if ARWorldTrackingConfiguration.supportsSceneReconstruction(.mesh) {
            configuration.sceneReconstruction = .mesh
        }
        configuration.planeDetection = [.horizontal, .vertical]

        arView.session.run(configuration, options: [.resetTracking, .removeExistingAnchors])
    }

    func stopScanning() {
        guard let arView = arView else { return }

        isScanning = false
        scanProgress = 0.0
        canCaptureMesh = false

        // Pause the session but keep the current state
        arView.session.pause()
    }

    func captureMesh() {
        guard let arView = arView else { return }

        // Create a snapshot of the current scene
        // Note: In a production app, you'd want more sophisticated mesh processing
        // For now, we'll just take a screenshot as a placeholder
        let renderer = UIGraphicsImageRenderer(size: arView.bounds.size)
        let image = renderer.image { ctx in
            arView.drawHierarchy(in: arView.bounds, afterScreenUpdates: true)
        }

        // Save the image to documents directory
        let filename = "RoomScan_\(Date().timeIntervalSince1970).png"
        if let data = image.pngData() {
            let documentsURL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            let fileURL = documentsURL.appendingPathComponent(filename)
            try? data.write(to: fileURL)
            print("Scene captured to: \(fileURL)")
        }
    }

    func resetError() {
        error = nil
    }

    func toggleFurnitureDetection() {
        furnitureDetectionEnabled.toggle()
        if !furnitureDetectionEnabled {
            furnitureDetectionService.clearDetections()
        }
    }

    func detectFurnitureInCurrentFrame() async {
        guard furnitureDetectionEnabled,
              let arView = arView,
              let currentFrame = arView.session.currentFrame else {
            return
        }

        await furnitureDetectionService.detectFurnitureInARFrame(
            currentFrame.capturedImage,
            confidenceThreshold: 0.5
        )
    }
}

extension ARScannerViewModel: ARSessionDelegate {
    func session(_ session: ARSession, didUpdate frame: ARFrame) {
        guard isScanning else { return }

        // Update scan progress based on tracking state and mesh quality
        let trackingState = frame.camera.trackingState

        switch trackingState {
        case .normal:
            // Good tracking - increase progress
            scanProgress = min(scanProgress + 0.01, 0.9) // Max 90% until mesh capture
            canCaptureMesh = scanProgress > 0.5 // Allow capture after 50% progress

            // Trigger furniture detection periodically when enabled
            if furnitureDetectionEnabled && !isDetectingFurniture {
                Task {
                    await detectFurnitureInCurrentFrame()
                }
            }
        case .limited(let reason):
            // Limited tracking - slow progress
            switch reason {
            case .initializing:
                scanProgress = max(scanProgress - 0.005, 0.0)
            case .relocalizing:
                // Keep current progress
                break
            default:
                scanProgress = max(scanProgress - 0.01, 0.0)
            }
        case .notAvailable:
            scanProgress = max(scanProgress - 0.02, 0.0)
        @unknown default:
            break
        }
    }

    func session(_ session: ARSession, didFailWithError error: Error) {
        self.error = .sessionFailed(error)
        isScanning = false
    }

    func sessionWasInterrupted(_ session: ARSession) {
        // Handle session interruption (e.g., phone call)
        isScanning = false
    }

    func sessionInterruptionEnded(_ session: ARSession) {
        // Session resumed - could restart scanning if user wants
    }
}