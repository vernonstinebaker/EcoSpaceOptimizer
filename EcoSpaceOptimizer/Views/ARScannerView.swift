//
//  ARScannerView.swift
//  EcoSpaceOptimizer
//
//  Created by opencode on 2025-01-27.
//

import SwiftUI
import RealityKit
import ARKit

// MARK: - Labeled Button Component
struct LabeledControlButton: View {
    let icon: String
    let label: String
    let color: Color
    let size: CGFloat
    let action: () -> Void
    
    init(icon: String, label: String, color: Color = .gray, size: CGFloat = 50, action: @escaping () -> Void) {
        self.icon = icon
        self.label = label
        self.color = color
        self.size = size
        self.action = action
    }
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 2) {
                Image(systemName: icon)
                    .font(size >= 50 ? .title2 : .title3)
                    .foregroundColor(.white)
                    .frame(width: size, height: size)
                    .background(color.opacity(0.8))
                    .clipShape(Circle())
                
                Text(label)
                    .font(.system(size: 8, weight: .medium))
                    .foregroundColor(.white)
                    .shadow(color: .black, radius: 1, x: 0, y: 1)
            }
        }
    }
}

struct ARScannerView: View {
    @ObservedObject var viewModel: ARScannerViewModel

    var body: some View {
        ZStack {
            // AR View
            ARViewContainer(viewModel: viewModel)
                .edgesIgnoringSafeArea(.all)
                .gesture(
                    TapGesture()
                        .onEnded { _ in
                            viewModel.handlePlacementTap()
                        }
                )

            // Progress HUD overlay (scanning mode only)
            if viewModel.isInScanningMode && viewModel.isScanning {
                VStack {
                    Spacer()
                    ProgressHUDView(progress: viewModel.scanProgress)
                        .padding(.bottom, 10)
                    
                    if !viewModel.scanMessage.isEmpty {
                        Text(viewModel.scanMessage)
                            .font(.caption)
                            .foregroundColor(.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(Color.black.opacity(0.7))
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                            .padding(.bottom, 20)
                    }
                }
            }

            // Scan completed overlay
            if viewModel.scanCompleted {
                VStack {
                    Spacer()
                    VStack(spacing: 16) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 60))
                            .foregroundColor(.green)
                        
                        Text("Scan Complete!")
                            .font(.title)
                            .fontWeight(.bold)
                            .foregroundColor(.white)
                        
                        Text("Your room has been successfully scanned")
                            .font(.body)
                            .foregroundColor(.white.opacity(0.8))
                            .multilineTextAlignment(.center)
                        
                         HStack(spacing: 16) {
                             Button(action: { viewModel.resetScan() }) {
                                 Text("Scan Again")
                                     .fontWeight(.semibold)
                                     .padding(.horizontal, 20)
                                     .padding(.vertical, 10)
                                     .background(Color.blue)
                                     .foregroundColor(.white)
                                     .clipShape(RoundedRectangle(cornerRadius: 8))
                             }
                             
                             Button(action: { viewModel.captureMesh() }) {
                                 Text("Save Mesh")
                                     .fontWeight(.semibold)
                                     .padding(.horizontal, 20)
                                     .padding(.vertical, 10)
                                     .background(Color.green)
                                     .foregroundColor(.white)
                                     .clipShape(RoundedRectangle(cornerRadius: 8))
                             }
                         }
                    }
                    .padding(24)
                    .background(Color.black.opacity(0.8))
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .padding(.horizontal, 20)
                    .padding(.bottom, 50)
                }
            }

            // Control buttons
            VStack {
                HStack {
                    Spacer()
                    VStack(spacing: 12) {
                        // Mode toggle button
                        LabeledControlButton(
                            icon: viewModel.isInScanningMode ? "plus.circle.fill" : "camera.circle.fill",
                            label: viewModel.isInScanningMode ? "Place" : "Scan",
                            color: viewModel.isInScanningMode ? .orange : .blue,
                            size: 50,
                            action: { viewModel.toggleARMode() }
                        )

                        if viewModel.isInScanningMode {
                            // Scan/Stop button
                            if viewModel.isScanning {
                                LabeledControlButton(
                                    icon: "stop.circle.fill",
                                    label: "Stop",
                                    color: .red,
                                    size: 50,
                                    action: { viewModel.stopScanning() }
                                )
                            } else {
                                LabeledControlButton(
                                    icon: "camera.circle.fill",
                                    label: "Scan",
                                    color: .blue,
                                    size: 50,
                                    action: { viewModel.startScanning() }
                                )
                            }

                            // Save mesh button
                            if viewModel.canCaptureMesh || viewModel.scanCompleted {
                                LabeledControlButton(
                                    icon: "square.and.arrow.down.fill",
                                    label: "Save",
                                    color: .green,
                                    size: 44,
                                    action: { viewModel.captureMesh() }
                                )
                            }

                            // Furniture detection toggle
                            LabeledControlButton(
                                icon: viewModel.furnitureDetectionEnabled ? "eye.fill" : "eye.slash",
                                label: "Detect",
                                color: viewModel.furnitureDetectionEnabled ? .purple : .gray,
                                size: 44,
                                action: { viewModel.toggleFurnitureDetection() }
                            )
                           
                            // Mesh visualization toggle
                            LabeledControlButton(
                                icon: viewModel.showMeshVisualization ? "cube.fill" : "cube",
                                label: "Mesh",
                                color: viewModel.showMeshVisualization ? .cyan : .gray,
                                size: 44,
                                action: {
                                    viewModel.showMeshVisualization.toggle()
                                    viewModel.meshVisualizationMode = viewModel.showMeshVisualization ? .wireframe : .hidden
                                }
                            )

                            // Grid overlay toggle
                            LabeledControlButton(
                                icon: viewModel.showGridOverlay ? "grid" : "grid.circle",
                                label: "Grid",
                                color: viewModel.showGridOverlay ? .blue : .gray,
                                size: 44,
                                action: { viewModel.toggleGridOverlay() }
                            )
                        }
                    }
                    .padding(.trailing, 16)
                    .padding(.top, 60)
                }
                Spacer()

                // Detection status (scanning mode only)
                if viewModel.isInScanningMode && viewModel.furnitureDetectionEnabled {
                    VStack(alignment: .leading, spacing: 8) {
                        if viewModel.isDetectingFurniture {
                            Text("Detecting furniture...")
                                .font(.caption)
                                .foregroundColor(.white)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(Color.purple.opacity(0.8))
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                        }

                        if !viewModel.detectedObjects.isEmpty {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("\(viewModel.detectedObjects.count) object(s) detected")
                                    .font(.caption)
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(Color.green.opacity(0.8))
                                    .clipShape(RoundedRectangle(cornerRadius: 8))

                                ForEach(viewModel.detectedObjects.prefix(3)) { object in
                                    Text("\(object.displayName): \(String(format: "%.1f", object.confidence * 100))%")
                                        .font(.caption2)
                                        .foregroundColor(.white)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 2)
                                        .background(Color.blue.opacity(0.7))
                                        .clipShape(RoundedRectangle(cornerRadius: 6))
                                }
                            }
                        }

                        if viewModel.showMeshVisualization {
                            let meshStats = viewModel.meshStatistics
                            
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Mesh: \(meshStats.segments) segments")
                                    .font(.caption)
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 4)
                                    .background(Color.cyan.opacity(0.8))
                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                                
                                if meshStats.segments > 0 {
                                    Text("\(meshStats.vertices) verts, \(meshStats.faces) faces")
                                        .font(.caption2)
                                        .foregroundColor(.white.opacity(0.9))
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 2)
                                        .background(Color.cyan.opacity(0.6))
                                        .clipShape(RoundedRectangle(cornerRadius: 6))
                                }
                            }
                        }

                        if viewModel.showGridOverlay {
                            let planeStats = viewModel.planeStatistics
                            
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Grid: \(planeStats.total) planes")
                                    .font(.caption)
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 4)
                                    .background(Color.blue.opacity(0.8))
                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                                
                                if planeStats.total > 0 {
                                    Text("\(planeStats.horizontal) floor, \(planeStats.vertical) wall")
                                        .font(.caption2)
                                        .foregroundColor(.white.opacity(0.9))
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 2)
                                        .background(Color.blue.opacity(0.6))
                                        .clipShape(RoundedRectangle(cornerRadius: 6))
                                }
                            }
                        }
                    }
                    .padding(.bottom, 20)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.leading, 20)
                }

                // Placement mode status
                if viewModel.isInPlacementMode {
                    Text("Tap to place furniture")
                        .font(.caption)
                        .foregroundColor(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color.orange.opacity(0.8))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                        .padding(.bottom, 20)
                        .frame(maxWidth: .infinity, alignment: .center)
                }
            }

            // Detected objects overlay (scanning mode only)
            if viewModel.isInScanningMode && !viewModel.detectedObjects.isEmpty {
                GeometryReader { geometry in
                    DetectedObjectsOverlay(
                        detectedObjects: viewModel.detectedObjects,
                        viewSize: geometry.size
                    )
                }
            }
        }
        .onAppear {
            viewModel.requestCameraPermission()
        }
    }
}

struct ARViewContainer: UIViewRepresentable {
    @ObservedObject var viewModel: ARScannerViewModel
    
    func makeUIView(context: Context) -> ARView {
        let arView = ARView(frame: .zero)
        viewModel.setupARView(arView)
        return arView
    }

    func updateUIView(_ uiView: ARView, context: Context) {
        // No zoom updates needed
    }
}

#Preview {
    ARScannerView(viewModel: ARScannerViewModel())
}