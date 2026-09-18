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
import AVFoundation

class ARScannerViewModel: NSObject, ObservableObject {
    @Published var isScanning = false
    @Published var scanProgress: Double = 0.0
    @Published var canCaptureMesh = false
    @Published var error: AROnboardingError?
    @Published var scanCompleted = false
    @Published var scanMessage = ""

    // Furniture detection
    @Published var detectedObjects: [FurnitureDetectionService.DetectedObject] = []
    @Published var isDetectingFurniture = false
    @Published var furnitureDetectionEnabled = false

    @Published var showMeshVisualization = true
    @Published var meshVisualizationMode: MeshVisualizationMode = .wireframe
    
    @Published var arMode: ARMode = .scanning
    @Published var showGridOverlay = true
    
    // Grid overlay throttling
    private var lastGridUpdateTime: Date = .distantPast
    private let gridUpdateInterval: TimeInterval = 0.5 // Update grid at most every 500ms
    private var trackedPlaneAnchors: [UUID: (transform: simd_float4x4, extent: simd_float2)] = [:]
    
    // Mesh visualization throttling
    private var lastMeshUpdateTime: Date = .distantPast
    private let meshUpdateInterval: TimeInterval = 0.3 // Update mesh at most every 300ms
    
    var isInScanningMode: Bool {
        arMode == .scanning
    }
    
    var isInPlacementMode: Bool {
        arMode == .placement
    }
    
    enum MeshVisualizationMode {
        case wireframe
        case solid
        case hidden
    }
    
    enum ARMode {
        case scanning
        case placement
    }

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

        // Configure AR session based on mode
        let configuration = ARWorldTrackingConfiguration()

        // Enable scene reconstruction if supported (for both modes)
        if ARWorldTrackingConfiguration.supportsSceneReconstruction(.mesh) {
            configuration.sceneReconstruction = .mesh
            print("Scene reconstruction enabled")
        } else {
            print("Scene reconstruction not supported")
        }

        // Enable plane detection for better tracking and placement
        configuration.planeDetection = [.horizontal, .vertical]

        // Configure session
        arView.session.run(configuration)

        // Set up session delegate
        arView.session.delegate = self
        print("AR session delegate set up")

        // Add coaching overlay for better UX (scanning mode)
        if arMode == .scanning {
            let coachingOverlay = ARCoachingOverlayView()
            coachingOverlay.autoresizingMask = [.flexibleWidth, .flexibleHeight]
            coachingOverlay.session = arView.session
            coachingOverlay.goal = .horizontalPlane
            arView.addSubview(coachingOverlay)
        }

        // Set up gesture recognizers for placement mode
        if arMode == .placement {
            // Gestures are handled by SwiftUI in the view
        }
    }

    func startScanning() {
        guard let arView = arView else { return }

        print("Starting room scan")
        isScanning = true
        scanProgress = 0.0
        canCaptureMesh = false
        scanCompleted = false
        showMeshVisualization = true // Enable mesh visualization during scanning
        scanMessage = "Initializing scan..." // Initial message

        // Reset any existing anchors
        arView.scene.anchors.removeAll()

        // Start fresh AR session
        let configuration = ARWorldTrackingConfiguration()
        if ARWorldTrackingConfiguration.supportsSceneReconstruction(.mesh) {
            configuration.sceneReconstruction = .mesh
        }
        configuration.planeDetection = [.horizontal, .vertical]

        arView.session.run(configuration, options: [.resetTracking, .removeExistingAnchors])
        print("AR session started for scanning")
    }

    func stopScanning() {
        guard let arView = arView else { return }

        isScanning = false
        scanProgress = 0.0
        canCaptureMesh = false
        scanCompleted = false
        scanMessage = ""

        // Pause the session but keep the current state
        arView.session.pause()
    }

    func captureMesh() {
        guard let arView = arView else { return }

        print("Mesh capture temporarily disabled to prevent crashes")
        
        // For now, just take a screenshot as fallback
        let renderer = UIGraphicsImageRenderer(size: arView.bounds.size)
        let image = renderer.image { ctx in
            arView.drawHierarchy(in: arView.bounds, afterScreenUpdates: true)
        }

        // Save the image to documents directory
        let filename = "RoomScan_Screenshot_\(Date().timeIntervalSince1970).png"
        if let data = image.pngData() {
            let documentsURL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            let fileURL = documentsURL.appendingPathComponent(filename)
            try? data.write(to: fileURL)
            print("Screenshot captured to: \(fileURL)")
        }
    }

    func resetError() {
        error = nil
    }

    func resetScan() {
        scanCompleted = false
        scanMessage = ""
        scanProgress = 0.0
        canCaptureMesh = false
        detectedObjects = []
        furnitureDetectionService.clearDetections()
    }

    func toggleFurnitureDetection() {
        furnitureDetectionEnabled.toggle()
        if !furnitureDetectionEnabled {
            furnitureDetectionService.clearDetections()
        }
    }

    func toggleGridOverlay() {
        showGridOverlay.toggle()
        if showGridOverlay {
            // Force immediate update when toggled on
            lastGridUpdateTime = .distantPast
            // Get current plane anchors and update
            if let frame = arView?.session.currentFrame {
                let planeAnchors = frame.anchors.compactMap { $0 as? ARPlaneAnchor }
                updateGridOverlayFromPlanes(planeAnchors)
            }
        } else {
            // Remove all grids when toggled off
            removeAllGridAnchors()
        }
    }

    private func removeAllGridAnchors() {
        guard let arView = arView else { return }
        let existingGridAnchors = arView.scene.anchors.compactMap { $0 as? AnchorEntity }.filter { $0.name.hasPrefix("grid_") }
        for anchor in existingGridAnchors {
            arView.scene.removeAnchor(anchor)
        }
        trackedPlaneAnchors.removeAll()
    }

    // Line-based grid for see-through visualization
    private func createOptimizedGridEntity(for planeAnchor: ARPlaneAnchor) -> Entity {
        let extent = planeAnchor.planeExtent
        let width = extent.width
        let height = extent.height
        
        // Determine color based on plane alignment
        let gridColor: UIColor
        switch planeAnchor.alignment {
        case .horizontal:
            gridColor = UIColor(red: 0.0, green: 0.8, blue: 1.0, alpha: 0.9) // Cyan for floors
        case .vertical:
            gridColor = UIColor(red: 0.4, green: 1.0, blue: 0.4, alpha: 0.9) // Green for walls
        @unknown default:
            gridColor = UIColor(red: 1.0, green: 1.0, blue: 0.0, alpha: 0.9) // Yellow for unknown
        }
        
        // Create a parent entity to hold all the grid lines
        let gridEntity = Entity()
        gridEntity.position = SIMD3<Float>(planeAnchor.center.x, 0.001, planeAnchor.center.z)
        
        // Line thickness - thin enough to see through
        let lineThickness: Float = 0.003 // 3mm thick lines
        
        // Grid spacing - smaller squares for better detail
        let gridSpacing: Float = 0.15 // 15cm grid squares (reduced from 25cm)
        
        // Create material for lines
        var material = UnlitMaterial()
        material.color = .init(tint: gridColor)
        
        // Calculate number of lines needed
        let halfWidth = width / 2
        let halfHeight = height / 2
        
        // Limit line count for performance (max ~25 lines per direction)
        let maxLines = 12
        let actualSpacingX = max(gridSpacing, width / Float(maxLines * 2))
        let actualSpacingZ = max(gridSpacing, height / Float(maxLines * 2))
        
        // Create lines parallel to Z axis (running along width)
        var z: Float = -halfHeight
        while z <= halfHeight {
            let lineMesh = MeshResource.generateBox(size: SIMD3<Float>(width, lineThickness, lineThickness))
            let lineEntity = ModelEntity(mesh: lineMesh, materials: [material])
            lineEntity.position = SIMD3<Float>(0, 0, z)
            gridEntity.addChild(lineEntity)
            z += actualSpacingZ
        }
        
        // Create lines parallel to X axis (running along height/depth)
        var x: Float = -halfWidth
        while x <= halfWidth {
            let lineMesh = MeshResource.generateBox(size: SIMD3<Float>(lineThickness, lineThickness, height))
            let lineEntity = ModelEntity(mesh: lineMesh, materials: [material])
            lineEntity.position = SIMD3<Float>(x, 0, 0)
            gridEntity.addChild(lineEntity)
            x += actualSpacingX
        }
        
        // Add border lines (slightly thicker)
        let borderThickness: Float = 0.005 // 5mm border
        
        // Top border
        let topBorder = ModelEntity(
            mesh: MeshResource.generateBox(size: SIMD3<Float>(width, borderThickness, borderThickness)),
            materials: [material]
        )
        topBorder.position = SIMD3<Float>(0, 0, -halfHeight)
        gridEntity.addChild(topBorder)
        
        // Bottom border
        let bottomBorder = ModelEntity(
            mesh: MeshResource.generateBox(size: SIMD3<Float>(width, borderThickness, borderThickness)),
            materials: [material]
        )
        bottomBorder.position = SIMD3<Float>(0, 0, halfHeight)
        gridEntity.addChild(bottomBorder)
        
        // Left border
        let leftBorder = ModelEntity(
            mesh: MeshResource.generateBox(size: SIMD3<Float>(borderThickness, borderThickness, height)),
            materials: [material]
        )
        leftBorder.position = SIMD3<Float>(-halfWidth, 0, 0)
        gridEntity.addChild(leftBorder)
        
        // Right border
        let rightBorder = ModelEntity(
            mesh: MeshResource.generateBox(size: SIMD3<Float>(borderThickness, borderThickness, height)),
            materials: [material]
        )
        rightBorder.position = SIMD3<Float>(halfWidth, 0, 0)
        gridEntity.addChild(rightBorder)
        
        return gridEntity
    }

    func toggleARMode() {
        arMode = arMode == .scanning ? .placement : .scanning
        // Reset scanning state when switching modes
        if arMode == .placement {
            stopScanning()
            showMeshVisualization = true
            meshVisualizationMode = .wireframe
        }
    }
    
    private func updateMeshVisualization() {
        guard let arView = arView else { return }
        
        // Throttle mesh updates for performance
        let now = Date()
        guard now.timeIntervalSince(lastMeshUpdateTime) >= meshUpdateInterval else { return }
        lastMeshUpdateTime = now

        // Remove existing mesh anchors
        let existingMeshAnchors = arView.scene.anchors.compactMap { $0 as? AnchorEntity }.filter { $0.name.hasPrefix("mesh_") }
        for anchor in existingMeshAnchors {
            arView.scene.removeAnchor(anchor)
        }

        // Only add mesh visualization if enabled and not hidden
        if showMeshVisualization && meshVisualizationMode != .hidden {
            let meshAnchors = arView.session.currentFrame?.anchors.compactMap { $0 as? ARMeshAnchor } ?? []

            // Limit to first 3 mesh anchors for performance and stability
            for meshAnchor in meshAnchors.prefix(3) {
                do {
                    let meshEntity = try createSafeMeshEntity(for: meshAnchor)
                    let anchor = AnchorEntity(world: meshAnchor.transform)
                    anchor.name = "mesh_\(meshAnchor.identifier)"
                    anchor.addChild(meshEntity)
                    arView.scene.addAnchor(anchor)
                } catch {
                    // Silently handle mesh creation errors - continue with other anchors
                }
            }
        }

        // Note: Zoom is now handled at the view level with scaleEffect, so we don't scale individual anchors
    }
    
    private func createSafeMeshEntity(for meshAnchor: ARMeshAnchor) throws -> ModelEntity {
        // Create a very subtle indicator for mesh anchor position
        // Using a small, transparent marker instead of large opaque boxes
        
        let meshGeometry = meshAnchor.geometry
        let vertexCount = meshGeometry.vertices.count
        
        // Only create a tiny marker sphere - very subtle
        let markerMesh = MeshResource.generateSphere(radius: 0.01) // 1cm sphere
        
        // Very transparent color based on mesh size
        let hasSubstantialMesh = vertexCount > 100
        let meshColor = UIColor(
            red: 0.0,
            green: hasSubstantialMesh ? 1.0 : 0.5,
            blue: 1.0,
            alpha: 0.15 // Very transparent
        )

        // Create unlit material so it's visible but not distracting
        var material = UnlitMaterial()
        material.color = .init(tint: meshColor)

        let modelEntity = ModelEntity(mesh: markerMesh, materials: [material])
        modelEntity.name = "mesh_marker_\(vertexCount)v"

        return modelEntity
    }
    

    
    private func createMeshMaterial() -> RealityKit.Material {
        switch meshVisualizationMode {
        case .wireframe:
            // Create a wireframe material (bright green, less rough for better visibility)
            return SimpleMaterial(color: UIColor.green.withAlphaComponent(0.8), roughness: 0.3, isMetallic: false)
        case .solid:
            // Create a solid material (bright blue, semi-transparent)
            return SimpleMaterial(color: UIColor.blue.withAlphaComponent(0.6), roughness: 0.2, isMetallic: false)
        case .hidden:
            // This shouldn't be called for hidden mode
            return SimpleMaterial(color: .clear, roughness: 1.0, isMetallic: false)
        }
    }

    func handlePlacementTap() {
        guard arMode == .placement, let arView = arView else { return }
        
        // For SwiftUI gesture, we need to get the screen center as the tap location
        // Since SwiftUI TapGesture doesn't provide location, we'll use screen center
        let screenCenter = CGPoint(x: arView.bounds.midX, y: arView.bounds.midY)
        
        // Perform raycast to find placement surface
        if let raycastQuery = arView.makeRaycastQuery(from: screenCenter, allowing: .estimatedPlane, alignment: .horizontal),
            let result = arView.session.raycast(raycastQuery).first {
            // Found a surface - place furniture here
            placeFurniture(at: result.worldTransform)
        }
    }

    private func placeFurniture(at transform: simd_float4x4) {
        guard let arView = arView else { return }
        
        // Create a simple cube as placeholder furniture
        let mesh = MeshResource.generateBox(size: 0.5)
        let material = SimpleMaterial(color: .blue, roughness: 0.5, isMetallic: false)
        let model = ModelEntity(mesh: mesh, materials: [material])
        
        // Position the model at the raycast location
        model.transform = Transform(matrix: transform)
        
        // Add physics body for collision detection
        let physicsBody = PhysicsBodyComponent(massProperties: .default, material: .default, mode: .dynamic)
        model.components.set(physicsBody)
        
        // Create anchor and add to scene
        let anchor = AnchorEntity(world: transform)
        anchor.addChild(model)
        arView.scene.addAnchor(anchor)
    }

    var meshStatistics: (segments: Int, vertices: Int, faces: Int) {
        guard let arView = arView else { return (0, 0, 0) }
        let meshAnchors = arView.session.currentFrame?.anchors.compactMap { $0 as? ARMeshAnchor } ?? []
        let totalVertices = meshAnchors.reduce(0) { $0 + $1.geometry.vertices.count }
        let totalFaces = meshAnchors.reduce(0) { $0 + $1.geometry.faces.count }
        return (meshAnchors.count, totalVertices, totalFaces)
    }

    var planeStatistics: (total: Int, horizontal: Int, vertical: Int) {
        guard let arView = arView else { return (0, 0, 0) }
        let planeAnchors = arView.session.currentFrame?.anchors.compactMap { $0 as? ARPlaneAnchor } ?? []
        let horizontalCount = planeAnchors.filter { $0.alignment == .horizontal }.count
        let verticalCount = planeAnchors.filter { $0.alignment == .vertical }.count
        return (planeAnchors.count, horizontalCount, verticalCount)
    }

    func detectFurnitureInCurrentFrame() async {
        guard furnitureDetectionEnabled,
              let arView = arView,
              let currentFrame = arView.session.currentFrame else {
            return
        }

        await furnitureDetectionService.detectFurnitureInARFrame(
            currentFrame.capturedImage,
            confidenceThreshold: 0.3
        )
    }
}

extension ARScannerViewModel: ARSessionDelegate {
    func session(_ session: ARSession, didUpdate frame: ARFrame) {
        // IMPORTANT: This delegate is called on ARKit's session queue, NOT the main thread
        // We need to dispatch UI updates to the main thread and avoid retaining frames
        
        // Early exit if not in a state that needs processing
        let needsGridUpdate = showGridOverlay
        let needsScanning = isScanning
        let needsFurnitureDetection = furnitureDetectionEnabled
        
        if !needsGridUpdate && !needsScanning && !needsFurnitureDetection {
            return
        }
        
        // Capture only the data we need from the frame (avoid retaining ARFrame)
        let trackingState = frame.camera.trackingState
        let meshAnchorCount = frame.anchors.compactMap { $0 as? ARMeshAnchor }.count
        let planeAnchors = frame.anchors.compactMap { $0 as? ARPlaneAnchor }
        
        // Dispatch UI updates to main thread
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            
            // Grid updates (throttled internally)
            if needsGridUpdate {
                self.updateGridOverlayFromPlanes(planeAnchors)
            }
            
            // Continuous furniture detection (works regardless of scanning mode)
            // Only require normal tracking state for reliable detection
            if needsFurnitureDetection && !self.isDetectingFurniture {
                if case .normal = trackingState {
                    Task { [weak self] in
                        await self?.detectFurnitureInCurrentFrame()
                    }
                }
            }
            
            guard needsScanning else { return }
            
            // Update scan progress based on tracking state
            switch trackingState {
            case .normal:
                // Good tracking - increase progress slowly
                self.scanProgress = min(self.scanProgress + 0.001, 0.95)
                
                if meshAnchorCount > 0 {
                    self.canCaptureMesh = true
                    
                    if self.scanProgress >= 0.9 && meshAnchorCount >= 15 {
                        self.scanProgress = 1.0
                        self.scanCompleted = true
                        self.scanMessage = "Scan complete! Tap capture to save your room mesh."
                        self.isScanning = false
                    } else {
                        self.scanMessage = "Scanning... Move around to capture more of the room (\(meshAnchorCount)/15 mesh segments)"
                    }
                } else {
                    self.canCaptureMesh = self.scanProgress > 0.7
                    self.scanMessage = "Scanning room geometry..."
                }
                
                // Update mesh visualization if enabled (throttled internally)
                if self.showMeshVisualization {
                    self.updateMeshVisualization()
                }
                
            case .limited(let reason):
                switch reason {
                case .initializing:
                    self.scanProgress = max(self.scanProgress - 0.002, 0.0)
                    self.scanMessage = "Initializing AR tracking..."
                case .relocalizing:
                    self.scanMessage = "Relocalizing... hold still"
                case .excessiveMotion:
                    self.scanMessage = "Too much movement - slow down"
                    self.scanProgress = max(self.scanProgress - 0.01, 0.0)
                case .insufficientFeatures:
                    self.scanMessage = "Not enough visual features - try different lighting"
                    self.scanProgress = max(self.scanProgress - 0.005, 0.0)
                default:
                    self.scanProgress = max(self.scanProgress - 0.005, 0.0)
                    self.scanMessage = "Limited tracking - adjust position"
                }
                self.canCaptureMesh = false
                
            case .notAvailable:
                self.scanProgress = max(self.scanProgress - 0.01, 0.0)
                self.scanMessage = "AR tracking unavailable"
                self.canCaptureMesh = false
                
            @unknown default:
                break
            }
        }
    }
    
    /// Updates grid overlay from pre-extracted plane anchors (called on main thread)
    private func updateGridOverlayFromPlanes(_ planeAnchors: [ARPlaneAnchor]) {
        guard let arView = arView, showGridOverlay else { return }
        
        // Throttle updates
        let now = Date()
        guard now.timeIntervalSince(lastGridUpdateTime) >= gridUpdateInterval else { return }
        lastGridUpdateTime = now
        
        // Track which anchors we've seen
        var currentAnchorIDs = Set<UUID>()
        
        for planeAnchor in planeAnchors {
            let anchorID = planeAnchor.identifier
            currentAnchorIDs.insert(anchorID)
            
            let newExtent = simd_float2(planeAnchor.planeExtent.width, planeAnchor.planeExtent.height)
            let newTransform = planeAnchor.transform
            
            // Check if needs updating
            if let existing = trackedPlaneAnchors[anchorID] {
                let extentDiff = simd_length(newExtent - existing.extent)
                if extentDiff < 0.05 { continue }
            }
            
            // Remove existing grid
            if let existingAnchor = arView.scene.anchors.first(where: { ($0 as? AnchorEntity)?.name == "grid_\(anchorID)" }) as? AnchorEntity {
                arView.scene.removeAnchor(existingAnchor)
            }
            
            // Create new grid
            let gridEntity = createOptimizedGridEntity(for: planeAnchor)
            let anchor = AnchorEntity(world: newTransform)
            anchor.name = "grid_\(anchorID)"
            anchor.addChild(gridEntity)
            arView.scene.addAnchor(anchor)
            
            trackedPlaneAnchors[anchorID] = (transform: newTransform, extent: newExtent)
        }
        
        // Remove grids for anchors that no longer exist
        let removedIDs = Set(trackedPlaneAnchors.keys).subtracting(currentAnchorIDs)
        for removedID in removedIDs {
            if let existingAnchor = arView.scene.anchors.first(where: { ($0 as? AnchorEntity)?.name == "grid_\(removedID)" }) as? AnchorEntity {
                arView.scene.removeAnchor(existingAnchor)
            }
            trackedPlaneAnchors.removeValue(forKey: removedID)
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

    func session(_ session: ARSession, didAdd anchors: [ARAnchor]) {
        // New plane anchors detected
        let newPlaneAnchors = anchors.compactMap { $0 as? ARPlaneAnchor }
        if !newPlaneAnchors.isEmpty && showGridOverlay {
            // Get all current plane anchors from session
            let allPlaneAnchors = session.currentFrame?.anchors.compactMap { $0 as? ARPlaneAnchor } ?? []
            // Update grid on main thread
            DispatchQueue.main.async { [weak self] in
                self?.updateGridOverlayFromPlanes(allPlaneAnchors)
            }
        }
    }

    func session(_ session: ARSession, didUpdate anchors: [ARAnchor]) {
        // Plane anchor updates are handled in didUpdate frame delegate
        // This prevents duplicate processing
    }
}