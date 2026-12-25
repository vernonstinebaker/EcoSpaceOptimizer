//
//  Room3DSceneView.swift
//  EcoSpaceOptimizer
//
//  Interactive SceneKit 3D architectural room viewer with warm daylight,
//  floor sunlight projection, cutaway forest-sage walls, and multi-part
//  miniature furniture geometry. Renders crisply on Simulator and devices.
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
        view.antialiasingMode = .multisampling2X
        view.preferredFramesPerSecond = 60
        view.backgroundColor = UIColor(AppTheme.canvas)
        let (scene, camera) = buildScene(for: snapshot)
        view.scene = scene
        view.pointOfView = camera
        context.coordinator.lastSnapshot = snapshot
        return view
    }

    func updateUIView(_ view: SCNView, context: Context) {
        view.backgroundColor = UIColor(AppTheme.canvas)
        if context.coordinator.lastSnapshot != snapshot ||
            context.coordinator.lastSelected != selectedItemID ||
            context.coordinator.lastColliding != collidingIDs {
            context.coordinator.lastSnapshot = snapshot
            context.coordinator.lastSelected = selectedItemID
            context.coordinator.lastColliding = collidingIDs
            let (scene, camera) = buildScene(for: snapshot)
            view.scene = scene
            view.pointOfView = camera
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    final class Coordinator {
        var lastSnapshot: RoomSnapshot?
        var lastSelected: UUID?
        var lastColliding: Set<UUID> = []
    }

    private func buildScene(for room: RoomSnapshot) -> (SCNScene, SCNNode) {
        let scene = SCNScene()
        let root = scene.rootNode

        let w = Float(room.dimensions.width)
        let l = Float(room.dimensions.length)
        let h = Float(room.dimensions.height)

        // Floor slab
        let floorGeom = SCNBox(width: CGFloat(w), height: 0.08, length: CGFloat(l), chamferRadius: 0)
        let floorMat = SCNMaterial()
        floorMat.diffuse.contents = UIColor(red: 0.945, green: 0.925, blue: 0.880, alpha: 1.0)
        floorMat.roughness.contents = 0.88
        floorGeom.materials = [floorMat]
        let floorNode = SCNNode(geometry: floorGeom)
        floorNode.position = SCNVector3(w / 2, -0.04, l / 2)
        root.addChildNode(floorNode)

        // Base plinth beneath slab
        let baseGeom = SCNBox(width: CGFloat(w + 0.06), height: 0.06, length: CGFloat(l + 0.06), chamferRadius: 0)
        let baseMat = SCNMaterial()
        baseMat.diffuse.contents = UIColor(red: 0.12, green: 0.21, blue: 0.16, alpha: 1.0)
        baseGeom.materials = [baseMat]
        let baseNode = SCNNode(geometry: baseGeom)
        baseNode.position = SCNVector3(w / 2, -0.11, l / 2)
        root.addChildNode(baseNode)

        // Cutaway North & West architectural walls
        let backWallMat = SCNMaterial()
        backWallMat.diffuse.contents = UIColor(red: 0.18, green: 0.39, blue: 0.30, alpha: 1.0)
        backWallMat.roughness.contents = 0.92

        let sideWallMat = SCNMaterial()
        sideWallMat.diffuse.contents = UIColor(red: 0.13, green: 0.30, blue: 0.22, alpha: 1.0)
        sideWallMat.roughness.contents = 0.92

        let northWall = SCNBox(width: CGFloat(w), height: CGFloat(h * 0.80), length: 0.08, chamferRadius: 0)
        northWall.materials = [backWallMat]
        let northNode = SCNNode(geometry: northWall)
        northNode.position = SCNVector3(w / 2, h * 0.40, -0.04)
        root.addChildNode(northNode)

        let westWall = SCNBox(width: 0.08, height: CGFloat(h * 0.80), length: CGFloat(l), chamferRadius: 0)
        westWall.materials = [sideWallMat]
        let westNode = SCNNode(geometry: westWall)
        westNode.position = SCNVector3(-0.04, h * 0.40, l / 2)
        root.addChildNode(westNode)

        // Room features + warm daylight floor projection
        for feature in room.roomFeatures {
            let fMat = SCNMaterial()
            let fw = CGFloat(max(0.06, feature.dimensions.x))
            let fh = CGFloat(max(0.12, feature.dimensions.y))
            let fd = CGFloat(max(0.06, feature.dimensions.z))

            switch feature.type {
            case .window:
                fMat.diffuse.contents = UIColor(red: 0.99, green: 0.89, blue: 0.58, alpha: 0.96)
                fMat.emission.contents = UIColor(red: 0.95, green: 0.78, blue: 0.36, alpha: 0.36)
                // Soft sunlight patch projected on the floor
                let patch = SCNBox(width: fw * 1.15, height: 0.006, length: CGFloat(min(l * 0.58, 2.3)), chamferRadius: 0)
                let pMat = SCNMaterial()
                pMat.diffuse.contents = UIColor(red: 0.97, green: 0.84, blue: 0.45, alpha: 0.24)
                pMat.lightingModel = .constant
                patch.materials = [pMat]
                let patchNode = SCNNode(geometry: patch)
                let pz = feature.position.z < 0.25 ? Float(min(Double(l) * 0.58, 2.3)) / 2.0 : Float(feature.position.z)
                patchNode.position = SCNVector3(Float(feature.position.x), 0.004, pz)
                root.addChildNode(patchNode)
            case .door:
                fMat.diffuse.contents = UIColor(red: 0.27, green: 0.45, blue: 0.63, alpha: 0.85)
            case .radiator:
                fMat.diffuse.contents = UIColor(red: 0.79, green: 0.42, blue: 0.23, alpha: 1.0)
            case .outlet:
                fMat.diffuse.contents = UIColor(red: 0.35, green: 0.46, blue: 0.60, alpha: 1.0)
            default:
                continue
            }

            let box = SCNBox(width: fw, height: fh, length: fd, chamferRadius: 0.01)
            box.materials = [fMat]
            let node = SCNNode(geometry: box)
            let fy = feature.type == .window ? Float(h * 0.46) : Float(fh / 2)
            node.position = SCNVector3(Float(feature.position.x), fy, Float(feature.position.z))
            root.addChildNode(node)
        }

        // Multi-part architectural furniture nodes
        for placement in room.furnitureItems {
            let itemNode = makeFurnitureNode(for: placement)
            itemNode.position = SCNVector3(Float(placement.position.x), 0, Float(placement.position.z))
            itemNode.eulerAngles = SCNVector3(0, Float(-placement.rotation), 0)
            root.addChildNode(itemNode)
        }

        // Warm architectural lighting
        let ambient = SCNNode()
        ambient.light = SCNLight()
        ambient.light?.type = .ambient
        ambient.light?.intensity = 640
        ambient.light?.color = UIColor(red: 1.0, green: 0.97, blue: 0.92, alpha: 1.0)
        root.addChildNode(ambient)

        let sun = SCNNode()
        sun.light = SCNLight()
        sun.light?.type = .directional
        sun.light?.intensity = 920
        sun.light?.color = UIColor(red: 1.0, green: 0.95, blue: 0.84, alpha: 1.0)
        sun.light?.castsShadow = true
        sun.light?.shadowMode = .deferred
        sun.light?.shadowColor = UIColor.black.withAlphaComponent(0.20)
        sun.eulerAngles = SCNVector3(-Float.pi / 3.1, Float.pi / 5.0, 0)
        root.addChildNode(sun)

        // Elevated isometric-feeling camera
        let camera = SCNNode()
        camera.camera = SCNCamera()
        camera.camera?.fieldOfView = 36
        camera.camera?.zNear = 0.1
        camera.camera?.zFar = 80
        let dist = max(w, l) * 1.82
        camera.position = SCNVector3(w * 0.5 + dist * 0.56, max(w, l) * 1.12, l * 0.5 + dist * 0.68)
        let target = SCNNode()
        target.position = SCNVector3(w * 0.5, 0.42, l * 0.5)
        root.addChildNode(target)
        let lookAt = SCNLookAtConstraint(target: target)
        lookAt.isGimbalLockEnabled = true
        camera.constraints = [lookAt]
        root.addChildNode(camera)

        return (scene, camera)
    }

    private func makeFurnitureNode(for placement: FurniturePlacement) -> SCNNode {
        let parent = SCNNode()
        let d = placement.furnitureItem.dimensions
        let w = CGFloat(max(0.10, d.width))
        let h = CGFloat(max(0.02, d.height))
        let l = CGFloat(max(0.10, d.length))

        let baseColor: UIColor
        if collidingIDs.contains(placement.id) {
            baseColor = UIColor(red: 0.86, green: 0.28, blue: 0.20, alpha: 1.0)
        } else if selectedItemID == placement.id {
            baseColor = UIColor(red: 0.22, green: 0.60, blue: 0.43, alpha: 1.0)
        } else {
            baseColor = uiColor(for: placement.furnitureItem.category)
        }

        let mat = SCNMaterial()
        mat.diffuse.contents = baseColor
        mat.roughness.contents = 0.78

        let legMat = SCNMaterial()
        legMat.diffuse.contents = UIColor(red: 0.28, green: 0.24, blue: 0.20, alpha: 1.0)

        switch placement.furnitureItem.category {
        case .seating:
            // Seat base + backrest + two arms
            let seatH = h * 0.50
            let seat = SCNBox(width: w, height: seatH, length: l, chamferRadius: 0.03)
            seat.materials = [mat]
            let seatNode = SCNNode(geometry: seat)
            seatNode.position = SCNVector3(0, Float(seatH / 2), 0)
            parent.addChildNode(seatNode)

            let back = SCNBox(width: w, height: h * 0.56, length: l * 0.22, chamferRadius: 0.03)
            back.materials = [mat]
            let backNode = SCNNode(geometry: back)
            backNode.position = SCNVector3(0, Float(h * 0.72), Float(-l * 0.39))
            parent.addChildNode(backNode)

            let armW = min(w * 0.14, 0.14)
            for sign in [-1.0, 1.0] {
                let arm = SCNBox(width: armW, height: h * 0.66, length: l * 0.96, chamferRadius: 0.025)
                arm.materials = [mat]
                let armNode = SCNNode(geometry: arm)
                armNode.position = SCNVector3(Float(sign * (Double(w / 2) - Double(armW / 2))), Float(h * 0.33), 0)
                parent.addChildNode(armNode)
            }

        case .tables:
            // Tabletop + 4 slim legs
            let topH: CGFloat = 0.05
            let top = SCNBox(width: w, height: topH, length: l, chamferRadius: 0.015)
            top.materials = [mat]
            let topNode = SCNNode(geometry: top)
            topNode.position = SCNVector3(0, Float(h - topH / 2), 0)
            parent.addChildNode(topNode)

            let legH = max(0.05, h - topH)
            let legR: CGFloat = 0.025
            for sx in [-1.0, 1.0] {
                for sz in [-1.0, 1.0] {
                    let leg = SCNCylinder(radius: legR, height: legH)
                    leg.materials = [legMat]
                    let legNode = SCNNode(geometry: leg)
                    legNode.position = SCNVector3(
                        Float(sx * Double(w / 2 - 0.07)),
                        Float(legH / 2),
                        Float(sz * Double(l / 2 - 0.07))
                    )
                    parent.addChildNode(legNode)
                }
            }

        case .lighting:
            // Slim base + pole + glowing warm shade
            let base = SCNCylinder(radius: w * 0.38, height: 0.04)
            base.materials = [legMat]
            let baseNode = SCNNode(geometry: base)
            baseNode.position = SCNVector3(0, 0.02, 0)
            parent.addChildNode(baseNode)

            let pole = SCNCylinder(radius: 0.02, height: h * 0.85)
            pole.materials = [legMat]
            let poleNode = SCNNode(geometry: pole)
            poleNode.position = SCNVector3(0, Float(h * 0.43), 0)
            parent.addChildNode(poleNode)

            let shade = SCNCylinder(radius: w * 0.46, height: min(0.32, h * 0.24))
            let shadeMat = SCNMaterial()
            shadeMat.diffuse.contents = baseColor
            shadeMat.emission.contents = UIColor(red: 0.96, green: 0.78, blue: 0.32, alpha: 0.45)
            shade.materials = [shadeMat]
            let shadeNode = SCNNode(geometry: shade)
            shadeNode.position = SCNVector3(0, Float(h * 0.88), 0)
            parent.addChildNode(shadeNode)

        case .decor:
            if h < 0.05 {
                // Flat woven rug
                let rug = SCNBox(width: w, height: 0.016, length: l, chamferRadius: 0.008)
                let rugMat = SCNMaterial()
                rugMat.diffuse.contents = UIColor(red: 0.84, green: 0.89, blue: 0.85, alpha: 1.0)
                rug.materials = [rugMat]
                let rugNode = SCNNode(geometry: rug)
                rugNode.position = SCNVector3(0, 0.008, 0)
                parent.addChildNode(rugNode)
            } else {
                // Terracotta pot + rounded sage foliage crown
                let potH = min(0.38, h * 0.36)
                let pot = SCNCylinder(radius: min(w, l) * 0.34, height: potH)
                let potMat = SCNMaterial()
                potMat.diffuse.contents = UIColor(red: 0.76, green: 0.42, blue: 0.26, alpha: 1.0)
                pot.materials = [potMat]
                let potNode = SCNNode(geometry: pot)
                potNode.position = SCNVector3(0, Float(potH / 2), 0)
                parent.addChildNode(potNode)

                let crown = SCNSphere(radius: min(w, l) * 0.48)
                crown.materials = [mat]
                let crownNode = SCNNode(geometry: crown)
                crownNode.scale = SCNVector3(1.0, Float(max(1.0, (h - potH * 0.6) / max(0.2, min(w, l)))), 1.0)
                crownNode.position = SCNVector3(0, Float(potH + (h - potH) * 0.44), 0)
                parent.addChildNode(crownNode)
            }

        default:
            // Storage / Bedding / Appliances with refined chamfer
            let body = SCNBox(width: w, height: h, length: l, chamferRadius: 0.025)
            body.materials = [mat]
            let node = SCNNode(geometry: body)
            node.position = SCNVector3(0, Float(h / 2), 0)
            parent.addChildNode(node)

            if placement.furnitureItem.category == .storage && h >= 1.1 {
                // Subtle shelf grooves for architectural scale
                let shelfMat = SCNMaterial()
                shelfMat.diffuse.contents = UIColor(red: 0.22, green: 0.26, blue: 0.25, alpha: 1.0)
                for frac in [0.25, 0.5, 0.75] {
                    let line = SCNBox(width: w * 0.94, height: 0.025, length: l + 0.015, chamferRadius: 0)
                    line.materials = [shelfMat]
                    let ln = SCNNode(geometry: line)
                    ln.position = SCNVector3(0, Float(h * frac), 0)
                    parent.addChildNode(ln)
                }
            }
        }

        return parent
    }

    private func uiColor(for category: FurnitureCategory) -> UIColor {
        switch category {
        case .seating: return UIColor(red: 0.788, green: 0.416, blue: 0.231, alpha: 1.0)
        case .tables: return UIColor(red: 0.76, green: 0.64, blue: 0.47, alpha: 1.0)
        case .storage: return UIColor(red: 0.36, green: 0.42, blue: 0.40, alpha: 1.0)
        case .lighting: return UIColor(red: 0.91, green: 0.72, blue: 0.24, alpha: 1.0)
        case .decor: return UIColor(red: 0.20, green: 0.50, blue: 0.36, alpha: 1.0)
        case .appliances: return UIColor(red: 0.58, green: 0.62, blue: 0.65, alpha: 1.0)
        case .bedding: return UIColor(red: 0.88, green: 0.85, blue: 0.80, alpha: 1.0)
        }
    }
}
