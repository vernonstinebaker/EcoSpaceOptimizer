//
//  StudioView.swift
//  EcoSpaceOptimizer
//
//  Primary signature screen: instant interactive 2D floorplan / 3D room viewer,
//  live spatial telemetry, vibe selector, and one-tap Optimize Space.
//

import SwiftUI
import UniformTypeIdentifiers

struct StudioView: View {
    @Environment(RoomStudioStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var viewMode: StudioViewMode = .floorplan2D
    @State private var showingProposals = false
    @State private var launchCompareProposal: OptimizationProposal?
    @State private var showingNewRoom = false
    @State private var showingImporter = false
    @State private var exportedURL: URL?
    @State private var showingExportShare = false
    @State private var hapticOptimizeCount = 0
    @State private var hapticEditCount = 0
    @State private var importError: String?

    enum StudioViewMode: String, CaseIterable, Identifiable {
        case floorplan2D = "2D"
        case model3D = "3D"
        var id: String { rawValue }
    }

    private var collidingIDs: Set<UUID> {
        var ids = Set<UUID>()
        for pair in store.currentAnalysis.collisions {
            ids.insert(pair.firstID)
            ids.insert(pair.secondID)
        }
        return ids
    }

    var body: some View {
        let analysis = store.currentAnalysis

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: AppTheme.Spacing.md) {
                    // Header: room title + specs + 2D/3D switch
                    headerBar

                    // 2D Floorplan or 3D SceneKit Viewport
                    viewportSection(analysis: analysis)

                    // Selected item quick action strip (or drag hint)
                    if let selected = store.selectedPlacement {
                        selectedItemBar(selected)
                    } else {
                        Text(viewMode == .floorplan2D
                             ? "Drag any piece to rearrange · Tap to rotate or lock"
                             : "Drag to orbit · Pinch to zoom · Two fingers to pan")
                            .font(.caption)
                            .foregroundStyle(AppTheme.inkSecondary)
                            .frame(maxWidth: .infinity, alignment: .center)
                    }

                    // Live spatial metrics strip
                    metricsStrip(analysis: analysis)

                    // Compact diagnostic finding strip
                    if let topFinding = analysis.findings.first {
                        findingBanner(topFinding)
                    }

                    // Vibe chips
                    vibeSelector

                    // Primary Optimize CTA (or Browse Catalog when room is empty)
                    if store.activeRoom.furnitureItems.isEmpty {
                        Button {
                            store.selectedTab = .catalog
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "plus.circle")
                                    .font(.body.weight(.semibold))
                                Text("Add Pieces from Catalog")
                                    .font(.headline)
                            }
                            .frame(maxWidth: .infinity)
                            .frame(minHeight: 52)
                            .background(AppTheme.sageButtonFill)
                            .foregroundStyle(.white)
                            .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.lg, style: .continuous))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Add Pieces from Catalog")
                    } else {
                        Button {
                            let proposals = store.runOptimization()
                            hapticOptimizeCount += 1
                            if !proposals.isEmpty {
                                showingProposals = true
                            }
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "wand.and.rays")
                                    .font(.body.weight(.semibold))
                                Text("Optimize Space")
                                    .font(.headline)
                            }
                            .frame(maxWidth: .infinity)
                            .frame(minHeight: 52)
                            .background(AppTheme.sageButtonFill)
                            .foregroundStyle(.white)
                            .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.lg, style: .continuous))
                        }
                        .buttonStyle(.plain)
                        .sensoryFeedback(.success, trigger: hapticOptimizeCount)
                        .accessibilityLabel("Optimize Space")
                        .accessibilityHint("Generates 3 optimized layouts using walkway flow, daylight, and vibe alignment")
                    }

                    if let optErr = store.optimizer.lastError {
                        Text(optErr)
                            .font(.caption)
                            .foregroundStyle(AppTheme.terracotta)
                    }
                }
                .padding(.horizontal, AppTheme.Spacing.lg)
                .padding(.top, AppTheme.Spacing.xs)
                .padding(.bottom, AppTheme.Spacing.xl)
            }
            .background(AppTheme.canvas)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    roomSwitcherMenu
                }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button {
                        store.undo()
                        hapticEditCount += 1
                    } label: {
                        Image(systemName: "arrow.uturn.backward")
                    }
                    .disabled(!store.canUndo)
                    .accessibilityLabel("Undo")

                    Button {
                        store.redo()
                        hapticEditCount += 1
                    } label: {
                        Image(systemName: "arrow.uturn.forward")
                    }
                    .disabled(!store.canRedo)
                    .accessibilityLabel("Redo")

                    Menu {
                        Button("New Custom Room", systemImage: "plus.rectangle") {
                            showingNewRoom = true
                        }
                        Button("Duplicate Room", systemImage: "plus.square.on.square") {
                            store.duplicateActiveRoom()
                        }
                        Divider()
                        Button("Import Room JSON", systemImage: "square.and.arrow.down") {
                            showingImporter = true
                        }
                        Button("Export Room JSON", systemImage: "doc.text") {
                            do {
                                exportedURL = try store.exportActiveRoomJSON()
                                showingExportShare = true
                            } catch {
                                importError = error.localizedDescription
                            }
                        }
                        Button("Export 3D USDZ", systemImage: "cube.transparent") {
                            do {
                                exportedURL = try store.exportActiveRoomUSDZ()
                                showingExportShare = true
                            } catch {
                                importError = error.localizedDescription
                            }
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                    .accessibilityLabel("Room actions")
                }
            }
            .sensoryFeedback(.impact(flexibility: .soft), trigger: hapticEditCount)
            .sheet(isPresented: $showingProposals) {
                OptimizationSheetView(proposals: store.proposals)
            }
            .sheet(item: $launchCompareProposal) { proposal in
                LayoutComparisonView(proposal: proposal, initialMode: launchCompareMode)
            }
            .onAppear {
                applyStudioLaunchRoute()
            }
            .sheet(isPresented: $showingNewRoom) {
                NewRoomSheet()
            }
            .sheet(isPresented: $showingExportShare) {
                if let url = exportedURL {
                    ExportPreviewSheet(fileURL: url, roomName: store.activeRoom.name)
                }
            }
            .fileImporter(
                isPresented: $showingImporter,
                allowedContentTypes: [.json],
                allowsMultipleSelection: false
            ) { result in
                do {
                    guard let url = try result.get().first else { return }
                    let secured = url.startAccessingSecurityScopedResource()
                    defer { if secured { url.stopAccessingSecurityScopedResource() } }
                    let data = try Data(contentsOf: url)
                    try store.importRoom(from: data)
                } catch {
                    importError = error.localizedDescription
                }
            }
            .alert("Import / Export Error", isPresented: Binding(get: { importError != nil }, set: { if !$0 { importError = nil } })) {
                Button("OK", role: .cancel) { importError = nil }
            } message: {
                Text(importError ?? "")
            }
            .safeAreaInset(edge: .bottom) {
                if let banner = store.bannerMessage {
                    Text(banner)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(AppTheme.sageButtonFill, in: Capsule())
                        .shadow(color: .black.opacity(0.18), radius: 8, y: 3)
                        .padding(.bottom, 6)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                        .task(id: banner) {
                            try? await Task.sleep(for: .seconds(2.2))
                            withAnimation { store.bannerMessage = nil }
                        }
                }
            }
        }
    }

    private var launchCompareMode: LayoutComparisonView.CompareMode {
        let args = ProcessInfo.processInfo.arguments
        if let idx = args.firstIndex(of: "--route"), idx + 1 < args.count, args[idx + 1] == "compare-split" {
            return .split
        }
        return .after
    }

    private func applyStudioLaunchRoute() {
        let args = ProcessInfo.processInfo.arguments
        guard let idx = args.firstIndex(of: "--route"), idx + 1 < args.count else { return }
        switch args[idx + 1] {
        case "studio-2d":
            viewMode = .floorplan2D
        case "studio-3d":
            viewMode = .model3D
        case "optimize":
            _ = store.runOptimization()
            showingProposals = true
        case "compare", "compare-split":
            let proposals = store.runOptimization()
            launchCompareProposal = proposals.first
        default:
            break
        }
    }

    private var roomSwitcherMenu: some View {
        Menu {
            Section("Rooms") {
                ForEach(store.savedRooms) { room in
                    Button {
                        store.selectRoom(room)
                    } label: {
                        HStack {
                            Text(room.name)
                            if room.id == store.activeRoom.id {
                                Image(systemName: "checkmark")
                            }
                        }
                    }
                }
            }
            Divider()
            Button("New Custom Room", systemImage: "plus") {
                showingNewRoom = true
            }
        } label: {
            HStack(spacing: 4) {
                Text("EcoSpace")
                    .font(.subheadline.weight(.semibold))
                Image(systemName: "chevron.down")
                    .font(.caption2.weight(.bold))
            }
            .foregroundStyle(AppTheme.sage)
        }
        .accessibilityLabel("Switch room")
    }

    private var headerBar: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 3) {
                Text(store.activeRoom.name)
                    .font(.title2.bold())
                    .foregroundStyle(AppTheme.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                Text("\(store.unit.formatLength(store.activeRoom.dimensions.width)) × \(store.unit.formatLength(store.activeRoom.dimensions.length))  ·  \(store.unit.formatArea(store.activeRoom.dimensions.area))")
                    .font(.caption.monospacedDigit())
                    .fontDesign(.monospaced)
                    .foregroundStyle(AppTheme.inkSecondary)
            }

            Spacer(minLength: 8)

            Picker("View mode", selection: $viewMode) {
                ForEach(StudioViewMode.allCases) { mode in
                    Text(mode.rawValue).tag(mode)
                }
            }
            .pickerStyle(.segmented)
            .frame(width: 96)
            .accessibilityLabel("Floorplan or 3D view")
        }
    }

    private func viewportSection(analysis: RoomAnalysis) -> some View {
        Group {
            if viewMode == .floorplan2D {
                FloorplanCanvasView(
                    snapshot: store.activeRoom,
                    analysis: analysis,
                    unit: store.unit,
                    selectedItemID: store.selectedItemID,
                    interactive: true,
                    onSelect: { store.selectedItemID = $0 },
                    onDragStart: { store.beginEditSnapshot() },
                    onDragMove: { id, pos in store.moveItem(id: id, to: pos) },
                    onDragEnd: { store.commitCurrentRoomState() }
                )
            } else {
                Room3DSceneView(
                    snapshot: store.activeRoom,
                    selectedItemID: store.selectedItemID,
                    collidingIDs: collidingIDs
                )
                .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.lg, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: AppTheme.Radius.lg, style: .continuous)
                        .stroke(AppTheme.rule, lineWidth: 1)
                )
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 310)
    }

    private func selectedItemBar(_ placement: FurniturePlacement) -> some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 1) {
                Text(placement.furnitureItem.name)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.ink)
                    .lineLimit(1)
                Text(store.unit.formatDimensions(
                    width: placement.furnitureItem.dimensions.width,
                    length: placement.furnitureItem.dimensions.length,
                    height: placement.furnitureItem.dimensions.height
                ))
                .font(.caption2.monospacedDigit())
                .foregroundStyle(AppTheme.inkSecondary)
            }

            Spacer()

            Button {
                store.rotateSelected(by: .pi / 2.0)
                hapticEditCount += 1
            } label: {
                Image(systemName: "rotate.right")
                    .frame(width: 34, height: 34)
                    .background(AppTheme.surfaceSubtle, in: Circle())
            }
            .disabled(placement.isFixed)
            .accessibilityLabel("Rotate 90 degrees")

            Button {
                store.toggleLockSelected()
                hapticEditCount += 1
            } label: {
                Image(systemName: placement.isFixed ? "lock.fill" : "lock.open")
                    .frame(width: 34, height: 34)
                    .background(placement.isFixed ? AppTheme.sageSoft : AppTheme.surfaceSubtle, in: Circle())
            }
            .accessibilityLabel(placement.isFixed ? "Unlock piece" : "Lock piece")

            Button(role: .destructive) {
                store.deleteSelected()
                hapticEditCount += 1
            } label: {
                Image(systemName: "trash")
                    .frame(width: 34, height: 34)
                    .background(AppTheme.terracottaSoft, in: Circle())
            }
            .accessibilityLabel("Remove piece")
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: AppTheme.Radius.md, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.Radius.md, style: .continuous)
                .stroke(AppTheme.rule, lineWidth: 1)
        )
    }

    private func metricsStrip(analysis: RoomAnalysis) -> some View {
        HStack(spacing: 10) {
            TelemetryPill(label: "SCORE", value: Int(analysis.overallScore.rounded()), color: AppTheme.scoreColor(for: analysis.overallScore))
            TelemetryPill(label: "FLOW", value: Int(analysis.walkwayScore.rounded()), color: AppTheme.scoreColor(for: analysis.walkwayScore))
            TelemetryPill(label: "LIGHT", value: Int(analysis.daylightScore.rounded()), color: AppTheme.scoreColor(for: analysis.daylightScore))
            TelemetryPill(label: "VIBE", value: Int(analysis.vibeScore.rounded()), color: AppTheme.scoreColor(for: analysis.vibeScore))
        }
    }

    private func findingBanner(_ finding: SpatialFinding) -> some View {
        let accent: Color = switch finding.severity {
        case .critical: AppTheme.terracotta
        case .warning: AppTheme.daylight
        case .positive: AppTheme.sage
        }
        let icon: String = switch finding.severity {
        case .critical: "exclamationmark.triangle.fill"
        case .warning: "sun.min.fill"
        case .positive: "checkmark.circle.fill"
        }

        return HStack(spacing: 10) {
            Image(systemName: icon)
                .foregroundStyle(accent)
            VStack(alignment: .leading, spacing: 1) {
                Text(finding.title)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.ink)
                Text(finding.detail)
                    .font(.caption)
                    .foregroundStyle(AppTheme.inkSecondary)
                    .lineLimit(2)
            }
            Spacer()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: AppTheme.Radius.md, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.Radius.md, style: .continuous)
                .stroke(accent.opacity(0.45), lineWidth: 1)
        )
    }

    private var vibeSelector: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(VibePreference.allCases) { vibe in
                    let selected = store.activeVibes.contains(vibe)
                    Button {
                        store.toggleVibe(vibe)
                        hapticEditCount += 1
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: vibe.symbolName)
                                .font(.caption2.weight(.semibold))
                            Text(vibe.rawValue)
                                .font(.caption.weight(.medium))
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(selected ? AppTheme.sageSoft : AppTheme.surface, in: Capsule())
                        .overlay(Capsule().stroke(selected ? AppTheme.sage : AppTheme.rule, lineWidth: 1))
                        .foregroundStyle(selected ? AppTheme.sage : AppTheme.ink)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(vibe.rawValue)
                    .accessibilityAddTraits(selected ? [.isSelected] : [])
                }
            }
        }
    }
}

private struct TelemetryPill: View {
    let label: String
    let value: Int
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.caption2.weight(.semibold))
                .tracking(0.6)
                .foregroundStyle(AppTheme.inkSecondary)
            Text("\(value)")
                .font(.title3.bold().monospacedDigit())
                .fontDesign(.monospaced)
                .foregroundStyle(color)
                .contentTransition(.numericText())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 11)
        .padding(.vertical, 10)
        .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: AppTheme.Radius.md, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.Radius.md, style: .continuous)
                .stroke(AppTheme.rule, lineWidth: 1)
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityValue("\(value) out of 100")
    }
}

struct NewRoomSheet: View {
    @Environment(RoomStudioStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    @State private var name = "New Room"
    @State private var width = 4.2
    @State private var length = 3.6
    @State private var height = 2.6
    @State private var addFeatures = true

    var body: some View {
        NavigationStack {
            Form {
                Section("Room Details") {
                    TextField("Room name", text: $name)
                    Toggle("Add default window & door", isOn: $addFeatures)
                }
                Section("Dimensions (meters)") {
                    Stepper(value: $width, in: 2.0...15.0, step: 0.2) {
                        LabeledContent("Width", value: String(format: "%.1f m", width))
                    }
                    Stepper(value: $length, in: 2.0...15.0, step: 0.2) {
                        LabeledContent("Length", value: String(format: "%.1f m", length))
                    }
                    Stepper(value: $height, in: 2.0...5.0, step: 0.1) {
                        LabeledContent("Ceiling", value: String(format: "%.1f m", height))
                    }
                }
            }
            .navigationTitle("New Custom Room")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") {
                        store.createRoom(name: name, width: width, length: length, height: height, includeWindowAndDoor: addFeatures)
                        dismiss()
                    }
                }
            }
        }
    }
}

struct ExportPreviewSheet: View {
    let fileURL: URL
    let roomName: String
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Image(systemName: fileURL.pathExtension.lowercased() == "usdz" ? "cube.transparent.fill" : "doc.text.fill")
                    .font(.system(size: 52))
                    .foregroundStyle(AppTheme.sage)

                Text(fileURL.lastPathComponent)
                    .font(.headline)
                    .multilineTextAlignment(.center)

                Text("Ready to share or save to Files.")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.inkSecondary)

                if fileURL.pathExtension.lowercased() == "usdz" {
                    NavigationLink("Inspect 3D USDZ") {
                        ModelViewerView(modelURL: fileURL)
                    }
                    .buttonStyle(.bordered)
                }

                ShareLink(item: fileURL) {
                    Label("Share \(fileURL.pathExtension.uppercased())", systemImage: "square.and.arrow.up")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .frame(minHeight: 48)
                }
                .buttonStyle(.borderedProminent)
                .tint(AppTheme.sage)
                .padding(.horizontal)

                Spacer()
            }
            .padding(.top, 36)
            .background(AppTheme.canvas)
            .navigationTitle("Export \(roomName)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
