//
//  Room3DSceneView.swift
//  EcoSpaceOptimizer
//
//  Interactive SceneKit 3D architectural room viewer with warm daylight,
//  orbit/zoom camera controls, cutaway walls, windows, and category materials.
//  Renders crisply on both iOS Simulator and physical devices.
//

import SceneKit
import SwiftUI

struct Room3DSceneView: UIViewRepresentable {
    let snapshot: RoomSnapshot
    let selectedItemID: UUID?
    let collidingIDs: Set<UUID>

    func makeUIView(context: Context) -> SCNView {
        let view = SCNView(frame: .zero)
        view.allowsCameraControl = true
        view.autoenablesDefaultLighting = false
        view.antialiasingMode = .multisampling4X
        view.backgroundColor = UIColor(AppTheme.canvas)
        view.scene = buildScene(for: snapshot)
        return view
    }

    func updateUIView(_ view: SCNView, context: Context) {
        view.backgroundColor = UIColor(AppTheme.canvas)
        view.scene = buildScene(for: snapshot)
    }

    private func buildScene(for room: RoomSnapshot) -> SCNScene {
        let scene = SCNScene()
        let root = scene.rootNode

        let w = Float(room.dimensions.width)
        let l = Float(room.dimensions.length)
        let h = Float(room.dimensions.height)

        // Floor slab
        let floorGeom = SCNBox(width: CGFloat(w), height: 0.08, length: CGFloat(l), chamferRadius: 0)
        let floorMat = SCNMaterial()
        floorMat.diffuse.contents = UIColor(red: 0.945, green: 0.925, blue: 0.880, alpha: 1.0)
        floorMat.roughness.contents = 0.85
        floorGeom.materials = [floorMat]
        let floorNode = SCNNode(geometry: floorGeom)
        floorNode.position = SCNVector3(w / 2, -0.04, l / 2)
        root.addChildNode(floorNode)

        // Subtle dark base plinth beneath slab
        let baseGeom = SCNBox(width: CGFloat(w + 0.04), height: 0.06, length: CGFloat(l + 0.04), chamferRadius: 0)
        let baseMat = SCNMaterial()
        baseMat.diffuse.contents = UIColor(red: 0.14, green: 0.23, blue: 0.18, alpha: 1.0)
        baseGeom.materials = [baseMat]
        let baseNode = SCNNode(geometry: baseGeom)
        baseNode.position = SCNVector3(w / 2, -0.11, l / 2)
        root.addChildNode(baseNode)

        // Cutaway North & West walls (Architectural Daylight Forest Sage)
        let backWallMat = SCNMaterial()
        backWallMat.diffuse.contents = UIColor(red: 0.18, green: 0.39, blue: 0.30, alpha: 1.0)
        backWallMat.roughness.contents = 0.9

        let sideWallMat = SCNMaterial()
        sideWallMat.diffuse.contents = UIColor(red: 0.14, green: 0.31, blue: 0.23, alpha: 1.0)
        sideWallMat.roughness.contents = 0.9

        let northWall = SCNBox(width: CGFloat(w), height: CGFloat(h * 0.82), length: 0.08, chamferRadius: 0)
        northWall.materials = [backWallMat]
        let northNode = SCNNode(geometry: northWall)
        northNode.position = SCNVector3(w / 2, h * 0.41, -0.04)
        root.addChildNode(northNode)

        let westWall = SCNBox(width: 0.08, height: CGFloat(h * 0.82), length: CGFloat(l), chamferRadius: 0)
        westWall.materials = [sideWallMat]
        let westNode = SCNNode(geometry: westWall)
        westNode.position = SCNVector3(-0.04, h * 0.41, l / 2)
        root.addChildNode(westNode)

        // Room features (windows glow warmly, doors are crisp oak/slate, radiators terracotta)
        for feature in room.roomFeatures {
            let fMat = SCNMaterial()
            let fw = CGFloat(max(0.06, feature.dimensions.x))
            let fh = CGFloat(max(0.12, feature.dimensions.y))
            let fd = CGFloat(max(0.06, feature.dimensions.z))

            switch feature.type {
            case .window:
                fMat.diffuse.contents = UIColor(red: 0.99, green: 0.88, blue: 0.56, alpha: 0.95)
                fMat.emission.contents = UIColor(red: 0.95, green: 0.78, blue: 0.36, alpha: 0.35)
            case .door:
                fMat.diffuse.contents = UIColor(red: 0.28, green: 0.46, blue: 0.64, alpha: 0.9)
            case .radiator:
                fMat.diffuse.contents = UIColor(red: 0.79, green: 0.42, blue: 0.23, alpha: 1.0)
            case .outlet:
                fMat.diffuse.contents = UIColor(red: 0.35, green: 0.45, blue: 0.58, alpha: 1.0)
            default:
                continue
            }

            let box = SCNBox(width: fw, height: fh, length: fd, chamferRadius: 0.01)
            box.materials = [fMat]
            let node = SCNNode(geometry: box)
            let fy = feature.type == .window ? Float(h * 0.48) : Float(fh / 2)
            node.position = SCNVector3(Float(feature.position.x), fy, Float(feature.position.z))
            root.addChildNode(node)
        }

        // Furniture geometry
        for placement in room.furnitureItems {
            let d = placement.furnitureItem.dimensions
            let geom = SCNBox(
                width: CGFloat(max(0.08, d.width)),
                height: CGFloat(max(0.02, d.height)),
                length: CGFloat(max(0.08, d.length)),
                chamferRadius: d.height < 0.05 ? 0.0 : 0.02
            )
            let mat = SCNMaterial()
            if collidingIDs.contains(placement.id) {
                mat.diffuse.contents = UIColor(red: 0.88, green: 0.28, blue: 0.20, alpha: 1.0)
            } else if selectedItemID == placement.id {
                mat.diffuse.contents = UIColor(red: 0.22, green: 0.58, blue: 0.41, alpha: 1.0)
            } else {
                mat.diffuse.contents = uiColor(for: placement.furnitureItem.category)
            }
            mat.roughness.contents = 0.75
            geom.materials = [mat]

            let node = SCNNode(geometry: geom)
            node.position = SCNVector3(Float(placement.position.x), Float(d.height / 2.0), Float(placement.position.z))
            node.eulerAngles = SCNVector3(0, Float(-placement.rotation), 0)
            root.addChildNode(node)
        }

        // Warm architectural lighting
        let ambient = SCNNode()
        ambient.light = SCNLight()
        ambient.light?.type = .ambient
        ambient.light?.intensity = 620
        ambient.light?.color = UIColor(red: 1.0, green: 0.97, blue: 0.92, alpha: 1.0)
        root.addChildNode(ambient)

        let sun = SCNNode()
        sun.light = SCNLight()
        sun.light?.type = .directional
        sun.light?.intensity = 950
        sun.light?.color = UIColor(red: 1.0, green: 0.95, blue: 0.84, alpha: 1.0)
        sun.light?.castsShadow = true
        sun.light?.shadowMode = .deferred
        sun.light?.shadowColor = UIColor.black.withAlphaComponent(0.22)
        sun.eulerAngles = SCNVector3(-Float.pi / 3.2, Float.pi / 5.0, 0)
        root.addChildNode(sun)

        // Elevated isometric-feeling camera centered on room
        let camera = SCNNode()
        camera.camera = SCNCamera()
        camera.camera?.fieldOfView = 38
        camera.camera?.zNear = 0.1
        camera.camera?.zFar = 80
        let dist = max(w, l) * 1.48
        camera.position = SCNVector3(w * 0.5 + dist * 0.58, max(w, l) * 0.95, l * 0.5 + dist * 0.68)
        let target = SCNNode()
        target.position = SCNVector3(w * 0.5, 0.45, l * 0.5)
        root.addChildNode(target)
        let lookAt = SCNLookAtConstraint(target: target)
        lookAt.isGimbalLockEnabled = true
        camera.constraints = [lookAt]
        root.addChildNode(camera)

        return scene
    }

    private func uiColor(for category: FurnitureCategory) -> UIColor {
        switch category {
        case .seating: return UIColor(red: 0.788, green: 0.416, blue: 0.231, alpha: 1.0)
        case .tables: return UIColor(red: 0.76, green: 0.64, blue: 0.47, alpha: 1.0)
        case .storage: return UIColor(red: 0.36, green: 0.42, blue: 0.40, alpha: 1.0)
        case .lighting: return UIColor(red: 0.89, green: 0.69, blue: 0.22, alpha: 1.0)
        case .decor: return UIColor(red: 0.22, green: 0.52, blue: 0.37, alpha: 1.0)
        case .appliances: return UIColor(red: 0.58, green: 0.62, blue: 0.65, alpha: 1.0)
        case .bedding: return UIColor(red: 0.88, green: 0.85, blue: 0.80, alpha: 1.0)
        }
    }
}
