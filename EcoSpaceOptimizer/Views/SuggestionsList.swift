//
//  SuggestionsList.swift
//  EcoSpaceOptimizer
//
//  Created by opencode on 2025-01-27.
//

import SwiftUI
import SwiftData

struct SuggestionsList: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var suggestions: [LayoutSuggestion]
    
    @State private var selectedSuggestion: LayoutSuggestion?
    
    var body: some View {
        NavigationStack {
            ZStack {
                if suggestions.isEmpty {
                    emptyStateView
                } else {
                    suggestionsListView
                }
            }
            .navigationTitle("Layout Suggestions")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: generateSampleSuggestions) {
                        Image(systemName: "plus.circle.fill")
                    }
                }
            }
            .sheet(item: $selectedSuggestion) { suggestion in
                SuggestionDetailView(suggestion: suggestion)
            }
        }
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 20) {
            Image(systemName: "lightbulb.max.fill")
                .font(.system(size: 60))
                .foregroundColor(.secondary.opacity(0.5))
            
            Text("No Suggestions Yet")
                .font(.title2)
                .fontWeight(.semibold)
            
            Text("Create or scan a room layout to get optimization suggestions")
                .font(.body)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
            
            Button(action: generateSampleSuggestions) {
                Text("Generate Sample Suggestions")
                    .fontWeight(.semibold)
                    .padding()
                    .background(Color.blue)
                    .foregroundColor(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }
            .padding(.top)
        }
        .padding()
    }
    
    private var suggestionsListView: some View {
        List {
            ForEach(suggestions.sorted(by: { $0.improvementPercentage > $1.improvementPercentage })) { suggestion in
                SuggestionRow(suggestion: suggestion)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        selectedSuggestion = suggestion
                    }
                    .swipeActions(edge: .trailing) {
                        Button(role: .destructive) {
                            deleteSuggestion(suggestion)
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }
                    }
            }
        }
        .listStyle(.insetGrouped)
    }
    
    private func generateSampleSuggestions() {
        // Create sample suggestions for demonstration
        let sampleSuggestions = [
            LayoutSuggestion(
                title: "Optimize Living Room Flow",
                description: "Rearrange furniture to improve traffic flow and create better conversation areas",
                beforeLayoutId: UUID(),
                afterLayoutId: UUID(),
                improvementMetrics: ImprovementMetrics(
                    spaceEfficiency: 85.0,
                    walkwayOptimization: 90.0,
                    vibeAlignment: 75.0,
                    energyEfficiency: 70.0,
                    costSavings: 25.0
                )
            ),
            LayoutSuggestion(
                title: "Maximize Bedroom Storage",
                description: "Reposition bed and add vertical storage solutions to increase usable space",
                beforeLayoutId: UUID(),
                afterLayoutId: UUID(),
                improvementMetrics: ImprovementMetrics(
                    spaceEfficiency: 92.0,
                    walkwayOptimization: 65.0,
                    vibeAlignment: 80.0,
                    energyEfficiency: 60.0,
                    costSavings: 15.0
                )
            ),
            LayoutSuggestion(
                title: "Kitchen Efficiency Boost",
                description: "Implement the kitchen work triangle principle for better workflow",
                beforeLayoutId: UUID(),
                afterLayoutId: UUID(),
                improvementMetrics: ImprovementMetrics(
                    spaceEfficiency: 78.0,
                    walkwayOptimization: 95.0,
                    vibeAlignment: 70.0,
                    energyEfficiency: 85.0,
                    costSavings: 35.0
                )
            )
        ]
        
        for suggestion in sampleSuggestions {
            modelContext.insert(suggestion)
        }
        
        try? modelContext.save()
    }
    
    private func deleteSuggestion(_ suggestion: LayoutSuggestion) {
        modelContext.delete(suggestion)
        try? modelContext.save()
    }
}

struct SuggestionRow: View {
    let suggestion: LayoutSuggestion
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(suggestion.title)
                    .font(.headline)
                    .foregroundColor(.primary)
                
                Spacer()
                
                Text("+\(Int(suggestion.improvementPercentage))%")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(.green)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.green.opacity(0.1))
                    .clipShape(Capsule())
            }
            
            Text(suggestion.suggestionDescription)
                .font(.subheadline)
                .foregroundColor(.secondary)
                .lineLimit(2)
            
            HStack {
                // Improvement metrics preview
                HStack(spacing: 12) {
                    MetricBadge(label: "Space", value: suggestion.improvementMetrics.spaceEfficiency)
                    MetricBadge(label: "Flow", value: suggestion.improvementMetrics.walkwayOptimization)
                    MetricBadge(label: "Vibe", value: suggestion.improvementMetrics.vibeAlignment)
                }
                
                Spacer()
                
                Text(suggestion.createdAt.formatted(.relative(presentation: .named)))
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}

struct MetricBadge: View {
    let label: String
    let value: Double
    
    var body: some View {
        VStack(spacing: 2) {
            Text(label)
                .font(.caption2)
                .foregroundColor(.secondary)
            Text("\(Int(value))")
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundColor(.primary)
        }
        .frame(width: 40)
    }
}

struct SuggestionDetailView: View {
    let suggestion: LayoutSuggestion
    @Environment(\.dismiss) private var dismiss
    @State private var showingComparison = false
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Header
                    VStack(alignment: .leading, spacing: 8) {
                        Text(suggestion.title)
                            .font(.title)
                            .fontWeight(.bold)
                        
                        Text("Improvement: +\(Int(suggestion.improvementPercentage))%")
                            .font(.title2)
                            .foregroundColor(.green)
                        
                        Text(suggestion.suggestionDescription)
                            .font(.body)
                            .foregroundColor(.secondary)
                    }
                    
                    // Metrics Overview
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Improvement Metrics")
                            .font(.headline)
                        
                        MetricGrid(metrics: suggestion.improvementMetrics)
                    }
                    
                    // Layout Previews
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Layout Comparison")
                            .font(.headline)
                        
                        Button(action: { showingComparison = true }) {
                            HStack(spacing: 20) {
                                LayoutPreviewCard(title: "Current Layout", color: .red.opacity(0.1))
                                Image(systemName: "arrow.right")
                                    .foregroundColor(.secondary)
                                LayoutPreviewCard(title: "Optimized Layout", color: .green.opacity(0.1))
                            }
                            .padding()
                            .background(Color.secondary.opacity(0.1))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                        .buttonStyle(.plain)
                    }
                    
                    // Action Buttons
                    VStack(spacing: 12) {
                        Button(action: {}) {
                            Text("Apply This Suggestion")
                                .fontWeight(.semibold)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.blue)
                                .foregroundColor(.white)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                        
                        Button(action: { showingComparison = true }) {
                            Text("View in AR")
                                .fontWeight(.semibold)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.secondary.opacity(0.1))
                                .foregroundColor(.primary)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                    }
                }
                .padding()
            }
            .navigationTitle("Suggestion Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
            .sheet(isPresented: $showingComparison) {
                LayoutComparisonView(suggestion: suggestion)
            }
        }
    }
}

struct MetricGrid: View {
    let metrics: ImprovementMetrics
    
    var body: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
            MetricCard(title: "Space Efficiency", value: metrics.spaceEfficiency, icon: "square.grid.3x3")
            MetricCard(title: "Walkway Optimization", value: metrics.walkwayOptimization, icon: "figure.walk")
            MetricCard(title: "Vibe Alignment", value: metrics.vibeAlignment, icon: "heart.fill")
            MetricCard(title: "Energy Efficiency", value: metrics.energyEfficiency, icon: "bolt.fill")
            MetricCard(title: "Cost Savings", value: metrics.costSavings, icon: "dollarsign.circle", isCurrency: true)
        }
    }
}

struct MetricCard: View {
    let title: String
    let value: Double
    let icon: String
    var isCurrency: Bool = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .foregroundColor(.blue)
                Spacer()
            }
            
            Text(title)
                .font(.subheadline)
                .foregroundColor(.secondary)
            
            Text(isCurrency ? "$\(Int(value))/year" : "\(Int(value))%")
                .font(.title3)
                .fontWeight(.semibold)
                .foregroundColor(.primary)
        }
        .padding()
        .background(Color.secondary.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

struct LayoutPreviewCard: View {
    let title: String
    let color: Color
    
    var body: some View {
        VStack {
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(color)
                    .frame(height: 120)
                
                Image(systemName: "square.grid.3x3.fill")
                    .font(.system(size: 40))
                    .foregroundColor(.secondary.opacity(0.5))
            }
            
            Text(title)
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .frame(width: 140)
    }
}

#Preview {
    SuggestionsList()
}