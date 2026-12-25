//
//  FloorplanCanvasView.swift
//  EcoSpaceOptimizer
//
//  Interactive 2D architectural floorplan canvas with drafting grid, dimension
//  annotations, window daylight cones, door swing arcs, radiator markers,
//  collision highlights, and direct drag manipulation.
//

import SwiftUI

struct FloorplanCanvasView: View {
    let snapshot: RoomSnapshot
    let analysis: RoomAnalysis
    let unit: MeasurementUnit
    let selectedItemID: UUID?
    let interactive: Bool
    var showDimensions: Bool = true
    var onSelect: ((UUID?) -> Void)?
    var onDragStart: (() -> Void)?
    var onDragMove: ((UUID, SIMD3<Double>) -> Void)?
    var onDragEnd: (() -> Void)?

    @State private var draggedItemID: UUID?
    @State private var dragStartPosition: SIMD3<Double> = .zero

    private var collidingIDs: Set<UUID> {
        var ids = Set<UUID>()
        for pair in analysis.collisions {
            ids.insert(pair.firstID)
            ids.insert(pair.secondID)
        }
        return ids
    }

    var body: some View {
        GeometryReader { geo in
            let margin: CGFloat = showDimensions ? 34 : 16
            let availableW = max(60, geo.size.width - margin * 2)
            let availableH = max(60, geo.size.height - margin * 2)
            let scale = min(availableW / CGFloat(max(0.5, snapshot.dimensions.width)),
                            availableH / CGFloat(max(0.5, snapshot.dimensions.length)))
            let roomW = CGFloat(snapshot.dimensions.width) * scale
            let roomL = CGFloat(snapshot.dimensions.length) * scale
            let originX = (geo.size.width - roomW) / 2.0
            let originY = (geo.size.height - roomL) / 2.0 - (showDimensions ? 6 : 0)
            let roomOrigin = CGPoint(x: originX, y: originY)

            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: AppTheme.Radius.lg, style: .continuous)
                    .fill(AppTheme.floorplanPaper)
                    .overlay(
                        RoundedRectangle(cornerRadius: AppTheme.Radius.lg, style: .continuous)
                            .stroke(AppTheme.rule, lineWidth: 1)
                    )

                Canvas { context, _ in
                    let roomRect = CGRect(x: originX, y: originY, width: roomW, height: roomL)

                    // 1. Subtle drafting grid (0.5m minor, 1.0m major)
                    let step = 0.5
                    var x = 0.0
                    while x <= snapshot.dimensions.width + 0.001 {
                        let px = originX + CGFloat(x) * scale
                        let isMajor = abs(x.rounded() - x) < 0.01
                        var path = Path()
                        path.move(to: CGPoint(x: px, y: originY))
                        path.addLine(to: CGPoint(x: px, y: originY + roomL))
                        context.stroke(path, with: .color(isMajor ? AppTheme.gridLineMajor : AppTheme.gridLine), lineWidth: isMajor ? 0.9 : 0.5)
                        x += step
                    }
                    var z = 0.0
                    while z <= snapshot.dimensions.length + 0.001 {
                        let py = originY + CGFloat(z) * scale
                        let isMajor = abs(z.rounded() - z) < 0.01
                        var path = Path()
                        path.move(to: CGPoint(x: originX, y: py))
                        path.addLine(to: CGPoint(x: originX + roomW, y: py))
                        context.stroke(path, with: .color(isMajor ? AppTheme.gridLineMajor : AppTheme.gridLine), lineWidth: isMajor ? 0.9 : 0.5)
                        z += step
                    }

                    // 2. Daylight cones from windows
                    for feature in snapshot.roomFeatures where feature.type == .window {
                        let cone = daylightPolygon(for: feature, origin: roomOrigin, scale: scale, roomW: roomW, roomL: roomL)
                        context.fill(cone, with: .linearGradient(
                            Gradient(colors: [AppTheme.daylight.opacity(0.30), AppTheme.daylight.opacity(0.03)]),
                            startPoint: CGPoint(x: originX + CGFloat(feature.position.x) * scale, y: originY + CGFloat(feature.position.z) * scale),
                            endPoint: CGPoint(x: originX + roomW / 2, y: originY + roomL / 2)
                        ))
                    }

                    // 3. Structural walls
                    context.stroke(Path(roomRect), with: .color(AppTheme.ink), lineWidth: 4.5)

                    // 4. Architectural features (windows, doors, radiators, outlets)
                    for feature in snapshot.roomFeatures {
                        drawFeature(feature, context: &context, origin: roomOrigin, scale: scale, roomW: roomW, roomL: roomL)
                    }

                    // 5. Outer dimension labels (width on top, length rotated vertically on left)
                    if showDimensions {
                        let widthText = Text(unit.formatLength(snapshot.dimensions.width))
                            .font(.system(size: 10, weight: .semibold, design: .monospaced))
                            .foregroundStyle(AppTheme.inkSecondary)
                        context.draw(widthText, at: CGPoint(x: originX + roomW / 2, y: originY - 14), anchor: .center)

                        context.drawLayer { layer in
                            layer.translateBy(x: originX - 14, y: originY + roomL / 2)
                            layer.rotate(by: .degrees(-90))
                            let lengthText = Text(unit.formatLength(snapshot.dimensions.length))
                                .font(.system(size: 10, weight: .semibold, design: .monospaced))
                                .foregroundStyle(AppTheme.inkSecondary)
                            layer.draw(lengthText, at: .zero, anchor: .center)
                        }
                    }
                }
                .contentShape(Rectangle())
                .onTapGesture {
                    if interactive { onSelect?(nil) }
                }

                // 6. Interactive Furniture Overlays (rugs first so chairs/tables sit cleanly above)
                let sortedItems = snapshot.furnitureItems.sorted { $0.furnitureItem.dimensions.height < $1.furnitureItem.dimensions.height }
                ForEach(sortedItems) { placement in
                    let fw = max(24, CGFloat(placement.furnitureItem.dimensions.width) * scale)
                    let fl = max(22, CGFloat(placement.furnitureItem.dimensions.length) * scale)
                    let px = originX + CGFloat(placement.position.x) * scale
                    let py = originY + CGFloat(placement.position.z) * scale
                    let isSelected = selectedItemID == placement.id
                    let isColliding = collidingIDs.contains(placement.id)
                    let isWindowBlocker = analysis.windowBlockingItemIDs.contains(placement.id)
                    let isRadiatorBlocker = analysis.blockedRadiatorItemIDs.contains(placement.id)

                    FurniturePlanNode(
                        placement: placement,
                        width: fw,
                        height: fl,
                        isSelected: isSelected,
                        isColliding: isColliding,
                        hasWarning: isWindowBlocker || isRadiatorBlocker
                    )
                    .rotationEffect(.radians(placement.rotation))
                    .position(x: px, y: py)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(placement.furnitureItem.name)
                    .accessibilityValue(placement.isFixed ? "Locked" : "\(unit.formatLength(placement.position.x)) by \(unit.formatLength(placement.position.z))")
                    .gesture(
                        DragGesture(minimumDistance: interactive ? 4 : 9999)
                            .onChanged { value in
                                guard interactive, !placement.isFixed else { return }
                                if draggedItemID == nil {
                                    draggedItemID = placement.id
                                    dragStartPosition = placement.position
                                    onSelect?(placement.id)
                                    onDragStart?()
                                }
                                let nx = dragStartPosition.x + Double(value.translation.width / scale)
                                let nz = dragStartPosition.z + Double(value.translation.height / scale)
                                onDragMove?(placement.id, SIMD3<Double>(nx, 0, nz))
                            }
                            .onEnded { _ in
                                if draggedItemID != nil {
                                    draggedItemID = nil
                                    onDragEnd?()
                                }
                            }
                    )
                    .onTapGesture {
                        if interactive {
                            onSelect?(placement.id)
                        }
                    }
                }

                // 7. Compact architectural feature legend
                if showDimensions && !snapshot.roomFeatures.isEmpty {
                    HStack(spacing: 12) {
                        legendDot(color: AppTheme.daylight, label: "Window")
                        legendDot(color: AppTheme.blueprint, label: "Door / Outlet")
                        legendDot(color: AppTheme.terracotta, label: "Radiator")
                    }
                    .font(.system(size: 9.5, weight: .medium))
                    .foregroundStyle(AppTheme.inkSecondary)
                    .frame(maxWidth: .infinity)
                    .position(x: geo.size.width / 2, y: geo.size.height - 13)
                }
            }
        }
    }

    private func legendDot(color: Color, label: String) -> some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 6, height: 6)
            Text(label)
        }
    }

    private func daylightPolygon(for feature: RoomFeature, origin: CGPoint, scale: CGFloat, roomW: CGFloat, roomL: CGFloat) -> Path {
        let fx = origin.x + CGFloat(feature.position.x) * scale
        let fz = origin.y + CGFloat(feature.position.z) * scale
        let span = max(0.8, CGFloat(max(feature.dimensions.x, feature.dimensions.z))) * scale / 2.0
        var p = Path()

        let nearNorth = feature.position.z < 0.25
        let nearSouth = feature.position.z > snapshot.dimensions.length - 0.25
        let nearWest = feature.position.x < 0.25

        if nearNorth {
            let depth = min(roomL * 0.62, 2.3 * scale)
            p.move(to: CGPoint(x: fx - span, y: origin.y))
            p.addLine(to: CGPoint(x: fx + span, y: origin.y))
            p.addLine(to: CGPoint(x: min(origin.x + roomW, fx + span * 1.45), y: origin.y + depth))
            p.addLine(to: CGPoint(x: max(origin.x, fx - span * 1.45), y: origin.y + depth))
        } else if nearSouth {
            let depth = min(roomL * 0.62, 2.3 * scale)
            p.move(to: CGPoint(x: fx - span, y: origin.y + roomL))
            p.addLine(to: CGPoint(x: fx + span, y: origin.y + roomL))
            p.addLine(to: CGPoint(x: min(origin.x + roomW, fx + span * 1.45), y: origin.y + roomL - depth))
            p.addLine(to: CGPoint(x: max(origin.x, fx - span * 1.45), y: origin.y + roomL - depth))
        } else if nearWest {
            let depth = min(roomW * 0.62, 2.3 * scale)
            p.move(to: CGPoint(x: origin.x, y: fz - span))
            p.addLine(to: CGPoint(x: origin.x, y: fz + span))
            p.addLine(to: CGPoint(x: origin.x + depth, y: min(origin.y + roomL, fz + span * 1.45)))
            p.addLine(to: CGPoint(x: origin.x + depth, y: max(origin.y, fz - span * 1.45)))
        } else {
            let depth = min(roomW * 0.62, 2.3 * scale)
            p.move(to: CGPoint(x: origin.x + roomW, y: fz - span))
            p.addLine(to: CGPoint(x: origin.x + roomW, y: fz + span))
            p.addLine(to: CGPoint(x: origin.x + roomW - depth, y: min(origin.y + roomL, fz + span * 1.45)))
            p.addLine(to: CGPoint(x: origin.x + roomW - depth, y: max(origin.y, fz - span * 1.45)))
        }
        p.closeSubpath()
        return p
    }

    private func drawFeature(_ feature: RoomFeature, context: inout GraphicsContext, origin: CGPoint, scale: CGFloat, roomW: CGFloat, roomL: CGFloat) {
        let px = origin.x + CGFloat(feature.position.x) * scale
        let py = origin.y + CGFloat(feature.position.z) * scale
        let isHorizontal = feature.dimensions.x >= feature.dimensions.z

        switch feature.type {
        case .window:
            let w = isHorizontal ? CGFloat(feature.dimensions.x) * scale : 8
            let h = isHorizontal ? 8 : CGFloat(feature.dimensions.z) * scale
            let rect = CGRect(x: px - w / 2, y: py - h / 2, width: w, height: h)
            context.fill(Path(rect), with: .color(AppTheme.daylight))
            context.stroke(Path(rect), with: .color(AppTheme.ink), lineWidth: 1.5)

        case .door:
            let doorSpan = CGFloat(max(feature.dimensions.x, feature.dimensions.z)) * scale
            let rect = CGRect(x: px - doorSpan / 2, y: py - 5, width: doorSpan, height: 10)
            context.fill(Path(rect), with: .color(AppTheme.floorplanPaper))
            var arc = Path()
            let hinge = CGPoint(x: px - doorSpan / 2, y: py)
            arc.addArc(center: hinge, radius: doorSpan, startAngle: .degrees(270), endAngle: .degrees(360), clockwise: false)
            context.stroke(arc, with: .color(AppTheme.blueprint.opacity(0.65)), style: StrokeStyle(lineWidth: 1.4, dash: [4, 3]))
            var leaf = Path()
            leaf.move(to: hinge)
            leaf.addLine(to: CGPoint(x: hinge.x, y: hinge.y - doorSpan))
            context.stroke(leaf, with: .color(AppTheme.blueprint), lineWidth: 2.2)

        case .radiator:
            let rw = isHorizontal ? CGFloat(feature.dimensions.x) * scale : 10
            let rh = isHorizontal ? 10 : CGFloat(feature.dimensions.z) * scale
            let rect = CGRect(x: px - rw / 2, y: py - rh / 2, width: rw, height: rh)
            context.fill(Path(roundedRect: rect, cornerRadius: 3), with: .color(AppTheme.terracotta))

        case .outlet:
            let rect = CGRect(x: px - 5, y: py - 5, width: 10, height: 10)
            context.fill(Path(ellipseIn: rect), with: .color(AppTheme.blueprint))

        default:
            break
        }
    }
}

private struct FurniturePlanNode: View {
    let placement: FurniturePlacement
    let width: CGFloat
    let height: CGFloat
    let isSelected: Bool
    let isColliding: Bool
    let hasWarning: Bool

    private var isRug: Bool { placement.furnitureItem.dimensions.height < 0.05 }

    private var fillColor: Color {
        if isColliding { return AppTheme.terracottaSoft }
        if isRug { return AppTheme.sageSoft.opacity(0.5) }
        switch placement.furnitureItem.category {
        case .seating: return AppTheme.terracottaSoft
        case .tables: return AppTheme.surface
        case .storage: return AppTheme.surfaceSubtle
        case .lighting: return AppTheme.daylightSoft
        case .decor: return AppTheme.sageSoft
        case .appliances: return AppTheme.surfaceSubtle
        case .bedding: return AppTheme.surface
        }
    }

    private var strokeColor: Color {
        if isSelected { return AppTheme.sage }
        if isColliding || hasWarning { return AppTheme.terracotta }
        switch placement.furnitureItem.category {
        case .seating: return AppTheme.terracotta.opacity(0.85)
        case .decor: return AppTheme.sage.opacity(0.85)
        case .lighting: return AppTheme.daylight.opacity(0.95)
        default: return AppTheme.ink.opacity(0.55)
        }
    }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: isRug ? 4 : 7, style: .continuous)
                .fill(fillColor)
                .overlay(
                    RoundedRectangle(cornerRadius: isRug ? 4 : 7, style: .continuous)
                        .strokeBorder(
                            strokeColor,
                            style: StrokeStyle(
                                lineWidth: isSelected ? 2.5 : (isColliding ? 2.2 : 1.3),
                                dash: isRug ? [5, 3] : []
                            )
                        )
                )

            if !isRug {
                VStack(spacing: 1) {
                    Image(systemName: placement.isFixed ? "lock.fill" : placement.furnitureItem.category.iconName)
                        .font(.system(size: min(width, height) > 38 ? 11 : 9, weight: .semibold))
                        .foregroundStyle(isColliding || hasWarning ? AppTheme.terracotta : AppTheme.ink)
                    if width >= 40 && height >= 26 {
                        Text(shortName)
                            .font(.system(size: 8.5, weight: .semibold))
                            .foregroundStyle(AppTheme.ink)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                            .padding(.horizontal, 3)
                    }
                }
            } else {
                Text("Rug")
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(AppTheme.sage.opacity(0.75))
            }
        }
        .frame(width: width, height: height)
        .shadow(color: isSelected ? AppTheme.sage.opacity(0.25) : .clear, radius: 6, y: 2)
    }

    private var shortName: String {
        let words = placement.furnitureItem.name.split(separator: " ")
        if let last = words.last, words.count > 1, String(last).count >= 4 {
            return String(last)
        }
        return placement.furnitureItem.name
    }
}
