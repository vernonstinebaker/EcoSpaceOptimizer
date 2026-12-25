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
            applyLaunchRouteIfPresent()
        }
    }

    private func applyLaunchRouteIfPresent() {
        let args = ProcessInfo.processInfo.arguments
        guard let idx = args.firstIndex(of: "--route"), idx + 1 < args.count else { return }
        switch args[idx + 1] {
        case "catalog":
            store.selectedTab = .catalog
        case "scan":
            store.selectedTab = .scan
        case "settings":
            store.selectedTab = .settings
        case "studio-2d", "studio-3d", "optimize", "compare", "compare-split":
            store.selectedTab = .studio
            if let loft = store.savedRooms.first(where: { $0.id == RoomSpecimenLibrary.sunlitStudioLoft.id }) {
                store.selectRoom(loft)
            }
        case "empty-room":
            store.selectedTab = .studio
            store.createRoom(name: "Empty Loft", width: 4.5, length: 3.8, height: 2.6)
        case "crowded-room":
            store.selectedTab = .studio
            store.selectRoom(RoomSpecimenLibrary.tinyHomeMicroSuite)
        default:
            store.selectedTab = .studio
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(for: [UserProfile.self, RoomLayout.self, LayoutSuggestion.self, UserFurnitureItem.self], inMemory: true)
}
