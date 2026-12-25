//
//  FurnitureDetectionService.swift
//  EcoSpaceOptimizer
//
//  @Observable @MainActor on-device Vision classification service for detecting
//  furniture and architectural elements in images or AR camera frames.
//

import Foundation
import Observation
import UIKit
import Vision

@Observable
@MainActor
final class FurnitureDetectionService {
    var detectedObjects: [DetectedObject] = []
    var isProcessing = false
    var error: DetectionError?

    private var lastDetectionTime: Date = .distantPast
    private let detectionInterval: TimeInterval = 0.5

    enum DetectionError: LocalizedError {
        case invalidImage
        case visionError(Error)

        var errorDescription: String? {
            switch self {
            case .invalidImage:
                return "Invalid image provided for detection."
            case .visionError(let error):
                return "Vision analysis failed: \(error.localizedDescription)"
            }
        }
    }

    struct DetectedObject: Identifiable, Sendable {
        let id = UUID()
        let label: String
        let confidence: Float
        let boundingBox: CGRect
        let category: DetectionCategory?

        var displayName: String {
            category?.displayName ?? label.capitalized
        }

        var isHighConfidence: Bool {
            confidence >= 0.5
        }
    }

    enum DetectionCategory: String, CaseIterable, Sendable {
        case chair, table, sofa, bed, cabinet, bookshelf, lamp, desk, dresser
        case door, window, plant, mirror, refrigerator

        var displayName: String { rawValue.capitalized }

        var furnitureCategory: FurnitureCategory {
            switch self {
            case .chair, .sofa: return .seating
            case .table, .desk: return .tables
            case .cabinet, .bookshelf, .dresser: return .storage
            case .lamp: return .lighting
            case .bed: return .bedding
            case .refrigerator: return .appliances
            case .door, .window, .plant, .mirror: return .decor
            }
        }

        static func fromLabel(_ label: String) -> DetectionCategory? {
            let lower = label.lowercased()
            if let direct = DetectionCategory(rawValue: lower) { return direct }
            let map: [(String, DetectionCategory)] = [
                ("armchair", .chair), ("stool", .chair), ("couch", .sofa),
                ("loveseat", .sofa), ("bookcase", .bookshelf), ("shelf", .bookshelf),
                ("houseplant", .plant), ("potted", .plant), ("fridge", .refrigerator),
                ("wardrobe", .cabinet), ("cupboard", .cabinet), ("drawer", .dresser),
                ("nightstand", .table), ("coffee table", .table), ("dining table", .table)
            ]
            for (keyword, category) in map where lower.contains(keyword) {
                return category
            }
            return nil
        }
    }

    func detectFurniture(in image: UIImage, confidenceThreshold: Float = 0.25) async {
        guard let cgImage = image.cgImage else {
            error = .invalidImage
            return
        }

        isProcessing = true
        error = nil
        detectedObjects = []

        do {
            let request = VNClassifyImageRequest()
            let handler = VNImageRequestHandler(cgImage: cgImage, orientation: .up)
            try handler.perform([request])

            let observations = (request.results ?? [])
                .filter { $0.confidence >= confidenceThreshold }
                .filter { isInteriorLabel($0.identifier) }
                .sorted { $0.confidence > $1.confidence }
                .prefix(8)
                .map { obs in
                    DetectedObject(
                        label: obs.identifier,
                        confidence: obs.confidence,
                        boundingBox: CGRect(x: 0.15, y: 0.15, width: 0.7, height: 0.7),
                        category: DetectionCategory.fromLabel(obs.identifier)
                    )
                }

            detectedObjects = Array(observations)
            isProcessing = false
        } catch {
            self.error = .visionError(error)
            isProcessing = false
        }
    }

    func detectFurnitureInARFrame(_ pixelBuffer: CVPixelBuffer, confidenceThreshold: Float = 0.3) async {
        let now = Date()
        guard now.timeIntervalSince(lastDetectionTime) >= detectionInterval else { return }
        lastDetectionTime = now
        guard !isProcessing else { return }

        isProcessing = true
        error = nil

        do {
            let request = VNClassifyImageRequest()
            let handler = VNImageRequestHandler(cvPixelBuffer: pixelBuffer, orientation: .up)
            try handler.perform([request])

            let observations = (request.results ?? [])
                .filter { $0.confidence >= confidenceThreshold }
                .filter { isInteriorLabel($0.identifier) }
                .sorted { $0.confidence > $1.confidence }
                .prefix(5)
                .map { obs in
                    DetectedObject(
                        label: obs.identifier,
                        confidence: obs.confidence,
                        boundingBox: CGRect(x: 0.3, y: 0.3, width: 0.4, height: 0.4),
                        category: DetectionCategory.fromLabel(obs.identifier)
                    )
                }

            detectedObjects = Array(observations)
            isProcessing = false
        } catch {
            self.error = .visionError(error)
            isProcessing = false
        }
    }

    func clearDetections() {
        detectedObjects = []
        error = nil
    }

    private func isInteriorLabel(_ identifier: String) -> Bool {
        let keywords = [
            "chair", "table", "sofa", "bed", "cabinet", "bookshelf", "lamp", "desk", "couch",
            "dresser", "wardrobe", "nightstand", "armchair", "shelf", "bookcase", "furniture",
            "door", "window", "plant", "houseplant", "mirror", "refrigerator", "fridge", "room",
            "interior", "living", "office", "studio", "indoor", "wood", "floor"
        ]
        let lower = identifier.lowercased()
        return keywords.contains { lower.contains($0) }
    }
}
