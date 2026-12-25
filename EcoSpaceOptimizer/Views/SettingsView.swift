//
//  SettingsView.swift
//  EcoSpaceOptimizer
//
//  User profile, units, saved rooms & proposals manager, privacy summary,
//  and fleet AppVersionInfo readout (YYYY.M.D (YYYYMMDDNN, hash)).
//

import SwiftData
import SwiftUI

struct SettingsView: View {
    @Environment(RoomStudioStore.self) private var store
    @Environment(\.modelContext) private var modelContext
    @Query private var profiles: [UserProfile]
    @Query(sort: \LayoutSuggestion.createdAt, order: .reverse) private var savedSuggestions: [LayoutSuggestion]

    @State private var showingResetConfirm = false

    private var activeProfile: UserProfile? { profiles.first }

    var body: some View {
        @Bindable var bindableStore = store

        NavigationStack {
            Form {
                Section("Units & Preferences") {
                    Picker("Measurement Units", selection: $bindableStore.unit) {
                        ForEach(MeasurementUnit.allCases) { unit in
                            Text(unit.displayName).tag(unit)
                        }
                    }

                    if let profile = activeProfile {
                        Picker("Space Size", selection: Binding(
                            get: { profile.spaceSize },
                            set: { profile.spaceSize = $0; profile.updatedAt = Date(); try? modelContext.save() }
                        )) {
                            ForEach(SpaceSize.allCases) { size in
                                Text(size.rawValue).tag(size)
                            }
                        }
                    }
                }

                Section("Default Vibes") {
                    ForEach(VibePreference.allCases) { vibe in
                        let selected = store.activeVibes.contains(vibe)
                        Button {
                            store.toggleVibe(vibe)
                            if let profile = activeProfile {
                                profile.vibePreferences = store.activeVibes
                                profile.updatedAt = Date()
                                try? modelContext.save()
                            }
                        } label: {
                            HStack {
                                Label(vibe.rawValue, systemImage: vibe.symbolName)
                                    .foregroundStyle(AppTheme.ink)
                                Spacer()
                                if selected {
                                    Image(systemName: "checkmark")
                                        .foregroundStyle(AppTheme.sage)
                                }
                            }
                        }
                    }
                }

                Section("Saved Rooms (\(store.savedRooms.count))") {
                    ForEach(store.savedRooms) { room in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(room.name)
                                    .font(.subheadline.weight(.medium))
                                Text("\(store.unit.formatLength(room.dimensions.width)) × \(store.unit.formatLength(room.dimensions.length)) · \(room.furnitureItems.count) pieces")
                                    .font(.caption.monospacedDigit())
                                    .foregroundStyle(AppTheme.inkSecondary)
                            }
                            Spacer()
                            if room.id == store.activeRoom.id {
                                Text("ACTIVE")
                                    .font(.caption2.bold())
                                    .foregroundStyle(AppTheme.sage)
                            }
                        }
                        .contentShape(Rectangle())
                        .onTapGesture {
                            store.selectRoom(room)
                            store.selectedTab = .studio
                        }
                        .swipeActions(edge: .trailing) {
                            if store.savedRooms.count > 1 {
                                Button(role: .destructive) {
                                    store.deleteRoom(room)
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                        }
                    }

                    Button("Restore Built-in Specimens") {
                        showingResetConfirm = true
                    }
                    .foregroundStyle(AppTheme.sage)
                }

                Section("Saved Proposals (\(savedSuggestions.count))") {
                    if savedSuggestions.isEmpty {
                        Text("Run Optimize Space in the Studio and tap Save Proposal to keep comparisons here.")
                            .font(.caption)
                            .foregroundStyle(AppTheme.inkSecondary)
                    } else {
                        NavigationLink("View Saved Proposals") {
                            SuggestionsList()
                        }
                    }
                }

                Section("Privacy & About") {
                    LabeledContent("Version", value: AppVersionInfo.displayString)
                        .fontDesign(.monospaced)
                    LabeledContent("Processing", value: "100% On-Device")
                    LabeledContent("License", value: "MIT · © 2026 Vernon Stinebaker")
                    Text("All room geometry, furniture catalogs, and Vision checks run locally on your device. No accounts, API keys, or cloud uploads are required.")
                        .font(.caption)
                        .foregroundStyle(AppTheme.inkSecondary)
                }
            }
            .scrollContentBackground(.hidden)
            .background(AppTheme.canvas)
            .navigationTitle("Settings")
            .onAppear {
                if profiles.isEmpty {
                    let profile = UserProfile(name: "Local Studio", spaceSize: .studio, vibePreferences: store.activeVibes)
                    modelContext.insert(profile)
                    try? modelContext.save()
                }
            }
            .confirmationDialog("Restore built-in specimens?", isPresented: $showingResetConfirm, titleVisibility: .visible) {
                Button("Restore Specimens") {
                    store.resetSpecimens()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Resets the 4 built-in room specimens to their original layouts. Custom rooms are kept.")
            }
        }
    }
}

enum AppVersionInfo {
    static var shortVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "dev"
    }

    static var buildNumber: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "0"
    }

    static var gitCommit: String {
        Bundle.main.object(forInfoDictionaryKey: "GitCommit") as? String ?? "unknown"
    }

    static var displayString: String {
        "\(shortVersion) (\(buildNumber), \(gitCommit))"
    }
}
