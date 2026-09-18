# AGENTS.md - EcoSpace Optimizer

## Build/Lint/Test Commands
- **Build**: `xcodebuild -scheme EcoSpaceOptimizer -sdk iphonesimulator`
- **Test all**: `xcodebuild test -scheme EcoSpaceOptimizer -destination 'platform=iOS Simulator,name=iPhone 15'`
- **Test single unit test**: `swift test --filter EcoSpaceOptimizerTests/example`
- **Test single UI test**: `xcodebuild test -scheme EcoSpaceOptimizerUITests -destination 'platform=iOS Simulator,name=iPhone 15' EcoSpaceOptimizerUITests/testExample`
- **Lint**: No specific linter configured - use Xcode's built-in Swift compiler warnings/errors

## Code Style Guidelines

### Imports
- Group imports: Foundation/SwiftUI first, then Apple frameworks alphabetically, then third-party
- No unused imports

### Formatting
- 4 spaces indentation (Xcode default)
- Line length: ~120 characters
- One blank line between functions/structs

### Types & Naming
- Structs: PascalCase (e.g., `ContentView`, `UserProfile`)
- Functions/variables: camelCase (e.g., `scanRoom()`, `userName`)
- Constants: camelCase with descriptive names
- Use type inference where clear

### Error Handling
- Use `do-catch` for throwing functions
- Prefer `Result` types for async operations
- Add `@MainActor` for UI-related code

### SwiftUI Patterns
- Use `@State` for view-local state
- `@ObservedObject`/`@StateObject` for external state
- Prefer `some View` over concrete types
- Use `#Preview` for SwiftUI previews

### Testing
- Unit tests: Swift Testing framework with `@Test`
- UI tests: XCTest with `XCUIApplication`
- Test naming: `testFeatureDescription()`
- Use descriptive assertions with `#expect()`

### Architecture
- MVVM pattern with SwiftUI
- On-device processing for privacy
- Core Data for local storage
- ARKit/RealityKit for 3D features
- Vision framework for Core ML object detection
- Services layer for business logic separation</content>
<parameter name="filePath">/Volumes/X9Pro/Local/Programming/Swift/EcoSpaceOptimizer/AGENTS.md

## Skills

Apple-published agent skills are installed in `~/.agents/skills/` (exported from Xcode 27 with `xcrun agent skills export`) and are auto-discovered by OpenCode. Load the relevant skill before working in its area — do not rely on training memory for these topics.

- **`swiftui-whats-new-27`** — SDK 27 SwiftUI changes. **Read before fixing any SwiftUI compile error after an SDK bump** — `@State` became a macro and the obvious fix is wrong (`references/state-macro.md`). Also `reorderable()` drag-to-reorder, `swipeActions()` outside `List`, toolbar overflow/visibility, `sheet(item:)` dialogs, `AsyncImage` caching.
- **`swiftui-specialist`** — Idiomatic SwiftUI — dataflow, `@Observable` invalidation, Environment/`@Entry`, animation, `ForEach`/`List` row identity, localization, soft-deprecated APIs.
- **`uikit-app-modernization`** — UIKit multi-window modernization — `UIScreen.main`, `interfaceOrientation`, app/scene lifecycle, safe-area inset updates.
- **`device-interaction`** — Verify UI on device or simulator — screenshots, UI hierarchy, touch interactions. Use when asked to confirm a UI change actually works.
- **`modernize-tests`** — Modernize tests — migrate XCTest to Swift Testing and adopt current patterns (`@Suite`, `@Test`, `#expect`).
- **`audit-xcode-security-settings`** — Audit and enable Xcode security build settings — compiler warnings, static analyzer checkers, Enhanced Security (pointer authentication, memory tagging, typed allocators, checked pointer arithmetic).

## Xcode project format

`EcoSpaceOptimizer.xcodeproj` uses the Xcode 27.2 JSON project format (`project.xcproj`, not
`project.pbxproj`) — the preferred format across this workspace. `project.xcproj` is the
source of truth: edit it directly (hierarchical JSON, no UUID wrangling), then canonicalize
with `xcprojformatter --update EcoSpaceOptimizer.xcodeproj`. For build settings,
targets, and groups prefer the `xcodeproj` CLI. Full reference: the workspace root `AGENTS.md`.
