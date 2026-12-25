# AGENTS.md — EcoSpace Optimizer

## Build & Test Commands
- **Build (iOS Simulator)**: `xcodebuild -project EcoSpaceOptimizer.xcodeproj -scheme EcoSpaceOptimizer -destination 'platform=iOS Simulator,name=iPhone 17' build`
- **Clean build**: `xcodebuild -project EcoSpaceOptimizer.xcodeproj -scheme EcoSpaceOptimizer -destination 'platform=iOS Simulator,name=iPhone 17' clean build`
- **Run unit tests**: `xcodebuild test -project EcoSpaceOptimizer.xcodeproj -scheme EcoSpaceOptimizer -destination 'platform=iOS Simulator,name=iPhone 17' -only-testing:EcoSpaceOptimizerTests`
- **Run UI tests**: `xcodebuild test -project EcoSpaceOptimizer.xcodeproj -scheme EcoSpaceOptimizer -destination 'platform=iOS Simulator,name=iPhone 17' -only-testing:EcoSpaceOptimizerUITests`
- **Lint**: Use Swift 6 strict concurrency diagnostics and zero compiler warnings as the gate.

## Code Style & Architecture Conventions

### Imports & Formatting
- Group imports: `Foundation`/`SwiftUI` first, then Apple frameworks alphabetically. No unused imports.
- 4-space indentation, ~120 character line width, one blank line between types and functions.

### Naming & Types
- Types: PascalCase (`RoomSnapshot`, `SpatialAnalyzer`, `StudioView`).
- Methods/properties: camelCase.
- Pure domain logic (`RoomSnapshot`, `SpatialAnalyzer`, `LayoutOptimizerEngine`, `RoomSerializer`, `USDZRoomExporter`) must be `Sendable` value types with no SwiftUI dependency.

### Concurrency & SwiftUI Patterns
- Swift 6 strict concurrency (`SWIFT_VERSION = 6.0`).
- Use `@Observable` (`@MainActor`) for shared view state (`RoomStudioStore`, `FurnitureCatalog`, `ARScannerViewModel`, `ModelViewerViewModel`, `FurnitureDetectionService`). Do **not** introduce new `ObservableObject`, `@Published`, `@StateObject`, or `@ObservedObject` usage.
- Under SDK 27, `@State` is a macro: never provide an inline initial value and also reassign it in `init`.
- Pass narrow value-type inputs to subviews and use `#Preview` for SwiftUI previews.
- Respect `accessibilityReduceMotion`, Dynamic Type, VoiceOver labels/values, and 44pt minimum tap targets.

### Persistence & Privacy
- Local-only SwiftData `ModelContainer` (`cloudKitDatabase: .none`) covering `RoomLayout`, `LayoutSuggestion`, `UserProfile`, and `UserFurnitureItem`, with an in-memory fallback so launch never crashes.
- On-device processing only; no account or network required. Request camera permission only when starting a live scan on supported hardware.

### Testing
- Unit tests use Swift Testing (`@Suite`, `@Test`, `#expect`, `#require`).
- UI tests remain XCTest (`XCUIApplication`).
- Keep tests deterministic and isolated (use in-memory `ModelContainer` where persistence is tested).

## Xcode Project Format & Signing
- `EcoSpaceOptimizer.xcodeproj` uses the Xcode 27 JSON format (`project.xcproj`, never `project.pbxproj`, never XcodeGen).
- Use `xcodeproj` CLI for build settings/targets and run `xcprojformatter --update EcoSpaceOptimizer.xcodeproj` after any direct edit.
- Signing uses `Config/Signing.xcconfig` (`#include? "Local.xcconfig"`) and a gitignored symlink `Config/Local.xcconfig -> /Users/vds/Config/Local.xcconfig`. Never commit a team ID.
- The `Inject Git Version` build phase stamps `CFBundleShortVersionString` (`YYYY.M.D`), `CFBundleVersion` (`YYYYMMDDNN`), and `GitCommit` only when changed.
