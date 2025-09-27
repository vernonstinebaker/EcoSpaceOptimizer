//
//  FurnitureDetectionService.swift
//  EcoSpaceOptimizer
//
//  Created by opencode on 2025-01-27.
//

import Vision
import UIKit
import Combine

@MainActor
class FurnitureDetectionService: NSObject, ObservableObject {
    @Published var detectedObjects: [DetectedObject] = []
    @Published var isProcessing = false
    @Published var error: DetectionError?

    private var currentRequest: VNImageBasedRequest?
    private var cancellables = Set<AnyCancellable>()

    enum DetectionError: LocalizedError {
        case modelNotFound
        case processingFailed(Error)
        case invalidImage
        case visionError(Error)

        var errorDescription: String? {
            switch self {
            case .modelNotFound:
                return "Furniture detection model not found"
            case .processingFailed(let error):
                return "Detection processing failed: \(error.localizedDescription)"
            case .invalidImage:
                return "Invalid image provided for detection"
            case .visionError(let error):
                return "Vision framework error: \(error.localizedDescription)"
            }
        }
    }

    struct DetectedObject: Identifiable {
        let id = UUID()
        let label: String
        let confidence: Float
        let boundingBox: CGRect
        let category: FurnitureCategory?

        var displayName: String {
            category?.displayName ?? label.capitalized
        }

        var isHighConfidence: Bool {
            confidence >= 0.7
        }
    }

    enum FurnitureCategory: String, CaseIterable {
        case chair = "chair"
        case table = "table"
        case sofa = "sofa"
        case bed = "bed"
        case cabinet = "cabinet"
        case bookshelf = "bookshelf"
        case lamp = "lamp"
        case desk = "desk"

        var displayName: String {
            switch self {
            case .chair: return "Chair"
            case .table: return "Table"
            case .sofa: return "Sofa"
            case .bed: return "Bed"
            case .cabinet: return "Cabinet"
            case .bookshelf: return "Bookshelf"
            case .lamp: return "Lamp"
            case .desk: return "Desk"
            }
        }

        static func fromLabel(_ label: String) -> FurnitureCategory? {
            return FurnitureCategory(rawValue: label.lowercased())
        }
    }

    // MARK: - Public Methods

    func detectFurniture(in image: UIImage, confidenceThreshold: Float = 0.5) async {
        guard let cgImage = image.cgImage else {
            error = .invalidImage
            return
        }

        isProcessing = true
        error = nil
        detectedObjects = []

        do {
            let request = try await createDetectionRequest()
            let handler = VNImageRequestHandler(cgImage: cgImage, orientation: .up)

            try handler.perform([request])

            #if targetEnvironment(simulator)
            // Handle VNClassifyImageRequest results
            if let results = request.results as? [VNClassificationObservation] {
                let filteredResults = results
                    .filter { $0.confidence >= confidenceThreshold }
                    .filter { isFurnitureCategory($0.identifier) }
                    .map { observation in
                        let category = FurnitureCategory.fromLabel(observation.identifier)
                        return DetectedObject(
                            label: observation.identifier,
                            confidence: observation.confidence,
                            boundingBox: CGRect(x: 0.1, y: 0.1, width: 0.8, height: 0.8), // Placeholder bounding box for classification
                            category: category
                        )
                    }
                    .sorted { $0.confidence > $1.confidence }

                await MainActor.run {
                    detectedObjects = filteredResults
                    isProcessing = false
                }
            } else {
                await MainActor.run {
                    isProcessing = false
                }
            }
            #else
            // Handle VNRecognizeObjectsRequest results
            if let results = request.results as? [VNRecognizedObjectObservation] {
                let filteredResults = results
                    .filter { $0.confidence >= confidenceThreshold }
                    .map { observation in
                        let bestLabel = observation.labels.first?.identifier ?? "unknown"
                        return DetectedObject(
                            label: bestLabel,
                            confidence: observation.confidence,
                            boundingBox: observation.boundingBox,
                            category: FurnitureCategory.fromLabel(bestLabel)
                        )
                    }
                    .sorted { $0.confidence > $1.confidence }

                await MainActor.run {
                    detectedObjects = filteredResults
                    isProcessing = false
                }
            } else {
                await MainActor.run {
                    isProcessing = false
                }
            }
            #endif
        } catch {
            await MainActor.run {
                self.error = .processingFailed(error)
                isProcessing = false
            }
        }
    }

    func detectFurnitureInARFrame(_ pixelBuffer: CVPixelBuffer, confidenceThreshold: Float = 0.5) async {
        isProcessing = true
        error = nil

        do {
            let request = try await createDetectionRequest()
            let handler = VNImageRequestHandler(cvPixelBuffer: pixelBuffer, orientation: .up)

            try handler.perform([request])

            #if targetEnvironment(simulator)
            // Handle VNClassifyImageRequest results
            if let results = request.results as? [VNClassificationObservation] {
                let filteredResults = results
                    .filter { $0.confidence >= confidenceThreshold }
                    .filter { isFurnitureCategory($0.identifier) }
                    .map { observation in
                        let category = FurnitureCategory.fromLabel(observation.identifier)
                        return DetectedObject(
                            label: observation.identifier,
                            confidence: observation.confidence,
                            boundingBox: CGRect(x: 0.1, y: 0.1, width: 0.8, height: 0.8), // Placeholder bounding box for classification
                            category: category
                        )
                    }
                    .sorted { $0.confidence > $1.confidence }

                await MainActor.run {
                    detectedObjects = filteredResults
                    isProcessing = false
                }
            } else {
                await MainActor.run {
                    isProcessing = false
                }
            }
            #else
            // Handle VNRecognizeObjectsRequest results
            if let results = request.results as? [VNRecognizedObjectObservation] {
                let filteredResults = results
                    .filter { $0.confidence >= confidenceThreshold }
                    .map { observation in
                        let bestLabel = observation.labels.first?.identifier ?? "unknown"
                        return DetectedObject(
                            label: bestLabel,
                            confidence: observation.confidence,
                            boundingBox: observation.boundingBox,
                            category: FurnitureCategory.fromLabel(bestLabel)
                        )
                    }
                    .sorted { $0.confidence > $1.confidence }

                await MainActor.run {
                    detectedObjects = filteredResults
                    isProcessing = false
                }
            } else {
                await MainActor.run {
                    isProcessing = false
                }
            }
            #endif
        } catch {
            await MainActor.run {
                self.error = .visionError(error)
                isProcessing = false
            }
        }
    }

    func clearDetections() {
        detectedObjects = []
        error = nil
    }

    // MARK: - Private Methods

    private func createDetectionRequest() async throws -> VNImageBasedRequest {
        // For now, we'll use a general image classification request as a placeholder
        // In a production app, you'd use VNRecognizeObjectsRequest with a custom Core ML model
        #if targetEnvironment(simulator)
        // Simulator doesn't support VNRecognizeObjectsRequest
        let request = VNClassifyImageRequest()
        return request
        #else
        // Use VNRecognizeObjectsRequest on device
        let request = VNRecognizeObjectsRequest()
        return request
        #endif
    }

    private func isFurnitureCategory(_ identifier: String) -> Bool {
        let furnitureKeywords = ["chair", "table", "sofa", "bed", "cabinet", "bookshelf", "lamp", "desk", "couch", "dresser", "wardrobe"]
        let lowercasedIdentifier = identifier.lowercased()
        return furnitureKeywords.contains { lowercasedIdentifier.contains($0) }
    }

    // MARK: - Model Management

    func isModelAvailable() -> Bool {
        // Check if a custom furniture detection model is available
        // For now, return false since we haven't trained a model yet
        return false
    }

    func loadCustomModel() async throws -> VNCoreMLModel {
        // Placeholder for loading a custom Core ML model
        // This would load a model trained with Create ML for furniture detection
        throw DetectionError.modelNotFound
    }
}