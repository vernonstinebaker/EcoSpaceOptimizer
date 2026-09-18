//
//  LayoutComparisonView.swift
//  EcoSpaceOptimizer
//
//  Created by opencode on 2025-01-27.
//

import SwiftUI
import RealityKit

struct LayoutComparisonView: View {
    let suggestion: LayoutSuggestion
    @Environment(\.dismiss) private var dismiss
    
    @State private var beforeLayout: RoomLayout?
    @State private var afterLayout: RoomLayout?
    
    var body: some View {
        NavigationStack {
            ZStack {
                if let before = beforeLayout, let after = afterLayout {
                    comparisonView(before: before, after: after)
                } else {
                    ProgressView("Loading layouts...")
                }
            }
            .navigationTitle("Layout Comparison")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
            .onAppear {
                generateSampleLayouts()
            }
        }
    }
    
    private func comparisonView(before: RoomLayout, after: RoomLayout) -> some View {
        VStack(spacing: 0) {
            // Header
            VStack(spacing: 8) {
                Text(suggestion.title)
                    .font(.title2)
                    .fontWeight(.bold)
                
                Text("Improvement: +\(Int(suggestion.improvementPercentage))%")
                    .font(.title3)
                    .foregroundColor(.green)
            }
            .padding()
            
            // Side-by-side comparison
            HStack(spacing: 0) {
                // Before layout
                VStack {
                    Text("Current Layout")
                        .font(.headline)
                        .foregroundColor(.red)
                        .padding(.vertical, 8)
                    
                    LayoutPreview(layout: before)
                        .frame(maxWidth: .infinity)
                    
                    Text("Space Efficiency: \(Int(before.vibeScore))%")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity)
                
                Divider()
                
                // After layout
                VStack {
                    Text("Optimized Layout")
                        .font(.headline)
                        .foregroundColor(.green)
                        .padding(.vertical, 8)
                    
                    LayoutPreview(layout: after)
                        .frame(maxWidth: .infinity)
                    
                    Text("Space Efficiency: \(Int(after.vibeScore))%")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity)
            }
            
            // Metrics comparison
            VStack(alignment: .leading, spacing: 12) {
                Text("Key Improvements")
                    .font(.headline)
                    .padding(.horizontal)
                
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 16) {
                        MetricComparisonCard(
                            title: "Space Efficiency",
                            before: 65.0,
                            after: suggestion.improvementMetrics.spaceEfficiency,
                            icon: "square.grid.3x3"
                        )
                        MetricComparisonCard(
                            title: "Walkway Flow",
                            before: 60.0,
                            after: suggestion.improvementMetrics.walkwayOptimization,
                            icon: "figure.walk"
                        )
                        MetricComparisonCard(
                            title: "Vibe Alignment",
                            before: 55.0,
                            after: suggestion.improvementMetrics.vibeAlignment,
                            icon: "heart.fill"
                        )
                        MetricComparisonCard(
                            title: "Energy Efficiency",
                            before: 50.0,
                            after: suggestion.improvementMetrics.energyEfficiency,
                            icon: "bolt.fill"
                        )
                    }
                    .padding(.horizontal)
                }
            }
            .padding(.vertical)
            
            // Action buttons
            VStack(spacing: 12) {
                Button(action: {}) {
                    Text("Apply This Layout")
                        .fontWeight(.semibold)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.blue)
                        .foregroundColor(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                
                Button(action: {}) {
                    Text("View in Full AR")
                        .fontWeight(.semibold)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.secondary.opacity(0.1))
                        .foregroundColor(.primary)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
            }
            .padding()
        }
    }
    
    private func generateSampleLayouts() {
        // Create sample furniture items
        let sofa = FurnitureItem(
            name: "Sofa",
            category: .seating,
            dimensions: FurnitureDimensions(width: 2.0, length: 0.8, height: 0.8)
        )
        let coffeeTable = FurnitureItem(
            name: "Coffee Table",
            category: .tables,
            dimensions: FurnitureDimensions(width: 1.2, length: 0.6, height: 0.4)
        )
        let tvStand = FurnitureItem(
            name: "TV Stand",
            category: .storage,
            dimensions: FurnitureDimensions(width: 1.5, length: 0.4, height: 0.5)
        )
        
        // Before layout - suboptimal placement
        let beforePlacements = [
            FurniturePlacement(furnitureItem: sofa, position: SIMD3<Double>(1.0, 0.0, 1.5), rotation: 0.0),
            FurniturePlacement(furnitureItem: coffeeTable, position: SIMD3<Double>(1.0, 0.0, 0.5), rotation: 0.0),
            FurniturePlacement(furnitureItem: tvStand, position: SIMD3<Double>(0.0, 0.0, 0.0), rotation: 0.0)
        ]
        
        let beforeLayout = RoomLayout(
            name: "Current Layout",
            roomDimensions: RoomDimensions(width: 4.0, length: 4.0, height: 2.5),
            furnitureItems: beforePlacements,
            vibeScore: 65.0
        )
        
        // After layout - optimized placement
        let afterPlacements = [
            FurniturePlacement(furnitureItem: sofa, position: SIMD3<Double>(1.5, 0.0, 2.5), rotation: .pi/4),
            FurniturePlacement(furnitureItem: coffeeTable, position: SIMD3<Double>(1.5, 0.0, 1.5), rotation: .pi/4),
            FurniturePlacement(furnitureItem: tvStand, position: SIMD3<Double>(0.5, 0.0, 0.2), rotation: 0.0)
        ]
        
        let afterLayout = RoomLayout(
            name: "Optimized Layout",
            roomDimensions: RoomDimensions(width: 4.0, length: 4.0, height: 2.5),
            furnitureItems: afterPlacements,
            vibeScore: 85.0
        )
        
        self.beforeLayout = beforeLayout
        self.afterLayout = afterLayout
    }
}

struct LayoutPreview: View {
    let layout: RoomLayout
    
    var body: some View {
        RealityView { content in
            // Create room floor
            let floor = ModelEntity(mesh: .generatePlane(width: Float(layout.roomDimensions.width), depth: Float(layout.roomDimensions.length)))
            floor.model?.materials = [SimpleMaterial(color: .gray.withAlphaComponent(0.3), isMetallic: false)]
            content.add(floor)
            
            // Add furniture entities
            for placement in layout.furnitureItems {
                let entity = createFurnitureEntity(for: placement)
                content.add(entity)
            }
            
            // Add lighting
            let light = DirectionalLight()
            light.light.intensity = 1000
            light.position = SIMD3<Float>(0, 2, 2)
            light.look(at: SIMD3<Float>(0, 0, 0), from: light.position, relativeTo: nil)
            content.add(light)
            
            // Set camera
            let camera = PerspectiveCamera()
            camera.position = SIMD3<Float>(2, 3, 3)
            camera.look(at: SIMD3<Float>(0, 0, 0), from: camera.position, relativeTo: nil)
            content.add(camera)
        }
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.secondary.opacity(0.2), lineWidth: 1)
        )
    }
    
    private func createFurnitureEntity(for placement: FurniturePlacement) -> ModelEntity {
        let dimensions = placement.furnitureItem.dimensions
        
        // Create a simple box for now (will be replaced with actual 3D models later)
        let mesh = MeshResource.generateBox(
            width: Float(dimensions.width),
            height: Float(dimensions.height),
            depth: Float(dimensions.length)
        )
        
        let material = SimpleMaterial(color: getColorForCategory(placement.furnitureItem.category), isMetallic: false)
        let entity = ModelEntity(mesh: mesh, materials: [material])
        
        // Position and rotate
        entity.position = SIMD3<Float>(placement.position)
        entity.orientation = simd_quatf(angle: Float(placement.rotation), axis: SIMD3<Float>(0, 1, 0))
        
        return entity
    }
    
    private func getColorForCategory(_ category: FurnitureCategory) -> UIColor {
        switch category {
        case .seating: return .systemBlue
        case .tables: return .systemGreen
        case .storage: return .systemOrange
        case .lighting: return .systemYellow
        case .decor: return .systemPurple
        case .appliances: return .systemRed
        case .bedding: return .systemPink
        }
    }
}

struct MetricComparisonCard: View {
    let title: String
    let before: Double
    let after: Double
    let icon: String
    
    var improvement: Double {
        after - before
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .foregroundColor(.blue)
                Spacer()
                Text("+\(Int(improvement))")
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(.green)
            }
            
            Text(title)
                .font(.subheadline)
                .foregroundColor(.secondary)
            
            HStack(alignment: .bottom, spacing: 8) {
                VStack {
                    Text("\(Int(before))%")
                        .font(.title3)
                        .fontWeight(.semibold)
                        .foregroundColor(.secondary)
                    Text("Before")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Image(systemName: "arrow.right")
                    .foregroundColor(.secondary)
                
                VStack {
                    Text("\(Int(after))%")
                        .font(.title3)
                        .fontWeight(.semibold)
                        .foregroundColor(.green)
                    Text("After")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding()
        .background(Color.secondary.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .frame(width: 160)
    }
}

#Preview {
    let sampleSuggestion = LayoutSuggestion(
        title: "Optimize Living Room Flow",
        description: "Rearrange furniture to improve traffic flow",
        beforeLayoutId: UUID(),
        afterLayoutId: UUID(),
        improvementMetrics: ImprovementMetrics(
            spaceEfficiency: 85.0,
            walkwayOptimization: 90.0,
            vibeAlignment: 75.0,
            energyEfficiency: 70.0,
            costSavings: 25.0
        )
    )
    
    return LayoutComparisonView(suggestion: sampleSuggestion)
}