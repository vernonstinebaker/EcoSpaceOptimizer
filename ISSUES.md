# Issues Log — EcoSpace Optimizer

Issues found and resolved during verification rounds.

## Round 0 (Baseline Audit — 2026-12-25)
- **ISSUE-001 [Critical]**: `EcoSpaceOptimizerTests` fails to compile (`ARScannerViewModel` removed `cameraZoom`/`zoomIn`/`zoomOut`/`setZoom`). — *Pending Phase 3.4 fix*
- **ISSUE-002 [Critical]**: `EcoSpaceOptimizerApp` only registers `UserProfile.self` in `ModelContainer`; `SuggestionsList` queries `LayoutSuggestion`. — *Pending Phase 3.1 fix*
- **ISSUE-003 [High]**: `LayoutOptimizer.hasConverged` compares positions after overwriting them, terminating early at iteration 11; sleeps on `@MainActor`; `randomizeLayout` escapes room bounds. — *Pending Phase 3.1 fix*
- **ISSUE-004 [High]**: `SuggestionsList` and `LayoutComparisonView` contain hardcoded sample layouts, hardcoded before-scores, and dead `Button(action: {})` buttons. — *Pending Phase 3.3 fix*
- **ISSUE-005 [High]**: `FurniturePersistenceManager.getFavoriteItems()` and `getRecentlyViewed()` return empty arrays. — *Pending Phase 3.2 fix*
- **ISSUE-006 [Medium]**: `ARScannerView` requests camera permission immediately on appear and never renders `ErrorView` on error; `captureMesh()` is disabled. — *Pending Phase 3.4 fix*
- **ISSUE-007 [Medium]**: `ContentView` only exposes 2 buttons; `ModelViewerView` and `FurnitureBrowser` are unreachable. — *Pending Phase 3.4 fix*
- **ISSUE-008 [Low]**: Missing `LICENSE.md`, missing `Inject Git Version` build phase, `SWIFT_VERSION` set to `5.0`, stray XML tags in `AGENTS.md`. — *Pending Phase 1 fix*
