//
//  ModelViewerView.swift
//  EcoSpaceOptimizer
//
//  Created by opencode on 2025-01-27.
//

import SwiftUI
import RealityKit

struct ModelViewerView: View {
    let modelURL: URL?

    @StateObject private var viewModel = ModelViewerViewModel()

    var body: some View {
        ZStack {
            RealityViewContainer(viewModel: viewModel)
                .edgesIgnoringSafeArea(.all)

            // Loading overlay
            if viewModel.isLoading {
                VStack {
                    ProgressView("Loading model...")
                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        .foregroundColor(.white)
                        .padding()
                        .background(Color.black.opacity(0.7))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
            }

            // Error overlay
            if let error = viewModel.error {
                VStack {
                    Spacer()
                    ErrorView(error: error) {
                        viewModel.resetError()
                    }
                    .padding(.bottom, 50)
                }
            }

            // Control overlay
            VStack {
                HStack {
                    Spacer()
                    VStack(spacing: 16) {
                        // Reset camera button
                        Button(action: viewModel.resetCamera) {
                            Image(systemName: "arrow.counterclockwise.circle.fill")
                                .font(.title2)
                                .foregroundColor(.white)
                                .background(Color.blue.opacity(0.8))
                                .clipShape(Circle())
                                .frame(width: 50, height: 50)
                        }

                        // Lighting toggle
                        Button(action: viewModel.toggleLighting) {
                            Image(systemName: viewModel.lightingEnabled ? "lightbulb.fill" : "lightbulb")
                                .font(.title2)
                                .foregroundColor(.white)
                                .background(Color.yellow.opacity(0.8))
                                .clipShape(Circle())
                                .frame(width: 50, height: 50)
                        }
                    }
                    .padding(.trailing, 20)
                    .padding(.top, 50)
                }
                Spacer()

                // Model info display
                if let info = viewModel.modelInfo {
                    VStack(spacing: 8) {
                        Text(info.name)
                            .font(.headline)
                            .foregroundColor(.white)

                        HStack(spacing: 16) {
                            Text("Size: \(info.formattedFileSize)")
                                .font(.caption)
                                .foregroundColor(.white.opacity(0.8))

                            if let dimensions = info.dimensions {
                                Text("Dimensions: \(String(format: "%.2f × %.2f × %.2f", dimensions.x, dimensions.y, dimensions.z))")
                                    .font(.caption)
                                    .foregroundColor(.white.opacity(0.8))
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(Color.black.opacity(0.7))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .padding(.bottom, 20)
                }
            }
        }
        .onAppear {
            if let url = modelURL {
                viewModel.loadModel(from: url)
            }
        }
        .navigationTitle("3D Model Viewer")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct RealityViewContainer: UIViewRepresentable {
    @ObservedObject var viewModel: ModelViewerViewModel

    func makeUIView(context: Context) -> ARView {
        let arView = ARView(frame: .zero)
        viewModel.setupRealityView(arView)
        return arView
    }

    func updateUIView(_ uiView: ARView, context: Context) {
        // Update view if needed
    }
}

#Preview {
    NavigationStack {
        ModelViewerView(modelURL: nil)
    }
}