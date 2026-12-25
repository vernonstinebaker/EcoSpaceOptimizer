//
//  EcoSpaceOptimizerApp.swift
//  EcoSpaceOptimizer
//
//  Registers all 4 SwiftData models locally with in-memory fallback so launch never crashes.
//

import SwiftData
import SwiftUI

@main
struct EcoSpaceOptimizerApp: App {
    let modelContainer: ModelContainer

    init() {
        let schema = Schema([
            UserProfile.self,
            RoomLayout.self,
            LayoutSuggestion.self,
            UserFurnitureItem.self
        ])

        do {
            let localConfig = ModelConfiguration("EcoSpaceStudio", schema: schema, isStoredInMemoryOnly: false, cloudKitDatabase: .none)
            modelContainer = try ModelContainer(for: schema, configurations: [localConfig])
        } catch {
            do {
                let fallbackConfig = ModelConfiguration("EcoSpaceStudioFallback", schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
                modelContainer = try ModelContainer(for: schema, configurations: [fallbackConfig])
            } catch {
                fatalError("Failed to initialize SwiftData container: \(error.localizedDescription)")
            }
        }
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(modelContainer)
    }
}
