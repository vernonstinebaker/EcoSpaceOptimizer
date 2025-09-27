//
//  EcoSpaceOptimizerApp.swift
//  EcoSpaceOptimizer
//
//  Created by Vernon Stinebaker on 9/27/25.
//

import SwiftUI
import SwiftData

@main
struct EcoSpaceOptimizerApp: App {
    // Configure SwiftData with CloudKit sync
    let modelContainer: ModelContainer

    init() {
        do {
            // Configure SwiftData with CloudKit sync
            modelContainer = try ModelContainer(for: UserProfile.self)
        } catch {
            fatalError("Failed to configure SwiftData container: \(error.localizedDescription)")
        }
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(modelContainer)
    }
}
