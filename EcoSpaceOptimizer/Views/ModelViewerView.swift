//
//  ModelViewerView.swift
//  EcoSpaceOptimizer
//
//  Clean SceneKit-backed 3D USDZ viewer with orbit/zoom and model metadata.
//

import SceneKit
import SwiftUI

struct ModelViewerView: View {
    let modelURL: URL?

    @State private var viewModel = ModelViewerViewModel()

    var body: some View {
        ZStack {
            AppTheme.canvas.ignoresSafeArea()

            if let scene = viewModel.loadedScene {
                SceneKitFileView(scene: scene, lightingEnabled: viewModel.lightingEnabled)
                    .ignoresSafeArea(edges: .bottom)
            } else if viewModel.isLoading {
                ProgressView("Loading 3D model...")
            } else if let error = viewModel.error {
                ErrorView(error: error) {
                    viewModel.resetError()
                    if let url = modelURL { viewModel.loadModel(from: url) }
                }
            } else {
                ContentUnavailableView(
                    "No USDZ Loaded",
                    systemImage: "cube.transparent",
                    description: Text("Export a room from the Studio to inspect its 3D USDZ archive.")
                )
            }

            if let info = viewModel.modelInfo {
                VStack {
                    Spacer()
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(info.name)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(AppTheme.ink)
                            if let d = info.dimensions {
                                Text(String(format: "%.1f × %.1f × %.1f m · %@", d.x, d.z, d.y, info.formattedFileSize))
                                    .font(.caption2.monospacedDigit())
                                    .foregroundStyle(AppTheme.inkSecondary)
                            }
                        }
                        Spacer()
                        Button {
                            viewModel.toggleLighting()
                        } label: {
                            Image(systemName: viewModel.lightingEnabled ? "sun.max.fill" : "moon.fill")
                                .frame(width: 38, height: 38)
                                .background(AppTheme.surfaceSubtle, in: Circle())
                        }
                        .accessibilityLabel(viewModel.lightingEnabled ? "Dim lighting" : "Brighten lighting")
                    }
                    .padding(12)
                    .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: AppTheme.Radius.md, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: AppTheme.Radius.md, style: .continuous).stroke(AppTheme.rule, lineWidth: 1))
                    .padding()
                }
            }
        }
        .navigationTitle("3D Model Viewer")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if let url = modelURL {
                viewModel.loadModel(from: url)
            }
        }
    }
}

private struct SceneKitFileView: UIViewRepresentable {
    let scene: SCNScene
    let lightingEnabled: Bool

    func makeUIView(context: Context) -> SCNView {
        let view = SCNView(frame: .zero)
        view.allowsCameraControl = true
        view.autoenablesDefaultLighting = lightingEnabled
        view.backgroundColor = UIColor(AppTheme.canvas)
        view.antialiasingMode = .multisampling4X
        view.scene = scene
        return view
    }

    func updateUIView(_ view: SCNView, context: Context) {
        view.autoenablesDefaultLighting = lightingEnabled
        view.backgroundColor = UIColor(AppTheme.canvas)
        view.scene = scene
    }
}
