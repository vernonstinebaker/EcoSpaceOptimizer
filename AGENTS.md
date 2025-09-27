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