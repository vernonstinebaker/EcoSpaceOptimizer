//
//  AppTheme.swift
//  EcoSpaceOptimizer
//
//  Architectural Daylight design system tokens and measurement formatters.
//

import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

nonisolated enum AppTheme {
    // MARK: - Semantic Adaptive Colors

    static let canvas = adaptiveColor(light: (0.969, 0.957, 0.933), dark: (0.078, 0.086, 0.094))
    static let surface = adaptiveColor(light: (1.000, 1.000, 1.000), dark: (0.118, 0.129, 0.141))
    static let surfaceSubtle = adaptiveColor(light: (0.937, 0.925, 0.898), dark: (0.145, 0.161, 0.180))
    static let ink = adaptiveColor(light: (0.110, 0.118, 0.129), dark: (0.949, 0.941, 0.922))
    static let inkSecondary = adaptiveColor(light: (0.361, 0.376, 0.345), dark: (0.643, 0.659, 0.624))
    static let rule = adaptiveColor(light: (0.867, 0.847, 0.808), dark: (0.204, 0.224, 0.251))

    static let sage = adaptiveColor(light: (0.176, 0.416, 0.310), dark: (0.322, 0.718, 0.533))
    /// Deep forest sage for solid primary buttons with crisp white text (WCAG AA+ in Light & Dark).
    static let sageButtonFill = Color(red: 0.165, green: 0.396, blue: 0.294)
    static let sageSoft = adaptiveColor(light: (0.890, 0.933, 0.910), dark: (0.118, 0.208, 0.169))
    static let terracotta = adaptiveColor(light: (0.788, 0.416, 0.231), dark: (0.878, 0.525, 0.341))
    static let terracottaSoft = adaptiveColor(light: (0.969, 0.910, 0.882), dark: (0.239, 0.149, 0.114))
    static let daylight = adaptiveColor(light: (0.878, 0.678, 0.220), dark: (0.898, 0.714, 0.294))
    static let daylightSoft = adaptiveColor(light: (0.984, 0.945, 0.835), dark: (0.227, 0.196, 0.106))
    static let blueprint = adaptiveColor(light: (0.227, 0.431, 0.647), dark: (0.420, 0.631, 0.859))

    static let floorplanPaper = adaptiveColor(light: (0.988, 0.982, 0.969), dark: (0.102, 0.114, 0.125))
    static let gridLine = adaptiveColor(light: (0.890, 0.875, 0.839), dark: (0.176, 0.196, 0.220))
    static let gridLineMajor = adaptiveColor(light: (0.816, 0.796, 0.753), dark: (0.243, 0.267, 0.298))

    // MARK: - Spacing & Radii

    enum Spacing {
        static let xs: CGFloat = 4
        static let sm: CGFloat = 8
        static let md: CGFloat = 12
        static let lg: CGFloat = 16
        static let xl: CGFloat = 24
    }

    enum Radius {
        static let sm: CGFloat = 8
        static let md: CGFloat = 12
        static let lg: CGFloat = 16
        static let pill: CGFloat = 999
    }

    // MARK: - Score Coloring

    static func scoreColor(for score: Double) -> Color {
        if score >= 80 {
            return sage
        } else if score >= 60 {
            return daylight
        } else {
            return terracotta
        }
    }

    // MARK: - Helpers

    nonisolated private static func adaptiveColor(
        light: (Double, Double, Double),
        dark: (Double, Double, Double)
    ) -> Color {
        #if canImport(UIKit)
        return Color(UIColor { traits in
            if traits.userInterfaceStyle == .dark {
                return UIColor(red: dark.0, green: dark.1, blue: dark.2, alpha: 1.0)
            } else {
                return UIColor(red: light.0, green: light.1, blue: light.2, alpha: 1.0)
            }
        })
        #else
        return Color(red: light.0, green: light.1, blue: light.2)
        #endif
    }
}

nonisolated enum MeasurementUnit: String, CaseIterable, Codable, Sendable, Identifiable {
    case metric
    case imperial

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .metric: return "Metric (m, cm)"
        case .imperial: return "Imperial (ft, in)"
        }
    }

    var shortName: String {
        switch self {
        case .metric: return "Metric"
        case .imperial: return "Imperial"
        }
    }

    func formatLength(_ meters: Double) -> String {
        switch self {
        case .metric:
            return String(format: "%.2f m", meters)
        case .imperial:
            let feet = meters * 3.28084
            return String(format: "%.1f ft", feet)
        }
    }

    func formatClearance(_ meters: Double) -> String {
        switch self {
        case .metric:
            return "\(Int((meters * 100).rounded())) cm"
        case .imperial:
            return "\(Int((meters * 39.3701).rounded())) in"
        }
    }

    func formatArea(_ squareMeters: Double) -> String {
        switch self {
        case .metric:
            return String(format: "%.1f m²", squareMeters)
        case .imperial:
            let sqFt = squareMeters * 10.7639
            return String(format: "%.0f sq ft", sqFt)
        }
    }

    func formatDimensions(width: Double, length: Double, height: Double) -> String {
        switch self {
        case .metric:
            return String(format: "%.0f × %.0f × %.0f cm", width * 100, length * 100, height * 100)
        case .imperial:
            return String(format: "%.0f\" × %.0f\" × %.0f\"", width * 39.3701, length * 39.3701, height * 39.3701)
        }
    }
}

struct SectionHeaderLabel: View {
    let title: String

    var body: some View {
        Text(title.uppercased())
            .font(.caption.weight(.semibold))
            .tracking(0.8)
            .foregroundStyle(AppTheme.inkSecondary)
    }
}
