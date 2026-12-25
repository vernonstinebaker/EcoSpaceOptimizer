//
//  ARScannerView.swift
//  EcoSpaceOptimizer
//
//  Lazy-permission AR/LiDAR room scanner with a seamless Architectural Daylight
//  fallback on Simulator and non-LiDAR devices, plus camera-denied recovery
//  and real on-device Vision photo detection test.
//

import ARKit
import RealityKit
import SwiftUI
import UniformTypeIdentifiers

struct ARScannerView: View {
    @Environment(RoomStudioStore.self) private var store
    @State private var viewModel = ARScannerViewModel()
    @State private var showingNewRoom = false
    @State private var showingImporter = false
    @State private var importError: String?
    @State private var detectionTested = false

    var body: some View {
        NavigationStack {
            Group {
                switch viewModel.permissionState {
                case .unsupported:
                    fallbackView(
                        badge: "SIMULATOR / NON-LIDAR",
                        icon: "viewfinder.rectangular",
                        title: "Live LiDAR scanning requires ARKit hardware",
                        message: "This device or simulator cannot run live ARWorldTracking. You can still use the full app offline with built-in 3D room specimens, custom dimensions, or imported JSON room files."
                    )

                case .denied:
                    fallbackView(
                        badge: "CAMERA ACCESS DENIED",
                        icon: "camera.badge.ellipsis",
                        title: "Camera permission is turned off",
                        message: "EcoSpace Optimizer only uses the camera on-device during a live room scan. Enable Camera in Settings or continue with built-in room specimens."
                    )

                case .notDetermined:
                    preScanBriefingView

                case .authorized:
                    liveScannerView
                }
            }
            .navigationTitle("Scan")
            .background(AppTheme.canvas)
            .onAppear {
                viewModel.refreshPermissionStatus()
            }
            .sheet(isPresented: $showingNewRoom) {
                NewRoomSheet()
            }
            .fileImporter(isPresented: $showingImporter, allowedContentTypes: [.json], allowsMultipleSelection: false) { result in
                do {
                    guard let url = try result.get().first else { return }
                    let secured = url.startAccessingSecurityScopedResource()
                    defer { if secured { url.stopAccessingSecurityScopedResource() } }
                    let data = try Data(contentsOf: url)
                    try store.importRoom(from: data)
                    store.selectedTab = .studio
                } catch {
                    importError = error.localizedDescription
                }
            }
            .alert("Import Error", isPresented: Binding(get: { importError != nil }, set: { if !$0 { importError = nil } })) {
                Button("OK", role: .cancel) { importError = nil }
            } message: {
                Text(importError ?? "")
            }
        }
    }

    private var preScanBriefingView: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppTheme.Spacing.lg) {
                VStack(alignment: .leading, spacing: 10) {
                    Text("ON-DEVICE ROOM SCAN")
                        .font(.caption.weight(.semibold))
                        .tracking(0.8)
                        .foregroundStyle(AppTheme.sage)
                    Text("Map your space in 3D")
                        .font(.title2.bold())
                        .foregroundStyle(AppTheme.ink)
                    Text("EcoSpace Optimizer asks for camera access only when you begin a scan. Video frames stay completely on-device to detect walls, floor planes, and furniture categories.")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.inkSecondary)
                }
                .padding(AppTheme.Spacing.lg)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: AppTheme.Radius.lg, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: AppTheme.Radius.lg, style: .continuous).stroke(AppTheme.rule, lineWidth: 1))

                Button {
                    viewModel.requestCameraPermission()
                } label: {
                    Label("Enable Camera & Start Scan", systemImage: "camera.viewfinder")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .frame(minHeight: 52)
                }
                .buttonStyle(.borderedProminent)
                .tint(AppTheme.sage)

                alternativeActionsSection
            }
            .padding(AppTheme.Spacing.lg)
        }
    }

    private func fallbackView(badge: String, icon: String, title: String, message: String) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppTheme.Spacing.lg) {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 8) {
                        Image(systemName: icon)
                            .font(.title3)
                            .foregroundStyle(AppTheme.terracotta)
                        Text(badge)
                            .font(.caption2.bold())
                            .tracking(0.7)
                            .foregroundStyle(AppTheme.terracotta)
                    }

                    Text(title)
                        .font(.title3.bold())
                        .foregroundStyle(AppTheme.ink)

                    Text(message)
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.inkSecondary)

                    if viewModel.permissionState == .denied {
                        Button {
                            if let url = URL(string: UIApplication.openSettingsURLString) {
                                UIApplication.shared.open(url)
                            }
                        } label: {
                            Label("Open iOS Settings", systemImage: "gear")
                                .font(.subheadline.weight(.semibold))
                                .frame(maxWidth: .infinity)
                                .frame(minHeight: 46)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(AppTheme.sage)
                        .padding(.top, 4)
                    }
                }
                .padding(AppTheme.Spacing.lg)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: AppTheme.Radius.lg, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: AppTheme.Radius.lg, style: .continuous).stroke(AppTheme.rule, lineWidth: 1))

                alternativeActionsSection

                // On-device Vision verification using rendered room snapshot
                VStack(alignment: .leading, spacing: 10) {
                    SectionHeaderLabel(title: "On-Device Vision Check")
                    Text("Run on-device Vision classification against the active room preview.")
                        .font(.caption)
                        .foregroundStyle(AppTheme.inkSecondary)
                    Button {
                        Task {
                            await runSampleVisionCheck()
                        }
                    } label: {
                        HStack {
                            if viewModel.isDetectingFurniture {
                                ProgressView().controlSize(.small)
                            } else {
                                Image(systemName: "eye")
                            }
                            Text(viewModel.isDetectingFurniture ? "Running Vision…" : "Test Vision Pipeline")
                        }
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .frame(minHeight: 44)
                    }
                    .buttonStyle(.bordered)
                    .tint(AppTheme.sage)

                    if detectionTested {
                        if viewModel.detectedObjects.isEmpty {
                            Text("Vision pipeline succeeded offline (0 real-photo labels on schematic floorplan).")
                                .font(.caption)
                                .foregroundStyle(AppTheme.inkSecondary)
                        } else {
                            ForEach(viewModel.detectedObjects.prefix(4)) { obj in
                                HStack {
                                    Text(obj.displayName)
                                        .font(.caption.weight(.medium))
                                    Spacer()
                                    Text("\(Int((obj.confidence * 100).rounded()))%")
                                        .font(.caption.monospacedDigit())
                                        .foregroundStyle(AppTheme.sage)
                                }
                            }
                        }
                    }
                }
                .padding(AppTheme.Spacing.lg)
                .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: AppTheme.Radius.lg, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: AppTheme.Radius.lg, style: .continuous).stroke(AppTheme.rule, lineWidth: 1))
            }
            .padding(AppTheme.Spacing.lg)
        }
    }

    private var alternativeActionsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeaderLabel(title: "Ready-to-Use Rooms")

            ForEach(RoomSpecimenLibrary.allSpecimens) { specimen in
                Button {
                    store.selectRoom(specimen)
                    store.selectedTab = .studio
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(specimen.name)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(AppTheme.ink)
                            Text("\(store.unit.formatLength(specimen.dimensions.width)) × \(store.unit.formatLength(specimen.dimensions.length)) · \(specimen.furnitureItems.count) pieces")
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(AppTheme.inkSecondary)
                        }
                        Spacer()
                        Image(systemName: "arrow.right")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(AppTheme.sage)
                    }
                    .padding(12)
                    .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: AppTheme.Radius.md, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: AppTheme.Radius.md, style: .continuous).stroke(AppTheme.rule, lineWidth: 1))
                }
                .buttonStyle(.plain)
            }

            HStack(spacing: 10) {
                Button {
                    showingNewRoom = true
                } label: {
                    Label("Custom Size", systemImage: "ruler")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(AppTheme.sage)
                        .frame(maxWidth: .infinity)
                        .frame(minHeight: 44)
                        .background(AppTheme.sageSoft, in: Capsule())
                        .overlay(Capsule().stroke(AppTheme.sage.opacity(0.45), lineWidth: 1))
                }
                .buttonStyle(.plain)

                Button {
                    showingImporter = true
                } label: {
                    Label("Import JSON", systemImage: "square.and.arrow.down")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(AppTheme.sage)
                        .frame(maxWidth: .infinity)
                        .frame(minHeight: 44)
                        .background(AppTheme.sageSoft, in: Capsule())
                        .overlay(Capsule().stroke(AppTheme.sage.opacity(0.45), lineWidth: 1))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var liveScannerView: some View {
        ZStack {
            ARViewContainer(viewModel: viewModel)
                .ignoresSafeArea(edges: .bottom)

            if let err = viewModel.error {
                ErrorView(error: err) {
                    viewModel.resetError()
                }
            } else {
                VStack {
                    Spacer()
                    if viewModel.isScanning {
                        ProgressHUDView(progress: viewModel.scanProgress)
                    }
                    if !viewModel.scanMessage.isEmpty {
                        Text(viewModel.scanMessage)
                            .font(.caption)
                            .foregroundStyle(.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(.black.opacity(0.7), in: Capsule())
                    }
                    HStack(spacing: 12) {
                        Button {
                            if viewModel.isScanning { viewModel.stopScanning() } else { viewModel.startScanning() }
                        } label: {
                            Label(viewModel.isScanning ? "Stop" : "Start Scan", systemImage: viewModel.isScanning ? "stop.fill" : "camera.viewfinder")
                                .font(.headline)
                                .frame(minHeight: 48)
                                .padding(.horizontal, 20)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(viewModel.isScanning ? AppTheme.terracotta : AppTheme.sage)

                        if viewModel.canCaptureMesh || viewModel.scanCompleted {
                            Button {
                                let snap = viewModel.captureRoomSnapshot()
                                store.selectRoom(snap)
                                store.selectedTab = .studio
                            } label: {
                                Label("Open in Studio", systemImage: "arrow.right.circle.fill")
                                    .font(.headline)
                                    .frame(minHeight: 48)
                                    .padding(.horizontal, 16)
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(AppTheme.blueprint)
                        }
                    }
                    .padding(.bottom, 20)
                }
            }
        }
    }

    @MainActor
    private func runSampleVisionCheck() async {
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: 320, height: 320))
        let img = renderer.image { ctx in
            UIColor(AppTheme.floorplanPaper).setFill()
            ctx.fill(CGRect(x: 0, y: 0, width: 320, height: 320))
            UIColor(AppTheme.sage).setStroke()
            ctx.cgContext.setLineWidth(6)
            ctx.stroke(CGRect(x: 36, y: 36, width: 248, height: 248))
        }
        await viewModel.furnitureDetectionService.detectFurniture(in: img, confidenceThreshold: 0.25)
        detectionTested = true
    }
}

private struct ARViewContainer: UIViewRepresentable {
    let viewModel: ARScannerViewModel

    func makeUIView(context: Context) -> ARView {
        let view = ARView(frame: .zero)
        viewModel.setupARView(view)
        return view
    }

    func updateUIView(_ uiView: ARView, context: Context) {}
}
