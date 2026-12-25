//
//  ContentView.swift
//  EcoSpaceOptimizer
//
//  Root 4-tab shell sharing RoomStudioStore and FurnitureCatalog via @Environment.
//

import SwiftData
import SwiftUI

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var store = RoomStudioStore()
    @State private var catalog = FurnitureCatalog()

    var body: some View {
        TabView(selection: $store.selectedTab) {
            StudioView()
                .tabItem {
                    Label("Studio", systemImage: "square.grid.2x2")
                }
                .tag(RoomStudioStore.AppTab.studio)

            FurnitureBrowser()
                .tabItem {
                    Label("Catalog", systemImage: "sofa")
                }
                .tag(RoomStudioStore.AppTab.catalog)

            ARScannerView()
                .tabItem {
                    Label("Scan", systemImage: "camera.viewfinder")
                }
                .tag(RoomStudioStore.AppTab.scan)

            SettingsView()
                .tabItem {
                    Label("Settings", systemImage: "gearshape")
                }
                .tag(RoomStudioStore.AppTab.settings)
        }
        .tint(AppTheme.sage)
        .environment(store)
        .environment(catalog)
        .onAppear {
            store.attach(modelContext: modelContext)
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(for: [UserProfile.self, RoomLayout.self, LayoutSuggestion.self, UserFurnitureItem.self], inMemory: true)
}
