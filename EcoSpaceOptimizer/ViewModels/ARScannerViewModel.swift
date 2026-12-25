//
//  ARScannerViewModel.swift
//  EcoSpaceOptimizer
//
//  @Observable @MainActor AR scanner state with lazy camera permission prompts,
//  clean Simulator/non-LiDAR fallback detection, and real RoomSnapshot capture.
//

import ARKit
import AVFoundation
import Foundation
import Observation
import RealityKit
import SwiftUI

@Observable
@MainActor
final class ARScannerViewModel: NSObject {
    var isScanning = false
    var scanProgress: Double = 0.0
    var canCaptureMesh = false
    var error: AROnboardingError?
    var scanCompleted = false
    var scanMessage = ""
    var permissionState: PermissionState = .notDetermined

    var detectedObjects: [FurnitureDetectionService.DetectedObject] {
        furnitureDetectionService.detectedObjects
    }
    var isDetectingFurniture: Bool {
        furnitureDetectionService.isProcessing
    }
    var furnitureDetectionEnabled = false
    var showMeshVisualization = true
    var showGridOverlay = true
    var arMode: ARMode = .scanning
    var capturedSnapshot: RoomSnapshot?

    private weak var arView: ARView?
    let furnitureDetectionService = FurnitureDetectionService()
    private var lastGridUpdateTime: Date = .distantPast
    private var lastMeshCount = 0
    private var lastPlaneBounds = RoomDimensions(width: 4.4, length: 3.8, height: 2.6)

    enum PermissionState: Sendable {
        case notDetermined
        case authorized
        case denied
        case unsupported
    }

    enum ARMode: Sendable {
        case scanning
        case placement
    }

    enum AROnboardingError: LocalizedError {
        case cameraPermissionDenied
        case cameraNotAvailable
        case arNotSupported
        case sessionFailed(Error)

        var errorDescription: String? {
            switch self {
            case .cameraPermissionDenied:
                return "Camera access is required for live room scanning."
            case .cameraNotAvailable:
                return "Camera is not available on this device."
            case .arNotSupported:
                return "Live AR world tracking is unavailable on this device or simulator."
            case .sessionFailed(let error):
                return "AR session failed: \(error.localizedDescription)"
            }
        }

        var recoverySuggestion: String? {
            switch self {
            case .cameraPermissionDenied:
                return "Open Settings › EcoSpace Optimizer › Camera to enable access, or use built-in room specimens."
            case .cameraNotAvailable:
                return "Use built-in 3D room specimens or import a room JSON file."
            case .arNotSupported:
                return "Use a physical iPhone or iPad with ARKit/LiDAR support, or continue in the Studio with built-in specimens."
            case .sessionFailed:
                return "Restart the scan or switch to the Studio tab."
            }
        }
    }

    var isARSupportedOnDevice: Bool {
        #if targetEnvironment(simulator)
        return false
        #else
        return ARWorldTrackingConfiguration.isSupported
        #endif
    }

    var supportsLiDAR: Bool {
        #if targetEnvironment(simulator)
        return false
        #else
        return ARWorldTrackingConfiguration.supportsSceneReconstruction(.mesh)
        #endif
    }

    var isInScanningMode: Bool { arMode == .scanning }
    var isInPlacementMode: Bool { arMode == .placement }

    override init() {
        super.init()
        refreshPermissionStatus()
    }

    /// Reads current authorization status WITHOUT prompting the user.
    func refreshPermissionStatus() {
        guard isARSupportedOnDevice else {
            permissionState = .unsupported
            return
        }
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            permissionState = .authorized
        case .notDetermined:
            permissionState = .notDetermined
        case .denied, .restricted:
            permissionState = .denied
        @unknown default:
            permissionState = .unsupported
        }
    }

    /// Called ONLY when the user explicitly taps "Enable Camera & Start Scan".
    func requestCameraPermission() {
        guard isARSupportedOnDevice else {
            permissionState = .unsupported
            error = .arNotSupported
            return
        }

        let status = AVCaptureDevice.authorizationStatus(for: .video)
        switch status {
        case .authorized:
            permissionState = .authorized
            error = nil
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                Task { @MainActor in
                    guard let self else { return }
                    if granted {
                        self.permissionState = .authorized
                        self.error = nil
                    } else {
                        self.permissionState = .denied
                        self.error = .cameraPermissionDenied
                    }
                }
            }
        case .denied, .restricted:
            permissionState = .denied
            error = .cameraPermissionDenied
        @unknown default:
            permissionState = .unsupported
            error = .cameraNotAvailable
        }
    }

    func setupARView(_ arView: ARView) {
        self.arView = arView
        guard isARSupportedOnDevice else { return }

        let config = ARWorldTrackingConfiguration()
        if ARWorldTrackingConfiguration.supportsSceneReconstruction(.mesh) {
            config.sceneReconstruction = .mesh
        }
        config.planeDetection = [.horizontal, .vertical]
        arView.session.delegate = self
        arView.session.run(config)
    }

    func startScanning() {
        guard let arView else {
            scanMessage = "Live AR view is unavailable."
            return
        }
        isScanning = true
        scanProgress = 0.0
        canCaptureMesh = false
        scanCompleted = false
        scanMessage = "Move slowly around the room to map walls and floor..."

        let config = ARWorldTrackingConfiguration()
        if ARWorldTrackingConfiguration.supportsSceneReconstruction(.mesh) {
            config.sceneReconstruction = .mesh
        }
        config.planeDetection = [.horizontal, .vertical]
        arView.session.run(config, options: [.resetTracking, .removeExistingAnchors])
    }

    func stopScanning() {
        isScanning = false
        scanProgress = 0.0
        canCaptureMesh = false
        scanCompleted = false
        scanMessage = ""
        arView?.session.pause()
    }

    func captureRoomSnapshot() -> RoomSnapshot {
        let dims = RoomDimensions(
            width: max(2.5, min(15.0, lastPlaneBounds.width)),
            length: max(2.5, min(15.0, lastPlaneBounds.length)),
            height: 2.6
        )
        let features = [
            RoomFeature(type: .window, position: SIMD3(dims.width * 0.5, 1.0, 0.0), dimensions: SIMD3(1.6, 1.4, 0.12)),
            RoomFeature(type: .door, position: SIMD3(0.75, 0.0, dims.length), dimensions: SIMD3(0.9, 2.1, 0.12))
        ]
        var placements: [FurniturePlacement] = []
        let catalog = FurnitureCatalog.defaultCatalog
        for (idx, detected) in detectedObjects.prefix(6).enumerated() {
            guard let cat = detected.category?.furnitureCategory else { continue }
            guard let item = catalog.first(where: { $0.category == cat }) else { continue }
            let x = 0.8 + Double(idx % 3) * 1.15
            let z = 1.0 + Double(idx / 3) * 1.3
            placements.append(FurniturePlacement(furnitureItem: item, position: SIMD3(min(dims.width - 0.6, x), 0, min(dims.length - 0.6, z))))
        }
        let snapshot = RoomSnapshot(
            name: "Scanned Room",
            dimensions: dims,
            furnitureItems: placements,
            roomFeatures: features,
            isSpecimen: false
        )
        capturedSnapshot = snapshot
        return snapshot
    }

    func resetScan() {
        scanCompleted = false
        scanMessage = ""
        scanProgress = 0.0
        canCaptureMesh = false
        furnitureDetectionService.clearDetections()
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

    func toggleGridOverlay() {
        showGridOverlay.toggle()
    }

    func toggleARMode() {
        arMode = arMode == .scanning ? .placement : .scanning
        if arMode == .placement {
            stopScanning()
        }
    }

    var meshStatistics: (segments: Int, vertices: Int, faces: Int) {
        (lastMeshCount, 0, 0)
    }

    var planeStatistics: (total: Int, horizontal: Int, vertical: Int) {
        guard let arView else { return (0, 0, 0) }
        let planes = arView.session.currentFrame?.anchors.compactMap { $0 as? ARPlaneAnchor } ?? []
        let h = planes.filter { $0.alignment == .horizontal }.count
        let v = planes.filter { $0.alignment == .vertical }.count
        return (planes.count, h, v)
    }
}

extension ARScannerViewModel: ARSessionDelegate {
    nonisolated func session(_ session: ARSession, didUpdate frame: ARFrame) {
        let meshCount = frame.anchors.compactMap { $0 as? ARMeshAnchor }.count
        let planes = frame.anchors.compactMap { $0 as? ARPlaneAnchor }.filter { $0.alignment == .horizontal }
        let maxW = planes.map { Double($0.planeExtent.width) }.max() ?? 0
        let maxL = planes.map { Double($0.planeExtent.height) }.max() ?? 0
        let trackingState = frame.camera.trackingState

        Task { @MainActor in
            guard self.isScanning || self.furnitureDetectionEnabled else { return }
            self.lastMeshCount = meshCount
            if maxW >= 2.0 && maxL >= 2.0 {
                self.lastPlaneBounds = RoomDimensions(width: maxW, length: maxL, height: 2.6)
            }

            let now = Date()
            if self.showGridOverlay && now.timeIntervalSince(self.lastGridUpdateTime) >= 0.5 {
                self.lastGridUpdateTime = now
            }

            if self.isScanning {
                switch trackingState {
                case .normal:
                    self.scanProgress = min(self.scanProgress + 0.008, 0.98)
                    if meshCount > 0 || !planes.isEmpty {
                        self.canCaptureMesh = true
                    }
                    if self.scanProgress >= 0.95 && (meshCount >= 6 || !planes.isEmpty) {
                        self.scanProgress = 1.0
                        self.scanCompleted = true
                        self.isScanning = false
                        self.scanMessage = "Room captured. Tap Save to Studio."
                    } else {
                        self.scanMessage = "Scanning geometry (\(meshCount) mesh segments, \(planes.count) floor planes)..."
                    }
                case .limited:
                    self.scanMessage = "Move more slowly with steady lighting."
                case .notAvailable:
                    self.scanMessage = "Tracking unavailable."
                @unknown default:
                    break
                }
            }
        }
    }

    nonisolated func session(_ session: ARSession, didFailWithError error: Error) {
        Task { @MainActor in
            self.error = .sessionFailed(error)
            self.isScanning = false
        }
    }
}
