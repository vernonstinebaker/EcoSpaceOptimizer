//
//  OptimizationSheetView.swift
//  EcoSpaceOptimizer
//
//  Displays the 3 real generated layout proposals with genuine score deltas
//  and opens the interactive Before/After comparison view.
//

import SwiftUI

struct OptimizationSheetView: View {
    let proposals: [OptimizationProposal]
    @Environment(\.dismiss) private var dismiss
    @State private var selectedProposal: OptimizationProposal?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: AppTheme.Spacing.md) {
                    Text("Each proposal recalculates walkway clearance, window daylight cones, radiator airflow, and vibe alignment using real geometry.")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.inkSecondary)

                    ForEach(Array(proposals.enumerated()), id: \.element.id) { index, proposal in
                        Button {
                            selectedProposal = proposal
                        } label: {
                            ProposalCard(proposal: proposal, isBest: index == 0)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(AppTheme.Spacing.lg)
            }
            .background(AppTheme.canvas)
            .navigationTitle("Optimized Layouts")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .sheet(item: $selectedProposal) { proposal in
                LayoutComparisonView(proposal: proposal) {
                    dismiss()
                }
            }
        }
    }
}

private struct ProposalCard: View {
    let proposal: OptimizationProposal
    let isBest: Bool

    private var deltaText: String {
        let d = Int(proposal.overallDelta.rounded())
        return d >= 0 ? "+\(d) pts" : "\(d) pts"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(proposal.title)
                            .font(.headline)
                            .foregroundStyle(AppTheme.ink)
                        if isBest {
                            Text("BEST")
                                .font(.caption2.bold())
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(AppTheme.sageSoft, in: Capsule())
                                .foregroundStyle(AppTheme.sage)
                        }
                    }
                    Text(proposal.subtitle)
                        .font(.caption)
                        .foregroundStyle(AppTheme.inkSecondary)
                        .multilineTextAlignment(.leading)
                }
                Spacer()
                Text(deltaText)
                    .font(.subheadline.bold().monospacedDigit())
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(proposal.overallDelta >= 0 ? AppTheme.sageSoft : AppTheme.terracottaSoft, in: Capsule())
                    .foregroundStyle(proposal.overallDelta >= 0 ? AppTheme.sage : AppTheme.terracotta)
            }

            HStack(spacing: 12) {
                DeltaChip(label: "Flow", before: proposal.beforeAnalysis.walkwayScore, after: proposal.afterAnalysis.walkwayScore)
                DeltaChip(label: "Light", before: proposal.beforeAnalysis.daylightScore, after: proposal.afterAnalysis.daylightScore)
                DeltaChip(label: "Vibe", before: proposal.beforeAnalysis.vibeScore, after: proposal.afterAnalysis.vibeScore)
                Spacer()
                Text("\(Int(proposal.afterAnalysis.estimatedAnnualCO2SavingsKg.rounded())) kg CO₂/yr")
                    .font(.caption2.weight(.semibold).monospacedDigit())
                    .foregroundStyle(AppTheme.sage)
            }
        }
        .padding(14)
        .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: AppTheme.Radius.lg, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.Radius.lg, style: .continuous)
                .stroke(isBest ? AppTheme.sage.opacity(0.6) : AppTheme.rule, lineWidth: isBest ? 1.5 : 1)
        )
    }
}

private struct DeltaChip: View {
    let label: String
    let before: Double
    let after: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(label)
                .font(.caption2)
                .foregroundStyle(AppTheme.inkSecondary)
            Text("\(Int(before.rounded()))→\(Int(after.rounded()))")
                .font(.caption.bold().monospacedDigit())
                .foregroundStyle(after >= before ? AppTheme.sage : AppTheme.terracotta)
        }
    }
}
