# Issues Log — EcoSpace Optimizer

Issues found and resolved across baseline audit and 5 Simulator verification rounds.

## Round 0 (Baseline Audit — 2026-12-25)
- **ISSUE-001 [Critical] [Resolved]**: `EcoSpaceOptimizerTests` failed to compile (`ARScannerViewModel` removed `cameraZoom`/`zoomIn`/`zoomOut`/`setZoom`). Fixed & expanded to 21 Swift Testing unit tests.
- **ISSUE-002 [Critical] [Resolved]**: `EcoSpaceOptimizerApp` only registered `UserProfile.self` in `ModelContainer`. All 4 models now registered locally (`cloudKitDatabase: .none`) with in-memory fallback.
- **ISSUE-003 [High] [Resolved]**: `LayoutOptimizer.hasConverged` compared positions after overwriting them, slept on `@MainActor`, and escaped walls. Rewritten as pure `Sendable` `LayoutOptimizerEngine` with mutation-tested bounds clamping.
- **ISSUE-004 [High] [Resolved]**: `SuggestionsList` and `LayoutComparisonView` used hardcoded sample layouts and dead buttons. Replaced with real `OptimizationProposal` geometry and SwiftData snapshot persistence.
- **ISSUE-005 [High] [Resolved]**: `FurniturePersistenceManager.getFavoriteItems()` and `getRecentlyViewed()` returned `[]`. Implemented real catalog lookup + isolated named store (`FurnitureUserItems`) preventing `default.store` schema collision with `EcoSpaceStudio`.
- **ISSUE-006 [Medium] [Resolved]**: `ARScannerView` prompted eagerly for camera permission and never displayed errors. Replaced with lazy pre-scan briefing and clean Simulator/non-LiDAR/denied fallbacks.
- **ISSUE-007 [Medium] [Resolved]**: `ContentView` was a 2-button stub. Replaced with 4-tab `Studio`, `Catalog`, `Scan`, `Settings` shell.
- **ISSUE-008 [Low] [Resolved]**: Added `LICENSE.md`, conditional `Inject Git Version` build phase, `SWIFT_VERSION = 6.0`, cleaned `AGENTS.md`, tightened `.gitignore`.

## Round 1 — Core Flow & Light Mode Screenshots (2026-12-25)
- **ISSUE-101 [Critical] [Resolved]**: `Room3DSceneView` rendered offset/mid-transition when switching to 3D with a spring animation wrapping `SCNView` mount. Removed transition animation around `UIViewRepresentable`, added coordinator diffing, and explicitly assigned `view.pointOfView = camera`.
- **ISSUE-102 [High] [Resolved]**: Floorplan displayed `4.20 m` horizontally along the bottom wall instead of vertically along the left wall. Fixed by rotating the length label `-90°` along the west wall.
- **ISSUE-103 [Medium] [Resolved]**: Split comparison mini-floorplans had cramped outer dimension text. Added `showDimensions: false` for compact Split mode.
- **ISSUE-104 [Low] [Resolved]**: Scan tab displayed literal markdown backticks around `VNClassifyImageRequest`. Replaced with plain copy.

## Round 2 — Dark Mode & Edge Cases (2026-12-25)
- **ISSUE-201 [Medium] [Verified]**: Tested `empty-room` (zero crashes, 100 flow), `crowded-room` (`Tiny Home Micro-Suite`, detects real Double Bed ↔ Slim Wardrobe overlap & highlights both in 2D and 3D), and full Dark Mode across all 4 tabs + comparison sheet.

## Round 3 — Apple Designer Critique (10 Weakest Details) (2026-12-25)
1. **ISSUE-301 [Resolved]**: Toast banner overlapped room title / CTA button → moved to `.safeAreaInset(edge: .bottom)` so content reflows cleanly.
2. **ISSUE-302 [Resolved]**: White text on bright Dark-Mode sage CTA lacked optimal contrast → introduced `AppTheme.sageButtonFill` (`#2A654B`) for solid buttons with WCAG AA+ contrast in both modes.
3. **ISSUE-303 [Resolved]**: Catalog `Add to Room` bordered button looked washed out → restyled as crisp outlined `sageSoft` pill.
4. **ISSUE-304 [Resolved]**: Empty room still showed solid `Optimize Space` CTA → switches automatically to `Add Pieces from Catalog`.
5. **ISSUE-305 [Resolved]**: 3D furniture appeared as plain boxes → upgraded to multi-part seating (base/back/arms), tables with 4 legs, lamps with slender stem & warm glowing shade, terracotta potted plants with foliage crowns, shelf grooves on tall storage, and projected window sunlight patches.
6. **ISSUE-306 [Resolved]**: Floorplan lacked a legend for colored features → added compact `Window · Door / Outlet · Radiator` legend inside frame.
7. **ISSUE-307 [Resolved]**: Smaller furniture boxes hid short labels → tightened threshold to `width >= 40 && height >= 26`.
8. **ISSUE-308 [Resolved]**: Tiny Home stool sat almost hidden under desk → adjusted slightly so pinch reads clearly while preserving optimization opportunity.
9. **ISSUE-309 [Resolved]**: `Open Walkway Minimalist` pushed the sofa directly against the north window → shifted seating anchor toward room center-south leaving daylight bay clearer.
10. **ISSUE-310 [Accepted / Intentional]**: Xcode notes `Inject Git Version` runs on every build without declared outputs. Kept intentionally so `GitCommit`/`CFBundleVersion` never go stale; script writes `Info.plist` conditionally only when changed.

## Round 4 — Clean Build, Unit & UI Test Verification (2026-12-25)
- Full clean build: **SUCCEEDED** with **0 Swift compiler warnings**.
- `EcoSpaceOptimizerTests`: **21/21 passed** in 0.180 s (plus earlier mutation test caught 3/3 unclamped violations).
- `EcoSpaceOptimizerUITests`: **5/5 passed** (`testCoreTabNavigationAndOptimizeFlow` + 4× `testLaunch`).
- Also increased 3D camera distance slightly (`1.82×`) for better framing on compact rooms.

## Round 5 — Final Portrait Screenshot Verification (2026-12-25)
- Noticed `EcoSpaceOptimizerUITestsLaunchTests` rotated Simulator to landscape; erased/rebooted `iPhone 17` cleanly to capture crisp portrait screenshots in `docs/screenshots/`.

## Device Testing (`vdsiPhone`, 2026-12-25)
- **ISSUE-401 [Critical] [Resolved]**: Switching **After → Before** in `LayoutComparisonView` crashed on `vdsiPhone` (`EcoSpaceOptimizer-2026-12-25-193650.ips`) with `SIGTRAP` / `_swift_task_checkIsolatedSwift` inside `AppTheme.adaptiveColor(light:dark:)` closure. Under `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`, `AppTheme.adaptiveColor`'s `UIColor { traits in ... }` closure inherited a runtime main-queue assertion, which tripped when SwiftUI/AttributeGraph resolved dynamic colors off the main thread during animation. Fixed by marking `AppTheme` and `adaptiveColor` `nonisolated`, plus added an off-main-thread `Task.detached` regression test in `EcoSpaceOptimizerTests`.
