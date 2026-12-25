//
//  ErrorView.swift
//  EcoSpaceOptimizer
//
//  Clean error presentation card adhering to the Architectural Daylight theme.
//

import SwiftUI

struct ErrorView: View {
    let error: LocalizedError
    let retryAction: () -> Void

    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.largeTitle)
                .foregroundStyle(AppTheme.terracotta)

            Text("Something Went Wrong")
                .font(.headline)
                .foregroundStyle(AppTheme.ink)

            Text(error.errorDescription ?? "An unknown error occurred.")
                .font(.subheadline)
                .foregroundStyle(AppTheme.inkSecondary)
                .multilineTextAlignment(.center)

            if let suggestion = error.recoverySuggestion {
                Text(suggestion)
                    .font(.caption)
                    .foregroundStyle(AppTheme.inkSecondary)
                    .multilineTextAlignment(.center)
            }

            Button("Try Again", action: retryAction)
                .buttonStyle(.borderedProminent)
                .tint(AppTheme.sage)
        }
        .padding(20)
        .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: AppTheme.Radius.lg, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.Radius.lg, style: .continuous)
                .stroke(AppTheme.rule, lineWidth: 1)
        )
        .padding(.horizontal, 24)
    }
}
