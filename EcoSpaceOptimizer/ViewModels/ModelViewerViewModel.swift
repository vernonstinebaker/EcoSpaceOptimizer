//
//  ModelViewerViewModel.swift
//  EcoSpaceOptimizer
//
//  @Observable @MainActor SceneKit-based 3D USDZ model viewer.
//

import Foundation
import Observation
import SceneKit

@Observable
@MainActor
final class ModelViewerViewModel {
    var isLoading = false
    var error: ModelViewerError?
    var lightingEnabled = true
    var modelInfo: ModelInfo?
    var loadedScene: SCNScene?

    enum ModelViewerError: LocalizedError {
        case invalidURL
        case loadFailed(Error)
        case unsupportedFormat
        case fileNotFound

        var errorDescription: String? {
            switch self {
            case .invalidURL: return "Invalid model URL provided."
            case .loadFailed(let error): return "Failed to load model: \(error.localizedDescription)"
            case .unsupportedFormat: return "Unsupported file format. Please use USDZ."
            case .fileNotFound: return "Model file not found."
            }
        }

        var recoverySuggestion: String? {
            switch self {
            case .invalidURL: return "Choose a local USDZ file."
            case .loadFailed: return "Try re-exporting the room as USDZ."
            case .unsupportedFormat: return "Select a .usdz 3D archive."
            case .fileNotFound: return "Ensure the file still exists on disk."
            }
        }
    }

    struct ModelInfo: Equatable, Sendable {
        let name: String
        let fileSize: Int64
        let dimensions: SIMD3<Float>?

        var formattedFileSize: String {
            ByteCountFormatter.string(fromByteCount: fileSize, countStyle: .file)
        }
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
        let ext = url.pathExtension.lowercased()
        guard ["usdz", "usd", "usda", "usdc", "scn"].contains(ext) else {
            error = .unsupportedFormat
            return
        }

        isLoading = true
        error = nil

        do {
            let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
            let size = attributes[.size] as? Int64 ?? 0
            let scene = try SCNScene(url: url, options: nil)
            let (minB, maxB) = scene.rootNode.boundingBox
            let dims = SIMD3<Float>(maxB.x - minB.x, maxB.y - minB.y, maxB.z - minB.z)
            loadedScene = scene
            modelInfo = ModelInfo(name: url.lastPathComponent, fileSize: size, dimensions: dims)
            isLoading = false
        } catch {
            self.error = .loadFailed(error)
            isLoading = false
        }
    }

    func toggleLighting() {
        lightingEnabled.toggle()
    }

    func resetError() {
        error = nil
    }
}
