//
//  ARScannerView.swift
//  EcoSpaceOptimizer
//
//  Created by opencode on 2025-01-27.
//

import SwiftUI
import RealityKit
import ARKit

struct ARScannerView: View {
    @StateObject private var viewModel = ARScannerViewModel()

    var body: some View {
        ZStack {
            ARViewContainer(viewModel: viewModel)
                .edgesIgnoringSafeArea(.all)

            // Progress HUD overlay
            if viewModel.isScanning {
                VStack {
                    Spacer()
                    ProgressHUDView(progress: viewModel.scanProgress)
                        .padding(.bottom, 50)
                }
            }

            // Error state overlay
            if let error = viewModel.error {
                VStack {
                    Spacer()
                    ErrorView(error: error) {
                        viewModel.resetError()
                    }
                    .padding(.bottom, 50)
                }
            }

            // Control buttons
            VStack {
                HStack {
                    Spacer()
                    VStack(spacing: 16) {
                        if viewModel.isScanning {
                            Button(action: viewModel.stopScanning) {
                                Image(systemName: "stop.circle.fill")
                                    .font(.title)
                                    .foregroundColor(.white)
                                    .background(Color.red.opacity(0.8))
                                    .clipShape(Circle())
                                    .frame(width: 60, height: 60)
                            }
                        } else {
                            Button(action: viewModel.startScanning) {
                                Image(systemName: "camera.circle.fill")
                                    .font(.title)
                                    .foregroundColor(.white)
                                    .background(Color.blue.opacity(0.8))
                                    .clipShape(Circle())
                                    .frame(width: 60, height: 60)
                            }
                        }

                        if viewModel.canCaptureMesh {
                            Button(action: viewModel.captureMesh) {
                                Image(systemName: "square.and.arrow.down.fill")
                                    .font(.title2)
                                    .foregroundColor(.white)
                                    .background(Color.green.opacity(0.8))
                                    .clipShape(Circle())
                                    .frame(width: 50, height: 50)
                            }
                        }

                        // Furniture detection toggle
                        Button(action: viewModel.toggleFurnitureDetection) {
                            Image(systemName: viewModel.furnitureDetectionEnabled ? "eye.fill" : "eye.slash")
                                .font(.title2)
                                .foregroundColor(.white)
                                .background(viewModel.furnitureDetectionEnabled ? Color.purple.opacity(0.8) : Color.gray.opacity(0.8))
                                .clipShape(Circle())
                                .frame(width: 50, height: 50)
                        }
                    }
                    .padding(.trailing, 20)
                    .padding(.top, 50)
                }
                Spacer()

                // Detection status
                if viewModel.furnitureDetectionEnabled {
                    VStack(spacing: 8) {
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
                            Text("\(viewModel.detectedObjects.count) object(s) detected")
                                .font(.caption)
                                .foregroundColor(.white)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(Color.green.opacity(0.8))
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                        }
                    }
                    .padding(.bottom, 20)
                }
            }

            // Detected objects overlay
            if !viewModel.detectedObjects.isEmpty {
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
        // Update view if needed
    }
}

#Preview {
    ARScannerView()
}