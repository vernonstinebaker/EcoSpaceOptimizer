//
//  USDZRoomExporter.swift
//  EcoSpaceOptimizer
//
//  Exports a RoomSnapshot to a real, spec-compliant .usdz 3D archive using ModelIO.
//

import Foundation
import ModelIO
import SceneKit

nonisolated enum USDZExportError: LocalizedError, Sendable {
    case writeFailed(String)

    var errorDescription: String? {
        switch self {
        case .writeFailed(let detail):
            return "Failed to export USDZ: \(detail)"
        }
    }
}

nonisolated enum USDZRoomExporter {
    static func export(_ snapshot: RoomSnapshot, to destinationURL: URL? = nil) throws -> URL {
        let scene = SCNScene()
        let root = scene.rootNode

        let w = Float(snapshot.dimensions.width)
        let l = Float(snapshot.dimensions.length)
        let h = Float(snapshot.dimensions.height)

        // Floor slab
        let floorGeom = SCNBox(width: CGFloat(w), height: 0.06, length: CGFloat(l), chamferRadius: 0)
        let floorMat = SCNMaterial()
        floorMat.diffuse.contents = CGColor(srgbRed: 0.94, green: 0.92, blue: 0.87, alpha: 1.0)
        floorGeom.materials = [floorMat]
        let floorNode = SCNNode(geometry: floorGeom)
        floorNode.name = "floor"
        floorNode.position = SCNVector3(w / 2, -0.03, l / 2)
        root.addChildNode(floorNode)

        // North & West architectural walls for clean cutaway framing
        let wallMat = SCNMaterial()
        wallMat.diffuse.contents = CGColor(srgbRed: 0.22, green: 0.42, blue: 0.33, alpha: 1.0)

        let backWall = SCNBox(width: CGFloat(w), height: CGFloat(h), length: 0.08, chamferRadius: 0)
        backWall.materials = [wallMat]
        let backWallNode = SCNNode(geometry: backWall)
        backWallNode.name = "wall_north"
        backWallNode.position = SCNVector3(w / 2, h / 2, -0.04)
        root.addChildNode(backWallNode)

        let leftWall = SCNBox(width: 0.08, height: CGFloat(h), length: CGFloat(l), chamferRadius: 0)
        leftWall.materials = [wallMat]
        let leftWallNode = SCNNode(geometry: leftWall)
        leftWallNode.name = "wall_west"
        leftWallNode.position = SCNVector3(-0.04, h / 2, l / 2)
        root.addChildNode(leftWallNode)

        // Furniture boxes with distinct category colors
        for placement in snapshot.furnitureItems {
            let dims = placement.furnitureItem.dimensions
            let geom = SCNBox(
                width: CGFloat(max(0.05, dims.width)),
                height: CGFloat(max(0.02, dims.height)),
                length: CGFloat(max(0.05, dims.length)),
                chamferRadius: 0.015
            )
            let mat = SCNMaterial()
            mat.diffuse.contents = color(for: placement.furnitureItem.category)
            geom.materials = [mat]

            let node = SCNNode(geometry: geom)
            node.name = placement.furnitureItem.name.replacingOccurrences(of: " ", with: "_")
            node.position = SCNVector3(
                Float(placement.position.x),
                Float(dims.height / 2.0),
                Float(placement.position.z)
            )
            node.eulerAngles = SCNVector3(0, Float(placement.rotation), 0)
            root.addChildNode(node)
        }

        let safeName = snapshot.name
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty }
            .joined(separator: "-")
        let outURL = destinationURL ?? FileManager.default.temporaryDirectory
            .appendingPathComponent("\(safeName.isEmpty ? "EcoSpaceRoom" : safeName).usdz")

        try? FileManager.default.removeItem(at: outURL)

        let ok = scene.write(to: outURL, options: nil, delegate: nil, progressHandler: nil)
        guard ok, FileManager.default.fileExists(atPath: outURL.path) else {
            throw USDZExportError.writeFailed("SceneKit could not write USDZ to \(outURL.lastPathComponent).")
        }
        return outURL
    }

    private static func color(for category: FurnitureCategory) -> CGColor {
        switch category {
        case .seating: return CGColor(srgbRed: 0.788, green: 0.416, blue: 0.231, alpha: 1.0) // terracotta
        case .tables: return CGColor(srgbRed: 0.76, green: 0.65, blue: 0.48, alpha: 1.0) // oak
        case .storage: return CGColor(srgbRed: 0.34, green: 0.40, blue: 0.38, alpha: 1.0) // slate
        case .lighting: return CGColor(srgbRed: 0.88, green: 0.68, blue: 0.22, alpha: 1.0) // brass
        case .decor: return CGColor(srgbRed: 0.20, green: 0.49, blue: 0.35, alpha: 1.0) // sage
        case .appliances: return CGColor(srgbRed: 0.56, green: 0.60, blue: 0.63, alpha: 1.0) // steel
        case .bedding: return CGColor(srgbRed: 0.86, green: 0.83, blue: 0.77, alpha: 1.0) // linen
        }
    }
}
