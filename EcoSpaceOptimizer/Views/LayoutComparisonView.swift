//
//  LayoutComparisonView.swift
//  EcoSpaceOptimizer
//
//  Real Before / After / Split layout comparison backed by actual
//  RoomSnapshot geometry and SpatialAnalyzer scores.
//

import SwiftUI

struct LayoutComparisonView: View {
    let proposal: OptimizationProposal
    var initialMode: CompareMode = .after
    var onApplied: (() -> Void)?

    @Environment(RoomStudioStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var mode: CompareMode
    @State private var hapticApply = 0
    @State private var saved = false

    init(proposal: OptimizationProposal, initialMode: CompareMode = .after, onApplied: (() -> Void)? = nil) {
        self.proposal = proposal
        self.initialMode = initialMode
        self.onApplied = onApplied
        self.mode = initialMode
    }

    enum CompareMode: String, CaseIterable, Identifiable {
        case before = "Before"
        case after = "After"
        case split = "Split"
        var id: String { rawValue }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: AppTheme.Spacing.md) {
                    // Header summary
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(proposal.title)
                                .font(.title3.bold())
                                .foregroundStyle(AppTheme.ink)
                            Text(proposal.subtitle)
                                .font(.subheadline)
                                .foregroundStyle(AppTheme.inkSecondary)
                        }
                        Spacer()
                        let delta = Int(proposal.overallDelta.rounded())
                        Text(delta >= 0 ? "+\(delta)" : "\(delta)")
                            .font(.title3.bold().monospacedDigit())
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(proposal.overallDelta >= 0 ? AppTheme.sageSoft : AppTheme.terracottaSoft, in: Capsule())
                            .foregroundStyle(proposal.overallDelta >= 0 ? AppTheme.sage : AppTheme.terracotta)
                    }

                    // Before / After / Split switch
                    Picker("Comparison mode", selection: $mode) {
                        ForEach(CompareMode.allCases) { item in
                            Text(item.rawValue).tag(item)
                        }
                    }
                    .pickerStyle(.segmented)

                    // Floorplan preview
                    Group {
                        if mode == .split {
                            HStack(spacing: 10) {
                                VStack(spacing: 4) {
                                    Text("BEFORE · \(Int(proposal.beforeAnalysis.overallScore.rounded()))")
                                        .font(.caption2.bold().monospacedDigit())
                                        .foregroundStyle(AppTheme.inkSecondary)
                                    FloorplanCanvasView(
                                        snapshot: proposal.beforeSnapshot,
                                        analysis: proposal.beforeAnalysis,
                                        unit: store.unit,
                                        selectedItemID: nil,
                                        interactive: false,
                                        showDimensions: false
                                    )
                                    .frame(height: 220)
                                }
                                VStack(spacing: 4) {
                                    Text("AFTER · \(Int(proposal.afterAnalysis.overallScore.rounded()))")
                                        .font(.caption2.bold().monospacedDigit())
                                        .foregroundStyle(AppTheme.sage)
                                    FloorplanCanvasView(
                                        snapshot: proposal.afterSnapshot,
                                        analysis: proposal.afterAnalysis,
                                        unit: store.unit,
                                        selectedItemID: nil,
                                        interactive: false,
                                        showDimensions: false
                                    )
                                    .frame(height: 220)
                                }
                            }
                        } else {
                            FloorplanCanvasView(
                                snapshot: mode == .before ? proposal.beforeSnapshot : proposal.afterSnapshot,
                                analysis: mode == .before ? proposal.beforeAnalysis : proposal.afterAnalysis,
                                unit: store.unit,
                                selectedItemID: nil,
                                interactive: false
                            )
                            .frame(height: 270)
                        }
                    }
                    .animation(reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.85), value: mode)

                    // Metric comparison bars
                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeaderLabel(title: "Real Spatial Metrics")
                        MetricDeltaRow(label: "Overall Score", before: proposal.beforeAnalysis.overallScore, after: proposal.afterAnalysis.overallScore)
                        MetricDeltaRow(label: "Walkway Flow", before: proposal.beforeAnalysis.walkwayScore, after: proposal.afterAnalysis.walkwayScore)
                        MetricDeltaRow(label: "Daylight & Eco", before: proposal.beforeAnalysis.daylightScore, after: proposal.afterAnalysis.daylightScore)
                        MetricDeltaRow(label: "Vibe Alignment", before: proposal.beforeAnalysis.vibeScore, after: proposal.afterAnalysis.vibeScore)
                        HStack {
                            Text("Est. annual savings")
                                .font(.caption)
                                .foregroundStyle(AppTheme.inkSecondary)
                            Spacer()
                            Text("\(Int(proposal.afterAnalysis.estimatedAnnualKWhSavings.rounded())) kWh · \(Int(proposal.afterAnalysis.estimatedAnnualCO2SavingsKg.rounded())) kg CO₂ · $\(Int(proposal.afterAnalysis.estimatedAnnualUSDSavings.rounded()))")
                                .font(.caption.weight(.semibold).monospacedDigit())
                                .foregroundStyle(AppTheme.sage)
                        }
                        .padding(.top, 2)
                    }
                    .padding(14)
                    .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: AppTheme.Radius.lg, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: AppTheme.Radius.lg, style: .continuous).stroke(AppTheme.rule, lineWidth: 1))

                    // Movement list
                    if !proposal.changes.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            SectionHeaderLabel(title: "Changes (\(proposal.changes.count))")
                            ForEach(proposal.changes) { delta in
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(delta.itemName)
                                            .font(.subheadline.weight(.medium))
                                            .foregroundStyle(AppTheme.ink)
                                        Text(delta.reason)
                                            .font(.caption)
                                            .foregroundStyle(AppTheme.inkSecondary)
                                    }
                                    Spacer()
                                    Text(store.unit.formatLength(delta.distanceMeters))
                                        .font(.caption.bold().monospacedDigit())
                                        .foregroundStyle(AppTheme.sage)
                                }
                                .padding(.vertical, 4)
                                if delta.id != proposal.changes.last?.id {
                                    Divider()
                                }
                            }
                        }
                        .padding(14)
                        .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: AppTheme.Radius.lg, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: AppTheme.Radius.lg, style: .continuous).stroke(AppTheme.rule, lineWidth: 1))
                    }

                    // Actions
                    VStack(spacing: 10) {
                        Button {
                            store.applyProposal(proposal)
                            hapticApply += 1
                            dismiss()
                            onApplied?()
                        } label: {
                            Label("Apply This Layout", systemImage: "checkmark.circle.fill")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .frame(minHeight: 50)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(AppTheme.sageButtonFill)
                        .sensoryFeedback(.success, trigger: hapticApply)

                        Button {
                            store.saveProposal(proposal)
                            saved = true
                        } label: {
                            Label(saved ? "Saved to History" : "Save Proposal", systemImage: saved ? "bookmark.fill" : "bookmark")
                                .font(.subheadline.weight(.semibold))
                                .frame(maxWidth: .infinity)
                                .frame(minHeight: 46)
                        }
                        .buttonStyle(.bordered)
                        .tint(AppTheme.sage)
                        .disabled(saved)
                    }
                }
                .padding(AppTheme.Spacing.lg)
            }
            .background(AppTheme.canvas)
            .navigationTitle("Compare Layouts")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

private struct MetricDeltaRow: View {
    let label: String
    let before: Double
    let after: Double

    var body: some View {
        VStack(spacing: 4) {
            HStack {
                Text(label)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(AppTheme.ink)
                Spacer()
                Text("\(Int(before.rounded())) → \(Int(after.rounded()))")
                    .font(.caption.bold().monospacedDigit())
                    .foregroundStyle(after >= before ? AppTheme.sage : AppTheme.terracotta)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(AppTheme.surfaceSubtle)
                    Capsule()
                        .fill(AppTheme.inkSecondary.opacity(0.28))
                        .frame(width: max(4, geo.size.width * CGFloat(before / 100.0)))
                    Capsule()
                        .fill(after >= before ? AppTheme.sage : AppTheme.terracotta)
                        .frame(width: max(4, geo.size.width * CGFloat(after / 100.0)))
                }
            }
            .frame(height: 8)
        }
    }
}
