# Development Plan — EcoSpace Optimizer

Updated 2026-12-25 after full codebase audit. Replaces stale phase checkboxes from the initial 2025 prototype.

## Goal & Quality Bar
Turn EcoSpace Optimizer into a focused, offline-first, Apple Design Award-caliber native Apple app: open a room (built-in specimen, custom dimensions, imported JSON/USDZ, or LiDAR scan on supported hardware), inspect it in 2D floorplan and 3D scene views, optimize furniture placement for flow/daylight/vibe, and compare real before/after layouts with accurate spatial metrics. Zero placeholders, zero dead buttons, zero compiler warnings under Swift 6.

## Phase 1: Docs, Project Hygiene & Modern Architecture
- [~] Create `PROGRESS.md`, `DECISIONS.md`, `ISSUES.md`, `LICENSE.md` (MIT), clean up `AGENTS.md`
- [ ] Verify `.gitignore` and `Config/Signing.xcconfig` / `Local.xcconfig` symlink hygiene
- [ ] Upgrade `SWIFT_VERSION` to `6.0` and add conditional `Inject Git Version` build phase (`YYYY.M.D`, `YYYYMMDDNN`, `GitCommit`)

## Phase 2: Design System & Visual Identity
- [ ] Render 3 distinct visual explorations in `docs/design-explorations/` and commit to **Architectural Daylight** in `DESIGN.md`
- [ ] Create custom 1024×1024 architectural/botanical app icon (`Assets.xcassets/AppIcon.appiconset/` + `docs/assets/AppIcon-1024.png`)
- [ ] Set `AccentColor` to Forest Sage (`#2D6A4F` light / `#52B788` dark) and build `Theme/AppTheme.swift`

## Phase 3: Complete Core Engine & App (TDD)
### 3.1 Core Models, Spatial Analyzer, Optimizer Engine & Specimens
- [ ] `Sendable` value-type `RoomSnapshot` models, eco ratings, rotation-aware footprints
- [ ] Register all 4 SwiftData `@Model` classes locally with in-memory fallback
- [ ] `SpatialAnalyzer`: collisions, 10 cm grid BFS walkway flow, window daylight cone, radiator clearance, eco CO₂/kWh/USD estimates, vibe scoring, human-readable findings
- [ ] `LayoutOptimizerEngine`: fix convergence bug, remove main-actor sleeps, orientation snapping, strict clamping, fixed-item respect, 3 distinct proposals with real movement deltas
- [ ] `RoomSpecimenLibrary`: 4 realistic built-in room specimens with real optimization opportunities
- [ ] Swift Testing suite + mutation check

### 3.2 Furniture Catalog, Persistence, JSON & USDZ Import/Export
- [ ] 24+ eco-rated furniture items across all 7 categories (`FurnitureCatalog.json` + `@Observable` `FurnitureCatalog`)
- [ ] Fix `FurniturePersistenceManager` favorites, recently viewed, and custom item CRUD with injectable `ModelContainer`
- [ ] `RoomSerializer`: strict validated JSON encode/decode
- [ ] `USDZRoomExporter`: real ModelIO `.usdz` archive generation verified by magic bytes
- [ ] Swift Testing suite

### 3.3 Signature Moment UI — Studio, Optimizer & Before/After Comparison
- [ ] `@Observable @MainActor` `RoomStudioStore` with undo/redo, SwiftData persistence, Metric/Imperial toggle
- [ ] `StudioView` with interactive `FloorplanCanvasView` (drag, rotate, lock, delete, daylight cones, walkway indicators) and `Room3DSceneView` (SceneKit orbit/zoom/lighting)
- [ ] Live spatial telemetry strip + vibe chips + Optimize CTA
- [ ] `OptimizationSheetView` + `LayoutComparisonView` (Before / After / Split animated comparison, real metric bars, change deltas, Apply, Save, Export USDZ/JSON)

### 3.4 Furniture Catalog, AR Scanner + Fallback, Settings/About & Tests
- [ ] Upgrade `FurnitureBrowser` (search, categories, favorites, eco badge, Add to Room, + Custom Piece)
- [ ] Upgrade `ARScannerView` & `ARScannerViewModel` (`@Observable`), lazy camera permission prompt, clean Simulator / non-LiDAR / permission-denied fallback, real `captureMesh()` room export, Vision photo detection test
- [ ] Build `SettingsView` (profile, units, saved rooms/suggestions, `AppVersionInfo`, privacy, MIT license)
- [ ] Wire 4-tab `ContentView` (`Studio`, `Catalog`, `Scan`, `Settings`)
- [ ] Fix & expand `EcoSpaceOptimizerTests` and `EcoSpaceOptimizerUITests`

## Phase 4: Test, Fix & Polish (5 Full Rounds)
- [ ] Clean build (zero warnings) + full test pass + `Info.plist` version stamp verification
- [ ] Round 1: Launch & core flow screenshots and fixes
- [ ] Round 2: Edge cases (empty room, crowded room, invalid import, Metric/Imperial, quit/relaunch, Dark Mode)
- [ ] Round 3: Apple Designer critique (10 weakest visual/UX details fixed)
- [ ] Round 4: First-time user, accessibility, Dynamic Type, Reduce Motion, console log audit
- [ ] Round 5: Final clean build, tests, curated `docs/screenshots/`, Simulator shutdown
- [ ] Write `NEEDS_HUMAN.md` and rewrite `README.md`

## Phase 5: Publish
- [ ] Push `main` to Gitea (`origin`)
- [ ] Create public GitHub repo `vernonstinebaker/EcoSpaceOptimizer`, configure/verify Gitea push mirror (or document PAT step in `NEEDS_HUMAN.md`)
- [ ] Update `~/Programming/Websites/portfolio` (`index.html`, `projects/ecospaceoptimizer.html`, card SVG, screenshots + thumbnails, stats config/data, targeted `PLAN.md` update) and push `master`
