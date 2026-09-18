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

    // Throttling for AR frame detection
    private var lastDetectionTime: Date = .distantPast
    private let detectionInterval: TimeInterval = 0.5 // Run detection at most every 500ms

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

    enum DetectionCategory: String, CaseIterable {
        // Furniture
        case chair = "chair"
        case table = "table"
        case sofa = "sofa"
        case bed = "bed"
        case cabinet = "cabinet"
        case bookshelf = "bookshelf"
        case lamp = "lamp"
        case desk = "desk"
        case dresser = "dresser"
        case ottoman = "ottoman"
        
        // Electronics & Technology
        case computer = "computer"
        case monitor = "monitor"
        case television = "television"
        case keyboard = "keyboard"
        case printer = "printer"
        case speaker = "speaker"
        
        // Architectural Features
        case door = "door"
        case window = "window"
        case stairs = "stairs"
        case fireplace = "fireplace"
        case radiator = "radiator"
        
        // Appliances
        case refrigerator = "refrigerator"
        case washingMachine = "washing_machine"
        case microwave = "microwave"
        case oven = "oven"
        
        // Decor & Misc
        case plant = "plant"
        case mirror = "mirror"
        case clock = "clock"
        case fan = "fan"

        var displayName: String {
            switch self {
            // Furniture
            case .chair: return "Chair"
            case .table: return "Table"
            case .sofa: return "Sofa"
            case .bed: return "Bed"
            case .cabinet: return "Cabinet"
            case .bookshelf: return "Bookshelf"
            case .lamp: return "Lamp"
            case .desk: return "Desk"
            case .dresser: return "Dresser"
            case .ottoman: return "Ottoman"
            // Electronics
            case .computer: return "Computer"
            case .monitor: return "Monitor"
            case .television: return "Television"
            case .keyboard: return "Keyboard"
            case .printer: return "Printer"
            case .speaker: return "Speaker"
            // Architectural
            case .door: return "Door"
            case .window: return "Window"
            case .stairs: return "Stairs"
            case .fireplace: return "Fireplace"
            case .radiator: return "Radiator"
            // Appliances
            case .refrigerator: return "Refrigerator"
            case .washingMachine: return "Washing Machine"
            case .microwave: return "Microwave"
            case .oven: return "Oven"
            // Decor
            case .plant: return "Plant"
            case .mirror: return "Mirror"
            case .clock: return "Clock"
            case .fan: return "Fan"
            }
        }
        
        var categoryType: CategoryType {
            switch self {
            case .chair, .table, .sofa, .bed, .cabinet, .bookshelf, .lamp, .desk, .dresser, .ottoman:
                return .furniture
            case .computer, .monitor, .television, .keyboard, .printer, .speaker:
                return .electronics
            case .door, .window, .stairs, .fireplace, .radiator:
                return .architectural
            case .refrigerator, .washingMachine, .microwave, .oven:
                return .appliance
            case .plant, .mirror, .clock, .fan:
                return .decor
            }
        }
        
        enum CategoryType: String {
            case furniture = "Furniture"
            case electronics = "Electronics"
            case architectural = "Architectural"
            case appliance = "Appliance"
            case decor = "Decor"
        }

        static func fromLabel(_ label: String) -> DetectionCategory? {
            let lowercased = label.lowercased()
            
            // Direct match first
            if let direct = DetectionCategory(rawValue: lowercased) {
                return direct
            }
            
            // Keyword matching for common variations
            let keywordMap: [String: DetectionCategory] = [
                // Furniture variations
                "armchair": .chair, "office chair": .chair, "dining chair": .chair,
                "recliner": .chair, "stool": .chair, "bar stool": .chair,
                "couch": .sofa, "loveseat": .sofa, "settee": .sofa,
                "coffee table": .table, "dining table": .table, "end table": .table,
                "side table": .table, "nightstand": .table, "bedside": .table,
                "wardrobe": .cabinet, "cupboard": .cabinet, "closet": .cabinet,
                "shelf": .bookshelf, "bookcase": .bookshelf, "shelving": .bookshelf,
                "writing desk": .desk, "computer desk": .desk, "workstation": .desk,
                "chest": .dresser, "drawer": .dresser,
                "footstool": .ottoman, "pouf": .ottoman,
                
                // Electronics variations
                "laptop": .computer, "desktop": .computer, "pc": .computer, "mac": .computer,
                "imac": .computer, "macbook": .computer, "notebook": .computer,
                "display": .monitor, "screen": .monitor, "lcd": .monitor,
                "tv": .television, "television set": .television, "flat screen": .television,
                "home theater": .speaker, "soundbar": .speaker, "subwoofer": .speaker,
                
                // Architectural variations
                "doorway": .door, "entrance": .door, "exit": .door,
                "glass": .window, "pane": .window, "skylight": .window,
                "staircase": .stairs, "stairway": .stairs, "steps": .stairs,
                "hearth": .fireplace, "mantel": .fireplace,
                "heater": .radiator, "baseboard": .radiator,
                
                // Appliance variations
                "fridge": .refrigerator, "freezer": .refrigerator,
                "washer": .washingMachine, "dryer": .washingMachine, "laundry": .washingMachine,
                "stove": .oven, "range": .oven, "cooktop": .oven,
                
                // Decor variations
                "houseplant": .plant, "potted plant": .plant, "flower": .plant, "vase": .plant,
                "looking glass": .mirror, "vanity": .mirror,
                "wall clock": .clock, "timepiece": .clock,
                "ceiling fan": .fan, "ventilator": .fan
            ]
            
            for (keyword, category) in keywordMap {
                if lowercased.contains(keyword) {
                    return category
                }
            }
            
            return nil
        }
    }
    
    // Keep old name as typealias for compatibility
    typealias FurnitureCategory = DetectionCategory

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
        } catch {
            await MainActor.run {
                self.error = .processingFailed(error)
                isProcessing = false
            }
        }
    }

    func detectFurnitureInARFrame(_ pixelBuffer: CVPixelBuffer, confidenceThreshold: Float = 0.3) async {
        // Throttle detection to avoid overwhelming the GPU with ML requests
        let now = Date()
        guard now.timeIntervalSince(lastDetectionTime) >= detectionInterval else { return }
        lastDetectionTime = now
        
        // Skip if already processing
        guard !isProcessing else { return }
        
        isProcessing = true
        error = nil

        do {
            let request = try await createDetectionRequest()
            let handler = VNImageRequestHandler(cvPixelBuffer: pixelBuffer, orientation: .up)

            try handler.perform([request])

            // Handle VNClassifyImageRequest results
            if let results = request.results as? [VNClassificationObservation] {
                let filteredResults = results
                    .filter { $0.confidence >= confidenceThreshold }
                    .filter { isFurnitureCategory($0.identifier) }
                    .prefix(5) // Limit to top 5 results
                    .map { observation in
                        let category = FurnitureCategory.fromLabel(observation.identifier)
                        return DetectedObject(
                            label: observation.identifier,
                            confidence: observation.confidence,
                            boundingBox: CGRect(x: 0.3, y: 0.3, width: 0.4, height: 0.4), // Centered placeholder
                            category: category
                        )
                    }

                await MainActor.run {
                    detectedObjects = filteredResults
                    isProcessing = false
                    print("Detected \(filteredResults.count) furniture objects: \(filteredResults.map { "\($0.displayName): \(String(format: "%.2f", $0.confidence))" })")
                }
            } else {
                await MainActor.run {
                    detectedObjects = []
                    isProcessing = false
                    print("No furniture detected in frame")
                }
            }
        } catch {
            await MainActor.run {
                self.error = .visionError(error)
                isProcessing = false
                print("Furniture detection error: \(error)")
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
        // VNRecognizeObjectsRequest requires iOS 14+ and a custom model, so we'll use VNClassifyImageRequest for now
        let request = VNClassifyImageRequest()
        return request
    }

    private func isFurnitureCategory(_ identifier: String) -> Bool {
        let detectionKeywords = [
            // Furniture
            "chair", "table", "sofa", "bed", "cabinet", "bookshelf", "lamp", "desk", "couch",
            "dresser", "wardrobe", "nightstand", "dining table", "coffee table", "end table",
            "armchair", "recliner", "loveseat", "ottoman", "stool", "bench", "shelf", "bookcase",
            "night table", "bedside table", "console table", "side table", "writing desk",
            "computer desk", "office chair", "dining chair", "bar stool", "lounge chair",
            "cupboard", "closet", "shelving", "workstation", "chest", "drawer", "footstool", "pouf",
            
            // Electronics & Technology
            "computer", "laptop", "desktop", "pc", "mac", "imac", "macbook", "notebook",
            "monitor", "display", "screen", "lcd",
            "television", "tv", "flat screen", "home theater",
            "keyboard", "printer", "speaker", "soundbar", "subwoofer",
            
            // Architectural Features
            "door", "doorway", "entrance", "exit",
            "window", "glass", "pane", "skylight",
            "stairs", "staircase", "stairway", "steps",
            "fireplace", "hearth", "mantel",
            "radiator", "heater", "baseboard",
            
            // Appliances
            "refrigerator", "fridge", "freezer",
            "washing machine", "washer", "dryer", "laundry",
            "microwave", "oven", "stove", "range", "cooktop",
            
            // Decor & Misc
            "plant", "houseplant", "potted plant", "flower", "vase",
            "mirror", "looking glass", "vanity",
            "clock", "wall clock", "timepiece",
            "fan", "ceiling fan", "ventilator"
        ]
        let lowercasedIdentifier = identifier.lowercased()
        return detectionKeywords.contains { lowercasedIdentifier.contains($0) }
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