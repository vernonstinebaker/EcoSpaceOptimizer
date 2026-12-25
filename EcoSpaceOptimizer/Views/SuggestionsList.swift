//
//  SuggestionsList.swift
//  EcoSpaceOptimizer
//
//  Displays real SwiftData-persisted LayoutSuggestion records with
//  before/after snapshot comparison decoded from saved JSON.
//

import SwiftData
import SwiftUI

struct SuggestionsList: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(RoomStudioStore.self) private var store
    @Query(sort: \LayoutSuggestion.createdAt, order: .reverse) private var suggestions: [LayoutSuggestion]

    @State private var selectedProposal: OptimizationProposal?

    var body: some View {
        Group {
            if suggestions.isEmpty {
                ContentUnavailableView(
                    "No Saved Proposals",
                    systemImage: "bookmark",
                    description: Text("Optimize a room in Studio and save a proposal to compare it later.")
                )
            } else {
                List {
                    ForEach(suggestions) { suggestion in
                        Button {
                            if let proposal = decodeProposal(from: suggestion) {
                                selectedProposal = proposal
                            }
                        } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Text(suggestion.title)
                                        .font(.headline)
                                        .foregroundStyle(AppTheme.ink)
                                    Spacer()
                                    Text("\(Int(suggestion.improvementPercentage.rounded()))")
                                        .font(.subheadline.bold().monospacedDigit())
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 3)
                                        .background(AppTheme.sageSoft, in: Capsule())
                                        .foregroundStyle(AppTheme.sage)
                                }
                                Text(suggestion.suggestionDescription)
                                    .font(.caption)
                                    .foregroundStyle(AppTheme.inkSecondary)
                                    .lineLimit(2)
                                Text(suggestion.createdAt.formatted(.relative(presentation: .named)))
                                    .font(.caption2)
                                    .foregroundStyle(AppTheme.inkSecondary)
                            }
                            .padding(.vertical, 4)
                        }
                        .swipeActions(edge: .trailing) {
                            Button(role: .destructive) {
                                modelContext.delete(suggestion)
                                try? modelContext.save()
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                    }
                }
                .listStyle(.insetGrouped)
            }
        }
        .background(AppTheme.canvas)
        .navigationTitle("Saved Proposals")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $selectedProposal) { proposal in
            LayoutComparisonView(proposal: proposal)
        }
    }

    private func decodeProposal(from suggestion: LayoutSuggestion) -> OptimizationProposal? {
        guard let beforeData = suggestion.beforeSnapshotData,
              let afterData = suggestion.afterSnapshotData,
              let before = try? RoomSerializer.decode(beforeData),
              let after = try? RoomSerializer.decode(afterData) else {
            return nil
        }
        let beforeAnalysis = store.analyzer.analyze(before, vibes: store.activeVibes)
        let afterAnalysis = store.analyzer.analyze(after, vibes: store.activeVibes)
        return OptimizationProposal(
            title: suggestion.title,
            subtitle: suggestion.suggestionDescription,
            strategy: "saved",
            beforeSnapshot: before,
            afterSnapshot: after,
            beforeAnalysis: beforeAnalysis,
            afterAnalysis: afterAnalysis,
            metrics: suggestion.improvementMetrics,
            changes: []
        )
    }
}
