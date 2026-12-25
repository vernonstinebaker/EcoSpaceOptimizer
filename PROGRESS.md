# EcoSpace Optimizer — Progress Log

Last updated: 2026-12-25 (Asia/Shanghai)

## Preflight & Audit Findings (2026-12-25)

- **Workspace**: `/Volumes/EnvoyUltra/Programming/Swift/EcoSpaceOptimizer` (`~/Programming` symlinks to `/Volumes/EnvoyUltra/Programming`).
- **Toolchain**: Xcode 27.3 (`27C47`), Apple Swift 6.4.4. `xcprojformatter` and `xcodeproj` available under `/Applications/Xcode.app/Contents/Developer/usr/bin/`.
- **Simulators**: iOS 27.3 available. Primary simulator selected: `iPhone 17` (`A7EF925A-C0F1-455C-B5CF-A0F1F389AD00`).
- **CLIs & Disk**: `/opt/homebrew/bin/gt` and `/opt/homebrew/bin/gh` present. 1.0 TiB free on `/Volumes/EnvoyUltra`.
- **Git / Remotes**: `origin` = `git@orangepi:vds/EcoSpaceOptimizer.git` (`main` at `f00f818`). Gitea `vds/EcoSpaceOptimizer` exists (`public`). GitHub `vernonstinebaker/EcoSpaceOptimizer` does not yet exist.
- **Codebase Audit (real state vs stale `PLAN.md`)**:
  - App target compiles for iOS 27.3 Simulator, **but `EcoSpaceOptimizerTests` fails to compile** (`ARScannerViewModel` removed `cameraZoom`/`zoomIn`/`zoomOut`/`setZoom` while tests still reference them).
  - `EcoSpaceOptimizerApp.swift` only registers `UserProfile.self` in `ModelContainer`; opening `SuggestionsList` (`@Query [LayoutSuggestion]`) would fail at runtime.
  - `ContentView.swift` is a 2-button stub; `ModelViewerView` and `FurnitureBrowser` are unreachable.
  - `SuggestionsList.swift` and `LayoutComparisonView.swift` use hardcoded sample layouts, hardcoded before-scores, and dead `Button(action: {})` buttons.
  - `FurniturePersistence.swift` stubs `getFavoriteItems()` and `getRecentlyViewed()` returning `[]`.
  - `LayoutOptimizer.swift` has a convergence bug (`hasConverged` compares `item.position` to `newPositions` *after* mutating `items[i].position`), sleeps 10ms/iteration on `@MainActor`, and `randomizeLayout` can push furniture outside walls.
  - `ARScannerViewModel.swift` disables `captureMesh()`, requests camera permission eagerly on appear without a pre-scan explanation, and `ARScannerView` never surfaces `ErrorView` when `viewModel.error != nil`.
  - All ViewModels/Services use legacy `ObservableObject`/`@Published`/`Combine` instead of `@Observable`.
  - `project.xcproj` has `SWIFT_VERSION: "5.0"`, no `Inject Git Version` build phase, and `LICENSE.md` is missing. `AGENTS.md` has stray XML tags and outdated guidance.
  - `Config/Signing.xcconfig` (`#include? "Local.xcconfig"`), gitignored symlink `Config/Local.xcconfig -> /Users/vds/Config/Local.xcconfig`, and `Config/Local.xcconfig.example` are already properly configured with no committed team ID.

## Phase Status

- [~] Phase 1: Docs, Project Hygiene & Modern Architecture
- [ ] Phase 2: Design System, 3 Explorations & Custom App Icon
- [ ] Phase 3.1: Core Models, Spatial Analyzer, Optimizer Engine & Room Specimens (TDD)
- [ ] Phase 3.2: Furniture Catalog, Persistence, JSON & USDZ Import/Export (TDD)
- [ ] Phase 3.3: Signature Moment UI — Studio (2D/3D), Optimizer Sheet & Before/After Comparison
- [ ] Phase 3.4: Furniture Catalog, AR Scanner + Graceful Fallback, Settings/About & Tests
- [ ] Phase 4: Test, Fix & Polish (5 Full Simulator Rounds)
- [ ] Phase 5: Publish to Gitea, GitHub Mirror & Portfolio

## Next Step

Finish Phase 1 (`Inject Git Version` phase, `SWIFT_VERSION = 6.0`, `.gitignore`, commit), then move to Phase 2 (`DESIGN.md`, 3 visual explorations, custom app icon).
