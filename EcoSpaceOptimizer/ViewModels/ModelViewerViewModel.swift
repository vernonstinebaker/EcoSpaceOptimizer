//
//  ModelViewerViewModel.swift
//  EcoSpaceOptimizer
//
//  Created by opencode on 2025-01-27.
//

import SwiftUI
import RealityKit
import Combine

class ModelViewerViewModel: NSObject, ObservableObject {
    @Published var isLoading = false
    @Published var error: ModelViewerError?
    @Published var lightingEnabled = true
    @Published var modelInfo: ModelInfo?

    private var arView: ARView?
    private var modelEntity: ModelEntity?

    enum ModelViewerError: LocalizedError {
        case invalidURL
        case loadFailed(Error)
        case unsupportedFormat
        case fileNotFound

        var errorDescription: String? {
            switch self {
            case .invalidURL:
                return "Invalid model URL provided"
            case .loadFailed(let error):
                return "Failed to load model: \(error.localizedDescription)"
            case .unsupportedFormat:
                return "Model format not supported. Please use USDZ files."
            case .fileNotFound:
                return "Model file not found"
            }
        }

        var recoverySuggestion: String? {
            switch self {
            case .invalidURL:
                return "Check that the model URL is valid and accessible"
            case .loadFailed:
                return "Try a different model file or check file permissions"
            case .unsupportedFormat:
                return "Convert your model to USDZ format using Reality Converter"
            case .fileNotFound:
                return "Ensure the model file exists at the specified location"
            }
        }
    }

    struct ModelInfo {
        let name: String
        let fileSize: Int64
        let dimensions: SIMD3<Float>?

        var formattedFileSize: String {
            let formatter = ByteCountFormatter()
            formatter.allowedUnits = [.useKB, .useMB]
            formatter.countStyle = .file
            return formatter.string(fromByteCount: fileSize)
        }
    }

    func setupRealityView(_ arView: ARView) {
        self.arView = arView

        // Configure the AR view for model viewing
        arView.environment.lighting.intensityExponent = 1.0

        // Add default lighting
        let light = DirectionalLight()
        light.light.intensity = 1000
        light.orientation = .init(angle: .pi/4, axis: [1, 0, 0])
        let lightAnchor = AnchorEntity(world: .zero)
        lightAnchor.addChild(light)
        arView.scene.addAnchor(lightAnchor)

        // Set up camera
        let camera = PerspectiveCamera()
        camera.camera.fieldOfViewInDegrees = 60
        let cameraAnchor = AnchorEntity(world: [0, 0, 1])
        cameraAnchor.addChild(camera)
        arView.scene.addAnchor(cameraAnchor)

        // Note: Camera control is handled through gestures on the model entity itself
        arView.cameraMode = .nonAR
    }

    func loadModel(from url: URL) {
        guard url.isFileURL else {
            error = .invalidURL
            return
        }

        guard FileManager.default.fileExists(atPath: url.path) else {
            error = .fileNotFound
            return
        }

        isLoading = true
        error = nil

        // Get file info
        do {
            let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
            let fileSize = attributes[.size] as? Int64 ?? 0
            let fileName = url.lastPathComponent

            // Load the model asynchronously
            Task { [weak self] in
                do {
                    let entity = try await ModelEntity(contentsOf: url)
                    await MainActor.run {
                        guard let self = self else { return }
                        self.isLoading = false
                        self.handleLoadedModel(entity, name: fileName, fileSize: fileSize)
                    }
                } catch {
                    await MainActor.run {
                        guard let self = self else { return }
                        self.isLoading = false
                        self.error = .loadFailed(error)
                    }
                }
            }
        } catch {
            isLoading = false
            self.error = .loadFailed(error)
        }
    }

    private func handleLoadedModel(_ entity: Entity, name: String, fileSize: Int64) {
        guard let arView = arView else { return }

        // Remove existing model
        if let existingModel = modelEntity {
            arView.scene.removeAnchor(existingModel.parent as! AnchorEntity)
        }

        // Create anchor for the model
        let anchor = AnchorEntity(world: .zero)
        anchor.addChild(entity)

        // Store reference to model entity
        modelEntity = entity as? ModelEntity

        // Calculate dimensions if possible
        var dimensions: SIMD3<Float>? = nil
        if let modelEntity = modelEntity {
            let bounds = modelEntity.model?.mesh.bounds ?? BoundingBox()
            dimensions = bounds.max - bounds.min
        }

        // Create model info
        modelInfo = ModelInfo(
            name: name,
            fileSize: fileSize,
            dimensions: dimensions
        )

        // Add to scene
        arView.scene.addAnchor(anchor)

        // Set up gestures
        setupGestures(for: entity)
    }

    private func setupGestures(for entity: Entity) {
        guard let arView = arView else { return }

        // Rotation gesture
        let rotationGesture = UIRotationGestureRecognizer(target: self, action: #selector(handleRotation(_:)))
        arView.addGestureRecognizer(rotationGesture)

        // Pinch gesture for scaling
        let pinchGesture = UIPinchGestureRecognizer(target: self, action: #selector(handlePinch(_:)))
        arView.addGestureRecognizer(pinchGesture)

        // Pan gesture for translation
        let panGesture = UIPanGestureRecognizer(target: self, action: #selector(handlePan(_:)))
        arView.addGestureRecognizer(panGesture)
    }

    @objc private func handleRotation(_ gesture: UIRotationGestureRecognizer) {
        guard let entity = modelEntity else { return }

        switch gesture.state {
        case .changed:
            let rotation = simd_quatf(angle: Float(gesture.rotation), axis: [0, 1, 0])
            entity.orientation *= rotation
            gesture.rotation = 0
        default:
            break
        }
    }

    @objc private func handlePinch(_ gesture: UIPinchGestureRecognizer) {
        guard let entity = modelEntity else { return }

        switch gesture.state {
        case .changed:
            let scale = Float(gesture.scale)
            entity.scale *= scale
            gesture.scale = 1
        default:
            break
        }
    }

    @objc private func handlePan(_ gesture: UIPanGestureRecognizer) {
        guard let entity = modelEntity, let arView = arView else { return }

        let translation = gesture.translation(in: arView)
        let delta = SIMD3<Float>(
            Float(translation.x) * 0.001,
            Float(-translation.y) * 0.001,
            0
        )

        switch gesture.state {
        case .changed:
            entity.position += delta
            gesture.setTranslation(.zero, in: arView)
        default:
            break
        }
    }

    func resetCamera() {
        // Reset model position and orientation (camera control via model manipulation)
        if let entity = modelEntity {
            entity.position = .zero
            entity.orientation = .init()
            entity.scale = .one
        }
    }

    func toggleLighting() {
        lightingEnabled.toggle()

        guard let arView = arView else { return }

        if lightingEnabled {
            arView.environment.lighting.intensityExponent = 1.0
        } else {
            arView.environment.lighting.intensityExponent = 0.1
        }
    }

    func resetError() {
        error = nil
    }
}